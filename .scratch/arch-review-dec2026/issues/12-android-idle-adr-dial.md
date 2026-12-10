# 12 — ADR for Android low-processor mode + idle Dial menu

**What to build:** An ADR records why low-processor mode stays off on Android: it fixed the continue-tap flicker (Godot issue #85190 with GL Compatibility). The ADR states the condition for re-testing it. The Dial menu stops per-frame animation when hidden or under reduced motion, like every other animated component. Review §1.8.

**Blocked by:** None — can start immediately.

**Relevant files:** `docs/adr/` (next number 0008), `project.godot` `[application]`, `scenes/components/dial_menu.gd` (`_process`), `.scratch/COMPLETED/playtest-pacing-events_COMPLETED/issues/04-diagnose-continue-flicker_COMPLETED.md`, `.scratch/COMPLETED/playtest-pacing-events_COMPLETED/issues/05-fix-continue-flicker_COMPLETED.md`. Source: `.scratch/arch-review-dec2026/architecture-review-dec2026.md` §1.8

**Status:** ready-for-agent

- [ ] ADR added
- [ ] Test: Dial menu not processing when hidden
- [ ] Syntax check clean; tests pass
- [ ] Human on-device: Dial animations still play when visible
