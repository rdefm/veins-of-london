# 03 — Who wants what board

**What to build:** Exchange shows each faction the player has met, with relation and the goods it wants and how many, taken from the live sim. Deliveries visibly shrink the want. A Hostile faction shows as not taking proposals.

"Met" = the player has at least one of the faction's members as a contact. Weekly wanted quantity of a good = its shortfall under the faction's reserve (an item's reserve already includes a week's consumption), so deliveries can shrink it to 0; tag for balance.

**Blocked by:** 02

**Relevant files:** `.scratch/contract-exchange/mockup.html` (approved; layout and flow), `.scratch/contract-exchange/spec.md` (decisions and numbers); `systems/faction_sim.gd` (`reserve`, `held`, `traded_goods`), `systems/factions.gd` (`consumption_qty`), `systems/partners.gd` (`needed_good`), `systems/key_members.gd`, `systems/contacts.gd`, `scenes/phone_apps/bizbrief_app.gd`, `data/factions.json`, `docs/REFERENCE.md` §3.10 and §1.8, `CODEMAP.md`

**Status:** ready-for-agent

- [ ] A pure system query returns met factions and their wanted goods with quantities; the screen only renders it
- [ ] Unmet factions are absent; Hostile ones show the refusal line and no goods
- [ ] Each wanted good shows the London quote (ore per 10, items each)
- [ ] REFERENCE.md records the met and wanted-quantity rules; tests cover them

