# 04 — Sell a vein to any faction, at ore-matched prices

**What to build:** Selling a vein today only offers the Collective as buyer. Let the player pick any faction not at war with them as the buyer from the sell-vein quote; factions at war with the player never buy. Price is the existing quote scaled by the buyer's interest in the vein's ore: best multiplier when it is the faction's primary ore, a smaller premium for its secondary ore, and ×1 for any other ore. Multipliers live in data. The quote screen shows each faction's offer so the player can compare. Existing sale side effects (tradeProgress, relation, wallet) apply to whichever faction buys.

**Blocked by:** None — can start immediately.

**Relevant files:** `systems/vein_trade.gd` (`SELL_FACTION_ID`, `quote`, `sell_to_faction`, `_sell`), `systems/vein_list.gd` (sell action, `veinSaleUnlocked`), sell_vein_quote modal under `scenes/`, `systems/economy.gd` (`toggle_sell_vein`), `data/vein_growth.json` (`veinSaleBaseUnits`), `data/factions.json` (`primaryOre`, `secondaryOre`), `CODEMAP.md`. REFERENCE §1.2 `data/vein_growth.json`, §3.13 London market.

**Status:** ready-for-agent

- [ ] Data: primary / secondary / other price multipliers (values TBD in REFERENCE unless human supplies)
- [ ] `quote` takes the buyer faction; per-faction quotes computed for the modal
- [ ] Quote modal lists every faction with its price; player picks one; sale goes to that faction
- [ ] Factions at war with the player are excluded from the buyer list (shown disabled with reason, or omitted) and `sell_to_faction` refuses them (test)
- [ ] Tests: primary > secondary > other price ordering; sale to non-Collective faction transfers the vein and credits cash
- [ ] On-device QA block in report
