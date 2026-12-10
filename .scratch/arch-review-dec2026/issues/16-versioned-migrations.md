# 16 — Audit, prune and gate save migrations

**What to build:** For each `_migrate_*`/`_remap_*`, pin from git history the save version whose shape it repairs. Delete the ones whose origin is below `MIN_SUPPORTED_VERSION` (16). Gate the rest on `meta.saveVersion`, so they run only for older saves, then stamp the current version. A current-version save runs none. Migrations that can't be pinned (likely schema changes that landed without a version bump) stay in an always-run list, with a reason each. A rule written beside `SAVE_VERSION`: any change to the saved state's shape bumps it, and a migration is deleted once `MIN_SUPPORTED_VERSION` passes its version. No general ladder framework is needed for two version steps. Review §2.6.

**Blocked by:** 14 — Golden save fixtures; 15 — One generic default merge

**Relevant files:** `autoload/SaveManager.gd` (`_load_save_dict`, `_migrate_versions`, `_migrate_*`, `_remap_*`, `_check_save_version`), `tests/test_savemanager.gd`. Source: `.scratch/arch-review-dec2026/architecture-review-dec2026.md` §2.6

**Status:** ready-for-agent

- [ ] Each migration listed with its pinned version: deleted, gated, or always-run with a reason
- [ ] All goldens from 14 unchanged
- [ ] Test: current-version save runs zero gated migrations
- [ ] Tests pass
