# 13 — Secret offers rework

**What to build:** Secret offers become a tiered, readable lever. Every offerer's prizes run tip → goods → vein, unlocking at personal relation 40 / 60 / 80 respectively (best unlocked tier available is offered). Accepting no longer lowers the player's relation with the faction (only the player's own subsequent acts do, e.g. taking a vein via existing rules); it still raises the player's personal relation with the offerer, the offerer's standing, and lowers the leader's. The offer card is spoken by the named offerer (speaker visible), prose matches the prize actually offered, and makes clear that helping them raises their regard for the player and helps them toward leading their faction. Replace all placeholder notice/card prose; write it to PROSE.md.

**Blocked by:** None — can start immediately.

**Relevant files:** `systems/key_members.gd` (`can_offer`, `offer_prize`, `_prize_available`, `accept_offer`), `data/faction_incidents.json` (`inc_secret_offer`, `offerAt`, `offerRelationHit`, personal block), `data/factions.json` (`offerPrizes` on every lieutenant/speaker), `data/events/inc_secret_offer.json`, `systems/faction_incidents.gd` (`_trigger_secret_offer`), `systems/events.gd` (`accept_secret_offer`), `tests/test_key_members.gd`, `CODEMAP.md`. REFERENCE §3.10 "Key members", §3.1f Faction incidents.

**Status:** ready-for-agent

- [ ] Tier thresholds (40/60/80) in data; `offerPrizes` order tip, goods, vein for every contender
- [ ] Faction relation hit on accept removed (data + code); personal relation and standing effects kept
- [ ] Offer card has the offerer as speaker; per-prize card text (event variant or prize-keyed text)
- [ ] Card prose states the leadership/relationship stakes, in tone per CONTENT-GUIDE
- [ ] Tests: tier selection by relation, no faction-relation change on accept, correct prize delivered
- [ ] All prose in PROSE.md §13, flagged PROSE-REVIEW
