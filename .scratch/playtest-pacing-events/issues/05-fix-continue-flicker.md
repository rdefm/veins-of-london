# 05 — Fix the continue-tap flicker

**What to build:** Tapping continue in an event moves to the next card with no visible flash or blank frame. Exact scope is set by ticket 04's diagnosis. Update this file with it before starting.

**Blocked by:** 04 — Diagnose the flicker on the continue tap.

**Relevant files:** To be filled in by 04 (expected: `scenes/screens/event.gd`).

**Status:** needs-info

- [ ] Fix addresses the root cause recorded in 04 (not a cosmetic mask)
- [ ] Regression test where headlessly testable
- [ ] Syntax check clean; `scripts/run_tests.sh` passes
- [ ] Human on-device check: tap through several events (image changes, same image, into options); no flicker
