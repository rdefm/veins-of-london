# 03 — Render-signature guard on phone, HQ and Security

**What to build:** A small shared helper (e.g. `RenderGuard`) that extracts the pattern `map_canvas.gd` and `top_bar.gd` already use: each screen builds a render signature from only the state slices it reads, and rebuilds only when that signature changes. Phone first. Its `_refresh` tears down and rebuilds the active app on every `state_changed` (4.4 ms/emit, 6× the Map). Its signature is `phoneNav` plus the open app's slice. When the signature is unchanged, the active app instance survives, along with its instance toggles, scroll position and in-flight tweens. Then HQ, then Security, one per commit. Patch-in-place list updates are out of scope. Review §1.4.

**Blocked by:** None — can start immediately.

**Relevant files:** `scenes/screens/phone.gd` (`_refresh`), `scenes/phone_apps/*.gd` (each app's state reads), `scenes/screens/hq.gd`, `scenes/screens/security.gd`, `scenes/components/map_canvas.gd` (`_rebuild_signature` ~line 437), `scenes/components/top_bar.gd` (~line 138), `scripts/profile_ui_refresh.gd`, `CODEMAP.md`. Source: `.scratch/arch-review-dec2026/architecture-review-dec2026.md` §1.4

**Status:** ready-for-agent

- [ ] `profile_ui_refresh.gd` ms/emit for phone/HQ/Security reported before/after
- [ ] Test: an unrelated `mark_changed()` doesn't rebuild the phone's active app; a change in its slice does
- [ ] Syntax check clean; tests pass
- [ ] Human on-device: each phone app, HQ and Security still update when their data changes (buy, sell, hire, time advance); scroll position holds across unrelated updates
