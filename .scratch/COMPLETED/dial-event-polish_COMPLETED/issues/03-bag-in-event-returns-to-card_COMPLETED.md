# 03 — Bag during an event returns to the same card

**What to build:** Opening the Bag (top right) during an event, using an item and closing it returns the player to the exact event card they were on. No map trip, no time block passes, no restart.

**Blocked by:** None — can start immediately.

**Relevant files:** `scenes/Main.gd` (bag toggle/routing), `scenes/components/bag_drawer.gd`, `scenes/event.gd`, `systems/events.gd`, `systems/bag.gd`. Check how raid events are suspended/resumed. REFERENCE §3.9a (events), Event rewind/item hook notes.

**Status:** ready-for-agent

- [ ] Repro first: raid event, open Bag mid-card, observe the map/time-block/restart bug
- [ ] Bag open/close from any event card resumes the same card key and state
- [ ] Time block unchanged by opening the Bag
- [ ] Headless test steps to a mid-event card, opens/closes Bag, asserts card key and time block

