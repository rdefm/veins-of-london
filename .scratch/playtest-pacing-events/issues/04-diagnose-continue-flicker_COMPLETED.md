# 04 — Diagnose the flicker on the continue tap

**What to build:** Sometimes tapping the bottom-right continue button in an event makes the screen flicker for a split second. No known pattern (not tied by the playtester to image changes, same-image cards, or the step into options). Find the root cause from the code: e.g. the card content being freed and rebuilt in one frame vs the next, the image texture being swapped or reloaded even when unchanged, a full screen re-render on `state_changed`, tweens restarting, or layout settling a frame late. Use the diagnosing-bugs approach; a headless repro is a plus (frame-by-frame node tree / visibility / texture assertions) but not required. Output a short write-up of the cause and the proposed fix, added to this ticket file, and fill in ticket 05's scope. No production code change in this ticket.

**Blocked by:** 03 — Remove the prompt caption above choice options (same render path; removes a confounder).

**Relevant files:**
- `scenes/screens/event.gd` — continue/advance handler, card render/rebuild, image frame, `_populate_card_text`, any `queue_free()` + rebuild of the card on advance
- `systems/events.gd` — advance path and `EventBus` emits on advance
- `autoload/EventBus.gd` — `state_changed` / `mark_changed`
- Screen host / router that re-renders screens on `state_changed` (see `CODEMAP.md`)

**Status:** ready-for-agent

- [x] Root cause identified with evidence (code path + why it produces a visible frame), written into this file
- [x] Ticket 05 updated with the concrete fix scope and acceptance criteria
- [x] Any diagnostic instrumentation removed; working tree otherwise unchanged

## Diagnosis

**Cause (strong, not yet confirmed on-device):** `run/low_processor_mode=true` (project.godot, added by e14d6f6e, perf-cleanup 03) with the GL Compatibility renderer on Android. Upstream: https://github.com/godotengine/godot/issues/85190 (open; reported on 4.1/4.2, comments not readable, 4.7 status unknown): random flicker when the screen content changes. Older 3.x reports attribute it to Android swapping buffers on frames the engine didn't draw, showing a stale or black buffer. In low-processor mode a continue tap draws a single new frame, then nothing, so this fits "random, split second, no pattern".

**Evidence against the game's render path:** windowed desktop harness, real mouse taps, every drawn frame captured via `RenderingServer.frame_post_draw` across prologue_cold_open, prologue_pub, prologue_james_meeting, prologue_buyer, james_experiment (bottom safe-area inset zeroed, a desktop artefact). Card-to-card taps went old frame -> new frame: no blank, half-laid-out or textureless frame, including image changes and option steps. So:
- `_refresh_vn_card` queue_free + rebuild (`scenes/screens/event.gd`): old card is gone and layout settled before draw.
- Texture swap: set in the same frame; a synchronous load can stall but not blank.
- Screen re-creation: `advance()` only calls `mark_changed()`; one rebuild per tap.

**Not covered:** touch input, Android GPU/compositor, Web export. Which platform the playtester saw it on is unconfirmed; this diagnosis assumes Android.

**Proposed fix:** turn low-processor mode off on Android only (ticket 05). Confirm by on-device A/B.
