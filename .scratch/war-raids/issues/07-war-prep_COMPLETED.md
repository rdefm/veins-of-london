# 07 — War prep

**What to build:** Factions prepare for war in line with their doctrine. **Conclave**: during the TBD days before its big raid day it raises squad level, hires guards and stocks combat items, then hits several veins at once. **Collective** and **Guild**: at war, their spending tilts toward alarms and guards on their own veins, and the Guild also hires mercenaries for its raid squads. **Firm** and **Network**: no extra prep beyond existing behaviour (TBD). Prep spending counts toward weariness as security spend does today.

**Blocked by:** 01 — War doctrine + regular war raids; 02 — Big raid day.

**Relevant files:** `systems/faction_sim.gd` (crafting targets, trade, `allocate_kits`), `systems/guard_upkeep.gd`, `systems/faction_ai.gd` (`note_spend`), `systems/cultivating.gd` (faction security tiers, guard count), `data/constants.json`, `data/factions.json`. REFERENCE §1.8 (fieldwork, raidKits, faction guard wages), daily tick ⑤j security upgrades, §3.1 "War and weariness".

**Status:** ready-for-agent

- [x] Conclave prep window before its raid day: guards hired, item stock raised, squad level boosted for that raid day
- [x] Collective/Guild at war prioritise vein alarms + guards in security upgrades
- [ ] Guild mercenary hire cost feeds its squads (moved to ticket 19)
- [x] Prep spend recorded via `note_spend`
- [x] Tests: Conclave holdings/guards rise during prep; Collective/Guild security spend share rises at war
- [x] REFERENCE.md updated (values TBD)
