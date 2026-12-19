extends Node

# Loads every data/*.json table once at boot into typed constants, and
# validates required keys + cross-references. Systems read GameData.*
# directly; nothing here ever touches GameState or the scene tree.

var ORE_TYPES: Dictionary = {}

var VEIN_GROWTH: Dictionary = {}
var SEED_ORE_COST: int = 0
var CULTIVATING_XP_LEVELS: Array = []

var RECIPES: Dictionary = {}
var CRAFTING_XP_LEVELS: Array = []
var CONSUMABLE_PRICES: Dictionary = {}
var OFFER_TEMPLATES: Dictionary = {}
var OFFER_COUNTERPARTY: Dictionary = {}
var OFFER_EXPIRY_DAYS: int = 0
var OFFER_TERM_WEEKS: int = 0
var OFFER_RANDOM_CHANCE: Dictionary = {}
var OFFER_RANDOM_QTY: Dictionary = {}
var OFFER_ASSAY: Dictionary = {}
var OFFER_VARIETY: Dictionary = {}
var OFFER_PROPOSAL: Dictionary = {}
var OFFER_RELATION: Dictionary = {}

# Same shape as CULTIVATING_XP_LEVELS/CRAFTING_XP_LEVELS -- lives in
# home.json since Sales is gated by the Operations Room defined there.
var SALES_XP_LEVELS: Array = []

# data/dial.json (R§1.4): Dial.attempt_seed()'s cost/chance inputs.
# *_BY_LEVEL/*_BY_TIER below index level/tier 0..5.
var DIAL_SEED_COST: Dictionary = {}
var DIAL_SEED_BASE_SUCCESS: float = 0.0

# Charge-pool baseline Dial._charge_stats_for() starts from before applying
# the seated Movement's per-archetype bonus/downside curve.
var DIAL_BASE_MAX_CHARGE: int = 0
var DIAL_BASE_RECHARGE_RATE: float = 0.0

# Tier-5 Recharge Movement's regen: Dial.combat_turn_tick() adds this every
# N player turns while seated, independent of Dial.daily_regen()'s rechargeRate.
var DIAL_RECHARGE_COMBAT_REGEN_TURNS: int = 0
var DIAL_RECHARGE_COMBAT_REGEN_AMOUNT: int = 0

# "movements" table (per-archetype baseSuccess/ingredientBase/xpReward,
# tier-indexed bonus/downside/windingCostPerCharge) + shared attunement bonus.
var DIAL_MOVEMENTS: Dictionary = {}
var DIAL_ATTUNEMENT_BONUS_BY_TIER: Array = []

# data/dial_art.json: Dial menu module anchors, section framing, exploded
# offsets and beat timings (read by DialMenu).
var DIAL_ART: Dictionary = {}

# Dial.capacity_max()'s lookup, independent of which Movement is seated.
var DIAL_CAPACITY_BY_LEVEL: Array = []

# "lens" block (R§1.4 Lenses): lensSlotsByLevel, craft baseSuccess/
# ingredientBase/xpReward, senseGates, and the per-tier effect tables.
var DIAL_LENS: Dictionary = {}

# Dial's level ladder. maxChargeBonusByLevel is the primary per-level curve
# on top of the seated Movement's stats; rechargeRateBonusByLevel is
# sparser -- bigger reserve now, faster refill later.
var DIAL_XP_LEVELS: Array = []
var DIAL_CAST_XP: int = 0
var DIAL_MAX_CHARGE_BONUS_BY_LEVEL: Array = []
var DIAL_RECHARGE_RATE_BONUS_BY_LEVEL: Array = []
var DIAL_CAST_MAGNITUDE_PER_LEVEL: float = 0.0
var DIAL_CAST_BLACK_HOLE_FREEZE_BONUS_BY_LEVEL: Array = []
var DIAL_JAMES_QUEST: Dictionary = {}


var VEIN_SECURITY: Dictionary = {}

# "alarm/cameras" upgrade, independent of VEIN_SECURITY's tier ladder --
# purchased ids land in a vein's "alarmUpgrades" array, mirroring how
# HOME_SECURITY's ids land in state.home["security"].
var VEIN_ALARM: Dictionary = {}


var HOME_TIER_ORDER: Array = []
var HOME_TIERS: Dictionary = {}
var HOME_SECURITY: Dictionary = {}
var HOME_ROOMS: Dictionary = {}
# Daily bill constants (ADR 0006): utilities formula, arrears interest and thresholds.
var HOME_BILLS: Dictionary = {}
# Per-tier floorplan geometry, keyed by home tier id; tiers without a plan are absent.
var FLOORPLANS: Dictionary = {}

var APPROACHES: Dictionary = {}

var FACTIONS: Dictionary = {}

# Per-faction trade lane config, read by Economy.get_faction_*.
var FACTION_TRADE: Dictionary = {}

# Per-faction tiered perks (friendly/partner/sworn), read by Perks.
var FACTION_PERKS: Dictionary = {}
var FACTION_HARASSMENT: Dictionary = {}
var FACTION_INCIDENTS: Dictionary = {}
# Player's non-violent moves against a faction (complaint, police tip, Ticker leak), read by PlayerMoves.
var PLAYER_MOVES: Dictionary = {}
var SKILL_FEATS: Dictionary = {}

# London market constants, Independents share and per-good civilian volumes, read by Market.
var MARKET: Dictionary = {}

var DISTRICTS: Dictionary = {}

var MAP_LAYOUT: Dictionary = {}

var SITE_TIER_ORDER: Array = []
var SITE_TIER_WEIGHTS: Dictionary = {}
var SITE_AT_CAP_TIER_WEIGHTS: Dictionary = {}
var SITE_PROSPECT_XP: Dictionary = {}
var SITE_PROSPECT_SENSE_XP: int = 0
var SITE_SEED_TIER_MOD: Dictionary = {}
var SITE_DISCOVERY_BONUS_POOL: Array = []
var SITE_NATURAL_VEIN_CHANCE: float = 0.0
var SITE_LADY_SEED_BONUS_PER_LEVEL: float = 0.0
var SITE_LIFE_PROSPECT_SHIFT_BY_TIER: Array = []

var BAROMETER_STATES: Dictionary = {}
var BAROMETER_NEWS: Dictionary = {}
var BAROMETER_ACTIONS: Array = []
var FACTION_BAROMETER_PREFS: Dictionary = {}

var ENEMY_RAID_GUARDS: Dictionary = {}
var ENEMY_HOME_RAID_RAIDER: Dictionary = {}
# Hostile-faction ambush squads (R§3.1d): { factionId: [{ weight, enemies: [raidGuards keys] }] }.
var ENEMY_FACTION_SQUADS: Dictionary = {}
# R§3.7b table 2: enemy Combat Skill level per context/driver.
var ENEMY_LEVELS: Dictionary = {}

# The Open/Guarded round rules' moves, items, archetypes, curves and beat
# lines (systems/combat_rounds.gd, R§3.7b).
var COMBAT_ROUNDS: Dictionary = {}

# Live Lab procedures and knowledge tuning (systems/lab.gd).
var LAB: Dictionary = {}

# Recipe knowledge ladder: rung ceilings, sellers, collision fallback,
# master sources (systems/recipe_knowledge.gd).
var RECIPE_KNOWLEDGE: Dictionary = {}

# Player Combat Skill curves (R§3.7a), colocated in data/enemies.json
# rather than a new file of their own.
var SENSE_XP_LEVELS: Array = []
var BUCKET_XP_SHARE: float = 0.0
var STUDY: Dictionary = {}
var MEDITATE: Dictionary = {}
var FREE_ACTION: Dictionary = {}
var MIND_PERKS: Dictionary = {}
var SOUL_PERKS: Dictionary = {}
var COMBAT_XP_LEVELS: Array = []
var COMBAT_ATTACK_BONUS_BY_LEVEL: Array = []
var COMBAT_SPEED_BY_LEVEL: Array = []
var COMBAT_HP_BONUS_BY_LEVEL: Array = []

# data/combat_visuals.json (docs/combat-animation-vision.md §2.1/§6):
# "backdrops" -- context id -> { image, fallbackColor (PALETTE key) }.
# "locationBackdrops" -- combat.locationKey -> { image }, checked first.
# "templates" -- per-subject idle sheets + shared "default" hurt/dead/
# attack stand-in; unvalidated below (shape not finalised).
var COMBAT_VISUALS: Dictionary = {}

# Keys of every assets/combat/territorial<N>/ folder, ordered by N, found at
# boot by _scan_territorial_variants(); combat_templates() gives each one a
# sprite set built from combat_visuals.json's "territorialVariant" spec.
const TERRITORIAL_VARIANT_ROOT := "res://assets/combat/"
var TERRITORIAL_VARIANTS: Array[String] = []

# data/palette.json (docs/ART-BIBLE.md §2): colour id -> Color, so any
# screen can resolve a data-declared palette key without hardcoding hex.
# Not its own validate_tables() subject -- cross-referenced by
# _validate_combat_visuals() below instead.
var PALETTE: Dictionary = {}

# Fixed, presentation-only simulated-phone home configuration. This never
# enters GameState and never consults host time, battery, or network state.
var PHONE_HOME: Dictionary = {}

# data/daily_brief.json: BizBrief Today card tier order, row cap and row
# templates, read by systems/daily_brief.gd.
var DAILY_BRIEF: Dictionary = {}

# data/map_palette.json (M1.5 §Map palette): "light"/"dark" token -> hex
# string sets with identical keys, plus "darkOverrides" per faction/ore id.
# Resolved to Color by scenes/components/map_palette.gd.
var MAP_PALETTE: Dictionary = {}

# data/hq_visuals.json (docs/hq-diorama-vision.md §9): "rooms" table --
# room-plate id -> { image, fallbackColor, width, height, regions: { zone
# id -> {x,y,width,height,label,image} } }, read generically by
# hq_diorama.gd (no hardcoded room/zone roster).
var HQ_VISUALS: Dictionary = {}

var TIME_BLOCKS: Array = []
var DAY_CLOCK: Dictionary = {}
# Timed item effects: durationByLevel and usable items, read by systems/active_effects.gd.
var ACTIVE_EFFECTS: Dictionary = {}
# Calendar display constants (R§3.1 "Calendar"), read by systems/calendar.gd.
var CALENDAR: Dictionary = {}
# Event choice checks: default clamp, UI strings (Events.check_odds()).
var EVENT_CHECKS: Dictionary = {}
# Observation rolls: ore order, Sense mod, XP awards (systems/observation.gd; placeholders).
var OBSERVATION: Dictionary = {}
# Event card label tokens' words (R§3.9c, Events._with_label_tokens()).
var EVENT_LABELS: Dictionary = {}
var DAILY_CYCLE: Dictionary = {}
var ARCHIE_ORE_GOAL: int = 0
var CONTACTS_DEFAULTS: Dictionary = {}
var JAMES_JOB_TRUST_BANDS: Array = []

# Missed-defend guard-repel chance, shared by Home._guards_repel_pending_
# raid() (HQ guards) and Raiding._guards_repel_defend_raid() (a
# vein's guards) -- one data source so retuning skips both .gd files.
var GUARD_REPEL_CHANCE_PER_GUARD: float = 0.0
var ARCHIE_DEALS: Dictionary = {}
var GUARD_REPEL_CHANCE_CAP: float = 0.0
var GUARD_REPEL_WAR_PER_RAIDER: float = 0.0
var GUARD_REPEL_WAR_PER_LEVEL: float = 0.0
var GUARD_REPEL_HOLD_RATIO: float = 1.0

# Guard wages and the faction guard-hire caps (R§1.6):
# { weeklyWage, graceDays, guardCostHistoryDays,
#   faction: { wageReserveWeeks } }.
var GUARD_UPKEEP: Dictionary = {}

# Guard kit config: { items (allowlist, spend order), slotsPerGuard,
#   hqSlotsPerGuard, repelBonus {weak,medium,strong}, repelTier, repelCap,
#   guardAlly {name, hpMax, attackMin, attackMax, speed} }.
var GUARD_KIT: Dictionary = {}

# Muscle (hired guards): level table, XP, training, injury, post caps, board,
# score and strength-word numbers (data/constants.json "muscle").
var MUSCLE: Dictionary = {}

# data/muscle_traits.json: trait id -> {label, kind, effect, params}, plus
# the trait pairs that never co-occur.
var MUSCLE_TRAITS: Dictionary = {}
var MUSCLE_BLOCKED_PAIRS: Array = []

# data/muscle_names.json: first-name, surname and nickname pools.
var MUSCLE_FIRST_NAMES: Array = []
var MUSCLE_SURNAMES: Array = []
var MUSCLE_NICKNAMES: Array = []

# Player loadout config: { slotCount, items (equippable recipe allowlist) }.
var LOADOUT: Dictionary = {}

# Cultivating XP a staffed cultivator earns per block action (prune or
# cultivate roll, success or fail), R§3.10.
var CULTIVATOR_ACTION_XP: int = 0
var CULTIVATOR_SPECIALITY_YIELD_MULT: float = 1.0

# Days of staff production kept in state.productionLog, R§2.
var PRODUCTION_LOG_DAYS: int = 0

# Staff role registry: role id -> {label, room, skill, enabled}, R§3.10
# "Staff roles".
var HIRING_ROLES: Dictionary = {}

# LodedInnit roster: candidate id -> {name, headline, about, role,
# startLevel, skillCaps, specialities, baseWage, wagePerLevel, trait, voice}
# (R§3.10 "Hiring"). Each is also merged into CONTACTS_DEFAULTS at boot.
var HIRING_CANDIDATES: Dictionary = {}

# LodedInnit market numbers: {flipChancePerDay, poachPremium,
# poachRelationCost} (R§3.10 "Hiring").
var HIRING_MARKET: Dictionary = {}

# Candidate traits: trait id -> {skipChance?, roleXpMult?} (R§3.10 "Traits").
var HIRING_TRAITS: Dictionary = {}

# LodedInnit Feed (data/lodedinnit.json): {cap, likes{min,max}, maxComments,
# authorWeights}; per-voice post pools; shared canned comments [{id, text}].
var LODEDINNIT_FEED: Dictionary = {}
var LODEDINNIT_VOICES: Dictionary = {}
var LODEDINNIT_COMMENTS: Array = []
# Hire-status post templates by event kind: {kind: [text with {name}/{employer}]}.
var LODEDINNIT_STATUS: Dictionary = {}

# Ceiling on a Production personal target (state.production keep), R§3.10.
var PRODUCTION_TARGET_MAX: int = 0

# Days of business performance kept in state.businessStats.days, R§2.
var BUSINESS_STATS_DAYS: int = 0

# Share buckets kept in state.shares.days, and the share window, R§3.14.
var CRAFT_COST_PER_SKILL: float = 0.0
var SHARES_DAYS: int = 0
var SHARES_WINDOW_DAYS: int = 0

# Master switch for inter-faction rivalry (vein transfers between factions), R§1.8.
var FACTION_RIVALRY: bool = false
var FACTION_RIVALRY_FLAG: String = ""

# Relation clamp, stance bands, hysteresis, starting stances and stance-change
# prose, R§3.1 "Stances".
var FACTION_STANCES: Dictionary = {}
# Partner/Defuse overlap detector thresholds (systems/overlaps.gd).
var OVERLAP: Dictionary = {}

# Threat/dependence weights, daily drift cap and pressure-label bands,
# R§3.1 "Pressure".
var FACTION_PRESSURE: Dictionary = {}

# Grudge window, answer reward, revenge bonus and "looks soft" pressure, R§3.1c "Grudges".
var FACTION_GRUDGE: Dictionary = {}
var WARMONGER: Dictionary = {}
var CALL_FOR_AID: Dictionary = {}

# Escalation bands, menus per archetype, move costs, cooldown and prose,
# R§3.1 "Escalation".
var FACTION_ESCALATION: Dictionary = {}

# Turf control margin, foothold share and flip headlines, R§3.1 "Turf".
var TURF: Dictionary = {}

# Weakness threshold and last-resort production bonus, R§1.8 "Weakening floor".
var FACTION_FLOOR: Dictionary = {}

# War window, weariness weights/decay, player nag thresholds and prose,
# R§3.1 "War and weariness".
var FACTION_WAR: Dictionary = {}
var FACTION_CONCLAVE: Dictionary = {}

# Big raid day warning lead, intel levels and lines, R§3.1 "Raid-day warning".
var RAID_FORECAST: Dictionary = {}
var HQ_RAID: Dictionary = {}

# Intel meter max, level thresholds (in unlock order), gains per source and
# daily decay, R§3.1 "Intel".
var INTEL: Dictionary = {}

# Stockpile raid loot shares, relation hit and guard stats, R§3.12
# "Stockpile raids".
var STOCKPILE_RAID: Dictionary = {}

# Vein location suffix → raid event id, R§3.12 "Raid event by location".
var VEIN_RAID_EVENTS: Dictionary = {}
# Faction vein features roll, seeded site details and `{security}` feature names, R§3.12 "Security profile".
var RAID_SECURITY: Dictionary = {}
# Ward types {fallback, types: {id: {name, effect, freezeRounds?, onTrigger, fightStart, counters}}}, R§3.12 "Wards".
var WARDS: Dictionary = {}

# The Network handler's intel menu: product prices, relation gates,
# durations, handler lines and plan labels, R§3.1 "Network intel menu".
var NETWORK_MENU: Dictionary = {}

# Favour issue chance, cooldown, expiry, relation effects and key-member
# lines, R§3.10 "Favours".
var FACTION_FAVOURS: Dictionary = {}

# Gift cooldown, value scale, preferred multiplier, diminishing returns,
# cash options and key-member reaction lines, R§3.10 "Gifts".
var FACTION_GIFTS: Dictionary = {}

# Partner perks: trouble asks, warnings, intel leaks, and partner lines, R§3.10 "Partners".
var PARTNERS: Dictionary = {}

# Business pot payday cadence (days) and weekly wage per waged staff
# contact id, R§3.10 "Business pot and payday".
var BUSINESS_WEEKLY_WAGES: Dictionary = {}
var BUSINESS_JAMES_JOIN_CRAFTING_SKILL: int = 0
var BUSINESS_OWEN_CRAFT_MIN_CULTIVATING: int = 0

# Loaded by _list_event_ids() from every *.json file under data/events/ --
# no id roster to keep in sync; drop a file in, it's discovered on next
# boot. Deck membership (M1-LONDON D5) is decided per file by a "deck"
# sub-object, not a separate list.
var EVENTS: Dictionary = {}

# Per-vendor flavour lines on completing a Collective trade (systems/
# collective.gd) -- cosmetic only, all three doors trade at identical
# terms. Keyed by contact id.
var COLLECTIVE_BARKS: Dictionary = {}

# data/contact_texts.json: per-contact random-text pools, gates and cadence
# (systems/contact_texts.gd), keyed by contact id.
var CONTACT_TEXTS: Dictionary = {}

# data/objectives.json, keyed by objective id (systems/objectives.gd).
# "questline" groups an entry for todo.gd's ToDo-app rendering: the
# tutorial's flag chain and Collective's Act 1 threads are both just
# objectives, distinguished only by questline.
var OBJECTIVES: Dictionary = {}

# data/board.json (systems/board_meetings.gd, R§3.15): founder voices,
# goal ladders and their rungs, card templates, ToDo/Story-row copy, tuning.
var BOARD_VOICES: Dictionary = {}
var BOARD_LADDERS: Dictionary = {}
var BOARD_TEMPLATES: Dictionary = {}
var BOARD_TUNING: Dictionary = {}
var BOARD_TODO: Dictionary = {}
var TODO_PAGES: Dictionary = {}
var BOARD_SPINE: Dictionary = {}
var BOARD_MEETING: Dictionary = {}

# data/board_prose/*.json (R§3.15 "Prose packs"): one pack per board template
# plus `_debate` and `_week1`, keyed by pack id (the file's basename). Each
# pack is { template, cards: [prose card, ...] }.
var BOARD_PROSE: Dictionary = {}

var loaded := false
var _load_errors: Array[String] = []
var _errors: Array[String] = []


func _ready() -> void:
	load_all()
	# Release builds trust the shipped data; validate() is read-only.
	if OS.is_debug_build():
		validate()


# Declarative load table: one entry per data/*.json table, each field
# naming the JSON key to pull ("" for the file's own root) and the Variant
# type it must be. load_all() is the single loop reading every table once,
# type-checking and assigning each field, so a new field never needs its
# own extraction line. "snapshot" overrides the key snapshot() files a
# field under (FACTION_BAROMETER_PREFS's non-default snapshot key).
# PALETTE/EVENTS are genuine transforms (a directory scan, not a file/
# key/type row) so _load_palette()/_load_events() stay bespoke, mirrored
# as fixed extra lines in snapshot() too.
const MANIFEST: Array[Dictionary] = [
	{"table": "ore_types", "file": "res://data/ore_types.json", "fields": [
		{"field": "ORE_TYPES", "key": "", "type": TYPE_DICTIONARY},
	]},
	{"table": "vein_growth", "file": "res://data/vein_growth.json", "fields": [
		{"field": "VEIN_GROWTH", "key": "", "type": TYPE_DICTIONARY},
		{"field": "SEED_ORE_COST", "key": "seedOreCost", "type": TYPE_INT},
		{"field": "CULTIVATING_XP_LEVELS", "key": "cultivatingXpLevels", "type": TYPE_ARRAY},
	]},
	{"table": "recipes", "file": "res://data/recipes.json", "fields": [
		{"field": "RECIPES", "key": "recipes", "type": TYPE_DICTIONARY},
		{"field": "CRAFTING_XP_LEVELS", "key": "craftingXpLevels", "type": TYPE_ARRAY},
		{"field": "CONSUMABLE_PRICES", "key": "consumablePrices", "type": TYPE_DICTIONARY},
	]},
	{"table": "offers", "file": "res://data/offers.json", "fields": [
		{"field": "OFFER_TEMPLATES", "key": "templates", "type": TYPE_DICTIONARY},
		{"field": "OFFER_COUNTERPARTY", "key": "counterparty", "type": TYPE_DICTIONARY},
		{"field": "OFFER_EXPIRY_DAYS", "key": "expiryDays", "type": TYPE_INT},
		{"field": "OFFER_TERM_WEEKS", "key": "termWeeks", "type": TYPE_INT},
		{"field": "OFFER_RANDOM_CHANCE", "key": "randomChance", "type": TYPE_DICTIONARY},
		{"field": "OFFER_RANDOM_QTY", "key": "randomQty", "type": TYPE_DICTIONARY},
		{"field": "OFFER_ASSAY", "key": "assay", "type": TYPE_DICTIONARY},
		{"field": "OFFER_VARIETY", "key": "variety", "type": TYPE_DICTIONARY},
		{"field": "OFFER_PROPOSAL", "key": "proposal", "type": TYPE_DICTIONARY},
		{"field": "OFFER_RELATION", "key": "relation", "type": TYPE_DICTIONARY},
	]},
	{"table": "dial", "file": "res://data/dial.json", "fields": [
		{"field": "DIAL_SEED_COST", "key": "seedCost", "type": TYPE_DICTIONARY},
		{"field": "DIAL_SEED_BASE_SUCCESS", "key": "seedBaseSuccess", "type": TYPE_FLOAT},
		{"field": "DIAL_BASE_MAX_CHARGE", "key": "baseMaxCharge", "type": TYPE_INT},
		{"field": "DIAL_BASE_RECHARGE_RATE", "key": "baseRechargeRate", "type": TYPE_FLOAT},
		{"field": "DIAL_RECHARGE_COMBAT_REGEN_TURNS", "key": "rechargeCombatRegenEveryTurns", "type": TYPE_INT},
		{"field": "DIAL_RECHARGE_COMBAT_REGEN_AMOUNT", "key": "rechargeCombatRegenAmount", "type": TYPE_INT},
		{"field": "DIAL_MOVEMENTS", "key": "movements", "type": TYPE_DICTIONARY},
		{"field": "DIAL_ATTUNEMENT_BONUS_BY_TIER", "key": "attunementBonusByTier", "type": TYPE_ARRAY},
		{"field": "DIAL_CAPACITY_BY_LEVEL", "key": "capacityByLevel", "type": TYPE_ARRAY},
		{"field": "DIAL_LENS", "key": "lens", "type": TYPE_DICTIONARY},
		{"field": "DIAL_XP_LEVELS", "key": "xpLevels", "type": TYPE_ARRAY},
		{"field": "DIAL_CAST_XP", "key": "castXp", "type": TYPE_INT},
		{"field": "DIAL_MAX_CHARGE_BONUS_BY_LEVEL", "key": "maxChargeBonusByLevel", "type": TYPE_ARRAY},
		{"field": "DIAL_RECHARGE_RATE_BONUS_BY_LEVEL", "key": "rechargeRateBonusByLevel", "type": TYPE_ARRAY},
		{"field": "DIAL_CAST_MAGNITUDE_PER_LEVEL", "key": "castMagnitudePerLevel", "type": TYPE_FLOAT},
		{"field": "DIAL_CAST_BLACK_HOLE_FREEZE_BONUS_BY_LEVEL", "key": "castBlackHoleFreezeBonusByLevel", "type": TYPE_ARRAY},
		{"field": "DIAL_JAMES_QUEST", "key": "jamesQuest", "type": TYPE_DICTIONARY},
	]},
	{"table": "vein_security", "file": "res://data/vein_security.json", "fields": [
		{"field": "VEIN_SECURITY", "key": "", "type": TYPE_DICTIONARY},
	]},
	{"table": "vein_alarm", "file": "res://data/vein_alarm.json", "fields": [
		{"field": "VEIN_ALARM", "key": "", "type": TYPE_DICTIONARY},
	]},
	{"table": "skill_feats", "file": "res://data/skill_feats.json", "fields": [
		{"field": "SKILL_FEATS", "key": "", "type": TYPE_DICTIONARY},
	]},
	{"table": "sense", "file": "res://data/sense.json", "fields": [
		{"field": "SENSE_XP_LEVELS", "key": "senseXpLevels", "type": TYPE_ARRAY},
	]},
	{"table": "home", "file": "res://data/home.json", "fields": [
		{"field": "HOME_TIER_ORDER", "key": "tierOrder", "type": TYPE_ARRAY},
		{"field": "HOME_TIERS", "key": "tiers", "type": TYPE_DICTIONARY},
		{"field": "HOME_SECURITY", "key": "security", "type": TYPE_DICTIONARY},
		{"field": "HOME_ROOMS", "key": "rooms", "type": TYPE_DICTIONARY},
		{"field": "HOME_BILLS", "key": "bills", "type": TYPE_DICTIONARY},
		{"field": "SALES_XP_LEVELS", "key": "salesXpLevels", "type": TYPE_ARRAY},
	]},
	{"table": "floorplans", "file": "res://data/floorplans.json", "fields": [
		{"field": "FLOORPLANS", "key": "", "type": TYPE_DICTIONARY},
	]},
	{"table": "approaches", "file": "res://data/approaches.json", "fields": [
		{"field": "APPROACHES", "key": "", "type": TYPE_DICTIONARY},
	]},
	{"table": "factions", "file": "res://data/factions.json", "fields": [
		{"field": "FACTIONS", "key": "", "type": TYPE_DICTIONARY},
	]},
	{"table": "faction_trade", "file": "res://data/faction_trade.json", "fields": [
		{"field": "FACTION_TRADE", "key": "", "type": TYPE_DICTIONARY},
	]},
	{"table": "faction_harassment", "file": "res://data/faction_harassment.json", "fields": [
		{"field": "FACTION_HARASSMENT", "key": "", "type": TYPE_DICTIONARY},
	]},
	{"table": "faction_incidents", "file": "res://data/faction_incidents.json", "fields": [
		{"field": "FACTION_INCIDENTS", "key": "", "type": TYPE_DICTIONARY},
	]},
	{"table": "player_moves", "file": "res://data/player_moves.json", "fields": [
		{"field": "PLAYER_MOVES", "key": "", "type": TYPE_DICTIONARY},
	]},
	{"table": "faction_perks", "file": "res://data/faction_perks.json", "fields": [
		{"field": "FACTION_PERKS", "key": "", "type": TYPE_DICTIONARY},
	]},
	{"table": "market", "file": "res://data/market.json", "fields": [
		{"field": "MARKET", "key": "", "type": TYPE_DICTIONARY},
	]},
	{"table": "districts", "file": "res://data/districts.json", "fields": [
		{"field": "DISTRICTS", "key": "", "type": TYPE_DICTIONARY},
	]},
	{"table": "map_layout", "file": "res://data/map_layout.json", "fields": [
		{"field": "MAP_LAYOUT", "key": "", "type": TYPE_DICTIONARY},
	]},
	{"table": "sites", "file": "res://data/sites.json", "fields": [
		{"field": "SITE_TIER_ORDER", "key": "tierOrder", "type": TYPE_ARRAY},
		{"field": "SITE_TIER_WEIGHTS", "key": "tierWeights", "type": TYPE_DICTIONARY},
		{"field": "SITE_AT_CAP_TIER_WEIGHTS", "key": "atCapTierWeights", "type": TYPE_DICTIONARY},
		{"field": "SITE_PROSPECT_XP", "key": "prospectXp", "type": TYPE_DICTIONARY},
		{"field": "SITE_PROSPECT_SENSE_XP", "key": "prospectSenseXp", "type": TYPE_INT},
		{"field": "SITE_SEED_TIER_MOD", "key": "seedTierMod", "type": TYPE_DICTIONARY},
		{"field": "SITE_DISCOVERY_BONUS_POOL", "key": "discoveryBonusPool", "type": TYPE_ARRAY},
		{"field": "SITE_NATURAL_VEIN_CHANCE", "key": "naturalVeinChance", "type": TYPE_FLOAT},
		{"field": "SITE_LADY_SEED_BONUS_PER_LEVEL", "key": "ladySeedBonusPerLevel", "type": TYPE_FLOAT},
		{"field": "SITE_LIFE_PROSPECT_SHIFT_BY_TIER", "key": "lifeProspectShiftByTier", "type": TYPE_ARRAY},
	]},
	{"table": "barometer", "file": "res://data/barometer.json", "fields": [
		{"field": "BAROMETER_STATES", "key": "states", "type": TYPE_DICTIONARY},
		{"field": "BAROMETER_NEWS", "key": "newsFeed", "type": TYPE_DICTIONARY},
		{"field": "BAROMETER_ACTIONS", "key": "actions", "type": TYPE_ARRAY},
		{"field": "FACTION_BAROMETER_PREFS", "key": "factionPrefs", "type": TYPE_DICTIONARY, "snapshot": "faction_prefs"},
	]},
	{"table": "enemies", "file": "res://data/enemies.json", "fields": [
		{"field": "ENEMY_RAID_GUARDS", "key": "raidGuards", "type": TYPE_DICTIONARY},
		{"field": "ENEMY_HOME_RAID_RAIDER", "key": "homeRaidRaider", "type": TYPE_DICTIONARY},
		{"field": "ENEMY_FACTION_SQUADS", "key": "factionSquads", "type": TYPE_DICTIONARY},
		{"field": "ENEMY_LEVELS", "key": "enemyLevels", "type": TYPE_DICTIONARY},
		{"field": "COMBAT_XP_LEVELS", "key": "combatXpLevels", "type": TYPE_ARRAY},
		{"field": "COMBAT_ATTACK_BONUS_BY_LEVEL", "key": "combatAttackBonusByLevel", "type": TYPE_ARRAY},
		{"field": "COMBAT_SPEED_BY_LEVEL", "key": "combatSpeedByLevel", "type": TYPE_ARRAY},
		{"field": "COMBAT_HP_BONUS_BY_LEVEL", "key": "combatHpBonusByLevel", "type": TYPE_ARRAY},
	]},
	{"table": "combat_rounds", "file": "res://data/combat_rounds.json", "fields": [
		{"field": "COMBAT_ROUNDS", "key": "", "type": TYPE_DICTIONARY},
	]},
	{"table": "lab", "file": "res://data/lab.json", "fields": [
		{"field": "LAB", "key": "", "type": TYPE_DICTIONARY},
	]},
	{"table": "recipe_knowledge", "file": "res://data/recipe_knowledge.json", "fields": [
		{"field": "RECIPE_KNOWLEDGE", "key": "", "type": TYPE_DICTIONARY},
	]},
	{"table": "combat_visuals", "file": "res://data/combat_visuals.json", "fields": [
		{"field": "COMBAT_VISUALS", "key": "", "type": TYPE_DICTIONARY},
	]},
	{"table": "hq_visuals", "file": "res://data/hq_visuals.json", "fields": [
		{"field": "HQ_VISUALS", "key": "", "type": TYPE_DICTIONARY},
	]},
	{"table": "constants", "file": "res://data/constants.json", "fields": [
		{"field": "TIME_BLOCKS", "key": "timeBlocks", "type": TYPE_ARRAY},
		{"field": "DAY_CLOCK", "key": "dayClock", "type": TYPE_DICTIONARY},
		{"field": "ACTIVE_EFFECTS", "key": "activeEffects", "type": TYPE_DICTIONARY},
		{"field": "CALENDAR", "key": "calendar", "type": TYPE_DICTIONARY},
		{"field": "EVENT_CHECKS", "key": "eventChecks", "type": TYPE_DICTIONARY},
		{"field": "OBSERVATION", "key": "observation", "type": TYPE_DICTIONARY},
		{"field": "EVENT_LABELS", "key": "eventLabels", "type": TYPE_DICTIONARY},
		{"field": "ARCHIE_ORE_GOAL", "key": "archieOreGoal", "type": TYPE_INT},
		{"field": "BUCKET_XP_SHARE", "key": "bucketXpShare", "type": TYPE_FLOAT},
		{"field": "STUDY", "key": "study", "type": TYPE_DICTIONARY},
		{"field": "MEDITATE", "key": "meditate", "type": TYPE_DICTIONARY},
		{"field": "FREE_ACTION", "key": "freeAction", "type": TYPE_DICTIONARY},
		{"field": "MIND_PERKS", "key": "mindPerks", "type": TYPE_DICTIONARY},
		{"field": "SOUL_PERKS", "key": "soulPerks", "type": TYPE_DICTIONARY},
		{"field": "CONTACTS_DEFAULTS", "key": "contacts", "type": TYPE_DICTIONARY},
		{"field": "JAMES_JOB_TRUST_BANDS", "key": "jamesJobTrustBands", "type": TYPE_ARRAY},
		{"field": "ARCHIE_DEALS", "key": "archieDeals", "type": TYPE_DICTIONARY},
		{"field": "GUARD_REPEL_CHANCE_PER_GUARD", "key": "guardRepel.chancePerGuard", "type": TYPE_FLOAT},
		{"field": "GUARD_REPEL_CHANCE_CAP", "key": "guardRepel.cap", "type": TYPE_FLOAT},
		{"field": "GUARD_REPEL_WAR_PER_RAIDER", "key": "guardRepel.warPerRaider", "type": TYPE_FLOAT},
		{"field": "GUARD_REPEL_WAR_PER_LEVEL", "key": "guardRepel.warPerLevel", "type": TYPE_FLOAT},
		{"field": "GUARD_REPEL_HOLD_RATIO", "key": "guardRepel.holdRatio", "type": TYPE_FLOAT},
		{"field": "GUARD_UPKEEP", "key": "guardUpkeep", "type": TYPE_DICTIONARY},
		{"field": "GUARD_KIT", "key": "guardKit", "type": TYPE_DICTIONARY},
		{"field": "MUSCLE", "key": "muscle", "type": TYPE_DICTIONARY},
		{"field": "LOADOUT", "key": "loadout", "type": TYPE_DICTIONARY},
		{"field": "CULTIVATOR_ACTION_XP", "key": "cultivatorActionXp", "type": TYPE_INT},
		{"field": "CULTIVATOR_SPECIALITY_YIELD_MULT", "key": "cultivatorSpecialityYieldMult", "type": TYPE_FLOAT},
		{"field": "PRODUCTION_LOG_DAYS", "key": "productionLogDays", "type": TYPE_INT},
		{"field": "PRODUCTION_TARGET_MAX", "key": "productionTargetMax", "type": TYPE_INT},
		{"field": "BUSINESS_STATS_DAYS", "key": "businessStatsDays", "type": TYPE_INT},
		{"field": "CRAFT_COST_PER_SKILL", "key": "craftCostPerSkill", "type": TYPE_FLOAT},
		{"field": "SHARES_DAYS", "key": "sharesDays", "type": TYPE_INT},
		{"field": "SHARES_WINDOW_DAYS", "key": "sharesWindowDays", "type": TYPE_INT},
		{"field": "FACTION_RIVALRY", "key": "factionRivalry", "type": TYPE_BOOL},
		{"field": "FACTION_RIVALRY_FLAG", "key": "factionRivalryFlag", "type": TYPE_STRING},
		{"field": "FACTION_STANCES", "key": "factionStances", "type": TYPE_DICTIONARY},
		{"field": "OVERLAP", "key": "overlap", "type": TYPE_DICTIONARY},
		{"field": "FACTION_PRESSURE", "key": "factionPressure", "type": TYPE_DICTIONARY},
		{"field": "FACTION_GRUDGE", "key": "factionGrudge", "type": TYPE_DICTIONARY},
		{"field": "WARMONGER", "key": "warmonger", "type": TYPE_DICTIONARY},
		{"field": "CALL_FOR_AID", "key": "callForAid", "type": TYPE_DICTIONARY},
		{"field": "FACTION_ESCALATION", "key": "factionEscalation", "type": TYPE_DICTIONARY},
		{"field": "TURF", "key": "turf", "type": TYPE_DICTIONARY},
		{"field": "FACTION_FLOOR", "key": "factionFloor", "type": TYPE_DICTIONARY},
		{"field": "FACTION_WAR", "key": "factionWar", "type": TYPE_DICTIONARY},
		{"field": "HQ_RAID", "key": "hqRaid", "type": TYPE_DICTIONARY},
		{"field": "RAID_FORECAST", "key": "raidForecast", "type": TYPE_DICTIONARY},
		{"field": "FACTION_CONCLAVE", "key": "factionConclave", "type": TYPE_DICTIONARY},
		{"field": "INTEL", "key": "intel", "type": TYPE_DICTIONARY},
		{"field": "STOCKPILE_RAID", "key": "stockpileRaid", "type": TYPE_DICTIONARY},
		{"field": "VEIN_RAID_EVENTS", "key": "veinRaidEvents", "type": TYPE_DICTIONARY},
		{"field": "RAID_SECURITY", "key": "raidSecurity", "type": TYPE_DICTIONARY},
		{"field": "NETWORK_MENU", "key": "networkMenu", "type": TYPE_DICTIONARY},
		{"field": "FACTION_FAVOURS", "key": "factionFavours", "type": TYPE_DICTIONARY},
		{"field": "FACTION_GIFTS", "key": "factionGifts", "type": TYPE_DICTIONARY},
		{"field": "PARTNERS", "key": "partners", "type": TYPE_DICTIONARY},
		{"field": "BUSINESS_WEEKLY_WAGES", "key": "business.weeklyWages", "type": TYPE_DICTIONARY},
		{"field": "BUSINESS_JAMES_JOIN_CRAFTING_SKILL", "key": "business.jamesJoinCraftingSkill", "type": TYPE_INT},
		{"field": "BUSINESS_OWEN_CRAFT_MIN_CULTIVATING", "key": "business.owenCraftMinCultivating", "type": TYPE_INT},
	]},
	{"table": "daily_cycle", "file": "res://data/daily_cycle.json", "fields": [
		{"field": "DAILY_CYCLE", "key": "", "type": TYPE_DICTIONARY},
	]},
	{"table": "objectives", "file": "res://data/objectives.json", "fields": [
		{"field": "OBJECTIVES", "key": "", "type": TYPE_DICTIONARY},
	]},
	{"table": "todo", "file": "res://data/todo.json", "fields": [
		{"field": "TODO_PAGES", "key": "", "type": TYPE_DICTIONARY},
	]},
	{"table": "board", "file": "res://data/board.json", "fields": [
		{"field": "BOARD_VOICES", "key": "voices", "type": TYPE_DICTIONARY},
		{"field": "BOARD_LADDERS", "key": "ladders", "type": TYPE_DICTIONARY},
		{"field": "BOARD_TEMPLATES", "key": "templates", "type": TYPE_DICTIONARY},
		{"field": "BOARD_TUNING", "key": "tuning", "type": TYPE_DICTIONARY},
		{"field": "BOARD_TODO", "key": "todo", "type": TYPE_DICTIONARY},
		{"field": "BOARD_SPINE", "key": "spine", "type": TYPE_DICTIONARY},
		{"field": "BOARD_MEETING", "key": "meeting", "type": TYPE_DICTIONARY},
	]},
	{"table": "collective_barks", "file": "res://data/collective_barks.json", "fields": [
		{"field": "COLLECTIVE_BARKS", "key": "", "type": TYPE_DICTIONARY},
	]},
	{"table": "dial_art", "file": "res://data/dial_art.json", "fields": [
		{"field": "DIAL_ART", "key": "", "type": TYPE_DICTIONARY},
	]},
	{"table": "map_palette", "file": "res://data/map_palette.json", "fields": [
		{"field": "MAP_PALETTE", "key": "", "type": TYPE_DICTIONARY},
	]},
	{"table": "phone_home", "file": "res://data/phone_home.json", "fields": [
		{"field": "PHONE_HOME", "key": "", "type": TYPE_DICTIONARY},
	]},
	{"table": "daily_brief", "file": "res://data/daily_brief.json", "fields": [
		{"field": "DAILY_BRIEF", "key": "", "type": TYPE_DICTIONARY},
	]},
	{"table": "contact_texts", "file": "res://data/contact_texts.json", "fields": [
		{"field": "CONTACT_TEXTS", "key": "", "type": TYPE_DICTIONARY},
	]},
	{"table": "hiring", "file": "res://data/hiring.json", "fields": [
		{"field": "HIRING_ROLES", "key": "roles", "type": TYPE_DICTIONARY},
		{"field": "HIRING_CANDIDATES", "key": "candidates", "type": TYPE_DICTIONARY},
		{"field": "HIRING_MARKET", "key": "market", "type": TYPE_DICTIONARY},
		{"field": "HIRING_TRAITS", "key": "traits", "type": TYPE_DICTIONARY},
	]},
	{"table": "muscle_traits", "file": "res://data/muscle_traits.json", "fields": [
		{"field": "MUSCLE_TRAITS", "key": "traits", "type": TYPE_DICTIONARY},
		{"field": "MUSCLE_BLOCKED_PAIRS", "key": "blockedPairs", "type": TYPE_ARRAY},
	]},
	{"table": "muscle_names", "file": "res://data/muscle_names.json", "fields": [
		{"field": "MUSCLE_FIRST_NAMES", "key": "first", "type": TYPE_ARRAY},
		{"field": "MUSCLE_SURNAMES", "key": "surnames", "type": TYPE_ARRAY},
		{"field": "MUSCLE_NICKNAMES", "key": "nicknames", "type": TYPE_ARRAY},
	]},
	{"table": "wards", "file": "res://data/wards.json", "fields": [
		{"field": "WARDS", "key": "", "type": TYPE_DICTIONARY},
	]},
	{"table": "lodedinnit", "file": "res://data/lodedinnit.json", "fields": [
		{"field": "LODEDINNIT_FEED", "key": "feed", "type": TYPE_DICTIONARY},
		{"field": "LODEDINNIT_VOICES", "key": "voices", "type": TYPE_DICTIONARY},
		{"field": "LODEDINNIT_COMMENTS", "key": "comments", "type": TYPE_ARRAY},
		{"field": "LODEDINNIT_STATUS", "key": "status", "type": TYPE_DICTIONARY},
	]},
]


func load_all() -> void:
	for group in MANIFEST:
		var parsed: Dictionary = _load_json(group["file"], group["table"])
		for field_entry in group["fields"]:
			set(field_entry["field"], _resolve_manifest_value(parsed, field_entry, group["table"], _load_errors))

	_load_palette()
	_load_events()
	_load_board_prose()
	_scan_territorial_variants()
	_merge_candidate_contacts()

	loaded = true


# Each LodedInnit candidate is a contact like Des/Nadia: seeded locked and
# unrecruited, never recruitable by relation (only by hiring).
func _merge_candidate_contacts() -> void:
	for candidate_id in HIRING_CANDIDATES:
		var entry: Dictionary = HIRING_CANDIDATES[candidate_id].duplicate(true)
		entry.merge({ "startRelation": 0, "unlocked": false, "recruitThreshold": 0, "recruitable": false })
		CONTACTS_DEFAULTS[candidate_id] = entry


# Pure: extracts and type-checks one manifest field out of its table's
# parsed file dict. A missing key falls back to the type's default --
# only a type mismatch is an error, since load_all() already logged a
# "missing data file" error if the read failed.
func _resolve_manifest_value(parsed: Dictionary, field_entry: Dictionary, table: String, errors: Array[String]) -> Variant:
	var key: String = field_entry.get("key", "")
	var expected_type: int = field_entry["type"]
	var value: Variant = parsed if key.is_empty() else _dig(parsed, key)
	if value == null:
		return _default_for_type(expected_type)
	# _normalize_numbers() turns any whole-number JSON float (e.g.
	# "baseRechargeRate": 2.0) into an int -- a float field reading one
	# is not a data mistake, just ordinary int->float widening.
	if expected_type == TYPE_FLOAT and typeof(value) == TYPE_INT:
		return float(value)
	if typeof(value) != expected_type:
		errors.append("%s.%s: expected %s at key '%s', got %s" % [table, field_entry["field"], type_string(expected_type), key, type_string(typeof(value))])
		return _default_for_type(expected_type)
	return value


func _default_for_type(type: int) -> Variant:
	match type:
		TYPE_DICTIONARY:
			return {}
		TYPE_ARRAY:
			return []
		TYPE_FLOAT:
			return 0.0
		TYPE_BOOL:
			return false
		TYPE_STRING:
			return ""
		_:
			return 0


# Dot-path lookup into a parsed JSON dict (e.g. "guardRepel.chancePerGuard").
# Returns null on any missing segment, same contract as Dictionary.get().
func _dig(dict: Dictionary, dotted_key: String) -> Variant:
	var current: Variant = dict
	for part in dotted_key.split("."):
		if typeof(current) != TYPE_DICTIONARY or not current.has(part):
			return null
		current = current[part]
	return current


# Bespoke: data/palette.json is an array of {id, hex} entries, not a
# file/key/type row -- becomes an id -> Color dict.
func _load_palette() -> void:
	PALETTE = {}
	for entry in _load_json("res://data/palette.json", "palette").get("colors", []):
		var id: String = entry.get("id", "")
		if not id.is_empty() and entry.has("hex"):
			PALETTE[id] = Color(entry["hex"])


# Bespoke: loaded by _list_event_ids() from every *.json file under
# data/events/; discovered on next boot, no id roster to keep in sync.
func _load_events() -> void:
	EVENTS = {}
	for event_id in _list_event_ids():
		var event_def := _load_json("res://data/events/%s.json" % event_id, "events.%s" % event_id)
		if not event_def.is_empty():
			EVENTS[event_id] = event_def


# Bespoke: every *.json under data/board_prose/, keyed by basename.
func _load_board_prose() -> void:
	BOARD_PROSE = {}
	var dir := DirAccess.open("res://data/board_prose/")
	if dir == null:
		_load_errors.append("Could not open directory: res://data/board_prose/")
		return
	var names: Array[String] = []
	dir.list_dir_begin()
	var file_name := dir.get_next()
	while file_name != "":
		if not dir.current_is_dir() and file_name.ends_with(".json"):
			names.append(file_name.get_basename())
		file_name = dir.get_next()
	dir.list_dir_end()
	names.sort()
	for pack_id in names:
		var pack := _load_json("res://data/board_prose/%s.json" % pack_id, "board_prose.%s" % pack_id)
		if not pack.is_empty():
			BOARD_PROSE[pack_id] = pack


func validate() -> bool:
	_errors = _load_errors + validate_tables(snapshot())
	return _errors.is_empty()


func get_errors() -> Array[String]:
	return _errors


# Pure validation over a snapshot()-shaped table dict. Kept separate from
# validate() so tests can feed it a deliberately corrupted copy.
func validate_tables(t: Dictionary) -> Array[String]:
	var errors: Array[String] = []

	_validate_ore_types(t.get("ore_types", {}), errors)
	_validate_vein_growth(t.get("vein_growth", {}), t.get("cultivating_xp_levels", []), errors)
	_validate_recipes(t.get("recipes", {}), t.get("ore_types", {}), errors)
	_validate_dial(t, errors)
	_validate_vein_security(t.get("vein_security", {}), errors)
	_validate_vein_alarm(t.get("vein_alarm", {}), errors)
	_validate_sense(t.get("sense_xp_levels", []), errors)
	SkillTree.validate_spec(t.get("skill_feats", {}), t, errors)
	_validate_home(t.get("home_tier_order", []), t.get("home_tiers", {}), t.get("home_security", {}), t.get("home_rooms", {}), errors)
	_validate_home_bills(t.get("home_bills", {}), t.get("home_tiers", {}), errors)
	_validate_approaches(t.get("approaches", {}), errors)
	_validate_factions(t.get("factions", {}), errors)
	_validate_faction_trade(t.get("faction_trade", {}), errors)
	_validate_faction_perks(t.get("faction_perks", {}), errors)
	_validate_faction_harassment(t.get("faction_harassment", {}), errors)
	_validate_faction_incidents(t.get("faction_incidents", {}), errors)
	_validate_market(t.get("market", {}), t.get("ore_types", {}), t.get("consumable_prices", {}), errors)
	_validate_districts(t.get("districts", {}), t.get("ore_types", {}), errors)
	_validate_map_layout(t.get("map_layout", {}), t.get("districts", {}), errors)
	_validate_sites(t, errors)
	_validate_barometer(t.get("barometer_states", {}), t.get("barometer_actions", []), t.get("faction_prefs", {}), t.get("factions", {}), t.get("recipes", {}), errors)
	_validate_enemies(t, errors)
	_validate_combat_rounds(t.get("combat_rounds", {}), t.get("combat_speed_by_level", []), t.get("recipes", {}), t.get("combat_visuals", {}).get("templates", {}), errors)
	_validate_lab(t.get("lab", {}), t.get("recipes", {}), t.get("approaches", {}), errors)
	_validate_recipe_knowledge(t.get("recipe_knowledge", {}), t.get("lab", {}), t.get("recipes", {}), errors)
	_validate_combat_visuals(t.get("combat_visuals", {}), t.get("palette", {}), errors)
	_validate_hq_visuals(t.get("hq_visuals", {}), t.get("palette", {}), errors)
	_validate_constants(t.get("time_blocks", []), t.get("contacts_defaults", {}), errors)
	_validate_ally_levels(t, errors)
	_validate_guard_upkeep(t.get("guard_upkeep", {}), errors)
	_validate_events(t.get("events", {}), t.get("districts", {}), errors)
	_validate_objectives(t.get("objectives", {}), t.get("factions", {}), t.get("ore_types", {}), t.get("site_tier_order", []), t.get("recipes", {}), t.get("daily_brief", {}).get("storyActions", {}), errors)
	_validate_collective_barks(t.get("collective_barks", {}), errors)
	_validate_contact_texts(t.get("contact_texts", {}), t.get("recipes", {}), t.get("factions", {}), errors)
	_validate_phone_home(t.get("phone_home", {}), errors)
	_validate_daily_brief(t.get("daily_brief", {}), errors)
	_validate_map_palette(t.get("map_palette", {}), t.get("factions", {}), t.get("ore_types", {}), errors)
	_validate_wards(t.get("wards", {}), errors)
	_validate_board_prose(t, errors)

	return errors


const BOARD_PROSE_DEBATE := "_debate"
const BOARD_PROSE_WEEK1 := "_week1"
const BOARD_PROSE_TEMPLATE_SLOTS: Array[String] = ["case", "reply", "rebuttal", "chosen", "concede", "aftermath"]
const BOARD_PROSE_DEBATE_SLOTS: Array[String] = ["opener", "reply", "rebuttal", "clash", "chosen", "concede", "aftermath"]
const BOARD_PROSE_RIVAL := "_rival"
const BOARD_PROSE_RIVAL_SLOTS: Array[String] = ["rival_move", "debrief"]
const BOARD_PROSE_WEEK1_SLOTS: Array[String] = ["explainer"]
const BOARD_PROSE_REPLY_SLOTS: Array[String] = ["reply", "rebuttal"]
const BOARD_PROSE_STANCES: Array[String] = ["back", "challenge", "wobble"]
# Every key BoardMeetings.meeting_facts() returns (R§3.15 "Meeting facts"):
# the only names a prose `when` may read and a prose {token} may use.
const BOARD_FACTS: Array[String] = [
	"week", "expenses", "float", "weeks", "float_weeks", "ore", "ore_type", "calc", "label", "pitcher",
	"share", "share_gap", "lead_gap", "rival", "rival_present", "contested", "last_result", "streak", "last_pitcher",
	"at_war", "enemy", "enemy_weariness", "my_weariness", "faction", "sales_week", "sales_target",
]
# Facts read for one named faction: a `when` leaf gives `faction`; not {tokens}.
const BOARD_FACTION_FACTS: Array[String] = ["share_vs", "share_gap_vs", "stance_vs", "at_war_vs", "weariness_vs"]


# Prose packs (R§3.15 "Prose packs"): known template / slot / voice, valid
# event cards, unique card ids, and a meeting that can never come up empty
# (every template + pitching voice has an unconditional case card).
func _validate_board_prose(t: Dictionary, errors: Array[String]) -> void:
	var packs: Dictionary = t.get("board_prose", {})
	var templates: Dictionary = t.get("board_templates", {})
	var voices: Dictionary = t.get("board_voices", {})
	var seen_ids := {}
	var open_cases := {}  # "template|voice" -> true
	for pack_id in packs.keys():
		var pack: Variant = packs[pack_id]
		var where := "board_prose.%s" % pack_id
		if typeof(pack) != TYPE_DICTIONARY:
			errors.append("%s: pack must be an object" % where)
			continue
		var template := str(pack.get("template", ""))
		var slots: Array[String] = BOARD_PROSE_TEMPLATE_SLOTS
		if template == BOARD_PROSE_DEBATE:
			slots = BOARD_PROSE_DEBATE_SLOTS
		elif template == BOARD_PROSE_WEEK1:
			slots = BOARD_PROSE_WEEK1_SLOTS
		elif template == BOARD_PROSE_RIVAL:
			slots = BOARD_PROSE_RIVAL_SLOTS
		elif not templates.has(template):
			errors.append("%s: pack names unknown template '%s'" % [where, template])
		if template != str(pack_id):
			errors.append("%s: template '%s' does not match the file name" % [where, template])
		if typeof(pack.get("cards")) != TYPE_ARRAY:
			errors.append("%s: 'cards' must be an array" % where)
			continue
		for prose in pack["cards"]:
			if typeof(prose) != TYPE_DICTIONARY:
				errors.append("%s: prose card must be an object" % where)
				continue
			var id := str(prose.get("id", ""))
			var card_where := "%s.%s" % [where, id]
			if id == "":
				errors.append("%s: prose card has no id" % where)
			elif seen_ids.has(id):
				errors.append("%s: duplicate prose card id '%s' (also in %s)" % [where, id, seen_ids[id]])
			else:
				seen_ids[id] = pack_id
			if not slots.has(str(prose.get("slot", ""))):
				errors.append("%s: unknown slot '%s' for pack '%s' (allowed: %s)" % [card_where, prose.get("slot"), pack_id, slots])
			var voice := str(prose.get("voice", ""))
			if not voices.has(voice):
				errors.append("%s: unknown voice '%s'" % [card_where, voice])
			if prose.has("to") and not voices.has(str(prose["to"])):
				errors.append("%s: unknown voice '%s' in 'to'" % [card_where, prose["to"]])
			if prose.has("weight") and (not (typeof(prose["weight"]) in [TYPE_INT, TYPE_FLOAT]) or float(prose["weight"]) <= 0.0):
				errors.append("%s: weight must be a number above 0" % card_where)
			if prose.has("replies"):
				if typeof(prose["replies"]) != TYPE_ARRAY:
					errors.append("%s: 'replies' must be an array" % card_where)
				else:
					_validate_prose_replies(prose["replies"], card_where, voices, seen_ids, errors)
			if prose.has("stance") and not BOARD_PROSE_STANCES.has(str(prose["stance"])):
				errors.append("%s: unknown stance '%s' (allowed: %s)" % [card_where, prose["stance"], BOARD_PROSE_STANCES])
			_validate_prose_facts(prose, card_where, errors)
			_validate_prose_event_cards(prose.get("cards"), card_where, errors)
			if prose.get("slot") == "case" and not prose.has("when"):
				open_cases["%s|%s" % [template, voice]] = true
	for pair in _board_pitch_pairs(t):
		if not open_cases.has(pair):
			var parts: PackedStringArray = String(pair).split("|")
			errors.append("board_prose.%s: no case card without a 'when' for voice '%s' (a meeting could come up empty)" % [parts[0], parts[1]])


# A case card's own `replies` (R§3.15 "Mini-scenes"): reply / rebuttal prose
# cards with a known voice, a known stance on replies, valid event cards and
# unique ids.
func _validate_prose_replies(replies: Array, where: String, voices: Dictionary, seen_ids: Dictionary, errors: Array[String]) -> void:
	for reply in replies:
		if typeof(reply) != TYPE_DICTIONARY:
			errors.append("%s: reply must be an object" % where)
			continue
		var id := str(reply.get("id", ""))
		var reply_where := "%s.%s" % [where, id if id != "" else "reply"]
		if id != "":
			if seen_ids.has(id):
				errors.append("%s: duplicate prose card id '%s'" % [where, id])
			seen_ids[id] = where
		if not BOARD_PROSE_REPLY_SLOTS.has(str(reply.get("slot", ""))):
			errors.append("%s: unknown reply slot '%s' (allowed: %s)" % [reply_where, reply.get("slot"), BOARD_PROSE_REPLY_SLOTS])
		if not voices.has(str(reply.get("voice", ""))):
			errors.append("%s: unknown voice '%s'" % [reply_where, reply.get("voice")])
		if reply.get("slot") == "reply" and not BOARD_PROSE_STANCES.has(str(reply.get("stance", ""))):
			errors.append("%s: unknown stance '%s' (allowed: %s)" % [reply_where, reply.get("stance"), BOARD_PROSE_STANCES])
		_validate_prose_event_cards(reply.get("cards"), reply_where, errors)


# A prose card's `when` (fact leaves under all/any/not only, naming known
# facts) and every {token} in its text and in nested `replies`.
func _validate_prose_facts(prose: Dictionary, where: String, errors: Array[String]) -> void:
	if prose.has("when"):
		if typeof(prose["when"]) != TYPE_DICTIONARY:
			errors.append("%s: 'when' must be a condition object" % where)
		else:
			_validate_when(prose["when"], where, errors)
	var token_re := RegEx.create_from_string("\\{([A-Za-z_][A-Za-z0-9_]*)\\}")
	for card in prose.get("cards", []):
		if typeof(card) != TYPE_DICTIONARY:
			continue
		for m in token_re.search_all(str(card.get("text", ""))):
			if not BOARD_FACTS.has(m.get_string(1)):
				errors.append("%s: {%s} has no matching meeting fact" % [where, m.get_string(1)])
	for reply in prose.get("replies", []) if typeof(prose.get("replies")) == TYPE_ARRAY else []:
		if typeof(reply) == TYPE_DICTIONARY:
			_validate_prose_facts(reply, "%s.%s" % [where, reply.get("id", "reply")], errors)


func _validate_when(condition: Dictionary, where: String, errors: Array[String]) -> void:
	if condition.has("all") or condition.has("any"):
		var parts: Variant = condition.get("all", condition.get("any"))
		if typeof(parts) != TYPE_ARRAY:
			errors.append("%s: 'when' all/any must be an array" % where)
			return
		for part in parts:
			if typeof(part) == TYPE_DICTIONARY:
				_validate_when(part, where, errors)
			else:
				errors.append("%s: 'when' condition must be an object" % where)
	elif condition.has("not"):
		if typeof(condition["not"]) == TYPE_DICTIONARY:
			_validate_when(condition["not"], where, errors)
		else:
			errors.append("%s: 'when' not must be a condition object" % where)
	elif condition.has("fact"):
		if BOARD_FACTION_FACTS.has(str(condition["fact"])):
			if not GameData.FACTIONS.has(str(condition.get("faction", ""))):
				errors.append("%s: 'when' on '%s' needs a known 'faction' (got '%s')" % [where, condition["fact"], condition.get("faction", "")])
		elif condition.has("faction"):
			errors.append("%s: 'when' fact '%s' does not take a 'faction'" % [where, condition["fact"]])
		if not BOARD_FACTS.has(str(condition["fact"])) and not BOARD_FACTION_FACTS.has(str(condition["fact"])):
			errors.append("%s: 'when' names unknown fact '%s'" % [where, condition["fact"]])
		elif Events.fact_comparison(condition).is_empty():
			errors.append("%s: 'when' on '%s' needs an operator (op + value, or gt/gte/lt/lte/eq/ne)" % [where, condition["fact"]])
	else:
		errors.append("%s: 'when' may only read meeting facts ({fact, op, value}, all, any, not)" % where)


func _validate_prose_event_cards(cards: Variant, where: String, errors: Array[String]) -> void:
	if typeof(cards) != TYPE_ARRAY or (cards as Array).is_empty():
		errors.append("%s: 'cards' must be a non-empty array of event cards" % where)
		return
	for card in cards:
		if typeof(card) != TYPE_DICTIONARY:
			errors.append("%s: event card must be an object" % where)
			continue
		if card.has("type") and not VALID_CARD_TYPES.has(card["type"]):
			errors.append("%s: unknown event card type '%s'" % [where, card["type"]])
		if typeof(card.get("text")) != TYPE_STRING or String(card["text"]).strip_edges() == "":
			errors.append("%s: event card needs non-empty 'text'" % where)
		if card.get("type", "speaker") == "speaker" and (typeof(card.get("speaker")) != TYPE_STRING or String(card["speaker"]).strip_edges() == ""):
			errors.append("%s: speaker card needs a 'speaker'" % where)


# "template|voice" for every voice that can pitch a template: the ladder's
# voice for the rung's own template, and each rung's alt voices.
func _board_pitch_pairs(t: Dictionary) -> Array[String]:
	var pairs: Array[String] = []
	var templates: Dictionary = t.get("board_templates", {})
	var ladders: Dictionary = t.get("board_ladders", {})
	for ladder_id in ladders:
		var ladder: Dictionary = ladders[ladder_id]
		for rung in ladder.get("rungs", []):
			var rung_id := str(rung.get("id", ""))
			if templates.has(rung_id):
				pairs.append("%s|%s" % [rung_id, ladder.get("voice", "")])
			for alt in rung.get("altVoices", []):
				pairs.append("%s|%s" % [alt.get("template", ""), alt.get("voice", "")])
	return pairs


const WARD_COUNTERS: Array[String] = ["powerVsFreeze", "skeletonKey"]


# Every ward type has a name, effect line, valid onTrigger ops and known
# fightStart mods; the fallback names a type (R§3.12 "Wards").
func _validate_wards(wards: Dictionary, errors: Array[String]) -> void:
	var types: Dictionary = wards.get("types", {})
	if not types.has(str(wards.get("fallback", ""))):
		errors.append("wards: fallback '%s' is not a ward type" % str(wards.get("fallback", "")))
	for id in types:
		var ward: Dictionary = types[id]
		var where := "wards.types.%s" % id
		_require_keys(ward, ["name", "effect", "onTrigger", "fightStart", "counters"], where, errors)
		for effect in ward.get("onTrigger", []):
			if not VALID_EFFECT_OPS.has(str(effect.get("op", ""))):
				errors.append("%s.onTrigger: unknown op '%s'" % [where, str(effect.get("op", ""))])
		for key in ward.get("fightStart", {}):
			if not Combat.SITUATIONAL_MODS.has(key):
				errors.append("%s.fightStart: unknown fight mod '%s'" % [where, key])
		for counter in ward.get("counters", []):
			if not WARD_COUNTERS.has(counter):
				errors.append("%s.counters: unknown counter '%s'" % [where, counter])
		if ward.get("counters", []).has("powerVsFreeze") and int(ward.get("freezeRounds", 0)) < 1:
			errors.append("%s: powerVsFreeze needs freezeRounds >= 1" % where)


# The drawer toggle's label is set; every token is a valid colour string and light/dark carry identical keys;
# darkOverrides may only name real faction/ore ids; zoneTint (and its dark override) holds in-range numbers.
func _validate_map_palette(map_palette: Dictionary, factions: Dictionary, ore_types: Dictionary, errors: Array[String]) -> void:
	_require_keys(map_palette, ["darkModeLabel", "zoneTint", "light", "dark", "darkOverrides"], "map_palette", errors)
	var zone_tint: Dictionary = map_palette.get("zoneTint", {})
	_require_keys(zone_tint, ZONE_TINT_KEYS, "map_palette.zoneTint", errors)
	_validate_zone_tint(zone_tint, "map_palette.zoneTint", errors)
	_validate_zone_tint(map_palette.get("darkOverrides", {}).get("zoneTint", {}), "map_palette.darkOverrides.zoneTint", errors)
	var label: Variant = map_palette.get("darkModeLabel")
	if map_palette.has("darkModeLabel") and (typeof(label) != TYPE_STRING or String(label).is_empty()):
		errors.append("map_palette.darkModeLabel: must be a non-empty string")
	var light: Dictionary = map_palette.get("light", {})
	var dark: Dictionary = map_palette.get("dark", {})
	if light.is_empty():
		errors.append("map_palette.light: must define at least one token")
	for key in light:
		if not dark.has(key):
			errors.append("map_palette.dark: missing token '%s' present in light" % key)
	for key in dark:
		if not light.has(key):
			errors.append("map_palette.light: missing token '%s' present in dark" % key)
	for set_name in ["light", "dark"]:
		var tokens: Dictionary = map_palette.get(set_name, {})
		for key in tokens:
			_validate_colour_string(tokens[key], "map_palette.%s.%s" % [set_name, key], errors)
	var overrides: Dictionary = map_palette.get("darkOverrides", {})
	for group in [["factions", factions], ["oreTypes", ore_types]]:
		var entries: Dictionary = overrides.get(group[0], {})
		for id in entries:
			if not group[1].has(id):
				errors.append("map_palette.darkOverrides.%s: '%s' is not a known id" % [group[0], id])
			_validate_colour_string(entries[id], "map_palette.darkOverrides.%s.%s" % [group[0], id], errors)


const ZONE_TINT_KEYS := ["fillAlpha", "stripeAlpha", "outlineAlpha", "outlineWidth"]


# Alphas in [0, 1]; outlineWidth >= 0; no keys beyond ZONE_TINT_KEYS.
func _validate_zone_tint(zone_tint: Dictionary, context: String, errors: Array[String]) -> void:
	for key in zone_tint:
		var value: Variant = zone_tint[key]
		if not ZONE_TINT_KEYS.has(key):
			errors.append("%s: '%s' is not a known key" % [context, key])
		elif typeof(value) != TYPE_FLOAT and typeof(value) != TYPE_INT:
			errors.append("%s.%s: must be a number" % [context, key])
		elif float(value) < 0.0 or (key != "outlineWidth" and float(value) > 1.0):
			errors.append("%s.%s: %s is out of range" % [context, key, str(value)])


func _validate_colour_string(value: Variant, context: String, errors: Array[String]) -> void:
	if typeof(value) != TYPE_STRING or not Color.html_is_valid(value):
		errors.append("%s: '%s' is not a valid colour" % [context, str(value)])


func _validate_phone_home(phone_home: Dictionary, errors: Array[String]) -> void:
	_require_keys(phone_home, ["wallpaper", "status", "widget"], "phone_home", errors)
	var wallpaper: String = phone_home.get("wallpaper", "")
	if wallpaper != "res://assets/phone/phone-wallpaper.jpg":
		errors.append("phone_home.wallpaper: must reference the approved assets/phone/phone-wallpaper.jpg")
	elif not FileAccess.file_exists(wallpaper):
		errors.append("phone_home.wallpaper: approved asset does not exist")
	var status: Dictionary = phone_home.get("status", {})
	_require_keys(status, ["blockTimes", "cellular", "wifi", "batteryGlyph", "batteryPercent"], "phone_home.status", errors)
	_require_exact_values(status, {"cellular": "▂▄▆█", "wifi": "⌁", "batteryGlyph": "▰", "batteryPercent": "87%"}, "phone_home.status", errors)
	# One representative clock time per time block, indexed by world.timeBlock.
	var block_times: Variant = status.get("blockTimes", [])
	if typeof(block_times) != TYPE_ARRAY or (block_times as Array).size() != 3:
		errors.append("phone_home.status.blockTimes: must be an array of 3 times, one per time block")
	else:
		for t in block_times:
			if typeof(t) != TYPE_STRING or String(t).is_empty():
				errors.append("phone_home.status.blockTimes: every entry must be a non-empty string")
	var widget: Dictionary = phone_home.get("widget", {})
	_require_keys(widget, ["dateFormat", "weather", "temperature", "location", "flavour"], "phone_home.widget", errors)
	_require_exact_values(widget, {"weather": "☁", "temperature": "12°C", "location": "London", "flavour": "Same city. Different rules."}, "phone_home.widget", errors)


const DAILY_BRIEF_TIERS := ["urgent", "story", "opportunity", "routine"]


func _validate_daily_brief(daily_brief: Dictionary, errors: Array[String]) -> void:
	_require_keys(daily_brief, ["rowCap", "billWindowDays", "tierOrder", "emptyState", "storyActions", "rows"], "daily_brief", errors)
	if typeof(daily_brief.get("rowCap")) not in [TYPE_INT, TYPE_FLOAT] or int(daily_brief.get("rowCap", 0)) < 1:
		errors.append("daily_brief.rowCap: must be a positive integer")
	if typeof(daily_brief.get("billWindowDays")) not in [TYPE_INT, TYPE_FLOAT] or int(daily_brief.get("billWindowDays", -1)) < 0:
		errors.append("daily_brief.billWindowDays: must be a non-negative integer")
	_require_keys(daily_brief, ["veinRiskBands", "veinCollapseNights"], "daily_brief", errors)
	if typeof(daily_brief.get("veinCollapseNights")) not in [TYPE_INT, TYPE_FLOAT] or int(daily_brief.get("veinCollapseNights", -1)) < 0:
		errors.append("daily_brief.veinCollapseNights: must be a non-negative integer")
	_require_keys(daily_brief, ["offerWindowDays", "demandThreshold"], "daily_brief", errors)
	if typeof(daily_brief.get("offerWindowDays")) not in [TYPE_INT, TYPE_FLOAT] or int(daily_brief.get("offerWindowDays", -1)) < 0:
		errors.append("daily_brief.offerWindowDays: must be a non-negative integer")
	if typeof(daily_brief.get("demandThreshold")) not in [TYPE_INT, TYPE_FLOAT] or float(daily_brief.get("demandThreshold", 0.0)) <= 0.0:
		errors.append("daily_brief.demandThreshold: must be a positive fraction")
	if typeof(daily_brief.get("veinRiskBands")) != TYPE_ARRAY:
		errors.append("daily_brief.veinRiskBands: must be an Array of band ids")
	if daily_brief.get("tierOrder") != DAILY_BRIEF_TIERS:
		errors.append("daily_brief.tierOrder: must be exactly %s" % [DAILY_BRIEF_TIERS])
	var tier_labels: Variant = daily_brief.get("tierLabels")
	if typeof(tier_labels) != TYPE_DICTIONARY or DAILY_BRIEF_TIERS.any(func(tier: String) -> bool: return typeof(tier_labels.get(tier)) != TYPE_STRING):
		errors.append("daily_brief.tierLabels: must map each of %s to a String" % [DAILY_BRIEF_TIERS])
	var rows: Variant = daily_brief.get("rows", {})
	if typeof(rows) != TYPE_DICTIONARY:
		errors.append("daily_brief.rows: must be a Dictionary")
		return
	for row_id in rows:
		var context := "daily_brief.rows.%s" % row_id
		var row: Variant = rows[row_id]
		_require_keys(row, ["tier", "kind", "label", "consequence", "actionLabel"], context, errors)
		if typeof(row) == TYPE_DICTIONARY and not DAILY_BRIEF_TIERS.has(row.get("tier")):
			errors.append("%s.tier: '%s' is not one of %s" % [context, row.get("tier"), DAILY_BRIEF_TIERS])


func _require_exact_values(actual: Dictionary, expected: Dictionary, context: String, errors: Array[String]) -> void:
	for key in expected:
		if actual.get(key) != expected[key]:
			errors.append("%s.%s: expected fixed presentation value '%s'" % [context, key, expected[key]])


# Public snapshot of every loaded table, keyed for validate_tables().
# Derived from MANIFEST (each field's key is its var name lowercased, or
# its "snapshot" override) so loading and snapshotting can't drift apart --
# PALETTE/EVENTS are the same bespoke exceptions added by hand.
func snapshot() -> Dictionary:
	var result: Dictionary = {}
	for group in MANIFEST:
		for field_entry in group["fields"]:
			var snapshot_key: String = field_entry.get("snapshot", String(field_entry["field"]).to_lower())
			result[snapshot_key] = get(field_entry["field"])
	result["palette"] = PALETTE
	result["events"] = EVENTS
	result["board_prose"] = BOARD_PROSE
	return result


# ── per-table checks ──────────────────────────────────────────────────

const CANONICAL_ORE_TYPES: Array[String] = ["time", "physics", "life", "fate", "emotion"]

# v1 launch set of four Movement archetypes (R§1.4); Dial.MOVEMENT_ARCHETYPES mirrors this.
const CANONICAL_MOVEMENT_ARCHETYPES: Array[String] = ["recharge", "capacitor", "impact", "spread"]


func _validate_ore_types(ore_types: Dictionary, errors: Array[String]) -> void:
	for key in CANONICAL_ORE_TYPES:
		if not ore_types.has(key):
			errors.append("ore_types: missing canonical type '%s'" % key)
	for key in ore_types.keys():
		if not CANONICAL_ORE_TYPES.has(key):
			errors.append("ore_types: unexpected type '%s' (old roster? not in R§1.1)" % key)
		_require_keys(ore_types[key], ["name", "symbol", "colour", "basePrice", "flavorText"], "ore_types.%s" % key, errors)


func _validate_vein_growth(vein_growth: Dictionary, xp_levels: Array, errors: Array[String]) -> void:
	_require_keys(vein_growth, [
		"neutral", "ceiling", "wildCeilingBonus", "bands", "yieldPerPoint", "hardPruneBonus",
		"pruneLightDepth", "pruneHardDepth", "cultivateGainMinOffset", "cultivateGainMaxOffset",
		"collapseChancePerDay", "seedGrowth", "rampantSeedDays", "selfSeedGrowth", "terroirYieldMult",
		"levelCapByTerroir", "driftRandomMin", "driftRandomMax",
		"dayOneFactionGrowth", "dayOneFactionTierBump", "dayOneFactionMaxLevelShare",
	], "vein_growth", errors)

	if xp_levels.size() != 6:
		errors.append("cultivatingXpLevels: expected 6 entries (index=level, 0..5), got %d" % xp_levels.size())

	if not vein_growth.has("bands"):
		return
	var bands: Array = vein_growth["bands"]
	var sorted_bands: Array = bands.duplicate()
	sorted_bands.sort_custom(func(a, b): return a["min"] < b["min"])

	if sorted_bands.is_empty():
		errors.append("vein_growth.bands: must not be empty")
		return
	if sorted_bands[0]["min"] != 0:
		errors.append("vein_growth.bands: must start at growth 0")

	for i in range(sorted_bands.size()):
		_require_keys(sorted_bands[i], ["id", "min", "max", "label"], "vein_growth.bands[%d]" % i, errors)
		if i > 0 and sorted_bands[i - 1]["max"] + 1 != sorted_bands[i]["min"]:
			errors.append("vein_growth.bands: gap or overlap between '%s' and '%s'" % [sorted_bands[i - 1].get("id"), sorted_bands[i].get("id")])

	if sorted_bands[-1]["max"] < 100:
		errors.append("vein_growth.bands: must cover through growth 100")


func _validate_recipes(recipes: Dictionary, ore_types: Dictionary, errors: Array[String]) -> void:
	for key in recipes.keys():
		var entry = recipes[key]
		_require_keys(entry, ["name", "symbol", "ingredients", "baseSuccess", "effectPower", "xpReward", "eventUsable", "description"], "recipes.%s" % key, errors)
		if entry.has("ingredients"):
			var ingredients: Dictionary = entry["ingredients"]
			if ingredients.is_empty():
				errors.append("recipes.%s: ingredients must have at least one entry" % key)
			for ingredient_key in ingredients.keys():
				if not ore_types.has(ingredient_key):
					errors.append("recipes.%s: ingredient '%s' is not a known ore type" % [key, ingredient_key])
		if entry.has("effectPower") and entry["effectPower"].size() != 6:
			errors.append("recipes.%s: effectPower must have 6 entries (index=skill 0..5)" % key)


# seedCost must cover every canonical ore type (R§1.4's mixed five-ore-type
# cost) -- a partial cost here would silently let seeding skip an ore type.
func _validate_dial(t: Dictionary, errors: Array[String]) -> void:
	var seed_cost: Dictionary = t.get("dial_seed_cost", {})
	var seed_base_success: float = t.get("dial_seed_base_success", 0.0)
	var base_max_charge: int = t.get("dial_base_max_charge", 0)
	var base_recharge_rate: float = t.get("dial_base_recharge_rate", 0.0)
	var recharge_combat_regen_turns: int = t.get("dial_recharge_combat_regen_turns", 0)
	var recharge_combat_regen_amount: int = t.get("dial_recharge_combat_regen_amount", 0)
	var movements: Dictionary = t.get("dial_movements", {})
	var attunement_bonus_by_tier: Array = t.get("dial_attunement_bonus_by_tier", [])
	var capacity_by_level: Array = t.get("dial_capacity_by_level", [])
	var xp_levels: Array = t.get("dial_xp_levels", [])
	var max_charge_bonus_by_level: Array = t.get("dial_max_charge_bonus_by_level", [])
	var recharge_rate_bonus_by_level: Array = t.get("dial_recharge_rate_bonus_by_level", [])

	for ore_key in CANONICAL_ORE_TYPES:
		if not seed_cost.has(ore_key):
			errors.append("dial.seedCost: missing canonical ore type '%s'" % ore_key)
	for ore_key in seed_cost.keys():
		if not CANONICAL_ORE_TYPES.has(ore_key):
			errors.append("dial.seedCost: unexpected ore type '%s'" % ore_key)
	if seed_base_success <= 0.0:
		errors.append("dial: seedBaseSuccess must be > 0")
	if base_max_charge <= 0:
		errors.append("dial: baseMaxCharge must be > 0")
	if base_recharge_rate <= 0.0:
		errors.append("dial: baseRechargeRate must be > 0")
	# Dial.combat_turn_tick()'s cadence/amount for tier-5 Recharge regen.
	if recharge_combat_regen_turns <= 0:
		errors.append("dial: rechargeCombatRegenEveryTurns must be > 0")
	if recharge_combat_regen_amount <= 0:
		errors.append("dial: rechargeCombatRegenAmount must be > 0")

	# Each archetype needs a tier-indexed bonus/downside array (mirrors
	# effectPower's array-of-arrays shape -- index 0 unused, tiers 1-5 real).
	for archetype in CANONICAL_MOVEMENT_ARCHETYPES:
		if not movements.has(archetype):
			errors.append("dial.movements: missing canonical archetype '%s'" % archetype)
			continue
		var entry: Dictionary = movements[archetype]
		_require_keys(entry, ["name", "symbol", "baseSuccess", "ingredientBase", "xpReward", "bonus", "downside", "windingCostPerCharge"], "dial.movements.%s" % archetype, errors)
		if entry.has("bonus") and entry["bonus"].size() != 6:
			errors.append("dial.movements.%s: bonus must have 6 entries (index=tier 0..5)" % archetype)
		if entry.has("downside") and entry["downside"].size() != 6:
			errors.append("dial.movements.%s: downside must have 6 entries (index=tier 0..5)" % archetype)
		if entry.has("windingCostPerCharge") and entry["windingCostPerCharge"].size() != 6:
			errors.append("dial.movements.%s: windingCostPerCharge must have 6 entries (index=tier 0..5)" % archetype)
	for key in movements.keys():
		if not CANONICAL_MOVEMENT_ARCHETYPES.has(key):
			errors.append("dial.movements: unexpected archetype '%s' (not in the PRD's v1 launch set)" % key)

	if attunement_bonus_by_tier.size() != 6:
		errors.append("dial.attunementBonusByTier: expected 6 entries (index=tier 0..5), got %d" % attunement_bonus_by_tier.size())

	if capacity_by_level.size() != 6:
		errors.append("dial.capacityByLevel: expected 6 entries (index=level 0..5), got %d" % capacity_by_level.size())

	# hq_dial.gd's flanking-socket layout hard-codes exactly 4 tile
	# positions with no bounds check of its own -- an edit exceeding 4
	# would silently crash that screen instead of failing loudly here.
	for level_value in capacity_by_level:
		if int(level_value) > 4:
			errors.append("dial.capacityByLevel: entry %s exceeds 4 -- hq_dial.gd's socket layout has only 4 fixed positions" % str(level_value))
			break

	if xp_levels.size() != 6:
		errors.append("dial.xpLevels: expected 6 entries (index=level 0..5), got %d" % xp_levels.size())
	if max_charge_bonus_by_level.size() != 6:
		errors.append("dial.maxChargeBonusByLevel: expected 6 entries (index=level 0..5), got %d" % max_charge_bonus_by_level.size())
	if recharge_rate_bonus_by_level.size() != 6:
		errors.append("dial.rechargeRateBonusByLevel: expected 6 entries (index=level 0..5), got %d" % recharge_rate_bonus_by_level.size())


func _validate_vein_security(security: Dictionary, errors: Array[String]) -> void:
	for key in ["none", "basic", "warded"]:
		if not security.has(key):
			errors.append("vein_security: missing tier '%s'" % key)
			continue
		_require_keys(security[key], ["label", "raidResist", "cost"], "vein_security.%s" % key, errors)


func _validate_vein_alarm(alarm: Dictionary, errors: Array[String]) -> void:
	if not alarm.has("alarm"):
		errors.append("vein_alarm: missing upgrade 'alarm'")
		return
	_require_keys(alarm["alarm"], ["id", "label", "cost", "description"], "vein_alarm.alarm", errors)


func _validate_sense(xp_levels: Array, errors: Array[String]) -> void:
	if xp_levels.size() != 11:
		errors.append("senseXpLevels: expected 11 entries (index=level, 0..10), got %d" % xp_levels.size())


func _validate_home(tier_order: Array, tiers: Dictionary, security: Dictionary, rooms: Dictionary, errors: Array[String]) -> void:
	if tier_order.size() != tiers.size():
		errors.append("home: tierOrder size (%d) does not match tiers size (%d)" % [tier_order.size(), tiers.size()])
	for id in tier_order:
		if not tiers.has(id):
			errors.append("home: tierOrder references unknown tier '%s'" % id)
	for key in tiers.keys():
		_require_keys(tiers[key], ["id", "name", "tier", "image", "buyPrice", "rentOnly", "dailyCost", "raidBaseChance", "maxRooms", "description"], "home.tiers.%s" % key, errors)
		# Harrow's listing photo: a res:// path, or "" for the placeholder.
		var image: Variant = tiers[key].get("image", "")
		if typeof(image) != TYPE_STRING or (image != "" and not String(image).begins_with("res://")):
			errors.append("home.tiers.%s: image must be \"\" or a res:// path" % key)

	for key in security.keys():
		var sec_entry: Dictionary = security[key]
		# The HQ guard is hired: no purchase price, only the wage (guardUpkeep).
		var required := ["id", "name", "raidReduction", "minTier", "description"] if key == "guard" else ["id", "name", "cost", "raidReduction", "minTier", "description"]
		_require_keys(sec_entry, required, "home.security.%s" % key, errors)
		if sec_entry.has("minTier") and not tiers.has(sec_entry["minTier"]):
			errors.append("home.security.%s: minTier '%s' is not a known home tier" % [key, sec_entry["minTier"]])

	for key in rooms.keys():
		var entry = rooms[key]
		_require_keys(entry, ["id", "name", "cost", "minTier", "bonus", "bonusValue", "description"], "home.rooms.%s" % key, errors)
		if entry.has("minTier") and not tiers.has(entry["minTier"]):
			errors.append("home.rooms.%s: minTier '%s' is not a known home tier" % [key, entry["minTier"]])


# ADR 0006: the bedsit is rent-only; every other tier has a positive buy price.
func _validate_home_bills(bills: Dictionary, tiers: Dictionary, errors: Array[String]) -> void:
	_require_keys(bills, ["interestRate", "interestThresholdWeeks", "downgradeThresholdWeeks"], "home.bills", errors)
	for key in bills.keys():
		var v = bills[key]
		if (typeof(v) != TYPE_INT and typeof(v) != TYPE_FLOAT) or v < 0:
			errors.append("home.bills.%s: expected a non-negative number" % key)
	if tiers.has("bedsit") and tiers["bedsit"].get("rentOnly", false) != true:
		errors.append("home.tiers.bedsit: must be rentOnly")
	for key in tiers.keys():
		var tier: Dictionary = tiers[key]
		if typeof(tier.get("rentOnly")) != TYPE_BOOL:
			errors.append("home.tiers.%s: rentOnly must be a bool" % key)
		elif not tier["rentOnly"] and not (float(tier.get("buyPrice", 0)) > 0.0):
			errors.append("home.tiers.%s: buyable tier needs a positive buyPrice" % key)
		elif not tier["rentOnly"] and not tier.has("ownedDailyCost"):
			errors.append("home.tiers.%s: buyable tier needs an ownedDailyCost" % key)


# The apparatus list (data/approaches.json): one entry per Lab apparatus.
func _validate_approaches(approaches: Dictionary, errors: Array[String]) -> void:
	for key in ["heat", "grinding", "compression", "distilling"]:
		if not approaches.has(key):
			errors.append("approaches: missing canonical approach '%s'" % key)
	for key in approaches.keys():
		_require_keys(approaches[key], ["name", "symbol"], "approaches.%s" % key, errors)


func _validate_factions(factions: Dictionary, errors: Array[String]) -> void:
	for key in ["collective", "firm", "guild", "network", "conclave"]:
		if not factions.has(key):
			errors.append("factions: missing faction '%s'" % key)
			continue
		_require_keys(factions[key], ["id", "name", "shortName", "tagline", "industries", "description", "colour", "joinRelation", "securityBias", "resourceLevel", "primaryOre", "secondaryOre", "claimWeights", "industryIncome", "trading", "muscleOdds", "reserveGuards", "warDoctrine"], "factions.%s" % key, errors)
		if factions[key].has("muscleOdds") and (typeof(factions[key]["muscleOdds"]) != TYPE_ARRAY or factions[key]["muscleOdds"].is_empty()):
			errors.append("factions.%s.muscleOdds: expected one odds entry per muscle level" % key)


# Every faction has a trade lane (Economy.get_faction_*), so every faction needs a row here.
func _validate_faction_trade(faction_trade: Dictionary, errors: Array[String]) -> void:
	for key in ["collective", "firm", "guild", "network", "conclave"]:
		if not faction_trade.has(key):
			errors.append("faction_trade: missing faction '%s'" % key)
			continue
		_require_keys(faction_trade[key], ["anchorRelation", "zeroRelation", "sellSpreadMax", "sellSpreadMin", "buySpreadMax", "buySpreadMin", "memberOnly", "unlockFlag", "applyDistrictPriceMod", "mugRisk"], "faction_trade.%s" % key, errors)


# Every faction has perks at each tier; each perk has a unique id and a global|turf scope.
func _validate_faction_perks(perks: Dictionary, errors: Array[String]) -> void:
	_require_keys(perks, ["friendlyAtOrAbove", "tierOrder", "tierLabels", "factions"], "faction_perks", errors)
	var seen := {}
	for key in ["collective", "firm", "guild", "network", "conclave"]:
		var entry: Variant = perks.get("factions", {}).get(key)
		if entry == null:
			errors.append("faction_perks: missing faction '%s'" % key)
			continue
		for tier in ["friendly", "partner", "sworn"]:
			var list: Variant = entry.get(tier)
			if typeof(list) != TYPE_ARRAY or list.is_empty():
				errors.append("faction_perks.%s: tier '%s' needs at least one perk" % [key, tier])
				continue
			for perk in list:
				var context := "faction_perks.%s.%s" % [key, tier]
				_require_keys(perk, ["id", "scope", "effect", "params", "label", "description"], context, errors)
				if not ["global", "turf"].has(perk.get("scope", "")):
					errors.append("%s: perk '%s' scope must be global|turf" % [context, perk.get("id", "?")])
				if seen.has(perk.get("id", "")):
					errors.append("%s: duplicate perk id '%s'" % [context, perk.get("id", "")])
				seen[perk.get("id", "")] = true


func _validate_faction_incidents(incidents: Dictionary, errors: Array[String]) -> void:
	_require_keys(incidents, ["queueCap", "entries"], "faction_incidents", errors)
	for id in incidents.get("entries", {}):
		var entry: Dictionary = incidents["entries"][id]
		_require_keys(entry, ["id", "trigger", "eventId", "cooldownDays", "conditions", "notice"], "faction_incidents.%s" % id, errors)
		if entry.get("id", "") != id:
			errors.append("faction_incidents.%s: id mismatch" % id)
		if not FactionIncidents.TRIGGER_IDS.has(String(entry.get("trigger", ""))):
			errors.append("faction_incidents.%s: unregistered trigger '%s'" % [id, entry.get("trigger", "")])
		if not EVENTS.has(String(entry.get("eventId", ""))):
			errors.append("faction_incidents.%s: unknown eventId '%s'" % [id, entry.get("eventId", "")])


func _validate_faction_harassment(harassment: Dictionary, errors: Array[String]) -> void:
	_require_keys(harassment, ["escalation", "repairCost", "kindLabels", "entries"], "faction_harassment", errors)
	for id in harassment.get("entries", {}):
		var entry: Dictionary = harassment["entries"][id]
		_require_keys(entry, ["id", "factionId", "eventId", "cost", "target", "requires", "notice"], "faction_harassment.%s" % id, errors)
		if entry.get("id", "") != id:
			errors.append("faction_harassment.%s: id mismatch" % id)
		if not ["vein", "player"].has(entry.get("target", "")):
			errors.append("faction_harassment.%s: target must be vein|player" % id)


const CANONICAL_DISTRICT_IDS: Array[String] = [
	"shoreditch", "city", "greenwich", "camden", "kingscross",
	"battersea", "hampstead", "whitechapel", "soho",
	"nottinghill", "kensington", "chelsea", "clapham",
]


# Every ore type and every priced consumable is a market good with a normal
# stock and civilian demand; independentsShare (items) and
# independentsOreSupplyMult (ore supply multiplier) are in [0, 2] on civilian demand
# (ore runs past 1: Independents are the main ore supplier); tierMix is one weight per
# tier summing to 1.
func _validate_market(market: Dictionary, ore_types: Dictionary, consumable_prices: Dictionary, errors: Array[String]) -> void:
	_require_keys(market, ["simStart", "priceMinMult", "priceMaxMult", "curveExponent", "smoothing", "historyDays", "priceLot", "oreConversionRate", "independentsShare", "independentsOreSupplyMult", "demandElasticity", "demandFloor", "demandCeiling", "supplyElasticity", "supplyCap", "tierMix", "goods"], "market", errors)
	if not ["day1", "bizA2"].has(market.get("simStart")):
		errors.append("market.simStart: expected 'day1' or 'bizA2', got '%s'" % str(market.get("simStart")))
	for lot_kind in ["ore", "consumable"]:
		if int(market.get("priceLot", {}).get(lot_kind, 0)) < 1:
			errors.append("market.priceLot.%s: expected a whole number >= 1" % lot_kind)
	for share_key in ["independentsShare", "independentsOreSupplyMult"]:
		var share: float = float(market.get(share_key, 0.0))
		if share < 0.0 or share > 2.0:
			errors.append("market.%s: expected 0..2, got %s" % [share_key, str(share)])
	var mix_total := 0.0
	for weight in market.get("tierMix", []):
		mix_total += float(weight)
	if market.get("tierMix", []).size() != 5 or absf(mix_total - 1.0) > 0.001:
		errors.append("market.tierMix: expected 5 weights summing to 1")
	_validate_outside_craft(market.get("outsideCraft", {}), errors)
	var goods: Dictionary = market.get("goods", {})
	var expected := { "ore": ore_types.keys(), "consumable": consumable_prices.keys() }
	for kind in expected:
		var table: Dictionary = goods.get(kind, {})
		for good_type in expected[kind]:
			if not table.has(good_type):
				errors.append("market.goods.%s: missing '%s'" % [kind, good_type])
				continue
			_require_keys(table[good_type], ["normalStock", "civilianDemand"], "market.goods.%s.%s" % [kind, good_type], errors)


# Outside-crafting knobs: trigger multiple of base price, grace days, a daily
# cap for every faction, the tier/skill penalty and the wallet floor.
func _validate_outside_craft(cfg: Dictionary, errors: Array[String]) -> void:
	_require_keys(cfg, ["triggerMult", "graceDays", "dailyCap", "tierPenalty", "walletFloor"], "market.outsideCraft", errors)
	if float(cfg.get("triggerMult", 0.0)) <= 1.0:
		errors.append("market.outsideCraft.triggerMult: expected > 1")
	if int(cfg.get("graceDays", 0)) < 1:
		errors.append("market.outsideCraft.graceDays: expected a whole number >= 1")
	if int(cfg.get("tierPenalty", -1)) < 0:
		errors.append("market.outsideCraft.tierPenalty: expected >= 0")
	if int(cfg.get("walletFloor", -1)) < 0:
		errors.append("market.outsideCraft.walletFloor: expected >= 0")
	var caps: Dictionary = cfg.get("dailyCap", {})
	for faction_id in FACTIONS:
		if int(caps.get(faction_id, 0)) < 1:
			errors.append("market.outsideCraft.dailyCap.%s: expected a whole number >= 1" % faction_id)


func _validate_districts(districts: Dictionary, ore_types: Dictionary, errors: Array[String]) -> void:
	for key in CANONICAL_DISTRICT_IDS:
		if not districts.has(key):
			errors.append("districts: missing canonical district '%s'" % key)
			continue
		var entry = districts[key]
		_require_keys(entry, ["id", "name", "oreBias", "siteQualityMod", "dangerMod", "priceMod", "siteCap", "special", "factionPresence", "blurb"], "districts.%s" % key, errors)
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		if entry.get("id") != key:
			errors.append("districts.%s: id field '%s' does not match key" % [key, entry.get("id")])
		var ore_bias = entry.get("oreBias", {})
		if typeof(ore_bias) == TYPE_DICTIONARY:
			for ore_key in ore_bias.keys():
				if not ore_types.is_empty() and not ore_types.has(ore_key):
					errors.append("districts.%s.oreBias: '%s' is not a known ore type" % [key, ore_key])
	for key in districts.keys():
		if not CANONICAL_DISTRICT_IDS.has(key):
			errors.append("districts: unexpected district '%s' (not in M1-LONDON.md D1)" % key)


# data/map_layout.json (docs/M1.5-NETWORK-MAP.md). Cross-references
# districts' siteCap to enforce >= siteCap*2 stopSlots per district: a
# saturated site's two veins can diverge independently (sold/raided/
# collapsed one at a time), so siteCap*2 is the margin that always covers
# any subset of claimed sites being mid-divergence at once.
func _validate_map_layout(layout: Dictionary, districts: Dictionary, errors: Array[String]) -> void:
	_require_keys(layout, ["mapSize", "districts", "riverPath", "homeAnchor"], "map_layout", errors)

	var map_size = layout.get("mapSize")
	if typeof(map_size) != TYPE_ARRAY or map_size.size() != 2:
		errors.append("map_layout.mapSize: expected [x, y], got %s" % str(map_size))

	var home_anchor = layout.get("homeAnchor")
	if typeof(home_anchor) != TYPE_ARRAY or home_anchor.size() != 2:
		errors.append("map_layout.homeAnchor: expected [x, y], got %s" % str(home_anchor))

	var river_path = layout.get("riverPath")
	if typeof(river_path) != TYPE_ARRAY or river_path.size() < 2:
		errors.append("map_layout.riverPath: expected an array of >= 2 [x, y] points")

	var layout_districts = layout.get("districts", {})
	if typeof(layout_districts) != TYPE_DICTIONARY:
		return

	for key in CANONICAL_DISTRICT_IDS:
		if not layout_districts.has(key):
			errors.append("map_layout.districts: missing canonical district '%s'" % key)
			continue
		var entry = layout_districts[key]
		_require_keys(entry, ["anchor", "labelAnchor", "zonePolygon", "stopSlots"], "map_layout.districts.%s" % key, errors)
		if typeof(entry) != TYPE_DICTIONARY:
			continue

		var anchor = entry.get("anchor")
		if typeof(anchor) != TYPE_ARRAY or anchor.size() != 2:
			errors.append("map_layout.districts.%s.anchor: expected [x, y]" % key)
		var label_anchor = entry.get("labelAnchor")
		if typeof(label_anchor) != TYPE_ARRAY or label_anchor.size() != 2:
			errors.append("map_layout.districts.%s.labelAnchor: expected [x, y]" % key)
		var zone_polygon = entry.get("zonePolygon")
		if typeof(zone_polygon) != TYPE_ARRAY or zone_polygon.size() < 3:
			errors.append("map_layout.districts.%s.zonePolygon: expected an array of >= 3 [x, y] points" % key)

		var stop_slots = entry.get("stopSlots")
		if typeof(stop_slots) != TYPE_ARRAY:
			errors.append("map_layout.districts.%s.stopSlots: expected an array of [x, y] points" % key)
			continue
		if not districts.is_empty() and districts.has(key):
			var site_cap: int = districts[key].get("siteCap", 0)
			if stop_slots.size() < site_cap * 2:
				errors.append("map_layout.districts.%s.stopSlots: needs >= siteCap*2 (%d) slots, got %d" % [key, site_cap * 2, stop_slots.size()])

	for key in layout_districts.keys():
		if not CANONICAL_DISTRICT_IDS.has(key):
			errors.append("map_layout.districts: unexpected district '%s' (not in M1-LONDON.md D1)" % key)


const CANONICAL_SITE_TIERS: Array[String] = ["barren", "poor", "fair", "rich", "saturated"]
const CANONICAL_SITE_BONUSES: Array[String] = ["vigour", "wildCeiling", "yield"]


func _validate_sites(t: Dictionary, errors: Array[String]) -> void:
	var tier_order: Array = t.get("site_tier_order", [])
	var tier_weights: Dictionary = t.get("site_tier_weights", {})
	var at_cap_tier_weights: Dictionary = t.get("site_at_cap_tier_weights", {})
	var prospect_xp: Dictionary = t.get("site_prospect_xp", {})
	var seed_tier_mod: Dictionary = t.get("site_seed_tier_mod", {})
	var discovery_bonus_pool: Array = t.get("site_discovery_bonus_pool", [])

	if tier_order != CANONICAL_SITE_TIERS:
		errors.append("sites: tierOrder must be exactly %s, got %s" % [CANONICAL_SITE_TIERS, tier_order])
	for tier in CANONICAL_SITE_TIERS:
		if not tier_weights.has(tier):
			errors.append("sites: tierWeights missing tier '%s'" % tier)
		if not at_cap_tier_weights.has(tier):
			errors.append("sites: atCapTierWeights missing tier '%s'" % tier)
		if not prospect_xp.has(tier):
			errors.append("sites: prospectXp missing tier '%s'" % tier)
	for tier in ["poor", "fair", "rich", "saturated"]:
		if not seed_tier_mod.has(tier):
			errors.append("sites: seedTierMod missing tier '%s'" % tier)
	if seed_tier_mod.has("barren"):
		errors.append("sites: seedTierMod must not include 'barren' — barren sites can't be seeded")
	for bonus in CANONICAL_SITE_BONUSES:
		if not discovery_bonus_pool.has(bonus):
			errors.append("sites: discoveryBonusPool missing bonus '%s'" % bonus)


func _validate_barometer(states: Dictionary, actions: Array, faction_prefs: Dictionary, factions: Dictionary, recipes: Dictionary, errors: Array[String]) -> void:
	for section in ["economic", "social", "political"]:
		if not states.has(section):
			errors.append("barometer: missing section '%s'" % section)
			continue
		for state_id in states[section].keys():
			var state_entry = states[section][state_id]
			_require_keys(state_entry, ["id", "label", "description", "effects", "headlines"], "barometer.%s.%s" % [section, state_id], errors)
			if typeof(state_entry) == TYPE_DICTIONARY and state_entry.has("headlines") and state_entry["headlines"].size() < 2:
				errors.append("barometer.%s.%s: headlines needs at least 2 variants (D4.5), got %d" % [section, state_id, state_entry["headlines"].size()])
			if typeof(state_entry) == TYPE_DICTIONARY and typeof(state_entry.get("effects")) == TYPE_DICTIONARY:
				for recipe_key in state_entry["effects"].get("itemDemand", {}).keys():
					if not recipes.is_empty() and not recipes.has(recipe_key):
						errors.append("barometer.%s.%s: itemDemand key '%s' is not a recipe" % [section, state_id, recipe_key])

	for action in actions:
		_require_keys(action, ["id", "label", "section", "cost", "requireFaction", "description"], "barometer.actions.%s" % action.get("id", "?"), errors)
		if action.has("section") and not states.has(action["section"]):
			errors.append("barometer.actions.%s: section '%s' is not a known barometer section" % [action.get("id", "?"), action["section"]])
		var require_faction = action.get("requireFaction")
		if require_faction != null and not factions.is_empty() and not factions.has(require_faction):
			errors.append("barometer.actions.%s: requireFaction '%s' is not a known faction" % [action.get("id", "?"), require_faction])

	for faction_id in faction_prefs.keys():
		if not factions.is_empty() and not factions.has(faction_id):
			errors.append("barometer.factionPrefs: '%s' is not a known faction" % faction_id)
		for pref in faction_prefs[faction_id]:
			_require_keys(pref, ["section", "state", "direction", "strength"], "barometer.factionPrefs.%s" % faction_id, errors)
			if pref.has("section") and pref.has("state"):
				if not states.has(pref["section"]):
					errors.append("barometer.factionPrefs.%s: section '%s' is not a known barometer section" % [faction_id, pref["section"]])
				elif not states[pref["section"]].has(pref["state"]):
					errors.append("barometer.factionPrefs.%s: state '%s' does not exist in section '%s'" % [faction_id, pref["state"], pref["section"]])


func _validate_enemies(t: Dictionary, errors: Array[String]) -> void:
	var raid_guards: Dictionary = t.get("enemy_raid_guards", {})
	var home_raid_raider: Dictionary = t.get("enemy_home_raid_raider", {})
	var combat_xp_levels: Array = t.get("combat_xp_levels", [])
	var combat_attack_bonus_by_level: Array = t.get("combat_attack_bonus_by_level", [])
	var combat_speed_by_level: Array = t.get("combat_speed_by_level", [])
	var combat_hp_bonus_by_level: Array = t.get("combat_hp_bonus_by_level", [])

	var archetypes: Dictionary = t.get("combat_rounds", {}).get("archetypes", {})
	for key in raid_guards.keys():
		_require_keys(raid_guards[key], ["name", "hpBase", "attackMin", "attackMax", "speed", "archetype"], "enemies.raidGuards.%s" % key, errors)
		_validate_enemy_archetype(raid_guards[key], archetypes, "enemies.raidGuards.%s" % key, errors)
	_require_keys(home_raid_raider, ["name", "hp", "attackMin", "attackMax", "speed", "archetype"], "enemies.homeRaidRaider", errors)
	_validate_enemy_archetype(home_raid_raider, archetypes, "enemies.homeRaidRaider", errors)
	_validate_enemy_levels(t.get("enemy_levels", {}), int(t.get("combat_rounds", {}).get("levelMax", 0)), errors)
	var squads: Dictionary = t.get("enemy_faction_squads", {})
	for faction_id in FACTIONS:
		if not squads.has(faction_id) or squads[faction_id].is_empty():
			errors.append("enemies.factionSquads.%s: no squads authored" % faction_id)
			continue
		for squad in squads[faction_id]:
			if float(squad.get("weight", 0)) <= 0.0 or squad.get("enemies", []).is_empty():
				errors.append("enemies.factionSquads.%s: squad needs weight > 0 and enemies" % faction_id)
				continue
			for key in squad["enemies"]:
				if not raid_guards.has(key):
					errors.append("enemies.factionSquads.%s: unknown template '%s'" % [faction_id, key])

	# Same "6 entries, index=level 0..5" shape every skill ladder enforces.
	if combat_xp_levels.size() != 6:
		errors.append("enemies.combatXpLevels: expected 6 entries (index=level, 0..5), got %d" % combat_xp_levels.size())
	if combat_attack_bonus_by_level.size() != 6:
		errors.append("enemies.combatAttackBonusByLevel: expected 6 entries (index=level, 0..5), got %d" % combat_attack_bonus_by_level.size())
	if combat_speed_by_level.size() != 6:
		errors.append("enemies.combatSpeedByLevel: expected 6 entries (index=level, 0..5), got %d" % combat_speed_by_level.size())
	if combat_hp_bonus_by_level.size() != 6:
		errors.append("enemies.combatHpBonusByLevel: expected 6 entries (index=level, 0..5), got %d" % combat_hp_bonus_by_level.size())


func _validate_enemy_archetype(template: Dictionary, archetypes: Dictionary, path: String, errors: Array[String]) -> void:
	if template.has("archetype") and not archetypes.has(template["archetype"]):
		errors.append("%s.archetype: unknown combat_rounds archetype '%s'" % [path, template["archetype"]])


# R§3.7b table 2: every level is an int 1..levelMax; veinMagnitude rows run
# from magnitude 1 in strictly ascending magnitude; ambushTurf covers every
# Turf tier.
func _validate_enemy_levels(levels: Dictionary, level_max: int, errors: Array[String]) -> void:
	var checks: Array = []
	for key in ["mugging", "hardMugging", "homeRaid", "homeAlarmDefend"]:
		checks.append(["enemies.enemyLevels.%s" % key, levels.get(key)])
	var rows = levels.get("veinMagnitude", [])
	if typeof(rows) != TYPE_ARRAY or rows.is_empty():
		errors.append("enemies.enemyLevels.veinMagnitude: must be a non-empty array")
		rows = []
	var last_magnitude := 0
	for i in range(rows.size()):
		var row = rows[i]
		var path := "enemies.enemyLevels.veinMagnitude[%d]" % i
		if typeof(row) != TYPE_DICTIONARY or typeof(row.get("magnitude")) != TYPE_INT:
			errors.append("%s: needs an int magnitude and level" % path)
			continue
		var magnitude := int(row["magnitude"])
		if (i == 0 and magnitude != 1) or (i > 0 and magnitude <= last_magnitude):
			errors.append("%s.magnitude: must start at 1 and strictly ascend" % path)
		last_magnitude = magnitude
		checks.append(["%s.level" % path, row.get("level")])
	var turf = levels.get("ambushTurf", {})
	for tier in [Turf.TIER_NONE, Turf.TIER_FOOTHOLD, Turf.TIER_CONTROL]:
		checks.append(["enemies.enemyLevels.ambushTurf.%s" % tier, turf.get(tier) if typeof(turf) == TYPE_DICTIONARY else null])
	for entry in checks:
		if typeof(entry[1]) != TYPE_INT or int(entry[1]) < 1 or int(entry[1]) > level_max:
			errors.append("%s: must be an int 1..%d" % [entry[0], level_max])


# Moves name a known guard effect, target type and effect; curves cover
# levels 0..levelMax; every archetype pattern names real moves; every item
# is a recipe with an effectPower curve and a known target type and effect;
# every archetype names a combat_visuals sprite template.
func _validate_combat_rounds(cp: Dictionary, skill_curve: Array, recipes: Dictionary, templates: Dictionary, errors: Array[String]) -> void:
	_require_keys(cp, ["chipMultiplier", "actionsPerRound", "critChance", "levelMax", "allyHealBelow", "allyCrowdEnemies", "allyChipStrikeChance", "moveXp", "moveLevelRoll", "moveLevelEffects", "moveBook", "fog","playerBase", "allyBase", "moves", "items", "archetypes", "anger", "statusTurns", "statusBadges", "beatLines", "tooltips", "coach"], "combat_rounds", errors)
	for hint_id in cp.get("coach", {}).get("hints", {}).keys():
		if not cp.get("moves", {}).has(hint_id) and not cp.get("items", {}).has(hint_id) and hint_id != "rewind":
			errors.append("combat_rounds.coach.hints.%s: not a move or item" % hint_id)
	for tip_id in cp.get("tooltips", {}).keys():
		if str(cp["tooltips"][tip_id]).strip_edges() == "":
			errors.append("combat_rounds.tooltips.%s: must not be empty" % tip_id)
	var heal_below := float(cp.get("allyHealBelow", 0.0))
	if heal_below <= 0.0 or heal_below > 1.0:
		errors.append("combat_rounds.allyHealBelow: must be in (0, 1]")
	if int(cp.get("allyCrowdEnemies", 0)) < 1:
		errors.append("combat_rounds.allyCrowdEnemies: must be at least 1")
	var chip_chance := float(cp.get("allyChipStrikeChance", -1.0))
	if chip_chance < 0.0 or chip_chance > 1.0:
		errors.append("combat_rounds.allyChipStrikeChance: must be in [0, 1]")
	var guard_below := float(cp.get("allyGuardBelow", -1.0))
	if guard_below < 0.0 or guard_below > 1.0:
		errors.append("combat_rounds.allyGuardBelow: must be in [0, 1]")
	var level_max := int(cp.get("levelMax", 0))
	if level_max < 1 or level_max >= skill_curve.size():
		errors.append("combat_rounds.levelMax: must be 1..%d (the Combat Skill curves' top level)" % (skill_curve.size() - 1))
	var chip := float(cp.get("chipMultiplier", 0.0))
	if chip <= 0.0 or chip > 1.0:
		errors.append("combat_rounds.chipMultiplier: must be in (0, 1]")
	var actions: Array = cp.get("actionsPerRound", [])
	var crit: Array = cp.get("critChance", [])
	if actions.size() != level_max + 1:
		errors.append("combat_rounds.actionsPerRound: expected %d entries (index=level 0..%d)" % [level_max + 1, level_max])
	if crit.size() != level_max + 1:
		errors.append("combat_rounds.critChance: expected %d entries (index=level 0..%d)" % [level_max + 1, level_max])
	for level in range(1, mini(actions.size(), level_max + 1)):
		if int(actions[level]) < 1:
			errors.append("combat_rounds.actionsPerRound[%d]: must be at least 1" % level)
	for level in range(crit.size()):
		if float(crit[level]) < 0.0 or float(crit[level]) > 1.0:
			errors.append("combat_rounds.critChance[%d]: must be in [0, 1]" % level)
	_validate_combat_rounds_fog(cp.get("fog", {}), level_max, errors)
	_validate_combat_rounds_move_levels(cp, level_max, errors)
	_validate_combat_rounds_level_effects(cp.get("moveLevelEffects", {}), level_max, errors)
	_validate_combat_rounds_move_book(cp.get("moveBook", {}), cp.get("moveLevelEffects", {}), cp.get("moveXp", {}), level_max, errors)
	_require_keys(cp.get("playerBase", {}), ["name"], "combat_rounds.playerBase", errors)
	_validate_combat_rounds_stats(cp.get("allyBase", {}), "combat_rounds.allyBase", errors)

	var moves: Dictionary = cp.get("moves", {})
	if moves.is_empty():
		errors.append("combat_rounds.moves: must not be empty")
	for move_id in CombatRounds.ALLY_AI_MOVES:
		if not moves.has(move_id):
			errors.append("combat_rounds.moves: missing '%s' (the ally AI plans with it)" % move_id)
	for move_id in moves.keys():
		var move: Dictionary = moves[move_id]
		var path := "combat_rounds.moves.%s" % move_id
		_require_keys(move, ["id", "name", "cost", "actorGuard", "target", "effect", "params", "condition", "level"], path, errors)
		if str(move.get("id", "")) != move_id:
			errors.append("%s.id: must match its key" % path)
		if int(move.get("cost", 0)) < 1:
			errors.append("%s.cost: must be at least 1" % path)
		if not CombatRounds.GUARD_EFFECTS.has(move.get("actorGuard", "")):
			errors.append("%s.actorGuard: unknown guard effect '%s'" % [path, move.get("actorGuard", "")])
		if not CombatRounds.TARGET_TYPES.has(move.get("target", "")):
			errors.append("%s.target: unknown target type '%s'" % [path, move.get("target", "")])
		var effect: String = str(move.get("effect", ""))
		if not CombatRounds.EFFECTS.has(effect):
			errors.append("%s.effect: unknown effect '%s'" % [path, effect])
		var condition = move.get("condition")
		if condition != null and not CombatRounds.CONDITIONS.has(condition):
			errors.append("%s.condition: unknown condition '%s'" % [path, condition])
		if typeof(move.get("params")) != TYPE_DICTIONARY:
			errors.append("%s.params: must be a Dictionary" % path)
			continue
		var params: Dictionary = move["params"]
		match effect:
			CombatRounds.EFFECT_STUN:
				if int(params.get("actions", 0)) < 1:
					errors.append("%s.params.actions: must be at least 1" % path)

	var archetypes: Dictionary = cp.get("archetypes", {})
	if archetypes.is_empty():
		errors.append("combat_rounds.archetypes: must not be empty")
	for archetype_id in archetypes.keys():
		var archetype: Dictionary = archetypes[archetype_id]
		var path := "combat_rounds.archetypes.%s" % archetype_id
		_validate_combat_rounds_stats(archetype, path, errors)
		if not templates.has(archetype.get("template", "")):
			errors.append("%s.template: unknown template '%s'" % [path, archetype.get("template", "")])
		var patterns: Array = archetype.get("patterns", [])
		if patterns.is_empty():
			errors.append("%s.patterns: must not be empty" % path)
		for i in range(patterns.size()):
			var pattern: Dictionary = patterns[i]
			var pattern_moves: Array = pattern.get("moves", [])
			if float(pattern.get("weight", 0)) <= 0.0 or pattern_moves.is_empty():
				errors.append("%s.patterns[%d]: needs weight > 0 and moves" % [path, i])
			for move_id in pattern_moves:
				if not moves.has(move_id):
					errors.append("%s.patterns[%d]: unknown move '%s'" % [path, i, move_id])
				elif int(moves[move_id].get("cost", 1)) != 1:
					errors.append("%s.patterns[%d]: '%s' costs more than one action; enemy patterns take 1-action moves only" % [path, i, move_id])

	var items: Dictionary = cp.get("items", {})
	for item_id in items.keys():
		var item: Dictionary = items[item_id]
		var path := "combat_rounds.items.%s" % item_id
		_require_keys(item, ["target", "effect", "params"], path, errors)
		if not recipes.has(item_id) or recipes[item_id].get("effectPower", []).size() < 2:
			errors.append("%s: needs a recipe with an effectPower curve" % path)
		if not CombatRounds.ITEM_TARGET_TYPES.has(item.get("target", "")):
			errors.append("%s.target: unknown target type '%s'" % [path, item.get("target", "")])
		if not CombatRounds.ITEM_EFFECTS.has(item.get("effect", "")):
			errors.append("%s.effect: unknown effect '%s'" % [path, item.get("effect", "")])
		if item.get("effect", "") == CombatRounds.ITEM_BLACK_HOLE:
			var params: Dictionary = item.get("params", {})
			if int(params.get("actionsBase", -1)) < 0 or int(params.get("powerPerAction", 0)) < 1:
				errors.append("%s.params: needs actionsBase >= 0 and powerPerAction >= 1" % path)
		if item.get("effect", "") == CombatRounds.ITEM_POWDER:
			var params: Dictionary = item.get("params", {})
			if int(params.get("rounds", 0)) < 1 or int(params.get("longRounds", 0)) < 1 or int(params.get("longPowerMin", 0)) < 1:
				errors.append("%s.params: needs rounds, longRounds and longPowerMin >= 1" % path)
		if item.get("effect", "") == CombatRounds.ITEM_BLAST:
			var flee_chance := float(item.get("params", {}).get("fleeChance", -1.0))
			if flee_chance < 0.0 or flee_chance > 1.0:
				errors.append("%s.params.fleeChance: must be in [0, 1]" % path)
		if item.get("effect", "") == CombatRounds.ITEM_LADY:
			var crit_chance := float(item.get("params", {}).get("critChance", -1.0))
			if crit_chance < 0.0 or crit_chance > 1.0:
				errors.append("%s.params.critChance: must be in [0, 1]" % path)

		if item.get("effect", "") == CombatRounds.ITEM_BLAST:
			var params: Dictionary = item.get("params", {})
			var disarm_chance := float(params.get("disarmChance", -1.0))
			if disarm_chance < 0.0 or disarm_chance > 1.0 or int(params.get("disarmLockRounds", -1)) < 0:
				errors.append("%s.params: needs disarmChance in [0, 1] and disarmLockRounds >= 0" % path)
		if item.get("effect", "") == CombatRounds.ITEM_PANIC:
			var bolt_chance := float(item.get("params", {}).get("boltChance", -1.0))
			if bolt_chance < 0.0 or bolt_chance > 1.0:
				errors.append("%s.params.boltChance: must be in [0, 1]" % path)

	var anger: Dictionary = cp.get("anger", {})
	if int(anger.get("phaseActions", 0)) < 1 or int(anger.get("pctPerTier", -1)) < 0:
		errors.append("combat_rounds.anger: needs phaseActions >= 1 and pctPerTier >= 0")
	for status in [CombatRounds.STATUS_PANIC, CombatRounds.STATUS_RAPTURE]:
		var turn: Dictionary = cp.get("statusTurns", {}).get(status, {})
		_require_keys(turn, ["name", "actorGuard"], "combat_rounds.statusTurns.%s" % status, errors)
		if not CombatRounds.GUARD_EFFECTS.has(turn.get("actorGuard", "")):
			errors.append("combat_rounds.statusTurns.%s.actorGuard: unknown guard effect" % status)
	_require_keys(cp.get("statusBadges", {}), ["panic", "rapture", "anger", "fury", "disarmed"], "combat_rounds.statusBadges", errors)
	_require_keys(cp.get("statusPeek", {}), ["stunned", "feinted", "feintBonus", "powdered", "sight", "sightFight", "lady", "ladyFight", "panic", "rapture", "angerHot", "angerCold", "disarmed", "disarmedLocked", "legIt"], "combat_rounds.statusPeek", errors)
	_require_keys(cp.get("beatLines", {}), ["guard", "hit", "chip", "crit", "ko", "feint", "stun", "stunThrough", "block", "fizzle", "lost", "fled", "fleeFailed", "absorb", "frozen", "timePearl", "blackHole", "pull", "blast", "shield", "healSelf", "heal", "powder", "sight", "lady", "panic", "rapture", "anger", "fury", "bolt", "cower", "enraptured", "calm", "wormhole", "disarm", "shieldOther", "sightGiven", "failsafe", "autoguard", "retaliate"], "combat_rounds.beatLines", errors)


# The fog-of-war unread-chance curve (CombatRounds.unread_chance()).
# moveXp: known, distinct levelled moves, positive resolved/fizzled XP and a levels ladder (index = level
# 0..levelMax) rising from 0 at level 1; moveLevelRoll: rows of a non-negative
# `below` and a positive weight.
func _validate_combat_rounds_move_levels(cp: Dictionary, level_max: int, errors: Array[String]) -> void:
	var xp: Dictionary = cp.get("moveXp", {})
	_require_keys(xp, ["moves", "resolved", "fizzled", "levels"], "combat_rounds.moveXp", errors)
	var levelled: Array = xp.get("moves", [])
	if levelled.is_empty():
		errors.append("combat_rounds.moveXp.moves: must not be empty")
	for move_id in levelled:
		if not cp.get("moves", {}).has(move_id):
			errors.append("combat_rounds.moveXp.moves: unknown move '%s'" % move_id)
		elif levelled.count(move_id) > 1:
			errors.append("combat_rounds.moveXp.moves: '%s' listed twice" % move_id)
	for key in ["resolved", "fizzled"]:
		if int(xp.get(key, 0)) < 1:
			errors.append("combat_rounds.moveXp.%s: must be at least 1" % key)
	var levels: Array = xp.get("levels", [])
	if levels.size() != level_max + 1:
		errors.append("combat_rounds.moveXp.levels: expected %d entries (index=level 0..%d)" % [level_max + 1, level_max])
	elif level_max >= 1 and int(levels[1]) != 0:
		errors.append("combat_rounds.moveXp.levels[1]: must be 0")
	for level in range(2, levels.size()):
		if int(levels[level]) <= int(levels[level - 1]):
			errors.append("combat_rounds.moveXp.levels[%d]: must rise above the level before" % level)
	var rows: Array = cp.get("moveLevelRoll", [])
	if rows.is_empty():
		errors.append("combat_rounds.moveLevelRoll: must not be empty")
	for i in range(rows.size()):
		var path := "combat_rounds.moveLevelRoll[%d]" % i
		_require_keys(rows[i], ["below", "weight"], path, errors)
		if int(rows[i].get("below", -1)) < 0:
			errors.append("%s.below: must be at least 0" % path)
		if int(rows[i].get("weight", 0)) < 1:
			errors.append("%s.weight: must be at least 1" % path)


# moveLevelEffects: each levelled move's per-level arrays (index = level 0..levelMax) in
# range, and its unlock levels within 1..levelMax.
func _validate_combat_rounds_level_effects(fx: Dictionary, level_max: int, errors: Array[String]) -> void:
	var spec := {
		"strike": ["damageBonus", "critBonus", "critLevel", "chipMultiplier", "chipLevel"],
		"guard": ["chipMultiplier", "blockChance", "blockLevel", "firstHitLevel"],
		"stun": ["guardedChance", "multiActionLevel", "multiActions", "openLevel", "openActions"],
		"legIt": ["chance", "keepActionsLevel", "guardedOnFailLevel"],
	}
	for move_id in spec:
		var row: Dictionary = fx.get(move_id, {})
		var path := "combat_rounds.moveLevelEffects.%s" % move_id
		_require_keys(row, spec[move_id], path, errors)
		for key in row:
			var value = row[key]
			if value is Array:
				if value.size() != level_max + 1:
					errors.append("%s.%s: expected %d entries (index=level 0..%d)" % [path, key, level_max + 1, level_max])
				for i in range(1, value.size()):
					if float(value[i]) < 0.0 or (key != "damageBonus" and float(value[i]) > 1.0):
						errors.append("%s.%s[%d]: out of range" % [path, key, i])
			elif key.ends_with("Level") and (int(value) < 1 or int(value) > level_max):
				errors.append("%s.%s: must be 1..%d" % [path, key, level_max])
			elif key.ends_with("Chance") or key.ends_with("Bonus") or key == "chipMultiplier":
				if float(value) < 0.0 or float(value) > 1.0:
					errors.append("%s.%s: must be in [0, 1]" % [path, key])
	for key in ["openActions", "multiActions"]:
		if int(fx.get("stun", {}).get(key, 0)) < 1:
			errors.append("combat_rounds.moveLevelEffects.stun.%s: must be at least 1" % key)


# moveBook: the display strings; every levelled move has a stat label, a track reading a
# moveLevelEffects per-level array, and two unlock cards ascending within 1..levelMax.
func _validate_combat_rounds_move_book(book: Dictionary, fx: Dictionary, move_xp: Dictionary, level_max: int, errors: Array[String]) -> void:
	_require_keys(book, ["badge", "badgeMax", "teaser", "teaserDone", "tagEarned", "tagNext", "tagLocked", "xpLine", "xpLineMax", "moves"], "combat_rounds.moveBook", errors)
	for move_id in move_xp.get("moves", []):
		var path := "combat_rounds.moveBook.moves.%s" % move_id
		var spec: Dictionary = book.get("moves", {}).get(move_id, {})
		_require_keys(spec, ["stat", "track", "unlocks"], path, errors)
		var track: Dictionary = spec.get("track", {})
		_require_keys(track, ["key", "scale", "format"], path + ".track", errors)
		var series: Variant = fx.get(move_id, {}).get(track.get("key", ""), null)
		if not series is Array or series.size() != level_max + 1:
			errors.append("%s.track.key: must name a moveLevelEffects.%s per-level array" % [path, move_id])
		var unlocks: Array = spec.get("unlocks", [])
		if unlocks.size() != 2:
			errors.append("%s.unlocks: expected 2 cards" % path)
		var last := 0
		for u in unlocks:
			_require_keys(u, ["what", "how"], path + ".unlocks", errors)
			var level := int(u["level"]) if u.has("level") else int(fx.get(move_id, {}).get(u.get("levelKey", ""), 0))
			if level < 2 or level > level_max or level <= last:
				errors.append("%s.unlocks: levels must ascend within 2..%d" % [path, level_max])
			last = level
		var words: Array = spec.get("wordRow", {}).get("words", [])
		if spec.has("wordRow") and words.size() != level_max:
			errors.append("%s.wordRow.words: expected %d entries" % [path, level_max])


func _validate_combat_rounds_fog(fog: Dictionary, level_max: int, errors: Array[String]) -> void:
	_require_keys(fog, ["unreadChance", "perLevelAbove", "perLevelBelow", "positionMultiplier"], "combat_rounds.fog", errors)
	var curve: Array = fog.get("unreadChance", [])
	if curve.size() != level_max + 1:
		errors.append("combat_rounds.fog.unreadChance: expected %d entries (index=level 0..%d)" % [level_max + 1, level_max])
	for level in range(curve.size()):
		if float(curve[level]) < 0.0 or float(curve[level]) > 1.0:
			errors.append("combat_rounds.fog.unreadChance[%d]: must be in [0, 1]" % level)
	for key in ["perLevelAbove", "perLevelBelow"]:
		if float(fog.get(key, -1.0)) < 0.0:
			errors.append("combat_rounds.fog.%s: must be at least 0" % key)
	var multipliers: Array = fog.get("positionMultiplier", [])
	if multipliers.is_empty():
		errors.append("combat_rounds.fog.positionMultiplier: must not be empty")
	for i in range(multipliers.size()):
		if float(multipliers[i]) < 0.0:
			errors.append("combat_rounds.fog.positionMultiplier[%d]: must be at least 0" % i)


func _validate_combat_rounds_stats(entry: Dictionary, path: String, errors: Array[String]) -> void:
	_require_keys(entry, ["name", "hpBase", "attackMin", "attackMax"], path, errors)
	if int(entry.get("hpBase", 0)) < 1:
		errors.append("%s.hpBase: must be at least 1" % path)
	if int(entry.get("attackMin", 0)) > int(entry.get("attackMax", 0)):
		errors.append("%s: attackMin must not exceed attackMax" % path)


# Each hint names the ideal step it reveals (one hint per step) and has a
# vague and an exact note; a vague offset past vagueSpread would push the
# true band out of the fuzzy region; a hint on a base-matched step must
# actually correct its target.
func _validate_procedure_hints(where: String, procedure: Dictionary, vague_spread: float, errors: Array[String]) -> void:
	var ideal: Array = procedure.get("ideal", [])
	var base: Array = procedure.get("base", [])
	var base_targets := {}
	var base_matches := Lab.match_ideal(ideal, base)
	for i in base.size():
		base_targets[base_matches[i]] = float(base[i].get("target", -1))
	var ids := {}
	var steps := {}
	for hint in procedure.get("hints", []):
		_require_keys(hint, ["id", "label", "step", "vague", "exact"], where, errors)
		var hint_id: String = hint.get("id", "")
		if ids.has(hint_id):
			errors.append("%s: duplicate id '%s'" % [where, hint_id])
		ids[hint_id] = true
		var step := int(hint.get("step", -1))
		if step < 0 or step >= ideal.size():
			errors.append("%s.%s: step %d is not an ideal step index" % [where, hint_id, step])
			continue
		if steps.has(step):
			errors.append("%s.%s: ideal step %d already has a hint" % [where, hint_id, step])
		steps[step] = true
		if base_targets.has(step) and is_equal_approx(base_targets[step], float(ideal[step].get("target", -1))):
			errors.append("%s.%s: base step already has the ideal target" % [where, hint_id])
		for level in ["vague", "exact"]:
			if str(hint.get(level, {}).get("note", "")).is_empty():
				errors.append("%s.%s.%s: note must not be empty" % [where, hint_id, level])
		if absf(float(hint.get("vague", {}).get("offset", 0))) > vague_spread:
			errors.append("%s.%s.vague.offset: |offset| must be <= vagueSpread" % [where, hint_id])


# Live Lab: every procedure is a real recipe's, with ideal weights summing
# to 100, real apparatus, 0-100 targets, ideal ores among the recipe's
# ingredients and base calc summing to those ingredients; hints validated
# as above, each with a data rung; debug tooling bounds (skillMax >= 1, refillCalc >= 0).
func _validate_recipe_knowledge(rk: Dictionary, lab: Dictionary, recipes: Dictionary, errors: Array[String]) -> void:
	_require_keys(rk, ["rungs", "rungCeilings", "sellers", "defaultSeller", "sourceAliases", "collision", "unknownPointer", "masterSources", "rungLabels", "priceMultipliers", "priceOverrides", "maxDiscount", "bankLabel", "buyRefusals", "shops", "insight"], "recipe_knowledge", errors)
	_require_keys(rk.get("insight", {}), ["base", "perSkill", "step", "result"], "recipe_knowledge.insight", errors)
	_require_keys(rk.get("buyRefusals", {}), ["unknownRecipe", "unknownRung", "master", "locked", "gate", "exact", "order", "cash"], "recipe_knowledge.buyRefusals", errors)
	var max_discount := float(rk.get("maxDiscount", 0.0))
	if max_discount < 0.0 or max_discount > 1.0:
		errors.append("recipe_knowledge.maxDiscount: must be 0..1")
	var sellers: Array = rk.get("sellers", {}).keys() + [rk.get("defaultSeller", "")]
	for seller_id in sellers:
		var shop: Dictionary = rk.get("shops", {}).get(seller_id, {})
		_require_keys(shop, ["name", "unlockFlag", "gate", "discount"], "recipe_knowledge.shops.%s" % seller_id, errors)
		_require_keys(shop.get("gate", {}), ["kind", "hint1", "hint2"], "recipe_knowledge.shops.%s.gate" % seller_id, errors)
		var cfg: Dictionary = shop.get("discount", {})
		_require_keys(cfg, ["kind", "contact", "zeroAt", "fullAt"], "recipe_knowledge.shops.%s.discount" % seller_id, errors)
		if float(cfg.get("fullAt", 0)) <= float(cfg.get("zeroAt", 0)):
			errors.append("recipe_knowledge.shops.%s.discount: fullAt must exceed zeroAt" % seller_id)
		if shop.has("introduction"):
			_require_keys(shop["introduction"], ["event", "afterFlag", "queuedFlag", "metFlag", "text"], "recipe_knowledge.shops.%s.introduction" % seller_id, errors)
	for rung in ["base", "hint1", "hint2"]:
		if int(rk.get("priceMultipliers", {}).get(rung, 0)) <= 0:
			errors.append("recipe_knowledge.priceMultipliers.%s: must be positive" % rung)
	var expected: Array = ["base"] + lab.get("rungs", [])
	if rk.get("rungs", []) != expected:
		errors.append("recipe_knowledge.rungs: must be base then lab.rungs %s" % [expected])
	var last := 0
	for rung in rk.get("rungs", []):
		var ceiling := int(rk.get("rungCeilings", {}).get(rung, 0))
		if ceiling <= last:
			errors.append("recipe_knowledge.rungCeilings.%s: must be set and rise along the ladder" % rung)
		last = ceiling
	var collision: Dictionary = rk.get("collision", {})
	_require_keys(collision, ["xp", "relation", "lines"], "recipe_knowledge.collision", errors)
	if str(collision.get("lines", {}).get("default", "")).is_empty():
		errors.append("recipe_knowledge.collision.lines.default: must not be empty")
	var masters: Dictionary = rk.get("masterSources", {})
	for recipe_key in recipes.keys():
		if not masters.has(recipe_key):
			errors.append("recipe_knowledge.masterSources: missing %s" % recipe_key)
			continue
		_require_keys(masters[recipe_key], ["source", "pointer"], "recipe_knowledge.masterSources.%s" % recipe_key, errors)
	for recipe_key in masters.keys():
		if not recipes.has(recipe_key):
			errors.append("recipe_knowledge.masterSources.%s: unknown recipe" % recipe_key)


func _validate_lab(lab: Dictionary, recipes: Dictionary, approaches: Dictionary, errors: Array[String]) -> void:
	_require_keys(lab, ["procedures", "rungs", "specificities", "rankThresholds", "skillFactor", "vagueSpread", "vagueToExactHits", "feedback", "insightNote", "clueText", "bonus", "badRun", "debug"], "lab", errors)
	var debug: Dictionary = lab.get("debug", {})
	_require_keys(debug, ["skillMax", "refillCalc"], "lab.debug", errors)
	if int(debug.get("skillMax", 0)) < 1:
		errors.append("lab.debug.skillMax: must be at least 1")
	if int(debug.get("refillCalc", -1)) < 0:
		errors.append("lab.debug.refillCalc: must be at least 0")
	var gauges: Dictionary = lab.get("gauges", {})
	for apparatus in gauges.keys():
		var words: Dictionary = gauges[apparatus].get("directionWords", {})
		if str(words.get("higher", "")).is_empty() or str(words.get("lower", "")).is_empty():
			errors.append("lab.gauges.%s.directionWords: needs higher and lower" % apparatus)
	if lab.get("bonus", {}).get("types", {}).is_empty():
		errors.append("lab.bonus.types: must not be empty")
	var rungs: Array = lab.get("rungs", [])
	var vague_spread := float(lab.get("vagueSpread", 0))
	for recipe_key in lab.get("procedures", {}).keys():
		var where := "lab.procedures.%s" % recipe_key
		if not recipes.is_empty() and not recipes.has(recipe_key):
			errors.append("%s: not a data/recipes.json recipe" % where)
		var procedure: Dictionary = lab["procedures"][recipe_key]
		_require_keys(procedure, ["baseTolerance", "ideal", "base"], where, errors)
		if float(procedure.get("baseTolerance", 0)) <= 0.0:
			errors.append("%s.baseTolerance: must be > 0" % where)
		var weight_sum := 0
		for step in procedure.get("ideal", []):
			weight_sum += int(step.get("weight", 0))
		if weight_sum != 100:
			errors.append("%s.ideal: weights sum to %d, not 100" % [where, weight_sum])
		var ingredients: Dictionary = recipes.get(recipe_key, {}).get("ingredients", {})
		var base_calc := {}
		for list_name in ["ideal", "base"]:
			var steps: Array = procedure.get(list_name, [])
			if steps.is_empty():
				errors.append("%s.%s: must not be empty" % [where, list_name])
			for step in steps:
				if not approaches.has(step.get("apparatus", "")):
					errors.append("%s.%s: unknown apparatus '%s'" % [where, list_name, step.get("apparatus", "")])
				var target := float(step.get("target", -1))
				if target < 0.0 or target > 100.0:
					errors.append("%s.%s: target must be 0-100" % [where, list_name])
				if list_name == "ideal" and step.has("ore") and not ingredients.has(step["ore"]):
					errors.append("%s.ideal: ore '%s' not a recipe ingredient" % [where, step["ore"]])
				if list_name == "base":
					for ore_type in step.get("calc", {}).keys():
						base_calc[ore_type] = int(base_calc.get(ore_type, 0)) + int(step["calc"][ore_type])
		var expected := {}
		for ore_type in ingredients.keys():
			expected[ore_type] = int(ingredients[ore_type])
		if base_calc != expected:
			errors.append("%s.base: step calc %s does not sum to the recipe's ingredients %s" % [where, base_calc, expected])
		_validate_procedure_hints("%s.hints" % where, procedure, vague_spread, errors)
		for hint in procedure.get("hints", []):
			if not rungs.has(hint.get("rung")):
				errors.append("%s.hints.%s: rung must be one of %s" % [where, hint.get("id", ""), rungs])


# Every context in Combat.CANONICAL_CONTEXTS must have a backdrop entry.
# An entry needs an image OR a fallbackColor (never neither, or the stage
# renders nothing); fallbackColor must name a real data/palette.json colour id.
func _validate_combat_visuals(combat_visuals: Dictionary, palette: Dictionary, errors: Array[String]) -> void:
	var backdrops: Dictionary = combat_visuals.get("backdrops", {})
	for context in Combat.CANONICAL_CONTEXTS:
		if not backdrops.has(context):
			errors.append("combat_visuals.backdrops: missing entry for canonical context '%s'" % context)
			continue
		var entry: Dictionary = backdrops[context]
		_require_keys(entry, ["image", "fallbackColor"], "combat_visuals.backdrops.%s" % context, errors)
		var image: String = entry.get("image", "")
		var fallback_color: String = entry.get("fallbackColor", "")
		if image.is_empty() and fallback_color.is_empty():
			errors.append("combat_visuals.backdrops.%s: neither 'image' nor 'fallbackColor' set -- stage would render nothing" % context)
		if not fallback_color.is_empty() and not palette.has(fallback_color):
			errors.append("combat_visuals.backdrops.%s: fallbackColor '%s' is not a data/palette.json colour id" % [context, fallback_color])

	# archie_deal_mugging is a permanent alias of mugging's backdrop, never
	# its own plate (docs/combat-animation-vision.md §2.1).
	if backdrops.has(Combat.CONTEXT_ARCHIE_DEAL_MUGGING) and backdrops.has(Combat.CONTEXT_MUGGING):
		if backdrops[Combat.CONTEXT_ARCHIE_DEAL_MUGGING] != backdrops[Combat.CONTEXT_MUGGING]:
			errors.append("combat_visuals.backdrops.archie_deal_mugging: must exactly match backdrops.mugging (permanent alias, not its own plate)")

	var intro: Dictionary = combat_visuals.get("intro", {})
	for key in ["stageUp", "zoomFrom", "enter", "stagger", "offscreenMarginPx", "squashX", "squashY", "squashHold", "dustSizePx", "dustRisePx", "dustFade", "reserveFade", "hudReveal", "dockRisePx", "quickScale"]:
		if not (intro.get(key) is float or intro.get(key) is int):
			errors.append("combat_visuals.intro: missing numeric '%s'" % key)

	var turn_pause: Dictionary = combat_visuals.get("pacing", {}).get("turnPause", {})
	for mode in CombatPacing.MODES:
		if not (turn_pause.get(mode) is float or turn_pause.get(mode) is int):
			errors.append("combat_visuals.pacing.turnPause: missing numeric entry for pacing mode '%s'" % mode)

	var sprite_scale = combat_visuals.get("stage", {}).get("spriteScale")
	if not ((sprite_scale is float or sprite_scale is int) and sprite_scale > 0):
		errors.append("combat_visuals.stage.spriteScale: must be a positive number")

	# Location plates are optional per key, but an entry that exists must
	# name an image -- an empty one would silently mask the context tier.
	var location_backdrops: Dictionary = combat_visuals.get("locationBackdrops", {})
	for location_key in location_backdrops.keys():
		var location_entry: Dictionary = location_backdrops[location_key]
		if str(location_entry.get("image", "")).is_empty():
			errors.append("combat_visuals.locationBackdrops.%s: 'image' must be a res:// path (drop the entry instead of leaving it empty)" % location_key)

	# Every territorial variant pose (and attack variant) names at least one
	# file stem; an empty list would build a pose that can never load.
	var poses: Dictionary = combat_visuals.get("territorialVariant", {}).get("poses", {})
	for pose in poses.keys():
		var pose_spec: Dictionary = poses[pose]
		var pose_entries: Array = pose_spec.get("variants", [pose_spec])
		for pose_entry in pose_entries:
			var files: Array = pose_entry.get("files", [])
			if files.is_empty():
				errors.append("combat_visuals.territorialVariant.poses.%s: needs a non-empty 'files' list" % pose)


# Iterates whatever room/region ids data/hq_visuals.json has -- no
# CANONICAL_* roster, since the point (§9/§3.2) is a plate or region can
# be added with no reader code change. "labBench" is a second top-level
# plate, sibling to "rooms" (§5.1), same rules via _validate_hq_plate().
func _validate_hq_visuals(hq_visuals: Dictionary, palette: Dictionary, errors: Array[String]) -> void:
	var rooms: Dictionary = hq_visuals.get("rooms", {})
	for room_id in rooms:
		_validate_hq_plate(rooms[room_id], "hq_visuals.rooms.%s" % room_id, palette, errors)

	if hq_visuals.has("labBench"):
		_validate_hq_plate(hq_visuals["labBench"], "hq_visuals.labBench", palette, errors)


func _validate_hq_plate(plate: Dictionary, context: String, palette: Dictionary, errors: Array[String]) -> void:
	_require_keys(plate, ["image", "fallbackColor", "width", "height", "regions"], context, errors)
	var image: String = plate.get("image", "")
	var fallback_color: String = plate.get("fallbackColor", "")
	if image.is_empty() and fallback_color.is_empty():
		errors.append("%s: neither 'image' nor 'fallbackColor' set -- the plate would render nothing" % context)
	if not fallback_color.is_empty() and not palette.has(fallback_color):
		errors.append("%s: fallbackColor '%s' is not a data/palette.json colour id" % [context, fallback_color])
	for band_key in ["bandTopColor", "bandBottomColor"]:
		if plate.has(band_key) and not palette.has(plate[band_key]):
			errors.append("%s: %s '%s' is not a data/palette.json colour id" % [context, band_key, plate[band_key]])

	var regions: Dictionary = plate.get("regions", {})
	var seen_ids: Array[String] = []
	var seen_rects: Array[Rect2] = []
	var seen_polygons: Array[PackedVector2Array] = []
	for region_id in regions:
		var region: Dictionary = regions[region_id]
		var region_context := "%s.regions.%s" % [context, region_id]
		_require_keys(region, ["x", "y", "width", "height", "label", "image"], region_context, errors)
		# An optional 'polygon' is the hit shape; its bounding box is then
		# what the size rule measures, and overlap is tested shape-to-shape.
		var rect := Rect2(region.get("x", 0.0), region.get("y", 0.0), region.get("width", 0.0), region.get("height", 0.0))
		var polygon := PackedVector2Array()
		if region.has("polygon"):
			polygon = _hq_region_polygon(region["polygon"], region_context, errors)
			if polygon.is_empty():
				continue
			rect = _polygon_bounds(polygon)
		if rect.size.x < 44 or rect.size.y < 44:
			errors.append("%s: %sx%s is below the 44x44 minimum hit-region size (docs/hq-diorama-vision.md §3.2)" % [region_context, rect.size.x, rect.size.y])
		for i in seen_rects.size():
			if _hq_shapes_overlap(rect, polygon, seen_rects[i], seen_polygons[i]):
				errors.append("%s: overlaps region '%s' in the same plate -- hit regions must not overlap (docs/hq-diorama-vision.md §3.2)" % [region_context, seen_ids[i]])
		seen_ids.append(region_id)
		seen_rects.append(rect)
		seen_polygons.append(polygon)


# The region's polygon as points, or empty (with an error) when it isn't
# at least 3 numeric [x, y] pairs forming a simple polygon.
func _hq_region_polygon(value: Variant, context: String, errors: Array[String]) -> PackedVector2Array:
	var points := PackedVector2Array()
	if typeof(value) != TYPE_ARRAY or (value as Array).size() < 3:
		errors.append("%s.polygon: must be an array of at least 3 [x, y] points" % context)
		return PackedVector2Array()
	for p in value:
		if typeof(p) != TYPE_ARRAY or (p as Array).size() != 2 or not (typeof(p[0]) in [TYPE_INT, TYPE_FLOAT]) or not (typeof(p[1]) in [TYPE_INT, TYPE_FLOAT]):
			errors.append("%s.polygon: every point must be a numeric [x, y] pair" % context)
			return PackedVector2Array()
		points.append(Vector2(p[0], p[1]))
	if Geometry2D.triangulate_polygon(points).is_empty():
		errors.append("%s.polygon: self-intersecting or degenerate" % context)
		return PackedVector2Array()
	return points


func _polygon_bounds(points: PackedVector2Array) -> Rect2:
	var box := Rect2(points[0], Vector2.ZERO)
	for p in points:
		box = box.expand(p)
	return box


# Rect-vs-rect keeps Rect2.intersects (shared edges don't count); once
# either side is a polygon, overlap means an intersection with real area.
func _hq_shapes_overlap(a_rect: Rect2, a_polygon: PackedVector2Array, b_rect: Rect2, b_polygon: PackedVector2Array) -> bool:
	if a_polygon.is_empty() and b_polygon.is_empty():
		return a_rect.intersects(b_rect)
	var a := a_polygon if not a_polygon.is_empty() else _rect_polygon(a_rect)
	var b := b_polygon if not b_polygon.is_empty() else _rect_polygon(b_rect)
	for piece in Geometry2D.intersect_polygons(a, b):
		if absf(_polygon_area(piece)) > 0.5:
			return true
	return false


func _rect_polygon(rect: Rect2) -> PackedVector2Array:
	return PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)])


func _polygon_area(points: PackedVector2Array) -> float:
	var area := 0.0
	for i in points.size():
		area += points[i].cross(points[(i + 1) % points.size()])
	return area * 0.5


func _validate_constants(time_blocks: Array, contacts_defaults: Dictionary, errors: Array[String]) -> void:
	if time_blocks.size() != 3:
		errors.append("constants: timeBlocks must have exactly 3 entries, got %d" % time_blocks.size())
	# Every contact carries recruitable -- the row that reads it is
	# ContactCards.build_recruit_row().
	for key in ["archie", "james", "des", "nadia", "hakim", "handler"]:
		if not contacts_defaults.has(key):
			errors.append("constants: contacts is missing '%s'" % key)
			continue
		_require_keys(contacts_defaults[key], ["startRelation", "unlocked", "recruitThreshold", "recruitable"], "constants.contacts.%s" % key, errors)


# R§3.7b table 3: every combat-capable contact's combatLevel, the hired
# guard's and the Firm muscle's level are a Combat Skill level
# (1..combat_rounds.levelMax).
func _validate_ally_levels(t: Dictionary, errors: Array[String]) -> void:
	var level_max := int(t.get("combat_rounds", {}).get("levelMax", 0))
	var levels: Array = []
	var contacts: Dictionary = t.get("contacts_defaults", {})
	for contact_id in contacts:
		if int(contacts[contact_id].get("combatHpMax", 0)) > 0:
			levels.append(["constants.contacts.%s.combatLevel" % contact_id, contacts[contact_id].get("combatLevel")])
	levels.append(["constants.guardKit.guardAlly.level", t.get("guard_kit", {}).get("guardAlly", {}).get("level")])
	var perk_factions: Dictionary = t.get("faction_perks", {}).get("factions", {})
	for faction_id in perk_factions:
		var tiers = perk_factions[faction_id]
		if typeof(tiers) != TYPE_DICTIONARY:
			continue
		for tier in tiers:
			if typeof(tiers[tier]) != TYPE_ARRAY:
				continue
			for perk in tiers[tier]:
				if typeof(perk) == TYPE_DICTIONARY and perk.get("effect") == "raidMuscle":
					levels.append(["faction_perks.%s.params.ally.level" % perk.get("id", ""), perk.get("params", {}).get("ally", {}).get("level")])
	for entry in levels:
		if typeof(entry[1]) != TYPE_INT or int(entry[1]) < 1 or int(entry[1]) > level_max:
			errors.append("%s: must be an int 1..%d" % [entry[0], level_max])


# Every guardUpkeep number is a whole number; the wage and history window
# must be positive, the rest non-negative.
func _validate_guard_upkeep(guard_upkeep: Dictionary, errors: Array[String]) -> void:
	var faction: Variant = guard_upkeep.get("faction", {})
	if typeof(faction) != TYPE_DICTIONARY:
		errors.append("constants.guardUpkeep.faction: must be an object")
		faction = {}
	var checks := [
		["weeklyWage", guard_upkeep, 1], ["graceDays", guard_upkeep, 0], ["guardCostHistoryDays", guard_upkeep, 1],
		["wageReserveWeeks", faction, 0],
	]
	for check in checks:
		var value: Variant = check[1].get(check[0])
		if typeof(value) != TYPE_INT or int(value) < int(check[2]):
			errors.append("constants.guardUpkeep.%s: must be an int >= %d" % [check[0], check[2]])


# Cosmetic-only flavour lines, minimum 6 per vendor so no-repeat-until-
# exhausted (Collective._next_bark) has room to cycle before wrapping.
func _validate_collective_barks(barks: Dictionary, errors: Array[String]) -> void:
	for key in ["des", "nadia", "hakim"]:
		if not barks.has(key):
			errors.append("collective_barks: missing vendor '%s'" % key)
			continue
		var lines: Array = barks[key]
		if lines.size() < 6:
			errors.append("collective_barks.%s: needs at least 6 lines, got %d" % [key, lines.size()])


const CONTACT_TEXT_KINDS: Array[String] = ["question", "flavour"]
const CONTACT_TEXT_VEIN_PLACEHOLDERS: Array[String] = ["{street}", "{district}", "{ore}"]
const CONTACT_TEXT_XP_SKILLS: Array[String] = ["cultivating", "crafting", "sales"]
const CONTACT_TEXT_REWARD_KEYS: Array[String] = ["xp", "relation", "cash", "item", "intel", "craftingXp", "cultivatingXp", "factionRelation"]
const CONTACT_TEXT_VEIN_SOURCES: Array[String] = ["cultivator", "player"]


# Per contact: an interval, a known veinSource, valid rewards, and texts.
# Each text has 2-3 replies; a question has exactly one correct reply, a
# flavour text none. Vein placeholders only in needsVein texts.
func _validate_contact_texts(contact_texts: Dictionary, recipes: Dictionary, factions: Dictionary, errors: Array[String]) -> void:
	for contact_id in contact_texts:
		var config: Dictionary = contact_texts[contact_id]
		var prefix := "contact_texts.%s" % contact_id
		_require_keys(config, ["intervalMinDays", "intervalMaxDays", "texts"], prefix, errors)
		var min_days := int(config.get("intervalMinDays", 0))
		var max_days := int(config.get("intervalMaxDays", 0))
		if min_days < 1 or max_days < min_days:
			errors.append("%s: need 1 <= intervalMinDays <= intervalMaxDays, got %d..%d" % [prefix, min_days, max_days])
		var vein_source := str(config.get("veinSource", "player"))
		if not CONTACT_TEXT_VEIN_SOURCES.has(vein_source):
			errors.append("%s: veinSource '%s' not one of %s" % [prefix, vein_source, CONTACT_TEXT_VEIN_SOURCES])
		_validate_contact_text_reward(config.get("correctReward", {}), recipes, factions, prefix + ".correctReward", errors)
		var seen := {}
		for entry in config.get("texts", []):
			var id := str(entry.get("id", ""))
			var path := "%s.%s" % [prefix, id]
			if id == "" or seen.has(id):
				errors.append("%s: missing or duplicate id '%s'" % [prefix, id])
			seen[id] = true
			var kind := str(entry.get("kind", ""))
			if not CONTACT_TEXT_KINDS.has(kind):
				errors.append("%s: kind '%s' not one of %s" % [path, kind, CONTACT_TEXT_KINDS])
			var strings: Array = [entry.get("text")]
			var replies: Array = entry.get("replies", [])
			if replies.size() < 2 or replies.size() > 3:
				errors.append("%s: needs 2-3 replies, got %d" % [path, replies.size()])
			var correct_count := 0
			for reply in replies:
				strings.append(reply.get("text"))
				strings.append(reply.get("response"))
				if reply.get("correct", false):
					correct_count += 1
				_validate_contact_text_reward(reply.get("reward", {}), recipes, factions, path + ".reward", errors)
			var expected_correct := 1 if kind == "question" else 0
			if correct_count != expected_correct:
				errors.append("%s: a %s needs exactly %d correct reply, got %d" % [path, kind, expected_correct, correct_count])
			var needs_vein: bool = entry.get("needsVein", false)
			for text in strings:
				if typeof(text) != TYPE_STRING or text == "":
					errors.append("%s: text, reply text and response must be non-empty strings" % path)
					continue
				for placeholder in CONTACT_TEXT_VEIN_PLACEHOLDERS:
					if not needs_vein and text.contains(placeholder):
						errors.append("%s: %s needs needsVein true" % [path, placeholder])


# reward keys: xp { skill, amount > 0 }, relation int, cash int > 0,
# item { id: a recipe key, qty > 0 }, intel { target: a faction id,
# amount > 0 }, craftingXp/cultivatingXp int > 0, factionRelation { faction: a
# faction id, amount > 0 }.
func _validate_contact_text_reward(reward: Dictionary, recipes: Dictionary, factions: Dictionary, path: String, errors: Array[String]) -> void:
	for key in reward:
		if not CONTACT_TEXT_REWARD_KEYS.has(key):
			errors.append("%s: unknown reward '%s'" % [path, key])
	if reward.has("xp"):
		var xp: Dictionary = reward["xp"]
		if not CONTACT_TEXT_XP_SKILLS.has(str(xp.get("skill", ""))) or int(xp.get("amount", 0)) <= 0:
			errors.append("%s: xp needs a skill in %s and amount > 0" % [path, CONTACT_TEXT_XP_SKILLS])
	if reward.has("cash") and int(reward["cash"]) <= 0:
		errors.append("%s: cash must be > 0" % path)
	if reward.has("craftingXp") and int(reward["craftingXp"]) <= 0:
		errors.append("%s: craftingXp must be > 0" % path)
	if reward.has("cultivatingXp") and int(reward["cultivatingXp"]) <= 0:
		errors.append("%s: cultivatingXp must be > 0" % path)
	if reward.has("factionRelation"):
		var faction_relation: Dictionary = reward["factionRelation"]
		if not factions.has(str(faction_relation.get("faction", ""))) or int(faction_relation.get("amount", 0)) <= 0:
			errors.append("%s: factionRelation needs a faction id and amount > 0" % path)
	if reward.has("item"):
		var item: Dictionary = reward["item"]
		if not recipes.has(str(item.get("id", ""))) or int(item.get("qty", 0)) <= 0:
			errors.append("%s: item needs a recipe id and qty > 0" % path)
	if reward.has("intel"):
		var intel: Dictionary = reward["intel"]
		if not factions.has(str(intel.get("target", ""))) or int(intel.get("amount", 0)) <= 0:
			errors.append("%s: intel needs a faction target and amount > 0" % path)


const VALID_CARD_TYPES: Array[String] = ["narration", "speaker", "tension", "resolution", "craft", "choice", "splice"]
const VALID_EVENT_BLOCKS: Array[String] = ["morning", "afternoon", "evening", "night"]
const VALID_EFFECT_OPS: Array[String] = [
	"set_flag", "add", "add_ore", "add_item", "relation", "sell_ore_at_market",
	"set_screen", "notify", "set_stage", "start_home_raid_combat",
	"chance", "start_street_mugging", "npc_claim_best_unclaimed_site", "lose_time_block",
	# grant_vein_with_site pairs a granted vein with a matching claimed site
	# (home-raid debrief); grant_contact_vein is its contact-handoff cousin,
	# stashing the new vein's id at a named state path. tutorial_cultivate
	# forces one free successful cultivate.
	"grant_vein_with_site", "tutorial_cultivate",
	"start_raid_combat", "reduce_raid_guards", "claim_raid_vein", "loot_raid_vein",
	# adjust_guards: signed event-scoped guard change (Events._adjust_guards()).
	"adjust_guards",
	# alert shifts the live event's alert level (Events._apply_alert(), R§3.9a "Alert").
	"alert",
	# ward_trigger sets off the live raid's ward (Events.trigger_ward(), R§3.12 "Wards").
	"ward_trigger",
	"back_out",
	"start_stockpile_raid_combat", "loot_stockpile", "start_faction_ambush_combat",
	# start_scripted_fight opens an event's scripted fight (Combat.start_scripted_fight()).
	"start_scripted_fight", "start_demo_fight",
	# start_fight opens a data-driven fight (Events._start_fight()) through a forced Preparation.
	"start_fight",
	# unlock_contact flips contacts.<id>.unlocked; push_message appends
	# a plain unread text (no follow-up action); queue_pending_message
	# is push_message's follow-up-action cousin (Messages.queue_pending()).
	# recruit_contact is Contacts.force_recruit() (story recruits).
	# activate_business is Business.activate() (Beat 3: pot + partners);
	# set_james_crafting_skill is BusinessQuest.set_james_crafting_skill() (Beat 5);
	# issue_recurring_offers is BusinessQuest.maybe_issue_recurring() (Beats 3, 6);
	# set_contact_role is Contacts.set_role(contact, role) (Beat 1: Archie takes Sales).
	"unlock_contact", "push_message", "recruit_contact", "accept_secret_offer", "activate_business",
	"complete_leadership_step", "leadership_found_out",
	"set_james_crafting_skill", "issue_recurring_offers", "set_contact_role",
	# faction_relation is "relation"'s faction-facing twin (Factions.
	# adjust_player_relation); log_method writes state.methodLog[key]=value.
	"queue_pending_message", "faction_relation",
	# harassment_add / harassment_clear: Harassment.add_from_event / clear_from_event.
	"harassment_add", "harassment_clear",
	# favour_kept / favour_failed: Diplomacy.settle_from_event (the favour event's outcome).
	"favour_kept", "favour_failed",
	# fine takes cash (Harassment.fine); spend_block burns time blocks (a hearing).
	"fine", "spend_block", "raise_intel",
	"log_method",
	# Seeds a faction vein on each site recorded in a named objective's progress.
	"faction_seed_reported_sites",
	"grant_contact_vein",
	# Resolves a vein id from a named state path and reuses
	# VeinTrade.sell_to_faction() at a forced price.
	"sell_contact_vein_to_faction",
	# Chains straight into a second event, so a branch's own on_complete
	# can reach cards a sibling branch must never see.
	"start_event",
	# Board meeting (R§3.15): board_choose {card} takes an agenda card,
	# board_skip lets Archie pick; open_morning_accounts opens the day's
	# accounts in BizBrief if they haven't auto-opened.
	"board_choose", "board_skip", "open_morning_accounts",
	# resolve_home_raid: the home raid's win/loss consequence and debrief, no fight.
	"resolve_home_raid",
	# scripted_seed creates a site + claimed vein at seedGrowth + map
	# events, bypassing siteCap/ore-cost/travel. join_faction is the
	# only Factions.join() path when the generic Join button is suppressed.
	"scripted_seed", "join_faction",
	# grant_recipe / grant_recipe_steps: Lab.grant_recipe / Lab.grant_steps
	# (grant_recipe_steps names its steps by ideal index or by rung).
	"grant_recipe", "grant_recipe_steps",
	# grant_recipe_rung: RecipeKnowledge.grant_rung (specificity defaults to
	# exact; an optional source enables the collision fallback).
	"grant_recipe_rung",
	# start_lesson_session: LessonSession.start (pauses the event at the bench).
	"start_lesson_session",
	# reveal_site queues the discover map event for a site id.
	# set_hakim_intel_day stamps state.collective.hakimIntelLastDay with today.
	"reveal_site", "set_hakim_intel_day",
	# Contested-vein choice ops (col_a2_contested_vein, spec §6.5): resolve a
	# site id from a named state path (siteIdStatePath) rather than a raid's
	# threaded context, then reuse Raiding.claim_vein()/VeinTrade.
	# buy_from_faction() respectively. veinIdStatePath names the faction
	# vein instead (col_a2_hakim_retake).
	"claim_faction_vein", "buy_faction_vein",
	# col_a2_nadia_defend_brief's on_complete (T8a, spec §6.8a): picks and
	# stamps state.collective.nadiaDefendVeinId via Collective.
	# pick_nadia_defend_vein() -- no per-raid context to resolve a site from.
	"col_a2_pick_nadia_defend_vein",
	# col_a2_second_loss's on_complete (T11, spec §5.4): unrolled ownership
	# transfer via Collective.force_vein_loss(), target from veinIdStatePath
	# or Collective.second_loss_target_id().
	"col_a2_force_vein_loss",
	# col_a2_hakim_retake's choices (T13, spec §5.4): Collective.
	# ruin_hakim_site() empties Hakim's retaken site for good.
	"col_a2_ruin_site",
	# col_a2_hostile_member's "make an example" (T7, spec §6.7): Collective.
	# provoke_firm() stamps a timed Firm-targets-Collective weight multiplier.
	"col_a2_provoke_firm",
	# Network handler products (spec §5.3): NetworkHandler.reveal_vulnerable_
	# vein() (site id from effect/context, "effect" claim_bonus|security_freeze)
	# and NetworkHandler.reveal_site() ("oreType", "minTier").
	"network_reveal_vulnerable_vein", "network_reveal_site",
	# post_story: Ticker story article + timed ore demand rise (market.json storyRises).
	"post_story",
]


# Screens only swap on EventBus.screen_changed (Nav.go_to()), never fired
# by Events.advance() itself -- an on_complete forgetting a "set_screen"
# op leaves EventScreen mounted dereferencing a null state.event.
# "start_home_raid_combat" (sets currentScreen itself in combat.gd) and
# "start_event" / "resolve_home_raid" (Events.start_event() navigates to
# the next event) are the exceptions.
const SELF_NAVIGATING_ON_COMPLETE_OPS: Array[String] = ["start_home_raid_combat", "start_event", "resolve_home_raid"]


func _on_complete_navigates(on_complete: Array) -> bool:
	for effect in on_complete:
		if typeof(effect) != TYPE_DICTIONARY:
			continue
		var op = effect.get("op")
		if op == "set_screen" or SELF_NAVIGATING_ON_COMPLETE_OPS.has(op):
			return true
	return false


func _validate_events(events: Dictionary, districts: Dictionary, errors: Array[String]) -> void:
	for key in events.keys():
		var entry = events[key]
		_require_keys(entry, ["id", "cards", "on_complete"], "events.%s" % key, errors)
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		if entry.get("id") != key:
			errors.append("events.%s: id field '%s' does not match filename" % [key, entry.get("id")])
		var card_keys := {}
		for card in entry.get("cards", []):
			if typeof(card) == TYPE_DICTIONARY and card.get("type") == "splice":
				if typeof(card.get("key")) != TYPE_STRING or String(card["key"]).strip_edges() == "":
					errors.append("events.%s: splice card needs a non-empty context key in 'key'" % key)
				continue
			_require_keys(card, ["type", "label", "speaker", "text", "key"], "events.%s.cards" % key, errors)
			if card.has("key"):
				if card_keys.has(card["key"]):
					errors.append("events.%s: duplicate card key '%s'" % [key, card["key"]])
				card_keys[card["key"]] = true
			if card.has("type") and not VALID_CARD_TYPES.has(card["type"]):
				errors.append("events.%s: unknown card type '%s'" % [key, card["type"]])
			if card.get("type") == "choice":
				_validate_choice_card(card, "events.%s.cards" % key, errors)
		_validate_effect_list(entry.get("on_complete", []), "events.%s.on_complete" % key, errors)
		if not _on_complete_navigates(entry.get("on_complete", [])):
			errors.append("events.%s: on_complete has no 'set_screen' op (and no self-navigating op like 'start_home_raid_combat') — Events.advance() never navigates on its own, so the EventScreen is left stuck on a dead Continue button once this event completes" % key)
		if entry.has("deck"):
			_validate_deck_entry(entry["deck"], "events.%s.deck" % key, errors)
		if entry.has("pin"):
			_validate_event_pin(entry["pin"], districts, "events.%s.pin" % key, errors)
		if entry.has("at"):
			_validate_event_at(entry["at"], "events.%s.at" % key, errors)
		if entry.has("repeatable") and typeof(entry["repeatable"]) != TYPE_BOOL:
			errors.append("events.%s: repeatable must be a bool" % key)
	_validate_choice_refs(events, errors)


# A `choice` condition (option `requires` or check mod) names its card by key.
func _validate_choice_refs(events: Dictionary, errors: Array[String]) -> void:
	for key in events.keys():
		var entry = events[key]
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		for card in entry.get("cards", []):
			if typeof(card) != TYPE_DICTIONARY or card.get("type") != "choice":
				continue
			for option in card.get("choices", []):
				if typeof(option) != TYPE_DICTIONARY:
					continue
				var conditions: Array = []
				var requires: Variant = option.get("requires")
				if typeof(requires) == TYPE_DICTIONARY:
					conditions.append(requires)
					if typeof(requires.get("hideUnless")) == TYPE_DICTIONARY:
						conditions.append(requires["hideUnless"])
				elif typeof(requires) == TYPE_ARRAY:
					conditions.append_array(requires)
				var check: Variant = option.get("check")
				if typeof(check) == TYPE_DICTIONARY:
					conditions.append_array(check.get("mods", []))
				for condition in conditions:
					if typeof(condition) == TYPE_DICTIONARY and condition.has("choice") and typeof(condition["choice"]) == TYPE_DICTIONARY:
						_validate_choice_ref(condition["choice"], events, "events.%s.cards[%s]" % [key, card.get("key", "?")], errors)


func _validate_choice_ref(ref: Dictionary, events: Dictionary, context: String, errors: Array[String]) -> void:
	if typeof(ref.get("card")) != TYPE_STRING:
		errors.append("%s: choice condition 'card' must be a card key string, got %s" % [context, str(ref.get("card"))])
		return
	var target: Variant = events.get(ref.get("event", ""))
	if typeof(target) != TYPE_DICTIONARY:
		errors.append("%s: choice condition names unknown event '%s'" % [context, str(ref.get("event"))])
		return
	for card in target.get("cards", []):
		if typeof(card) == TYPE_DICTIONARY and card.get("key") == ref["card"] and card.get("type") == "choice":
			return
	errors.append("%s: choice condition card key '%s' is not a choice card of '%s'" % [context, ref["card"], ref["event"]])


# R§3.9b "Event timing": at = {block, advance}.
func _validate_event_at(at: Variant, context: String, errors: Array[String]) -> void:
	if typeof(at) != TYPE_DICTIONARY:
		errors.append("%s: must be an object" % context)
		return
	if not VALID_EVENT_BLOCKS.has(at.get("block")):
		errors.append("%s: block '%s' is not one of %s" % [context, at.get("block"), VALID_EVENT_BLOCKS])
	if typeof(at.get("advance")) != TYPE_BOOL:
		errors.append("%s: advance must be true or false" % context)


# Contact pin (docs/M1.5-NETWORK-MAP.md N2): { district, showWhenFlagsTrue:
# [flag,...], showWhenFlagsFalse:[flag,...] } -- systems/map_pins.gd reads
# this to decide whether a pin shows on the Network map. "contact"/
# "phoneLabel" optionally name the phone contact this pin belongs to and
# its phone-card shortcut label; one without the other is a data mistake.
func _validate_event_pin(pin: Dictionary, districts: Dictionary, context: String, errors: Array[String]) -> void:
	_require_keys(pin, ["district", "showWhenFlagsTrue", "showWhenFlagsFalse"], context, errors)
	if typeof(pin) != TYPE_DICTIONARY:
		return
	var district: Variant = pin.get("district")
	if not districts.is_empty() and not districts.has(district):
		errors.append("%s: district '%s' is not a known district" % [context, district])
	if pin.has("contact") != pin.has("phoneLabel"):
		errors.append("%s: 'contact' and 'phoneLabel' must be declared together" % context)


# M1-LONDON D5's `choices` card type: { type:"choice", text,
# choices:[{label, effects, result_text}] }. A check option instead carries
# {label, check:{base, ...}, success:{result_text, effects}, fail:{...}}.
func _validate_choice_card(card: Dictionary, context: String, errors: Array[String]) -> void:
	if not card.has("choices") or typeof(card["choices"]) != TYPE_ARRAY:
		errors.append("%s: 'choice' card missing 'choices' array" % context)
		return
	if card.has("choicesFromContext") and typeof(card["choicesFromContext"]) != TYPE_STRING:
		errors.append("%s: choicesFromContext must be a context key string" % context)
	for choice in card["choices"]:
		if typeof(choice) == TYPE_DICTIONARY and choice.has("check"):
			_require_keys(choice, ["label", "success", "fail"], "%s.choices" % context, errors)
			_require_keys(choice["check"], ["base"], "%s.choices.check" % context, errors)
			for outcome in ["success", "fail"]:
				if typeof(choice.get(outcome)) != TYPE_DICTIONARY:
					continue
				_require_keys(choice[outcome], ["result_text", "effects"], "%s.choices.%s" % [context, outcome], errors)
				_validate_effect_list(choice[outcome].get("effects", []), "%s.choices.%s.effects" % [context, outcome], errors)
			var by_count: Dictionary = choice.get("bySuccesses", {})
			for count in by_count:
				if not String(count).is_valid_int() or typeof(by_count[count]) != TYPE_DICTIONARY:
					errors.append("%s.choices.bySuccesses: '%s' must be a success count mapping to an outcome" % [context, count])
					continue
				_require_keys(by_count[count], ["result_text", "effects"], "%s.choices.bySuccesses.%s" % [context, count], errors)
				_validate_effect_list(by_count[count].get("effects", []), "%s.choices.bySuccesses.%s.effects" % [context, count], errors)
			if typeof(choice["check"]) == TYPE_DICTIONARY:
				_validate_effect_list(choice["check"].get("perSuccess", []), "%s.choices.check.perSuccess" % context, errors)
			_validate_effect_list(choice.get("effects", []), "%s.choices.effects" % context, errors)
			continue
		_require_keys(choice, ["label", "effects", "result_text"], "%s.choices" % context, errors)
		if typeof(choice) != TYPE_DICTIONARY:
			continue
		_validate_effect_list(choice.get("effects", []), "%s.choices.effects" % context, errors)


# Shared by on_complete lists and choice-card effects lists. Recurses into
# "chance" ops' on_success/on_fail sub-lists (M1-LONDON D5) so a bad op
# buried inside a chance branch doesn't sail through unnoticed.
# A fight's optional coach block: lessons by round (non-empty lines),
# allowed move / item ids by round, and beat notes by round keyed
# "<self|other>.<beatLines kind>" (a non-empty line or list of them).
func _validate_coach(coach: Variant, context: String, errors: Array[String]) -> void:
	if coach == null:
		return
	if not coach is Dictionary:
		errors.append("%s: must be an object" % context)
		return
	for round_key in coach.get("lessons", {}).keys():
		if str(coach["lessons"][round_key]).strip_edges() == "":
			errors.append("%s.lessons.%s: must not be empty" % [context, round_key])
	for round_key in coach.get("allowed", {}).keys():
		for id in coach["allowed"][round_key]:
			if not COMBAT_ROUNDS["moves"].has(id) and not COMBAT_ROUNDS["items"].has(id):
				errors.append("%s.allowed.%s: unknown id '%s'" % [context, round_key, id])
	for round_key in coach.get("notes", {}).keys():
		for key in coach["notes"][round_key].keys():
			var parts: PackedStringArray = str(key).split(".")
			if parts.size() != 2 or not parts[0] in ["self", "other"] or not COMBAT_ROUNDS["beatLines"].has(parts[1]):
				errors.append("%s.notes.%s: unknown key '%s'" % [context, round_key, key])
				continue
			var note: Variant = coach["notes"][round_key][key]
			var lines: Array = note if note is Array else [note]
			if lines.is_empty() or lines.any(func(line): return str(line).strip_edges() == ""):
				errors.append("%s.notes.%s.%s: must not be empty" % [context, round_key, key])


# Keys of a start_fight op and of one of its enemy groups. Stat blocks (hp,
# attack, plans...) are start_scripted_fight's alone, so they fail as unknown keys.
const START_FIGHT_KEYS: Array[String] = ["op", "enemies", "win", "lose", "situational", "ally_ids", "kit", "items", "alertWaves", "site_id", "faction_id"]
const START_FIGHT_GROUP_KEYS: Array[String] = ["template", "squad", "count", "guards", "level"]
const START_FIGHT_KIT_MODES: Array[String] = ["none", "guardKit", "custom"]
# Group keys that would give one enemy its own loadout; the kit is shared.
const START_FIGHT_LOADOUT_KEYS: Array[String] = ["kit", "items", "loadout", "inventory", "slots"]


# start_fight: `enemies` is a non-empty list of groups, each exactly one of a
# raidGuards `template` or a factionSquads `squad` (faction id), with a whole
# `count` >= 1 and `level`; `win` / `lose` name cards (an index or a card key).
func _validate_resume_card(script: Dictionary, context: String, errors: Array[String]) -> void:
	var value: Variant = script.get("resumeCard")
	if typeof(value) != TYPE_STRING and typeof(value) != TYPE_FLOAT and typeof(value) != TYPE_INT:
		errors.append("%s: resumeCard must be a card index or key" % context)


func _validate_start_fight(effect: Dictionary, context: String, errors: Array[String]) -> void:
	_require_keys(effect, ["enemies", "win", "lose"], context, errors)
	for key in effect.keys():
		if not START_FIGHT_KEYS.has(key):
			errors.append("%s: start_fight has unknown key '%s' (stat blocks belong to start_scripted_fight)" % [context, key])
	_validate_start_fight_kit(effect, context, errors)
	for key in ["win", "lose"]:
		if effect.has(key) and typeof(effect[key]) != TYPE_STRING and typeof(effect[key]) != TYPE_FLOAT and typeof(effect[key]) != TYPE_INT:
			errors.append("%s: start_fight %s must be a card index or key" % [context, key])
	var groups: Variant = effect.get("enemies")
	if not groups is Array or groups.is_empty():
		errors.append("%s: start_fight enemies must be a non-empty list" % context)
		return
	for i in range(groups.size()):
		var group: Variant = groups[i]
		var where := "%s.enemies[%d]" % [context, i]
		if not group is Dictionary:
			errors.append("%s: must be an object" % where)
			continue
		for key in group.keys():
			if START_FIGHT_LOADOUT_KEYS.has(key):
				errors.append("%s: per-enemy loadouts are not supported ('%s'); set kit on the op" % [where, key])
			elif not START_FIGHT_GROUP_KEYS.has(key):
				errors.append("%s: unknown key '%s' (stat blocks belong to start_scripted_fight)" % [where, key])
		if group.has("guards"):
			if group["guards"] != "vein" or group.has("count") or not group.has("template"):
				errors.append("%s: guards must be \"vein\", with a template and no count" % where)
		elif not group.has("count"):
			errors.append("%s: needs count or guards" % where)
		if group.has("template") == group.has("squad"):
			errors.append("%s: needs exactly one of template or squad" % where)
		elif group.has("template") and not ENEMY_RAID_GUARDS.has(group["template"]):
			errors.append("%s: unknown template '%s'" % [where, group["template"]])
		elif group.has("squad") and not ENEMY_FACTION_SQUADS.has(group["squad"]):
			errors.append("%s: unknown squad faction '%s'" % [where, group["squad"]])
		for key in ["count", "level"]:
			if key == "count" and group.has("guards"):
				continue
			var n: Variant = group.get(key)
			if (typeof(n) != TYPE_INT and typeof(n) != TYPE_FLOAT) or n != floor(n) or n < 1:
				errors.append("%s: %s must be a whole number of at least 1" % [where, key])
		if group.has("level") and typeof(group["level"]) in [TYPE_INT, TYPE_FLOAT] and int(group["level"]) > CombatRounds.level_max():
			errors.append("%s: level above the maximum %d" % [where, CombatRounds.level_max()])


# start_fight kit: `kit` none | guardKit | custom; `custom` needs `items`
# ({ recipe: { "<tier>": qty } }, shared by the whole group), no other mode takes them.
func _validate_start_fight_kit(effect: Dictionary, context: String, errors: Array[String]) -> void:
	var mode: Variant = effect.get("kit", "none")
	if not START_FIGHT_KIT_MODES.has(mode):
		errors.append("%s: start_fight kit must be none, guardKit or custom" % context)
		return
	if mode != "custom":
		if effect.has("items"):
			errors.append("%s: start_fight items only go with kit custom" % context)
		return
	var items: Variant = effect.get("items")
	if not items is Dictionary or items.is_empty():
		errors.append("%s: start_fight kit custom needs a non-empty items map" % context)
		return
	for recipe_key in items:
		var buckets: Variant = items[recipe_key]
		if not RECIPES.has(recipe_key) or not buckets is Dictionary or buckets.is_empty():
			errors.append("%s: start_fight items.%s must be a known recipe with { tier: qty }" % [context, recipe_key])
			continue
		var max_tier: int = RECIPES[recipe_key]["effectPower"].size() - 1
		for tier_key in buckets:
			var qty: Variant = buckets[tier_key]
			if not str(tier_key).is_valid_int() or int(str(tier_key)) < 1 or int(str(tier_key)) > max_tier 					or (typeof(qty) != TYPE_INT and typeof(qty) != TYPE_FLOAT) or qty != floor(qty) or qty < 1:
				errors.append("%s: start_fight items.%s.%s needs a valid tier and a whole qty >= 1" % [context, recipe_key, tier_key])


func _validate_effect_list(effects: Array, context: String, errors: Array[String]) -> void:
	for effect in effects:
		_require_keys(effect, ["op"], context, errors)
		if typeof(effect) != TYPE_DICTIONARY or not effect.has("op"):
			continue
		if not VALID_EFFECT_OPS.has(effect["op"]):
			errors.append("%s: unknown effect op '%s'" % [context, effect["op"]])
			continue
		if effect["op"] == "chance":
			_require_keys(effect, ["p", "on_success", "on_fail"], context, errors)
			_validate_effect_list(effect.get("on_success", []), "%s.chance.on_success" % context, errors)
			_validate_effect_list(effect.get("on_fail", []), "%s.chance.on_fail" % context, errors)
		if effect["op"] == "grant_recipe":
			_require_keys(effect, ["recipe"], context, errors)
		if effect["op"] == "grant_recipe_steps":
			_require_keys(effect, ["recipe", "specificity"], context, errors)
			if effect.has("steps") == effect.has("rung"):
				errors.append("%s: grant_recipe_steps needs exactly one of steps or rung" % context)
		if effect["op"] == "grant_recipe_rung":
			_require_keys(effect, ["recipe", "rung"], context, errors)
			if not RECIPE_KNOWLEDGE.get("rungs", []).has(effect.get("rung")):
				errors.append("%s: grant_recipe_rung has unknown rung '%s'" % [context, effect.get("rung")])
			if effect.has("specificity") and not LAB.get("specificities", []).has(effect["specificity"]):
				errors.append("%s: grant_recipe_rung has unknown specificity '%s'" % [context, effect["specificity"]])
		if effect["op"] == "start_lesson_session":
			_require_keys(effect, ["recipe", "rank"], context, errors)
			if effect.has("hintRung") and not RECIPE_KNOWLEDGE.get("rungs", []).has(effect["hintRung"]):
				errors.append("%s: start_lesson_session has unknown hintRung '%s'" % [context, effect["hintRung"]])
		if effect["op"] == "start_scripted_fight":
			_require_keys(effect, ["script"], context, errors)
			if effect.get("script") is Dictionary:
				_require_keys(effect["script"], ["enemies", "resumeCard"], "%s.script" % context, errors)
				_validate_resume_card(effect["script"], "%s.script" % context, errors)
				# The Rewind lock is optional, but comes whole: lock, prompt and post.
				var lock_keys := ["lockBelowHp", "prompt", "post"]
				if lock_keys.any(func(k): return effect["script"].has(k)):
					_require_keys(effect["script"], lock_keys, "%s.script" % context, errors)
				if effect["script"].has("practice") and typeof(effect["script"]["practice"]) != TYPE_BOOL:
					errors.append("%s.script: practice must be true or false" % context)
				_validate_coach(effect["script"].get("coach"), "%s.script.coach" % context, errors)
		if effect["op"] == "start_fight":
			_validate_start_fight(effect, context, errors)
		if effect["op"] == "start_home_raid_combat" and effect.has("pearlLock"):
			if effect["pearlLock"] is Dictionary:
				_require_keys(effect["pearlLock"], ["item", "rounds", "prompt"], "%s.pearlLock" % context, errors)
				if effect["pearlLock"].has("rounds") and (not (effect["pearlLock"]["rounds"] is int or effect["pearlLock"]["rounds"] is float) or int(effect["pearlLock"]["rounds"]) < 1):
					errors.append("%s.pearlLock: rounds must be a whole number of at least 1" % context)
			else:
				errors.append("%s: pearlLock must be an object" % context)
		if effect["op"] == "start_demo_fight":
			_require_keys(effect, ["script"], context, errors)
			if effect.get("script") is Dictionary:
				_require_keys(effect["script"], ["enemies", "allies", "rounds", "resumeCard"], "%s.script" % context, errors)
				_validate_resume_card(effect["script"], "%s.script" % context, errors)
				_validate_coach(effect["script"].get("coach"), "%s.script.coach" % context, errors)
		if effect["op"] == "resolve_home_raid" and not ["win", "loss"].has(effect.get("outcome")):
			errors.append("%s: resolve_home_raid outcome must be 'win' or 'loss'" % context)


# M1-LONDON D5's deck filter metadata: district (or "any"), weight,
# excludeIfFlag (nullable), barometerState (nullable, reserved plumbing).
func _validate_deck_entry(deck: Dictionary, context: String, errors: Array[String]) -> void:
	_require_keys(deck, ["district", "weight", "excludeIfFlag", "barometerState"], context, errors)
	if typeof(deck) != TYPE_DICTIONARY:
		return
	var district: Variant = deck.get("district")
	if district != "any" and not CANONICAL_DISTRICT_IDS.has(district):
		errors.append("%s: district '%s' is neither 'any' nor a known district" % [context, district])


# data/objectives.json -- Objectives.refresh()'s canonical evaluator
# types, each with its own fixed param schema. flag_true takes no params
# (complete once completeFlag is true, the tutorial chain's shape); other
# types inspect world/faction/vein state.
const OBJECTIVE_TYPES: Array[String] = [
	"sites_discovered_matching", "traded_with_faction", "supplied_to_contact", "vein_sold_to_faction", "vein_growth_above", "flag_true",
	"alarm_defend_wins", "faction_vein_seeded_count", "items_crafted_set", "contracts_completed", "all_of",
	"template_periods_completed", "recipe_known",
	"auto_sold_units", "ore_held_for_quote", "dial_seeded",
]
const OBJECTIVE_TYPE_PARAMS: Dictionary = {
	"sites_discovered_matching": ["requireEachOreType", "minTier", "unclaimed"],
	"traded_with_faction": ["factionId", "oreType", "qty", "minTransactions"],
	"supplied_to_contact": ["contactId", "factionId", "oreType", "qty"],
	"vein_sold_to_faction": ["factionId", "oreType"],
	"vein_growth_above": ["veinIdStatePath", "threshold"],
	"flag_true": [],
	"alarm_defend_wins": ["minCount"],
	"faction_vein_seeded_count": ["factionId", "minCount"],
	"items_crafted_set": ["recipeKeys", "minEach"],
	"contracts_completed": ["minCount"],
	"all_of": ["conditions"],
	"template_periods_completed": ["templateId", "minCount"],
	"recipe_known": ["recipe"],
	"auto_sold_units": ["minCount"],
	"ore_held_for_quote": ["oreType", "qtyFlag"],
	"dial_seeded": [],
}
# Live condition kinds (Objectives.condition_met()) for all_of and
# activateIf, each with its required keys beside "kind"; all_of entries
# also need the ToDo checklist "label".
const OBJECTIVE_CONDITION_KEYS: Dictionary = {
	"contact_skill": ["contactId", "skill", "minLevel"],
	"home_room": ["roomId"],
	"recipe_known": ["recipe"],
}


func _validate_objectives(objectives: Dictionary, factions: Dictionary, ore_types: Dictionary, site_tier_order: Array, recipes: Dictionary, story_actions: Dictionary, errors: Array[String]) -> void:
	for key in objectives.keys():
		var entry = objectives[key]
		_require_keys(entry, ["id", "title", "detail", "type", "params", "activateFlag", "completeFlag", "questline"], "objectives.%s" % key, errors)
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		if entry.get("id") != key:
			errors.append("objectives.%s: id field '%s' does not match key" % [key, entry.get("id")])
		# activateFlag may be null -- active from game start (the tutorial
		# chain's first checkpoint). Every other objective needs a real flag name.
		if entry.has("activateFlag") and entry["activateFlag"] != null and typeof(entry["activateFlag"]) != TYPE_STRING:
			errors.append("objectives.%s: activateFlag must be a string or null" % key)
		if entry.has("completeFlag") and typeof(entry["completeFlag"]) != TYPE_STRING:
			errors.append("objectives.%s: completeFlag must be a string" % key)
		# Optional activateIf: one live condition (Objectives.condition_met())
		# the objective also needs before it activates.
		if entry.has("activateIf"):
			var activate_if: Variant = entry["activateIf"]
			var if_kind = activate_if.get("kind") if typeof(activate_if) == TYPE_DICTIONARY else null
			if not OBJECTIVE_CONDITION_KEYS.has(if_kind):
				errors.append("objectives.%s: activateIf has unknown condition kind '%s'" % [key, if_kind])
			else:
				for cond_key in OBJECTIVE_CONDITION_KEYS[if_kind]:
					if not activate_if.has(cond_key):
						errors.append("objectives.%s: activateIf '%s' missing '%s'" % [key, if_kind, cond_key])
		if entry.has("questline") and (typeof(entry["questline"]) != TYPE_STRING or entry["questline"].is_empty()):
			errors.append("objectives.%s: questline must be a non-empty string" % key)
		# Optional day-gated title override for systems/todo.gd's
		# _display_text() -- either both fields are present or neither is.
		if entry.has("earlyTitle") != entry.has("earlyTitleBeforeDay"):
			errors.append("objectives.%s: earlyTitle and earlyTitleBeforeDay must be set together" % key)
		elif entry.has("earlyTitle"):
			if typeof(entry["earlyTitle"]) != TYPE_STRING:
				errors.append("objectives.%s: earlyTitle must be a string" % key)
			if not (entry["earlyTitleBeforeDay"] is float or entry["earlyTitleBeforeDay"] is int):
				errors.append("objectives.%s: earlyTitleBeforeDay must be a number" % key)
		# Optional Story-row destinations (systems/daily_brief.gd): each names
		# a daily_brief.storyActions target; early* pairs with the early title.
		for action_key in ["briefAction", "earlyBriefAction"]:
			if not entry.has(action_key):
				continue
			var brief_action: Variant = entry[action_key]
			if typeof(brief_action) != TYPE_DICTIONARY or not story_actions.has(brief_action.get("to")):
				errors.append("objectives.%s.%s: 'to' must be one of %s" % [key, action_key, story_actions.keys()])
			elif brief_action["to"] == "thread" and typeof(brief_action.get("contactId")) != TYPE_STRING:
				errors.append("objectives.%s.%s: thread needs a contactId" % [key, action_key])
		if entry.has("earlyBriefAction") and not entry.has("earlyTitle"):
			errors.append("objectives.%s: earlyBriefAction needs earlyTitle" % key)

		var obj_type = entry.get("type")
		if not OBJECTIVE_TYPES.has(obj_type):
			errors.append("objectives.%s: unknown type '%s'" % [key, obj_type])
			continue

		var params = entry.get("params")
		if typeof(params) != TYPE_DICTIONARY:
			errors.append("objectives.%s: params must be an object" % key)
			continue
		for required_param in OBJECTIVE_TYPE_PARAMS[obj_type]:
			if not params.has(required_param):
				errors.append("objectives.%s: type '%s' missing param '%s'" % [key, obj_type, required_param])

		match obj_type:
			"all_of":
				for condition in params.get("conditions", []):
					var cond_kind = condition.get("kind") if typeof(condition) == TYPE_DICTIONARY else null
					if not OBJECTIVE_CONDITION_KEYS.has(cond_kind):
						errors.append("objectives.%s: unknown condition kind '%s'" % [key, cond_kind])
						continue
					for cond_key in OBJECTIVE_CONDITION_KEYS[cond_kind] + ["label"]:
						if not condition.has(cond_key):
							errors.append("objectives.%s: condition '%s' missing '%s'" % [key, cond_kind, cond_key])
			"sites_discovered_matching":
				for ore_key in params.get("requireEachOreType", []):
					if not ore_types.is_empty() and not ore_types.has(ore_key):
						errors.append("objectives.%s: requireEachOreType '%s' is not a known ore type" % [key, ore_key])
				var min_tier = params.get("minTier")
				if not site_tier_order.is_empty() and not site_tier_order.has(min_tier):
					errors.append("objectives.%s: minTier '%s' is not a known site tier" % [key, min_tier])
			"traded_with_faction", "vein_sold_to_faction":
				var faction_id = params.get("factionId")
				if not factions.is_empty() and not factions.has(faction_id):
					errors.append("objectives.%s: factionId '%s' is not a known faction" % [key, faction_id])
				var ore_key = params.get("oreType")
				if not ore_types.is_empty() and not ore_types.has(ore_key):
					errors.append("objectives.%s: oreType '%s' is not a known ore type" % [key, ore_key])
			"ore_held_for_quote":
				var quote_ore = params.get("oreType")
				if not ore_types.is_empty() and not ore_types.has(quote_ore):
					errors.append("objectives.%s: oreType '%s' is not a known ore type" % [key, quote_ore])
				if typeof(params.get("qtyFlag")) != TYPE_STRING:
					errors.append("objectives.%s: qtyFlag must be a string" % key)
			"vein_growth_above":
				if typeof(params.get("veinIdStatePath")) != TYPE_STRING:
					errors.append("objectives.%s: veinIdStatePath must be a string" % key)
			"faction_vein_seeded_count":
				var seed_faction_id = params.get("factionId")
				if not factions.is_empty() and not factions.has(seed_faction_id):
					errors.append("objectives.%s: factionId '%s' is not a known faction" % [key, seed_faction_id])
			"recipe_known":
				if not recipes.is_empty() and not recipes.has(params.get("recipe")):
					errors.append("objectives.%s: recipe '%s' is not a known recipe" % [key, params.get("recipe")])
			"items_crafted_set":
				var recipe_keys = params.get("recipeKeys")
				if typeof(recipe_keys) != TYPE_ARRAY or recipe_keys.is_empty():
					errors.append("objectives.%s: recipeKeys must be a non-empty array" % key)
				elif not recipes.is_empty():
					for recipe_key in recipe_keys:
						if not recipes.has(recipe_key):
							errors.append("objectives.%s: recipeKeys '%s' is not a known recipe" % [key, recipe_key])


func _require_keys(entry: Dictionary, keys: Array, context: String, errors: Array[String]) -> void:
	if typeof(entry) != TYPE_DICTIONARY:
		errors.append("%s: expected a Dictionary, got %s" % [context, type_string(typeof(entry))])
		return
	for key in keys:
		if not entry.has(key):
			errors.append("%s: missing required key '%s'" % [context, key])


# ── file loading ──────────────────────────────────────────────────────

# DirAccess reads res:// through Godot's packed resource filesystem, not
# the OS filesystem -- works the same in editor, headless, and exported builds.
func _list_event_ids() -> Array[String]:
	var ids: Array[String] = []
	var dir := DirAccess.open("res://data/events/")
	if dir == null:
		_load_errors.append("Could not open directory: res://data/events/")
		return ids
	dir.list_dir_begin()
	var file_name := dir.get_next()
	while file_name != "":
		if not dir.current_is_dir() and file_name.ends_with(".json"):
			ids.append(file_name.get_basename())
		file_name = dir.get_next()
	dir.list_dir_end()
	ids.sort()
	return ids


# ResourceLoader.list_directory() lists the resource filesystem, so it sees
# the folders in an exported pack too, where res:// holds .import/.remap
# entries instead of raw PNGs.
func _scan_territorial_variants() -> void:
	TERRITORIAL_VARIANTS = []
	if not DirAccess.dir_exists_absolute(TERRITORIAL_VARIANT_ROOT):
		_load_errors.append("Could not open directory: %s" % TERRITORIAL_VARIANT_ROOT)
		return
	TERRITORIAL_VARIANTS = ordered_territorial_variants(ResourceLoader.list_directory(TERRITORIAL_VARIANT_ROOT))


# A listing entry's variant key ("territorial2/", "territorial2.remap" ->
# "territorial2"), or "" when the name isn't territorial<integer>.
static func territorial_variant_key(entry: String) -> String:
	var name := entry.trim_suffix("/").trim_suffix(".remap").trim_suffix(".import")
	var pattern := RegEx.create_from_string("^territorial\\d+$")
	return name if pattern.search(name) != null else ""


static func ordered_territorial_variants(entries: PackedStringArray) -> Array[String]:
	var keys: Array[String] = []
	for entry in entries:
		var key := territorial_variant_key(entry)
		if not key.is_empty() and not keys.has(key):
			keys.append(key)
	keys.sort_custom(func(a: String, b: String) -> bool: return int(a.trim_prefix("territorial")) < int(b.trim_prefix("territorial")))
	return keys


# COMBAT_VISUALS.templates plus one built entry per TERRITORIAL_VARIANTS key
# (a hand-written templates entry of the same key wins). Nothing is built
# when the manifest carries no "territorialVariant" spec.
func combat_templates() -> Dictionary:
	var templates: Dictionary = COMBAT_VISUALS.get("templates", {}).duplicate()
	if not COMBAT_VISUALS.has("territorialVariant"):
		return templates
	for key in TERRITORIAL_VARIANTS:
		if not templates.has(key):
			templates[key] = territorial_variant_template(key)
	return templates


# One variant's template entry in the `images` form combat_stage.gd loads.
# A pose, or one attack variant, whose files aren't all present is left
# empty, so the stage's usual per-pose fallback applies.
func territorial_variant_template(key: String) -> Dictionary:
	var poses: Dictionary = COMBAT_VISUALS.get("territorialVariant", {}).get("poses", {})
	var template: Dictionary = {}
	for pose in poses.keys():
		var pose_spec: Dictionary = poses[pose]
		if pose_spec.has("variants"):
			var variants: Array = []
			for variant_spec in pose_spec["variants"]:
				var built := _territorial_pose(key, variant_spec)
				if not built.is_empty():
					variants.append(built)
			template[pose] = { "variants": variants }
		else:
			template[pose] = _territorial_pose(key, pose_spec)
	return template


func _territorial_pose(key: String, pose_spec: Dictionary) -> Dictionary:
	var images: Array = []
	for stem in pose_spec.get("files", []):
		var path := "%s%s/%s_%s.png" % [TERRITORIAL_VARIANT_ROOT, key, key, stem]
		if not ResourceLoader.exists(path):
			return {}
		images.append(path)
	return { "images": images, "fps": float(pose_spec.get("fps", 0.0)) }


# `table` is purely for error messages, so a missing/broken file's error
# names the table it was meant to fill, not just its path.
func _load_json(path: String, table: String = "") -> Dictionary:
	var tag: String = " (table '%s')" % table if not table.is_empty() else ""
	if not FileAccess.file_exists(path):
		_load_errors.append("Missing data file: %s%s" % [path, tag])
		return {}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		_load_errors.append("Could not open data file: %s (error %d)%s" % [path, FileAccess.get_open_error(), tag])
		return {}
	var text := file.get_as_text()
	var parsed = JSON.parse_string(text)
	if parsed == null:
		_load_errors.append("Failed to parse JSON: %s%s" % [path, tag])
		return {}
	if typeof(parsed) != TYPE_DICTIONARY:
		_load_errors.append("Expected a JSON object at top level: %s%s" % [path, tag])
		return {}
	return _normalize_numbers(parsed)


# JSON.parse_string() returns every number as a float, but int vs. float
# is load-bearing once it's in GameState's pure state tree (deep-equality
# save/load checks, id lookups that str() a key -- "1.0" isn't "1").
# Normalize once here: any float with no fractional part becomes int;
# genuinely-fractional fields (baseSuccess, raidBaseChance, etc.) stay float.
func _normalize_numbers(value: Variant) -> Variant:
	match typeof(value):
		TYPE_DICTIONARY:
			var result := {}
			for key in (value as Dictionary).keys():
				result[key] = _normalize_numbers(value[key])
			return result
		TYPE_ARRAY:
			var result := []
			for item in value as Array:
				result.append(_normalize_numbers(item))
			return result
		TYPE_FLOAT:
			var f: float = value
			if f == floor(f):
				return int(f)
			return f
		_:
			return value
