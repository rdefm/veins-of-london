# 14 — AI uses time pearl, black hole, powder, Be a Lady

**What to build:** Every AI fighter drawing on a kit pool (raiders, faction vein and stockpile guards, the player's guard allies) can use time pearl, black hole, enhancement powder and Be a Lady, following the already signed-off recruit-ally rules, mirrored for the enemy side. Today enemies only use blast, shield, healing burst, stutter and invisibility. Max 1 item per enemy per round and reserve-at-commit / spend-on-resolve stay.

**Blocked by:** None — can start immediately.

**Relevant files:** `systems/combat_rounds.gd` (kit pools, `KIT_*`, enemy and ally item planning), `systems/guard_kit.gd`, `data/combat_rounds.json`, `tests/test_combat_rounds.gd`. REFERENCE §3.7 Raider kits / Guard kit, §3.7b Tables 4–5.

**Status:** ready-for-agent

- [ ] Each item used by enemies when its ported rule fires; effect applies to the correct side
- [ ] Guard allies use any of the four they did not already
- [ ] Rule order against the existing five enemy items stated in REFERENCE.md
- [ ] Used units settle from stock as today
- [ ] Tests per item and side
