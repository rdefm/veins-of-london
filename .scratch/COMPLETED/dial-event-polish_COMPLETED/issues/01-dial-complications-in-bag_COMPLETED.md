# 01 — Dial Complications usable from the Bag

**What to build:** Outside combat, a player with loaded Dial Complications can see and use them from the Bag as entries with a Use button and a short "how it works" line. It is clear in the game menus which Complications work out of combat and what they do.

**Blocked by:** None — can start immediately.

**Relevant files:** `systems/bag.gd` (`projection`, `use`), `scenes/components/bag_drawer.gd` (Dial summary, item rows), `systems/dial.gd` (`cast_complication`, loaded Complications), `tests/test_bag_drawer.gd`. REFERENCE §3.5 (Complications), "Dial loadout UI" and "Complications — load/unload" bullets.

**Status:** ready-for-agent

- [ ] Loaded Complications appear as Bag rows with name, how-it-works text and Use
- [ ] Use casts through the existing Dial path (cost, charge, XP) and updates state
- [ ] Complications with no out-of-combat effect are shown but flagged, not usable
- [ ] Tests cover projection and use; list on-device checks for the human
