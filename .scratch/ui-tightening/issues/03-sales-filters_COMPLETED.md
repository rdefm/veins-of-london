# 03 — Sales faction and ore filters

**What to build:** A filter bar at the top of BizBrief › Manage › Sales with two pickers: faction (factions the player has met, plus "All") and ore type (time, physics, life, fate, emotion, plus "All"). One filter is shared by the My contracts and Exchange sub-tabs (switching keeps it) and narrows active contracts, history, offers and the "Who wants what" board. The ore filter matches raw ore of that type and any item with that ore among its recipe ingredients — an item made from several ores shows under each. The filter is view state only: kept for the session, never written to GameState or the save. An empty result shows a short "nothing matches" line.

**Blocked by:** 02 — Tighten Manage to the Brief's type scale (bar is laid out at the new scale).

**Relevant files:** `systems/exchange.gd` (add a pure read-only "does this good/request match ore X / faction Y" helper; reuse `Offers.small_counterparty`'s ingredient-ore logic or `Contracts.request_lines`), `systems/offers.gd`, `systems/contracts.gd` (`request_lines`, `active_contracts`), `scenes/phone_apps/bizbrief_app.gd` (`_build_sales`, `_build_exchange`, `_build_wants`, `_build_my_contracts`, sales history), `data/recipes.json` (`ingredients`), `tests/test_exchange.gd`, `tests/test_phone_bizbrief.gd`. REFERENCE §3.10 "Who wants what".

**Status:** ready-for-agent

- [ ] Faction picker lists only met factions + All; ore picker lists the 5 canonical ores + All.
- [ ] Faction filter narrows contracts/offers by buyer and the Who wants what board to that faction's row.
- [ ] Ore filter keeps ore goods of that type and items whose ingredients include it; multi-ore items appear under each of their ores.
- [ ] Filter persists across My contracts ↔ Exchange and across refreshes in the session; not present in GameState/save.
- [ ] Matching logic lives in a system as a pure function with unit tests; the screen only holds the selection.
- [ ] Empty-result line shown when nothing matches; PROSE-REVIEW flagged for any new copy.
