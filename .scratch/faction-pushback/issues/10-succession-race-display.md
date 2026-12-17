# 10 — Show the succession race

**What to build:** Leader standing is hidden today. Once the player has an inside man in a faction, that faction's dossier shows each contender's standing as a bar and the live challenge: who leads, by how much versus the takeover margin, and how many days the current challenger has held it vs the days needed (e.g. "Pryce leads by 18 · 3 days to take over"). Without an inside man, show only who leads.

**Blocked by:** None — can start immediately.

**Relevant files:** `systems/key_members.gd` (`contenders`, `standing_of`, `leader_of`, `inside_man`, `_update_challenge`, `succession`), `data/faction_incidents.json` (`succession.margin`, `days`), `scenes/phone_apps/factions_app.gd`, `docs/ui-vision.md`, `CODEMAP.md`. REFERENCE §3.10 "Key members".

**Status:** ready-for-agent

- [ ] Read-only helper in key_members returns the race summary (standings, gap, days held/needed)
- [ ] Dossier shows the full race with an inside man, leader only without
- [ ] Tests for the summary helper (no challenger, challenger under margin, challenger counting down)
- [ ] Strings in PROSE.md §10–12; on-device QA block
