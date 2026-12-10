# 05 — Security: short vein labels with level

**What to build:** Everywhere a guard post is named on the Security screens and guard modals, a vein reads short and carries its level, e.g. "Kensington · Life L3", in place of "Kensington — Life Orichalchum". Covers the post picker, the Posts tab, guard tags on the Guards tab, the Costs tab and the assign modal. HQ, Reserve and Training labels are unchanged. Check other callers of the current label (notifications, Ticker, etc.) and keep their wording unless they are Security UI.

**Blocked by:** None — can start immediately

**Relevant files:** `systems/guard_upkeep.gd` `place_label`, `scenes/screens/security.gd` (~147, ~276), `scenes/screens/security_posts.gd` (~164, ~277), `scenes/screens/security_costs.gd` (~77), `scenes/modals/guard_post_modal.gd`, `scenes/modals/guard_assign_modal.gd`, `systems/cultivating.gd` `find_vein`. Vein level field: REFERENCE.md §2 state paths.

**Status:** ready-for-agent

- [ ] Veins show "District · Ore L<n>" across all Security UI listed above
- [ ] Two veins of the same district and ore are distinguishable by level
- [ ] Non-Security callers keep their wording
- [ ] Test for the label function
