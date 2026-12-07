# 03 — Remove the prompt caption above choice options

**What to build:** On a choice card, after the player taps through the prompt text, the option step re-shows that prompt as a caption panel (`OptionCaption`) above the text frame. It often doesn't fit, overlaps the card image, and looks bad. Remove it entirely: the option step shows only the options. The player has already read the prompt on the previous tap. Remove the caption node, its expand/clamp state and helpers outright, rather than hiding them.

**Blocked by:** None — can start immediately.

**Relevant files:**
- `scenes/screens/event.gd` — `caption_text()` (~113), `_vn_caption` / `_vn_caption_label` / `_caption_expanded` / `_caption_card_key` vars (~26), caption build (~928), `_on_caption_input`, `_apply_caption_clamp`, `_refresh_caption` (~968) and its callers, `CAPTION_CLAMP_LINES`
- `tests/test_event_screen.gd` — caption tests to delete/replace
- `docs/ui-vision.md` — check for any caption spec to update

**Status:** ready-for-agent

- [ ] No `OptionCaption` node exists on the event screen in any card state (tested)
- [ ] Choice cards still show prompt text on the text step and options on the option step
- [ ] Caption tests removed or replaced; no dead caption code left
- [ ] Syntax check clean; `scripts/run_tests.sh` passes
- [ ] Human on-device check: choice card options show with nothing above the text frame, image unobstructed
