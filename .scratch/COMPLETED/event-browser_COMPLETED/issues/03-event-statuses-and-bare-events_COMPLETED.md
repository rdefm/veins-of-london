# 03 — Event statuses + bare events

**What to build:** Each event in the sidebar tree gets status tiles for four categories — **writing**, **art**, **implemented**, **QA** — using the quest planner's status set (n/a, todo, doing, review, done) and the same tile interaction (tap to cycle, hold to pick). Status dots show on the collapsed event row. Each event also has an editable title and notes.

A "New event" button creates a bare event (id + title, no variants) — e.g. for a premise not yet written up. Events persist when all their variants are gone. Deleting the event itself (its registry entry) is offered only once it has no variants.

Storage: `.scratch/events/registry.json`, shape `{events: [{id, title, notes, statuses: {writing, art, implemented, qa}}]}`. An event discovered on disk but missing from the registry is written into it on its first status/title/notes edit. New event ids must be unique and valid event ids.

**Blocked by:** 02 — Event tree sidebar (read-only)

**Relevant files:**
- `tools/storyboard.html` — `PLAN_STATUSES` / `planCycleStatus` (~1813, ~2024), quest status tiles + hold-to-pick (~8950, ~9218), `STATUS_LABEL` (~8860), event tree from ticket 02
- `tools/test_storyboard.js`

**Status:** ready-for-agent

- [ ] Pure registry functions (parse/serialise, set status, set title/notes, add bare event, remove event only when variant-less, validate id) unit-tested
- [ ] Status tiles on the expanded event; dots on the collapsed row; tap cycles, hold picks
- [ ] Title/notes editable and saved to the registry
- [ ] New event creates a bare event that shows in the tree; duplicate/invalid ids refused with a message
- [ ] Delete event disabled while it has variants
- [ ] Registry edits survive reload; unknown fields in the file are preserved
- [ ] `node tools/test_storyboard.js` passes
- [ ] Human on-device check listed in the report
