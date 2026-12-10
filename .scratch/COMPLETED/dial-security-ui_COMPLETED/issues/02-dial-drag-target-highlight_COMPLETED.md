# 02 — Dial drag: highlight valid drop targets

**What to build:** While a component is being dragged on the Dial screen, every slot it can legally drop into glows, reusing the existing glow sprites. The ghost keeps following the finger. A drop on an invalid spot snaps back with no state change. The glow clears when the drag ends, whether the drop landed, missed or was cancelled.

**Blocked by:** 01 — Dial list: vertical swipe scrolls, horizontal pull drags

**Relevant files:** `scenes/components/dial_menu.gd` (`_glows`, `_intake_glow`, `_drag_preview`, `can_drop_on_port` / `can_drop_on_chamber` / `can_drop_on_seat`, `_can_drop_unload`)

**Status:** ready-for-agent

- [ ] Valid targets glow for the duration of a drag; invalid ones don't
- [ ] The list glows as an unload target while a loaded slot is being dragged
- [ ] Glow clears on drop, on a missed drop and on a cancelled drag
- [ ] An invalid drop leaves the state unchanged
