# 07 — Move business systems' cash writes onto Bank

**What to build:** Every player-cash change in the business systems (business, contracts, board_meetings, archie_deals, vein_trade, soho) goes through Bank credit/debit instead of a direct write plus a separate log call. Player-visible behaviour, amounts, log text and `Rng` draw order stay unchanged: the credit/debit call goes exactly where today's `Bank.record()` call is, relative to other rolls. Cash changes that write no bank log entry today are latent ledger gaps. Closing one adds an `Rng` draw and shifts every later seeded roll, so don't close any in this ticket. Migrate them as unlogged moves, list them in the ticket's Comments, and ask before changing them in a separate change. Review §2.2.

**Blocked by:** 06 — Bank.credit / Bank.debit

**Relevant files:** `systems/business.gd`, `systems/contracts.gd`, `systems/board_meetings.gd`, `systems/archie_deals.gd`, `systems/vein_trade.gd`, `systems/soho.gd`, `systems/bank.gd`. Find writes with `grep -nE '\["cash"\]\s*(\+=|-=|=[^=])'`. Source: `.scratch/arch-review-dec2026/architecture-review-dec2026.md` §2.2

**Status:** ready-for-agent

- [ ] No direct player-cash writes left in these files
- [ ] Ledger gaps (if any) recorded under Comments, not closed
- [ ] Seeded `scripts/sim_*.gd` outputs identical before/after
- [ ] `scripts/check_all.sh` clean; tests pass

## Comments

No ledger gaps: every cash write in these six files already logged a bank entry; none migrated as unlogged.
Sims: sim_faction_economy STATE_HASH identical before/after. check_all clean; tests 5315/0.
Edge: credit/debit skip amount<=0 (no log, no Rng draw); soho zero case kept via Bank.record(0). Archie/board/vein sale amounts assumed >0.
