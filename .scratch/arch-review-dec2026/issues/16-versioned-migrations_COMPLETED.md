# 16 — Audit, prune and gate save migrations

**What to build:** For each `_migrate_*`/`_remap_*`, pin from git history the save version whose shape it repairs. Delete the ones whose origin is below `MIN_SUPPORTED_VERSION` (16). Gate the rest on `meta.saveVersion`, so they run only for older saves, then stamp the current version. A current-version save runs none. Migrations that can't be pinned (likely schema changes that landed without a version bump) stay in an always-run list, with a reason each. A rule written beside `SAVE_VERSION`: any change to the saved state's shape bumps it, and a migration is deleted once `MIN_SUPPORTED_VERSION` passes its version. No general ladder framework is needed for two version steps. Review §2.6.

**Blocked by:** 14 — Golden save fixtures; 15 — One generic default merge

**Relevant files:** `autoload/SaveManager.gd` (`_load_save_dict`, `_migrate_versions`, `_migrate_*`, `_remap_*`, `_check_save_version`), `tests/test_savemanager.gd`. Source: `.scratch/arch-review-dec2026/architecture-review-dec2026.md` §2.6

**Status:** completed

- [x] Each migration listed with its pinned version: deleted, gated, or always-run with a reason
- [x] All goldens from 14 unchanged
- [x] Test: current-version save runs zero gated migrations
- [x] Tests pass

## Audit (pins from git history; v16 cut 2026-11-10, v17 11-20, v18 11-21)

- Deleted (added before v16, 2026-08-17..11-09): weekly_cadence, drop_delegation, owen_texts, player_model, key_member_standing, soho_unlock, drop_put_to_work_message, nadia_supply_order, vein_station_veins, remap_retired_screen_id/messages_list/lab_screen/notes_app, bare-number inventory branch, faction_holdings (holdings, oreStock, stockpile, kitBurns, shortfall, consumeAccrued, kit).
- Gated: `_drop_dials` (v16).
- Always-run: `_migrate_faction_muscle` (muscle-11, 11-11, after the v16 bump, no bump); `_migrate_observation_rolls` (12-05, after v18, no bump).
- Untouched, not named `_migrate_*`/`_remap_*`: `_strip_unowned_cultivator_veins`, `_backfill_vein_station_auto_feed`, `_fix_up_room_free_roles`.
