# 03 — Claiming after sneaking in means dealing with the guards

**What to build:** In the three generic raid events (vein raid, arches, shop), the sneak route currently lets the player claim a vein with no confrontation. Before the claim lands, add a final card modelled on the playground raid's "send a clear message" card: the guards will just retake the vein if you walk off, so you either fight them off or try to talk them into leaving. The talk-down is a social roll with a very low base chance (~10%), small bonuses from relevant observed ore, capped near 25%. Failure leads straight into the guard fight (same combat path the fight option uses). Harvest-and-leave on the sneak route is unchanged. Write all new prose into this batch's PROSE.md.

**Blocked by:** None — can start immediately.

**Relevant files:** `data/events/vein_raid.json` (`y_claim`), `data/events/raid_arches.json` (`a_claim`), `data/events/raid_shop.json` (`s_claim`), `data/events/raid_playground.json` (card `c14`, `c13`/`c19` as template), `systems/events.gd` (`claim_raid_vein`, `start_raid_combat` ops, roll checks), `systems/raiding.gd`, `tests/test_vein_raid_yard.gd`, `tests/test_raiding.gd`, `docs/writing-guide.md`, `docs/CONTENT-GUIDE.md`, `.scratch/faction-pushback/PROSE.md`.

**Status:** ready-for-agent

- [ ] Each sneak-route "Claim it" in the three events routes to a confrontation card instead of claiming directly
- [ ] Options: fight (→ raid combat → claim on win) / talk them down (social roll, base ~0.10, capped ~0.25 with observed-ore mods)
- [ ] Failed talk → fight with no extra choice; successful talk → claim
- [ ] Fight-route claims (`*_claim_a`) unchanged; harvest-and-leave unchanged
- [ ] Tests address cards by key: sneak claim reaches confrontation; talk success claims; talk failure starts combat
- [ ] New prose written to PROSE.md under §03 and flagged PROSE-REVIEW in report
