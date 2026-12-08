# 05 — Search, filters and sort in the event tree

**What to build:** A search bar at the top of the event tree to find a specific event fast. It matches event id, title, notes and every variant's filename — case-insensitive, substring ("mile" finds `mile_end_yard`). It filters live as you type; events matching only through a variant filename auto-expand to show it. Esc or a ✕ button clears it; the search text survives reload.

Alongside it: filter by status (any category at a chosen status, e.g. "writing: review"), filter by has-variant-kind (P / S / L / D), and sort by id or by most recent edit. Search and filters combine.

**Blocked by:** 02 — Event tree sidebar (read-only); 03 — Event statuses + bare events

**Relevant files:**
- `tools/storyboard.html` — event tree (ticket 02), registry/statuses (ticket 03), existing localStorage usage for remembered selection (`remembered()`)
- `tools/test_storyboard.js`

**Status:** ready-for-agent

- [ ] Pure matcher/filter/sort function (query + filters + sort → visible events with which to expand) unit-tested, incl. filename-only match, empty query, combined filters
- [ ] Search bar at top of the tree, filters as you type, Esc/✕ clear
- [ ] Search text, filters and sort persist across reload
- [ ] Empty result shows a clear "no matches" line
- [ ] Matcher is reusable by the quest planner picker (ticket 06)
- [ ] `node tools/test_storyboard.js` passes
- [ ] Human on-device check listed in the report
