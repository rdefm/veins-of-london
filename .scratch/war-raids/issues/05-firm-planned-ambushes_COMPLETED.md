# 05 — Firm planned ambushes

**What to build:** At war, the Firm plants an **ambush** in the district of a raided vein: always on its big raid day, and with a TBD chance on regular raid days. If the player goes to defend that vein, they fight the ambush first. **Win:** back to the alarms menu with the raid still open, free to choose which raid to defend (including this one). **Lose:** the existing ambush-loss outcome, and that district's raid resolves undefended. **Prophet's Breath** active warns the player of the ambush and lets them avoid it (no ambush fight). The existing random district ambush (`maybe_trigger`) stays.

**Blocked by:** 02 — Big raid day; 03 — Faction war squads.

**Relevant files:** `systems/ambush.gd` (`resolve`, `due_today`, `forewarned_today`), `systems/raid_alarms.gd` (`defend`), `systems/raiding.gd` (`prepare_defend`), `systems/combat_prep.gd`, `systems/active_effects.gd`, `systems/turf.gd` (`ambush_chance`), `data/events/faction_ambush.json`, `scenes/phone_apps/alarms_app.gd`. REFERENCE §3.1d Ambush squads, §3.12.

**Status:** ready-for-agent

- [ ] War plan marks planned ambushes per raid (always on Firm big raid day, TBD chance otherwise)
- [ ] Defending an ambushed raid runs the ambush fight before the defend fight
- [ ] Win → returns to the alarms list, raid still open; lose → ambush-loss outcome + that raid resolves undefended
- [ ] Prophet's Breath: alarm row shows the ambush warning and defending skips the ambush
- [ ] Tests: win/lose paths, Prophet's Breath skip, alarm still open after a win
- [ ] REFERENCE.md §3.1d updated; human on-device check listed in report
