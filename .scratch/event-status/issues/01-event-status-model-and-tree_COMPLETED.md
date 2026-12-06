# 01 — Event status model and left-hand list

**What to build:** Each event carries one set of statuses, kept in the event registry: Writing, Art, Choices, Observations (n/a, todo, doing, review, done) and QA (Y/N, no n/a). Implemented is no longer stored (ticket 04 computes it). The left-hand event list's status tiles, status filter dropdown and search all use this set: Y/N categories toggle on tap instead of cycling. Existing registry data converts on load/save: writing and art keep their values, old qa done → Y, anything else → N, the stored implemented field is dropped. An unset status reads todo (Y/N: N); there is no separate "blank" state.

**Blocked by:** None — can start immediately.

**Relevant files:**
- `tools/storyboard.html` — registry model (`REG_CATEGORIES`, `regStatuses`, `regSetStatus`, `regEnsure`, ~2387), `PLAN_STATUSES` (~1891), `eventMeta` tiles (~6070), `statusTile` / `openStatusPicker`, `eventFilterOpts` / `eventFilter` status filter (~2460), `syncTreeFind` status options (~5995)
- `tools/test_storyboard.js` — registry and eventFilter tests (~3880–4000)
- `.scratch/events/registry.json`

**Status:** ready-for-agent

- [ ] Registry model has Writing, Art, Choices, Observations (5-state) and QA (Y/N); no stored implemented
- [ ] Old registry values convert as above (tested)
- [ ] Left-hand list tiles edit the new categories; QA toggles Y/N
- [ ] Status filter offers the new categories (and QA Y/N); stored filters with old categories are cleaned, not broken
- [ ] `node tools/test_storyboard.js` passes (bar any failure that also fails on main before the change)
- [ ] Human on-device check listed in the report
