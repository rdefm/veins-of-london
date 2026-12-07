# 05 — Fix the continue-tap flicker

**What to build:** Add `run/low_processor_mode.android=false` under `[application]` in `project.godot` (keep the base `true` for desktop). See ticket 04 "Diagnosis". Trade-off: Android renders idle frames again (battery), partly undoing perf-cleanup 03. If the flicker survives on-device, revert and reopen diagnosis (screen recording needed). If the playtester was on the Web build, stop and ask first.

**Blocked by:** 04 — Diagnose the flicker on the continue tap.

**Relevant files:**
- `project.godot` `[application]`
- `.scratch/playtest-pacing-events/issues/04-diagnose-continue-flicker_COMPLETED.md`

**Status:** ready-for-agent

- [ ] Fix addresses the root cause recorded in 04 (not a cosmetic mask)
- [ ] Test asserts `ProjectSettings.has_setting("application/run/low_processor_mode.android")` and it is false
- [ ] Syntax check clean; `scripts/run_tests.sh` passes
- [ ] Human on-device check: tap through several events (image changes, same image, into options) on an Android build; no flicker
