# 12 — Buy dirt on a leader from the Network and leak it

**What to build:** The Network sells dirt on a faction's current leader. Buying it gives the player a dirt item/record for that faction; leaking it (from the dossier) drops the leader's standing by a data amount. Leaking may be traced back (chance in data): if traced, the player's relation with that faction drops. Not available against the Network's own leader. Price, standing hit, trace chance and relation hit in data.

**Blocked by:** 10 — Show the succession race.

**Relevant files:** `systems/network_handler.gd` (network menu, `_network_relation`), `data/constants.json` (`networkMenu`), `systems/key_members.gd`, `systems/intel.gd`, `scenes/phone_apps/factions_app.gd`, `CODEMAP.md`. REFERENCE §3.10 "Key members", Network sections.

**Status:** ready-for-agent

- [ ] Network menu entry to buy dirt on a named faction's leader
- [ ] Dirt stored as pure data; leaking consumes it and lowers that leader's standing
- [ ] Trace roll on leak; traced → relation hit with that faction
- [ ] Tests: buy, leak, trace success/failure (seeded), Network leader excluded
- [ ] REFERENCE updated; strings in PROSE.md
