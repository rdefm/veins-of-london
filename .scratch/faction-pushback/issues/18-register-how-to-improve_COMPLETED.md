# 18 — "How to improve" levers in the Register

**What to build:** Under "What's moving your relation", each faction dossier lists the levers the player can pull, each with a live hint: faction member questline steps remaining, gift preferences of the leader and contenders, any open secret offer / leadership step, backing a challenger (cost/cooldown), dirt on the leader (available/held), and reducing threat terms (e.g. your share of their primary ore). Hints read state only; buttons route to the existing action where one exists.

**Blocked by:** 06, 11, 12, 13.

**Relevant files:** `scenes/phone_apps/factions_app.gd`, `systems/key_members.gd`, `systems/todo.gd`, `systems/faction_ai.gd`, `data/factions.json` (`giftPrefs`, `want`), `docs/ui-vision.md`, `CODEMAP.md`.

**Status:** ready-for-agent

- [ ] Read-only system helper returns the lever list with hints per faction
- [ ] Dossier renders it below the breakdown; actions route to existing handlers
- [ ] Tests for the helper (each lever present/absent under the right state)
- [ ] Strings in PROSE.md §06/18; on-device QA block
