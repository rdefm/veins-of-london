# 02 — One-off move of quest statuses onto events

**What to build:** A script, run once, that copies each quest's Writing, Choices, Observations and Art statuses onto every event listed under that quest, writing them into the event registry and overwriting what the registry held for those categories. If in doubt (missing or unrecognised quest status, event id that isn't valid), leave that status unset — it reads todo. Registry-only events not on any quest are untouched. The migrated registry is committed with the script. Questline files are not changed here (ticket 03 removes their statuses).

**Blocked by:** 01 — Event status model and left-hand list

**Relevant files:**
- new `tools/migrate_event_statuses.js` (+ a test; follow the `new Function` slice pattern `tools/test_storyboard.js` uses to reuse the planning model / registry functions from `tools/storyboard.html`)
- `tools/storyboard.html` — plan model (`parsePlan`, quest `statuses`, `events`, ~1889–2060), registry model (~2387)
- `.scratch/questlines/*.json` (read only), `.scratch/events/registry.json` (written)

**Status:** ready-for-agent

- [ ] Every event on a quest takes that quest's four statuses; doubtful values left unset
- [ ] Other registry fields (title, notes, QA, unknown fields) and events kept
- [ ] Script is idempotent (running twice changes nothing more); tested on a fixture
- [ ] Migrated `registry.json` committed; report lists counts (events updated, statuses left unset and why)
- [ ] `node tools/test_storyboard.js` passes
