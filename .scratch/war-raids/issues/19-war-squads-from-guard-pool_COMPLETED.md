# 19 — War squads drawn from the faction guard pool

**What to build:** Every faction's war **vein** raid is fought by real guards it employs, instead of a squad conjured from doctrine. This applies against the player and against other factions. Factions differ by guard levels (`muscleOdds`), numbers and kit, e.g. Guild fields high-tier mercenaries, Collective free L1 volunteers.

**Blocked by:** None.

## Decided by the user

- All factions. Raiders use the faction's existing guards, not only the extra wartime hires.
- Draw: Reserve (`factions[id].muscle.reserve`) first, then vein and stockpile guards, leaving at least 1 at each post. Injured guards can't go.
- Squad size stays `warDoctrine.squad.size`. Too few spare: smaller squad. None: no raid.
- Raiders are gone from their posts while the raid is out (weaker posts, and the player can exploit that). Survivors return where they came from. One guard is on one raid at a time.
- Failed raid (player wins the defend fight, or guards repel it): the raiding guards are injured (`Muscle.faction_injure`). Success: they return.
- Raider level = the guard's own level. Doctrine `squad.levelOffset` and prep `levelBonus` no longer apply to vein war raids.
- At war: the faction keeps 4 more guards than in peacetime and hires 2 a day instead of 1. Conclave prep extras stack on top.

## Defaults filled in by Claude (follow unless the user says otherwise)

- Draw order: highest level first within Reserve; then vein posts, least valuable vein first (`Muscle.faction_veins_low_to_high`), highest level first; stockpile last.
- A guard whose post no longer exists on return goes to Reserve.
- Guards leave their posts when the raid is queued and are held on the queued-raid entry as plain level/post data (STATE stays pure; save/Rewind safe). A raid dropped or skipped without a fight returns them uninjured.
- Away guards stay employed: counted in `faction_all_counts`, wages, and the hire target (no rehiring over them).
- A raider who left the fight by Wormhole is not injured (existing rule).
- Big raid day: queue as many raids as can be manned (most damaging first); pay only for those queued. The existing "can't afford the minimum" gate is unchanged. No guards at all: nothing queued, and the cadence is not consumed.
- Repel penalty (`war_repel_penalty`): per-raider term uses the actual squad size; per-level term uses (average raider level − 1).
- +4 raises the Reserve target. At peace this ticket adds no firing logic: the faction stops replacing down to the old target, and the existing Monday bill sheds guards it cannot pay. Smarter peacetime cuts: ticket 24.
- New numbers (+4, 2 hires) live in data, not code.
- Planned ambushes that use a war raid's squad field the same drawn guards.

## Out of scope

- HQ raids and `hqSquad` (ticket 22). Leave them as they are.
- Player bringing guards on raids (ticket 23).
- Non-war raids, shortfall steals, stockpile raids.

**Relevant files:** `systems/faction_ai.gd` (`_commit_war_raids`, `_big_raid_moves`, `_war_raid_candidate`, `_queue_vein_raid`), `systems/raiding.gd` (`war_squad`, `war_repel_penalty`, `_guards_repel_defend_raid`, `_start_defend_combat`, `resolve_raid_outcome`), `systems/factions.gd` (`apply_rivalry_resolution`, `_injure_rivalry_loser`, `_next_hire_place` and its hiring caller), `systems/combat.gd` (`start_defend_vein`, `generate_raid_enemy`), `systems/muscle.gd` (faction counts, `faction_injure`), `data/factions.json` (`warDoctrine`). Tests: `tests/test_faction_war.gd`, `tests/test_war_prep.gd`, `tests/test_pair_war.gd`, `tests/test_ambush.gd`. REFERENCE: "War doctrine", §3.12 "Unfought repel".

**Status:** ready-for-agent

- [ ] War raid squad = drawn guards, per draw order, 1 left at each post
- [ ] Defend fight fields those guards at their own levels
- [ ] Failed raid injures them; success returns them; no guard lost or duplicated across save/load
- [ ] No guards: no raid
- [ ] Faction-vs-faction war raids follow the same rules
- [ ] Wartime guard target +4 and 2 hires a day
- [ ] Tests; REFERENCE.md (and CODEMAP.md if responsibilities change) updated
