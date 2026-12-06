# 04 — Delete a variant

**What to build:** Each variant line in the event tree has a delete (🗑) control. It opens a confirm dialog listing exactly which paths will be removed; on confirm they are hard-deleted (git is the undo) and the tree refreshes. The event itself stays, even if it now has no variants. (Decided: only a registered event stays; an unregistered one disappears with its last variant.)

What gets deleted:
- **proposal / draft of live** — its `.md` file (whole file, including any prose outside the JSON block)
- **storyboard** — its board folder under `.scratch/event-art/` (board.json, feedback, judgements, checklists). Uploaded images in `assets/reference-plates/` are NOT deleted.
- **live** — `data/events/<id>.json` only. Card art under `assets/events/<id>/` is NOT deleted.

If the variant is open with unsaved edits, the dialog warns about that first. If the deleted variant was the one open, the view falls back to another variant or an empty state without errors.

**Blocked by:** 01 — Storage: last-modified times + folder delete; 02 — Event tree sidebar (read-only)

**Relevant files:**
- `tools/storyboard.html` — storage `remove` (from ticket 01), `isDirty`, `boardDir` (~5605), proposal paths / `PROPOSALS_DIR`, `LIVE_PREFIX`, event tree from ticket 02
- `tools/storyboard_server.js` (write roots)
- `tools/test_storyboard.js`

**Status:** ready-for-agent

- [ ] Pure function: variant → list of paths to delete, unit-tested for all four kinds (storyboard → folder only; live → JSON only)
- [ ] Confirm dialog shows the exact paths; cancel deletes nothing
- [ ] Unsaved-edits warning when applicable
- [ ] After delete: tree refreshes, event remains, open view recovers cleanly
- [ ] Works on both folder and server backends
- [ ] `node tools/test_storyboard.js` passes
- [ ] Human on-device check listed in the report
