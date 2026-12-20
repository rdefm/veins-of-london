# 04 — ToDo: hide completed questlines

**What to build:** In the ToDo app, questline pages that are finished (every questline, Act 2 included) are hidden from the carousel by default. A small "Show completed" toggle brings them back; it resets every session (view state, not saved). The Board page never counts as completed — it gets new targets each week — so it is never hidden. If the page the player last viewed is now hidden, the app opens on the first questline still in progress.

**Blocked by:** None — can start immediately.

**Relevant files:** `systems/todo.gd` (`get_pages` — finished ordering/done detection via `doneFlag`/`doneWhenAllDone`; `default_page_index`), `scenes/phone_apps/todo_app.gd` (carousel, dots, `_page_id`), `data/todo.json` (toggle copy), `tests/test_todo.gd`, `tests/test_phone_todo.gd`.

**Status:** ready-for-agent

- [ ] With the toggle off, no finished questline page (incl. Act 2) is in the carousel or dots; Board always is.
- [ ] Toggle on shows finished pages in their usual finished position; toggle off hides them again.
- [ ] Toggle state is not in GameState/save and is off at each new session.
- [ ] When the remembered page is hidden, the app opens on the first in-progress questline (or Board if none).
- [ ] Toggle copy lives in `data/todo.json`; PROSE-REVIEW flagged.
- [ ] Unit tests for page filtering + default page; phone test for the toggle.
