# 04 — Implemented comes from the game itself

**What to build:** Each event's Implemented status is Y when its live file exists in `data/events/` and its id is referenced by some other file under `data/` or `systems/` (its own live file doesn't count); otherwise N. It is read-only and shown in both the left-hand list and the quest sheet, with the list of files where the id was found so the human can check it. It is a text search, so it can miss runtime-built ids or match an id that only appears in a comment — the found-in list is what makes that checkable. It refreshes whenever the tool reloads files. Implemented appears in the left-hand status filter (Y/N) and in the Quest tab topline tally.

**Blocked by:** 03 — Quest tab shows and edits event statuses

**Relevant files:**
- `tools/storyboard.html` — directory reads (`fileNamesIn`, `fileNames` ~7839, `readText`), live list load (`liveEntries` ~5840, `liveEvents` ~8980), `currentTree` / `eventTree` (~4477), `eventMeta` (~6070), quest sheet event rows, `eventFilter` status filter, `planRollups`
- `tools/test_storyboard.js`
- `data/`, `systems/` (scanned, read only)

**Status:** ready-for-agent

- [ ] Pure function: (event id, live files, {path: text}) → {implemented, foundIn}; tested incl. self-reference ignored and no-live-file = N
- [ ] Shown read-only with found-in list in both places
- [ ] Filter and topline tally include it
- [ ] Scan doesn't block the UI noticeably on load
- [ ] `node tools/test_storyboard.js` passes
- [ ] Human on-device check listed in the report
