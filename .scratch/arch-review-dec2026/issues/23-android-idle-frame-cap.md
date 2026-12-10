# 23 — Android idle frame cap prototype

**What to build:** With low-processor mode still off, Android lowers its frame rate after a few seconds with no input, tween or processing component active, and returns to full rate the moment any starts. Idle battery and heat should drop without bringing back the continue-tap flicker. Optional: an on-device A/B of low-processor mode on Godot 4.7, to see whether #85190 still reproduces. Review §1.8.

**Blocked by:** 12 — ADR for Android low-processor mode + idle Dial menu

**Relevant files:** `scenes/Main.gd`, `project.godot` `[application]`, `scenes/components/` (components that toggle `set_process`), `docs/adr/` (ADR from 12). Source: `.scratch/arch-review-dec2026/architecture-review-dec2026.md` §1.8

**Priority:** deferred. Do it after 12, once idle battery or heat is reported as a problem on device. Review §4.

**Status:** needs-triage

- [ ] Frame cap engages when idle and releases on input/animation
- [ ] Tests pass
- [ ] Human on-device: 10-min idle battery/temperature before vs after; tap through several events, no flicker; map/combat/dial animations smooth
