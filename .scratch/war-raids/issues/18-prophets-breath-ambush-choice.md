# 18 — Prophet's Breath: choose to avoid a planned ambush

**What to build:** With **Prophet's Breath** active, going to defend a raid with a planned **ambush** no longer skips the ambush silently: the player is told they foresee it and chooses. This applies to every way of going to defend (alarms list, vein sheet, raid notification, arriving in the district by travel or prospecting).

- Prose, saying the player foresees the ambush thanks to Prophet's Breath and so can avoid it. Draft (PROSE-REVIEW): "Prophet's Breath shows you the ambush before they've finished setting it. You can walk round it, if you like."
- **Avoid the ambush** (this exact label): on to the normal defend preparation, no ambush fight.
- **Take them on** (draft label): the planned ambush fight, with its existing win and loss outcomes.

Without Prophet's Breath nothing changes: the ambush fight is forced. District (non-war) ambushes are unaffected.

**Blocked by:** None — can start immediately (05 is done).

**Relevant files:** `systems/raiding.gd` (`prepare_defend`, `maybe_prepare_defend`, `resolve_planned_ambush`), `systems/combat_prep.gd` (prep dict, forced vs cancellable, `request`), the combat prep screen, `scenes/phone_apps/alarms_app.gd` (existing ambush warning line), `systems/raid_alarms.gd` (`ambushWarning`), `tests/test_ambush.gd`. REFERENCE §3.1d "Planned ambush", §3.7 "Preparation".

**Status:** ready-for-agent

- [ ] With Prophet's Breath, every defend path shows the foresight prose and both choices
- [ ] "Avoid the ambush" leads to the defend preparation; the raid stays queued if that is cancelled, and the choice is offered again next time while Prophet's Breath lasts
- [ ] "Take them on" runs the ambush fight; a win leaves the raid open with the ambush gone, a loss resolves it undefended
- [ ] Backing out without choosing spends nothing and leaves the raid and ambush as they were
- [ ] Without Prophet's Breath the ambush is still forced
- [ ] Alarm row warning wording agrees with the new choice
- [ ] Tests: both choices, backing out, an arrival path
- [ ] REFERENCE.md §3.1d updated; PROSE-REVIEW flag and human on-device check listed in report
