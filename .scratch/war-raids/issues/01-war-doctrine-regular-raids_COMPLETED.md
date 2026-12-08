# 01 — War doctrine + regular war raids

**What to build:** When a faction is at war with the player, it stops using the escalation menu's single `veinRaid` rung and runs a **war plan** instead: it raids player veins on its own cadence (most days at war see some raids). Each faction's war behaviour comes from a new per-faction **war doctrine** data block (all numbers TBD placeholders): raid cadence, raid-day interval, raids per raid day, squad size/level/item tier, claim policy, prep days, ambush chance, HQ-raid trigger. The Conclave, whose raid menu is empty today, raids only while at war and keeps making market moves (at war and otherwise). Outside a war, escalation is unchanged. War plan state is pure data (one entry per war, keyed by `warKey`), survives save/load and Rewind.

**Blocked by:** None — can start immediately.

**Relevant files:** `systems/faction_ai.gd` (`apply_escalation`, `update_wars`, `factionEscalation.queuedRaids`), `systems/raiding.gd` (`apply_raid_resolution`), `systems/partners.gd` (reads queuedRaids), `autoload/SaveManager.gd` (backfill), `data/constants.json` (`factionWar`, `raidBias`), `data/factions.json`, `CODEMAP.md`. REFERENCE §3.1 "Escalation", "War and weariness"; §1.11 "Faction war"; §1.8 raid/conquer thresholds.

**Status:** ready-for-agent

- [ ] Per-faction war doctrine block in data, every value marked TBD in REFERENCE.md (new subsection under §1.11 "Faction war")
- [ ] War plan state created on war start, cleared on war end/truce; save backfill for old saves
- [ ] At war with the player, each faction queues raids on its doctrine cadence instead of the escalation raid move; non-raid escalation moves continue
- [ ] Conclave queues raids only while at war with the target; market moves unaffected
- [ ] No change to raid behaviour when not at war (existing tests green)
- [ ] Tests: cadence over N days at war, Conclave raids only at war, plan cleared on truce
- [ ] REFERENCE.md §3.1 "Escalation" / "War and weariness" updated; CODEMAP updated
