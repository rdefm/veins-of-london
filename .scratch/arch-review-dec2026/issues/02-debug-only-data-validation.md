# 02 — Data validation only in debug builds

**What to build:** First, measure cold-boot cost with `Time.get_ticks_usec()` around `GameData.load_all()` and `validate()`, and report both. Then confirm `validate()`/`validate_tables()` only reports errors and never normalises or mutates tables. Any part that mutates stays unconditional. After that, `GameData._ready()` runs `validate()` only in debug builds (`OS.is_debug_build()`) and under tests/CI. Release builds trust the shipped data. Review §1.7.

**Blocked by:** None — can start immediately.

**Relevant files:** `autoload/GameData.gd` (`_ready` ~line 410, `validate` ~line 802, `validate_tables`, `get_errors` and its callers), `scripts/check_all.sh`, `scripts/run_tests.sh`. Source: `.scratch/arch-review-dec2026/architecture-review-dec2026.md` §1.7

**Status:** ready-for-agent

- [ ] Boot timings (load_all, validate) reported before the change
- [ ] Validators confirmed side-effect-free (or mutating part kept unconditional)
- [ ] Tests and `check_all.sh` still run validation and fail on a planted bad table
- [ ] Syntax check clean; tests pass
