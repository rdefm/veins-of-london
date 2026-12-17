class_name FactionSim
extends RefCounted

# Faction holdings: the real stock every faction shop sells from and buys
# into (spec biz-act2-faction-economy §Faction shops, §State). Static funcs
# over GameState.state; touches no Nodes.
#
# factions[id].holdings = { "ore": { oreType: int }, "items": { recipeKey: { "<tier>": int } } }
# Item tier keys are stringified like player.inventory; absent = 0.


static func new_holdings() -> Dictionary:
	return { "ore": {}, "items": {} }


# Placeholder starting stock from factions.json `startingHoldings`; items
# file under tier 1.
static func starting_holdings(faction_id: String) -> Dictionary:
	var holdings := new_holdings()
	var seed: Dictionary = GameData.FACTIONS[faction_id].get("startingHoldings", {})
	for ore_type in seed.get("ore", {}):
		holdings["ore"][ore_type] = int(seed["ore"][ore_type])
	for recipe_key in seed.get("items", {}):
		holdings["items"][recipe_key] = { "1": int(seed["items"][recipe_key]) }
	return holdings


static func _holdings(faction_id: String) -> Dictionary:
	return GameState.state["factions"][faction_id]["holdings"]


static func ore_held(faction_id: String, ore_type: String) -> int:
	return int(_holdings(faction_id)["ore"].get(ore_type, 0))


static func item_held(faction_id: String, recipe_key: String) -> int:
	var total := 0
	for count in _holdings(faction_id)["items"].get(recipe_key, {}).values():
		total += int(count)
	return total


static func held(faction_id: String, kind: String, item_type: String) -> int:
	return ore_held(faction_id, item_type) if kind == "ore" else item_held(faction_id, item_type)


# Items assigned to this faction's vein kits (allocate_kits); reserved from
# everyday consumption and shop sales, spent only by kit burns.
static func item_reserved(faction_id: String, recipe_key: String) -> int:
	var total := 0
	for site in GameState.state["world"]["sites"]:
		var vein: Variant = site["factionVein"]
		if vein != null and vein["factionId"] == faction_id:
			total += int(vein.get("kit", {}).get(recipe_key, 0))
	return total


# What a faction will sell: all its ore, but only its unreserved items, and
# nothing under its war target (war_target), nothing it is withholding
# (FactionAI escalation) or holding in the Conclave
# stabiliser stockpile (FactionAI.stockpile_held) or a Conclave position
# (FactionAI.position_held).
static func for_sale(faction_id: String, kind: String, item_type: String) -> int:
	if FactionAI.is_withholding(faction_id, kind, item_type):
		return 0
	var free: int = ore_held(faction_id, item_type) if kind == "ore" else item_held(faction_id, item_type) - item_reserved(faction_id, item_type)
	free -= FactionAI.stockpile_held(faction_id, kind, item_type) + FactionAI.position_held(faction_id, kind, item_type)
	if kind != "ore":
		free = mini(free, item_held(faction_id, item_type) - war_target(faction_id, item_type))
	return maxi(0, free)


# The holding of a raid-kit item a faction at war keeps up (factions.json
# `warTargets`, R§1.8); 0 at peace.
static func war_target(faction_id: String, recipe_key: String) -> int:
	return TickMemo.get_or("FactionSim|war_target|%s|%s" % [faction_id, recipe_key], func() -> int: return _war_target(faction_id, recipe_key))


static func _war_target(faction_id: String, recipe_key: String) -> int:
	if FactionAI.wars_of(faction_id).is_empty():
		return 0
	return int(GameData.FACTIONS[faction_id].get("warTargets", {}).get(recipe_key, 0))


static func add_ore(faction_id: String, ore_type: String, qty: int) -> void:
	var ore: Dictionary = _holdings(faction_id)["ore"]
	ore[ore_type] = int(ore.get(ore_type, 0)) + qty


# Clamps at zero; callers check ore_held() first.
static func take_ore(faction_id: String, ore_type: String, qty: int) -> void:
	var ore: Dictionary = _holdings(faction_id)["ore"]
	ore[ore_type] = maxi(0, int(ore.get(ore_type, 0)) - qty)


static func add_item(faction_id: String, recipe_key: String, tier: int, qty: int) -> void:
	var items: Dictionary = _holdings(faction_id)["items"]
	if not (items.get(recipe_key) is Dictionary):
		items[recipe_key] = {}
	var buckets: Dictionary = items[recipe_key]
	var key := str(maxi(tier, 1))
	buckets[key] = int(buckets.get(key, 0)) + qty


# Removes up to qty, highest tier first (§Ticketing decisions "Item tier").
# Returns what came out as [{ tier:int, qty:int }, ...], highest tier first.
static func take_items(faction_id: String, recipe_key: String, qty: int) -> Array:
	var buckets: Dictionary = _holdings(faction_id)["items"].get(recipe_key, {})
	var tier_keys: Array = buckets.keys()
	tier_keys.sort_custom(func(a, b): return int(a) > int(b))
	var taken: Array = []
	var remaining := qty
	for tier_key in tier_keys:
		if remaining <= 0:
			break
		var take: int = mini(int(buckets[tier_key]), remaining)
		if take <= 0:
			continue
		buckets[tier_key] = int(buckets[tier_key]) - take
		remaining -= take
		taken.append({ "tier": int(tier_key), "qty": take })
	for tier_key in buckets.keys().duplicate():
		if int(buckets[tier_key]) <= 0:
			buckets.erase(tier_key)
	return taken


# ── Weakening floor (spec biz-act2-rivalry-diplomacy §Floor) ─────────────
# Severely weakened: at most factionFloor.weakMaxVeins veins AND resources
# under weakCashBelow. While weak, its prunes yield × pruneYieldMult and its
# craft chance gains craftChanceBonus (the last-resort production bonus).
static func is_weak(faction_id: String) -> bool:
	var cfg: Dictionary = GameData.FACTION_FLOOR
	return Sites.sites_with_faction_vein(faction_id).size() <= int(cfg["weakMaxVeins"]) \
		and int(GameState.state["factions"][faction_id]["resources"]) < int(cfg["weakCashBelow"])


# ── Vein tending and pruning (spec §Vein tending and pruning) ────────────
# Rollover step: each faction spends fieldwork.actionsPerBlock ×
# BLOCKS_PER_DAY actions, at most one per vein. Tends go first, to veins
# at/under fieldwork.tendAtOrBelow, lowest growth first (a vein parked at
# neutral never drifts, so 50 still needs a tend): a get_cult_chance roll at
# cultivateSkill, then the player's cultivate gain. Leftover actions prune
# veins at factionPruneThreshold+, highest growth first -- except the
# maturing_vein(), left to grow until it levels up -- cutting
# cultivate_max_gain × pruneDepthMult but never below pruneFloor; the
# player's prune yield (× pruneYieldMult while is_weak) lands in holdings
# and the faction's ore share.
static func tend_and_prune() -> void:
	var veins_by_faction := {}
	for site in GameState.state["world"]["sites"]:
		var vein: Variant = site["factionVein"]
		if vein == null:
			continue
		if not veins_by_faction.has(vein["factionId"]):
			veins_by_faction[vein["factionId"]] = []
		veins_by_faction[vein["factionId"]].append(vein)
	for faction_id in GameData.FACTIONS:
		_tend_and_prune_faction(faction_id, veins_by_faction.get(faction_id, []))


static func _tend_and_prune_faction(faction_id: String, veins: Array) -> void:
	var data: Dictionary = GameData.FACTIONS[faction_id]
	var fieldwork: Dictionary = data["fieldwork"]
	var skill: int = data["cultivateSkill"]
	var budget: int = int(fieldwork["actionsPerBlock"]) * TimeSystem.BLOCKS_PER_DAY + borrow_actions(faction_id)
	var acted := {}

	var to_tend: Array = veins.filter(func(v): return v["growth"] <= fieldwork["tendAtOrBelow"])
	to_tend.sort_custom(func(a, b): return _growth_order(a, b, true))
	for vein in to_tend:
		if budget <= 0:
			return
		budget -= 1
		acted[vein["id"]] = true
		if Rng.chance(Cultivating.get_cult_chance(skill)):
			_tend(vein, skill)

	var maturing: Variant = maturing_vein(veins)
	var spared: String = maturing["id"] if maturing != null else ""
	var to_prune: Array = veins.filter(func(v): return not acted.has(v["id"]) and v["id"] != spared and v["growth"] >= GameData.VEIN_GROWTH["factionPruneThreshold"])
	to_prune.sort_custom(func(a, b): return _growth_order(a, b, false))
	var max_depth: int = Cultivating.cultivate_max_gain(skill) * int(fieldwork["pruneDepthMult"])
	var yield_mult: float = float(GameData.FACTION_FLOOR["pruneYieldMult"]) if is_weak(faction_id) else 1.0
	for vein in to_prune:
		if budget <= 0:
			return
		var depth: int = mini(max_depth, vein["growth"] - int(fieldwork["pruneFloor"]))
		if depth <= 0:
			continue
		budget -= 1
		_prune(faction_id, vein, depth, yield_mult)


# Rollover step: each faction holding Root Feed applies one to its
# lowest-growth vein not already fed, up to VEIN_GROWTH.factionRootFeedPerDay
# a day. Takes the lowest tier worth days; no other item is ever applied.
static func feed_veins() -> void:
	var limit: int = int(GameData.VEIN_GROWTH["factionRootFeedPerDay"])
	for faction_id in GameData.FACTIONS:
		var veins: Array = []
		for site in GameState.state["world"]["sites"]:
			var vein: Variant = site["factionVein"]
			if vein != null and vein["factionId"] == faction_id and not Cultivating.boost_active(vein, Cultivating.ROOT_FEED):
				veins.append(vein)
		veins.sort_custom(func(a, b): return _growth_order(a, b, true))
		for vein in veins.slice(0, limit):
			var tier := _lowest_useful_feed_tier(faction_id)
			if tier < 0:
				break
			take_item_at_tier(faction_id, Cultivating.ROOT_FEED, tier)
			Cultivating.record_boost(vein, Cultivating.ROOT_FEED, tier)


# Rollover step: each faction holding Good Year applies its highest tier to
# unboosted veins, up to factionBoosts.goodYear.perDay a day.
const BORROWED_TIME := "borrowedTime"


static func apply_good_year() -> void:
	var cfg: Dictionary = GameData.VEIN_GROWTH["factionBoosts"]["goodYear"]
	for faction_id in GameData.FACTIONS:
		var veins: Array = []
		for site in GameState.state["world"]["sites"]:
			var vein: Variant = site["factionVein"]
			if vein != null and vein["factionId"] == faction_id and not Cultivating.boost_active(vein, Cultivating.GOOD_YEAR):
				veins.append(vein)
		veins.sort_custom(func(a, b): return _growth_order(a, b, false))
		for vein in veins.slice(0, int(cfg["perDay"])):
			var tier := _highest_held_tier(faction_id, Cultivating.GOOD_YEAR)
			if tier < 0:
				break
			take_item_at_tier(faction_id, Cultivating.GOOD_YEAR, tier)
			Cultivating.record_boost(vein, Cultivating.GOOD_YEAR, tier)


# Spends up to factionBoosts.borrowedTime.perDay Borrowed Time (highest tier
# first); each adds extraActions to the faction's fieldwork budget today.
static func borrow_actions(faction_id: String) -> int:
	var cfg: Dictionary = GameData.VEIN_GROWTH["factionBoosts"]["borrowedTime"]
	var extra := 0
	for i in int(cfg["perDay"]):
		var tier := _highest_held_tier(faction_id, BORROWED_TIME)
		if tier < 0:
			break
		take_item_at_tier(faction_id, BORROWED_TIME, tier)
		extra += int(cfg["extraActions"])
	return extra


static func _highest_held_tier(faction_id: String, recipe_key: String) -> int:
	var best := -1
	for tier_key in _holdings(faction_id)["items"].get(recipe_key, {}):
		var tier := int(tier_key)
		if int(_holdings(faction_id)["items"][recipe_key][tier_key]) > 0 and tier >= 1 and tier > best:
			best = tier
	return best


# Units of a boost item (goodYear, borrowedTime) the faction wants on hand:
# owned veins × factionBoosts[item].wantPerVein.
static func boost_want(faction_id: String, recipe_key: String) -> int:
	return TickMemo.get_or("FactionSim|boost_want|%s|%s" % [faction_id, recipe_key], func() -> int: return _boost_want(faction_id, recipe_key))


static func _boost_want(faction_id: String, recipe_key: String) -> int:
	var cfg: Dictionary = GameData.VEIN_GROWTH["factionBoosts"].get(recipe_key, {})
	if cfg.is_empty():
		return 0
	var owned := 0
	for site in GameState.state["world"]["sites"]:
		var vein: Variant = site["factionVein"]
		if vein != null and vein["factionId"] == faction_id:
			owned += 1
	return roundi(owned * float(cfg["wantPerVein"]))


# Root Feed the faction wants on hand: owned veins × wantDays × wantMult,
# capped at wantCap. Counts owned (not unfed) veins so it holds steady as
# veins are fed.
static func root_feed_want(faction_id: String) -> int:
	return TickMemo.get_or("FactionSim|root_feed_want|%s" % faction_id, func() -> int: return _root_feed_want(faction_id))


static func _root_feed_want(faction_id: String) -> int:
	var owned := 0
	for site in GameState.state["world"]["sites"]:
		var vein: Variant = site["factionVein"]
		if vein != null and vein["factionId"] == faction_id:
			owned += 1
	var want: float = owned * float(GameData.VEIN_GROWTH["wantDays"]) * float(GameData.FACTIONS[faction_id].get("wantMult", 0.0))
	return mini(int(GameData.VEIN_GROWTH["wantCap"]), roundi(want))


# Lowest held Root Feed tier worth more than 0 days, or -1.
static func _lowest_useful_feed_tier(faction_id: String) -> int:
	var lowest := -1
	for tier_key in _holdings(faction_id)["items"].get(Cultivating.ROOT_FEED, {}):
		var tier := int(tier_key)
		if int(_holdings(faction_id)["items"][Cultivating.ROOT_FEED][tier_key]) > 0 and Cultivating.boost_days_for(Cultivating.ROOT_FEED, tier) > 0 and (lowest < 0 or tier < lowest):
			lowest = tier
	return lowest


static func take_item_at_tier(faction_id: String, recipe_key: String, tier: int) -> void:
	var buckets: Dictionary = _holdings(faction_id)["items"][recipe_key]
	var key := str(tier)
	buckets[key] = int(buckets[key]) - 1
	if int(buckets[key]) <= 0:
		buckets.erase(key)


# The one vein a faction leaves unpruned so it can grow past
# developmentThreshold and level up: of its veins below their level cap, the
# highest growth (tie: siteId). null once every vein is at its cap.
static func maturing_vein(veins: Array) -> Variant:
	var below_cap: Array = veins.filter(func(v): return int(v.get("level", 1)) < Cultivating.level_cap(v))
	if below_cap.is_empty():
		return null
	below_cap.sort_custom(func(a, b): return _growth_order(a, b, false))
	return below_cap[0]


# Ties break on siteId so the order never depends on site-list position.
static func _growth_order(a: Dictionary, b: Dictionary, ascending: bool) -> bool:
	if a["growth"] != b["growth"]:
		return a["growth"] < b["growth"] if ascending else a["growth"] > b["growth"]
	return str(a.get("siteId", "")) < str(b.get("siteId", ""))


static func _tend(vein: Dictionary, skill: int) -> void:
	var vein_ceiling: int = Cultivating.ceiling(vein)
	var growth_before: int = vein["growth"]
	vein["growth"] = clampi(growth_before + Cultivating.cultivate_gain(skill, growth_before, vein_ceiling), 0, vein_ceiling)
	if vein["growth"] < vein_ceiling:
		vein["rampantDays"] = 0
	Cultivating.apply_growth_change(vein, growth_before)


static func _prune(faction_id: String, vein: Dictionary, depth: int, yield_mult: float) -> void:
	var amount: int = roundi(Cultivating.roll_prune_yield(vein, depth) * yield_mult)
	var growth_before: int = vein["growth"]
	vein["growth"] = Cultivating.prune_resulting_growth(vein, depth)
	vein["rampantDays"] = 0
	Cultivating.apply_growth_change(vein, growth_before)
	add_ore(faction_id, vein["oreType"], amount)
	Shares.record_ore(faction_id, vein["oreType"], amount)


# A successful ore-taking raid (R§3.12): a hard harvest (pruneHardDepth) of
# vein, whoever owns it, the whole yield landing in raider_id's holdings.
# Returns the units taken.
static func raid_harvest(raider_id: String, vein: Dictionary) -> int:
	var depth: int = GameData.VEIN_GROWTH["pruneHardDepth"]
	var amount: int = Cultivating.roll_prune_yield(vein, depth)
	amount = amount * (100 - Cultivating.raid_loss_cut_pct(vein)) / 100  # Deadweight
	var growth_before: int = vein["growth"]
	vein["growth"] = Cultivating.prune_resulting_growth(vein, depth)
	vein["rampantDays"] = 0
	Cultivating.apply_growth_change(vein, growth_before)
	add_ore(raider_id, vein["oreType"], amount)
	return amount


# ── Crafting toward target (spec §Crafting) ───────────────────────────────
# Target holding per crafted item = weekly `consumes` + craftTargets kitUse
# + sellQuota, raised to war_target while at war. Rollover step: each faction walks its `crafts` in data order
# and makes up to (target − held) attempts per item, stopping when its ore
# can't cover calc_cost at craftSkill. Every attempt spends its ore; a
# success (faction_craft_chance at craftSkill) files one item at tier
# craftSkill and credits the faction's crafting share by ingredient weight.
static func craft_target(faction_id: String, recipe_key: String) -> int:
	return TickMemo.get_or("FactionSim|craft_target|%s|%s" % [faction_id, recipe_key], func() -> int: return _craft_target(faction_id, recipe_key))


static func _craft_target(faction_id: String, recipe_key: String) -> int:
	var data: Dictionary = GameData.FACTIONS[faction_id]
	var split: Dictionary = data.get("craftTargets", {}).get(recipe_key, {})
	var target: int = int(data.get("consumes", {}).get(recipe_key, 0)) + int(split.get("kitUse", 0)) + int(split.get("sellQuota", 0))
	if recipe_key == Cultivating.ROOT_FEED:
		target += root_feed_want(faction_id)
	else:
		target += boost_want(faction_id, recipe_key)
	return maxi(target, war_target(faction_id, recipe_key)) + _war_prep_stock(faction_id, recipe_key)


static func _war_prep_stock(faction_id: String, recipe_key: String) -> int:
	return TickMemo.get_or("FactionSim|war_prep|%s|%s" % [faction_id, recipe_key], func() -> int: return FactionAI.war_prep_stock(faction_id, recipe_key))


static func craft() -> void:
	for faction_id in GameData.FACTIONS:
		for recipe_key in GameData.FACTIONS[faction_id].get("crafts", []):
			_craft_toward_target(faction_id, recipe_key)
		_craft_outside(faction_id)


# faction_craft_chance at craftSkill, plus factionFloor.craftChanceBonus
# (capped at 1) while the faction is_weak().
static func craft_chance(faction_id: String, recipe_key: String) -> float:
	var chance := Crafting.faction_craft_chance(recipe_key, int(GameData.FACTIONS[faction_id]["craftSkill"]))
	if is_weak(faction_id):
		chance = minf(1.0, chance + float(GameData.FACTION_FLOOR["craftChanceBonus"]))
	return chance


static func _craft_toward_target(faction_id: String, recipe_key: String) -> void:
	var skill: int = GameData.FACTIONS[faction_id]["craftSkill"]
	var costs: Dictionary = Crafting.calc_cost_shared(recipe_key, skill)
	var gap: int = craft_target(faction_id, recipe_key) - item_held(faction_id, recipe_key)
	var chance := craft_chance(faction_id, recipe_key)
	for i in gap:
		if not _can_cover(faction_id, costs):
			return
		for ore_type in costs:
			take_ore(faction_id, ore_type, costs[ore_type])
		if Rng.chance(chance):
			add_item(faction_id, recipe_key, skill, 1)
			Shares.record_craft(faction_id, costs)


# Opportunistic outside crafting (market.json outsideCraft): after its own
# crafts, a faction above walletFloor ranks the goods outside_craft_eligible to
# it by margin (London quote minus its ore at London quotes), buys the missing
# ore through the maxBuyMult gate and crafts at craftSkill - tierPenalty, up to
# dailyCap attempts a day. No recipe-knowledge gate. Units made are tallied in
# factions[id].outsideCrafted { recipeKey: qty } for the sim report.
static func _craft_outside(faction_id: String) -> void:
	if not Market.is_running():
		return
	var cfg: Dictionary = GameData.MARKET["outsideCraft"]
	var skill: int = maxi(1, int(GameData.FACTIONS[faction_id]["craftSkill"]) - int(cfg["tierPenalty"]))
	var ranked: Array = []
	for recipe_key in GameData.RECIPES:
		if not Market.outside_craft_eligible(faction_id, recipe_key):
			continue
		var margin := _outside_margin(recipe_key, skill)
		if margin > 0:
			ranked.append([margin, recipe_key])
	ranked.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	var cap: int = int(cfg["dailyCap"][faction_id])
	for entry in ranked:
		var recipe_key: String = entry[1]
		var costs: Dictionary = Crafting.calc_cost_shared(recipe_key, skill)
		while cap > 0:
			if not _buy_outside_ore(faction_id, costs, int(cfg["walletFloor"])):
				break
			cap -= 1
			for ore_type in costs:
				take_ore(faction_id, ore_type, costs[ore_type])
			if Rng.chance(Crafting.faction_craft_chance(recipe_key, skill)):
				add_item(faction_id, recipe_key, skill, 1)
				Shares.record_craft(faction_id, costs)
				var made: Dictionary = GameState.state["factions"][faction_id].get("outsideCrafted", {})
				made[recipe_key] = int(made.get(recipe_key, 0)) + 1
				GameState.state["factions"][faction_id]["outsideCrafted"] = made
		if cap <= 0:
			return


# London price of one unit minus the London cost of its ore at `skill`.
static func _outside_margin(recipe_key: String, skill: int) -> int:
	var cost := 0
	var costs := Crafting.calc_cost_shared(recipe_key, skill)
	for ore_type in costs:
		cost += Market.line_total("ore", Market.quote("ore", ore_type), int(costs[ore_type]))
	return Market.quote("consumable", recipe_key) - cost


# Buys whatever ore of `costs` the faction lacks, keeping `floor_cash` back and
# honouring maxBuyMult. False when the ore can't be covered.
static func _buy_outside_ore(faction_id: String, costs: Dictionary, floor_cash: int) -> bool:
	var knobs: Dictionary = GameData.FACTIONS[faction_id]["trading"]
	for ore_type in costs:
		var missing: int = int(costs[ore_type]) - ore_held(faction_id, ore_type)
		if missing <= 0:
			continue
		var budget: int = int(GameState.state["factions"][faction_id]["resources"]) - floor_cash
		if budget <= 0:
			return false
		if float(Market.quote("ore", ore_type)) > float(knobs["maxBuyMult"]) * Market.base_price("ore", ore_type):
			return false
		_buy(faction_id, "ore", ore_type, missing, 1.0, "", budget)
	return _can_cover(faction_id, costs)


static func _can_cover(faction_id: String, costs: Dictionary) -> bool:
	for ore_type in costs:
		if ore_held(faction_id, ore_type) < int(costs[ore_type]):
			return false
	return true


# ── Consumption and kit burns (spec §Consumption) ─────────────────────────
# Fights log the raid kit they used (factions.json `raidKits`) into
# factions[id].kitBurns: [{ day, source, kit, items: { recipeKey: qty } }].
# consume() is the rollover step that applies them: each `consumes` item
# draws weekly × Barometer item-demand ÷ 7 a day (fractions carry in
# consumeAccrued as integer CONSUME_UNITs of an item, so the carry survives
# a JSON save and a week's draws sum to the weekly amount), plus every
# logged burn. Burns come out of holdings first, capped by what's held; a
# defend burn also frees that much of the vein-kit reserve (item_reserved).
# Daily draws then take only unreserved stock, so an unfought vein's kit
# never needs topping up. Whatever went uncovered is today's shortfall.
const CONSUME_UNIT := 1000


static func log_kit_burn(faction_id: String, kit: String, source: String) -> void:
	log_kit_burn_items(faction_id, kit, source, GameData.FACTIONS[faction_id].get("raidKits", {}).get(kit, {}))


# A partial burn: only `items` of the kit were spent (a defended raid bills
# just what its raiders used in combat).
static func log_kit_burn_items(faction_id: String, kit: String, source: String, items: Dictionary) -> void:
	if items.is_empty():
		return
	GameState.state["factions"][faction_id]["kitBurns"].append({
		"day": GameState.state["world"]["day"],
		"source": source,
		"kit": kit,
		"items": items.duplicate(),
	})


const RAIDER_KIT_UNITS_PER_RAIDER := 2


# The raider kit a squad carries into combat, a shared pool shaped like a
# guard kit ({ items: { recipe: { "<tier>": qty } }, used: {} }). Per recipe
# the faction's `kit` from raidKits caps units at min(authored qty, held);
# the pool holds at most 2 units per raider in the full roster
# (`raider_count`; < 0 = no roster cap). Units are picked highest tier first
# (a recipe's best bucket), ties broken by Rng. Nothing leaves stock until
# settle_raider_kit().
static func raider_kit(faction_id: String, kit: String, raider_count: int = -1) -> Dictionary:
	var wanted: Dictionary = GameData.FACTIONS[faction_id].get("raidKits", {}).get(kit, {})
	var buckets := {}
	var quota := {}
	for recipe_key in wanted:
		var held_buckets: Dictionary = _holdings(faction_id)["items"].get(recipe_key, {})
		var copy := {}
		for tier_key in held_buckets:
			if int(held_buckets[tier_key]) > 0:
				copy[str(tier_key)] = int(held_buckets[tier_key])
		var qty := mini(int(wanted[recipe_key]), GuardKit.unit_count({ recipe_key: copy }))
		if qty > 0:
			buckets[recipe_key] = copy
			quota[recipe_key] = qty
	var cap: int = 1 << 30 if raider_count < 0 else RAIDER_KIT_UNITS_PER_RAIDER * raider_count
	var items := {}
	var picked := 0
	while picked < cap and not quota.is_empty():
		var best_tier := -1
		var best: Array = []
		for recipe_key in quota:
			var tier := int(GuardKit.highest_tier_key(buckets[recipe_key]))
			if tier > best_tier:
				best_tier = tier
				best = [recipe_key]
			elif tier == best_tier:
				best.append(recipe_key)
		var chosen: String = best[0] if best.size() == 1 else Rng.rand_from(best)
		var tier_key := str(best_tier)
		buckets[chosen][tier_key] = int(buckets[chosen][tier_key]) - 1
		if not (items.get(chosen) is Dictionary):
			items[chosen] = {}
		items[chosen][tier_key] = int(items[chosen].get(tier_key, 0)) + 1
		quota[chosen] = int(quota[chosen]) - 1
		if quota[chosen] <= 0:
			quota.erase(chosen)
		picked += 1
	return { "items": items, "used": {} }


# How many units raider_kit() would pick for raider_count raiders, without
# picking them.
static func raider_kit_units(faction_id: String, kit: String, raider_count: int) -> int:
	var wanted: Dictionary = GameData.FACTIONS[faction_id].get("raidKits", {}).get(kit, {})
	var total := 0
	for recipe_key in wanted:
		total += mini(int(wanted[recipe_key]), item_held(faction_id, recipe_key))
	return mini(total, RAIDER_KIT_UNITS_PER_RAIDER * raider_count)


# Takes the units a fight's raiders used (a raider_kit "used" pool) out of the
# faction's stock at once, tier for tier, so the daily consume() never bills
# them again. Clamped at what is held. No emit.
static func settle_raider_kit(faction_id: String, used: Dictionary) -> void:
	for recipe_key in used:
		var buckets: Dictionary = _holdings(faction_id)["items"].get(recipe_key, {})
		for tier_key in used[recipe_key]:
			var left := int(buckets.get(tier_key, 0)) - int(used[recipe_key][tier_key])
			if left > 0:
				buckets[tier_key] = left
			else:
				buckets.erase(tier_key)


static func consume() -> void:
	for faction_id in GameData.FACTIONS:
		_consume_faction(faction_id)


static func _consume_faction(faction_id: String) -> void:
	var faction: Dictionary = GameState.state["factions"][faction_id]
	var accrued: Dictionary = faction["consumeAccrued"]
	var draws := {}
	var consumes: Dictionary = GameData.FACTIONS[faction_id].get("consumes", {})
	for recipe_key in consumes:
		var owed: int = int(accrued.get(recipe_key, 0)) + roundi(float(consumes[recipe_key]) * Barometer.get_item_demand_mult(recipe_key) * CONSUME_UNIT / 7.0)
		draws[recipe_key] = owed / CONSUME_UNIT
		accrued[recipe_key] = owed % CONSUME_UNIT
	var burns := {}
	var defend_burns := {}
	for burn in faction["kitBurns"]:
		for recipe_key in burn["items"]:
			var qty := int(burn["items"][recipe_key])
			burns[recipe_key] = int(burns.get(recipe_key, 0)) + qty
			if burn["kit"] == "defend":
				defend_burns[recipe_key] = int(defend_burns.get(recipe_key, 0)) + qty
	faction["kitBurns"] = []

	var shortfall := {}
	var keys: Array = draws.keys()
	for recipe_key in burns:
		if not keys.has(recipe_key):
			keys.append(recipe_key)
	for recipe_key in keys:
		var burn_need := int(burns.get(recipe_key, 0))
		var short := burn_need - _taken_qty(take_items(faction_id, recipe_key, burn_need))
		var reserved := maxi(0, item_reserved(faction_id, recipe_key) - int(defend_burns.get(recipe_key, 0)))
		var free := maxi(0, item_held(faction_id, recipe_key) - reserved)
		var draw := int(draws.get(recipe_key, 0))
		short += draw - _taken_qty(take_items(faction_id, recipe_key, mini(draw, free)))
		if short > 0:
			shortfall[recipe_key] = short
	faction["shortfall"] = shortfall


static func _taken_qty(parts: Array) -> int:
	var taken := 0
	for part in parts:
		taken += int(part["qty"])
	return taken


# ── Per-vein kit allocation (spec §Per-vein kit allocation) ───────────────
# Rollover step after consume(): each faction assigns its held `defend` kit
# items (factions.json `raidKits.defend`) to its veins' guards, most valuable
# vein first (Cultivating.value_order), each
# vein taking up to one defend kit per item from what's still unassigned. A
# short faction's least valuable veins go without first. The allocation is a
# record on factionVein.kit = { recipeKey: qty } (items it has, absent = 0);
# holdings are not reduced. Hidden from the player; read via vein_kit().
static func allocate_kits() -> void:
	allocate_kits_in(GameState.state)


# Works on any state-shaped Dictionary so SaveManager can backfill a raw save.
static func allocate_kits_in(state: Dictionary) -> void:
	var veins_by_faction := {}
	for site in state["world"]["sites"]:
		var vein: Variant = site.get("factionVein")
		if vein == null:
			continue
		if not veins_by_faction.has(vein["factionId"]):
			veins_by_faction[vein["factionId"]] = []
		veins_by_faction[vein["factionId"]].append(vein)
	for faction_id in veins_by_faction:
		if not GameData.FACTIONS.has(faction_id) or not state["factions"].has(faction_id):
			continue
		_allocate_faction_kits(faction_id, state["factions"][faction_id]["holdings"], veins_by_faction[faction_id])


static func _allocate_faction_kits(faction_id: String, holdings: Dictionary, veins: Array) -> void:
	var defend: Dictionary = GameData.FACTIONS[faction_id].get("raidKits", {}).get("defend", {})
	var unassigned := {}
	for recipe_key in defend:
		var total := 0
		for count in holdings["items"].get(recipe_key, {}).values():
			total += int(count)
		unassigned[recipe_key] = total
	veins.sort_custom(Cultivating.value_order)
	for vein in veins:
		var kit := {}
		for recipe_key in defend:
			var qty: int = mini(int(defend[recipe_key]), unassigned[recipe_key])
			if qty > 0:
				kit[recipe_key] = qty
				unassigned[recipe_key] -= qty
		vein["kit"] = kit


# The kit a site's faction vein holds for defence; {} for no faction vein.
static func vein_kit(site_id: String) -> Dictionary:
	var site: Variant = Sites.find_site(site_id)
	if site == null or site["factionVein"] == null:
		return {}
	return site["factionVein"].get("kit", {})


# ── Buying and selling (spec §Buying and selling, §Faction cash) ──────────
# Rollover step after allocate_kits(), in two passes over trade_order(). Sell
# pass: every faction sells each good held above its reserve, ceil(surplus ×
# sellFraction), into London stock at the tiers it holds, paid each tier's
# price (Market supply), except while the quote sits under minSellMult × base,
# when only stock above hardCap counts as surplus. Buy pass: every faction buys
# each good below reserve from London stock, lowest available tier first, paying
# only for what arrives (Market demand, Shares London-buy tally), items before
# ores, while the quote ≤ maxBuyMult × base and `resources` covers it. An empty
# shelf leaves the faction short. A faction whose `trading` carries arbBuyMult
# (the Conclave) then arbitrages -- see _arbitrage().
static func trade() -> void:
	refresh_reserve_boosts()
	var order := trade_order()
	FactionAI.begin_withhold_cache()
	TickMemo.open("FactionSim.trade")
	var goods_by_faction := {}
	for faction_id in order:
		var goods := traded_goods(faction_id)
		goods_by_faction[faction_id] = goods
		for good in goods:
			_sell_surplus(faction_id, good["kind"], good["type"])
	for faction_id in order:
		var goods: Array = goods_by_faction[faction_id]
		for good in goods:
			_buy_shortfall(faction_id, good["kind"], good["type"])
		if GameData.FACTIONS[faction_id]["trading"].has("arbBuyMult"):
			_arbitrage(faction_id)
	TickMemo.close("FactionSim.trade")
	FactionAI.end_withhold_cache()


# Factions in the order they are served today: GameData.FACTIONS order rotated
# by the day number, so no faction always gets first pick of a short shelf.
# Derived from the day alone (no Rng draw), so Rewind replays it exactly.
static func trade_order() -> Array:
	var ids: Array = GameData.FACTIONS.keys()
	var shift: int = int(GameState.state["world"]["day"]) % maxi(1, ids.size())
	return ids.slice(shift) + ids.slice(0, shift)


# Ore kept back for crafting: per crafted item, its ingredient cost at
# craftSkill × (today's gap to target + the target's turnover over
# reserveDays at a week per target).
static func ore_reserve(faction_id: String, ore_type: String) -> int:
	var reserve := 0
	for terms in _craft_terms(faction_id):
		var qty: int = int(terms["cost"].get(ore_type, 0))
		if qty <= 0:
			continue
		var gap: int = maxi(0, int(terms["target"]) - item_held(faction_id, terms["recipe"]))
		reserve += qty * (gap + int(terms["turnover"]))
	return reserve


# Per crafted item: { recipe, cost, target, turnover } -- the parts of
# ore_reserve that don't depend on holdings.
static func _craft_terms(faction_id: String) -> Array:
	return TickMemo.get_or("FactionSim|craft_terms|" + faction_id, func() -> Array:
		var data: Dictionary = GameData.FACTIONS[faction_id]
		var reserve_days: float = float(data["trading"]["reserveDays"])
		var terms := []
		for recipe_key in data.get("crafts", []):
			var target := craft_target(faction_id, recipe_key)
			terms.append({
				"recipe": recipe_key,
				"cost": Crafting.calc_cost_shared(recipe_key, int(data["craftSkill"])),
				"target": target,
				"turnover": ceili(target * reserve_days / 7.0),
			})
		return terms)


# Items kept back: a week's `consumes` plus expected kit use -- craftTargets
# kitUse for a crafted item, else one attack plus one defend kit. The sell
# quota is not reserved: it is what crafting makes to sell. At war the keep is
# at least war_target.
static func item_reserve(faction_id: String, recipe_key: String) -> int:
	var keep := maxi(_peace_reserve(faction_id, recipe_key), war_target(faction_id, recipe_key))
	return keep + _war_prep_stock(faction_id, recipe_key)


static func _peace_reserve(faction_id: String, recipe_key: String) -> int:
	var data: Dictionary = GameData.FACTIONS[faction_id]
	var kit_use: int
	if data.get("craftTargets", {}).has(recipe_key):
		kit_use = int(data["craftTargets"][recipe_key].get("kitUse", 0))
	else:
		var kits: Dictionary = data.get("raidKits", {})
		kit_use = int(kits.get("attack", {}).get(recipe_key, 0)) + int(kits.get("defend", {}).get(recipe_key, 0))
	if recipe_key == Cultivating.ROOT_FEED:
		kit_use += root_feed_want(faction_id)
	else:
		kit_use += boost_want(faction_id, recipe_key)
	return int(data.get("consumes", {}).get(recipe_key, 0)) + kit_use


# The craft/consume reserve plus today's smart-reserve boost; while the
# faction is withholding the good, everything it holds.
static func reserve(faction_id: String, kind: String, good_type: String) -> int:
	var keep: int = ore_reserve(faction_id, good_type) if kind == "ore" else item_reserve(faction_id, good_type)
	keep += int(_reserve_boosts(faction_id).get(kind, {}).get(good_type, 0))
	if FactionAI.is_withholding(faction_id, kind, good_type):
		keep = maxi(keep, held(faction_id, kind, good_type))
	return keep


static func _reserve_boosts(faction_id: String) -> Dictionary:
	return GameState.state["factions"][faction_id].get("reserveBoosts", {})


# Smart reserves (spec §FactionSim): stock kept back on top of the base
# reserve, refreshed each trade() into factions[id].reserveBoosts. Per
# factionEscalation.smartReserves: one flood lot (flood.qty) of each ore the
# faction plans to flood within horizonDays, one attack kit per raid it plans
# in that window, and hintHoardQty of every item a Ticker trend hint names.
static func refresh_reserve_boosts() -> void:
	var cfg: Dictionary = GameData.FACTION_ESCALATION["smartReserves"]
	var boosts := {}
	for faction_id in GameData.FACTIONS:
		boosts[faction_id] = { "ore": {}, "consumable": {} }
	for plan in FactionAI.planned_moves(int(cfg["horizonDays"])):
		var faction_id: String = plan["factionId"]
		if not boosts.has(faction_id):
			continue
		match plan["move"]:
			FactionAI.MOVE_FLOOD:
				boosts[faction_id]["ore"][plan["good"]] = int(GameData.FACTION_ESCALATION["flood"]["qty"])
			FactionAI.MOVE_VEIN_RAID, FactionAI.MOVE_STOCKPILE_RAID, FactionAI.MOVE_SHORTFALL_STEAL:
				var kit: Dictionary = GameData.FACTIONS[faction_id].get("raidKits", {}).get("attack", {})
				for recipe_key in kit:
					_add_boost(boosts[faction_id]["consumable"], recipe_key, int(kit[recipe_key]))
	var hinted := hinted_items()
	for faction_id in boosts:
		for recipe_key in hinted:
			_add_boost(boosts[faction_id]["consumable"], recipe_key, int(cfg["hintHoardQty"]))
		GameState.state["factions"][faction_id]["reserveBoosts"] = boosts[faction_id]


static func _add_boost(goods: Dictionary, good_type: String, qty: int) -> void:
	goods[good_type] = int(goods.get(good_type, 0)) + qty


# Items named in the itemDemand of any section's Ticker trend hint state.
static func hinted_items() -> Array:
	var items := []
	for section in Barometer.SECTIONS:
		var state_id: Variant = Barometer.trend_hint_state(section)
		if state_id == null:
			continue
		for recipe_key in GameData.BAROMETER_STATES[section][state_id]["effects"].get("itemDemand", {}):
			if not items.has(recipe_key):
				items.append(recipe_key)
	return items


# Every good a faction deals in: all ore types, then every item it consumes,
# crafts, carries in a kit, holds or has a reserve boost on.
static func traded_goods(faction_id: String) -> Array:
	var data: Dictionary = GameData.FACTIONS[faction_id]
	var items: Array = []
	var sources: Array = [data.get("consumes", {}).keys(), data.get("crafts", [])]
	for kit in data.get("raidKits", {}).values():
		sources.append(kit.keys())
	sources.append(_holdings(faction_id)["items"].keys())
	sources.append(_reserve_boosts(faction_id).get("consumable", {}).keys())
	for keys in sources:
		for recipe_key in keys:
			if not items.has(recipe_key):
				items.append(recipe_key)
	var goods: Array = []
	for recipe_key in items:
		goods.append({ "kind": "consumable", "type": recipe_key })
	for ore_type in GameData.CANONICAL_ORE_TYPES:
		goods.append({ "kind": "ore", "type": ore_type })
	return goods


static func _sell_surplus(faction_id: String, kind: String, good_type: String) -> void:
	var knobs: Dictionary = GameData.FACTIONS[faction_id]["trading"]
	var price: int = Market.quote(kind, good_type)
	if price <= 0:
		return
	var keep: int = reserve(faction_id, kind, good_type)
	if price < float(knobs["minSellMult"]) * Market.base_price(kind, good_type):
		keep = maxi(keep, int(knobs["hardCap"]["ore" if kind == "ore" else "item"]))
	var surplus: int = mini(held(faction_id, kind, good_type) - keep, for_sale(faction_id, kind, good_type))
	if surplus <= 0:
		return
	_sell(faction_id, kind, good_type, ceili(surplus * float(knobs["sellFraction"])))


static func _buy_shortfall(faction_id: String, kind: String, good_type: String) -> void:
	var knobs: Dictionary = GameData.FACTIONS[faction_id]["trading"]
	var price: int = Market.quote(kind, good_type)
	if price <= 0 or price > float(knobs["maxBuyMult"]) * Market.base_price(kind, good_type):
		return
	var want := reserve(faction_id, kind, good_type)
	# The war target of an item it crafts is met at the bench, not bought.
	if kind != "ore" and GameData.FACTIONS[faction_id].get("crafts", []).has(good_type):
		want -= maxi(0, war_target(faction_id, good_type) - _peace_reserve(faction_id, good_type))
	_buy(faction_id, kind, good_type, want - held(faction_id, kind, good_type))


# A good the faction is withholding (FactionAI escalation) is never sold.
static func _sell(faction_id: String, kind: String, good_type: String, qty: int) -> void:
	if FactionAI.is_withholding(faction_id, kind, good_type):
		return
	var proceeds := _sell_to_market(faction_id, kind, good_type, qty, 1.0, "")
	if proceeds > 0:
		var resources: int = GameState.state["factions"][faction_id]["resources"]
		var bonus: int = roundi(proceeds * PlayerMoves.sell_mult(faction_id)) - proceeds
		GameState.state["factions"][faction_id]["resources"] = resources + bonus


# Moves up to qty of a held good into London stock (items highest tier first,
# each at its own tier) at price_mult × the tier price, pays the faction and
# records the supply (as the named move when given). Returns the £ taken.
static func _sell_to_market(faction_id: String, kind: String, good_type: String, qty: int, price_mult: float, move: String) -> int:
	qty = mini(qty, held(faction_id, kind, good_type))
	if qty <= 0:
		return 0
	var lots: Array = []
	if kind == "ore":
		take_ore(faction_id, good_type, qty)
		lots.append({ "tier": 0, "qty": qty })
	else:
		lots = take_items(faction_id, good_type, qty)
	var proceeds := 0
	for lot in lots:
		var price: int = _unit_price(kind, good_type, int(lot["tier"]), price_mult)
		proceeds += Market.line_total(kind, price, int(lot["qty"]))
		if move == "":
			Market.record_supply(kind, good_type, int(lot["qty"]), faction_id, int(lot["tier"]))
		else:
			Market.record_move(move, kind, good_type, int(lot["qty"]), faction_id, int(lot["tier"]))
	GameState.state["factions"][faction_id]["resources"] += proceeds
	return proceeds


# One unit at a tier today: ore at the quote, an item at the quote × the
# quality multiplier (tier below 1 counts as 1), × price_mult.
static func _unit_price(kind: String, good_type: String, tier: int, price_mult: float) -> int:
	var price: float = Market.quote(kind, good_type) * price_mult
	if kind != "ore":
		price *= Economy.quality_price_multiplier(tier)
	return GameState.round_epsilon(price)


# Sells qty of an ore at price_mult × today's quote, below its value
# (R§3.1 "Escalation" flood), recorded as a Market flood. Returns the £ taken.
static func flood(faction_id: String, ore_type: String, qty: int, price_mult: float) -> int:
	return _sell_below(faction_id, "flood", "ore", ore_type, qty, price_mult)


# Sells qty of a good (ore or item) at price_mult × today's quote, under the
# target's price (R§3.1 "Escalation" undercut), recorded as a Market
# undercut. Returns the £ taken.
static func undercut(faction_id: String, kind: String, good_type: String, qty: int, price_mult: float) -> int:
	return _sell_below(faction_id, "undercut", kind, good_type, qty, price_mult)


static func _sell_below(faction_id: String, move: String, kind: String, good_type: String, qty: int, price_mult: float) -> int:
	return _sell_to_market(faction_id, kind, good_type, qty, price_mult, move)


# Buys up to qty of a good from London stock, capped by resources and what is
# on the shelf (R§3.1 "Escalation" deny), recorded as a Market deny. Returns
# the qty bought.
static func deny(faction_id: String, kind: String, good_type: String, qty: int) -> int:
	return _buy(faction_id, kind, good_type, qty, 1.0, "deny")


# Sells up to qty of a good the faction holds at price_mult × today's quote,
# into a spike (R§3.1 "Conclave stabiliser"), recorded as a Market
# stabiliseSell; nothing while it is withholding the good. The caller caps
# qty at the stockpile. Returns the qty sold.
static func stabilise_sell(faction_id: String, kind: String, good_type: String, qty: int, price_mult: float) -> int:
	if FactionAI.is_withholding(faction_id, kind, good_type):
		return 0
	var floor_held: int = 0 if kind == "ore" else war_target(faction_id, good_type)
	var sold: int = mini(qty, held(faction_id, kind, good_type) - floor_held)
	if sold <= 0:
		return 0
	_sell_below(faction_id, "stabiliseSell", kind, good_type, sold, price_mult)
	return sold


# Buys up to qty of a good at price_mult × today's quote, capped by
# resources, out of a crash (R§3.1 "Conclave stabiliser"), recorded as a
# Market stabiliseBuy. Returns the qty bought.
static func stabilise_buy(faction_id: String, kind: String, good_type: String, qty: int, price_mult: float) -> int:
	return _buy(faction_id, kind, good_type, qty, price_mult, "stabiliseBuy")


# Buys up to qty of a good at today's quote, spending at most budget, as
# plain Market demand (R§3.1 "Conclave stabiliser" top-up). Returns the qty
# bought.
static func stock_up(faction_id: String, kind: String, good_type: String, qty: int, budget: int) -> int:
	return _buy(faction_id, kind, good_type, qty, 1.0, "", budget)


# Opens a Conclave position (R§3.1 "Conclave positions"): buys up to qty of
# an ore at today's quote, spending at most budget, recorded as a Market
# positionBuy. Returns the qty bought.
static func position_buy(faction_id: String, ore_type: String, qty: int, budget: int) -> int:
	return _buy(faction_id, "ore", ore_type, qty, 1.0, "positionBuy", budget)


# Closes a Conclave position: sells up to qty of an ore it holds at today's
# quote, recorded as a Market positionSell. Returns the £ taken.
static func position_sell(faction_id: String, ore_type: String, qty: int) -> int:
	return _sell_below(faction_id, "positionSell", "ore", ore_type, mini(qty, ore_held(faction_id, ore_type)), 1.0)


# Takes up to qty from London stock at price_mult × each tier's price, lowest
# available tier first, paying only for what arrives (spending at most budget,
# default all `resources`). Items reach holdings at the tier bought. move names
# a Market move ("deny", "stabiliseBuy") to record instead of plain demand.
# Returns the qty received.
static func _buy(faction_id: String, kind: String, good_type: String, qty: int, price_mult: float = 1.0, move: String = "", budget: int = -1) -> int:
	if qty <= 0:
		return 0
	var faction: Dictionary = GameState.state["factions"][faction_id]
	var purse: int = int(faction["resources"]) if budget < 0 else mini(budget, int(faction["resources"]))
	var shelf := Market.availability(kind, good_type)
	var tiers: Array = shelf.keys()
	tiers.sort()
	var remaining := qty
	var received := 0
	for tier in tiers:
		if remaining <= 0:
			break
		var price := _unit_price(kind, good_type, int(tier), price_mult)
		var count: int = mini(mini(remaining, int(shelf[tier])), Market.affordable_qty(kind, price, purse))
		if count <= 0:
			continue
		var cost: int = Market.line_total(kind, price, count)
		purse -= cost
		faction["resources"] -= cost
		remaining -= count
		received += count
		if kind == "ore":
			add_ore(faction_id, good_type, count)
		else:
			add_item(faction_id, good_type, int(tier), count)
		if move == "":
			Market.record_demand(kind, good_type, count, faction_id, int(tier))
		else:
			Market.record_move(move, kind, good_type, count, faction_id, int(tier))
	if received > 0:
		Shares.record_london_buy(faction_id, Shares.ore_equivalent(kind, good_type, received))
	return received


# Arbitrage (spec §Buying and selling, Conclave arbitrage): after its own
# trading, sells what it holds above reserve of any good quoted over
# arbSellMult × base, dearest-relative-to-base first, then buys any London
# good quoted under arbBuyMult × base, cheapest-relative-to-base first. Sells
# and buys share one arbDailyVolume unit budget; buys are capped by
# `resources`.
static func _arbitrage(faction_id: String) -> void:
	var knobs: Dictionary = GameData.FACTIONS[faction_id]["trading"]
	var volume: int = int(knobs["arbDailyVolume"])
	var spiked: Array = []
	var crashed: Array = []
	for kind in Market.KINDS:
		for good_type in GameData.MARKET["goods"][kind]:
			var base: int = Market.base_price(kind, good_type)
			var price: int = Market.quote(kind, good_type)
			if base <= 0 or price <= 0:
				continue
			var ratio: float = float(price) / base
			var good := { "kind": kind, "type": good_type, "price": price, "ratio": ratio }
			if ratio > float(knobs["arbSellMult"]):
				spiked.append(good)
			elif ratio < float(knobs["arbBuyMult"]):
				crashed.append(good)
	spiked.sort_custom(func(a, b): return a["ratio"] > b["ratio"])
	crashed.sort_custom(func(a, b): return a["ratio"] < b["ratio"])
	for good in spiked:
		var surplus: int = mini(held(faction_id, good["kind"], good["type"]) - reserve(faction_id, good["kind"], good["type"]), for_sale(faction_id, good["kind"], good["type"]))
		var qty: int = mini(surplus, volume)
		if qty > 0:
			_sell(faction_id, good["kind"], good["type"], qty)
			volume -= qty
	for good in crashed:
		if volume > 0:
			volume -= _buy(faction_id, good["kind"], good["type"], volume)


# Districts whose factionPresence is this faction, in GameData.DISTRICTS order.
static func home_districts(faction_id: String) -> Array:
	var homes: Array = []
	for district_id in GameData.DISTRICTS:
		if GameData.DISTRICTS[district_id].get("factionPresence", "") == faction_id:
			homes.append(district_id)
	return homes


# Where a faction keeps its holdings (spec §Stockpile location): a home
# district plus a factions.json `stockpilePlaces` name, both drawn from the
# seeded Rng once per save. revealedTo lists observer ids who know the spot.
# A fresh stockpile starts at its full guard target (stockpile_guard_target), all at the
# faction's starting level (level 1, raised by any establishment bonus).
static func pick_stockpile(faction_id: String) -> Dictionary:
	var homes := home_districts(faction_id)
	var places: Array = GameData.FACTIONS[faction_id].get("stockpilePlaces", [])
	return {
		"district": Rng.rand_from(homes) if not homes.is_empty() else "",
		"place": Rng.rand_from(places) if not places.is_empty() else "",
		"revealedTo": [],
		"guards": stockpile_counts(stockpile_guard_target(faction_id), Muscle.faction_raised_level(faction_id, 1)),
	}


# The guards a faction keeps on its stockpile: factions.json `stockpileGuards`,
# scaled by any establishment multiplier.
static func stockpile_guard_target(faction_id: String) -> int:
	return Muscle.faction_scaled_guards(faction_id, int(GameData.FACTIONS[faction_id].get("stockpileGuards", 0)))


# Level counts for `count` guards of `level`.
static func stockpile_counts(count: int, level: int = 1) -> Array:
	var counts := Muscle.empty_counts()
	counts[level - 1] = maxi(0, count)
	return counts


# Guards on the stockpile: Σ level counts.
static func stockpile_guards(faction_id: String) -> int:
	return Muscle.counts_total(Muscle.faction_guards_at(GameState.state["factions"][faction_id]["stockpile"]))


# Σ count × level weight over the stockpile's guards.
static func stockpile_guard_weight(faction_id: String) -> float:
	return Muscle.counts_weight(Muscle.faction_guards_at(GameState.state["factions"][faction_id]["stockpile"]))


# Sets the stockpile to `count` guards, trimming lowest level first or adding level 1.
static func set_stockpile_guards(faction_id: String, count: int) -> void:
	var counts := Muscle.faction_guards_at(GameState.state["factions"][faction_id]["stockpile"])
	count = maxi(0, count)
	while Muscle.counts_total(counts) > count:
		Muscle.counts_drop_lowest(counts)
	counts[0] = int(counts[0]) + count - Muscle.counts_total(counts)
