# 09 — Conclave pulls in partners and hires extra guards when the war turns

**What to build:** When an establishment faction's war weariness against the player reaches 75% of the way to its acceptPeace line, it escalates instead of folding: each faction currently Partner with it joins the war against the player, and it hires extra guards (count in data) onto its veins/stockpile. Fires once per war. The player gets a notice from the Conclave's speaker. Joined partners follow normal war rules and can make their own peace.

**Blocked by:** 07 — Establishment profile for the Conclave.

**Relevant files:** `systems/faction_ai.gd` (`weariness`, war start / `_war_pairs`, `pair_stance`, PARTNER, war plans), `systems/muscle.gd`, `systems/faction_sim.gd`, `systems/faction_incidents.gd`, `data/faction_incidents.json`, `data/factions.json`, `CODEMAP.md`. REFERENCE §1.11 "Faction war", §3.1f Faction incidents.

**Status:** ready-for-agent

- [ ] Trigger: weariness ≥ 0.75 × acceptPeace (establishment only), once per war, flag in war state
- [ ] Every Partner of the Conclave enters war with the player; extra guards hired
- [ ] Notice from Conclave speaker (prose in PROSE.md §07–09)
- [ ] Tests: below threshold nothing happens; at threshold partners at war + guard count up; fires once
- [ ] REFERENCE updated
