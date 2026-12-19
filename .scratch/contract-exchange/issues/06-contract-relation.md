# 06 — Contracts move faction relation

**What to build:** filling a contract period raises relation with the buyer; a short or missed period on the player's own proposal lowers it. The proposal sheet states both before sending. Values and weekly cap in spec.md.

**Blocked by:** 04 (05 not required; the rule is per period)

**Relevant files:** `.scratch/contract-exchange/mockup.html` (approved; layout and flow), `.scratch/contract-exchange/spec.md` (decisions and numbers); `systems/contracts.gd` (`settle`, `cancel`), `systems/factions.gd` (`adjust_player_relation`), `systems/offers.gd` (`note_assay_complete`), `data/offers.json`, `data/constants.json` (`factionPressure.breakdown` label keys), `docs/REFERENCE.md` §3.10, `CODEMAP.md`

**Status:** ready-for-agent

- [ ] Gains apply to all filled periods, capped per faction per week; assay's existing bonus is separate and unchanged
- [ ] Penalty applies only to the player's own proposals
- [ ] Cancel keeps its existing hit and takes no extra penalty
- [ ] Changes show in the Register's relation breakdown
- [ ] Sheet shows the gain and penalty; tests cover each case and the cap reset

