# 01 — HQ raid sends at least 3 raiders

**What to build:** A war enemy's HQ raid on the player always lands with at least 3 raiders, even when the player's home is lightly defended. Party size is the larger of the current strength rule (fewest spare guards reaching strengthRatio × HQ defence) and a data minimum (3). When the faction has fewer spare guards than the minimum, it hires temporary raiders to make up the number; temporary raiders exist only for that raid and are not added to the faction's standing muscle afterwards. The raid notice, daily brief row and raid forecast show the real party size. Faction-vs-faction HQ raids follow the same floor.

**Blocked by:** None — can start immediately.

**Relevant files:** `systems/faction_ai.gd` (`hq_party_size`, `_launch_hq_raid`, `_schedule_hq_raid`, `_queue_pair_hq_raids`), `systems/muscle.gd` (`faction_raider_levels`, `faction_draw_raiders`, `create_guard`), `systems/combat.gd` (`start_home_alarm_defend_combat`, `hqRaidBy`), `systems/home.gd` (`hq_raider_levels`), `systems/raid_forecast.gd`, `systems/daily_brief.gd`, `data/constants.json` (`hqRaid`), `CODEMAP.md`. REFERENCE §3.1 "HQ raid".

**Status:** ready-for-agent

- [ ] `hqRaid.minParty` (3) in data; REFERENCE §3.1 "HQ raid" documents the floor and the temp-raider top-up
- [ ] HQ raid party = max(strength-rule size, minParty); a faction whose strength rule returns 0 but can pay still raids with minParty
- [ ] Shortfall filled by temporary raiders (level rule documented in REFERENCE; marked TBD if not specified) that never join the faction's muscle
- [ ] Player-facing notice/forecast/brief show the party size actually fielded
- [ ] Tests: lightly defended home → 3 raiders; faction with 1 spare guard → 1 drawn + 2 temps, muscle count unchanged after the raid; strong home → strength rule still wins
- [ ] State stays pure data; save/load + Rewind round-trip with a scheduled raid
