# 06 — Bank.credit / Bank.debit

**What to build:** One call each to add or remove player cash. Each one writes Reynard's bank log entry and does the business-stats tally where today's callers do. Neither one clamps. Today callers check affordability before they debit, so `debit` asserts (debug) or refuses when cash would go negative, and it never moves less than asked. Each call takes exactly the `Rng` draws today's direct-write + `Bank.record()` pair takes (one per record, `bank.gd:16`), so a migrated caller leaves the seeded RNG stream unchanged. Each call can also move cash without writing a log entry (no record, no draw). That covers today's unlogged cash changes until each is approved for logging. No existing caller changes yet (expand step of an expand–contract refactor). Review §2.2.

**Blocked by:** None — can start immediately.

**Relevant files:** `systems/bank.gd` (`record`, `LOG_CAP`), `systems/business_stats.gd` (`record_revenue`, `record_expense`), `autoload/GameState.gd` (`bankLog`, `nextBankId`), `tests/test_bank.gd`, `CODEMAP.md`. Source: `.scratch/arch-review-dec2026/architecture-review-dec2026.md` §2.2

**Status:** ready-for-agent

- [ ] Credit and debit covered by tests; debit past zero asserts/refuses, never clamps
- [ ] Test: a credit/debit takes the same number of `Rng` draws as `Bank.record()`
- [ ] Unlogged move covered: cash changes, no log entry, no draw
- [ ] Log entries identical in shape to today's `Bank.record()` output
- [ ] CODEMAP row for bank updated
- [ ] Syntax check clean; tests pass
