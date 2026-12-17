# 05 — Sell a vein through Soho

**What to build:** Add Soho as an alternative buyer on the sell-vein quote: an instant anonymous sale at ~70% of the base (×1) quote, with no relation change and no faction tradeProgress for the player. The vein is bought by one of the factions behind the anonymous market: the faction (not at war with the player) whose ore-matched quote from ticket 04 is highest, ties broken by data order. The player is not told which faction bought it. Available only once Soho is unlocked.

**Blocked by:** 04 — Sell a vein to any faction, at ore-matched prices.

**Relevant files:** `systems/soho.gd` (`is_unlocked`, config), `systems/vein_trade.gd`, `systems/vein_list.gd`, sell_vein_quote modal, `data/` Soho config, `CODEMAP.md`. REFERENCE §3.13.

**Status:** ready-for-agent

- [ ] Soho discount rate (0.70) in data
- [ ] Soho row on the quote modal when Soho is unlocked; hidden otherwise
- [ ] Sale pays cash, removes the vein from the player, changes no faction relation
- [ ] Sold vein transfers to the chosen faction (highest ore-matched quote, not at war, data-order tiebreak); rule in REFERENCE; tested
- [ ] Sale UI and messages never name the buying faction
- [ ] Any new strings in PROSE.md §05
