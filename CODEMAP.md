# CODEMAP

What lives where. Update alongside any add/remove/repurpose (CLAUDE.md step 7). Each row: what a
file owns today, no history.

## autoload/*.gd — global singletons

| File | Purpose |
|---|---|
| EventBus.gd | Central signal bus — systems emit, screens redraw |
| GameData.gd | Loads/validates every `data/*.json` table at boot; scans `assets/combat/territorial<N>/` folders into `TERRITORIAL_VARIANTS` and builds their sprite sets in `combat_templates()` |
| GameState.gd | Pure state tree (Dicts/Arrays/primitives); screens read only |
| Rng.gd | Seeded RNG for every probabilistic system; `stable_unit()` keyed hash rolls + `fresh_seed()` off the global stream |
| SaveManager.gd | Atomic binary (var_to_bytes) save/load/autosave, legacy JSON files still load (.tmp→.bak→main; corrupt main loads .bak + warning notification); VEIN1:+base64(gzip(JSON)) export/import; backfills missing keys, restores JSON ints, version-gated migrations, an always-run list for unbumped changes, founder fix-ups; re-evaluates the Dial questline on load |
| Snapshots.gd | Bounded snapshot-stack helper backing rewind |

## systems/*.gd — static-func systems

Data file per system: see `data/*.json` below.

| File | Domain |
|---|---|
| archie_deals.gd | Archie's daily side-deal roll |
| bag.gd | Bag-drawer toggle; pure `projection(ore_filter, management)` (filters, ore categories, rows, loaded Dial `complication_rows`); `use(key, tier)` for no-target items; `use_complication(i)` casts one via the Dial; `targets(key)` + `use_on(key, target, tier)` for Root Feed/Good Year/Deadweight (veins, HQ), Smelling Salts (contacts), Clean Slate (grudges); `is_management_mode()` |
| bank.gd | Cash transaction log; `credit`/`debit` move player cash + log (+ optional revenue/expense tally, or unlogged); debit refuses past zero, never clamps |
| barometer.gd | Economic/social/political barometer (Ticker) + faction prefs; active-state change recency and News order; merged effects incl. item-demand multipliers; structured faction headlines (`push_headline`) and dated wire-article text (`wire_article`); one-off queued faction pushes (`queue_push`) |
| production_settings.gd | Master + per-recipe override production setting sets (`state.production`): defaults, `resolve()`, `set_field` (copies master into override), `revert`, master edits (`set_sell_above`, `set_master_production`, `set_master_sell_above`), load `sanitize` (drops legacy `keep`) |
| auto_sell.gd | Daily auto-sell pass (R§3.6): per-recipe rule (resolved `sellAbove`/`mood`) + setters, protected floor (`max(sellAbove, keep, covered contract need)`), mood price gate, on/off-market limits, `projection()`, Sales-locked master setters, `master_projection()`; sells surplus at rollover as a settlement, flat Sales XP; counts `business.autoSoldUnits` |
| business_quest.gd | business_empire questline side effects (state.businessQuest): Beat 1/3/5/6/7 trigger texts, Beat 2 starter-offer chain, recurring offers (ore from Beat 3, Time Pearl from Beat 6; reissued a day after lapse), Beat 7 closing payload from the latest payday record, James's crafting-skill set, Owen's crafting-event trigger. Rules: REFERENCE.md "Business Empire questline" |
| business_stats.gd | BizBrief Stats tab's daily tally (revenue, expenses split by kind staff/guard/calc, cultivator/player ore); rollover snapshot with productionLog items into `businessStats.days`, 10-day trim, zero-filled chart series; `weekly_expenses()` (last 7 completed days); `record_sale()`/`sales_between()` |
| business.gd | Business pot (contract settlements; Sales calc purchases as `calc` expenses), float (donate/withdraw; backs wages and calc, never split), hire first-week prepay (`paidThroughDay`), weekly payday (staff wages, then Monday guard bill from pot+float or a reserve when short, 3-way split, ledger), owed wages + float top-up, Staff tab pay labels |
| board_meetings.gd | Weekly board meetings: rungs → goal cards, seeded one-per-voice agenda, choose/skip, stretch lock, `judge_week()` pays tiers; spine beats; `venue_label()`; Monday rollover + `maybe_start_meeting()`; `meeting_context()` builds the debate from the prose packs (`meeting_facts()` → `when`, tokens, weighted no-repeat pick). Rules: REFERENCE.md §3.15 |
| bubble_layout.gd | Popup-position math for MapBubble/VeinBubble; clamps inside bounds below a top-bar inset |
| collective.gd | Collective faction doors, Nadia settlement, Collective questline beat triggers + Act 2 scripted vein losses + Nadia defend raid, Hakim retake gate + site ruin (ruinedByFirm), T7 Firm provocation (timed Firm-targeting weight), Act 2 relation awards (T8 missions, alarm-defend daily cap), Act 2 gate + T14 spine reward (Hakim intel's weak-enemy-vein branch) + T15 closer delivery |
| combat_prep.gd | CombatPrep: `state.combatPrep` request/cancel/commit for every combat entry (forced ones not cancellable), replaying each path's entry on Fight (incl. event `start_fight`); lists participants + units; empty-slot warning + Change loadout (`loadoutEdit` round-trip to Profile); recruit pick/order for planned raids and vein/HQ defences; spar rack-slot set; foreseen-ambush avoid |
| combat.gd | Combat: every context opens a round fight on state.combat over CombatRounds (R§3.7b): real player (slots, carry-in sight/Lady), enemies at archetype + table-2 level, table-3 allies, `choose_move()`/`choose_item()`, Dial casts, `round_rewind()`, XP lump; `idle_state()`; situational mods; scripted/demo/`start_event_fight()`; exit, `resolve_home_raid()`; Train |
| network_handler.gd | Network handler Targets (timed `collective.networkIntel` claim_bonus/security_freeze), Sourcing (site delivered by handler text), the intel menu (relation- and gouge-priced, gated products: raid/market intel, raid warnings, boost, privacy, disinformation, reduction, leader dirt and its leak), and factions' daily budgeted buys (not dirt) |
| combat_pacing.gd | Persisted normal/quick pacing toggle |
| lab.gd | `state.lab` knowledge (`grant_*`), `known_procedure`, bands, `pending_step`, manual run on real calc (`add_ore`, `perform_*`, `finish_run`, crack/abandon), scoring, clues, re-run bonus, Lady/Breath, `lab_run_completed` hook, `batch`, `rewind`, `item_tier`/`staff_item_tier`, `base_calc`, Debug tools (skill override, revoke, best rank, refill calc). Spec: .scratch/lab-port/spec.md |
| lenses.gd | Lenses read layer per Dial owner (`loaded`, `tier_for`, `has`): Fate all-rolls bonus, Life prospect/drift sight, Emotion standing lines, combat sight (Fate crits, Time fog cut, Physics flat, Life HP, Emotion targets), Glimpse gate, Sense gates (`sense_unlocked`, `gate_level`), Peripheral tier, Lens Details text (`one_line`, `effect_rows`) (R§1.4 Lenses) |
| lesson_session.gd | Locked bench lesson (`state.lab.lesson`, `start_lesson_session` op): pool calc for runs, failed-run refill + escalation (hint exact, talk-through; optional per-lesson `lines`), `resume()` back to the paused event. Lab, Nav, Rewind and the bench gate on it. Spec: .scratch/recipe-acquisition/spec.md |
| recipe_knowledge.gd | Recipe knowledge ladder over Lab: rung states (base/hint1/hint2/master), `rank_ceiling`, `seller_of`, `seller_recipes`/`seller_ores` (ore-filter grouping), buying (`gate_met`, `price`, `buy`), `master_source`, `ladder_rows`, `grant_rung` (+ op), `roll_insight`, `maybe_queue_introductions`. Spec: .scratch/recipe-acquisition/spec.md |
| combat_rounds.gd | CombatRounds: Open/Guarded rules core on any passed-in combat dict (R§3.7b) (Combat drives). Seeded plans+fog+crit pre-roll, AI allies, moves, loadouts, Dial casts, AI kits+Failsafe, enemy Breath counters, reinforcements, player-KO play-on, move levels/XP, Rewind frames, scripted fights, Glimpse, pearl lock, demo queue, coach marks, beat log, `project_round()` |
| active_effects.gd | Timed item effects in `state.player.activeEffects`: `use()` (Bag), `apply(item, level)` (no stock; Dial casts), `expire()`, `is_active`, `blocks_left`. Be a Lady = max cultivate/harvest; Prophet's Breath = no ambushes; Happy Accident = read + bench bonus; Second Impression = `boosted_relation_gain` on contact gains (days-long). Data: constants.json `activeEffects`. |
| consumables.gd | Out-of-combat Healing Salve (2-day heal-over-time) and Healing Burst (instant heal) from shared inventory; `apply_*` variants take a power and draw no stock (Dial casts) |
| contacts.gd | Relation, recruiting (incl. story `force_recruit`), seat-capped room assignment (`contacts_in_room`/`assign_to_room`), room→role lookup from hiring.json (`room_roles`), room-free staff roles, capped XP (`skill_cap`, `xp_levels`), ally combat kit (Dial grant on recruit via `Dial.grant_contact_dial`), KO cooldown (`use_smelling_salts`), directory order |
| contact_texts.gd | Per-contact random texts: rollover scheduling, gated selection, vein templating, reply rewards, and ticker notices; content from contact_texts.json |
| contracts.gd | Block-end Sales auto-delivery (full, then partials by priority; goods to buyer holdings + supplier share), settlement to pot; recurring periods pay on fill, lock (`periodFilled`) until Monday renewal, expire at term end; `buyCalc` pot buys; unattended taint (`playerAssisted`), `qualified` settlements; buyer relation per period; `cancel()` (unpaid) |
| crafting.gd | Recipe crafting; staff `craft_chance`, faction `calc_cost`; tiered inventory buckets; multi-target variant (from Lab best rank 3, `<recipe>_multi` inventory key, `craftMulti` checkbox state); `file_crafted` = the one filing entry point (inventory, Shares, counts, XP, Contracts/Objectives/Collective) |
| cultivating.gd | Vein growth / drift (+ `drift_forecast` for Life Lens) / cultivate / prune (`player_*_text` previews); security tiers (player stops at warded) + raid resist; shared vein `value_order`; vein guard count (player: posted Muscle; faction: tier + extras) + `drop_vein_guard`; item boosts (`apply_item`, `auto_apply_root_feed`, `vein.boosts`: Root Feed, Good Year, Deadweight) |
| debug_start.gd | Maximal-unlock debug state; `apply(model)` keeps a picked `player.model` through its reset |
| timing_log.gd | Debug-build-only log of real seconds + in-game day/block per event and fight (begin/end hooks in events.gd, combat.gd); static vars outside state; CSV export to `user://prologue_timing.csv`; also per-step day-rollover timing (laps in time_system.gd), off until toggled in Settings |
| debug_tools.gd | Debug phone-app state adjusters; `learn_recipe()`/`learn_all_recipes()` grant rungs exact via RecipeKnowledge; `fire_event()` preps any event (state-path veins/sites, contacts, raid/reveal site context, raid security profile) then starts it; `board_*` jump-to-meeting/choose/skip/judge; `skip_to_sunday_evening()` ticks to Sunday evening; `add_item()` grants any recipe item |
| dial.gd | Per-owner Dial mechanic (`dial_of(owner_id)`: player or contact): seeding (loads a chosen-ore first Lens), ore-less Movements (L1–L5 level-locked; five-ore cost), Lens craft/load/unload, lens-keyed attunement bonus, charge economy (wind pays a loaded Lens's ore), Complications (single or multi-target variant), casts/XP; `build_granted_dial`/`grant_contact_dial` for contact grants |
| diplomacy.gd | Diplomacy (R§3.10 "Favours", "Gifts"): faction favour requests as key-member pending messages; accept (goods favours sign a contract via Offers; `event` favours start their `eventId`, settled by `favour_kept`/`favour_failed` ops), decline, guard/sit-out watches; cash/item gifts to key members; `ask_aid`/`aid_chance` call-for-aid (R§3.1e) + owed-favour debt |
| partners.gd | Partners (R§3.10 "Partners"): partner trouble asks (sell/contract/buy/send) as pending messages; partner-faction discounted trades; warnings of planned moves; faction raid warned-odds cut; intel leaks |
| overlaps.gd | Overlap detector (district, crafting, producing, provocation; thresholds in constants.json `overlap`) feeding the Partner and Defuse (clashKinds) ladders; resolves `$overlap`/`$clash` faction; drives the rival-move, weather-or-soften, Partner and debrief spine beats |
| turf_panel.gd | TurfPanel: pure rows for the district panel (Turf section: contender shares/tier, flip margin, modifiers tagged with source faction; active harassment rows; `perk_groups` = perk cards for factions with veins here + all global perks for the Perks section). |
| perks.gd | Faction perk queries (`faction_perks.json`): `player_tier`, `active_global`, `active_turf(district)`, `preview`, `benefit_rows` / `district_benefit_rows` (requirement, scope, active, full/reduced). Hooks: Collective, Firm, Guild, Network, Conclave perks (tend, racket, commissions, intel, nudge, lore). State `perks`. |
| district_bubble.gd | District tap-bubble decision |
| district_deck.gd | Weighted district event deck picker |
| districts.gd | Derived district info for Map tab |
| economy.gd | Selling (Archie lane — ore at London quote, records supply — + faction lanes), faction-lane buying/selling for all five factions against FactionSim holdings and the faction's £ `resources` wallet (pricing incl. Network gouge, lane access via unlockFlag, R§3.6a); `complete_shop_trade` settles a faction shop's Trade-menu cart |
| event_items.gd | Registry of items usable from an event's Action button (Rewind consumable + Dial Rewind): eligibility, counts, effect |
| events.gd | Event-card runner + rewind, choice memory, checks (`check_odds()`, item auto-offers), `requires` gating, option/card/conditional `goto`, `reselectable`, hub `exit`/`advance`, `end`, `alert_level()`, `at` (R§3.9b), label tokens (R§3.9c), fight presets (R§3.7b), wards, Déjà Vu, Fate `roll_range()`, Clean Slate, `splice` cards expanded at start into `state.event.cards` (R§3.9a) |
| tick_memo.gd | TickMemo: per-pass static memo (`open/close/get_or/clear`) for values fixed during one system phase; outside GameState.state; cleared on load/Rewind. Used by FactionSim.trade |
| exchange.gd | Exchange: read-only Contract Exchange queries: met factions, relation/Hostile, weekly wanted goods with London quote (REFERENCE §3.10 "Who wants what"), Sales faction/ore filter matching |
| faction_sim.gd | FactionSim: holdings (ore, items by tier); stockpile; Root Feed, Good Year, Borrowed Time boosts (REFERENCE §3.13); tend + prune; crafting toward targets + opportunistic outside crafting; consumption + kit burns → shortfall; vein_kit, raider_kit; two-pass London trade on tiered Market stock, smart boosts, Conclave arbitrage; market moves; raid harvest |
| faction_ai.gd | FactionAI (R§3.1): stances + matrix, flip headlines, activity log; pressure drift and its per-term relation breakdown, Collective–Firm hold; escalation moves (Network intel, stockpile raids, raid bias, shortfall steal); move forecast |
| faction_ai.gd (war + Conclave) | wars, weariness, nags, war plan raids (player + faction pairs), big raid days and their forecast, establishment doctrine/escalation, retakes, HQ raids (intel gate, 1.5x strength party with a minimum, Network intel buys), war prep window; truces, peace talks, truce payments; Conclave stabiliser + stockpile; war squeeze; Conclave positions + Ticker push |
| intel.gd | Intel (R§3.1): observer → target meters, level reads, raid sheet security rows from fresh scouted facts only, scouted-vein counts, faction-vein Scout (state.scoutedSecurity snapshots), Monday free scouts from intel, gains, decay, stockpile relocation cap; privacy/raid-warning/disinformation timers; raid-odds shift and target scoring |
| factions.gd | Faction joining, income, security rolls, vein value, daily security spend (tiers, guard hires, escalation extra hires, wartime alarms/guards, war-prep extra hires), war-claim sell odds and sale to the highest bidder, rivalry resolution (war raids claim or loot), `rivalry_active()` gate (constant or Collective Act 1 flag) |
| guard_kit.gd | Guard kit: allowlisted items by tier on a vein's or HQ's (`home.guardKit`) kit; capacity (2 × guards), active units, `stock`/`unstock` and `*_hq` twins; repel boost/spend; post-defence `refill_*` (spent recipes only, highest tier first, capped) and `return_overflow`; kit-dict helpers (incl. `remove_units`); target helpers (vein/hq), summary/status text, `kit_veins` |
| guard_upkeep.gd | Guard wages: hire advance, weekly cost/labels, per-place `guardUpkeep.history`, pre-pot Monday bill, muscle wages, pending shortfall by guard id (grace, drop order, auto-resolve, short-pay), place labels, cost history. Faction Monday bill (Σ counts × faction level wage, lowest level walks first) and wage-reserve gate |
| muscle.gd | Hired guards: `state.muscle` records, names, traits, level weight, wages, Security score, Security Office gate, Monday board, hire/dismiss, XP, train, UI, `daily_tick`, vein/room loss, Reserve responders (`claim_responders`). Faction counts by level: `faction_*` (pay by `guardWageMult`, hire by `muscleOdds`, injure/return, Reserve draws, war raiders, HQ temp raiders), `counts_*` |
| home.gd | Home tier/tenure/security/rooms/raid chance; bill base, scaled bill due, next bill day; arrears countdown; tier moves via shared `change_tier`; HQ `get_guard_count` (posted guards); per-slot room purchase/replacement (`set_room_use`), seat upgrades; daily raid roll + HQ raids, alarm queue/expiry + guard repel, alarm-defend resolution (R§3.8); `deposit_goal()` / `rent_goal()` |
| lodedinnit_directory.gd | LodedInnit People projection: role groups in roster order, Role/ore-specialism filters, per-group wage sort (roster → desc → asc alternating), filter option lists |
| lodedinnit_profile.gd | LodedInnit profile projection: role-skill experience (xp / next-level threshold), role-room seat line (built, seats free), cultivator speciality-bonus text |
| lodedinnit_feed.gd | LodedInnit Feed: per-block post roll (weighted author, per-author `authorMult`, self-replies, no repeat until pool spent, likes, 0-2 canned comments, cap 50), templated hire-status posts (`post_status`: hired/let go/poached/market flip), unseen badge count, `mark_seen`, card display model (R§3.10 "LodedInnit Feed") |
| hiring.gd | LodedInnit roster + `state.hiring` status, rollover market flips; profile level/cap/wage; `hire()` (or poach: ×premium, relation cost) into a free role-room seat, first week prepaid pot→float or float top-up ask; wage refresh; `let_go()`; weekly faction poach offers on hires (`daily_poach_tick`, `match_poach`, `decline_poach`) (R§3.10 "Hiring") |
| jobs.gd | James's jobs, trust bands |
| james_dial.gd | James's Dial chain summons (`daily_tick`): evaluation → repair → offer → player Dial creation, once each; holds the repair calc quote and re-prices the repair payload. Data: dial.json `jamesQuest` |
| relation_levers.gd | Register lever rows: `for_faction` = read-only lever list (questline steps, offer/job, one gift lever + `gift_rows` for the picker, back, dirt, threat terms) with hint, button label and disabled reason; copy in constants.json `factionPressure.levers` |
| key_members.gd | Key members (R§3.10): lookup, `leader_of`, `send`; standing + `daily_tick` succession, `race_summary`, `aggression_scale`; `inside_man`; secret offers (`can_offer`/`accept_offer`), quest offers (`job_offer`/`complete_job`/`roll_found_out`); `back_challenger` |
| faction_incidents.gd | FactionIncidents (R§3.1f): daily tick runs data-driven triggers (`raidedByFaction`, `warBetween`, `truceExpiring`, `turfFlip`, `succession`, `secretOffer`) with cooldowns/conditions; a hit queues its event + key-member pending message; `send_job` queues a quest offer on request; `start_pending` plays it. Data: faction_incidents.json. |
| grudges.gd | Grudges: `state.grudges`, `state.grudgeEffects` (soft marks, revenge windows), `record`, `answer`/`answer_district` hooks, `use_clean_slate` (Bag item clears one grudge + revenge window), `raid_odds_bonus`, `daily_tick` expiry, `soft_pressure` (read by `FactionAI.threat`), `days_left`, district rows. Data: constants.json `factionGrudge`. |
| warmonger.gd | Warmonger (R§3.1e): `state.warmonger` rolling violent-act log/score, `record(act)`, window roll-off, coalition `pressure` + pair drift, coordinated intel share, `joint_raid_bonus`. |
| raid_forecast.gd | Big raid day and HQ raid warnings (R§3.1 "Raid-day warning", "HQ raid"): `visible_raids()` (upcoming days the player has a source for, veins at high intel), `send_warnings()` (warning per planned day plus moved/on-hold/back-on follow-ups, inside man or Archie), `visible_hq_raids()`, `places_text()`. |
| ambush.gd | Ambush (R§3.1d): `maybe_trigger(district)` keyed-stable roll of `Turf.ambush_chance` after a block-spending district action, opens the `faction_ambush` intro event (skipped while Prophet's Breath is active); `due_today`/`forewarned_today` pure Time Lens forecast; `resolve(faction, won)` feeds relation and grudges; `plans_ambush` marks war raids with a planned ambush. |
| player_moves.gd | Player non-violent moves vs a faction (complaint = vein security freeze, needs a fresh scouted fact on the vein, police tip = timed sell penalty in `state.factionPenalties`, Ticker leak = reversed faction prefs + headline + hit with other factions): `block_reason`, `perform`, `sell_mult`. Hostile act, relation drop, answers grudge. Data: player_moves.json. |
| harassment.gd | Harassment: `state.harassment` (queued events, persistent `active` effects), harass-rung `candidate`, `tick` (expiry, escalation), pending prompt per event, event-op helpers (add/clear/fine/spend_block/raise_intel), security repair, `vein_gate`, `sell_mult` price penalty, `is_shop_barred`, panel rows. Data: faction_harassment.json. |
| turf.gd | Turf (R§3.1 "Turf"): per-district contender vein counts/shares, controller (top >= second + controlMargin), foothold tier, contested; `recompute()` rewrites `state.turf` once per daily tick (⑤d3), queuing flip headline + map event. `danger_mod`/`price_mod`/`raid_odds_adj`: effective district modifiers. `ambush_chance`: ambush odds (R§3.1d). |
| map_events.gd | Map event queue + playback |
| soho.gd | Soho Marketplace (R§3.13): buys/sells ore and tiered items against London stock; sell/buy fee ladders by whole-cart order value; pure `fee_rows` (rung, rate, fee, net, next rung, ladder, Archie comparison) match what `trade` charges |
| market.gd | London market (R§3.13): per-good quote/history, item stock by tier, conserved elastic flows (`_plan_day`), `availability`, `tier_price`, legacy migration, flow + move recording, daily reprice (⑥.6; also above-trigger days, `outside_craft_eligible`), tomorrow's projection (`projected_quotes`), story rises, annotations, sales history, delivery log, Stock Market reads |
| lucky_price.gd | Fate Lens lucky buyer (R§3.13 Lucky price): eligibility, hit chance, one roll per Trade-menu trade, sale bonus / buy discount, result line |
| market_insight.gd | Market row `!` reads (R§3.13 Insight): merges sources' lines + notable flag per good off `Market.projected_quotes`; Fate gut-feeling and Prophet's Breath £-band sources |
| map_hit_test.gd | Tap-hit geometry, Network diagram |
| map_layout.gd | Resolves stops vs. live sites/veins |
| map_nav.gd | Map drill-down nav (list → panel → site sheet or vein detail panel, mutually exclusive) |
| map_pins.gd | Contact map-pins for waiting events; which faction shop pins are open (faction_trade.json mapShopPin + unlock); raidable stockpile pins (stockpile-location intel); Soho pin once Soho is unlocked |
| map_routing.gd | Octilinear line-routing geometry |
| map_style.gd | Filter-chip re-styling math + zone_fill_kind (turf controller → player/faction/contested/none zone tint) |
| map_view.gd | Persists Network camera |
| map_zoom.gd | Zoom-level math for the diagram |
| messages.gd | Messages data layer + conversation-index projections, total unread count, per-contact clear (read + contact notifications seen) |
| move_levels.gd | MoveLevels (R§3.7b Move levels): player/contact persistent per-move `{ level, xp }` (`moveLevels`), XP ladder + award, the weighted per-fight roll for fighters with no record, display summary rows (Gym) and `book()` Move Book rows (track values, unlock states, XP line; Profile), `peek()` (fight long-press card), `level_up_notice()` (level-up Notification text) |
| sparring.gd | Sparring (R§3.7b Spar): calc-gym practice fight. Flag gate (`gymUnlocked`), 3 free sessions (`flags.sparSessions`) then a £ fee, 1 time block, easy/even/hard partners scaled off Combat Skill; practice rack (`rack_items()`, T1 free units in slots for the fight only); `spar_block()` (also practice fights); `settle()` awards XP, end-rewinds hp, Dial and all loadout slots |
| modal.gd | Modal open/close state; `set_data` updates the open modal's data and re-renders; holds an event deferred behind a modal flow (`followEvent`) and starts it on close; `returnTo` reopens a parked modal on close |
| morning_accounts.gd | Rollover capture (incl. arrears exceptions and countdown, payday statement, wage shortfalls, Monday guard wages, guard shortfall/walk-offs, auto-sales), per-block staff output accumulation, BizBrief auto-open, arrears/payday/wage-prompt/guard-wage/sale labels |
| daily_brief.gd | Pure BizBrief Today projection: `items()` (tiered), `card()` (Routine and 2+ demand spikes fold to summary rows; capped), `badge_count()`, `mark_acted()`; sources: alarms, ambush warning, raid days, guard/bill/arrears/wage/contract short, poach, low veins, Story, deposit/rent goals, offers, demand, favours, development, idle staff, ore-short, auto-sell quest |
| nav.gd | Screen navigation; an open lesson holds it at the bench; leaving hq_dial/hq_lab_bench clears `phoneNav.dialOwner` |
| notify.gd | Notifications append/evict; per-contact dismiss via contactId meta |
| objectives.gd | Objective/questline evaluator; all_of + ToDo rows; `evaluate()`/`tier_met()` run generated defs, tiers = base/target/stretch overrides; board types (reserve weeks, ore/crafting share, recipe rank-up/master, Owen's yield, Archie's sales multiples; `auto_sold_units`; baselines via `initial_progress()`); `measure()` = live value + tier param for ToDo progress |
| offers.gd | Sales offers: quoting (price fixed at issue), counterparty pick (authored / identity-weighted / Collective-Firm fit), acceptance (quote → contract `signedQuote`), renewal offers, random-only pending cap, day-ramped item-variety pick, Sworn-Guild commissions, template `payment`/`termWeeks` overrides, Wren assay commissions, poach match/lapse, 2-day expiry |
| proposals.gd | Player contract proposals (one-off or weekly): offerable goods, price ceiling and verdict (with Be a Lady and Prophet's Breath), daily faction mood, refusal lock, sheet state, signing, renewal test and ceiling pay (REFERENCE §3.10 "Proposals") |
| payroll.gd | `role_skill_keys()` (room → skill field, from the role registry); `is_working()` gate for staff actions (false while the business owes them a wage) |
| phone_apps.gd | Phone main-grid roster/order/labels (LodedInnit absent until James joins) + badge-config projection |
| phone_nav.gd | Phone app/index/thread/faction-dossier drill-down nav; open thread's shown-up-to point (`phoneNav.revealFromIndex`, `mark_thread_seen`); BizBrief short-pay deep link; Security Costs tab deep link (`open_guard_costs`, `take_security_tab`); Profile Move Book deep link (`open_move_book`); Profile Dial menu (`open_dial`/`dial_owner`/`close_dial`, `phoneNav.dialOwner`) |
| player_model.gd | `set_model()`: validates a key against `GameData.TERRITORIAL_VARIANTS` and writes `player.model` |
| preferences.gd | Saved presentation prefs in `meta` (reduced motion, vibration, Map dark mode) + carry_forward() so event Rewind never flips them |
| progression.gd | Shared "award XP" ladder loop; `award_bucket_share` pays a sub-skill award's `bucketXpShare` cut to Body/Mind/Soul |
| raid_alarms.gd | Summaries + dispatch for raid alarms; rows carry the Reserve responder line |
| raiding.gd | Vein raids; war claim odds; raid-factor mods (`raid_factor_mods`, `stockpile_factor_mods`); player stockpile raids (observation event, fight, loot, relation/war/relocation); faction-vs-faction stockpile raids + Ticker; queued faction raids on the player incl. defend fights (big raid: 1 block), kit burns, guard repel; `raid_event_id`; `security_profile`; wary/weakened veins |
| relation_accrual.gd | Capped £ relation meter |
| rooms.gd | Per-block staff step (cultivators act, then producers craft until targets met or ore short), crafter `specialities`/Production list, `productionLog`, Production target, priority, `cultivatorVeins`, per-vein targets, Root Feed toggle (`veinStationAutoFeed`); `ore_short_types()` (shared Brief/Production check); cultivator yield bonus |
| shares.gd | Shares: 14-day daily buckets per producer (player, factions, independents) of ore harvested, ore spent on successful crafts, contract deliveries and faction London buys; Independents slice crediting (⑥.5e); pure ore/crafting share, `ore_between()` harvest by day range, overview, delivery and supplier-share reads (split + intake) (R§3.14) |
| rewind.gd | Rewind payment (`rewind` item, else loaded Dial complication) + time-block Rewind: `state.blockStart` whole-state copy as each block opens; restore keeps XP, Lab knowledge, loadout, Dial. Never saved |
| observation.gd | Observation reads (R§3.9d): `observe` inheritance, d100 + bonus tier rolls, rows, Sense XP, tier effects, Rewind + Glimpse re-roll, `observed` condition, memory, pick ores, option "why" explainers; per-site raid read (`site_memory`, `security_signature`); ward line + reveal toggle; state in `event.observations`, `observationMemory`, `siteObservations` |
| skill_tree.gd | SkillTree: pure projection of player state + `skill_feats.json` -> Body/Mind/Soul buckets -> level/xp/thresholds -> sub-skills (skipped when their container is null, e.g. no Dial) -> feats (unlocked/locked); also validates the registry |
| mind.gd | Mind bucket: `study()` HQ action (1 block, `GameData.STUDY` XP, larger with Library built; refused when time spent), `award_xp`, level perks `observation_bonus()` / `craft_xp_mult()` (L2/L4 × L3/L5 level bonus) from `GameData.MIND_PERKS` |
| soul.gd | Soul bucket: `meditate()` HQ action (1 block, `GameData.MEDITATE` XP, larger with Garden built; refused when time spent) + `award_xp`, level perks `seed_chance_bonus()` / `cultivate_gain_bonus()` / `dial_xp_mult()` / `level_xp_mult()` (L3/L5 XP bonus) from `GameData.SOUL_PERKS` |
| free_action.gd | `FreeAction.spend(bucket, district_id)`: refuses when time spent; else free via Guild internship, L5 per-block freebie, or L3 25% stable-hash roll (Rewind-safe); otherwise advances the block. Returns bucket/level/rule/line. State `player.freeAction`. Rules: `GameData.FREE_ACTION`. Used by Cultivating (cultivate, prune), Sites (prospect, attempt_seed). |
| sense.gd | Sense skill XP award (level-up notify) via `Progression.award_xp` |
| sites.gd | Sites & prospecting, `layout_signature()` for Map rebuild cache; each prospect awards Cultivating and Sense XP |
| loadout.gd | Two personal consumable slots for the player (`player.loadout`) and combat recruits (`contacts[id].loadout`): equip/unequip (refused in combat; allies refuse Wormhole), consume, settlement refill (player, then recruits in roster order), equippable stock; multi-target units (`multi` flag, refilled as the same variant); `debug_grant()` for the debug setup |
| stash.gd | Shared vs. Stash pools: instant tier-preserving moves, plus the player spend seam (`player_*` qty/spend/remove, shared then stash) used by Bag use (`player_item_take_one` by tier), hand-applied vein items, loadout equip and Lab crafting |
| station_bubble.gd | Site/vein-stop tap-bubble decision |
| calendar.gd | Pure `world.day` → calendar date (`MON 3 JAN`, `Y2`+ suffix) per R§3.1 "Calendar"; day 1's weekday from `calendar.startWeekday`; every player-facing date string uses `Calendar.format_day`; `widget_date` for the phone widget/Today card; weekday/Monday helpers for the weekly cadence |
| time_system.gd | Time blocks (staff step + LodedInnit post), forward-only `advance_to_block()` (R§3.9b), rest, Borrowed Time charges/debt (`use_borrowed_time`, stock-free `apply_borrowed_time`, shared `_roll_day`), daily tick (weekly home bill, arrears, forced downgrade per ADR 0006), Prologue day triggers |
| todo.gd | ToDo projection: `get_pages()` = one page per questline (+Act 2, Board) ordered started/placeholder/Board/finished, with goals, ledger, pip, Board base/target/stretch `steps`; `visible_pages()` (hides finished), `default_page_index()`; saved `todo` marks via `refresh_marks()`/`mark_seen()`; `current_objective()` = first undone item (Story row) |
| travel.gd | District travel (free) |
| vein_list.gd | Vein-portfolio list decision layer (row actions incl. Apply item…) |
| vein_list_nav.gd | Vein list screen nav state |
| vein_trade.gd | Selling a vein to any non-warring faction at its ore-matched quote (also a forced handback price, or a faction's named price), an anonymous cut-price sale through Soho, buying one back, and a no-price handover from a faction (truce vein swap) |

## scenes/screens/*.gd — UI screens

`scenes/Main.gd` (scene root) boots autoloads/first screen, mounts the time-transition + alarm
overlays; hides the top board on title/intro/combat and the nav dock per screen. Prep → combat swap slides the Prep sheet and top board up together over the new combat screen (`combat_visuals.json` `intro.prepHandoffUp`).

| File | Renders |
|---|---|
| combat_prep.gd | Preparation sheet (screen `combat_prep`): empty-slot warning + Change loadout, recruit picker (tick + ▲▼ order), raid guard picker, spar practice-rack slot picker, participants with equipped units, opposition, Cancel (planned only) / Fight footer (foreseen ambush: Avoid / Take them on); prefetches the stage art on entry |
| combat.gd | CombatScreen (screen `combat`): hosts CombatRoundsScreen; static `context_label()` and `outcome_button()` (hands off to `Combat.exit_combat()`) |
| combat_rounds.gd | CombatRoundsScreen: the round fight on state.combat via Combat (move + loadout rows, Dial casts, Rewind reverse playback, outcome). CombatStage (tap targets, hold = move-level peek), strip, CombatTranscript, CommandDock pages + block reasons, round hp/heal/status preview (rewind slot/Dial run Rewind), opening intro, CombatDirector beats, demo hp line + voiceover/Continue |
| contacts.gd | Contacts app inside PhoneDeviceShell; directory of unlocked contacts by display name (`Contacts.directory_ids`) with inline flag-gated actions; generic key-member card |
| event.gd | Event-card screen: framed image + cream text box; footer (Action icon left when an observation/item exists, → right); Action popup lists Observe then items, Observe opens a per-ore bottom sheet (row ? = mods); choice card = prompt then buttons step; ? modal on check options (odds, mods, Fate roll band, item toggles); outcome marker; Leave-only fallback; prefetches stills |
| factions.gd | Factions tab |
| hq.gd | HQ tab: renders the home tier's room plate (bedsit fallback), routes zone taps to sub-screens; rebuilds only when its RenderGuard signature changes |
| hq_dial.gd | HQ Dial sub-view: unseeded = first-lens ore picker + one Seed button; seeded = hosts one persistent `DialMenu` for `phoneNav.dialOwner` (null = HQ's own player Dial; set = Profile-opened: Back to Profile, no Craft during prep) |
| dial_menu.gd | `DialMenu`: Dial built from 4 module sprites (`dial_art.json` anchors). Overview (bands, face charge, Level/XP + Next level panels, needle), section zoom, list + centred detail modal, drag/Fit load/swap/unload (`Dial.*`), Wind, section Craft. Per-owner (`owner_id`, `on_back`, `craft_enabled`). Beats: art spec §4 |
| hq_door.gd | Security zone (lock/cameras/door/alarm/ward); guard tile = HQ headcount readout + Manage › to security (hint, no link without the Security Office); HQ kit row opens the HQ stocking sheet; Guard kits row opens hq_guard_kit |
| security.gd | Security screen (from the Security Office tile): header (‹ HQ, title, Hire ›), summary strip (guards/posted/ready/out/Mon bill), underlined tab row; Posts tab (see security_posts.gd), Guards tab (filter chips, level-sorted GuardWidgets rows, Hire, row opens detail), Costs tab (see security_costs.gd) |
| security_posts.gd | Security Posts tab: HQ / vein place cards (band-coloured score, hardware/guards split bar, slot tiles to the post cap, n/cap · wage footer, Kit link at ≥1 guard), veins by value, guardless non-top veins fold to a row, Reserve tray above the cards (tap a ready chip, then a "+ Post X here" slot; selection is screen-local) |
| security_costs.gd | Security Costs tab: next Monday bill, this week wages + training, Short Pay link on a shortfall, paid-per-day chart, per-place rows (HQ / veins / Reserve / training) expanding to guards |
| hq_guard_kit.gd | Guard Kit list: HQ kit row on top (`build_hq_row`, shared with hq_door), then one row per player vein with guards or a non-empty kit (name, n/cap, summary, idle); a row opens that kit's stocking sheet |
| hq_floorplan.gd | Noticeboard: tiers with a plan show FloorplanView (tap slot → choose/replace use); others show the room-tile grid. Contact assignment, Let go for hires, seats used/total and seat upgrade for staffed rooms |
| hq_lab_bench.gd | Live Lab screen: plate, jar badges; recipe book by ore tab; a recipe's notebook page (p1 procedure on ruled lines, p2 ladder + reach line) over a bar (‹ Book, pages, Rewind, Craft manually, Auto-craft → batch sheet). Craft manually docks the book under the Press (step strip, nav, Use-item); jars tap calc, apparatus pop LabGauges, Finish shows result, clues, insight |
| map.gd | Map tab: full-bleed diagram (top board to nav dock) with floating menu button, legend and zoom pill in Map chrome tokens; district panel (turf, Perks here per faction, Everywhere, active/locked) + sheet |
| phone.gd | Phone tab controller: mounts PhoneDeviceShell, owns four-column home grid + home-only Phone/Messages/Settings dock, live badge-count projections + tile routing, dispatches apps through phone_app_registry.gd; rebuilds only when phoneNav + the open app's state_slices() change (RenderGuard) |
| placeholder.gd | Stand-in for a not-yet-built screen |
| title.gd | Title screen + load-game slot list; sprite picker overlay (idle preview, drawn prev/next arrow chips, Select, Back) that New Game and Debug Start open first |
| vein_list.gd | Vein-portfolio list (map_card_style.gd-skinned, follows the dark toggle) |

## scenes/components/*.gd — reusable UI components

| File | Purpose |
|---|---|
| alarm_presentation.gd | Detects raid alarms; Phone pulse + vibration |
| app_tile.gd | Normalised icon+label+numeric-count-badge+lock tile for phone launchers |
| bag_drawer.gd | Global bottom-sheet bag drawer rendering `Bag.projection`: raw ore row, ore filter chips, collapsible ore categories of item rows (icon, name, `?` info overlay, qty, stash line, Use with target then tier picker); active-effect lines, Dial summary + loaded Complication rows (effect text, Use or flag). Combat/item-hook cards: no Use |
| combat_command_dock.gd | Combat's bottom command region: right-hand menu picks a left panel of ruled rows ("?" tooltip, red "!" block reason, long-press `peek` card; two-tap arm-commit, `armed_pick()`) or the Dial + Complication readout (+ Glimpse row); Panels slide. Dock is row-height; the Dial page grows it to overlay the transcript. `configure()`, `show_view()`, `set_rows_height()` |
| combat_director.gd | Combat beat-queue playback director; holds a data-driven pause (combat_visuals pacing.turnPause) between combatants' turns and plays a Rewind back pacing.rewindSpeed times faster; an optional per-beat hold override (multi-target land stagger); emits `playing_changed` so screens lock commands during playback; reads the persisted pacing mode (set in the Settings app) |
| combat_transcript.gd | Fight play-by-play between stage and dock, event-card text styling: heading + demo hp above, one line per state.combat.transcript entry pinned to the newest, refusal/prompt/coach note below; append/remove-by-text for beat playback and Rewind |
| combat_stage.gd | Combat pixel stage: backdrop, slots, one-shots, icons, Rewind VHS, freeze/stun-bob/run-off, intro. Item fx (`effects`, `itemFx`): spark (multi split), ring, Shield, hit-stop, disarm, Leg it, Powder, Lady, Heal, Black Hole, Pan items, Prophet's Breath, Stutter blink; enemy steel palette. Save fx (`pacing.saveFx`, `wormholeFx`): silhouette, ⚑, glow, VHS, lens tear. |
| texture_prefetch.gd | TexturePrefetch: shared threaded texture loads — `request` paths, `take` one (sync fallback), `release_all` the rest |
| status_icon_row.gd | StatusIconRow: slot's row of 9×9 status chips from `CombatRounds.status_icons()` (buff rounded / debuff notched, ore colour, count digit, max 3 + `+N`, buffering spinner); pop/tick/expire animations, none when set outright. Look from combat_visuals `statusIcons` (image overrides glyph) |
| shaders/lens_tint.gdshader | Re-colours the shared Lens sprite's glass to an ore: hue-keyed glass pixels gradient-mapped by luminance; bezel/specular untouched (`DialMenu.lens_material`) |
| shaders/stun_bob.gdshader | Stunned head-bob: vertex shear of the sprite top, feet fixed |
| shaders/black_hole_pinch.gdshader | Black Hole warp: re-samples the screen behind it, pulled toward a centre point |
| shaders/vcr_pause.gdshader | Time Pearl freeze look on a sprite: shiver, prev-frame flicker, rolling tracking band, desaturation, scanlines, tape-stop smear, play-snap sweep+jolt; alpha-masked |
| contact_avatar.gd | Rounded contact avatar builder: `assets/contacts/<id>.png` headshot (nearest filter, corners baked transparent into a copy of the texture) or initials fallback when absent; used by Contacts rows and LodedInnit feed/People/profile |
| contact_cards.gd | Shared contact/faction card builders (incl. membership actions, faction Benefits tier ladder, handler card, Owen card, Targets/Sourcing, Nadia's ledger + "Go with Nadia", key-member card, recipe-seller Trade door, pending-message actions (lowball, peace offer, favour)), inline Contacts action-row layout, Phone-OS chrome repaint (text-only for card-chrome apps) |
| contract_card.gd | BizBrief Sales contract card: content column plus ▲▼ delivery-priority buttons |
| line_chart.gd | `_draw` line chart (palette-id or app accent colour, optional overlaid series on a shared scale, max label, first/last day, optional counted event markers); opt-in touch/drag history-point inspection for Ticker, compact chart for BizBrief Stats |
| market_insight_icon.gd | The `!` on Ticker Stock Market and Trade sheet rows: grey/untappable when silent, light red when spoken, red + pulsing when notable, tap → bubble of every line |
| price_move.gd | ▲/▼ + £ delta text and colour for a Market day move (Stock Market rows, sell lanes) |
| floorplan_view.gd | Estate-agent plan for a home tier from floorplans.json; static, or with tappable slot overlays showing current use |
| departure_board_casing.gd | Top board's sign housing: code-drawn metal frame, corner bolts, recessed bezel; optional nine-patch `assets/ui/departure_board_frame.png` slot |
| dial_widget.gd | Combat's Dial-casting widget |
| dot_matrix_board.gd | Amber-on-black dot-matrix board renderer |
| dot_matrix_font.gd | Bitmap font for dot_matrix_board.gd |
| haptics.gd | Adapter over `Input.vibrate_handheld()` |
| hq_diorama.gd | Generic plate/region artwork renderer; outlines regions flagged `selected`; owns the region hit rule (`zone_at`/`regions_at`: traced polygon else rect), the debug hit-shape overlay, toggleable per-region `label` captions (`set_zone_labels_visible`), and caption placement (polygon-centred for traced regions) |
| icons.gd | 16 drawn icon glyphs (incl. left/right arrows) |
| move_book.gd | MoveBook: Profile's per-owner Move Book from `MoveLevels.book()` — owner tabs, collapsible move rows (badge, mini track, teaser), open detail (level track, Feint word row, Lv3/Lv5 unlock cards, XP line) |
| skill_wheel.gd | SkillWheel: Profile's 3-segment Body/Mind/Soul wheel from `SkillTree.project()`; tap rotates the segment to the bottom (tween) and opens the bucket's sub-skills as Move Book-style rows (badge, XP bar, teaser; open: XP line + feat cards); re-tap collapses; durations/colours from `skill_feats.json` `wheel` |
| move_track.gd | MoveTrack: draws a move's five-stop track (diamond milestones, reached/next states, rail fill), mini or full |
| map_bubble.gd | Popup listing tappable map options; paper-card frame and round action-icon states come from map_card_style.gd |
| map_card_style.gd | Shared vein-popover card family: card tokens (via map_palette.gd), card/inset/action-circle styleboxes, card()/style_panel(), section_label(), role_label()/compact_card()/role_button(), text/chip buttons, option rows, stepper()/quantity_slider(), footer(), pill(), check/symbol tinting. One button/card look for every menu; card_theme.gd makes it the theme default |
| card_theme.gd | CardTheme.apply(theme): writes the map-card look (quiet accent Button, sage OptionButton/LineEdit chips, card PanelContainer/Panel/PopupMenu, ink Label, check/bar/slider) and label/panel role variations (LABEL_ROLES, CompactCardPanel, InsetPanel) into a Theme from current MapPalette tokens; Main re-applies to main_theme.tres on dark-toggle flip |
| map_canvas.gd | Network diagram: layout/stops/lines, hit-testing (shop and Soho pins open the Trade menu, stockpile pins start a stockpile raid), static draw pass; tweens a vein's fullness ring on EventBus.vein_cultivated; delegates persistent halos and event-playback animations to map_halos.gd |
| render_guard.gd | `RenderGuard`: remembers the last render signature (changed()/invalidate()) + state_signature(keys) hash of top-level state keys; used by phone, HQ, Security |
| map_halos.gd | Persistent vein-charge halo + the five event-playback animations (discover ripple, seed/claim ring, charge burst, drain collapse, join-line growth); owned by map_canvas.gd |
| map_controls.gd | Map controls drawer (map_card_style.gd-skinned): filters, faction isolate, pacing, Dark map toggle, legend button |
| map_palette.gd | MapPalette: resolves Map palette tokens (data/map_palette.json) for the current light/dark mode (`meta.mapDarkMode`), plus faction/ore colours and district zone-tint strength (`zoneTint`) with optional dark-only overrides; every Map-tab and card-family colour reads through it |
| map_legend.gd | Persistent faction-colour key; restyles in place on a dark-mode toggle |
| map_zoom_buttons.gd | Floating +/- zoom control; restyles in place on a dark-mode toggle |
| modal_layer.gd | Dim background + map_card_style.gd card (follows the dark toggle), with navy/red chrome for BizBrief contract cancellation and proposal sheet (and Register chrome for gift_picker); mounts full-screen sheets for sell_menu (Trade) and guard_kit, and dispatches other content through modal_registry.gd; tap-outside dismiss |
| price_meter.gd | Drawn accept / touch-and-go / too-dear bar with the price pin and Be a Lady hatching (proposal sheet) |
| notification_ticker.gd | Top board's one-message notice row: presentation-only queue, roll-up from below, marquee for overflow, 4s hold; latest stays when empty; keyed (notification id) queued entries droppable |
| nav_bar.gd | Bottom nav dock (Phone·Map·HQ); swaps to MapPalette dark chrome tokens while the Map tab shows with Map dark mode on |
| ore_glyphs.gd | Five canonical ore silhouettes as hand-drawn vectors; bundled-font coverage probe for non-map symbol fallback |
| guard_widgets.gd | Shared guard widgets: initials avatar (neutral shade stable per guard id), gold level badge, trait chips (− dashed negative, ± mixed), status pill, XP bar with xp/next |
| lab_gauges.gd | Lab apparatus gauges (hold/crank/grind/distil; crank = clockwise circular drag, data-tuned, `committed` signal with raw input) the docked book's read-only band track and the recipe page's PencilScale (ink bracket exact / hatched rough); all draw a step_region() band via `set_region`; pulsing lead-ore input outline; TickMark |
| recipe_book_page.gd | Aspect-fit recipe-book page art placing children by 1024x1536 art-space rects (crop shows just a strip); side-tabs list art by default, or the recipe-page art (header slot + ruled lines, line table RECIPE_*_LINES); on-line / wrapped text placement (optionally into a named region); INK/INK_MUTED/PENCIL, MarginArrow, RungMark; owns the book-only Pixelify Sans font loader |
| phone_device_shell.gd | Persistent rounded simulated-phone frame: clipped display, approved London wallpaper, game-clock status time + widget date (live on state_changed), fixed weather/battery chrome, dark opened-app surface + shared/custom content mounts |
| phone_home_dock.gd | Home-only translucent three-destination Phone/Messages/Settings dock |
| symbol_glyph.gd | Label-or-vector fallback for a symbol; draws an optional `icon` texture instead when set; `ore_glyph(ore)` symbol-row part |
| item_icons.gd | `ItemIcons`: recipe key -> pixel-art icon texture (assets/items/<key>.png, else recipes.json `icon`) and symbol-row part dict; shared by Bag, Dial, trade, events, combat |
| time_transition.gd | Transient time queue, input guard, dimmed circular park/sky/sun/moon presentation |
| top_bar.gd | Top departure board: casing + status lines + NotificationTicker + active-effect icon chips (tap → `active_effects` sheet); feeds new notifications (held through combat, raid-alarm line, reset on load/Rewind); tap opens Notifications app (short-pay menu if latest line is the pending guard shortfall) except in combat. Hidden on the combat screen |
| touch_input.gd | `TouchInput.is_emulated_mouse(event)`: true for the mouse twin Godot emits for every touch; touch+mouse handlers skip it so one tap acts once |
| touch_scroll_container.gd | ScrollContainer, touch drag-scroll; opt-in `momentum` fling on release (`UI.screen_body(root, true)`) |
| tap_button.gd | Button behind UI.button/symbol_button/icon_button and card taps; shows pressed style while held, fires pressed only on a still release (TAP_SLOP), lets drags bubble to the scroller |
| turn_order_strip.gd | Combat turn-order strip: one card per caller-built entry (an action). Tap selects; drag scrolls; selected/`focused` card expands. Damage-tier sign frames, action/guard/status lines, dimmed ⏸ frozen, +1 Powder tab, HP ghost drain, predicted-damage slice, `advance_to()` carousel; `flip` entries flap `?` to the intent; fight-intro `deal_in()` + `pulse_player_card()` |
| ui.gd | Shared Control builders, time-cost labels, lot price text ("£75/10"), ui_action_red accent + bordered-panel/action-button StyleBoxFlat helpers, segmented_control (red-rule selected) + switch_row (44px on/off) |
| vein_bubble.gd | Compact player-vein tap bubble: pin-anchored card, Lv segments, condition needle with 50/90+ scale, outline development/raid cues, round Harvest (light/hard chooser)/Cultivate actions, cultivator picker + hold-target stepper (via Rooms) while anyone holds Cultivation; tapping the info area opens vein_detail_panel.gd instead of running an action |
| vein_detail_panel.gd | Floating map_card_style.gd-skinned vein detail (mapNav.selectedVeinId): compact level/location, condition, drift/development/raid/security cues, three icon action tiles, security/guard row (count, + Assign or Hire link, Manage ›; hint without the office)/guard kit row/Apply item…/alarm/Defend; reuses VeinBubble's level/condition builders |

## scenes/modals/*.gd — modal content, one script per type

| File | Purpose |
|---|---|
| modal_registry.gd | type id -> content script table; the only content path modal_layer.gd dispatches through |
| propose_contract_modal.gd | Proposal sheet: faction, ore chips, grouped good dropdown, volume/price/length steppers, meter, effect hints, breakdown (weekly and term pay), send |
| seed_result_modal.gd | Seed-attempt result card |
| sale_result_modal.gd | Archie/faction sale result card (lucky-price line on a hit); close plays a deferred quest event if one is queued, else routes to Phone home |
| archie_deal_result_modal.gd | Archie deal-vein result card; close routes to Phone home |
| james_job_offer_modal.gd | James job offer card; Accept/Decline hand off to Jobs |
| james_job_short_modal.gd | James job "not enough stock" card |
| james_job_complete_modal.gd | James job payout card |
| sell_menu_modal.gd | Trade modal registry adapter and Cancel action that clears sellState |
| guard_detail_modal.gd | guard_detail modal: header (avatar, name, level, status, × close), XP + hatched training preview, wage/repel/fight tiles, inline trait effects, Post row, Train, red Dismiss |
| guard_dismiss_modal.gd | guard_dismiss modal: confirm before Muscle.dismiss |
| guard_post_modal.gd | guard_post modal: the Post picker (HQ, every vein, Reserve) for one guard |
| guard_assign_modal.gd | guard_assign modal: Reserve guards to post at a place, or "No one in reserve — Hire ›" |
| guard_hire_modal.gd | guard_hire modal: "Hire board" header with next-Monday date; cards with name, level, wage (base struck when traits change it), signed trait rows, returning tag, Hire button; hired slot is a dashed "Hired — refills Monday" card |
| guard_kit_modal.gd | guard_kit modal registry adapter (data.target is a GuardKit kit target) |
| guard_kit_view.gd | Guard kit stocking sheet on the Trade pattern: Stock/Return tabs, grouped tiers with steppers, sticky slots/capacity totals, review; confirm calls GuardKit stock/unstock per line |
| sell_menu_view.gd | Trade-only sheet: sell/buy and category tabs, ore glyphs, grouped item tiers, `!` per good, sticky totals and review; five modes: Archie, Collective contact, faction shop (no contact), Soho (rows, fee ladder and net from Soho; trades via Soho.trade), recipe seller (collapsible recipe rows + ore filter, buy-only rungs via RecipeKnowledge.buy); invokes existing trade systems |
| nadia_supply_modal.gd | Nadia ore-supply objective card |
| network_targets_modal.gd | Handler Targets picker: faction veins, soft/freeze questions |
| network_sourcing_modal.gd | Handler Sourcing order: ore type + minimum tier |
| network_intel_modal.gd | Handler intel menu: product rows at relation price, gate lock, faction/disinformation pickers, running timers |
| sell_vein_quote_modal.gd | Single-vein sale card: every faction's offer plus Soho's once unlocked, pick a buyer, confirm |
| apply_vein_item_modal.gd | Bag-stack picker for Root Feed / Good Year / Deadweight on one vein |
| craft_components_menu_modal.gd | Dial component crafting, tabbed Movement \| Lens: Movement rows show highest level crafted and hand off to movement_craft; Lens rows craft via `Dial.attempt_craft_lens` |
| movement_craft_modal.gd | Shows a Movement's five-ore cost and a row per level (chance, Craft, lock reason); Craft attempts that level and pushes success/fail notices |
| dial_wind_modal.gd | Wind ore choice when 2+ Lenses are loaded: one row per loaded Lens's ore |
| combat_setup_modal.gd | Debug combat setup: fight type, location override (`location_options()`), fight-only player level, player slot picks (written to real slots via `Loadout.debug_grant()`), enemy count/level + per-enemy template/archetype, contact toggles, 0–2 debug allies (level + slots); requests `CombatPrep.KIND_DEBUG` → `Combat.start_debug_combat()` |
| combat_block_reason_modal.gd | Why a combat command row is disabled: the action name and its block reason, opened from the row's red "!" (combat_rounds.gd) |
| network_reference_modal.gd | Network Map legend |
| hq_ore_readout_modal.gd | Ore-store slip with raid-risk stamp, Apply Deadweight (HQ) + personal-stash move controls, map_card_style.gd-skinned (always light) |
| hq_study_modal.gd | Study action card (XP per session, block cost) opened from the HQ Study chip |
| hq_meditate_modal.gd | Meditate action card (XP per session, block cost) opened from the HQ Meditate chip |
| hq_gym_modal.gd | Combat skill card (level, XP bar, current + next-level HP/ATK/SPD/actions/crit via `Combat.skill_summary()`) + Train action card |
| gym_spar_modal.gd | Flip Reverse (calc gym) map-pin modal: free-session/fee line, the player's `MoveBook` rows (open move in modal `data.openMove`), three partner cards with level and Spar button (opens the spar prep sheet); refusal reason shown under a disabled button |
| contract_cancel_modal.gd | Navy BizBrief contract cancel confirm (Keep / Confirm → `Contracts.cancel`) |
| active_effects_modal.gd | Sheet listing each running timed effect with level and blocks left (from the top bar chips) |
| player_moves_modal.gd | "Move against" sheet for one faction: vein picker plus the three `PlayerMoves` rows with cost and block reason |
| gift_modal.gd | Gift sheet for one faction: key members with relation, likes and cooldown; pick a member, give a cash option or one held consumable via `Diplomacy`; a landed gift opens the member's thread |
| gift_picker_modal.gd | Register-palette picker before the gift sheet: a row per reachable key member (name, seat, likes, refusal reason); Choose opens `gift` with them preselected. Reads only |
| negotiation_modal.gd | Peace talks sheet: the faction's standing terms + Accept, the player's draft (truce days, cash/weekly each way, vein toggles), Propose / Walk away (not when binding); all via FactionAI |

## scenes/phone_apps/*.gd — phone app views, one script per app

| File | Purpose |
|---|---|
| phone_app.gd | PhoneApp base: shell ref, build(content)/teardown()/surface_colour()/card_chrome() hooks (card_chrome true = card theme, not Phone-OS pass), state_slices() (state keys the view reads; empty = any change), shared back button + forced refresh |
| phone_app_registry.gd | app id -> PhoneApp script table; the only dispatch path phone.gd uses |
| alarms_app.gd | Raid alarm rows: defend / leave undefended (two-tap) / decide later |
| bizbrief_app.gd | BizBrief shell. Brief: Today rows + routes, Morning report, Business money, Market position. Manage → Sales (My contracts / Exchange; offers + "Who wants what" on Exchange; faction/ore filters)/Production (DEFAULTS panel, ore chips, status-grouped recipe cards)/Procurement. Gated Staff; pot-gated Stats. Hosts Short Pay; guard rows deep-link to Security Costs |
| messages_app.gd | Conversation inbox (fixed-height rows: bold name, one-line `…` preview, unread pill, per-contact Clear) + single-thread texting view: sent replies right/blue, incoming left/grey, only messages past `phoneNav.revealFromIndex` reveal, replies to a just-sent message behind a tap-skippable typing bubble; thread set in Inter; action bar incl. Owen's reply choices |
| todo_app.gd | ToDo app: carousel of Todo.get_pages() under a ~35% banner (swipe/arrows, no wrap, dots + new-goal pips, marks page seen; session-only "Show completed" toggle); banner art `assets/phone/todo/<id>.png` with `default.png` fallback; locked/done banner states; goals, collapsed dimmed done goals, collapsible ledger, Board ladder; rent/deposit strip on top |
| factions_app.gd | The Register (app id `factions`): masthead, routes (Your standing, Market shares, London politics); Your standing = `build_row` rows, each opening a dossier (identity, breakdown toggle, Actions (requests, lever rows, other buttons), race, footprint, About, Benefits, Intel, Activity). Shares: Ore/Crafting, ore choice, bars. Politics: pair grid. Palette `register_*`. |
| ticker_app.gd | Ticker News: state stories by recency, newest-first wires, full state and wire articles, live impact, same-axis Influence sheet. Stock Market: filters, Ore/Items lists with insight `!`, demand modifiers, price detail and chart, annotations and demand drivers |
| profile_app.gd | Stats, skill wheel, Move Book (You + recruit tabs), two-slot Loadout card per owner (equip/unequip; recruit's Move Book rows), and one Dial card per owner (level, XP bar, charge/regen, Movement, Lenses, Open Dial into `DialMenu`); prep Change loadout shows only participants' Loadout + Dial cards |
| dialer_app.gd | Phone recent-calls placeholder; no telephony state/actions |
| settings_app.gd | Reduced-motion, alarm-vibration and quick-combat-pacing preference controls; debug-build rollover timing toggle, report and Copy |
| saveload_app.gd | Save slots, export/import (compressed string, copy-to-clipboard), New Game confirm |
| notifications_app.gd | Notification log with pending Defend / guard short-pay buttons, Move Book link on move level-ups |
| stock_bar.gd | Production page bar (`StockBar`): draggable Sell-above handle with cutoff pip (number, Sell all, Sell none), Make-to marker (read-only tick, or a second draggable handle in the Defaults panel), contract floor band, optional stock tick, locked cutoff; signals live changes and release commits, no state access |
| short_pay_view.gd | BizBrief short-pay sub-view: per-guard keep checklist grouped by post with wages, running total vs reserve + cash, Confirm (no Security Office needed) |
| bank_app.gd | Reynard's: oxblood-gradient balance panel (branded header, calc_gold figure) + day-grouped hairline transaction ledger, newest first |
| lodedinnit_app.gd | LodedInnit on its own plum/copper root (logo brand bar, Feed/People tabs): social-card Feed; People role groups with Role/ore/Wage controls (view state kept across profile trips); compact candidate profile (role, Lv/cap, wage, experience, room seats, ore pips) with a pinned hire area: Hire/Poach, block reason, float top-up Yes/No via `Hiring.hire` |
| property_app.gd | Harrow's: listings + particulars on own mounted root in brand chrome (ui-vision §10 exception), every tier in ladder order with its `image` photo; current tier is YOUR PLACE card (tenure, cost, risk, rooms, arrears, buy-out, plan). Particulars: hero, terms, copy, static plan if any, rent/buy (`Home.rent_to`/`buy_to`), losses |
| debug_app.gd | Debug Start tools: cash/calc/item/site spawners, combat launchers, relation adjuster (every contact + faction), any-event trigger, Board card (choose/skip/judge/next week), Learn recipes card (all at max; recipe + rung + Learn), Timing log card. Lab sub-page: skill override, refill calc, per recipe Known (grant/revoke), best rank, hint steps granted Vague/Exact — all via Lab |

## data/*.json

| File | Consumed by |
|---|---|
| approaches.json | Lab apparatus list (names, symbols); lab.gd, GameData.gd |
| barometer.json | barometer.gd (states/actions/prefs and wire article templates); ticker_app.gd (News branding, state-article headline/deck/body, per-category columnist byline + author note (`categoryBylines`), article/impact labels and category copy; Stock Market list/detail labels and empty states) |
| collective_barks.json | collective.gd |
| combat_rounds.json | combat_rounds.gd; move_levels.gd (moveXp, moveLevelRoll, moveBook display strings); combat_rounds.gd (moveLevelEffects); combat.gd (tooltips + coach hints/notNow for the Fight/Item "?" popovers; playerBase/allyBase names, archetypes, anger); combat_setup_modal.gd (archetypes) |
| lab.json | lab.gd (procedures with rung-tagged hints, base steps spending the recipe's ingredients; rank thresholds, skillFactor + benchBonusFactors, scoring/XP tuning, gauges + direction words, vague tuning, specificities + insightNote, clue text, bonus, bad-run lines, staffTierCap, lesson escalation thresholds, debug skillMax/refillCalc); GameData.gd validates |
| recipe_knowledge.json | recipe_knowledge.gd (rung order + rank ceilings, seller ores, shops (unlock flags, gates + lock text, discount, Wren's introduction message), recipe-book ladder strings, prices, source aliases, collision XP/relation/lines, per-recipe master sources, insight odds + lines); GameData.gd validates |
| combat_visuals.json | combat_stage.gd (locationBackdrops, backdrops, pose sheets, stage.spriteScale, stage.reserve); GameData.gd (territorialVariant pose spec); combat_director.gd (pacing.turnPause, pacing.rewindSpeed); combat_stage.gd (effects, itemFx incl. beatFx cues); turn_order_strip.gd (cardFrames, damagePreview); combat_stage.gd + combat_rounds.gd (intro, strip deal) |
| board.json | board_meetings.gd (voices: weight, unpicked bump, warmth, pitchRarity; ladders → rungs: premise, goal type, tiers, rewards, pinned/spine; templates = label; meeting.debate = clashChance/clashOrder/votePrompt; todo = Board-section copy; spine = Act 2 beats; tuning; meeting = event ids + venue + meeting copy); todo.gd |
| board_prose/*.json | board_meetings.gd, GameData lint (prose packs: one per board template + `_debate` + `_week1` (Week-1 explainer + Owen gag, spliced by the one meeting event); cards = id, slot, voice, event cards; R§3.15 "Prose packs") |
| contact_texts.json | contact_texts.gd (per-contact gate, interval, hold, vein source, rewards, text pool: Owen, Archie, Hakim, James, Nadia, Des; Nadia opens after her vein-sale closing beat, Des after meeting) |
| constants.json | calendar.gd (calendar), time_system.gd, jobs.gd, GameState.gd, contacts.gd, rooms.gd (specialities, productionLogDays), business.gd (weekly wages), business_stats.gd, shares.gd (their day windows), guardUpkeep, guard_kit.gd, loadout.gd, events.gd (eventChecks, eventLabels), observation.gd (observation), raid_forecast.gd (raidForecast), home.gd (hqRaid) |
| constants.json (faction politics) | factions.gd (factionRivalry), faction_sim.gd (factionFloor), faction_ai.gd (factionStances/Pressure/Escalation/War/Conclave), intel.gd (intel), raiding.gd (stockpileRaid, raidSecurity, warClaim), network_handler.gd (networkMenu), diplomacy.gd (factionFavours, factionGifts, callForAid), partners.gd (partners), barometer.gd (factionEscalation) |
| daily_cycle.json | time_transition.gd (circle layout, sky clips, colours, timing) |
| dial.json | dial.gd; `lens` (slots, craft, senseGates, peripheralShare, per-tier effect tables) → dial.gd/lenses.gd; `fateMarketReadsByTier`/`fateMarket` → market_insight.gd; `fateLuckyPrice` → lucky_price.gd; `jamesQuest` (gate, repair attempts/ore, summons texts) → james_dial.gd |
| dial_art.json | Dial menu art (`GameData.DIAL_ART`, read by `DialMenu`): module anchors measured from `assets/hq/dial/` sprites (seat, top lips, face/studs, intake, chambers, needle pivot), hover offsets, component sizes (per-archetype Movement frames), layout, overview bands, per-section frame/scale/offsets, beat timings |
| districts.json | widely read (sites, economy, factions, raiding) |
| enemies.json | combat.gd |
| faction_trade.json | economy.gd |
| faction_perks.json | perks.gd |
| player_moves.json | player_moves.gd (moves: cost, intel gate, duration, sell mult, leak strength; relation hits) |
| faction_incidents.json | faction_incidents.gd (entries: trigger, eventId, cooldownDays, conditions, notice; queueCap; succession, personal, offerLines, questOffers) |
| faction_harassment.json | harassment.gd (entries, escalation cadence, kind labels), faction_ai.gd (menu ids) |
| factions.json | factions.gd, sites.gd, raiding.gd, debug_start.gd, key_members.gd (`keyMembers`, `speaker`), diplomacy.gd (`sampleFavours`, `giftPrefs`), faction_ai.gd (`aggressionPersonality`, `weariness`, `warDoctrine`), factions.gd (`warDoctrine` `fortify`/`prep`), muscle.gd (`muscleOdds`, `guardWageMult`, `establishment`) |
| factions.json (sim keys) | faction_sim.gd (`startingHoldings`, `stockpilePlaces`, `stockpileGuards`, `cultivateSkill`, `fieldwork`, `craftSkill`, `craftTargets`, `raidKits`, `warTargets`, `consumes`, `trading`, `industryIncome`) |
| wards.json | GameData.gd (`WARDS`), factions.gd (`ward_type_for`, `sync_ward`), events.gd (`live_ward`, `trigger_ward`): ward types by faction primaryOre (name, effect, freezeRounds, onTrigger, fightStart, counters), R§3.12 "Wards" |
| lodedinnit.json | GameData.gd (`LODEDINNIT_*`), lodedinnit_feed.gd: feed cap/likes/author weights, per-candidate post voices (trait variants), shared canned comments, hire-status templates |
| hiring.json | contacts.gd (`roles` → `room_roles`), payroll.gd (`roles` → `role_skill_keys`): staff role registry (`freeSeats` = station-free hires, stacks on room seats); hiring.gd (`candidates`, merged into contact defaults by GameData.gd; `market`, `traits`): LodedInnit roster, flip/poach numbers, trait skip chance / role-XP mult |
| muscle_traits.json, muscle_names.json | muscle.gd: the 13 guard traits (label, kind, effect line, params, blocked pairs); first-name, surname and nickname pools. Level table and other muscle numbers: constants.json `muscle` |
| home.json | home.gd, contacts.gd, property_app.gd (tier `image` listing photos) |
| floorplans.json | GameData.gd + floorplan_view.gd (per-tier plan asset, size, slot rects) |
| hq_visuals.json | hq_diorama.gd, hq*.gd screens |
| map_layout.json | map_layout.gd, map_hit_test.gd |
| market.json | market_insight.gd (`insightNotableMove`); soho.gd, vein_trade.gd (`soho` block); market.gd (constants, sim start, priceLot, ore conversion rate, annotation/delivery caps, Independents shares + buy cover, per-good stock/demand, storyRises); auto_sell.gd (`autoSell` moods, defaultMood, salesXp, offMarketPerSalesLevel); shares.gd (via Market.independents_share) |
| map_palette.json | GameData.gd (validated) + map_palette.gd (Map tab light/dark colour tokens, zone-tint strength, faction/ore/zoneTint dark overrides) + map_controls.gd (`darkModeLabel`) |
| todo.json | todo.gd (per-questline label, subtitle, accent, doneFlag or doneWhenAllDone, emptyText; act2/board page style, copy strings) |
| objectives.json | objectives.gd, todo.gd, daily_brief.gd (optional briefAction / earlyBriefAction + note: Story-row destination), collective.gd, business_quest.gd |
| offers.json | offers.gd (synthetic catalogue, scripted counterparties, offer expiry days, recurring term weeks, `proposal` ceiling tunables, random-offer daily chance curve + qty bands + `variety` ramp, small-offer threshold, cancel hit, contract `relation`, `assay` tuning + prose), business_quest.gd (biz_starter_* chain + Archie nudge text, biz_recurring_* from Beat 3/6) |
| ore_types.json | widely read (economy, cultivating, sites, factions) |
| palette.json | GameData.gd (reference combat-art palette; `lodedinnit_*` brand tokens read by lodedinnit_app.gd; `phone_*` Phone-OS tokens read by contact_cards.gd) |
| daily_brief.json | GameData.gd + daily_brief.gd (Today card tier order + labels, row cap, bill window, vein risk bands + collapse-nights threshold, offer window, demand threshold, empty state, more/less + Routine/demand toggle labels, routineParts, demandPart, storyActions button labels, doneMark + revealSeconds fade, per-row tier/kind/label/consequence/action templates; PROSE-REVIEW) |
| phone_home.json | GameData.gd + phone_device_shell.gd + messages.gd (`typing` delay bounds; wallpaper, per-block status clock times, widget date format + fixed weather/battery copy; shell renders time/date from world.day/timeBlock) |
| recipes.json | widely read (crafting, lab, combat, dial, jobs, rooms); `eventProfile` read by events.gd |
| sites.json | sites.gd, collective.gd, objectives.gd |
| skill_feats.json | skill_tree.gd, skill_wheel.gd (wheel durations/colours; Body/Mind/Soul buckets, sub-skills, per-level feats registry; values read from other tables) |
| sense.json | sense.gd |
| vein_alarm.json | cultivating.gd |
| vein_growth.json | widely read (cultivating, events, sites, vein_trade, faction_sim) |
| vein_security.json | cultivating.gd, factions.gd |

## data/events/*.json (one file per event id, not listed individually)

Auto-discovered by `GameData.gd` into `EVENTS` — every `*.json` file under the directory is
loaded, keyed by filename; no id-list const to keep in sync. Each is the cards/on_complete schema
`systems/events.gd` runs — directly triggered story beats vs. weighted district-deck entries
(`systems/district_deck.gd`, a `deck` sub-object).

The Prologue chain (`cold_open_legacy` is the retired pre-observation intro, unreferenced) is `prologue_cold_open` → `pub` → `buyer` → `prologue_james_meeting` → `gym` → `prologue_archie_sells_pearls` → `prologue_home_raid_intro` + debriefs → `prologue_archie_cultivation` → `prologue_ending`, linked by `start_event` / queued Archie texts; its ToDo objectives are `pro_*` in `data/objectives.json`. `gym`, `prologue_archie_sells_pearls` and `prologue_ending` are one-card placeholders. `james_meeting_observation` is an unreferenced copy of `prologue_james_meeting` with observations wired in, under review.

`vein_raid.json` is the Yard vein raid: a ~50-card stage tree (gate, front/back/roof routes, window, search, guard-post, camera, ward, vein-room, claim/loot, getaway cards) on route flags `yAt_*`. Tests: `tests/test_vein_raid_yard.gd`.

`raid_arches.json` is the Arches vein raid (railway-arch veins): a ~48-card stage tree (shutter, neighbour-arch and trackside routes, witness/guard windows, search, bench guard-post in waves of 2, camera, ward, vein-room, claim/loot, getaway cards) on route flags `aAt_*`, with train-timed cover on loud options. Prose is placeholder. Tests: `tests/test_raid_arches.gd`.

`raid_shop.json` is the Shop vein raid (off-licence, Tesco Metro and bookies veins): a ~53-card stage tree (customer, yard-door and cellar-flap routes, talk-only witness windows, guard windows, search, back-room guard-post, till camera, ward on the cellar stairs, vein-room, claim/loot, getaway cards) on route flags `sAt_*`, with a 2-card reinforcement clock. Prose is placeholder. Tests: `tests/test_raid_shop.gd`.

`raid_playground.json` is the Playground vein raid (church, hall and nursery approaches round a courtyard vein): 17 cards, church/hall/playground hub, camera, harvest/claim guard confrontations, 2-card reinforcement clock. Promoted from `.scratch/writing-revamp/raid-playground-proposal.md`; not yet in `veinRaidEvents` (debug-fired). Tests: `tests/test_raid_playground.gd`.

`data/events/_to_be_coded/col_hakim_intel_*.json` holds five unregistered Hakim intel
prose variants generated with the quest editor builder. Implementation briefs are in
`data/events/_to_be_coded/drafts/*.notes.md`; these drafts are not loaded by the game.

## assets/phone/

| File | Purpose |
|---|---|
| phone-wallpaper.jpg | Approved runtime Phone-home wallpaper, aspect-filled inside PhoneDeviceShell's clipped display |
| icons/<app_id>.png | 128×128 alpha PNG launcher icons keyed by exact app id, loaded via `AppTile.load_icon()` (ADR 0003); regenerated by `tools/make_phone_app_icons.ps1` |
| todo/<page_id>.png | 780×590 ToDo banner crops of existing event art (+ `default.png` fallback), loaded by `ToDoApp` |
| source/ | Supplied logo artwork the icon tool normalises; `.gdignore`d, never loaded at runtime |

## tests/*.gd

Mirrors systems/ and screens/ 1:1: `tests/test_<name>.gd`. `tests/support/` holds shared helpers,
run via `scripts/run_tests.sh`; `support/event_content_lint.gd` is the event content lint (rules + refs export) behind `test_event_content_lint.gd`. `test_runner.gd`/`test_base.gd` (entry + base class) are
infrastructure, excluded from discovery.

## scripts/*.sh and scripts/*.gd — tooling

`check_all.sh` syntax-checks .gd files, then runs `lint_tokens.sh` (row-cap, comment-vocab ban, cash and slice-writer ownership).

`profile_ui_refresh.gd` (+ `_impl`) boots Main, visits Map/Phone/HQ and prints per-listener ms for a `state_changed` emit plus rollover ms: `godot --headless -s scripts/profile_ui_refresh.gd -- warm=60 reps=5`.
Run `set_lossy_imports.sh` after a fresh clone: .import files are gitignored, so it re-applies lossy WebP to event stills + HQ backdrops.
`export_lint_refs.gd` writes `tools/lint_refs.json` (lint reference lists, GDScript lint violations per event, and `inbound`: data/code/test files naming each event's card keys/option ids, with sha256) for the storyboard tool; regenerate: `godot --headless -s scripts/export_lint_refs.gd`.
`storyboard.html` "Prose packs" button: editor for `data/board_prose/*` (add/duplicate/delete cards and replies, fields, event cards, `_comments`; Save writes the files) plus a meeting sandbox (facts, seed, phone playback, why-it-fired, unfilled `{tokens}`). Pure section tested by `test_storyboard.js` against `tests/fixtures/board_prose_golden.json` (from `scripts/export_board_prose_golden.gd`).
`run_tests.sh` runs the headless suite. `setup_godot.sh`/`setup_godot_ai.sh` set up the headless
binary and the godot-ai MCP server; `soak.sh` repeats the playthrough test.
`verify_map_camera_persistence.gd` is a live-tree check. `sim_combat_balance.gd` (+ `_impl.gd`) is the seeded live-`Combat` balance sim
(fights via `Combat.start_debug_combat()`, naive vs reader policy over a matchup grid, fog on and off; not in run_tests.sh). `sim_player_war.gd` (+ `_impl.gd`) puts the player at war with each faction over a guards x veins grid on the live rollover (opts: `glevel` guard level, `focus`, `defend`, `rivalry`) and prints veins lost, raid days, war length, weariness (not in run_tests.sh). `sim_ai_guard.gd` (+ `_impl.gd`) is the seeded Archie-vs-archetype sim of per-side Strike/Guard/Feint share and ally guard reasons (not in run_tests.sh).

## tools/*.py, *.html, *.js — asset/content pipeline tooling

`dial_art_build.py` builds the Dial menu component sprites (grid-locked Lens/Movement, tip-up `dial_needle`) and hand-drawn overlays/`comp_label_*` into `assets/hq/dial/`. `png_io.py` is a pure-stdlib PNG reader/writer. `pixel_grid.py` is the shared grid-lock (mean or dominant colour per cell, grid offset)/palette-snap helper (pixelize, plate compositor, art judge) plus the judge's pixel metrics.

`pixelizer.html` is a standalone browser image-to-pixel-art tool: clean-up filters, grid lock (dominant/average, or Kopf "Detail" in a Web Worker, optional "Crisp colours"), palette reduce/build, native-result cleanups, PNG export. Its "Image maths (pure)" section is tested by `test_pixelizer.js`.

`make_palette_swatch.py` renders
the palette swatch; `pack_daily_cycle.py` preserves the retired cycle-atlas pipeline.
`quest-editor-mobile.html`
is the mobile quest draft editor (bundles for `data/events/*.json`), sharing a byte-identical "Choice mechanics" section (option id/check/requires/goto/exit flag, hub advance rule, event `at`) with `storyboard.html`; `test_quest_editor.js`
unit-tests the shared section and lossless draft round-trips. `storyboard.html` is the local event-art storyboard review tool (boards in `.scratch/event-art/`, uploads into `assets/reference-plates/`; tabs Storyboard = elkjs flowchart (branch or card nodes, pan/zoom, click selects, drag moves nodes, saved as draft `_layout`) + preview + cut list, Shots = plate/shot review + shot field editing (Save/Undo to `board.json`), Comments = draft `_comments` (for-Claude/note on board/branch/card/option; filters, jump, graph badges) + proposal logline/Open points); it also previews writing proposals (`.scratch/writing-revamp/*.md` JSON blocks: named-branch drafts, or flat events converted to branches), with a card editor (text/speaker/label/type; insert, delete with dangling-link warning, loop-safe reorder; card goto picker; player options with per-outcome text + route, incl. new branch in place; per option a check-intent note shown on graph card nodes, check on/off, shared mechanics widgets, effect lists, per-success-count outcomes; image picker over board shots / event folder / reference plates / any repo image, copying to `assets/events/<id>/<id>_<branch>_<n>.png` as the card's `image`, or HOLD/CLEAR), an observation editor (card `observe` inherit/none/id picker; the observation in effect: id, per-ore tiers' chance + text, miss; `+ Observation`; per option an Observation pick: observation, greyed reason, per-ore best-first `atLeast` outcomes with text/effects/route/image, preview tab per outcome + "Nothing qualifies"), a branch editor (new/rename/delete, `then` end/go-to/conditional over `condition_met` kinds; links that create a non-hub cycle refused; a back-edge to a choice card is a hub loop), Undo and a manual Save that splices only the JSON block, following outcome/card goto and branch `then`; New board imports a live event, starts a blank one or duplicates a proposal into a new proposal file. Its marked "Draft model (pure)" section is unit-tested by `test_storyboard.js`.
`storyboard.html` reads/writes every file through a path-based `storage` interface (read/readText/readJSON/readFile with version token, version-checked `write`, list, remove); `folderBackend` (File System Access) is the only code touching handles; `serverBackend` (token-authed `/api/*`, used when the page is served by `storyboard_server.js`; token kept from `?t=` in localStorage and stripped from the URL; header save indicator) is the other. Pure version/compare section tested by `test_storyboard.js`.
`storyboard.html` Shots tab shows art-judge results read-only (`.scratch/event-art/<id>/judgements/`) per draft file: verdict/stale badge, scores, failed/unsure checks, ordered by rank; stale = file sha256 != `draftSha`. Each draft also has its own approve/revise verdict + note (`feedback.json`, target = draft repo path). Pure "Judgements" section tested.
`storyboard.html` Plates section (Shots tab): add ("+ New plate"), edit fields, set variantOf and delete plates in `board.json`, with a used-by shot list. It never writes `plates/<name>.json`; the plate-compositor skill owns that config.
`storyboard.html` Events sidebar: a collapsible tree, one row per event (game id, registry title, P/S/L/D badges), its proposal / storyboard / live / draft-of-live variants underneath (filename, last edit); clicking one opens it. Built by the pure `eventTree` from listings + `.scratch/events/registry.json`.
`storyboard.html` Events sidebar editing: per event writing/art/choices/observations/QA status tiles (dots on the row), title, notes; "New event" adds a bare one; delete only once variant-less. Edits are read-modify-writes of `registry.json` via the pure `reg*` funcs (planning model section).
`storyboard.html` has a Triggers panel in the edit bar (draft `deck`, `pin`, `at`, `repeatable`; dropdowns from `lint_refs.json` districts/barometer/contacts), linted by `lintTriggers` to match `_lint_triggers` in the GDScript lint, plus a non-blocking "nothing fires this" warning. It also lints the open draft (promoted form) with a JS mirror of the GDScript content lint, against `lint_refs.json`: edit-bar issue list, and a non-blocking warning in the Promote confirm. Promote is gated by `promoteGate` (shared with the CLI): it refuses when a dropped card key/option is still named by another event's `choice` condition, a data file or `.gd` code (via `lint_refs.json` `inbound`; stale sha or missing refs also refuse); test-only refs warn; `test_storyboard.js` holds it to the GDScript violations on every shipped event. Item-id fields (requires, mods, no-roll `items`) are dropdowns (name + id) from `data/recipes.json`, filtered to the option's tags with "show all", ⚠ for unknown ids, free text with a warning when no repo folder; each check/no-roll option has a tag picker (`constants.json` eventChecks.tags) and checks list auto-offered items with exclude toggles (`excludeItems`).
`promote_storyboard.js` (node CLI over `storyboard.html`'s draft model; `promote` runs the same `promoteGate` as the button) lists/resolves a proposal's open for-Claude comments and promotes its branch draft to a flat `data/events/<id>.json` (`promoteForWrite`); driven by the `.claude/skills/implement-storyboard-event` skill. `storyboard.html`'s Promote button runs the same `promoteForWrite` on the saved proposal and writes `data/events/<id>.json` after a confirm with a change summary.
`migrate_event_statuses.js` (one-off node CLI over `storyboard.html`'s planning model; `--dry-run` reports only) copies each quest's four statuses from `.scratch/questlines/*.json` onto its events in `.scratch/events/registry.json`, leaving missing/unknown/conflicting statuses unset.
`plate_compositor/`: `compose.py` composites sprite or cut-out actors onto a blank reference plate (grid/palette lock, perspective scale, shadow, light tint, occluders) from `plates/*.json` + `shots/*.json`; `extract.py` cuts an AI-posed character off an AI-on-plate image (`poses/*.json`). See its README.
`art_judge/`: `judge.py judge` reviews one event-art draft (or, batch, every new/stale take of a shot/board, then ranks takes) against its shot's checklist, cast master refs and the `_judge/style.json` style set via a swappable vision backend (`backend.py`: Claude CLI headless, or a fake that replays recordings); writes judgement JSON (incl. pixel metrics) under `.scratch/event-art/<id>/`. 
`agreement.py` (CLI `agreement`, `benchmark freeze|run`) compares judgements with the user's per-draft approve/revise verdicts (gate line) and re-judges a frozen benchmark into `_judge/benchmark/runs/`. See its README.
`art_judge/rules_propose.py` (CLI `propose-rules`): reads per-draft notes in boards' `feedback.json` newer than the `_judge/rules_watermark.json` watermark, asks the model for scoped rules per note, drops duplicates of existing rules (any status), appends the rest to `_judge/rules.json` as `proposed`. No new notes = no model calls.
`art_autogen/gen.py` (CLI `gen --board --shot [--takes N]`): compiles a shot prompt, makes N takes via an image backend as `<stem>_vN.png` in reference-plates, judges each, retries failures by edit (3 per take), marks a never-passing shot `needsYou` (Shots tab badge), logs under `.scratch/event-art/<id>/runs/`. `image_backend.py`: generate/edit/estimate + fake.
`art_autogen/spend.py`: global spend ledger (`_judge/spend_ledger.json`), per-run/per-month caps (`_judge/autogen.json`) checked before each call; cap stop is logged and work kept; CLI estimate confirm (`--yes` skips).
`art_autogen/run.py` (CLI `run [--event] [--shot] [--takes N] [--yes]`): queues every unapproved shot on drafts-phase boards and runs `gen` on each; resumable via `_judge/queue_run.json` + per-shot run logs; a cap stops the queue.
`storyboard.html` Rules tab: `_judge/rules.json` grouped by status and scope; accept/reject (proposed), retire (accepted), edit text/scope (keeps `source`), "Source draft" jumps to the draft in the Shots tab. Version-checked writes. Pure "Rules" section tested.
`storyboard_server.js` (+ `storyboard_server.cmd` double-click launcher) is the dependency-free local server: serves `tools/`, token-gated `/api/read|list|write|delete` over the repo (reads anywhere, version-checked writes only under whitelisted paths), prints laptop/LAN URLs + hand-rolled terminal QR; `test_storyboard_server.js` drives it over HTTP.
`hq_region_mapper.tscn` (+ `_logic.gd`, Godot) traces per-tier HQ zone hit polygons on `assets/hq/<tier>_room.png` and saves them into `data/hq_visuals.json` "rooms".

## docs/*.md and docs/adr/

See CLAUDE.md's source-of-truth table for REFERENCE.md, M0-PORT.md, M1-LONDON.md,
M1.5-NETWORK-MAP.md, CONTENT-GUIDE.md, CONTEXT.md, docs/adr/. Not in that table: `VISION.md`,
`device-plan-spec.md`/`story-restructure.md` (provisional drafts; the last maps questlines to features),
`hq-diorama-vision.md`/`combat-animation-vision.md`/`ART-BIBLE.md` (screen/art direction),
`BUGS.md`, `BUGHUNT-2026-07-17.md`, `android-setup.md`, `agents/*.md` (see CLAUDE.md's Agent
skills section). `docs/adr/0001`–`0005`: Network Map deferral, site/NPC-claim rules, app-icon
contract, NPC-vein abandonment removal, event-image contract.
`storyboard.html` Quests tab: questline list by ToDo page (quest count, per-category done roll-ups over its events' registry statuses), "+ Questline", "+ Quest", auto-laid-out questline map (layers, choice forks, cross-questline stubs, status pips + "highlight not done" filter from events' statuses), collapsible details (name, page, act, premise, notes, delete).
`storyboard.html` "Planning model" (pure, tested by `test_storyboard.js`): parse/serialise/validate (old `categories`/quest `statuses` dropped on load), roll-ups, quest status from events, layout, filter, re-id, undo history, and flow edits (add root/next/branch, insert, follows, delete+reattach, edge kind/label, loop refusal).
`storyboard.html` quest sheet (tap a map node; bottom sheet <900px, else side panel): title, id (fixed once it has mechanics or a draft/live event), summary, events (state chips, pick/plan, drag-reorder, remove, open, Create draft, per-event registry status tiles), flow edits + edge dialogs, read-only mechanics, notes. Plan edits are undoable (Undo, Ctrl+Z); status edits (registry.json) are not.
`storyboard.html` Implemented (read-only, never stored): live file in `data/events/` and the id as a word in another file under `data/` or `systems/`. Scanned after each reload; shown with found-in files in the sidebar and quest sheet, plus status filter and roll-ups.
`.scratch/questlines/<id>.json`: one planning file per questline, tool-only (the game never loads them). The Quests tab autosaves ~1s after an edit via version-checked write; a refused save shows a "Changed elsewhere: reload" banner. Seeded once for Tutorial, Collective Act 1/2, Business Act 1, Dial (hard-coded quests); `test_storyboard.js` validates every file against real objective/event ids.
