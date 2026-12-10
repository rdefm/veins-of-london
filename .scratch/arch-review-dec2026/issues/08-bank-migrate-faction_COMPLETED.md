# 08 — Move faction systems' cash writes onto Bank

**What to build:** Every player-cash change in the faction systems (faction_ai, diplomacy, partners, perks, player_moves, network_handler, harassment, guard_upkeep, muscle) goes through Bank credit/debit instead of a direct write plus a separate log call. Player-visible behaviour, amounts, log text and `Rng` draw order stay unchanged: the credit/debit call goes exactly where today's `Bank.record()` call is, relative to other rolls. Cash changes that write no bank log entry today are latent ledger gaps. Closing one adds an `Rng` draw and shifts every later seeded roll, so don't close any in this ticket. Migrate them as unlogged moves, list them in the ticket's Comments, and ask before changing them in a separate change. Review §2.2.

**Blocked by:** 06 — Bank.credit / Bank.debit

**Relevant files:** `systems/faction_ai.gd`, `systems/diplomacy.gd`, `systems/partners.gd`, `systems/perks.gd`, `systems/player_moves.gd`, `systems/network_handler.gd`, `systems/harassment.gd`, `systems/guard_upkeep.gd`, `systems/muscle.gd`, `systems/bank.gd`. Find writes with `grep -nE '\["cash"\]\s*(\+=|-=|=[^=])'`. Source: `.scratch/arch-review-dec2026/architecture-review-dec2026.md` §2.2

**Status:** ready-for-agent

- [ ] No direct player-cash writes left in these files
- [ ] Ledger gaps (if any) recorded under Comments, not closed
- [ ] Seeded `scripts/sim_*.gd` outputs identical before/after
- [ ] `scripts/check_all.sh` clean; tests pass

## Comments

- 20 cash writes migrated to `Bank.credit`/`Bank.debit` (faction_ai 4, diplomacy 1, partners 1, perks 3, player_moves 1, network_handler 1, harassment 2, guard_upkeep 5, muscle 1). All were logged already: no ledger gaps found.
- muscle.gd training now passes `EXPENSE_GUARD` to `Bank.debit` (same order: log, then expense).
- Sims: deterministic columns identical before/after; `fCash` column varies run-to-run even on identical code (pre-existing nondeterminism).
