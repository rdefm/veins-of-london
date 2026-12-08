# 13 — Losing money wears a faction down

**What to build:** Each day at war on which a faction's cash ends lower than it started (all income and spending counted), its war weariness rises by a flat amount (TBD, start 3; a normal day at war is 0.5). This replaces the existing spend-above-peacetime drain (`drainPer100`), so a faction that keeps losing money wants peace sooner.

**Blocked by:** None — can start immediately.

**Relevant files:** `systems/faction_ai.gd` (weariness update, peacetime spend tracking), `data/constants.json` `factionWar`, `tests/test_faction_war.gd` (`spend_above_peacetime_wears_a_side_down`). REFERENCE §1.11 "Faction war", §3.1 "War and weariness".

**Status:** ready-for-agent

- [ ] Losing day at war adds the flat weariness once; break-even or profit day adds none
- [ ] `drainPer100` and any tracking only it used are removed; old saves load
- [ ] Applies to every faction party to a war
- [ ] Tests replace the drain test
- [ ] REFERENCE.md updated
