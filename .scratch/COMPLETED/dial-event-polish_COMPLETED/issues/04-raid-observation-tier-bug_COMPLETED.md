# 04 — Raid observation tier rolls

**What to build:** Raid event observation reads show a sensible threshold for the first tier (currently shown as 96+) and tier rolls give a spread of results rather than always the lowest tier. Diagnose first, then fix.

**Blocked by:** None — can start immediately.

**Relevant files:** `systems/observation.gd` (per-ore tier rolls, rows), `data/constants.json` (`observation`), `systems/mind.gd` (`observation_bonus`), `systems/raiding.gd` (per-site raid read), `scenes/event.gd` (Observe sheet), existing observation tests. REFERENCE §3.9d.

**Status:** ready-for-agent

- [ ] Root cause stated (display vs roll vs data) with a failing test
- [ ] First-tier threshold shown matches REFERENCE and the roll
- [ ] Seeded runs across Sense/Mind levels produce a distribution of tiers
- [ ] Odds/explainer text matches actual rolls
