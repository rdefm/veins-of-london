# faction-pushback — prose for review

Every new line of player-facing prose written for this batch lands here, grouped by ticket, so the human can review it in one place. Each entry: where it lives (event id + card key / data key), speaker, the line. Mark new prose `PROSE-REVIEW:` in the ticket report too.

## 01 — HQ raid minimum party

- `constants.json` `hqRaid.warning` (alarm notice): "Alarm's going off at HQ. The {faction}, {size} of them. Defend today."
- `constants.json` `raidForecast.lines.insideManHq` (inside man): "My lot are going for your place, {day}. {size} of them."
- `constants.json` `raidForecast.lines.archieHq` (Archie): "Heard something. {faction} are coming for your HQ, {day}. {size} strong."
- `daily_brief.json` `rows.hqRaidDay.consequence` (BizBrief): "{size} expected at your place."

## 03 — Sneak-claim guard confrontation

- `vein_raid` `y_claim_confront` (narration): "You reach for the vein and stop. The guards never clocked you, and they are still on shift. Walk off now and they will have it back before your bus comes. It needs to be clear whose this is."
- `raid_arches` `a_claim_confront` (narration): "The guards are still about, none the wiser. Leave now and they will have the vein back before the next train. Somebody has to tell them it has changed hands."
- `raid_shop` `s_claim_confront` (narration): "The guards are still down here, under the impression this is theirs. It will be again as soon as you are up the stairs, unless somebody puts them straight."
- all three `*_claim_confront` option: "Fight them off" → "You don't wait for them to work it out."
- all three `*_claim_confront` option: "Tell them it's yours now"; check mod labels "A read", "A sharp read", "Who's tired"
- all three, talk success: "You tell them the vein is under new management, and they can walk out in one piece to report it. They check behind you for the rest of your lot. Then they go."
- all three, talk fail: "You tell them the vein is under new management. They look past you for the rest of your lot, find nobody, and cheer up."
- all three `*_claim_taken` (narration): "That's them dealt with. The vein is still warm." (claim result text reused from each event's `*_claim`)

## 05 — Soho vein sale

- `sell_vein_quote_modal.gd` (buyer row): "Soho, no names — £{price}"
- `vein_trade.gd` (disabled row, every faction at war): "No buyers today."
- `vein_trade.gd` (bank ledger line): "Sold vein through Soho"
- `vein_trade.gd` (refusal, Soho locked; not reachable from the UI): "Soho is closed to you."

## 06 / 18 — Register relation breakdown and levers (labels, hints)

06, all in `constants.json` `factionPressure.breakdown`:

- title "What's moving your relation", total "Yesterday's change", empty "Nothing moved it yesterday."
- terms: "Your share of {primary} calc", "Your share of {secondary} calc", "Your crafting in their calc", "Your veins on their turf", "How big you've got", "Districts you hold", "You look soft", "Your reputation for violence", "You supply their rivals", "Mutual partners vouch", "You supply them", "Contracts with them", "Daily limit and rounding"
- acts: "You claimed their vein", "Caught looting their vein", "Spotted at their vein", "Stockpile raid", "You saw off their ambush", "Your move against them", "Contract cancelled", "Favour ignored", "Peace talks failed", "Took a quiet offer", "Poached their staff", "You broke a truce", "Truce", "Favour", "Gift", "Answered a grudge", "Helped a partner", "Business done", "Everything else"

## 07–09 — Conclave war notices

- `factions.json` `conclave.establishment.escalation.notice` (Conclave speaker, partners joined): "We have asked some friends to take an interest, and taken on a few more people at the door. There is nothing you need to do."
- same, `noticeAlone` (no partner to call): "We have taken on a few more people at the door. There is nothing you need to do."

## 10–12 — Succession display, backing a challenger, dirt on the leader

10, all in `faction_incidents.json` `succession.display` (Register dossier):

- title "Who runs it"
- no inside man: "{leader} is in charge."
- bar label for the leader: "{name} · in charge"
- leader ahead: "{leader} leads {rival} by {gap}."
- tied: "{rival} is level with {leader}."
- rival ahead, short of the margin: "{rival} leads by {gap} · needs {margin} to challenge"
- counting down: "{rival} leads by {gap} · {left} days to take over" / "{rival} leads by {gap} · 1 day to take over"
- rule line: "A takeover needs a lead of {margin}, held {needed} days. Held so far: {held}."

11, `faction_incidents.json` `succession.backing` (Register dossier, "Available now"):

- button: "Back {name}'s campaign · £{cost}"
- cooling down: "Your money is still at work. Again {date}."
- short of cash: "Not enough cash."
- bank ledger line: "Backed {name}'s campaign"

12, `constants.json` `networkMenu` (handler texts, menu, dossier):

- product: "Dirt on a leader"
- on buying: "Something on {name}. It's in their file. Use it when it suits you."
- leaked clean: "It's out. {name} is having a long day. Your name isn't on it."
- leaked and traced: "It's out. {name} is having a long day, and they know who sent it."
- dossier button: "Leak dirt: {name}"
- already held: "You already hold that one."
- relation breakdown label (`factionPressure.breakdown`): "Leak traced to you"

## 13 — Secret offers (per prize tier, per offerer)

## 14 — Hawk vein-intel offer

## 15–17 — Leadership questline and quest-style offers
