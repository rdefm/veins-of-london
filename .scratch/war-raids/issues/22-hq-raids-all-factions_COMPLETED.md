# 22 — HQ raids for every faction

**What to build:** Any faction at war can raid an enemy's HQ (a faction's stockpile, or the player's home) once it knows where it is and can field a raid party strong enough. Factions differ only by strategy data (guard tier, numbers, items); no faction-unique mechanic.

Decisions:
- Intel gate: the attacker needs stockpile-location intel on the target, the player included (faction vs faction already has this; vs player does not).
- Raiders come from the guard pool at their own levels, by ticket 19's rules. They replace `hqSquad`.
- Party strength must be at least 1.5x the HQ's defence (guard count, guard level, guard kit; HQ security where it already counts).
- vs player: keep 2 days' notice and the existing home-raid outcomes.
- Drop the `hqRaidAfterRaids` trigger and the +20% `oddsBonus`. No cooldown: the intel drop paces repeats.
- A faction stockpile already moves and sheds intel after any raid. The player's HQ doesn't move, but after a raid on it, won or lost, the raider's intel on the player drops below stockpile location.

**Blocked by:** 19 — War squads drawn from the faction guard pool.

**Relevant files:** `systems/faction_ai.gd` (`_hq_raid_due`, `_schedule_hq_raid`, `_queue_pair_hq_raids`), `systems/raiding.gd` (`faction_can_raid_stockpile`, `resolve_faction_stockpile_raid`), `systems/home.gd` (`land_hq_raid`), `systems/intel.gd` (`relocate_stockpile`), `systems/combat.gd` (home alarm defend), `data/factions.json` (`warDoctrine`). REFERENCE §3.1 "HQ raid", "Intel"; §3.12 "Faction stockpile raids".

**Status:** ready-for-agent

- [ ] Every faction can raid an enemy faction's stockpile or the player's HQ
- [ ] No HQ raid without location intel, vs player included
- [ ] Factions can actually reach that intel level on the player in play
- [ ] No HQ raid below 1.5x defence strength
- [ ] vs player: 2 days' notice; defend fight fields the real raiders with their kit
- [ ] Raider intel on the player drops after the raid
- [ ] `hqSquad`, `hqRaidAfterRaids`, `oddsBonus` removed from data and code
- [ ] Tests; REFERENCE.md updated
