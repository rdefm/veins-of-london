# Vein

A mobile-first, menu-driven London urban-fantasy economy game (Godot 4.4 port). See `CLAUDE.md` for the project constitution and `docs/REFERENCE.md` for canonical mechanics.

## Language

**Body / Mind / Soul**:
The three top-level player skill buckets. Body is the Combat skill (`bodySkill`/`bodyXP`; sub-skills are the Move Book moves); Mind (Sense, Crafting) and Soul (Cultivating) have their own level/XP. Every player sub-skill XP award (Sense, Crafting, Cultivating, player move use) also pays its bucket `floor(amount × bucketXpShare)` (0.20); contact/NPC/staff XP never does. A bucket's level is its own, not derived from its sub-skills. Feats per level live in `data/skill_feats.json`.

**Observation**:
A scene's readable content, defined per event (`observations`) and named by a card's `observe`. One **read** rolls once per listed ore and shows a block of insight each. Spec in REFERENCE §3.9d.

**Read**:
The act of performing an observation (`Observation.read()`): first read rolls, later reads return the stored results. Free; never triggers detection.

**Tier** (observation):
One nested depth of an ore's block (best first, each with its own base chance and text). A read lands the best tier whose roll succeeds, else the block's miss text.

**Sense**:
Player skill (`player.senseSkill`/`senseXP`, curve `data/sense.json` `senseXpLevels`, 11 entries, levels 6-10 placeholder). Perception; levelled by prospecting (`sites.json` `prospectSenseXp`) and, later, observation.

**Lens**:
A Dial component with one ore and a tier (`{ ore, tier }`): decides which ore the Dial sees and how strongly; does nothing without a Dial. Owned in `player.lensInventory`, loaded in a Dial's `lenses` (one per ore per Dial, slots by Dial level). Player [[Sense]] level decides which kinds of lens effect are live. "Movement powers the Dial, Lenses see, Complications cast."
_Avoid_: "eyepiece" (UI dressing only), "attunement" for the lens itself.

**Tenure**:
Whether the player rents or owns their current home tier (`state.home.tenure`, `"rented"`/`"owned"`). Rented pays the tier's rent (`dailyCost`) each rollover; owned pays utilities. The bedsit is rent-only. See ADR 0006.
_Avoid_: "lease", "mortgage" — neither exists.

**Site**:
A prospected plot in a district (`state.world.sites`) with fixed tier/ore/bonuses, visible before it's claimed. A site is not a vein — it's the *land*; a vein is what grows on it once seeded.
_Avoid_: plot, spot, location (as a synonym for site — "location" is the vein's flavour-text address string)

**Unclaimed** (site state):
A site with `claimed == false AND factionVein == null`. Only unclaimed sites are eligible for the player to seed, and only unclaimed sites are eligible for the prospect re-roll when a district's `siteCap` is full.
_Avoid_: using "unclaimed" loosely to also mean faction-claimed — they are a distinct third state, not a variant of unclaimed.

**Faction-claimed** (site state):
A site a named faction (`collective`/`firm`/`guild`/`network`/`conclave`) has taken (`factionVein != null`, a real vein object); `claimed` stays `false`. Untouchable by the player in M1 — not seedable, not reroll-eligible. Can only leave this state via the faction vein's own growth-collapse-at-zero (deleted outright, not reverted — same roll a player vein's site faces, see `Cultivating.collapse_vein()`) or, in M2+, player reclaim-by-combat. (A separate independent daily-kill roll, NPC-abandonment, existed here until bugfixes-73/adr/0004 removed it — collapse-at-zero is now the only way in.) Formerly an anonymous `npcClaimed` boolean with no identity or vein — retired by faction-vein-ownership T01 (`.scratch/faction-vein-ownership/`); every non-player claim now names a real faction end to end.
_Avoid_: "unclaimed" (see above), "NPC-claimed" (retired term), "lost" as a state name (it's a UI/flavour word, not the field name)

**siteCap**:
Per-district hard cap on total sites — unclaimed + player-claimed + faction-claimed, all counted together. When prospecting would exceed it, no new site is created; instead the district's worst *unclaimed* site is deleted and re-rolled.

**Vein**:
A cultivable orichalchum source the player or a faction has grown on a claimed site. Carries one signed axis, `growth` (0..ceiling, neutral 50) — see [[Growth]] — rather than a permanent level; a vein never permanently improves, only its terroir (see [[Terroir]]) does. A faction vein lives embedded on its site (`site.factionVein`), carries a `factionId`, and is otherwise the same shape as a player vein (see `systems/cultivating.gd`'s `make_vein()`). Distinct from the site itself — see [[Site]].

**Growth**:
A vein's one state axis (`vein.growth`, 0..ceiling, neutral 50), from the vein-growth-state PRD (`.scratch/vein-growth-state/`). Replaces the old `devBar`/`level`/`charged`/`chargeBlocks` quartet entirely. Left alone, it drifts daily toward whichever wall (0 or the ceiling) it was last left leaning, accelerating with distance from neutral; the player pushes it back with Cultivate (toward the ceiling) or Prune (toward 0). See [[Band]], [[Prune]], [[Rampant]].
_Avoid_: "charge"/"charged", "dev bar"/"devBar" — retired terms; a vein's magnitude is now [[Growth]] read through its [[Band]]. Where a scalar is needed (raid targeting, faction income, combat scaling) it's `Cultivating.combined_magnitude(vein)` (`value_tier(vein) + (level - 1)`, cultivation-refining ticket 02), not raw `value_tier()` or "level" alone.

**Band**:
The named range a vein's [[Growth]] currently falls in (`collapsed`/`barren`/`sparse`/`thinning`/`dormant`/`taking`/`lush`/`wild`/`rampant`), each with its own daily drift rate — symmetric around neutral. `dormant` (45–55) is the deliberate "safe to leave alone" band: zero drift, zero yield, the player's answer to holding more veins than they have blocks.

**Prune**:
The player action that pushes a vein's [[Growth]] left (toward 0), converting growth points above neutral into ore. Comes in light (-15) and hard (-40, at a yield bonus) depths. Replaces the old "harvest" action — pruning at or below neutral always yields nothing, so cutting depth is a real decision, not a formality.

**Rampant**:
The band at a vein's growth ceiling (100, or 120 with the `wildCeiling` terroir bonus) — stable, maximally productive, and the game's highest-value raid target. A vein that stays rampant long enough self-seeds a new player vein nearby (vein-growth-state ticket 02).

**Terroir**:
The land itself — a site's tier (`poor`/`fair`/`rich`/`saturated`, driving `terroirYieldMult` directly, and capping how far a vein's earned `level` can rise — see below) and its discovery bonuses — carries much of a vein's long-term progression, alongside the vein's own earned level; growth (condition) itself is never permanent. Which sites you hold matters far more than any one vein's condition history. `data/sites.json`'s `discoveryBonusPool` is `["vigour", "wildCeiling", "yield"]`: `wildCeiling` raises `Cultivating.ceiling(vein)` from 100 to 120; `yield` boosts the rolled prune amount. `vigour` no longer affects drift as of cultivation-refining ticket 01 (which replaced the old band-based drift table with a level-driven formula) — currently unused pending a later ticket. Landed in vein-growth-state tickets 01 (ceiling plumbing) and 05 (the rename and the effects themselves).

Every vein also carries a persistent `level: int` (1..`Cultivating.level_cap_for_tier(tier)`: poor 2 / fair 3 / rich 4 / saturated 5), seeded at 1 on creation and unrelated to `growth`/`value_tier()`. It scales nightly drift magnitude (`level + rand(1,5)`, R§1.2/§8.3) and, via `Cultivating.combined_magnitude(vein)` (cultivation-refining ticket 02), blends into every value_tier consumer (raid-factor value mods, faction targeting/income, combat scaling, the map's growth ring). Ways to raise or lose it land in later cultivation-refining tickets (05/06/07).

**Stance**:
The stored political posture of a faction pair, or of the player with a faction: Partner, Neutral, Business rival or Hostile. Read from relation bands, but only flips after relation has stayed in the new band for a few days. Business rival needs the two sides to compete (shared ores or items); without that, the middle band is Neutral. A pair has one stance and one shared relation.

**Pressure**:
How hard a faction is leaning on another actor (the player or another faction). Each day the faction weighs the actor's threat (share of its ores and crafts, veins on its home ground, overall size, supplying its enemies) against its dependence on them (supply and contracts), and relation drifts by the difference, capped. The player sees it as a label per faction: Calm, Watching, Annoyed, Moving against you.

**Escalation**:
How a faction acts on its pressure: through its archetype's menu of moves, gated by relation band. Warning first once relation is clearly negative, then market moves as it sinks further, then the raid rung once it is Hostile or below its raid threshold. It always warns before its first move in a new band, picks the affordable move that hurts most, and makes at most one move per target per cooldown. Raids it decides resolve at the next rollover.

**Turf**:
A district's live political state, recomputed each daily tick from who holds the most veins there (the five factions and the player). Stored as `state.turf`.

**Control**:
Turf tier of the top contender in a district when it leads second place by at least `controlMargin` (2) veins. The controller is a faction or the player.

**Foothold**:
Turf tier of a non-controller holding at least `footholdShare` of a district's claimed veins. Effects at reduced strength.

**Contested**:
A district with claimed veins but no controller (top two within the margin).

**Harassment**:
The escalation rung between warning and market moves. A hostile faction queues an authored event against one of the player's veins in its turf; what the event leaves behind persists in `state.harassment.active` and worsens while ignored.

**Grudge**:
A score to settle a faction holds after a successful raid on the player's vein. Answered by a player raid on that faction or a security upgrade in the grudge district within the window; unanswered, it expires into a decaying "looks soft" pressure on every faction's Threat toward the player.

**Warmonger**:
A rolling score of the player's violent hostile acts (raids, stockpile raids) over a window. Non-violent moves never count. High, other factions close ranks against the player; higher, they coordinate (shared intel, joint raids).

**War**:
Two parties (two factions, or the player and a faction) are at war while their stance is Hostile and a hostile act (raid, flood, stockpile raid, shortfall steal) passed between them within the last week. It ends after a quiet week, when the stance leaves Hostile, or on a truce. Civil business rivalry, however bitter, is not war. A faction-pair war is a Ticker headline.

**Weariness**:
How worn down a side is by its wars, 0–100. It rises each day at war: most from losses (veins, stock, fights), then extra wars at once and, for a faction, each day it loses money; least from days at war. It eases out of war. A faction's thresholds say when it will accept peace and when it will offer it; the player's meter makes Archie and James nag, and at the extreme the next peace offer binds.

**Establishment profile**:
What marks a faction as the establishment (only the Conclave): more and better guards on its veins and stockpile, and far more weariness needed before it will make peace. When a war with the player turns against it, it calls its partners in (they turn Hostile at once, skipping the usual few days) and hires extra guards.

**Truce**:
A signed ceasefire between two parties for a set number of days: no moves between them, their relation reset to just above Hostile, and a small relation boost each day it holds. Moving against a truce partner breaks it and costs the breaker relation with every faction. Factions at war sign truces with each other once both are weary enough; a signed faction truce is a Ticker headline.

**Intel level**:
How much one side knows about another, read from an intel meter (0–100) held for every observer → target pair: the player on each faction, and each faction on the player and on each other. Levels unlock in order: holdings, stockpile location, stockpile security, stash detail. Vein security is never an intel level; it is known only from fresh scouted security. Scouting and raiding the target raise the meter; it fades slowly each day; a stockpile relocation drops everyone below stockpile location. What a level doesn't reach stays hidden.
_Avoid_: "intel" for the Network's timed per-site tips (those are site intel).

**Scouted security**:
What the player has seen of one faction vein's security by scouting it: alarms/cameras, guard count, guard strength, guard kit, ward, each found separately. Each is a snapshot as it stood on the day found, so it can go wrong if the faction changes things, and it goes back to unknown after a week. Player only, per vein.
_Avoid_: "site intel" (the Network's bought per-site tips); "intel level" (the faction-wide meter).

**Key member**:
A named person in a faction the player can message and gift to: Lusk for the Firm, Ingram for the Guild, Fairweather for the Conclave, Nadia, Des and Hakim for the Collective, the handler for the Network. One key member per faction is its speaker (Nadia for the Collective): every faction message to the player comes from the speaker, never from the faction as a faceless whole.

**Contender**: a key member with seat `speaker` or `lieutenant` (opposing `hawk`/`dove` outlooks); Hakim is a non-contender member.

**Standing**: 0–100 per contender (`factions[id].standing[contactId]`), hidden unless the player has an inside man in that faction, distinct from the player's personal `relation` with them.

**Leader**: the contender currently leading a faction (`factions[id].leader`); the speaker follows the leader.

**The Network**:
In-fiction name for the game's map screen (a Beck-style transit diagram). Never call it "the tube map," "the Underground," or "London Underground" in player-facing text — see `plans/M1-LONDON.md` D4.1 for the legal rationale.

**Combatant** _(draft, ticket 01 combat-refining, 2026-09-19)_:
A single fighting entity in a fight — the player, an ally or an enemy (one `combat.combatants[]` entry, REFERENCE §3.7b). Has one persistent identity for the fight's duration (HP, KO state) even though it owns several [[Action]]s a round; the turn-order strip (`docs/combat-animation-vision.md` §2.4) renders one card per action, not one per combatant.

**Selection** _(combat port, REFERENCE §3.7a Targeting)_:
The combatant the player's next pick aims at — the player, an ally or an enemy — set by tapping a strip card or a combatant sprite. Screen view state, not part of `state.combat`. Distinct from scroll position in the turn-order strip: scrolling to inspect an upcoming action never changes it.

**Guard state** _(combat port, REFERENCE §3.7b)_:
Every [[Combatant]] is either **Open** or **Guarded**. A hit on an Open combatant does full damage; on a Guarded one, chip (×0.25). Set by the combatant's last [[Action]] (Guard → Guarded, Strike/Stun/Leg it → Open, items and Dial casts leave it unchanged) and carried across rounds; everyone starts a fight Guarded.
_Avoid_: "stance" — that's a faction term (see [[Stance]]).

**Action** _(combat port, REFERENCE §3.7b)_:
One entry in a combatant's [[Round plan]]: a move (Guard, Strike, Feint, Stun, Leg it), an item use or a Dial cast. Actions per round come from Combat Skill level. Rewind is a command, not an action.
_Avoid_: "turn" — a round holds several actions per combatant.

**Round plan** _(combat port, REFERENCE §3.7b)_:
A combatant's ordered [[Action]]s for one round. Enemies commit theirs at round start (shown as intents, some unread under fog); allies plan by reading them; the player picks one action at each pause as the timeline reaches it.

**Muscle** _(.scratch/muscle/spec.md)_:
The player's hired guards as individual records in `state.muscle` — each has a generated name (sometimes a nickname), level 1–5, XP, one or two traits, a post and injury/training countdowns. The only source of guard bodies. Not a [[Contact]]; LodedInnit stays skilled staff.

**Post**:
Where a [[Muscle]] guard stands: HQ (`home`), one of the player's veins (cap 4 each) or [[Reserve]]. Moves are instant and free but need the Security Office. Only available guards (not injured, not training) posted at a place count as its guards. "Guarded" is the combat guard-state term, unrelated.

**Reserve**:
The uncapped post for guards not on a vein or HQ: paid, off duty, where new hires land.

**Former guard**:
A dismissed or walked-off [[Muscle]] guard, kept in `state.muscle.former` (cap 20, oldest dropped). May reappear on the hiring board as they left, tagged "Worked for you before".

**Known recipe**:
A recipe in `state.lab.known` — granted by story (James grants Time Pearl) or, later, bought or earned. Knowing it gives its base procedure; only known recipes appear in the recipe book.
_Avoid_: "found"/"discovered" recipe — lottery-bench terms.

**Hidden step**:
An ideal procedure step the base procedure lacks or gets wrong. Each carries one rung (`hint1`, `hint2`, `master`) and is known at a specificity: `vague` (fuzzy region + direction) or `exact` (true band). Specificity only rises.
_Avoid_: "secret" (that's Dial Movement bench secrets).


**London market**:
The one central market every route reads: one quote per good, real stock (items held per tier 1-5, ore untiered). Stock changes only through recorded and nameless flows. Spec in REFERENCE §3.13.
_Avoid_: "the Market" for a place the player visits; Soho Marketplace is that place.

**Soho Marketplace**:
The place the player buys and sells ore and tiered items against London stock (`systems/soho.gd`). Opens when the business Act 1 closing event sets `sohoUnlocked`. Fees come from sell and buy rung ladders by whole-order value; no mugging, relation gain or Archie cut. Spec in REFERENCE §3.13.

**Guild Marketplace**:
The existing faction sell-lane shopfront on the Map, trading directly with a faction. It does not touch London stock. Not the Soho Marketplace.
