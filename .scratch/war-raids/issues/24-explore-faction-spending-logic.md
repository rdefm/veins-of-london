# 24 — Explore: how AI factions decide on guards, vein upgrades and other spending

**Type:** grilling

**What to settle:** one coherent logic for AI faction spending decisions: guards (how many, what level, where), cutting back, vein security upgrades, alarms, items and raids, in peace and war.

**User's starting point:** in peace, a faction should reduce its guard levels when they aren't needed, if it can't afford them.

**What the code does today:**
- Hires 1 a day (level rolled from `muscleOdds`) toward vein posts, then stockpile, then Reserve, only if it can cover the advance plus a few weeks' wages.
- Monday bill: guards it can't pay walk, lowest level first.
- No voluntary cuts, no swapping expensive guards for cheaper ones, no weighing need against cost.
- Vein tier upgrades and fortify buys follow their own separate rules.

**Questions to open with:** what counts as "not needed"; cut headcount, level or both; what is spent on first when money is short; should factions differ by strategy data; does "walk lowest level first" still make sense.

**Blocked by:** 19 — War squads drawn from the faction guard pool.

**Relevant files:** `systems/guard_upkeep.gd` (`faction_can_hire`, `pay_faction_monday_bills`), `systems/factions.gd` (`_hire_guard`, `_next_hire_place`, `_fortify`, `_apply_tier_upgrade`), `systems/faction_sim.gd`, `systems/faction_ai.gd`, `data/factions.json`.

**Status:** needs-info
