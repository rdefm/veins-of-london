# 13 — Int-type repair only for JSON sources

**What to build:** Loading a binary save skips the ~490-line float→int repair pass, including the repair over the event snapshots embedded in a save. Binary already keeps types exact. Disk saves are already binary, so this doesn't wait on the binary export. Legacy JSON saves and `VEIN1:` export strings (JSON inside) still get repaired. Review §1.5.

**Blocked by:** None — can start immediately.

**Relevant files:** `autoload/SaveManager.gd` (`_read_save_file`, `_write_save`, `import_string`, `_load_save_dict` ~line 215, `_restore_int_types` ~line 973, event snapshot loop ~line 1455, `_restore_round_combat_types`), `tests/test_savemanager.gd`. Source: `.scratch/arch-review-dec2026/architecture-review-dec2026.md` §1.5

**Status:** ready-for-agent

- [ ] Binary load of a warmed state, mid-event with snapshots, deep-equals the pre-save state, types included
- [ ] Legacy JSON fixture and `VEIN1:` import still load with ints restored
- [ ] Binary load time before/after reported
- [ ] Tests pass
