# 02 — Big raid day

**What to build:** A war plan builds up to a **big raid day** (every TBD days) on which the faction hits several player veins at once (TBD count, scaled by how many veins the player holds). All of that day's raids land as simultaneous raid alarms, so the player picks which to defend. Defending one uses their day, and the rest resolve against posted guards or go undefended. Without guards, a player with 3+ veins can't hold them all by defending in person. Regular (smaller) raid days continue between big ones.

**Blocked by:** 01 — War doctrine + regular war raids.

**Relevant files:** `systems/faction_ai.gd` (war plan), `systems/raiding.gd` (`apply_raid_resolution`, `prepare_defend`, `leave_undefended`, guard repel), `systems/raid_alarms.gd`, `scenes/phone_apps/alarms_app.gd`, `systems/alarm_presentation.gd`, `systems/daily_brief.gd`. REFERENCE §3.12 "Vein raiding", §3.8 (alarm-defend resolution), §1.6 guards.

**Status:** ready-for-agent

- [ ] War plan schedules a big raid day; the raids on it are queued together and resolve as same-day alarms
- [ ] Alarms app lists every raid of the day; defending one, the others still resolve by end of day via guards / undefended
- [ ] Undefended raids with posted guards use existing guard repel; without guards they resolve undefended
- [ ] Tests: big raid day queues N raids on N distinct veins; with 3 unguarded veins, defending one leaves 2 resolved against the player's odds
- [ ] REFERENCE.md documents raid-day scheduling (values TBD)
- [ ] Human on-device check listed in report (alarms list with several raids, defend one, others resolve)
