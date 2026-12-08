# 01 — Owen joins with 40 cultivating XP

**What to build:** When Owen is recruited (Business Empire Act 1, his join event), he starts with 40 cultivating XP instead of 0. Cultivating level 2 needs 80 XP and he earns 2 per work block, so the wait to level 2 drops from ~40 blocks to ~20 (~7 in-game days). This shortens the path to the partnership beat, which unlocks LodedInnit hiring and then Production / auto-sales. The starting value lives in data (Owen's contact entry), not code. Only new joins get it: saves where Owen already joined are untouched. Global cultivator XP rate and all quest gates stay as they are.

**Blocked by:** None — can start immediately.

**Relevant files:**
- `data/events/biz_a1_owen.json` — `unlock_contact` / `recruit_contact` ops for owen
- `systems/contacts.gd` — recruit path, `award_contact_xp`, `xp_levels`
- `systems/events.gd` — `recruit_contact` op handler
- `data/constants.json` — `contacts.owen` entry; `cultivatorActionXp`
- `data/vein_growth.json` — `cultivatingXpLevels`
- `data/objectives.json` — `biz_a1_apprentice` (Owen cultivating L2 + Workshop), for context
- `tests/test_contacts.gd`
- REFERENCE.md §3.10 Contacts, rooms, jobs (document the starting-XP field)

**Status:** ready-for-agent

- [ ] Owen's contact data carries a starting cultivating XP of 40; recruiting Owen applies it (tested)
- [ ] Applying the starting XP does not itself level Owen past what the XP ladder gives (40 < 80, stays level 1) and respects his skill caps
- [ ] An existing save with Owen already recruited is not changed on load
- [ ] Other contacts unaffected (no starting XP unless their data sets one)
- [ ] REFERENCE.md §3.10 documents the field
- [ ] Syntax check clean; `scripts/run_tests.sh` passes
