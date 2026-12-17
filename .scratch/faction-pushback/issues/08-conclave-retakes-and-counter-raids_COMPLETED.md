# 08 — Conclave retakes veins faster and counter-raids more often

**What to build:** At war, an establishment faction retakes veins the player has taken from it within days and raids the player on a tighter cadence than other factions. Driven by the establishment profile's war-doctrine overrides (retake delay, raid interval, raids per raid day).

**Blocked by:** 07 — Establishment profile for the Conclave.

**Relevant files:** `systems/faction_ai.gd` (`war_doctrine`, `_war_raid_due_day`, `_war_raid_candidate`, `_planned_war_raid`, `note_war_loot`, `lootedVeins`), `systems/raiding.gd`, `data/factions.json`, `CODEMAP.md`. REFERENCE §1.11 "Faction war", §3.1 "War and weariness".

**Status:** ready-for-agent

- [x] Establishment doctrine overrides in data
- [x] Veins taken from the Conclave are prioritised as retake targets within the configured delay (test)
- [x] Conclave war-raid cadence tighter than baseline over N days at war (test, capped loop)
- [x] REFERENCE updated
