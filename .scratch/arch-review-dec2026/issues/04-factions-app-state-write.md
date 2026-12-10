# 04 — Faction selection goes through PhoneNav

**What to build:** Picking a faction in the Phone's Factions app goes through the existing `PhoneNav.select_faction()` (same pattern as picking a conversation) instead of the screen writing nav state through its `selected_faction` setter. That removes the only known screen-side state write. `select_faction` calls `mark_changed()`. Without the phone render guard, that tears down the Factions app and resets its instance toggles (`standing_open`, `politics_open`, `shares_open`). With the guard from 03 in place, the app survives a selection and the toggles behave as before. Review §2.4.

**Blocked by:** 03 — Render-signature guard on phone/hq/security

**Relevant files:** `scenes/phone_apps/factions_app.gd` (`selected_faction` setter ~line 38, `build` ~line 50, `_select` ~line 122), `systems/phone_nav.gd` (`select_faction`, line 52), `scenes/screens/phone.gd` (`_refresh`), `tests/test_phone_nav.gd`. Source: `.scratch/arch-review-dec2026/architecture-review-dec2026.md` §2.4

**Status:** ready-for-agent

- [ ] Test covers select and clear
- [ ] Grep finds no state assignment under `scenes/`
- [ ] Syntax check clean; tests pass
- [ ] Human on-device: Phone → Factions, open Standing/Politics/Shares, open a faction, back out; toggles and pages behave as before
