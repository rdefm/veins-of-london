# 11 — Back a challenger

**What to build:** A dossier action letting the player spend cash to fund a contender's campaign, raising their standing by a set amount, with a per-faction cooldown. Visible only for met contenders who aren't leading. Backing a challenger never changes the player's relation with the faction; relation only drops if the player is found out during a leadership quest (ticket 15). Cost, standing gain and cooldown in data.

**Blocked by:** 10 — Show the succession race.

**Relevant files:** `systems/key_members.gd` (`adjust_standing`, `contenders`), `data/faction_incidents.json` (`succession`), `scenes/phone_apps/factions_app.gd`, `CODEMAP.md`. REFERENCE §3.10 "Key members".

**Status:** ready-for-agent

- [ ] `back_challenger(contact_id)` system func: checks cash/cooldown/eligibility, pays, adjusts standing, records cooldown
- [ ] Dossier button with cost and cooldown state
- [ ] Tests: success path, insufficient cash, cooldown, leader not backable, faction relation unchanged after backing
- [ ] REFERENCE updated; strings in PROSE.md
