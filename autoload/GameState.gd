extends Node

# The entire game state: one pure data tree (Dictionaries/Arrays/primitives
# only — no object references, no Nodes, no Callables). This purity is what
# makes save, snapshot, and Rewind work. Systems read/write `state` directly
# and emit EventBus.state_changed; screens only ever read it. Not one line
# of screen code mutates this directly.

var state: Dictionary = {}


func _ready() -> void:
	reset()


func reset() -> void:
	state = new_game_state()
	TickMemo.clear()
	# A fresh game boots straight into the tutorial questline's first
	# checkpoint (data/objectives.json's activateFlag: null case) -- it must
	# read as active before any other action-boundary caller has run.
	Objectives.refresh()
	EventBus.state_replaced.emit()


func new_game_state() -> Dictionary:
	return {
		"meta": { "saveVersion": SaveManager.SAVE_VERSION },
		"currentScreen": "title",
		"modal": null,
		"bagDrawerOpen": false,
		"inventoryTab": "ore",
		# mapNav/veinListNav/phoneNav are transient nav state,
		# reset on load -- mapView below is the one exception.
		"mapNav": { "selectedDistrict": null, "selectedSiteId": null, "selectedVeinId": null },
		# districtId null scopes to every district (HQ's Vein Station
		# entry); a district id scopes to just that one (a district
		# bubble's "List view"). originScreen is which opened it, for Back.
		"veinListNav": { "districtId": null, "bandFilter": null, "originScreen": "map" },
		# pacingMode lives here (not MapCanvas-local) so the player's chosen
		# event-playback pace survives close/reopen and save/load.
		# Daily-recomputed district control (R§3.1 "Turf"); Turf is the only writer.
		"turf": Turf.seed_state(),
		# Faction harassment: queued events and persistent effects (Harassment is the only writer).
		"harassment": Harassment.new_state(),
		# Faction grudges and their aftermath (Grudges is the only writer).
		"grudges": Grudges.new_state(),
		# Faction incidents: queued authored events, cooldowns, unseen turf flips (FactionIncidents is the only writer).
		"factionIncidents": FactionIncidents.new_state(),
		"grudgeEffects": Grudges.new_effects(),
		# Rolling violent-act score (Warmonger is the only writer).
		"warmonger": Warmonger.new_state(),
		# Timed sell-price penalties from the player's police tips (PlayerMoves is the only writer).
		"factionPenalties": PlayerMoves.new_state(),
		# Faction perk bookkeeping: tended = { veinId: last day the player cultivated it }, whipRoundUsed = one-off home bailout spent.
		"perks": { "tended": {}, "whipRoundUsed": false, "racket": false, "intelTarget": "" },
		"mapEvents": { "queue": [], "playing": false, "pacingMode": MapEvents.DEFAULT_PACING_MODE },
		# selectedContactId drills into one conversation, set only via
		# PhoneNav.select_conversation() (always a real id), same way
		# selectedAxis drills into a Ticker axis. revealFromIndex is the open
		# thread's "shown up to" index (PhoneNav.mark_thread_seen()); null = unopened. bizbriefView is
		# BizBrief's open sub-view (PhoneNav.open_short_pay()), null = tabs.
			# moveBookTarget is { owner, move } for the Profile Move Book to
			# open expanded (PhoneNav.open_move_book()), consumed on build.
			# securityTab is the Security screen tab a deep link asked for
			# (PhoneNav.open_guard_costs()), consumed on build.
			# dialOwner is the owner ("" = player) whose Dial menu Profile
			# opened on hq_dial (PhoneNav.open_dial()); null = HQ's own.
		"phoneNav": { "app": "home", "selectedAxis": null, "selectedContactId": null, "selectedFaction": null, "confirmingNewGame": false, "revealFromIndex": null, "bizbriefView": null, "moveBookTarget": null, "securityTab": null, "dialOwner": null },
		# The one exception above: survives save/load (SaveManager restores
		# scrollX/scrollY as ints), so camera position persists. everOpened
		# gates MapCanvas's one-shot auto-focus, false until first map open.
		"mapView": { "everOpened": false, "zoom": MapZoom.DEFAULT, "scrollX": 0, "scrollY": 0 },
		# state.objectives[<id>] = { active, complete, progress }, keyed by
		# data/objectives.json ids; Objectives.refresh() is the only writer.
		# progress is per-evaluator scratch data -- e.g. traded_with_faction
		# baselines factions.<id>.oreSold at activation so qty/
		# minTransactions count only trade during the active window.
		"objectives": {},
		"notifications": [],
		# Reynard's transaction log -- every player.cash mutation logs here
		# via Bank.record(), same evict-from-front shape as notifications.
		"bankLog": [],
		"nextBankId": 1,
		# latest is one completed daily tick's compact account;
		# autoOpenedDay is the once-only presentation receipt -- both
		# persist so reopening never reruns daily processing.
		# blockProduction accumulates today's staff block output until the
		# next rollover folds it into latest. briefTicks are the DailyBrief
		# row keys acted on today, cleared at rollover (DailyBrief is the
		# only writer).
		"morningAccounts": { "latest": null, "autoOpenedDay": 0, "blockProduction": { "ore": {}, "items": {}, "oreMovement": {} }, "briefTicks": [] },
		# Staff producers' per-day, per-block record (R§2), oldest first,
		# trimmed to PRODUCTION_LOG_DAYS at rollover; Rooms is the only writer.
		"productionLog": [],
		# BizBrief Stats tab (R§2): today's running tally, folded into days[]
		# at rollover and trimmed to BUSINESS_STATS_DAYS; BusinessStats is the
		# only writer.
		"businessStats": { "today": { "revenue": 0, "expenses": 0, "expensesStaff": 0, "expensesGuard": 0, "expensesCalc": 0, "oreCultivator": 0, "orePlayer": 0 }, "days": [], "sales": [] },
		# Guard wages (R§2 guardUpkeep): history is the player's guard payments
		# per day, per place ({ day, places: { veinId|"home": £ } }), oldest
		# first, trimmed to guardCostHistoryDays; GuardUpkeep is the only writer.
		# pendingShortfall is the one unpaid Monday guard bill in its grace day
		# ({ day, deadline, places: { veinId|"home": guards }, reserve }) or null.
		"guardUpkeep": { "history": [], "pendingShortfall": null, "lastWalkDay": -1 },
		# Hired guards (Muscle is the only writer): see Muscle.new_state().
		"muscle": Muscle.new_state(),
		# Ore/crafting/delivery shares (R§3.14): daily buckets, oldest first,
		# trimmed to SHARES_DAYS at rollover; Shares is the only writer.
		"shares": Shares.new_state(),
		"sellState": {},
		# London market (R§3.13): per good stock/price/history plus today's
		# supply/demand tallies; Market is the only writer.
		"market": Market.new_state(),
		# Serializable pending-offer and accepted-contract ledger.
		"sales": { "pendingOffers": [], "activeContracts": [], "priorityOrder": [], "contractHistory": [], "settlements": [], "nextOfferId": 1, "nextContractId": 1, "nextPeriodId": 1, "nextSettlementId": 1, "proposalRefused": {}, "relationGained": {} },
		# Business pot (R§3.10 "Business pot and payday"): while potActive,
		# contract settlements pay into pot; payday splits it on the
		# rollover into each Monday. wages keys a waged contact id -> { weekly, owed,
		# unpaid, hiredDay, daysWorked, promptPending, paidThroughDay? }; ledger holds one
		# record per payday.
		"business": {
			"potActive": false, "pot": 0, "float": 0,
			"week": { "startDay": 1, "receipts": 0, "expenses": [] },
			"partners": [], "wages": {}, "ledger": [], "nextPaydayId": 1,
			# Lifetime units Archie's auto-sell has sold, on- and off-market.
			"autoSoldUnits": 0,
		},
		# LodedInnit market (R§3.10 "Hiring"): status keys a candidate id ->
		# { state: "open"|"employed"|"ours", employer, since }.
		"hiring": Hiring.new_state(),
		# Weekly board meetings (R§2 boardMeetings, systems/board_meetings.gd).
		"boardMeetings": BoardMeetings.new_state(),
		# ToDo carousel seen/changed marks (systems/todo.gd).
		"todo": Todo.new_state(),
		# Archie's Beat 2 starter-offer chain (systems/business_quest.gd):
		# which starter template is next, and the day it may be (re)issued
		# (null = as soon as none is outstanding).
		"businessQuest": { "starterIndex": 0, "starterReissueDay": null, "recurringReissueDay": {}, "firstOrderLedgerSize": null },
		# Transient UI qty-steppers, not restored by SaveManager (same
		# convention as sellState): craftMulti keys recipe key -> the Lab's
		# multi-target checkbox; stashQty keys "ore_<oreType>"/"item_<recipeKey>"
		# -> qty, shared by a row's stash/unstash buttons.
		"craftMulti": {},
		"stashQty": {},
		"event": null,

		"player": {
			"cash": 40,
			# Playable protagonist -- a data/combat_visuals.json templates key.
			"model": "territorial3",
			"hp": 40, "hpMax": 40,
			"attackMin": 7, "attackMax": 15,
			# Shield absorption pool (no turn cap) and Healing Salve's
			# 2-day heal-over-time timer -- both persist across
			# Combat.exit_combat()'s teardown/rebuild.
			"shieldPool": 0,
			"healingSalveDaysLeft": 0, "healingSalveDailyAmount": 0,
			# Timed item effects [{ item, level, expiresAtBlock }] (systems/active_effects.gd).
			"activeEffects": [],
			"orichalchum": {},
			"veins": [],
			# Quantity per quality tier, not a flat count. Empty buckets ==
			# zero stock.
			"inventory": { "timePearl": {}, "enhancementPowder": {}, "rewind": {} },
			# Lifetime successful-craft count per recipeKey, flat, never
			# decremented -- backs Objectives' items_crafted_set evaluator.
			"craftedCounts": {},
			# Second pool no business system (contracts, Sales, Production,
			# Procurement) can touch -- systems/stash.gd subtracts a stashed
			# unit from orichalchum/inventory the moment it moves in, so
			# this is a transfer destination, not a second view.
			"stash": { "orichalchum": {}, "inventory": {} },
			# Personal combat consumable slots (systems/loadout.gd): slots[i]
			# is null or { recipe, tier }; lastRecipe[i] is the recipe last
			# assigned to slot i ("" if never).
			"loadout": { "slots": [null, null], "lastRecipe": ["", ""] },
			# null until Dial.attempt_seed() succeeds (refuses outright
			# once non-null). Seeded shape: { level, xp, currentCharge,
			# maxCharge, rechargeRate, lastRegenDay, combatRegenTurnCounter,
			# capacityMax, movement, loadedComplications, lenses }.
			"dial": null,
			# Crafted-but-unseated Movements ({ archetype, tier }) --
			# moved out on Dial.seat_movement(), back in on unseat_movement().
			"movementInventory": [],
			# Highest Movement level crafted per archetype ({ archetype: int });
			# L(n+1) is craftable once Ln is here (Dial.movement_level_lock_reason).
			"movementLevelsCrafted": {},
			# Crafted-but-unloaded Lenses ({ ore, tier }) -- moved out on
			# Dial.load_lens() (to any owner's dial.lenses), back in on unload_lens().
			"lensInventory": [],
			"craftingSkill": 1, "craftingXP": 0,
			"cultivatingSkill": 1, "cultivatingXP": 0,
			"senseSkill": 1, "senseXP": 0,
			# Attack bonus + turn-order speed, level-indexed (GameData.
			# COMBAT_ATTACK_BONUS_BY_LEVEL/COMBAT_SPEED_BY_LEVEL, R§3.7a).
			"bodySkill": 1, "bodyXP": 0,
			# Placeholder top-level buckets (data/skill_feats.json): no XP source yet.
			"mindSkill": 1, "mindXP": 0,
			"soulSkill": 1, "soulXP": 0,
			# Mind/Soul free-action freebie used this (day, block); FreeAction resets it on a new block.
			"freeAction": { "day": 0, "block": -1, "mindUsed": false, "soulUsed": false, "mindRolls": 0, "soulRolls": 0 },
			# Per-move { level, xp } (MoveLevels, R§3.7b Move levels).
			"moveLevels": MoveLevels.new_state(),
		},

		"world": {
			"day": 1, "timeBlock": 0, "timeBlocksDone": [],
			# Borrowed Time: unspent block charges, blocks owed to tomorrow, and the debt each spent charge books.
			"borrowedCharges": 0, "blockDebt": 0, "borrowedDebtPer": 0,
			# Per-game seed for event checks' deterministic rolls (Events.check_roll()).
			"rollSeed": Rng.fresh_seed(),
			"currentDistrict": "shoreditch",
			"sites": [],
			"recentEvents": [],  # D5: [{id, day}] — district-deck no-repeat-within-5-days tracking
			# A successful raid on an alarmed vein (R§3.12) queues here
			# instead of resolving immediately; each entry is { attackerId,
			# veinId, siteId, success: true }. Any still-pending entry
			# resolves off-screen at the next daily_tick if the player
			# never travelled to that district.
			"pendingDefendRaids": [],
			# The pendingDefendRaids entry currently fought as a
			# "defend_vein" combat -- popped on travel into its district,
			# cleared back to null when Combat.exit_combat() resolves it.
			"activeDefendRaid": null,
			# Per-district monotonic counter for stop slotIndex stamps,
			# minted for life the moment a stop is created; MapLayout.
			# assign_positions() keys off the stamp, not a stop's position
			# in state.world.sites, so removing/inserting an unrelated site
			# never reflows another's slot. Mints new indices only --
			# mapSlotFreePool below recycles vacated ones.
			"mapSlotCounters": {},
			# Per-district stack of slotIndex values freed when their stop
			# stops existing, drained before minting fresh off
			# mapSlotCounters.
			"mapSlotFreePool": {},
			# Relation-accrual daily-cap tracker, keyed by lane id
			# ("collective", "archie") -> points already awarded today,
			# cleared on daily_tick. Also holds Collective.A2_DEFEND_AWARD_KEY
			# (Act 2's alarm-defend award cap, spec §7.3).
			"relationAwardedToday": {},
		},

		# A successful raid on alarmed HQ queues here instead of resolving
		# immediately -- mirrors world.pendingDefendRaids/activeDefendRaid,
		# collapsed to one flag since HQ has one raid slot.
		# pendingRaidNotificationId is that warning's Notify id, so a stale
		# resolved warning can't reactivate its Defend button. guardKit is the HQ guards' kit, shaped like vein.guardKit.
		# tenure is "rented"/"owned" (ADR 0006); arrears is unpaid bill £, arrearsWeeks the consecutive Monday bills that left arrears.
		# roomSeats is each room's staff seat count (hiring-spec §5).
		"home": { "tier": "bedsit", "tenure": "rented", "arrears": 0, "arrearsWeeks": 0, "deposit": 0, "security": [], "rooms": [], "roomSeats": _new_room_seats(), "lastRaidDay": 0, "pendingRaid": false, "pendingRaidNotificationId": null, "guardKit": {} },

		"factions": _new_factions_state(),

		# Faction-pair relation, one shared value stored both ways
		# ([a][b] == [b][a]) -- distinct from state.factions[id].relation,
		# the player<->faction stat.
		"factionRelations": _new_faction_relations_state(),
		# Stored stances with hysteresis counters (FactionAI.new_state()).
		"factionStances": FactionAI.new_state(),
		# Last threat/dependence/delta per observer -> target (FactionAI.new_pressure_state()).
		"factionPressure": FactionAI.new_pressure_state(),
		# Per observer -> target warned band + last move day, queued raids,
		# explained move types (FactionAI.new_escalation_state()).
		"factionEscalation": FactionAI.new_escalation_state(),
		# Wars, hostile-act clock, weariness per party, player nag level
		# (FactionAI.new_war_state()).
		"factionWar": FactionAI.new_war_state(),
		# Conclave stabiliser run counters (FactionAI.new_conclave_state()).
		"factionConclave": FactionAI.new_conclave_state(),
		# Intel meters, observer -> target -> 0..max (Intel.new_state()).
		"intel": Intel.new_state(),
		# Privacy, raid-warning and disinformation timers (Intel.new_timers()).
		"intelTimers": Intel.new_timers(),
		# The player's scouted faction-vein security snapshots, veinId -> factId
		# -> { value, day } (Intel.new_scouted(), R§3.1 "Scouting a faction vein").
		"scoutedSecurity": Intel.new_scouted(),
		# Best observation tier per ore from completed events
		# ({ eventId: { obsId: { ore: level } } }, R§3.9d "Memory").
		"observationMemory": {},
		# A raid site's stored read ({ siteId: { security, observations } },
		# R§3.9d "Site memory").
		"siteObservations": {},
		# Raid sites spooked by a noticed retreat ({ siteId: expiry day },
		# R§3.12 "Wary sites").
		"siteWary": {},
		# Accepted favours and last-issued day per faction (Diplomacy.new_state()).
		"favours": Diplomacy.new_state(),
		# Last gift day and recent-gift count per key member contact id
		# ({ contactId: { lastDay, count } }, R§3.10 "Gifts").
		"gifts": {},
		# Partner trouble cooldowns and warning stamps
		# (Partners.new_state(), R§3.10 "Partners").
		"partners": Partners.new_state(),

		"barometer": {
			"economic": "stable", "social": "stable", "political": "stable",
			"progress": {},
			"cooldowns": {},
			"changeSeq": 0,
			"changedAt": {},
		},

		# state.messages[<contactId>] = [{ from: "them"|"player", text, day,
		# read }], capped at Messages.CAP, same evict-from-front convention
		# as notifications/bankLog. pendingMessages is the runtime-delivery
		# queue, cleared as each entry's action-bar button is tapped.
		"messages": {},
		"pendingMessages": [],
		# Flat dict of pure-data counters -- Act 1 writes exactly one key
		# (methodLog.firmFirstContact). Rewind erases it deliberately, like
		# any other state (plans/COLLECTIVE-QUESTLINE.md §8.3).
		"methodLog": {},

		"contacts": _new_contacts_state(),

		# No fight on; a fight replaces it with its round-fight dict (R§3.7b).
		"combat": Combat.idle_state(),
		# Pending pre-fight preparation (CombatPrep): null or { kind, args, forced, returnScreen }.
		"combatPrep": null,
		# Outside state.combat itself since exit_combat() resets that dict
		# to fresh defaults on every fight's end.
		"combatPacingMode": CombatPacing.DEFAULT_MODE,

		# The live Lab (systems/lab.gd): recipe knowledge, best ranks, the
		# run in progress and which recipes have been performed by hand.
		"lab": Lab.new_state(),
		# Rewind.mark_block_start()'s copy of the whole state as the current
		# time block opened, or null. Never saved.
		"blockStart": null,

		"jamesJob": null,
		"pendingSaleCut": 0,
		# Archie's tag-along deal -- the gross-derived 50/50 cut, held
		# across a mugging fight the same way pendingSaleCut is.
		"pendingArchieDealCut": 0,
		# Production settings (R§3.10): { master, overrides: { recipeKey: set } },
		# set = { production, keep, sellAbove, mood, coverContracts }.
		"production": ProductionSettings.default_state(),
		# { contactId: [veinId] } -- each cultivator's own vein list; a vein
		# is on at most one list (R§3.10 "Staff roles").
		"cultivatorVeins": {},
		# Contacts' random texts (systems/contact_texts.gd), { contactId:
		# { nextDay, played, playSeq, active } } created on first use:
		# nextDay the next due day (null until the first rollover after the
		# gate opens), played { textId: playSeq } for least-recently-played
		# repeats, active the text awaiting a reply { id, vars } or null.
		"contactTexts": {},
		# { veinId: int growth target }, whichever cultivator holds the vein.
		"veinStationTargets": {},
		# { veinId: bool } Root Feed auto-feed toggle per station; absent = on.
		"veinStationAutoFeed": {},

		"flags": {
			"tutorialStage": "intro",
			"metArchie": false, "metJames": false, "buyerEventSeen": false,
			"craftingUnlocked": false,
			# Prologue chain (data/objectives.json pro_*): the cold open's end, Archie's
			# pearl sale, and the guard so the ending is queued once rent is paid.
			"coldOpenSeen": false, "archieSoldPearls": false, "prologueEndingQueued": false, "prologueDone": false, "prologueNudgePending": false,
			"canSellConsumables": false, "consSoldCount": 0,
			"archieMotionPending": false, "archieMotionEventSeen": false,
			# Idempotency guard: archie_2 SMS queues exactly once, not on
			# every tick until the player acts.
			"archieBuyerSmsQueued": false,
			"jamesExperimentSeen": false,
			# James's Dial chain (systems/james_dial.gd): *Queued guards each summons;
			# CalcQty/AttemptCost hold the evaluation's quote for the repair.
			"jamesDialEvaluationQueued": false, "jamesDialRepairRequested": false,
			"jamesDialCalcQty": 0, "jamesDialAttemptCost": 0,
			"jamesDialRepairQueued": false, "jamesDialRestored": false,
			"jamesDialOfferQueued": false, "jamesDialOfferSeen": false,
			"jamesPlayerDialQueued": false, "jamesPlayerDialSeen": false,
			"playerDialSeeded": false,
			"jamesJobActive": false, "jamesJobAccepted": false,
			# Gates ArchieDeals.roll_daily_offer() true from offer-queued
			# until declined or its accepted deal (incl. any mugging fight) resolves.
			"archieDealActive": false,
			"homeRaidEventPending": false, "homeRaidEventSeen": false, "homeRaidWon": false,
			# Home tier id the deposit goal saves towards ("" = no goal), set by set_flag.
			"depositGoalTier": "",
			# rentGoal gates the Home.rent_goal() row; rentPaid is set when a
			# Monday home bill is paid in full.
			"rentGoal": false, "rentPaid": false,
			# Business Act 1 room-free role unlocks (constants.json contacts.<id>.roleFlags).
			"bizArchieSalesRole": false, "bizJamesProductionRole": false,
			"bizOwenCultivationRole": false, "bizOwenProductionRole": false,
			# business_empire questline (systems/business_quest.gd).
			"bizA1Proposed": false, "bizA1PropositionSeen": false, "bizA1MarketProven": false,
			"bizA1OwenIntroQueued": false, "bizA1OwenJoined": false,
			"bizA1ApprenticeReady": false, "bizA1PartnershipQueued": false, "bizA1JamesJoined": false,
			"bizA1ProductionQueued": false, "bizA1ProductionSeen": false, "bizA1FirstOrderDone": false,
			"bizA1ClosingQueued": false, "bizA1Complete": false,
			# Soho Marketplace open (set by biz_a1_closing; Soho.is_unlocked).
			"sohoUnlocked": false,
			# Owen's crafting event queued (BusinessQuest.maybe_trigger_owen_craft).
			"bizOwenCraftQueued": false,
			# Set by Beat 3; shows BizBrief's Staff tab.
			"bizStaffTabOpen": false,
			# Calc gym: Spar unlocked, and sessions taken (Sparring).
			"gymUnlocked": false, "sparSessions": 0,
			"archiePartnerSeen": false, "homeUnlocked": false, "securityContactUnlocked": false,
			# Set once on the first Security Office purchase, never cleared (Muscle.on_room_bought).
			"securityOfficeBought": false,
			# Security Office intro event: queued on the first purchase, played on the next HQ visit.
			"securityIntroPending": false, "securityIntroSeen": false,
			# M1-LONDON D5 — district event one-shot flags/counters.
			"greenwichTipOff": false, "luckyOmen": false, "conclaveNoticed": false, "oddities": 0,
			# M1-LONDON D6 — cultivating tutorial.
			"cultivationTutorialSeen": false,
			# Set by the raid event's caught branches;
			# read by loot_raid_vein so the shared loot card knows which
			# path got the player there.
			"raidCaught": false,
			# Flips true once, never false again -- permanently gates
			# VeinList's Sell option for every vein from then on.
			"veinSaleUnlocked": false,
			# Pre-join lane gate: Des/Nadia/Hakim's Trade action-bar entry
			# reads this, not faction membership.
			"collectiveLaneUnlocked": false,
			# Faction shop lanes + their map pins (faction_trade.json unlockFlag).
			"firmShopUnlocked": false, "networkShopUnlocked": false, "conclaveShopUnlocked": false,
			# Recipe sellers open (recipe_knowledge.json shops.<id>.unlockFlag).
			"jamesRecipesUnlocked": false, "wrenRecipesUnlocked": false,
			# Wren's introduction (recipe_knowledge.json shops.wren.introduction):
			# queued guard, whether she was already unlocked at queue time, and
			# the event's seen flag, which also opens assay commissions.
			"wrenIntroQueued": false, "wrenMetBeforeIntro": false,
			"wrenIntroductionSeen": false, "assayCommissionsUnlocked": false,
			# Gates Dial.attempt_seed() (R§3.5's Gift gate). Set true only
			# by the Collective Act 2 onboarding quest.
			"dialGiftGranted": false,
			# Gates Debug phone app visibility -- true only via
			# DebugStart.apply()'s force-all-flags pass.
			"debugStartUsed": false,
			# Set by Perks.sync_lore() once sworn to the Conclave.
			"deepVeinRoute": false,
			# collective-act2 T13 (spec §6.13): the Hakim-card retake action
			# opens once Targets intel is bought on his Firm-held vein
			# (Collective.note_targets_purchase()), and closes on the retake.
			"colA2HakimIntelBought": false, "colA2HakimRetaken": false,
			# collective-act2 T14/T15 (spec §6.14/§6.15): colA2SpineReward
			# is set once the §7.4 gate is met and opens Hakim's weak-vein
			# intel; colA2Complete is col_a2_closer's on_complete.
			"colA2SpineReward": false, "colA2Complete": false,
			# Choice memory: eventId -> cardKey -> {id}. Read via
			# Events.choice_record()/choice_id().
			"choices": {},
		},

		# barkCursors backs Collective._next_bark()'s no-repeat-until-
		# exhausted draw per vendor (contactId -> next index into data/
		# collective_barks.json). Later state extends this dict, not new
		# top-level keys.
		"collective": {
			"barkCursors": {},
			# The vein col_a1_hakim_meet's grant_contact_vein op hands the
			# player, referenced by col_a1_hakim_rescue. null pre-event.
			"hakimVeinId": null,
			# Prospects taken while col_a1_des_sites is active; drives
			# Collective.next_des_forced_ore_type()'s guaranteed finds.
			"desProspectCount": 0,
			# Last state.world.day col_hakim_intel's roll completed; 0 =
			# never. Updated only on_complete (not at roll time), so the
			# 3-day gap is measured from when the player read it, not when
			# Hakim heard it.
			"hakimIntelLastDay": 0,
			# Act 2 T5 (spec §6.5): the site Collective.maybe_trigger_
			# a2_contested_vein_setup() scripts as "a Collective vein the
			# Firm has taken since T3". null until Phase 1 opens.
			"contestedVeinSiteId": null,
			# Act 2 T8a (spec §6.8a): the player vein col_a2_nadia_defend is
			# currently watching, picked by Collective.pick_nadia_defend_vein()
			# and re-picked by maybe_retarget_nadia_defend_vein() if lost
			# before being defended. null until T8a fires.
			"nadiaDefendVeinId": null,
			# Act 2 T9 (spec §6.9): state.world.day colA2LedgerStarted was
			# first seen true, stamped by Collective.maybe_trigger_a2_
			# checkpoint(). null until T8 resolves.
			"ledgerStartedDay": null,
			# Network handler Targets intel (spec §5.3), siteId -> { expiresDay,
			# effect: "claim_bonus"|"security_freeze", magnitude }. Active while
			# state.world.day < expiresDay; pruned by NetworkHandler.expire_intel().
			"networkIntel": {},
			# Act 2 T7 "make an example" (spec §6.7): { multiplier, expiresDay }
			# scaling the Firm's target weight on Collective veins while
			# state.world.day < expiresDay. null when not provoked.
			"firmProvocation": null,
			# Act 2 relation award table (spec §7.3): T8 mission objective
			# ids that have already paid their +4.
			"a2MissionsAwarded": [],
		},
	}


func _new_room_seats() -> Dictionary:
	var seats := {}
	for room_id in GameData.HOME_ROOMS.keys():
		seats[room_id] = 1
	return seats


func _new_factions_state() -> Dictionary:
	var factions := {}
	for faction_id in GameData.FACTIONS.keys():
		factions[faction_id] = {
			"relation": 0,
			"joined": false,
			# The faction's £ wallet, never below 0; distinct from factions.json's `resourceLevel`
			# (security-roll opulence input); startingResources tiers
			# scrappiest to richest: Collective < Firm/Network < Guild/Conclave.
			"resources": GameData.FACTIONS[faction_id].get("startingResources", 0),
			# FactionAI.log_activity() entries { day, text }, capped.
			"activityLog": [],
			# Lifetime ore sold TO this faction, keyed by ore type --
			# { units, transactions }, absent = zero. Unlike tradeProgress
			# (£-denominated) below, unit/transaction-based, used only for
			# objective evaluation.
			"oreSold": {},
			# £-denominated counter RelationAccrual converts to relation
			# points, remainder carried across trades. Only "collective"
			# has a configured rate in Act 1; present elsewhere for schema
			# uniformity.
			"tradeProgress": 0,
			# What the faction's shop sells and buys into (FactionSim):
			# { ore: { oreType: int }, items: { recipeKey: { "<tier>": int } } }.
			"holdings": FactionSim.starting_holdings(faction_id),
			# Where the holdings sit: { district, place, revealedTo: [observerId] }.
			"stockpile": FactionSim.pick_stockpile(faction_id),
			# Muscle Reserve (level counts), injured guards and the block the Reserve last answered an alarm in.
			"muscle": Muscle.new_faction_state(),
			# Raid-kit burns logged since the last FactionSim.consume():
			# [{ day, source: "rivalry"|"raid", kit: "attack"|"defend", items: { recipeKey: qty } }].
			"kitBurns": [],
			# { recipeKey: qty } the last consume couldn't cover from holdings.
			"shortfall": {},
			# { recipeKey: int } weekly-consumption carry, in FactionSim.CONSUME_UNITs (thousandths of an item).
			"consumeAccrued": {},
			# Smart-reserve stock kept back on top of the base reserve,
			# set each FactionSim.trade(): { ore: { oreType: int }, consumable: { recipeKey: int } }.
			"reserveBoosts": {},
			# Hidden 0-100 standing of each contender key member (contact id), and
			# the contender currently leading (the faction's speaker).
			"standing": KeyMembers.starting_standing(faction_id),
			"leader": KeyMembers.default_leader(faction_id),
			"succession": KeyMembers.new_succession(),
			# { contactId: float } secret-offer handovers still remembered; tempers the faction once that member leads.
			"gratitude": {},
		}
	return factions


# Seeds every ordered pair of the 5 canonical factions to a neutral
# baseline (0) -- a flat start keeps the rivalry odds this matrix feeds
# into dependent purely on resource/security disparity, not an
# unjustified industries-overlap guess.
func _new_faction_relations_state() -> Dictionary:
	var relations := {}
	for a in GameData.FACTIONS.keys():
		var row := {}
		for b in GameData.FACTIONS.keys():
			if b != a:
				row[b] = FactionAI.starting_pair_relation(a, b)
		relations[a] = row
	return relations


func _new_contacts_state() -> Dictionary:
	var contacts := {}
	for contact_id in GameData.CONTACTS_DEFAULTS.keys():
		var defaults: Dictionary = GameData.CONTACTS_DEFAULTS[contact_id]
		# Generic ally-combat block every contact carries, not archie-only
		# -- a contact whose constants.json entry omits these fields gets
		# combatHpMax 0, which Contacts.can_join_combat() reads as ineligible.
		contacts[contact_id] = {
			"relation": defaults.get("startRelation", 0),
			"unlocked": defaults.get("unlocked", false),
			"recruited": false,
			"recruitThreshold": defaults.get("recruitThreshold", 0),
			# Defaults true (omitted entries render their recruit row
			# unchanged). false suppresses the row entirely and gates
			# Contacts.can_recruit() itself -- no UI-less back door to
			# recruiting a "never" contact.
			"recruitable": defaults.get("recruitable", true),
			# Higher relation gate than recruitThreshold: can_assist_raid()
			# reads against this, so a contact can be recruit/combat-
			# eligible well before trusted for an offensive raid. Defaults
			# 0 for entries that omit it -- harmless since combatHpMax
			# already excludes them.
			"raidAssistThreshold": defaults.get("raidAssistThreshold", 0),
			"craftingSkill": 1, "craftingXP": 0,
			"cultivatingSkill": 1, "cultivatingXP": 0,
			# Same skill-threshold-ladder as craftingSkill/cultivatingSkill,
			# gated by the Operations Room via assignedRoom.
			"salesSkill": 1, "salesXP": 0,
			"assignedRoom": null,
			# Room-free-only staff role (null|"sales"|"cultivation"|
			# "production"), exclusive with assignedRoom -- R§3.10.
			"assignedRole": null,
			# Ore types this contact crafts with in Production -- a recipe
			# qualifies only if every ingredient is one of these (R§3.10).
			"specialities": defaults.get("specialities", []).duplicate(),
			"combatHpMax": defaults.get("combatHpMax", 0),
			"combatHp": defaults.get("combatHpMax", 0),
			"combatAttackMin": defaults.get("combatAttackMin", 0),
			"combatAttackMax": defaults.get("combatAttackMax", 0),
			# Fixed authored speed (not trainable, unlike the player's
			# Combat Skill-driven speed) -- copied into combat.allies, the
			# round fight's timeline tie-break (R§3.7b Round).
			"combatSpeed": defaults.get("combatSpeed", 0),
			"koCooldownDays": defaults.get("koCooldownDays", 0),
			"koCooldownUntilDay": null,
			# Per-move { level, xp }, same shape as player.moveLevels.
			"moveLevels": MoveLevels.new_state(),
			# The contact's own Dial (same shape as player.dial); null until recruited with a grantDial.
			"dial": null,
			# Same £-denominated accrual as state.factions[id].tradeProgress,
			# but for Archie -- he has no faction, he *is* the lane.
			"tradeProgress": 0,
		}
		# Two personal consumable slots (systems/loadout.gd), combat-capable contacts only.
		if int(defaults.get("combatHpMax", 0)) > 0:
			contacts[contact_id]["loadout"] = { "slots": [null, null], "lastRecipe": ["", ""] }
	return contacts


# Dot-path convenience reader, e.g. read_path("player.cash"). Named
# read_path, not get_path -- Node already declares a native get_path() ->
# NodePath, and reusing that name is a hard parse error in Godot 4.4. Not
# a replacement for direct dict access -- just a small helper for tests/
# notifications that want a value without knowing which layer holds it.
func read_path(path: String, default: Variant = null) -> Variant:
	var current: Variant = state
	for part in path.split("."):
		if current is Dictionary and current.has(part):
			current = current[part]
		else:
			return default
	return current


# One deep copy of the whole state with transient keys left out: blockStart is
# null and event.snapshots is empty (so no snapshot ever embeds another).
# keep_event_snapshots keeps the event stack (saves persist it for Rewind).
# Only the top level and event are shallow-copied; the live state is untouched.
func snapshot_state(keep_event_snapshots: bool = false) -> Dictionary:
	var shell: Dictionary = state.duplicate()
	shell["blockStart"] = null
	var event: Variant = shell.get("event")
	if not keep_event_snapshots and event is Dictionary and event.has("snapshots"):
		var event_shell: Dictionary = event.duplicate()
		event_shell["snapshots"] = []
		shell["event"] = event_shell
	return deep_copy(shell)


# Recursive deep copy of a pure data value (Dictionary/Array/primitive).
# What Snapshots.gd and SaveManager.gd build on.
static func deep_copy(value: Variant) -> Variant:
	if value is Dictionary or value is Array:
		return value.duplicate(true)
	return value


# round() with a tiny epsilon safety margin. Use this (never plain round())
# anywhere a price/cost/etc. is rounded from a computed multiplier — IEEE-754
# double precision means e.g. 90 * (1 - 0.35 + 0.5) evaluates to
# 103.49999999999999, not exactly 103.5, so a literal round() lands on 103
# where the intended math (and REFERENCE.md's worked examples) says 104.
static func round_epsilon(value: float) -> int:
	return int(round(value + 0.000000001))
