# Architecture & Efficiency Review — 2026-12-10

Scope: code that exists today. It covers structure, performance and maintainability, not gameplay or features. No mechanics or formulas change under any recommendation below.

Codebase at review time: autoload 5.7k lines, systems 44.7k (118 files), scenes 36.8k (134), tests 90.3k (268). Total ~180k lines of GDScript.

The one-way data flow (DATA → STATE → SYSTEMS → SCREENS) is largely intact and is the project's biggest structural asset. Only one screen-side state write was found (§2.4). Most findings are about **cost per frame/tick** and about **conventions that are enforced only by comments**.

---

## 0. Measured baseline

Measured with the existing profilers on desktop (Win64, Godot 4.7 headless), a 60-day warmed state, seed 1, 3 reps:

```
godot --headless -s scripts/profile_block_end.gd -- warm=60 seed=1 reps=3
godot --headless -s scripts/profile_ui_refresh.gd  -- warm=60 seed=1 reps=3
```

| Operation | ms (desktop) |
|---|---|
| `advance_time_block` rollover (daily_tick) | **58.0** |
| `do_rest` | 50.9 |
| `advance_time_block` mid-day | 1.3–1.5 |
| `SaveManager.autosave` | 5.3 |
| `GameState.state.duplicate(true)` (Rewind / event snapshot) | 3.0 |
| `JSON.stringify(state)` | 8.2 |
| State size (JSON) | 124 KB |

Top daily_tick steps:

| Step | ms |
|---|---|
| `FactionSim.trade` | **14.1** |
| `Intel+Diplomacy+Partners` | 6.5 |
| `FactionAI.pressure/stances/wars` | 5.7 |
| `FactionSim.craft` | 5.4 |
| `SaveManager.autosave` | 5.3 |
| `FactionAI.apply_escalation` | 3.4 |
| `Market.daily_reprice` | 2.4 |

Cost of one `state_changed` emit, per screen:

| Screen | ms/emit | Dominant listener |
|---|---|---|
| Phone | 4.6 | `phone.gd::_refresh` 4.4 (full teardown/rebuild) |
| HQ | 1.3 | `hq.gd::_refresh` 1.1 (full teardown/rebuild) |
| Map | 0.7 | signature-guarded, cheap |

**Reading:** mobile CPUs typically run GDScript 3–6× slower than this desktop, so a day rollover probably costs **~200–350 ms on device, a visible hitch** (estimate, not measured on device). Headless numbers also leave out layout and draw. A full UI rebuild on a phone costs noticeably more than the 4.4 ms shown.

---

## 1. Performance

### 1.1 Rollover hitch: split daily_tick off the input frame — HIGH
`TimeSystem.daily_tick()` (`systems/time_system.gd:174`) runs about 90 steps synchronously, then autosaves, all inside the tap handler.

- **Do first:** measure on device. The 200–350 ms figure is an estimate. If the real hitch hides under the time-transition presentation, stop here.
- **Do not** make `daily_tick()` a coroutine. It has 303 call sites (43 test/script files), and every one would need `await`. Awaiting frames inside a system also breaks "systems never touch the scene tree".
- **Do:** keep `daily_tick()` synchronous and unchanged for tests, sims and every existing caller. Add a stepper over the same ordered step list (`DailyTick.begin() -> Dictionary` cursor, `DailyTick.step(cursor) -> bool`), where each step runs one phase group (① … ⑧). `daily_tick()` becomes `begin()` + `step()` until done, so both paths share one order. The **screen** that owns the time-transition presentation drives `step()` once per frame and gates input with the existing modal layer while it runs. The system itself never awaits.
- **Do:** move `SaveManager.autosave()` out of `daily_tick` to the end of the stepper run (or a `day_ticked` listener that defers the save by a frame). A system doing disk IO also strains the "systems never touch the engine" rule.
- **Do:** wrap each step in `TimingLog` (already exists, `systems/timing_log.gd`) behind a debug flag, so on-device profiling needs no special script.
- Seeded `scripts/sim_*.gd` outputs must be identical before and after.

### 1.2 FactionSim.trade recomputes reserves per good per faction — HIGH
`systems/faction_sim.gd:693` runs `traded_goods()` twice per faction. For each good it calls `reserve()`, which calls `ore_reserve()` and `item_reserve()`, which call `craft_target()`, `war_target()`, `FactionAI.war_prep_stock()`, `boost_want()` and `root_feed_want()`. Most of these are pure for the whole trade pass except for the faction's own holdings.

- **Do:** compute `traded_goods(faction_id)` once per faction per pass and reuse it in the buy loop.
- **Do:** memoise the holdings-independent parts of `reserve()` (targets, kit use, war prep) per faction for the pass. Only `held()` varies.
- Expected: most of the 14 ms. Verify with `profile_block_end.gd`; outputs must match bit-for-bit (`sim_faction_economy.gd` seed runs before/after).

### 1.3 Unify the three ad-hoc memo caches — MEDIUM
Three caches each have a different lifecycle:
- `Crafting._cost_cache`: invalidated by `is_same(GameData.RECIPES)` plus a string key
- `Shares._cache`: `begin_cache`/`end_cache`
- `FactionAI._withhold_set`: `begin_withhold_cache`/`end_withhold_cache`

Each `begin/end` pair is a leak risk: an early return leaves the cache on, and a later state write then reads stale values.

- **Do:** add one `TickMemo` helper (static dict keyed by `"<system>|<key>"`, plus `open(scope)`/`close(scope)`/`get_or(key, fn)`). Open it once around the trade/AI phases in daily_tick. Systems are static and can't connect to signals, so the load/Rewind paths (`GameState`/`SaveManager`, wherever `state_replaced` is emitted) call `TickMemo.clear()` explicitly. Then 1.2 and the FactionAI pressure/stance passes (5.7 ms) can memoise without more bespoke pairs.
- Scope: only migrate the existing three caches as and when 1.2 touches their files. Don't refactor them for their own sake.

### 1.4 Screens tear down and rebuild their whole subtree on every state_changed — HIGH
29 listeners, mostly `_refresh() → for child in get_children(): queue_free(); _build()`:
`phone.gd`, `hq.gd`, `hq_floorplan.gd`, `security.gd`, `contacts.gd`, `factions.gd`, `vein_list.gd`, `map.gd` (content + sheet layer), `bag_drawer.gd`.

`phone.gd:34` even calls `teardown()` on the active app and rebuilds it. With BizBrief open (2.3k lines of UI building), any unrelated `mark_changed()` rebuilds every tab. That costs layout, scroll position, focus and in-flight tweens.

`map_canvas.gd:437` and `top_bar.gd:138` already show the fix: a **render signature** compared before rebuilding.

- **Do:** extract that pattern into a tiny shared helper, e.g. `RenderGuard.changed(self, signature) -> bool`. Each screen supplies `_render_signature()` built from only the state slices it reads, e.g. phone: `phoneNav` + the open app's slice.
- **Do:** start with `phone.gd`, since its 4.4 ms/emit is 6× the Map's, then `hq.gd`, then `security.gd`.
- Phone apps keep UI-only toggles as variables on the app instance (e.g. `factions_app.gd`'s `standing_open`, `politics_open`, `shares_open`). Today any emit tears the app down and resets them. The phone guard must keep the active app alive when its signature is unchanged. That is also what makes §2.4 safe to fix.
- **Later:** move toward patch-in-place updates for long lists (rows keyed by id, update labels, add/remove only diffs). Contacts, vein list and BizBrief tabs would benefit most.

### 1.5 `_restore_int_types` runs on every load, binary saves included — LOW/MEDIUM
`SaveManager._load_save_dict` always runs `_restore_int_types` (`SaveManager.gd:973`, ~490 lines of hand-listed float→int fixups). Disk saves are now `var_to_bytes` binary (`_write_save`), which already preserves int/float exactly. Only the legacy-JSON file path and `export_string()` (still JSON) need the fixups.

- **Do:** run `_restore_int_types` only when the source was JSON. This does not depend on the export format: disk saves are already binary and can skip the pass today. It covers the event snapshots embedded in a save too (`SaveManager.gd:1455`). Measure binary load time before and after.
- **Defer:** a binary export (`VEIN2:` + base64(gzip(var_to_bytes)), still importing `VEIN1:`). Export is rarely used. It only matters once JSON import is retired, and then the 490 lines and their maintenance (every new int field needs a line there) can be deleted. That list is a silent-bug source today: a forgotten field only goes wrong on JSON import.

### 1.6 Whole-state deep copies per event card — LOW
`events.gd:2057` pushes a full `snapshot_state()` (3 ms, 124 KB growing with the faction sim) on every card advance, up to 8 deep. Saves taken mid-event embed all 8 (`keep_event_snapshots=true`), so a mid-event save is ~9× a normal one.

- **Do (cheap):** nothing yet, but track state size in `profile_block_end.gd` output over time. State grows with `activityLog`, `bankLog`, `shares.days`, `productionLog` and `contractHistory`. Confirm every one is capped. Uncapped growth here multiplies through every snapshot.
- **Do (if size grows):** snapshot only the subtrees events can mutate, or store the stack as `var_to_bytes` + compress (cheaper memory, same purity).

### 1.7 GameData validates every table on every boot — MEDIUM (mobile startup)
`GameData._ready()` calls `validate()`, which runs ~2,400 lines of validators over a `snapshot()` of all tables on every cold start, on device too.

- **Do:** measure boot first (`Time.get_ticks_usec()` around `load_all` and `validate`) to size the win.
- **Do:** run `validate()` only when `OS.is_debug_build()` or under tests/CI (where `check_all.sh` already runs). Release builds trust the shipped data. Before gating, confirm `validate()`/`validate_tables()` only reports and never normalises or mutates tables. If it mutates anything, that part has to stay unconditional.

### 1.8 Per-frame processing on mobile — LOW
- `project.godot`: `run/low_processor_mode.android=false`. This is deliberate: low-processor mode with GL Compatibility on Android caused the continue-tap flicker (`.scratch/COMPLETED/playtest-pacing-events_COMPLETED/issues/04`/`05`, upstream godotengine/godot#85190). The cost is that Android renders idle frames (battery, thermal). Every component already gates `_process` with `set_process(false)` when idle, except `dial_menu.gd:126` (bob animation always on).
- **Do:** record the decision in an ADR. Make `dial_menu` idle when hidden or under reduced motion. Try cutting idle cost without low-processor mode (e.g. lower `Engine.max_fps` while nothing animates). Re-test the flicker on 4.7 with an on-device A/B before ever re-enabling.

---

## 2. Architecture

### 2.1 daily_tick is a 90-line hand-ordered god function — MEDIUM
Ordering is documented line by line with ①–⑧ comments, which is good. But the order lives only in code and comments, and 26 `maybe_trigger_*`/`maybe_issue_*` quest backstops are polled daily, mixed in with the simulation.

- **Do:** turn the step list into a const array of `{ id: "⑤g", fn: FactionSim.consume, after: [...] }` phases. Behaviour stays the same, and in return:
  - a test asserts the declared `after` constraints hold, so reordering stops being a comment-trust exercise;
  - 1.1's stepper and timing come free (iterate, time, one group per `step()`);
  - questline backstops move to one phase (`⑧ quest triggers`) instead of being scattered.

### 2.2 Cash mutations are spread over 27 files — HIGH (correctness risk)
`player.cash` is written directly in 27 system files. Each one has to remember a separate `Bank.record()` (23 callers) and, for business money, a `BusinessStats` tally. A missed pair yields a ledger that does not reconcile, and Reynard's log (the player-facing bank log) is supposed to cover every mutation.

- **Do:** `Bank.credit(amount, label, kind)` / `Bank.debit(...)` as the **only** writers of `player.cash`. Each one records and tallies. Replace all direct writes (25 non-debug files), then add a `lint_tokens.sh` rule forbidding `["cash"] +=/-=/=` outside `bank.gd` (and `debug_*`).
- **Constraints:**
  - **No clamping.** Today none of the ~30 `-=` sites clamp. Callers check affordability first. `debit` keeps that: it asserts or refuses in debug when cash would go negative, and never silently moves less than asked.
  - **RNG stream.** `Bank.record()` takes one `Rng` draw per call (`bank.gd:16`). `credit`/`debit` must take exactly the draws today's call pairs take, at the same point relative to other rolls. Closing a ledger gap (a cash change with no log entry today) adds a draw and shifts every later seeded roll. So each gap is a separate, human-approved change, and its sim-output diff is accepted deliberately.
  - **Log cap.** `bankLog` is capped at `LOG_CAP = 50`, so reconciliation can't sum the log over a long run. Check per call instead (each cash change ↔ one record of the same amount), or with a test-only running total.

### 2.3 "X is the only writer" is comment-enforced throughout GameState — MEDIUM
`GameState.new_game_state()` has about 30 "<System> is the only writer" comments. Nothing checks them.

- **Do:** add a lint rule, matching the cash one, for the highest-value slices: `turf`, `market`, `shares`, `objectives`, `muscle`. Grep for writes to `GameState.state["<slice>"]` outside the owning file. This is cheap to build on the existing `lint_tokens.sh` plus allowlist.

### 2.4 One screen writes state — LOW (rule violation)
`scenes/phone_apps/factions_app.gd:38`: the `selected_faction` setter writes `GameState.state["phoneNav"]["selectedFaction"]`.
- **Do:** route it through the existing `PhoneNav.select_faction(id)` (`systems/phone_nav.gd:52`), the same way `select_conversation()` works.
- **Order:** after 1.4. `select_faction` calls `mark_changed()`, and today that makes `phone._refresh` tear down the Factions app and reset its instance toggles (`standing_open`, `politics_open`, `shares_open`). Either land the phone render guard first, or move those toggles into `phoneNav` via `PhoneNav` in the same change.

### 2.5 GameState.new_game_state() is a 470-line literal shared by six concerns — LOW (deferred)
It mixes transient UI nav (`mapNav`, `phoneNav`, `craftMulti`, `stashQty`, `sellState`), persistent sim and about 100 flags. The save/rewind layer then needs knowledge of which keys are transient: "reset on load", "not restored by SaveManager", `blockStart` special-casing.

- **Deferred:** the move below touches every screen that reads nav state, and the gain is small. Revisit when save/rewind transient-key handling next causes a bug.
- **Do (later):** move transient UI state under one key, e.g. `state.ui = { mapNav, veinListNav, phoneNav, craftMulti, stashQty, sellState, inventoryTab, bagDrawerOpen, modal }`. Save and snapshot code can then reset or skip one key by rule. One save migration moves the keys.
- **Do:** more slices should follow the existing `Foo.new_state()` pattern (Muscle, Market and Hiring already do). Then `GameState` is an index of owners and `backfill_defaults` can backfill per owner.

### 2.6 Save migrations run unconditionally on every load — MEDIUM
`_load_save_dict` calls about 17 `_migrate_*`/`_remap_*` functions, and `backfill_defaults` about 25 `_backfill_*`, every load regardless of `meta.saveVersion` (`SAVE_VERSION=18`, `MIN_SUPPORTED_VERSION=16`). Each must be idempotent forever, and the chain only grows.

- **Likely root cause:** schema changes landed without a `SAVE_VERSION` bump, so migrations can't be gated and have to run every time. With only 16→18 supported, a version ladder buys little.
- **Do:** audit each `_migrate_*`/`_remap_*` against git history. Pin the version it targets. Delete any whose origin is below `MIN_SUPPORTED_VERSION`. Gate the rest (16→17, 17→18) on `meta.saveVersion`. Any migration that can't be pinned stays always-run, with a reason.
- **Do:** add a rule beside `SAVE_VERSION`: any change to the saved state's shape bumps it. When `MIN_SUPPORTED_VERSION` moves past a migration, delete that migration.
- **Do:** a generic deep-merge of `new_game_state()` defaults handles "missing key → default". Most `_backfill_new_*_keys` functions are exactly that and can collapse into one recursive `_merge_defaults(result, defaults)`. Maps keyed by data ids, keys that are deliberately `null`, and computed backfills keep their own handling.
- **Prerequisite:** golden save fixtures per supported version. Building v16/v17 saves means checking out old commits, so this is not free.

### 2.7 Event effect ops: a 73-arm `match` plus a separate allowlist — LOW/MEDIUM
`Events._apply_one` (`systems/events.gd:2125`, ~670 lines) is one `match`. `GameData.VALID_EFFECT_OPS` (`GameData.gd:2513`) is a hand-kept parallel list. The two are in sync today (checked), but every new op touches both files.

- **Do:** an op registry with one small static func per op. A Callable isn't a constant expression, so the registry can't be a `const` dict of func refs. Use name-based dispatch instead: `const EFFECT_OPS: PackedStringArray`, plus `Callable(Events, "_op_" + op)`, or a `static var` dict built once. The validator reads the op list, and `events.gd` shrinks to a lookup. Unknown ops fail loudly in one place.

### 2.8 Large files — LOW (navigability)
`combat_rounds.gd` (systems 3.6k, screen 2.2k), `combat_stage.gd` 3.4k, `faction_ai.gd` 3.3k, `GameData.gd` 3.3k, `events.gd` 2.8k, `bizbrief_app.gd` 2.3k.

- **Do (opportunistic, when next touched):**
  - `GameData.gd`: move validators into `autoload/validation/*.gd` (pure static, per table). This pairs with 1.7.
  - `faction_ai.gd`: split along its own state slices (stances / pressure / escalation / war / conclave already have separate `new_*_state()`).
  - `bizbrief_app.gd`: one file per tab.

### 2.9 Dangling autoload and stray files — LOW (hygiene)
- `project.godot` autoload `_mcp_game_helper="*res://addons/godot_ai/runtime/game_helper.gd"`: `addons/` does not exist, so **every run (tests, profilers, export) logs 3 errors**. This also adds noise to `run_tests.sh`'s SCRIPT-ERROR fail-fast count. Remove it, or add it back only via `setup_godot_ai.sh` locally.
- `scenes/_tmp_icon_preview.tscn` + `scenes/_tmp_icon_preview.gd`: a scratch scene inside the shipped tree. Delete both.

---

## 3. UI layer consistency

### 3.1 Theme overrides inline — MEDIUM
There are **779** `add_theme_*_override` calls in `scenes/` (131 font_size, 104 font_color, 101 panel stylebox) and **0** uses of `theme_type_variation`, although `theme/main_theme.tres` exists. `ui-vision.md` defines 4 visual families. Today the families are re-encoded call by call.

- **Do:** define type variations in `main_theme.tres` per family and role (e.g. `CaptionLabel`, `CardPanel`, `DotMatrixValue`) and replace override clusters with `theme_type_variation = &"CardPanel"`. This also makes the palette/mood switch (`Main._sync_theme`) a theme swap instead of a re-render.
- **Scope:** do the inventory and a one-screen pilot (Security) first. 779 overrides is M–L effort with visual-regression risk, and the payoff is consistency, not player-facing. Decide on the wider rollout (phone apps, rest of the UI, lint) after the pilot.

### 3.2 Repeated row/header/card builders — DROPPED
`_build_header` ×7, `_build_row` ×4 and `_build_card` ×2 are name collisions, not copies. The rows are the bag drawer, map legend, guard kit and security, with different signatures and domains. The cards are a `NameplateCard` and a contact card.
- **Don't:** no shared-builder pass. Once 3.1's variations exist, the shared styling lives in the theme roles anyway. Extract a component only when a real same-shape duplicate turns up while touching a file.
---

## 4. Suggested order

| # | Item | Ticket | Effort | Payoff |
|---|---|---|---|---|
| 1 | 2.9 dangling autoload + tmp scene | 01 | XS | clean logs everywhere |
| 2 | 1.7 debug-only validation (measure first) | 02 | XS | faster cold start |
| 3 | 1.4 render-signature guard, phone first, then hq/security | 03 | S | biggest UI cost cut |
| 4 | 2.4 factions_app state write (after the phone guard) | 04 | XS | rule integrity |
| 5 | 1.2 + 1.3 FactionSim.trade memo via TickMemo | 05 | S–M | ~¼ of rollover |
| 6 | 2.2 Bank.credit/debit + lint | 06–10 | M | ledger correctness |
| 7 | 1.1 daily_tick stepper (measure on device first; autosave deferred) | 11 | M | removes rollover hitch |
| 8 | 1.8 ADR + idle Dial menu | 12 | XS | battery, records decision |
| 9 | 1.5 int repair only for JSON sources | 13 | S | faster load |
| 10 | 2.6 golden fixtures, audit/gate migrations, generic default merge | 14, 15, 16 | M | load path shrinks, stays shrunk |
| 11 | 3.1 inventory + Security pilot, then decide | 17, 18 | S–M | UI consistency, theme swap |

**Deferred (do when touched or when a trigger appears):** 1.5 binary export (20), 2.3 slice-writer lint (19), 3.1 rollout (21, 22), 1.8 frame-cap prototype (23), 2.5 `state.ui` slice (touches every screen for small gain), 2.7, 2.8, 2.1 beyond what 11 needs, 1.6.

**Dropped:** 3.2 shared builders (24, wontfix).

For every performance item: re-run both profilers before and after, and require identical outputs from the `scripts/sim_*.gd` seed runs. A refactor that changes a seeded sim result has changed a mechanic.
