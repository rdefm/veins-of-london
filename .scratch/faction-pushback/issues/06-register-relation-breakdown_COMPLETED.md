# 06 — "What's moving your relation" in the Register

**What to build:** Players can't see why a faction's relation is falling. Each faction's dossier in The Register gets a "What's moving your relation" section showing yesterday's relation change split into named terms with signed numbers: each threat term (primary ore share, secondary ore share, crafting share, home-vein share, size share, districts held, minus partner shield), dependence (supplier share, contracts), jealousy, and one-off hits from player acts (raids, claims, loots, market moves, declined deals) recorded that day. The total matches the actual relation change applied. Daily drift is computed at rollover; store the per-term breakdown in the pressure snapshot so the screen only reads it.

**Blocked by:** None — can start immediately.

**Relevant files:** `systems/faction_ai.gd` (`apply_pressure`, `threat`, `dependence`, `drift`, `_jealousy`, `factionPressure.snapshots`), `systems/factions.gd` (`adjust_player_relation`), `systems/raiding.gd` (`CLAIM_RELATION_HIT`, `LOOT_RELATION_HIT`), `systems/player_moves.gd`, `scenes/phone_apps/factions_app.gd` (dossier), `autoload/SaveManager.gd` (backfill), `docs/ui-vision.md`, `CODEMAP.md`. REFERENCE §1.8 `data/factions.json`, faction pressure sections.

**Status:** ready-for-agent

- [ ] Snapshot stores per-term contributions; one-off player-act hits logged per faction per day
- [ ] Dossier section lists non-zero terms with labels and signed numbers, plus the day's total
- [ ] Displayed total equals the relation delta actually applied (test)
- [ ] Old saves backfill to an empty breakdown without errors
- [ ] Labels in PROSE.md §06; on-device QA block
