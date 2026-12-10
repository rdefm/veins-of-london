# 14 — Golden save fixtures per supported version

**What to build:** Prep work for 15 and 16. A checked-in save fixture for each supported save version (16, 17, 18), each with a recorded expected post-load state. A test loads each one and compares it to its golden, so changes to backfill or migration can't silently alter what an old save becomes. Fixtures should exercise the migrated shapes (old arrears day count, pre-market, pre-holdings, retired screen ids, etc.). v16/v17 fixtures have to be produced by checking out the commit that last wrote that version and saving a warmed game there (use a worktree, not the main checkout). Record each source commit in the fixture's header or a README beside it. Store goldens as diff-friendly text, not binary. Review §2.6.

**Blocked by:** None — can start immediately.

**Relevant files:** `autoload/SaveManager.gd` (`SAVE_VERSION`, `MIN_SUPPORTED_VERSION`, `_migrate_*`, `_remap_*`), `tests/test_savemanager.gd`, `scripts/export_board_prose_golden.gd` (existing golden pattern), `git log -S "SAVE_VERSION :="` (to find each version's commit). Source: `.scratch/arch-review-dec2026/architecture-review-dec2026.md` §2.6

**Status:** ready-for-agent

- [ ] One fixture + golden per supported version, each with its source commit recorded
- [ ] Test fails if a golden's load result changes
- [ ] Tests pass
