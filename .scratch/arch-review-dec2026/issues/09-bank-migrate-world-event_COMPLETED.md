# 09 — Move world and event systems' cash writes onto Bank

**What to build:** Every player-cash change in the world and event systems (time_system, home, jobs, cultivating, economy, barometer, events, contact_texts, recipe_knowledge, sparring) goes through Bank credit/debit instead of a direct write plus a separate log call. Player-visible behaviour, amounts, log text and `Rng` draw order stay unchanged: the credit/debit call goes exactly where today's `Bank.record()` call is, relative to other rolls. Cash changes that write no bank log entry today are latent ledger gaps. Closing one adds an `Rng` draw and shifts every later seeded roll, so don't close any in this ticket. Migrate them as unlogged moves, list them in the ticket's Comments, and ask before changing them in a separate change. Review §2.2.

**Blocked by:** 06 — Bank.credit / Bank.debit

**Relevant files:** `systems/time_system.gd`, `systems/home.gd`, `systems/jobs.gd`, `systems/cultivating.gd`, `systems/economy.gd`, `systems/barometer.gd`, `systems/events.gd`, `systems/contact_texts.gd`, `systems/recipe_knowledge.gd`, `systems/sparring.gd`, `systems/bank.gd`. Find writes with `grep -nE '\["cash"\]\s*(\+=|-=|=[^=])'`. Source: `.scratch/arch-review-dec2026/architecture-review-dec2026.md` §2.2

**Status:** ready-for-agent

- [ ] No direct player-cash writes left in these files
- [ ] Ledger gaps (if any) recorded under Comments, not closed
- [ ] Seeded `scripts/sim_*.gd` outputs identical before/after
- [ ] `scripts/check_all.sh` clean; tests pass

## Comments

Ledger gaps (migrated as `logged = false`, not closed; ask before changing):
- `contact_texts.gd` reward cash: no bank entry.
- `sparring.gd` spar fee: no bank entry.

Verified: check_all clean, 5315 tests pass, sim_faction_economy seed=7 days=30 STATE_HASH identical before/after.
