# 15 — Leadership questline and the framework for quest-style offers

**What to build:** Some secret offers are jobs, not hand-overs. Accepting a quest-style offer adds a step to a new per-faction "leadership" questline section in the ToDo app. The step completes when the player plays its event (scouting a location, passing information, meeting someone). On completion the player receives the offer's reward and a message/card from the offerer saying it's done. Event choices can carry a "found out" roll: if it fires, the offerer loses 10 standing and the player's relation with that faction drops by 10. Ship the framework with one sample quest-style offer from Des.

**Blocked by:** 13 — Secret offers rework.

**Relevant files:** `systems/todo.gd` (`get_questline_sections`, pages), `systems/objectives.gd`, `data/objectives.json`, `systems/key_members.gd`, `systems/events.gd` (new ops: complete leadership step, found-out), `data/faction_incidents.json`, `data/events/` (sample offer), `scenes/phone_apps/todo_app.gd`, `docs/writing-guide.md`, `CODEMAP.md`. REFERENCE §3.10 "Key members".

**Status:** ready-for-agent

- [ ] Data shape for quest-style offers (offerer, event id, reward, found-out values) documented in REFERENCE
- [ ] Accept → ToDo step under the faction's leadership section; complete → reward + offerer "done" message
- [ ] Found-out effect: offerer standing −10, faction relation −10 (data)
- [ ] Sample Des offer playable end to end (test by card keys, capped walk)
- [ ] Prose in PROSE.md §15–17
