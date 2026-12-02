# Spec: Raid allies on standby + early/mid-game event set

Status: ready-for-agent

Companion: `premises.md` (this folder) holds the 18 event premises, each marked one-off or repeatable. Each premise is reviewed separately before its own write-up ticket.

## Problem Statement

**Raids contradict themselves.** Before a raid I pick which allies to bring (e.g. "Bring Archie"), but every raid card is written as if I'm alone. Allies appear only if a fight breaks out, with no explanation of where they were. Choosing a crew feels meaningless, and the prose and the mechanics disagree.

**The early and mid game is thin on story.** Between the prologue and Biz Act 2, most of my contact with Archie, James, the Guild, the Collective and my own business is menus. There are few events that:
- make a deal feel like a scene: spotting an ambush, sizing up a buyer, haggling;
- give me recurring, varied reasons to deal with people I already know.

The repeat beats that do exist are either mechanical (Archie's tag-along deal is a message and a modal) or one-offs.

## Solution

**Raids: the player goes in alone and allies wait outside.** When allies come along, an opening card says that one person is quieter than a crew, so they wait out of sight. If the raid turns into a fight or reinforcements arrive, the allies rush in, and the cards at those moments say so. Stealth odds don't change with allies present. Allies still enter combat exactly as they do now. Nothing in the existing raid prose is rewritten; the ally cards and lines are added only when allies came along.

**Events: 18 new early and mid-game events** (premises in `premises.md`):
- 3 Archie deals, 3 James, 3 Guild, 3 Collective, 3 player business, 3 generic;
- 15 one-off, 3 repeatable (James's Blue Box, the Collective Share-Out, Nadia's 3pm).

Rules every event follows:
- **Built around an item.** Calc's only use is crafting into items, so each event turns on a specific item suited to the situation. Raw calc appears only when the buyer is a crafter (James).
- **Deal events are real sales.** The player hands over items they actually hold, at a price settled inside the event. Spotting, reading the buyer and haggling move that price. A missed ambush means a fight. None of this touches BizBrief contracts.
- **Repeatables vary.** A repeatable plays a different variant each time it comes round.
- **Delivery:** most events are started from a contact's text in the Contacts app, as Archie's deals and James's Dial beats are now. Faction errands come through the existing favour system and generic events through the district deck. Each event's write-up confirms its own route.
- **Timing:** every event sits between the end of the prologue and Biz Act 2.
- **Writing:** every event meets `docs/writing-guide.md`: concrete hook, one memorable moment, two anchor jokes, real danger.

## User Stories

### Raids

1. As a player raiding with allies, I want the opening card to tell me why I'm going in alone, so that choosing allies and then sneaking in solo makes sense.
2. As a player raiding without allies, I want no mention of a crew, so that solo raids read exactly as they do now.
3. As a player, I want bringing allies to leave my quiet-approach odds unchanged, so that bringing backup is never a stealth penalty.
4. As a player whose raid turns into a fight, I want a line showing my allies arriving, so that their appearance in combat is explained.
5. As a player whose raid draws reinforcements, I want my allies to be shown meeting them, so that bringing them visibly paid off.
6. As a player, I want the prose to name the allies who actually came, so that it never mentions someone I left behind.
7. As a player, I want an ally who's no longer fit to fight when combat starts (KO cooldown, etc.) to stay consistent with what the cards said, so that prose and combat agree.
8. As a player raiding a vein, the shop, the arches, the playground or a stockpile, I want the same ally handling everywhere, so that it doesn't depend on which raid I picked.
9. As a writer, I want one condition meaning "allies came along" (and which ones), so that I can show or hide ally cards and lines in any event.
10. As a writer, I want the existing raid prose left untouched, so that this change only adds.

### Deal events

11. As a player, I want a deal event offered only when I hold the items the buyer wants, so that I'm never offered a sale I can't make.
12. As a player, I want the event to check again at hand-over that I still hold the items, so that selling elsewhere in the meantime is handled cleanly.
13. As a player, I want the items to leave my stock and the cash to arrive when the deal closes, so that the scene has real economic weight.
14. As a player, I want the deal price based on the same pricing as an ordinary sale to that contact (quality tier, district price adjustment, the contact's cut), so that event deals are consistent with the rest of the economy.
15. As a player, I want a good read or a good haggle to raise the price for this deal, so that skill and observation pay.
16. As a player, I want a bad read or a failed haggle to lower the price or cost me the deal, so that the choices carry risk.
17. As a player, I want to be able to spot an ambush before it springs, so that observation can save me a fight.
18. As a player who misses an ambush, I want a real fight, so that the danger is sincere.
19. As a player, I want deal income recorded like any other sale (bank log, business stats), so that my books stay accurate.
20. As a player, I want a deal's effect on my relationship with the contact shown, so that I see how it changed things between us.
21. As a player, I want a deal's price to affect only that deal, so that BizBrief contracts and offers are unaffected.
22. As a player, I want to be able to walk away from a deal, so that I'm never forced into a bad sale.

### Delivery and timing

23. As a player, I want most new events to arrive as a text from the contact in the Contacts app with a button to start it, so that they feel like part of my relationships.
24. As a player, I want Guild and Collective errands to arrive as faction favours, so that keeping or failing them affects my standing as favours already do.
25. As a player, I want generic events to come up while I'm out in districts, so that London feels busy.
26. As a player, I want each event to appear only when it makes sense in the story (after the prologue, after I've met the people involved, before Biz Act 2 content I haven't reached), so that nothing references people or places I don't know yet.
27. As a player, I want a pending event text to wait sensibly or expire, so that my inbox doesn't fill with stale offers.
28. As a player, I want one-off events to play once only, so that their memorable moment stays special.

### Repeatables

29. As a player, I want James's Blue Box run to come round now and then with a different supplier and trick each time, so that it's an errand with a story rather than a chore.
30. As a player, I want the Share-Out to have a different shortfall and culprit each time, so that I can't solve it from memory.
31. As a player, I want Nadia's 3pm order to put a different obstacle in my way each time, so that the route choice stays a real decision.
32. As a player, I want a repeatable never to play the same variant twice in a row, so that it stays fresh.
33. As a player, I want repeatables spaced out by a cooldown, so that they don't crowd out other content.
34. As a player, I want a reload of the same day to replay the same variant and rolls, so that save-scumming doesn't reroll the story.

### Content quality

35. As a player, I want every event to open on concrete pressure (money, a deadline, a person), so that I want to keep reading.
36. As a player, I want every event to have one moment I'll remember it by, so that none of them feels like a fetch quest.
37. As a player, I want the items to suit their situations (Bloom for a florist, Déjà Vu for an exam cheat), so that the world's economy makes sense.
38. As a player, I want threats played straight and jokes placed beside them, never on top, so that the tone matches the rest of Vein.
39. As a player, I want returning characters (Archie, James, Des, Nadia, Hakim, Owen, Ingram) to sound like themselves, so that the cast feels consistent.
40. As the owner, I want each event delivered first as a writing-guide proposal for storyboard review, so that I approve the prose before it goes live.
41. As the owner, I want new characters and canon stretches flagged, so that I can approve or cut them.
42. As the owner, I want new prose flagged `PROSE-REVIEW`, so that I can audit it.

## Implementation Decisions

**Raids**
- Option C only. No per-ally choices or rolls, and no ally-specific assist options (rejected as too costly to write).
- Bringing allies is unchanged: chosen on the site sheet, gated by the raid-assist threshold, passed into the raid event's context, and checked again when combat starts.
- A new **event condition** reads the allies in the live event's context. It can test "any allies present" and "this ally present", and it works wherever conditions are used: option `requires`, mods and conditional cards. Raid prose uses it to show the opening card and the arrival lines.
- Allies-present adds no mod to any check. Odds are identical with and without allies.
- The opening card and arrival lines are added to every raid event that accepts allies: vein (yard), shop, arches, playground and stockpile. Existing cards keep their text, keys, effects and order, and added cards take new keys.
- Combat is unchanged: allies join the fight as they do now.

**Deal events**
- A new **event effect** sells items held by the player through the existing contact sale path, rather than new pricing. It names the contact, the item, the quantity, a price multiplier (or an amount carried from the event's context), and optionally a tier.
  - It consumes stock the way ordinary sales do (shared stock before the stash, tiers preserved), pays cash, records the sale in the bank log and business stats, and applies that contact's normal cut and relation rules.
  - Archie's cut and mugging logic stays in the existing sale system. The event's own fight or ambush replaces the random mugging roll for that deal.
- Price moves are authored as choice outcomes that set the multiplier for that deal, using existing event mechanisms (context values, flags or choice memory). The multiplier lives only in the event's run state.
- Deal offers are queued only when the player holds the required items. The hand-over option is gated on still holding them, and is disabled with a reason otherwise.
- An ambush uses existing observation reads and checks for spotting. A missed ambush starts a fight through an existing event fight op.

**Delivery**
- **Default:** the contact queues a pending message whose kind is the event id, and the Contacts app button starts the event. This is the existing pattern used by James's Dial beats and recipe sellers.
- Guild and Collective errands use the existing faction favour route (event favours, settled by the favour kept/failed ops).
- Generic events join the weighted district deck.
- Each event's write-up names its route, its gate flags (post-prologue through Biz Act 2 content, plus having met the characters involved) and the flag it sets when seen.

**Repeatables**
- Each repeatable has at least three authored variants, as one event whose cards vary by a selected variant key, or as spliced card sets chosen from the context.
- The variant is chosen when the event is offered: seeded and stable for that run key, never the same as the previous one.
- Each repeatable has a cooldown in days, kept in data, between plays.
- Repeatables are marked `repeatable: true`, so rolls are keyed by run.

**Content process**
- Each premise is reviewed on its own in `premises.md`.
- An approved premise becomes a writing-guide §6 proposal (`<event-id>-proposal.md`), reviewed in the storyboard tool and promoted to live data through the implement-storyboard-event flow.
- All prose meets `docs/writing-guide.md` and the character voice guide. Every event names its memorable moment in its intent note.
- Each event uses item ids exactly as the recipes data spells them.

**Docs:** the new condition, the new sale effect and the repeatable variant and cooldown rules are documented in REFERENCE §3.9a, and new or changed systems get a CODEMAP entry.

## Testing Decisions

- **Seam 1, the event engine:** events are driven for real through start, choose and advance, with checks forced and observation reads seeded, never by checking internals. Prior art: the raid shop and vein raid yard tests.
  - Raids: with allies in the context, the opening and arrival cards appear and name the right allies. Without allies, the card sequence matches today's exactly. Check odds are identical either way.
  - Deals: after the hand-over, the stock is reduced by the right amount and tier, and cash rises by the expected price (base contact pricing × the event's multiplier). A sale is recorded and relation changes. Without stock, the hand-over is unavailable. Walking away changes nothing. A missed ambush starts a fight; a spotted one doesn't.
  - Repeatables: two consecutive offers never pick the same variant, a reload on the same day replays the same variant and rolls, and the cooldown holds off a re-offer.
- **Seam 2, delivery:** each delivery route queues and starts the right event.
  - Pending contact message → event start, through the existing messages and contacts flow.
  - Favour issue → event, as in the existing diplomacy tests.
  - District deck → event, as in the existing district deck and district events tests.
  - Gate flags: an event isn't offered before its gate or after its window.
- **Seam 3, content lint:** the existing event content lint covers every new event automatically (labels, gotos, keys, tags, observations rules). Item ids referenced by events must exist in recipes.
- Tests check behaviour seen from outside the system, never private helpers. They follow the hang rules: state is set directly, any card-walk loop is capped, and each event is addressed by card key.

## Out of Scope

- Per-ally raid options, rolls or assist actions (option B/C+).
- Changes to how allies are chosen or gated, or to how they fight once in combat.
- BizBrief contracts, offers or recurring-sale pricing.
- New items, recipes or crafting changes.
- Late-game content (after Biz Act 2) and new questlines.
- Rewriting existing raid prose or `raid_arches` placeholder prose. Filling in the arches placeholder text is separate work.
- Event art and storyboards (handled later with the event-storyboard skill).
- Rebalancing the existing Archie tag-along deal or random mugging.

## Further Notes

- **Canon stretches** needing owner sign-off when their premise is reviewed:
  - A3: Archie's PE teacher, a new named character.
  - B2: a Network scout in the player's business.
  - B3: a Firm front buying from the player.
  - X1: a Conclave clerk other than Fairweather.
- **Owen** appears only after his recruitment beat in Biz Act 1 (B1).
- **Ingram** is the Guild's speaker for G1–G3.
- **C1 vocabulary:** the Root Feed share-out must avoid gardening words.
- Repeatable cooldown lengths and price multipliers are placeholders until tuning. Mark them as such in data and REFERENCE.
