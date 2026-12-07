# 04 — Diagnose the flicker on the continue tap

**What to build:** Sometimes tapping the bottom-right continue button in an event makes the screen flicker for a split second. No known pattern (not tied by the playtester to image changes, same-image cards, or the step into options). Find the root cause from the code: e.g. the card content being freed and rebuilt in one frame vs the next, the image texture being swapped or reloaded even when unchanged, a full screen re-render on `state_changed`, tweens restarting, or layout settling a frame late. Use the diagnosing-bugs approach; a headless repro is a plus (frame-by-frame node tree / visibility / texture assertions) but not required. Output a short write-up of the cause and the proposed fix, added to this ticket file, and fill in ticket 05's scope. No production code change in this ticket.

**Blocked by:** 03 — Remove the prompt caption above choice options (same render path; removes a confounder).

**Relevant files:**
- `scenes/screens/event.gd` — continue/advance handler, card render/rebuild, image frame, `_populate_card_text`, any `queue_free()` + rebuild of the card on advance
- `systems/events.gd` — advance path and `EventBus` emits on advance
- `autoload/EventBus.gd` — `state_changed` / `mark_changed`
- Screen host / router that re-renders screens on `state_changed` (see `CODEMAP.md`)

**Status:** ready-for-agent

- [ ] Root cause identified with evidence (code path + why it produces a visible frame), written into this file
- [ ] Ticket 05 updated with the concrete fix scope and acceptance criteria
- [ ] Any diagnostic instrumentation removed; working tree otherwise unchanged
