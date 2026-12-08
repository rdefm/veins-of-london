# 03 — Faction war squads

**What to build:** War raids on the player field squads that match each faction's doctrine, in both defend fights and guard repel odds: **Collective** many weak fighters; **Firm** and **Guild** mid-sized, stronger; **Conclave** high-level fighters; **Network** a normal squad for regular raids plus a large HQ squad (data only here, used by ticket 08). Squad size and level offset are doctrine values (TBD). Level = the vein fight's usual level + offset, clamped to the level range.

**Decisions:**
- Item kits are NOT changed: war raiders use the existing attack raid kit and raider-kit rules (listed quantity, capped by holdings and 2 per raider). The unused doctrine `itemTier` field is removed.
- Guard repel uses flat penalties: chance − perRaider × (size − 1) − perLevel × level offset, floored at 0 (both TBD, data). A negative offset raises the chance.
- A raid must carry a war-raid marker from the war plan through to its outcome; non-war raids are unchanged.

**Blocked by:** None — 01 is complete.

**Relevant files:** `systems/combat.gd` (`start_defend_vein`, `generate_raid_enemy`), `systems/raiding.gd` (`queued_raid_attempts`, `_guards_repel_defend_raid`), `systems/faction_ai.gd` (`_commit_war_raids`, `_queue_vein_raid`), `data/factions.json` (`warDoctrine`), `data/constants.json`. REFERENCE §1.11 "War doctrine", §3.7b Table 2, §3.12 "Unfought repel".

**Status:** ready-for-agent

- [ ] Defend fight against a war raid uses the attacker's doctrine squad size and level offset
- [ ] Guard repel odds apply the flat size/level penalties
- [ ] `itemTier` removed from data and REFERENCE; raider kits unchanged
- [ ] Network doctrine has an HQ squad (size, level offset; TBD)
- [ ] Non-war raids unchanged
- [ ] Tests per faction for size/level; repel penalty; non-war raid unchanged
- [ ] REFERENCE.md updated (values TBD)
