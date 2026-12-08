# 08 — Network HQ raid

**What to build:** At war, the Network runs regular raids, then after TBD raids (or days) hits the enemy's **HQ** with a large, well-equipped force (ticket 03's HQ squad). Against the player it is the existing home-raid chain with that squad and its existing loot outcomes. Against a faction it is a stockpile raid in force. It is announced through the raid-day warning sources (ticket 06) if available.

**Blocked by:** 02 — Big raid day; 03 — Faction war squads.

**Relevant files:** `systems/home.gd` (daily raid roll, `prepare_defend`, alarm-defend), `systems/raiding.gd` (stockpile raids, `stockpile_factor_mods`), `systems/faction_ai.gd` (war plan), `systems/combat.gd` (home defend squad), `systems/raid_alarms.gd`. REFERENCE §3.8 Home-raid event chain, §3.12 "Faction stockpile raids".

**Status:** ready-for-agent

- [ ] War plan schedules a Network HQ raid after its trigger
- [ ] vs player: home raid alarm with the Network HQ squad; existing outcomes
- [ ] vs faction: stockpile raid with HQ-force odds bonus (TBD)
- [ ] Tests: trigger timing, HQ squad size, loot outcomes
- [ ] REFERENCE.md §3.8 / §3.12 updated; human on-device check listed in report
