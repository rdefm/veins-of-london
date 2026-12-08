# 03 — Faction war squads

**What to build:** War raids field squads that match each faction's doctrine, in both player defend fights and guard repel odds: **Firm** strong fighters with decent items; **Conclave** high-level fighters; **Collective** many weak fighters; **Guild** mid-level mercenaries with good items; **Network** a normal squad for regular raids plus a large, well-equipped force for its HQ raid (used by ticket 08). Squad size, level offset and kit tier are doctrine values (TBD), capped by the faction's holdings as raider kits are today.

**Blocked by:** 01 — War doctrine + regular war raids.

**Relevant files:** `systems/combat.gd` (`start_defend_vein`, enemy level), `systems/raiding.gd` (`resolve_defend_outcome`, guard repel), `systems/faction_sim.gd` (`raider_kit`, `settle_raider_kit`), `data/enemies.json`, `data/constants.json`. REFERENCE §3.7b Tables 1–5, §3.7 Raider kits, §1.8 `raidKits`.

**Status:** ready-for-agent

- [ ] Defend fight against a war raid uses the attacker's doctrine squad size, level offset and kit tier
- [ ] Guard repel odds account for squad strength
- [ ] Kit still capped by holdings; used units still settled from stock
- [ ] Non-war raids unchanged
- [ ] Tests per faction: squad size/level/kit tier match doctrine; kit capped by holdings
- [ ] REFERENCE.md §3.7b / §3.12 updated (values TBD)
