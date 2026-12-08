# 11 — War sim + balance pass

**What to build:** Run the faction economy and combat balance sims with war doctrine live (player and faction-vs-faction wars) and tune every TBD war value. Targets: a war feels big; a player with 3+ veins and no guards can't hold them by defending alone; the Firm raids most often; wars still end via weariness in a sane time; the faction economy doesn't collapse (vein counts, cash, holdings). Report findings and proposed values for human sign-off before pinning them in REFERENCE.md.

**Blocked by:** 01–10, 12, 13, 20, 21.

**Relevant files:** `scripts/sim_faction_economy.gd`, `scripts/sim_faction_economy_impl.gd`, `scripts/sim_combat_balance.gd`, `scripts/sim_combat_balance_impl.gd`, `data/constants.json`, `data/factions.json`. REFERENCE §1.11 "Faction war", §1.8 weariness thresholds, §3.7b tables.

**Status:** ready-for-agent

- [ ] Sim scenarios: player at war with each faction (0/1/3+ guards, 1/3/5 veins); faction pair wars
- [ ] Metrics: veins lost per war, raids/day, raid days, war length, weariness curve, faction cash/vein counts, defend-fight win rates per squad
- [ ] Proposed values + findings written up; human sign-off before REFERENCE.md TBDs are replaced

**Note (from ticket 01, human-requested):** war raids currently cost `moveCosts.veinRaid` (£500), same as the escalation raid. This MUST be explicitly reviewed and tuned here — e.g. the Collective (starting resources £200) may rarely afford to raid, against its "most days at war" doctrine.

**Note (from ticket 10, human-requested):** `constants.json` `factionRivalry` is false, so faction-vs-faction raids, pair war plans, pair war prep and pair HQ raids do NOT happen in the live game. `sim_faction_economy.gd` turns it on by default (`rivalry=1`). This ticket MUST end with an explicit human decision on turning it on in `constants.json`, backed by sim results with it on (compare `rivalry=0`).

- [ ] Human decision recorded on `factionRivalry` (on/off)

**Note (from tickets 20/21):** tune per-faction claim and sell-off chances and their modifier strengths; add metrics for claim vs strip and keep vs sell rates per faction.
