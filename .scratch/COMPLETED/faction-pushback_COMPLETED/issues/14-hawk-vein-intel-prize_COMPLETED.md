# 14 — Hawk prize: intel on a weakly guarded vein

**What to build:** At the vein tier, a hawk offerer can instead hand over intel on a specific named vein of their faction with its security weakened (fewer guards and/or cameras off) so the player can raid or claim it more easily. The weakening lasts 3 days or until one raid on that vein, whichever comes first. The named vein shows the weakened state in raid events and on the Network Map. Taking the vein still costs faction relation through the normal raid/claim rules.

**Blocked by:** 13 — Secret offers rework.

**Relevant files:** `systems/key_members.gd` (new prize kind), `data/factions.json` (hawk `offerPrizes`), `systems/raiding.gd`, `systems/combat.gd` (`start_raid` guards), `data/vein_security.json`, `systems/intel.gd`, raid events using security/camera flags (`data/events/vein_raid.json` etc.), Network Map files per `docs/M1.5-NETWORK-MAP.md`, `CODEMAP.md`. REFERENCE §1.6 `data/vein_security.json`, §2.1 Vein dict, §3.10.

**Status:** ready-for-agent

- [x] New prize kind; hawks offer it at the vein tier (decide vs plain vein via data order)
- [x] Weakened-security record on the vein: expires after 3 days or first raid
- [x] Raid on that vein fields fewer guards / cameras off while active (test)
- [x] Network Map / vein info show the weakened state
- [x] Offer prose in PROSE.md §14
