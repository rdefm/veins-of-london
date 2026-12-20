# UI tightening: agreed requirements (input for to-tickets)

## 1. BizBrief › Manage › Sales: buyer names + tightening
- Accepted contract cards show the buyer's name. Faction buyer → faction name. Person buyer → the person's name (not "Independent"). Wren's assay commissions → "Guild" (they move Guild relation).
- Tighten all of Manage (Sales, Production, Procurement): cards + sub-tab menu. Text a little smaller, using the Brief tab's font sizes (read them from bizbrief_app.gd).

## 2. Sales filters (My contracts + Exchange)
- Filter bar at the top: faction (met factions + "All") and ore type (5 ores + "All").
- Ore filter matches raw ore of that type AND items made with that ore; an item with several ingredient ores shows under each of them.
- One filter shared across My contracts and Exchange (switching sub-tabs keeps it). It applies to contracts, offers and "Who wants what".
- View state only: lasts for the session, never saved to GameState.

## 3. ToDo: hide completed questlines
- Completed questlines (Act 2 pages included) are hidden by default.
- Small "Show completed" toggle; it resets each session (view state, not saved).
- Board never completes (new targets weekly), so it is never hidden.
- If the page you last had open is now hidden, open on the first questline still in progress.

## 4. Register › Faction Dossier condense
- Mockup: `.scratch/ui-tightening/dossier-mockup.html`, build **Proposed B**, changes 1–11.
- Gift: one row for the faction's key members; Gift → opens a member picker (new view) → the existing gift menu for that person. Revising the gift menu itself = a separate, later ticket (out of scope).
- New short chip labels in constants.json `factionPressure.levers` → PROSE-REVIEW.
