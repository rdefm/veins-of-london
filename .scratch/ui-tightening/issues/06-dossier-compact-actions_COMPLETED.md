# 06 — Dossier: compact Actions block

**What to build:** The dossier's "How to improve" and "Available now" merge into one "Actions" block, per mockup **Proposed B** changes 1 and 8–10. Each lever is one row: its existing hint text on the left (wrapping), a short chip button on the right (ToDo → / Gift → / £cost → / Leak → / Shares → / Handler → / Messages →); rows split by hairlines; primary actions (gift, backing) have an oxide left edge and a filled chip; a disabled lever's row is muted with its reason as a second line and a greyed chip. Only the chip is tappable. The duplicate Gift / Back / Leak buttons from Available now are gone; a generic action shows only when no lever covers it. Favour / partner / aid request panels stay full-width above the lever rows. Non-lever actions (Move against, membership actions, peace talks/Negotiate peace) sit as a two-up button row under the list, wrapping when there are 3+.

**Blocked by:** 05 — Dossier: condense header, standing and identity.

**Relevant files:** `scenes/phone_apps/factions_app.gd` (`_build_levers`, `_pull_lever`, `_build_available`, `_build_back_action`, `_action`, `_style_action`, `_request_panel`), `systems/relation_levers.gd` (`for_faction`, lever button labels), `data/constants.json` (`factionPressure.levers` — short chip labels), `systems/contact_cards.gd` (`build_membership_actions`), `.scratch/ui-tightening/dossier-mockup.html`, `tests/test_relation_levers.gd`, `tests/test_phone_factions.gd`.

**Status:** ready-for-agent

- [x] Single Actions block; no action appears twice; every action reachable before is still reachable.
- [x] Lever rows: hint left, chip right, chip-only tap, primary/disabled styling as in mockup B.
- [x] Request panels above the rows; non-lever actions as a two-up row below.
- [x] Short chip labels live in `factionPressure.levers` copy; PROSE-REVIEW flagged.
- [x] Lever and phone tests updated; full suite green.
