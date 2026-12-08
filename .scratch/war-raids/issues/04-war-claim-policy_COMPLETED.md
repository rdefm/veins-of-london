# 04 — War claim policy

**What to build:** What a successful war raid on a player vein does depends on doctrine: **Firm** and **Guild** loot only (Firm claims rarely, TBD chance; it focuses on raiding the same veins again); **Conclave** and **Collective** claim every vein they win (subject to terroir odds); **Network** follows doctrine (TBD). Loot and claim reporting reuse the existing key-member hit/miss lines and logs.

**Blocked by:** 01 — War doctrine + regular war raids.

**Relevant files:** `systems/raiding.gd` (`roll_raid_odds`, `transfer_player_vein_to_faction`, raid harvest), `systems/faction_sim.gd` (raid harvest), `systems/faction_ai.gd` (`report_player_move`). REFERENCE §3.12, §1.8 `conquerThreshold`.

**Status:** ready-for-agent

- [ ] Successful war raid outcome (loot vs claim) follows the attacker's doctrine claim policy
- [ ] Firm re-targets veins it has looted (repeat raiding) rather than claiming
- [ ] Weariness/intel/grudge side effects unchanged for loot vs claim
- [ ] Tests: per-faction outcome on a guaranteed-success raid
- [ ] REFERENCE.md §3.12 updated
