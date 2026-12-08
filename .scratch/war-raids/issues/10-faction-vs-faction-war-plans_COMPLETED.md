# 10 — Faction-vs-faction war plans

**What to build:** Faction pairs at war use the same war doctrine against each other, resolved in the simulation (no fights the player plays): regular raids and big raid days queued through rivalry resolution, claim policy, Collective sell-off, Conclave/Collective/Guild prep, Network stockpile HQ raid. No ambushes. Defender guards/security resolve each raid as rivalry odds do today.

**Blocked by:** 02 — Big raid day; 04 — War claim policy; 07 — War prep; 08 — Network HQ raid; 09 — Collective vein sell-off.

**Relevant files:** `systems/factions.gd` (`apply_rivalry_resolution`, `rivalry_success_chance`), `systems/faction_ai.gd` (war plans, `report_pair_move`), `systems/raiding.gd` (faction stockpile raids), `systems/collective.gd` (`firm_target_multiplier`), `systems/warmonger.gd`. REFERENCE §1.8 "Rivalry", §3.1 "War and weariness", §3.12 "Faction stockpile raids".

**Status:** ready-for-agent

- [ ] War plans created for faction pairs at war; raids resolve at ⑤c
- [ ] Doctrine claim policy, sell-off, prep and Network HQ (stockpile) raid apply between factions
- [ ] Collective–Firm hold and truces still block moves
- [ ] Tests: pair war produces raid days; claim vs loot per doctrine; truce stops the plan
- [ ] REFERENCE.md updated
