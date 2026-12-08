# 06 — Quest planner event picker uses events

**What to build:** The quest planner's event picker stops listing "Storyboard drafts" and "Live events" as separate groups. It lists one entry per event id (from the same grouping as the event tree), with variant-kind badges showing what exists, and has the same search box as the event tree. Quests already linked to an event keep their link.

**Blocked by:** 02 — Event tree sidebar (read-only); 05 — Search, filters and sort in the event tree

**Relevant files:**
- `tools/storyboard.html` — quest planner event picker (~9080, `group("Storyboard drafts" ...)`, `group("Live events" ...)`), plan model (~1810), grouping (ticket 02), matcher (ticket 05)
- `tools/test_storyboard.js`

**Status:** ready-for-agent

- [ ] Picker lists one option per event id with variant badges
- [ ] Search box filters the picker with the shared matcher
- [ ] Existing quest → event links load and display correctly (no plan-file migration needed, or a tested one if it is)
- [ ] `node tools/test_storyboard.js` passes
- [ ] Human on-device check listed in the report
