# 02 — Fix the observations sheet layout

**What to build:** The observations sheet on the event screen currently fills the whole screen, covers the ticker header and renders body text oversized, so roll lines wrap and the list is hard to scan (screenshot from playtest: shop raid observations). Make it a bottom sheet capped at ~60% of screen height that scrolls internally and never overlaps the ticker. Observation body text matches event-card body size; the "Rolled N + M = T · needed X+ ●●" line is smaller, dimmer and stays on one line; the ? (modifier) and ↻ (re-roll) buttons shrink to fit alongside the text without squeezing it. First establish whether this is a regression (check the commit that added the ? modifier modal and nearby event-screen changes) and fix the cause rather than layering overrides.

**Blocked by:** None — can start immediately.

**Relevant files:** `scenes/screens/event.gd` (`_open_observation_sheet`, `_build_observation_row`, roll-line formatting, `EXPLAIN_CHIP_FONT_SIZE`), `scripts/ui.gd` / theme files for shared sizes, `docs/ui-vision.md`. REFERENCE §3.9d "Observation". Commit `83c1233f` (? modal for observation modifiers) is the first suspect.

**Status:** ready-for-agent

- [ ] Cause identified and stated in the report (regression commit or original layout)
- [ ] Sheet height capped ~60% of viewport, scrolls internally, ticker always visible
- [ ] Body text at event-card body size; roll line smaller/dimmer, single line at phone width
- [ ] ? and ↻ buttons smaller; text column no longer squeezed
- [ ] Existing observation/event-screen tests green; add a headless layout assertion where cheap (sheet height ≤ cap)
- [ ] On-device QA block in report (open observations on a raid with 4+ rows, check ticker, wrapping, buttons)
