# 23 — Player brings guards on raids

**What to build:** When preparing a vein or stockpile raid, the player can pick their own guards to fight alongside them, from any post (HQ, any vein, Reserve).

Decisions:
- Any available guard (not injured, not training); no Security Office or move needed, and they return to their post afterwards.
- Guards and contacts share the existing ally limit of 3.
- Injury and XP follow the existing guard defend-fight rules.

**Blocked by:** None — can start immediately.

**Relevant files:** `systems/combat.gd` (`build_guard_ally`, `_add_guard_allies`, `start_stockpile_raid`), `systems/raiding.gd` (`begin_raid`, `begin_stockpile_raid`, `prepare_raid`), `systems/muscle.gd`, `systems/events.gd` (`_start_stockpile_raid_combat`), the `combat_prep` screen. REFERENCE §3 "Guard allies", "Preparation screen".

**Status:** ready-for-agent

- [ ] Prep screen lists available guards from every post for vein and stockpile raids
- [ ] Picked guards fight as allies; shared limit of 3 enforced
- [ ] Afterwards guards are back at their posts, or injured by existing rules
- [ ] Tests; REFERENCE.md updated; on-device check of prep screen
