# 04 — Propose a one-off contract

**What to build:** from a wanted good, or "Propose something else", the player opens the proposal sheet: faction, ore filter chips (All/Time/Physics/Life/Fate/Emotion), a dropdown with Ore on top and Items below (wanted ones marked, multi-ore items under each of their ores), volume and price. A meter shows will accept / touch and go / too dear, with a breakdown (need or resale, relation, Sales level, mood). Accepted proposals become one-off contracts delivered and paid like any other. Refused ones block that faction + good until tomorrow.

Ceiling per unit = London quote × (volume-weighted blend of the wanted and resale multipliers, plus modifiers). The player's price is accepted if it is at or under the ceiling including today's mood. The amber zone is the mood range.

Volume 1 to 300 (ore in steps of 10, minimum 10). Price in £5 steps. Deadline follows the existing one-off rule.

**Blocked by:** 03

**Relevant files:** `.scratch/contract-exchange/mockup.html` (approved; layout and flow), `.scratch/contract-exchange/spec.md` (decisions and numbers); `systems/offers.gd` (`accept_offer`, `sign_favour_contract` as the sign-at-once precedent, `quote_for_request`), `systems/contracts.gd` (`_delivered_proportion` needs a normal signed quote), `systems/market.gd` (`quote`, `price_lot`, `line_total`), `scenes/modal_layer.gd`, `scenes/modal_registry.gd`, `data/offers.json`, `data/recipes.json`, `docs/REFERENCE.md` §3.10 and §3.13, `CODEMAP.md`

**Status:** ready-for-agent

- [ ] Sheet matches the mockup, including filter and grouped dropdown
- [ ] Ceiling maths lives in a system, constants in data, formula in REFERENCE.md
- [ ] Mood is fixed per faction per day, part of state (save and Rewind safe), so reopening never rerolls
- [ ] Meter updates live with faction, good, volume and price
- [ ] Unavailable with a reason when: no working Sales contact, Hostile, a live contract already exists for that faction + good (passive ones included), or refused today
- [ ] Accepted proposal is marked "Your proposal" in My contracts and joins the bottom of the priority order
- [ ] Old saves load; tests cover blend, each modifier, refusal lock and the duplicate rule

