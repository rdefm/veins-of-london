# 16 — AI uses smelling salts, failsafe, rewind, prophet's breath

**What to build:** All AI kit users can use smelling salts, failsafe, rewind and prophet's breath where meaningful. Enemy-side meaning is not obvious (enemies have no fog to see through; rewind affects the whole fight), and guard allies already treat failsafe/rewind as automatic. First propose rules, including "not usable by this side", and get human sign-off, then implement.

**Blocked by:** 14 — AI ported item rules.

**Relevant files:** `systems/combat_rounds.gd`, `data/combat_rounds.json`, `tests/test_combat_rounds.gd`. REFERENCE §3.7b Tables 4–5 and Rewind.

**Status:** ready-for-agent

- [x] Per item and side rules signed off before code; recorded in REFERENCE.md
- [x] Implemented per sign-off; player's Rewind behaviour unaffected
- [x] Tests per item
