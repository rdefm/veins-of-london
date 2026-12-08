# 20 — War raids: claim or strip by weighted odds

**What to build:** When a war raid succeeds, the attacker takes the vein or strips it and leaves it, by odds that differ per faction and shift with the situation. Each faction has its own base claim chance (Conclave and Collective often; Firm, Guild and Network rarely, none "never"). Claiming gets more likely when:

- the attacker has few veins compared with its own usual size (its starting vein count)
- the vein is valuable
- the defender mines a large share of that vein's ore (taking it breaks their hold)
- the ore is the attacker's primary or secondary

The final chance always stays between 5% and 95%. The vein-value factor **replaces** the site-richness (terroir tier) claim roll for war raids, so richness isn't counted twice. Applies to war raids on the player and between factions. Non-war raids are unchanged; shortfall steals always strip.

All base chances and modifier strengths are data, scalable up or down, and marked TBD placeholders for ticket 11. The player is never told why a faction claimed or stripped: no reason lines, no profile text.

**Blocked by:** None — can start immediately.

**Relevant files:** `systems/raiding.gd` (`rolls_war_claim`, `claim_chance`), `systems/factions.gd` (`_resolve_war_outcome`, `vein_value`, `DAY_ONE_ROSTER`), `systems/shares.gd` (`ore_share`), `data/factions.json` (`warDoctrine.claimPolicy`), `tests/test_faction_war.gd`, `tests/test_pair_war.gd`. REFERENCE §1.11 "War doctrine", §3.12 "War claim policy".

**Status:** ready-for-agent

- [x] Per-faction base claim chance and modifier strengths in data; no numbers in code
- [x] Each of the four factors raises the claim chance in the stated direction; final chance clamped 5–95%
- [x] War raids no longer use the terroir tier roll; non-war raids and shortfall steals behave as before
- [x] Same odds for raids on the player and on factions; Firm still returns to veins it stripped
- [x] Tests per factor, the clamp, and the unchanged non-war path
- [x] REFERENCE.md updated, values marked TBD
