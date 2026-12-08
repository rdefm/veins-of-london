# 19 — War squads drawn from the faction guard pool

**What to build:** Every faction's war raid squad is drawn from its guard Reserve (`factions[id].muscle.reserve`) instead of conjured from doctrine. Guild fields its high-tier mercenaries, Collective its free L1 volunteers (ticket 07 pay/tiers).

**Decisions:**
- All factions.
- No spare guards: smaller squad; none: no raid.
- Failed raid (defend fight won by player, or guard repel): the raiding guards are injured (`Muscle.faction_injure`). Success: back to Reserve.

**Open (ask before building):** wartime Reserve target and hire rate (today 1-3 guards, 1 hire/day; a big raid day needs ~9-12); whether doctrine `levelOffset` and Conclave prep `levelBonus` still apply on top of guard level.

**Blocked by:** None.

**Relevant files:** `systems/faction_ai.gd` (`_commit_war_raids`, `_big_raid_moves`), `systems/raiding.gd` (`war_squad`), `systems/combat.gd` (`start_defend_vein`), `systems/muscle.gd` (faction counts, `faction_injure`), `systems/factions.gd` (`_next_hire_place`).

**Status:** needs-info
