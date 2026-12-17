# 07 — Establishment profile for the Conclave

**What to build:** Fighting the Conclave early should feel like taking on the establishment. Add a data-driven "establishment" profile (only the Conclave has it for now) that: raises guard levels and guard counts on its veins and HQ stockpile, and makes it far harder to force to peace — its war-weariness peace thresholds rise well above other factions' (today its acceptPeace is the lowest of all, 30). All values in data; REFERENCE documents them (TBD-marked where the human hasn't fixed numbers).

**Blocked by:** None — can start immediately.

**Relevant files:** `data/factions.json` (conclave `weariness`, muscle/guard blocks), `systems/muscle.gd` (`faction_guards_at`, faction guard levels), `systems/faction_sim.gd` (`stockpile_guard_target`, `stockpile_guard_weight`), `data/vein_security.json`, `systems/faction_ai.gd` (`weariness`, peace acceptance), `systems/diplomacy.gd`, `CODEMAP.md`. REFERENCE §1.6, §1.8, §3.1e Warmonger, "War and weariness".

**Status:** ready-for-agent

- [ ] `establishment` block in Conclave data: guard level bonus, guard count multiplier, peace threshold overrides
- [ ] Conclave veins and stockpile field more and higher-level guards than an equivalent non-establishment faction (test)
- [ ] Conclave accepts/offers peace only at the raised weariness lines (test)
- [ ] Other factions unchanged (existing tests green)
- [ ] REFERENCE updated
