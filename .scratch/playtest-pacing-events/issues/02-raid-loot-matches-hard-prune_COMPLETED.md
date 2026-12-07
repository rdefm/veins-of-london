# 02 — Raid loot pays the same as a hard prune

**What to build:** Looting a faction vein in a raid currently clears only 3 growth points (`raidLootDefaultDepth`), with no hard-prune bonus and no roll — ~8 calc against ~84 for a hard prune on the same vein. Make raid loot an exact hard prune: depth = the hard-prune depth (24), the ×1.25 hard bonus, and the same 0.8–1.2 yield roll the player's own hard prune uses (so Rewind replays it via the normal Rng). The vein's growth drops by the same amount a hard prune would take. Retire `raidLootDefaultDepth` (constant, GameData field, docs) so there is one source of truth; the optional per-effect `depth` override on `loot_raid_vein` can stay if any event still needs it (none currently pass one).

**Blocked by:** None — can start immediately.

**Relevant files:**
- `systems/raiding.gd` — `loot_vein()` (~line 97)
- `systems/cultivating.gd` — `prune_yield`, `roll_prune_yield`, `prune_resulting_growth`
- `systems/events.gd` — `loot_raid_vein` op (~line 2219)
- `data/constants.json` — `raidLootDefaultDepth`
- `autoload/GameData.gd` — `RAID_LOOT_DEFAULT_DEPTH` field + loader entry
- `data/vein_growth.json` — `pruneHardDepth`, `hardPruneBonus`, `pruneYieldRollMin/Max`
- `data/events/raid_arches.json`, `raid_playground.json`, `raid_shop.json`, `vein_raid.json` — the 8 `loot_raid_vein` call sites (check any result text quoting amounts)
- `tests/test_raiding.gd`
- REFERENCE.md §3.4 Cultivating & pruning; raid loot wording wherever REFERENCE.md describes `loot_vein`

**Status:** ready-for-agent

- [ ] Raid loot qty falls within the hard-prune min–max range for the same vein (tested)
- [ ] Vein growth after loot equals growth after a hard prune (tested)
- [ ] `raidLootDefaultDepth` removed from data, GameData and REFERENCE.md; no remaining references
- [ ] Relation / intel / warmonger side effects of looting unchanged
- [ ] Syntax check clean; `scripts/run_tests.sh` passes
