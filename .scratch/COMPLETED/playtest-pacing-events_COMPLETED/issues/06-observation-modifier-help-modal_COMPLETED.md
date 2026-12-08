# 06 — `?` modal for observation modifiers

**What to build:** In the Observe sheet, each ore row (time, life, physics, emotion, fate) shows a roll like "Rolled 34 + 3 = 37 · needed 40+", but nothing says what the +3 is. A breakdown exists but hides behind tapping the roll line, so nobody finds it. Replace that hidden toggle with a visible `?` icon on each ore row. Tapping it opens a modal for that ore: the natural roll, the target, and every modifier applied, each with its name, signed value and a one-line explanation of where it comes from and how to raise it. With no modifiers it says so. Explanation lines are keyed by modifier in data (no strings in code), drafted against CONTENT-GUIDE.md and flagged PROSE-REVIEW. Works the same in pick mode and in glimpse.

**Blocked by:** 03 — Remove the prompt caption above choice options (same file; avoids conflicts).

**Relevant files:**
- `scenes/screens/event.gd` — `_build_observation_row` (~528), `roll_line_text`, `mods_breakdown_text` (~522), `_open_observation_sheet`, existing `_context_modal` pattern (~745) to reuse for the modal
- `systems/observation.gd` — row building, `mods` entries (`label`, `delta`); every modifier source must carry a stable key for its explanation
- `data/constants.json` — `observation.explain`, `eventChecks.noModifiers`
- `autoload/GameData.gd` — loader for any new data keys
- `tests/test_event_screen.gd`, observation system tests
- REFERENCE.md §3.9d Observation; `docs/ui-vision.md` (modal styling); `docs/CONTENT-GUIDE.md`

**Status:** ready-for-agent

- [ ] Each ore row has a `?` control; the roll-line tap toggle and hidden breakdown label are gone (tested)
- [ ] Modal lists roll, needed, and each modifier with name, signed value and explanation, or the no-modifiers line (tested)
- [ ] Every modifier source the observation system can produce has an explanation in data; a data validation/test fails if one is missing
- [ ] Works for normal read, glimpse and pick-mode sheets
- [ ] REFERENCE.md §3.9d updated
- [ ] Syntax check clean; `scripts/run_tests.sh` passes
- [ ] PROSE-REVIEW: explanation lines flagged in report
- [ ] Human on-device check: `?` visible on each row, modal readable on phone width, closes cleanly
