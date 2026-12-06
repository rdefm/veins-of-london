# 03 — Quest tab shows and edits event statuses

**What to build:** In the quest sheet, each event row shows the same status tiles as the left-hand list and edits the same registry record, so a change in either place shows in the other. Quests lose their own status tiles; questline files drop `statuses` per quest and `categories` (the four categories are fixed for every event). The questline topline summary in the Quest tab tallies "done" statuses across its quests' events. The quest map's status pips and its status filter use the events' statuses.

**Blocked by:** 02 — One-off move of quest statuses onto events

**Relevant files:**
- `tools/storyboard.html` — plan model: `PLAN_CATEGORIES`, `newQuestline`, `newPlanQuest`, `serialisePlan`, `parsePlan`, `validatePlan` (~1889–2060), `planRollups` (~2090), `planFilter` / `planSetStatus` / `planCycleStatus` (~2183); quest sheet status tiles and event rows (~9434, ~9450–9480), `statusTile` (~9723), map filter (~9759), map pips (~9798); `registryEdit`
- `tools/test_storyboard.js` — planning model tests (~3411+)
- `.scratch/questlines/*.json` (rewritten without `statuses` / `categories`)

**Status:** ready-for-agent

- [ ] Event rows in the quest sheet show and edit registry statuses; edit there → left-hand list updates, and vice versa
- [ ] Quest status tiles gone; questline files saved without `statuses` / `categories`; old files still parse
- [ ] Topline summary tallies done per event
- [ ] Map pips and status filter read event statuses
- [ ] `node tools/test_storyboard.js` passes
- [ ] Human on-device check listed in the report
