# 15 — One generic default merge for save backfill

**What to build:** Old saves gain newly added state keys through one recursive merge from the new-game defaults, instead of about 25 hand-written per-slice backfills. Maps keyed by data ids (contacts, factions, veins, sites) keep their per-entry handling. Keys whose default is deliberately `null` (e.g. `phoneNav.selectedFaction`, `modal`) are never overwritten by the merge. Backfills that compute a value stay. Every old save loads to the same state as before. Review §2.6.

**Blocked by:** 14 — Golden save fixtures per supported version

**Relevant files:** `autoload/SaveManager.gd` (`backfill_defaults`, `_backfill_new_*_keys`), `autoload/GameState.gd` (`new_game_state`), `tests/test_savemanager.gd`. Source: `.scratch/arch-review-dec2026/architecture-review-dec2026.md` §2.6

**Status:** ready-for-agent

- [ ] All goldens from 14 unchanged
- [ ] Each deleted backfill shown redundant by a test
- [ ] Tests pass
