# 06 — Raid-day warning

**What to build:** The player can see a big raid day coming, TBD days ahead, from any of three sources: high intel on the attacker (TBD intel level), an active **Prophet's Breath**, or the Network's existing raid warnings product. The warning names the faction and day (and the targeted veins at higher intel, TBD), shows in BizBrief and arrives as a message (the faction's inside man or Archie). New lines are draft prose (PROSE-REVIEW).

**Blocked by:** 02 — Big raid day.

**Relevant files:** `systems/intel.gd` (`raid_warnings_active`, levels), `systems/network_handler.gd` (`buy_raid_warnings`), `systems/perks.gd` (`forewarning_active`), `systems/active_effects.gd`, `systems/daily_brief.gd`, `systems/key_members.gd` (`inside_man`), `data/daily_brief.json`, `data/constants.json`. REFERENCE §3.1 "Intel", "Network intel menu", §3.10 "Key members".

**Status:** ready-for-agent

- [ ] Forecast function: upcoming big raid days visible to the player given intel / Prophet's Breath / raid warnings
- [ ] BizBrief row + one message per planned raid day (not repeated daily)
- [ ] No warning without a source
- [ ] Tests: each source unlocks the warning; no source → none; lead time respected
- [ ] PROSE-REVIEW flagged for new lines; REFERENCE.md updated
