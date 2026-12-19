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

18, all in `constants.json` `factionPressure.levers` (PROSE-REVIEW: all new):

- `title`: "How to improve"
- `empty`: "Nothing to pull on just now."
- `quest`: "{name}: {left} steps left in {questline}. Each one helps them."
- `questOne`: "{name}: 1 step left in {questline}. It helps them."
- `questButton`: "Open ToDo →"
- `job`: "{name}'s job is still open."
- `offer`: "{name} has made you an offer."
- `messageButton`: "Read messages →"
- `giftLeader`: "{name}, in charge, likes: {items}."
- `gift`: "{name} likes: {items}."
- `giftButton`: "Send a gift →"
- `back`: "Back {name}: +{gain} standing for them. Your relation stays put."
- `backButton`: "Put up £{cost} →"
- `leak`: "You hold dirt on {name}. Leaking it hurts their standing. It may be traced."
- `leakButton`: "Leak it →"
- `buyDirt`: "The Handler sells dirt on {name}: £{cost}."
- `buyDirtButton`: "Ask the Handler →"
- `sharesButton`: "See market shares →"
- `threats.primaryOre`: "You have {share}% of {ore} calc. Harvest less of it."
- `threats.secondaryOre`: "You have {share}% of {ore} calc. Harvest less of it."
- `threats.crafting`: "You use {share}% of the {ore} calc that gets crafted. Craft less with it."
- `threats.homeVeins`: "{share}% of veins on their turf are yours. Hold fewer there."
- `threats.size`: "You've grown big. A smaller slice of London's calc would calm them."
- `threats.playerDistricts`: "You control {districts} of the districts. Each one counts."
- `threats.soft`: "Moves you let slide still count. It fades. Answer the next one in time."
- `threats.warmonger`: "Your raiding has a name. Lay off for a while."
- `threats.jealousy`: "You supply factions they're against. Supply them less."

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

**Des — "Marsh Ground"**

- `questOffers.des_marshes.pitch`: "There's ground out on Hackney Marshes I've had a feeling about since August. I can't go. Nadia has me on the rota, and she'd ask what for. Walk it for me, and do it quietly."
- `questOffers.des_marshes.message`: Canes are by the second goalpost. Wear something you don't mind losing.
- `questOffers.des_marshes.done`: Your notes came. It's good ground. Better than I told myself it was, and I told myself a lot. I'm grateful, truly.
- `questOffers.des_marshes.foundOutLine`: One of Nadia's lot saw you on the marshes with my canes. She's asked me what else I'm not telling her. It's landed on both of us.
- ToDo step (`objectives.json job_des_marshes`): "Walk Des's ground on Hackney Marshes. Check Contacts."
- `job_des_marshes` `c1` [{weekday} — Hackney Marshes]: Hackney Marshes is a great many football pitches and one man's opinion about what's under them. You have four of Des's bamboo canes and a hand-drawn map with a coffee ring where the north should be.
- `job_des_marshes` `c2`: A woman in a Collective hi-vis is litter-picking along the river path. She has been on the same crisp packet for some time.
- `job_des_marshes` `c3`: The ground Des marked is in full view of the path.
  - option "Pace it now": You walk it out, cane by cane. The litter-picking stops altogether.
  - option "Wait for dusk": Most of the afternoon on a damp bench. The crisp packet is eventually collected.
- `job_des_marshes` `c4`: At the third cane your fillings ache, which Des's map records as "the good sign". At the fourth, a goalpost is very slightly warm.
- `job_des_marshes` `c5`: You note both, photograph nothing, and pull the canes. On the way out a referee asks if you're with the council. You say yes. It seems to disappoint him.

**Mercer — "Weigh Tickets"**

- `questOffers.mercer_weighbridge.pitch`: "There's a weighbridge on Creek Road that our lorries cross, and a clerk called Bev who keeps the carbons. I'd like to know whether what we weigh matches what {leader} tells us we weigh. I can't be the one who asks."
- `questOffers.mercer_weighbridge.message`: Bev takes lunch at one. Ask for the pink copies, and don't call them evidence.
- `questOffers.mercer_weighbridge.done`: The carbons add up to rather more than the books do. That's useful to me, and I won't forget who fetched them.
- `questOffers.mercer_weighbridge.foundOutLine`: Somebody at the weighbridge described you to Lusk. I've said I've no idea who you are. Please be somebody I've no idea about for a while.
- ToDo step (`objectives.json job_mercer_weighbridge`): "Get Mercer's weigh tickets from Creek Road. Check Contacts."
- `job_mercer_weighbridge` `c1` [{weekday} — Creek Road]: The weighbridge on Creek Road is a steel plate, a Portakabin and a sign about engines. Bev has a two-bar heater and a box file for every month since decimalisation, or it looks that way.
- `job_mercer_weighbridge` `c2` (Bev): "Pink copies." She doesn't get up. "Mercer's, or someone pretending to be Mercer's? Only I get both."
- `job_mercer_weighbridge` `c3`: A Firm flatbed is backing onto the plate. The driver knows faces.
  - option "Take them now": You stand at the hatch with an armful of pink paper while the driver reads you at his leisure.
  - option "Let him weigh": He weighs, argues about it, weighs again. An afternoon goes into the heater.
- `job_mercer_weighbridge` `c4`: Every ticket has a time, a registration and a weight. Three a week are for a lorry that the Firm sold two years ago.
- `job_mercer_weighbridge` `c5` (Bev): "I did wonder," says Bev, and hands you a carrier bag for them. "Nobody asked. You don't, do you?"

**Mercer — "Clean Paper"**

- `questOffers.mercer_solicitor.pitch`: "I want one part of the Firm that can be shown to a bank. There's a solicitor in Greenwich who is willing to look at it, on the understanding that nobody sees her looking. Take her the folder."
- `questOffers.mercer_solicitor.message`: Mrs Sandhu, the café by the Cutty Sark, the table away from the window. She'll have a lemon tea.
- `questOffers.mercer_solicitor.done`: She says it can be done. Nobody has ever told me that about anything of ours. Thank you. I mean it in a way I'd deny.
- `questOffers.mercer_solicitor.foundOutLine`: Lusk has heard I'm consulting lawyers, and heard what you look like. I'm calling it conveyancing. It won't hold for long.
- ToDo step (`objectives.json job_mercer_solicitor`): "Take Mercer's folder to the solicitor in Greenwich. Check Contacts."
- `job_mercer_solicitor` `c1` [{weekday} — Greenwich]: The folder is thick, blue and labelled MISC in Mercer's careful capitals. It is the least miscellaneous thing you've ever carried.
- `job_mercer_solicitor` `c2`: Two men in Firm work jackets are eating chips on the bench outside the café. They may be there for the ship.
- `job_mercer_solicitor` `c3`: Mrs Sandhu is inside with her lemon tea, at the table away from the window.
  - option "Walk straight in": You go past the bench with MISC under your arm. One chip stops halfway.
  - option "Try the back": You go in through the kitchen, after a long negotiation with the man who runs it.
- `job_mercer_solicitor` `c4` (Mrs Sandhu): She reads for a long while, turning pages by the corners. "Whoever kept these has been hoping somebody would ask."
- `job_mercer_solicitor` `c5` (Mrs Sandhu): "Tell your friend it can be made lawful. Tell them it will be expensive, and that some of their colleagues are on page nine."

**Wren — "Box 41"**

- `questOffers.wren_reading_room.pitch`: "The Guild lodged a charter draft with the London Archives in 1908 and has since lost its own copy. I need clause seven. If I request it, the request goes in my ledger, and {leader} reads my ledger."
- `questOffers.wren_reading_room.message`: Box 41, Clerkenwell. Pencils only. Copy clause seven exactly, including the errors.
- `questOffers.wren_reading_room.done`: Clause seven says what I hoped. The Guild was meant to have a vote on this sort of thing. I've entered a note in your favour.
- `questOffers.wren_reading_room.foundOutLine`: The reading room has a visitors' book and a Guild member who browses it. Ingram knows you were in Box 41. I've been asked why.
- ToDo step (`objectives.json job_wren_reading_room`): "Copy clause seven for Wren at the London Archives. Check Contacts."
- `job_wren_reading_room` `c1` [{weekday} — Clerkenwell]: The reading room in Clerkenwell is warm, silent and run by people who can hear a biro. Box 41 arrives on a trolley with a foam wedge to rest it on.
- `job_wren_reading_room` `c2`: At the next desk a man with a Guild lapel pin is researching drains, or has a drains box open in front of him.
- `job_wren_reading_room` `c3`: The draft is on top. It has a wax seal the size of a jam lid.
  - option "Open it now": The seal thumps the desk. The man looks up from the drains and keeps looking.
  - option "Outlast him": You read a ratepayers' list until he gives up and goes for a sandwich. It's late by then.
- `job_wren_reading_room` `c4`: Clause seven is four lines in a clerk's hand. It says no Warden may sit without the Registrar's count of the members, and spells Registrar two ways.
- `job_wren_reading_room` `c5`: You copy both spellings. The archivist collects the box and tells you it was last requested by a Dr Ingram, who asked whether pages could be removed.

**Wren — "The Proxy"**

- `questOffers.wren_proxy.pitch`: "Mrs Pettifer has been a full member of this Guild for fifty-one years and hasn't attended for nine. Her vote still counts. Take her this letter, bring back her proxy, and don't mention it at the Hall."
- `questOffers.wren_proxy.message`: Highgate. She'll offer you sherry. Accept it, and don't finish it.
- `questOffers.wren_proxy.done`: Signed, dated and witnessed by a neighbour. It's the tidiest thing to reach me this year. I'm obliged to you.
- `questOffers.wren_proxy.foundOutLine`: Ingram's clerk was posting a summons on Mrs Pettifer's street. They know who called. It's in their ledger now, which is worse than mine.
- ToDo step (`objectives.json job_wren_proxy`): "Fetch Mrs Pettifer's proxy from Highgate for Wren. Check Contacts."
- `job_wren_proxy` `c1` [{weekday} — Highgate]: Mrs Pettifer lives behind a Highgate hedge that has been allowed to make its own decisions. The letter in your pocket is sealed with the Registrar's stamp, slightly crooked.
- `job_wren_proxy` `c2`: A young man with a Guild satchel is working down the street, checking house numbers against a list.
- `job_wren_proxy` `c3`: He is three doors off and in no hurry.
  - option "Ring the bell": The bell plays most of a hymn. The satchel turns round well before the end.
  - option "Walk the block": You do the block until he's gone. The block is uphill in both directions.
- `job_wren_proxy` `c4` (Mrs Pettifer): "Wren." She holds the letter at arm's length. "Still counting, is Wren. Somebody ought to. Sherry?"
- `job_wren_proxy` `c5` (Mrs Pettifer): She signs with a fountain pen that has been waiting. "I stopped going when they locked the stores from the members. Tell Wren I remember where the key was."

**Courier — "Locker 17"**

- `questOffers.courier_locker.pitch`: "There's a parcel locker by Old Street roundabout. Number seventeen. I filled it for {leader} for a year, then they changed who empties it and didn't tell me. Go and see what's in there. I can't, they know my helmet."
- `questOffers.courier_locker.message`: Code's 4471. If it beeps twice, that's normal. Three times isn't.
- `questOffers.courier_locker.done`: So that's who they've got doing my round. Good. I mean it's not good. But now I know, and I don't forget who went.
- `questOffers.courier_locker.foundOutLine`: Locker's got a camera. The desk has a still of you at seventeen, and they've asked me who your friend is. That's cost us both.
- ToDo step (`objectives.json job_courier_locker`): "Empty Courier's locker on Old Street. Check Contacts."
- `job_courier_locker` `c1` [{weekday} — Old Street]: The lockers stand in a yellow bank beside a vape shop, humming. Seventeen is at knee height, so you'll be crouching with your back to the road.
- `job_courier_locker` `c2`: A man on a moped is eating noodles at the kerb with his engine off. He has a Network lanyard tucked into his shirt.
- `job_courier_locker` `c3`: The screen is waiting for a code, and he can see it from there.
  - option "Key it in": Each digit beeps. The noodles stop on the third.
  - option "Wait him out": You read every flavour in the vape shop window. He finishes, stretches and rides off.
- `job_courier_locker` `c4`: Inside is a jiffy bag of blank SIM cards and a receipt for a burger. The receipt has a rota pencilled on the back.
- `job_courier_locker` `c5`: You photograph the rota and put everything back the way it was, burger side up. Courier will want the rota before the next round goes out.

**Courier — "Platform Fourteen"**

- `questOffers.courier_platform.pitch`: "Danuta does the night rota for the people who watch our veins. She knows which one {leader} has stopped looking at, but she won't say it on a phone, and not to me, because {leader} has me followed on Thursdays. Meet her. Bring nothing back on paper."
- `questOffers.courier_platform.message`: London Bridge, the bench under the departures board. She has a wheeled case and no patience.
- `questOffers.courier_platform.done`: Danuta says you listened and didn't write anything down. She's never said that about me. I've done my end before anyone at the desk looked up.
- `questOffers.courier_platform.foundOutLine`: One of the desk's people was at London Bridge and watched you two not talking to each other. Badly, they say. It's got back.
- ToDo step (`objectives.json job_courier_platform`): "Meet Danuta at London Bridge for Courier. Check Contacts."
- `job_courier_platform` `c1` [{weekday} — London Bridge]: London Bridge at rush hour is several thousand people moving at once. Danuta sits under the board with a wheeled case, doing a word search.
- `job_courier_platform` `c2`: By the ticket barriers a woman in a teal fleece has let three trains to her apparent destination leave without her.
- `job_courier_platform` `c3`: The bench has one free seat, directly beside Danuta.
  - option "Sit down now": You sit. Danuta circles a word, hard. The fleece turns a few degrees.
  - option "Await the rush": You buy a bad coffee and hold it until the next cancellation fills the concourse.
- `job_courier_platform` `c4` (Danuta): "Don't look at me. Seven across is the postcode." She tilts the book. "Seven down is how long since anyone from the desk went to see it."
- `job_courier_platform` `c5` (Danuta): "Tell your courier I'm not doing this for the cause. There isn't one. I'm doing it for the Christmas rota."

**Pryce — "Luncheon"**

- `questOffers.pryce_luncheon.pitch`: "Once a month {leader} takes luncheon at a club on Pall Mall with somebody who is in no diary. I'd like a name. Anyone from my office would be recognised, and you, with respect, would not."
- `questOffers.pryce_luncheon.message`: The bus stop opposite the club. Luncheon ends at three. It has never ended early.
- `questOffers.pryce_luncheon.done`: I know that name. So will some other people, when it suits me. That was neatly done, and you're on the good list.
- `questOffers.pryce_luncheon.foundOutLine`: The club's porter keeps a note of loiterers, and Fairweather reads it over the port. You're described. So, by implication, am I.
- ToDo step (`objectives.json job_pryce_luncheon`): "Find out who Fairweather lunches with, for Pryce. Check Contacts."
- `job_pryce_luncheon` `c1` [{weekday} — Pall Mall]: The club has no name on the door. You stand at the bus stop opposite and let several buses go.
- `job_pryce_luncheon` `c2`: The porter comes out in a bottle-green coat to look at the weather, and then at you.
- `job_pryce_luncheon` `c3`: The door opens. Two figures pause on the step, under one umbrella.
  - option "Get closer": You cross for a better look. The porter watches you the whole way.
  - option "Keep your distance": They talk on the step for most of the afternoon. You learn the whole of route 9.
- `job_pryce_luncheon` `c4`: One is Fairweather, saying nothing with great warmth. The other has a ministerial car and a carrier bag he's trying to keep out of sight.
- `job_pryce_luncheon` `c5`: The car's pass is on the dashboard with a name on it. You write it on your hand. Pryce will want it before it washes off.

**Pryce — "The Retired Gentleman"**

- `questOffers.pryce_archivist.pitch`: "A Mr Abbott kept the Conclave's minutes for thirty years, including the ones that weren't taken. He retired with a copy. {leader} believes he's gaga. I'd like you to collect an envelope from him before anyone revises that opinion."
- `questOffers.pryce_archivist.message`: St James's Park, the bench facing the pelicans. Take seed. He won't talk to a person without seed.
- `questOffers.pryce_archivist.done`: Mr Abbott's handwriting is as good as ever, and so is his memory. I'm very pleased. I don't say that in writing, so enjoy it.
- `questOffers.pryce_archivist.foundOutLine`: Somebody from the chamber walks in that park at lunch. It has been minuted that you call on retired staff. Fairweather has initialled it.
- ToDo step (`objectives.json job_pryce_archivist`): "Collect Mr Abbott's envelope in St James's Park for Pryce. Check Contacts."
- `job_pryce_archivist` `c1` [{weekday} — St James's Park]: Mr Abbott is on the bench in a tie and slippers, with a tartan flask. A pelican is standing closer to him than you would allow.
- `job_pryce_archivist` `c2`: Two benches down, a young man in a very good suit is feeding the ducks from an empty hand.
- `job_pryce_archivist` `c3`: Mr Abbott pats the envelope in his inside pocket and raises his eyebrows.
  - option "Take it now": You take it in plain view. The young man's hand stops mid-scatter.
  - option "Feed the birds": You feed birds until the young man is called away. Then Mr Abbott hands it over.
- `job_pryce_archivist` `c4` (Mr Abbott): "They think I've gone," he says, pouring tea into the lid. "I let them. You get left alone, and the tea's the same."
- `job_pryce_archivist` `c5` (Mr Abbott): "Page one is who owns what. Page two is who was told they did. Give Pryce both, and watch which one gets read."
