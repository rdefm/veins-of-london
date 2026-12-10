# 04 — Dial: tap a loaded complication to swap it

**What to build:** The detail modal of a loaded complication gets a Swap button beside Unload. Swap shows the held complications (name, multi, tier, qty). Picking one replaces the loaded unit in the same slot, keeping its detent, and returns the old unit to inventory at no cost. With nothing held, Swap is disabled with a reason.

**Blocked by:** 03 — Dial detail as a centred modal below the top bar

**Relevant files:** `scenes/components/dial_menu.gd` (complication tag ~1273, held complication rows ~768, `_apply`), `systems/dial.gd` `swap_complication` (already implemented; UI wiring only)

**Status:** ready-for-agent

- [ ] Swap button on the loaded complication's modal
- [ ] Picking a held complication swaps it into the same slot; the old unit goes back to its tier bucket
- [ ] Disabled with a reason when no complication is held
- [ ] Test covers the swap via the screen's call path (no state mutation in the screen)
