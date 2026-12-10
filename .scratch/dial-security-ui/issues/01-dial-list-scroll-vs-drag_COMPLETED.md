# 01 — Dial list: vertical swipe scrolls, horizontal pull drags

**What to build:** On the Dial screen, the side list of held components (lenses, movements, complications) scrolls with a normal vertical finger swipe. Today every row starts a drag on first touch, so a swipe just acts on the row under the finger. A component is picked up for dragging only by pulling it sideways toward the dial. A plain tap still opens its detail. The existing drop rules must keep working:
- drop on an empty slot to load
- drop on a filled slot to swap
- drag a loaded slot back onto the list (or off the dial) to unload

**Blocked by:** None — can start immediately

**Relevant files:** `scenes/components/dial_menu.gd` (list build ~421-430, row drag forwarding ~791, held/seated drag + drop handlers ~1494-1606, backdrop unload drop ~349), `scenes/components/touch_scroll_container.gd`, `systems/dial.gd` (`load_complication`, `swap_complication`, `unload_complication`). Dial art spec §4 beats.

**Status:** ready-for-agent

- [ ] Vertical swipe on the list scrolls it and never triggers a tap or a drag
- [ ] Horizontal pull on a row toward the dial starts the drag (ghost under finger)
- [ ] Tap on a row still opens its detail
- [ ] Drop on empty slot loads; drop on filled slot swaps; loaded slot dragged to list unloads (complications, lenses, movement)
- [ ] Headless tests cover the gesture classification (vertical → scroll, horizontal → drag, tap → tap) where testable
- [ ] On-device check list in the report
