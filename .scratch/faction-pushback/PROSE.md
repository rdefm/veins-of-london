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
- acts: "You claimed their vein", "Caught looting their vein", "Spotted at their vein", "Stockpile raid", "You saw off their ambush", "Your move against them", "Contract cancelled", "Favour ignored", "Peace talks failed", "Poached their staff", "You broke a truce", "Truce", "Favour", "Gift", "Answered a grudge", "Helped a partner", "Business done", "Everything else"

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

- `faction_incidents.json` `inc_secret_offer.notice` (any offerer, SMS): "Not over the phone. Somewhere neither of us gets seen. It's worth your while, and mine."
- `inc_secret_offer` `c1` (narration): "A table at the back, the chair facing the door. {offerer} chose it so that you would not be seen together."
- `inc_secret_offer` `c3` options: "Take it" / "Leave it"
- take result: "It's arranged before the tea goes cold. Nobody has seen anything, and they intend to keep it that way."
- leave result: "They nod as if they'd budgeted for it. The offer is not mentioned again."
- `lapsed` (narration): "The chair stays empty. {offerer} texts you: something has changed, and the offer is off."

`faction_incidents.json` `offerLines.<offerer>` — `c2` shows the prize line, `c3` the stakes line:

**nadia**
- stakes: "This isn't charity. Help me and I'll remember it, and every time I come out ahead I'm a step closer to running this lot instead of {leader}."
- tip: "The stockpile. I know which door and which night nobody's on it. I'm telling you where. What you do about it is your business."
- goods: "There's a share of our stock that's about to be miscounted. It's in two carrier bags. They're yours."
- vein: "One of our veins. I'm signing it over tonight, and by the time anyone checks the list it'll have been yours for a week."

**des**
- stakes: "Do me this and I won't forget it. And if enough goes my way, it might be me the Collective listens to, not {leader}."
- tip: "I know where the stockpile is. I walk past it most mornings. Here's the address, and you didn't get it off me."
- goods: "Put some of ours by. Calc and a few bits. It was only going to sit there being argued about."
- vein: "There's a good vein of ours. I found it, so as far as I'm concerned I can lose it again. Take it."

**lusk**
- stakes: "I'm generous to people who are useful. Be useful, I'll think well of you, and when I take back the chair from {leader} you'll find I kept a note."
- tip: "Our stockpile has an address. It isn't written down anywhere, so listen the first time."
- goods: "A portion of the Firm's holdings has been released to you. {leader} wasn't consulted. That's the point of it."
- vein: "A vein. Ours this morning, yours this afternoon. I'll handle the gentleman who was minding it."

**mercer**
- stakes: "I'd call this an investment. I'll think rather well of you, and the Firm may find it prefers my way of running things to {leader}'s."
- tip: "You should know where we keep the stockpile. I'm not suggesting anything. I'm mentioning an address."
- goods: "I've set aside part of our stock. The paperwork says breakage. Please try to look broken."
- vein: "There is a vein I can transfer to you properly, with a signature. My own signature. {leader} will read it eventually."

**ingram**
- stakes: "Understand the terms. You accept, my regard for you improves, and my case for replacing {leader} improves with it."
- tip: "The Guild's reserve is held at an address the Court does not minute. I am about to say it once."
- goods: "Certain reagents have failed assay and must be disposed of. There is nothing wrong with them. Dispose of them yourself."
- vein: "One of our veins is, on review, incorrectly registered. I have the authority to correct it in your favour."

**wren**
- stakes: "I keep a ledger of favours too. This one counts for you, and it counts for me against {leader}, when the Guild next votes."
- tip: "There's a line in the books for storage, and no one else reads that far. Here is where it's stored."
- goods: "I can write off a share of our holdings. Writing it off to you is irregular. I'd rather it wasn't discussed."
- vein: "I can strike a vein from our register and enter it on yours. It takes one page, and I have the page."

**handler**
- stakes: "We both profit. You think better of me, the right people see I can deliver, and {leader} finds the desk less comfortable."
- tip: "Our stockpile. A location is a small thing to sell, so I'm not selling it. Write nothing down."
- goods: "A consignment has gone astray. It has gone astray in your direction. Sign nothing."
- vein: "There's a vein on our side of the ledger that I'd like to see on yours. Call it quiet trade."

**courier**
- stakes: "You carry this, I owe you. Enough people owe me, I'm not running errands for {leader} any more. I'm sending them."
- tip: "I've made every delivery to the stockpile for a year. Here's the postcode. Don't thank me there."
- goods: "Some of the last run never arrived. It's in my boot. Want it or not, it can't stay in my boot."
- vein: "I've got a vein of ours and nobody to deliver it to. {leader} thinks it's safe. Take it off them."

**fairweather**
- stakes: "There is nothing you need to do in return. We would simply think well of you, and rather better of me than of {leader}."
- tip: "The Conclave keeps certain stores at a certain address. It would be a pity if only the two of us knew it. Well. We do."
- goods: "Some surplus of ours has been deemed never to have existed. We thought you might give it a home."
- vein: "A vein of ours is to be reassigned. No minute will be taken. We hope you'll be very happy together."

**pryce**
- stakes: "Take it and you're on my list, the good one. A few more like this and Whitehall asks why {leader} is still in charge."
- tip: "You want the Conclave's stores. I want someone to worry them. Here's the address."
- goods: "I've signed out a share of our holdings for operational use. You're the operation."
- vein: "One of our veins. I'm giving it to you, and I want {leader} to be the last to find out how."

## 14 — Hawk vein-intel offer

Pitch lines (`faction_incidents.json` `offerLines.<id>.veinIntel`; stakes line reused from §13). `{vein}` = location, district.

- Nadia: "{vein}. I've had a word with whoever does the rota. It'll be thinly watched for a few days, roughly. Don't make me regret it."
- Lusk: "{vein}. For a few days it will be less attentively minded than usual. One visit. Don't waste it."
- Ingram: "The vein at {vein} is due an inspection. Its security stands down for a few days. You will not be on the schedule."
- Courier: "{vein}. Half the usual cover's on another job. Few days, tops. Go once, go quick."
- Pryce: "{vein}. I've thinned the cover for a few days. Raid it. I want to see who {leader} blames."

Network Map vein sheet (`constants.json raidSecurity.weakened.mapLine`): "Thinly watched: security stood down. One raid, up to the end of {date}."

Raid opening card, appended (`openingNote`): "It's thinner than it ought to be. Someone has kept their word."

## 15–17 — Leadership questline and quest-style offers

PROSE-REVIEW: all new.

**Des — "Winston" (sample job)**

- `questOffers.des_winston.pitch`: "Winston cuts keys on Rye Lane. He found ground for us for twenty years, and then he stopped coming. Nadia says leave him be. I say you don't leave people. Take him something hot from me, and do it quietly."
- `questOffers.des_winston.message`: The flask is ready when you are. He shuts early most days, so don't leave it too long.
- `questOffers.des_winston.done`: Winston rang me. He hasn't rung anybody since spring. I said I wouldn't forget it, and I won't. Thank you, truly.
- `questOffers.des_winston.foundOutLine`: Somebody saw you on Rye Lane, and Nadia has heard I'm going round her. I'll take the blame. Some of it will land on you.
- ToDo step (`objectives.json job_des_winston`): "Take Des's flask to Winston on Rye Lane. Check Contacts."
- `job_des_winston` `c1` [{weekday} — Rye Lane]: Winston's kiosk is the width of a door, shutter half down. You have Des's flask in a Lidl bag. It is soup, and it is heavier than any soup should be.
- `job_des_winston` `c2`: Across the road, a woman from Nadia's allotment rota is taking a very long time to choose one mango.
- `job_des_winston` `c3`: If she sees you at the hatch, Nadia hears about it by teatime.
  - option "Walk straight up": You cross with the bag held in front of you. Somewhere behind you, the shopping stops.
  - option "Let her go": Most of an afternoon. She buys the first mango she picked up and leaves.
- `job_des_winston` `c4` (Winston): He doesn't look up from the key he's filing. "If Desmond sent you, that's soup."
- `job_des_winston` `c5` (Winston): "I stopped going when they started taking minutes. Twenty years we managed on who remembered what."
- `job_des_winston` `c6`: He unscrews the flask. Under the lid, wrapped in cling film, is a measure of calc: his share from every month he missed. He looks at it for a long while.
- `job_des_winston` `c7` (Winston): "He kept it back." He pulls the shutter the rest of the way down. "Tell him I'll stand with him. Stand, mind. Meetings are sitting."

**Offer card (`inc_secret_offer` `c3_job`)**

- options: "Take the job" / "Leave it"
- take result: "They write nothing down. You're to expect a message."

**ToDo leadership pages (`todo.json`)**

- "Collective: leadership" / "Who the Collective listens to"
- "Firm: leadership" / "Who holds the chair"
- "Guild: leadership" / "Who the Guild votes for"
- "Network: leadership" / "Who runs the desk"
- "Conclave: leadership" / "Who Whitehall calls"
