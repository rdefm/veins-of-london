# 03 — Dial detail as a centred modal below the top bar

**What to build:** Tapping a lens, movement or complication on the Dial screen opens its detail as a centred modal rather than the current narrow mini popup. Today that popup is tall, mostly empty and tucked under the top bar. The modal is full width (screen margins only), sized to its content, and always clamped between the top bar and the bottom nav. Long content scrolls inside it. Its buttons (Unload, etc.) keep their current behaviour, and tapping outside dismisses it.

**Blocked by:** None — can start immediately

**Relevant files:** `scenes/components/dial_menu.gd` (`_open_tag` ~1370 and its callers, e.g. complication tag ~1273), `UI.top_bar_clearance()` / `UI.nav_bar_clearance()`, `docs/ui-vision.md`

**Status:** ready-for-agent

- [ ] Lens, movement and complication details all open in the new modal
- [ ] The modal never overlaps the top bar or the bottom nav
- [ ] Height fits content; overflow scrolls inside the modal
- [ ] Existing buttons work; tapping outside closes it
