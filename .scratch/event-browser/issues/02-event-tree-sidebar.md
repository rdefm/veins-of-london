# 02 — Event tree sidebar (read-only)

**What to build:** Replace the storyboard tool's flat board dropdown (Storyboards / Proposals / Live events / Drafts of live events) with a collapsible sidebar tree: one row per **event**, keyed by its game id, with its **variants** underneath. Each variant line shows its kind, filename and last edit. Clicking a variant opens it in the existing editor/viewer, exactly as selecting it from the dropdown does today.

Grouping rules (event id = game id):
- **live** — `data/events/<id>.json`
- **draft of live** — a proposal whose draft carries `_liveSource` = id
- **proposal** — a `.scratch/writing-revamp/*.md` whose JSON block `id` = id (and no `_liveSource`)
- **storyboard** — a `.scratch/event-art/*/board.json` whose `eventId` = id

An event may have several variants of one kind (e.g. two proposals); each is listed separately. Last edit = file mtime; for a storyboard, the newest mtime anywhere in its board folder. Events listed in `.scratch/events/registry.json` with no variants on disk also appear (registry is read-only in this ticket; missing file = empty registry). Row shows id, title (from registry if set) and variant-kind badges (P / S / L / D).

Existing flows keep working and land under the right event: "Open live event" (making a working copy), "New board", proposal save/undo, the remembered last-open selection.

**Blocked by:** 01 — Storage: last-modified times + folder delete

**Relevant files:**
- `tools/storyboard.html` — `renderPicker` (~5663), `liveEventOptions` (~4257), board/proposal loading (~5435 `loadProposals`, ~5548), `selectBoard`, toolbar markup (~521)
- `tools/test_storyboard.js` (extracts pure sections between comment markers — put the grouping function in a pure section)
- `tools/promote_storyboard.js` (reads the same proposals; don't break it)

**Status:** ready-for-agent

- [ ] Pure grouping function: (live files, proposals, boards, registry) → events with variants, kinds and last-edit; unit-tested incl. multiple variants of one kind, draft-of-live vs proposal, registry-only events, a variant whose id matches no other
- [ ] Sidebar tree replaces the dropdown; events collapsible; each variant line shows kind, filename, last edit
- [ ] Clicking any variant opens the same view the dropdown opened before
- [ ] Open live / New board / save flows place their result under the correct event
- [ ] `node tools/test_storyboard.js` passes
- [ ] Human on-device check listed in the report
