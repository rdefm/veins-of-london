# 11 — daily_tick stepper and deferred autosave

**Current state:** the rollover measurement is **not in the game** and must be added. `TimingLog` (debug builds only) times events and fights, not the day rollover. `scripts/profile_block_end.gd` is desktop headless only. Desktop re-run 2026-12-17 (60-day state): rollover 53 ms; `FactionSim.trade` 19, Intel+Diplomacy+Partners 9, FactionAI pressure/stances/wars 8, `FactionSim.craft` 7, autosave 4–8. Phone guess 3–6×, unmeasured.

## Phase 1 — add on-device measurement (do this first, nothing else)

- Settings app toggle "Time day rollover", shown only if `OS.is_debug_build()`. Off by default, not saved, not in `GameState.state`, resets on app restart. Not the Debug app: that needs a Debug Start save.
- When on, record per rollover: each `daily_tick` phase group plus slow steps individually, autosave, total tap-to-return, and the following frame (screen rebuild).
- Results listed in Settings with "Copy" and "Clear" buttons, also printed to logcat.
- No behaviour or step-order change.

## What you do once Phase 1 is in (human)

1. Back up first: in the current game on phone, Save/Load app → export, paste the text somewhere safe.
2. Godot editor → Project → Export → Android → Export Project, **Export With Debug** ticked. Install the APK over the existing app. If Android refuses (different signing key), uninstalling wipes saves: check the backup from step 1, uninstall, install, import.
3. Load your latest-day save (later day = more realistic).
4. Phone → Settings → turn on "Time day rollover".
5. Roll over 3 times by advancing time on the last block (e.g. gym, study).
6. Roll over 3 times with Rest.
7. Each time, note: did the screen visibly freeze or ignore the tap before the sky appeared? (yes / slight / no)
8. Phone → Settings → Copy. Paste to Claude with your step 7 answers, plus phone model and save day.

The toggle resets if the app is closed; turn it on again.

## Decision after measuring

- **No noticeable freeze:** record numbers here, close ticket.
- **Slight:** defer autosave and optimise the slow steps only. No ordering change.
- **Bad:** Phase 2, after the open questions below are answered.

## Phase 2 — stepper (only if decided above)

- `daily_tick()` stays synchronous with an unchanged signature for its existing call sites (tests, sims). It becomes `begin()` plus `step()` run to completion over one ordered list of phase groups (① … ⑧), so both paths share the same order.
- The screen that owns the time-transition presentation drives `step()` once per frame and gates input with the existing modal layer until it is done. The system never awaits and never touches the scene tree.
- `SaveManager.autosave()` moves out of `daily_tick` and runs once after the last step (deferred by a frame).

**Open questions (answer before building Phase 2):**
- `advance_time_block()` is called from inside systems (gym, study, jobs, intel scout, events, harassment, free actions). If the tick is deferred, their follow-up code runs before it. How should it wait?
- Block debt, `ActiveEffects.expire`, Rest heal, `Rewind.mark_block_start` and `time_advanced` must also wait for the last step.
- A single step (`FactionSim.trade`) may still hitch on device; may need splitting per faction.
- `scripts/profile_block_end_impl.gd` duplicates the step list and misses steps; use the shared list.

Note: the tick runs in the tap handler, before the sky starts, so the freeze cannot be hidden under the presentation.

Review §1.1, §2.1.

**Blocked by:** 05 — FactionSim.trade memo (re-measure after it lands; it may shrink the problem)

**Relevant files:** `systems/time_system.gd` (`daily_tick` ~line 174, autosave ~line 272, `do_rest`, `advance_time_block`), `systems/timing_log.gd`, `systems/home.gd` (autosave ~line 633), the screen(s) listening to `EventBus.time_advanced`, `autoload/SaveManager.gd` (`autosave`), `scripts/profile_block_end.gd`, `scenes/phone_apps/settings_app.gd`, `CODEMAP.md`. Source: `.scratch/arch-review-dec2026/architecture-review-dec2026.md` §1.1, §2.1

**Status:** ready-for-agent

Phase 1:
- [x] Debug-only toggle added; absent in release builds
- [x] Syntax check clean; tests pass
- [ ] On-device per-step timings recorded here before any behaviour change

Phase 2 (if needed):
- [ ] Seeded `scripts/sim_*.gd` outputs identical before/after
- [ ] Test: `begin()` + `step()` to completion yields the same state as `daily_tick()` from the same seed
- [ ] Test: no input-driven action can run between steps
- [ ] Syntax check clean; tests pass
- [ ] Human on-device: rollover via time advance and via Rest; no frozen frame, no double tap, save after rollover reloads correctly
