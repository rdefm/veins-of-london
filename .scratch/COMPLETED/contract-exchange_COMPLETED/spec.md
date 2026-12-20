# Contract Exchange: agreed decisions

Mockup (approved, canonical for layout and flow): `.scratch/contract-exchange/mockup.html`. Its data, its "Mock controls" side panel and its item prices are placeholders.

## Priority order
- ▲▼ buttons replace drag-and-drop on active contracts.

## Sales screen
- Manage → Sales has two sub-tabs: **My contracts** (active, delivery order) and **Exchange** (incoming offers, "Who wants what", Propose).
- Passive offers stay, at a lower random rate, and are browsed in Exchange.

## Who and what
- Any faction the player has met (at least one of its members is a contact). Hostile refuses.
- Any ore or item can be offered. Needs come from the live sim.
- One live contract per faction + good, counting passive ones. E.g. one Time Pearl contract with the Collective at a time.
- No slot cap. Proposing needs a working Sales contact. Length 1-8 weeks (1 = one-off).

## Acceptance
- Ceiling price is deterministic apart from a small daily mood per faction. The mood range is visible.
- Wanted units are worth more; units above the need (or unwanted goods) are priced as resale at a profit.
- Modifiers: relation, Sales level (raises ceiling only), mood, Be a Lady.
- Be a Lady and Prophet's Breath apply while their timed effect is active. Sending a proposal consumes nothing.
- Prophet's Breath shows the exact ceiling.
- A refusal blocks that faction + good until tomorrow.

## Relation
- Filled periods raise relation, on passive offers too. Short/missed periods cost relation on the player's own proposals only.

## Numbers (provisional, tagged for balance; live in data, recorded in REFERENCE.md)
| Thing | Value |
|---|---|
| Ceiling, wanted units | 1.25 × London quote |
| Ceiling, resale units | 0.85 × London quote |
| Relation modifier | relation / 500, clamped ±10% |
| Sales level modifier | +3% per level above 1 |
| Faction mood | uniform within ±5% |
| Be a Lady | +2% per effect level |
| Relation per filled period, own proposal | +2; +3 if price ≤ 1.1 × quote; +1 if the good was unwanted |
| Relation per filled period, other contracts | +1 |
| Weekly contract relation gain cap | +4 per faction |
| Short or missed period, own proposal | -2 |
| Random offer chance | base 0.30, +0.05 per Sales level, max 0.50 |
| Price unit | ore per 10, items each |
