# 05 — Dossier: condense header, standing and identity

**What to build:** The Register's Faction Dossier, top and middle, matches mockup **Proposed B**, changes 2–7 (`.scratch/ui-tightening/dossier-mockup.html`): one "Faction dossier" header (the second "DOSSIER" label goes); archetype + crafts as one muted line under the tagline; stance and pressure on one line (war/truce alert stays beneath when it applies); relation as one row "−100 · meter · +100 · value"; the Primary/Secondary ore rows removed and the footprint grid's column heads labelled "Primary"/"Secondary" over the ore glyph; the description moved into an "About" collapsible alongside Benefits/Intel/Activity (closed by default, view state); the relation breakdown collapsed to "Yesterday ±N ▸", tapping it shows the named terms (empty text when nothing moved). The Actions area is untouched in this ticket.

**Blocked by:** None — can start immediately.

**Relevant files:** `scenes/phone_apps/factions_app.gd` (`_build_dossier`, `_build_dossier_top`, `_build_breakdown`, `_build_identity`, `_build_footprint`, `_collapsible`), `.scratch/ui-tightening/dossier-mockup.html`, `docs/ui-vision.md` (Register family), `tests/test_phone_factions.gd`, `CODEMAP.md` (factions_app row if its description changes).

**Status:** ready-for-agent

- [ ] Layout matches mockup B changes 2–7; no info lost (archetype, crafts, primary/secondary ore, stance, pressure, war/truce, relation value, breakdown terms, description all still reachable).
- [ ] About and breakdown open state are view state (survive refresh, not saved).
- [ ] Phone tests updated for the new structure; full suite green.
