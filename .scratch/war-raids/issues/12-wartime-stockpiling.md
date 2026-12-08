# 12 — Wartime stockpiling

**What to build:** A faction at war (with the player or another faction) builds up combat items. For each item in its attack and defend raid kits it has an authored per-faction war target (TBD). It crafts toward the target, does not sell those items below it, and buys from the market any it cannot craft. Buying may spend down to £0, never into debt (no other cash floor). The target applies from the day war starts; at peace targets revert and surplus sells off normally.

**Blocked by:** None — can start immediately.

**Relevant files:** `systems/faction_sim.gd` (`craft_target`, `craft`, item reserve, `_sell_surplus`, `_buy_shortfall`, `_buy`), `systems/faction_ai.gd` (`wars_of`), `data/factions.json` (`raidKits`, `craftTargets`). REFERENCE §1.8 `craftSkill`/`craftTargets`/`raidKits` and "Reserve", §3.1 rollover steps.

**Status:** ready-for-agent

- [ ] Per-faction war targets in data, TBD in REFERENCE.md
- [ ] At war: crafts to war target; does not sell below it
- [ ] At war: buys non-craftable kit items; cash never below £0
- [ ] Peace: targets revert, surplus sells
- [ ] Tests: craft, sell hold-back, buy, £0 limit, revert
- [ ] REFERENCE.md updated
