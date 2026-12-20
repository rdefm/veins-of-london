# 07 — Dossier: gift a key member, with member picker

**What to build:** Gifting on the dossier is one lever for the faction's key members instead of one per contact (mockup **Proposed B**, change 11). Its hint names each reachable key member with their known gift likes (the leader marked "in charge"; a member whose likes aren't known is listed without them). Gift → opens a new member picker sheet in the Register palette: one row per reachable key member (name, seat, likes or "Likes unknown") with a Choose → button, disabled with its reason when that member can't take a gift now. Choose → opens the existing gift menu with that member preselected. The gift menu itself is not changed here (its revision is a separate, later ticket).

**Blocked by:** 06 — Dossier: compact Actions block.

**Relevant files:** `systems/relation_levers.gd` (`_gift_levers`, `KIND_GIFT`), `systems/key_members.gd` (`contenders`, `leader_of`, `reachable`, member `seat`/`giftPrefs`), `systems/diplomacy.gd` (`can_gift`), `scenes/phone_apps/factions_app.gd` (`_pull_lever`), `scenes/modals/modal_registry.gd`, `scenes/modals/gift_modal.gd` (accepts `contactId`), new picker modal under `scenes/modals/`, `data/constants.json` (`factionPressure.levers` gift copy), `data/factions.json` (key member `seat`, `giftPrefs`), `.scratch/ui-tightening/dossier-mockup.html`, `CODEMAP.md`, `tests/test_relation_levers.gd`, `tests/test_phone_factions.gd`.

**Status:** ready-for-agent

- [ ] At most one gift lever per faction; hint lists reachable key members and likes per above.
- [ ] Gift → opens the picker; each row shows name, seat, likes; unavailable members are disabled with reason.
- [ ] Choose → opens the existing gift modal with that contact preselected; gifting works end to end.
- [ ] Picker is a screen-only view (no state writes); new copy in data, PROSE-REVIEW flagged.
- [ ] CODEMAP updated for the new modal; tests updated; full suite green.
