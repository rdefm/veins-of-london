# 15 — AI uses pan items and wormhole

**What to build:** All AI kit users (raiders, faction guards, player's guard allies) can use panic, Pan's rapture, panger, pandemonium and wormhole. No use rules exist yet: first propose a rule table (when it fires, target, order against other items) and get human sign-off, then implement.

**Blocked by:** 14 — AI ported item rules.

**Relevant files:** `systems/combat_rounds.gd`, `data/combat_rounds.json`, `data/constants.json` `guardKit.items`, `tests/test_combat_rounds.gd`. REFERENCE §3.7b Tables 4–5.

**Status:** ready-for-agent

- [x] Rule table signed off before code; recorded in REFERENCE.md
- [x] State whether these join the player's guard-kit allowlist (ask in sign-off)
- [x] Each item used by both sides per its rule
- [x] Tests per item
