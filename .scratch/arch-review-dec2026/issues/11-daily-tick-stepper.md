# 11 — daily_tick stepper and deferred autosave

**What to build:** First, measure the day-rollover hitch on an Android device (TimingLog behind a debug flag, per step). If it is hidden under the time-transition presentation, stop and record the numbers here.

Otherwise, split the work:
- `daily_tick()` stays synchronous with an unchanged signature for its 303 call sites (tests, sims). It becomes `begin()` plus `step()` run to completion over one ordered list of phase groups (① … ⑧), so both paths share the same order.
- The screen that owns the time-transition presentation drives `step()` once per frame and gates input with the existing modal layer until it is done. The system never awaits and never touches the scene tree.
- `SaveManager.autosave()` moves out of `daily_tick` and runs once after the last step (deferred by a frame).

Review §1.1, §2.1.

**Blocked by:** 05 — FactionSim.trade memo (re-measure after it lands; it may shrink the problem)

**Relevant files:** `systems/time_system.gd` (`daily_tick` ~line 174, autosave ~line 272, `do_rest`, `advance_time_block`), `systems/timing_log.gd`, `systems/home.gd` (autosave ~line 633), the screen(s) listening to `EventBus.time_advanced`, `autoload/SaveManager.gd` (`autosave`), `scripts/profile_block_end.gd`, `CODEMAP.md`. Source: `.scratch/arch-review-dec2026/architecture-review-dec2026.md` §1.1, §2.1

**Status:** ready-for-agent

- [ ] On-device per-step timings recorded before any code change
- [ ] Seeded `scripts/sim_*.gd` outputs identical before/after
- [ ] Test: `begin()` + `step()` to completion yields the same state as `daily_tick()` from the same seed
- [ ] Test: no input-driven action can run between steps
- [ ] Syntax check clean; tests pass
- [ ] Human on-device: rollover via time advance and via Rest; no frozen frame, no double tap, save after rollover reloads correctly
