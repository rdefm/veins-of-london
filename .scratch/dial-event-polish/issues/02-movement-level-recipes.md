# 02 — Movement level recipes

**What to build:** Each Dial Movement has per-level recipes (L1..Ln), mirroring item recipes. A level requires the previous level crafted, so a high-level Movement can no longer be crafted immediately.

**Blocked by:** None — can start immediately.

**Relevant files:** `systems/dial.gd` (`_new_movement`, Movement craft), `scenes/modals/craft_components_menu_modal.gd`, `scenes/modals/movement_craft_modal.gd`, recipe data under `data/`, `tests/` for dial crafting. REFERENCE Dial/Movement craft section and Lab recipe tiers. Spec must be checked in REFERENCE.md before changing costs; ask if levels/costs are unspecified.

**Status:** ready-for-agent

- [ ] Movement craft UI lists levels per Movement with cost and chance
- [ ] Higher levels locked until the previous level is crafted, with a reason shown
- [ ] Crafting a L5 from scratch is refused in tests
- [ ] REFERENCE and CODEMAP updated
