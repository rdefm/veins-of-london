# 09 — Collective vein sell-off

**What to build:** When the Collective claims a vein in a war raid and its ore type isn't `life` or `emotion`, it sells the vein to the **highest-bidding faction**. Each faction's bid is the vein's value skewed up for its primary/secondary ore (`raidBias`-style multipliers, TBD) and capped by its resources; factions at war with the Collective don't bid. The sale is logged and reported in the Ticker/activity log; turf recomputes as normal.

**Blocked by:** 04 — War claim policy.

**Relevant files:** `systems/vein_trade.gd` (quote/sale), `systems/factions.gd` (`vein_value`, `lost_vein_value`), `systems/faction_ai.gd` (activity log), `systems/turf.gd`, `data/constants.json` (`raidBias`), `data/factions.json` (primary/secondary ore). REFERENCE §3.1 "Escalation" (raidBias), §3.12.

**Status:** ready-for-agent

- [ ] Claimed non-life/emotion vein transfers to highest bidder; cash moves between factions
- [ ] Bids skewed by bidder's primary/secondary ore; no bid if at war with the Collective or unaffordable; no buyer → Collective keeps it
- [ ] Log + headline lines (PROSE-REVIEW)
- [ ] Tests: highest bidder wins, ore skew changes winner, life/emotion kept
- [ ] REFERENCE.md updated
