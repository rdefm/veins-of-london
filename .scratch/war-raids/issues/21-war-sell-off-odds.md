# 21 — War raids: keep or sell a claimed vein

**What to build:** After a war raid claim, the attacker either keeps the vein or sells it, by odds that differ per faction. Every faction can sell (today only the Collective does, and always for ores it doesn't use). Starting personalities: Conclave rarely, Collective often, Firm often, Guild rarely, Network very often.

- Primary ore is almost never sold, secondary rarely, other ores at the faction's own rate
- Low cash makes selling more likely
- Few veins compared with its own usual size makes selling less likely
- The final chance always stays between 5% and 95%
- Who buys and for how much is unchanged; if nobody can or will buy, the attacker keeps the vein

Applies to war claims from the player and from factions. All rates and modifier strengths are data, scalable up or down, TBD placeholders for ticket 11. The player is never told why a faction kept or sold: the existing sale log and headline stay, with no reason attached.

**Blocked by:** 20 — War claim odds (shared "usual size" and modifier shape).

**Relevant files:** `systems/factions.gd` (`sell_off_claimed_vein`, `sell_off_bid`, `_resolve_war_outcome`), `systems/raiding.gd` (`resolve_raid_outcome`), `data/factions.json` (`warDoctrine.claimPolicy.sellOff`), `tests/test_faction_war.gd`, `tests/test_pair_war.gd`. REFERENCE §1.11 "War doctrine", §3.12 "War sell-off".

**Status:** ready-for-agent

- [ ] Every faction has a sell rate in data, replacing the Collective-only on/off setting
- [ ] Ore type, low cash and few veins shift the chance in the stated direction; clamped 5–95%
- [ ] No buyer: attacker keeps the vein; bidding rules unchanged
- [ ] Works for claims from the player and from factions
- [ ] Tests per factor, the clamp and the no-buyer case
- [ ] REFERENCE.md updated, values marked TBD
