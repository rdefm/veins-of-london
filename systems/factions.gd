class_name Factions
extends RefCounted

# Faction joining/leaving, player-faction and faction-faction relation,
# faction vein ownership (claims, day-1 roster, security rolls), passive
# daily income, inter-faction rivalry raids, and economic-identity read helpers
# (R§1.8).


# Faction-vs-faction raids, pair wars and HQ raids run when constants.json
# factionRivalry is on, or once the flag named by factionRivalryFlag is set
# (Collective Act 1 complete, R§1.8 "Rivalry").
static func rivalry_active() -> bool:
	if GameData.FACTION_RIVALRY:
		return true
	return GameData.FACTION_RIVALRY_FLAG != "" and GameState.state["flags"].get(GameData.FACTION_RIVALRY_FLAG, false)


static func can_join(faction_id: String) -> bool:
	var f: Dictionary = GameState.state["factions"].get(faction_id, {})
	if f.is_empty() or f.get("joined", false):
		return false
	var join_relation: int = GameData.FACTIONS[faction_id]["joinRelation"]
	return f["relation"] >= join_relation


static func join(faction_id: String) -> Dictionary:
	if not can_join(faction_id):
		return { "ok": false, "reason": "Not eligible yet." }
	GameState.state["factions"][faction_id]["joined"] = true
	Perks.sync_lore()
	EventBus.mark_changed()
	return { "ok": true }


# Player-toward-faction relation (state.factions[id].relation), distinct
# from the faction-to-faction matrix below (state.factionRelations).
# Clamped to FactionAI's relation range. The applied change is logged under
# `source` (a constants.json factionPressure.breakdown label key).
static func adjust_player_relation(faction_id: String, delta: int, source: String = "other") -> void:
	var f: Dictionary = GameState.state["factions"][faction_id]
	var before := int(f["relation"])
	f["relation"] = FactionAI.clamp_relation(before + delta)
	FactionAI.log_relation_change(faction_id, source, int(f["relation"]) - before)
	EventBus.mark_changed()


# ── Economic identity (R§1.8) ───────────────────────────────────────────

# Factions whose primaryOre or secondaryOre is ore_type, in data order.
static func factions_crafting_with_ore(ore_type: String) -> Array[String]:
	var result: Array[String] = []
	for faction_id in GameData.FACTIONS:
		var f: Dictionary = GameData.FACTIONS[faction_id]
		if f["primaryOre"] == ore_type or f["secondaryOre"] == ore_type:
			result.append(faction_id)
	return result


# Factions whose `consumes` lists recipe_key, in data order. Root Feed has no
# `consumes` entry: a faction counts when it wants some (FactionSim.root_feed_want).
static func factions_consuming(recipe_key: String) -> Array[String]:
	var result: Array[String] = []
	for faction_id in GameData.FACTIONS:
		if consumption_qty(faction_id, recipe_key) > 0:
			result.append(faction_id)
	return result


# A faction's weekly `consumes` qty of recipe_key; for Root Feed, its want.
static func consumption_qty(faction_id: String, recipe_key: String) -> int:
	if recipe_key == Cultivating.ROOT_FEED:
		return FactionSim.root_feed_want(faction_id) + int(GameData.FACTIONS[faction_id]["consumes"].get(recipe_key, 0))
	return FactionSim.boost_want(faction_id, recipe_key) + int(GameData.FACTIONS[faction_id]["consumes"].get(recipe_key, 0))


# ── Faction vein ownership ──────────────────────────────────────────────
# The daily NPC-claim roll (systems/sites.gd) seeds a canonical faction a real vein via create_faction_vein().

# roll_security_tier()'s base distribution before any faction/value/resource tilt.
const SECURITY_BASE_WEIGHTS: Dictionary = { "none": 45.0, "basic": 35.0, "warded": 20.0 }


# A faction's weight in a site's claim roll (R§1.8 claimWeights): base, plus
# presence if it's the district's live Turf controller, plus primaryOre/secondaryOre
# if that ore matches the site's.
static func claim_weight(faction_id: String, district_id: String, ore_type: String) -> float:
	var faction: Dictionary = GameData.FACTIONS[faction_id]
	var w: Dictionary = faction["claimWeights"]
	var weight: float = w["base"]
	if Turf.controller(district_id) == faction_id:
		weight += w["presence"]
	if faction["primaryOre"] == ore_type:
		weight += w["primaryOre"]
	elif faction["secondaryOre"] == ore_type:
		weight += w["secondaryOre"]
	return weight


# Weighted claimant pick for a site's claim roll across all 5 factions (claim_weight()).
static func pick_claimant(district_id: String, ore_type: String) -> String:
	var ids: Array = GameData.FACTIONS.keys()
	var total := 0.0
	for faction_id in ids:
		total += claim_weight(faction_id, district_id, ore_type)
	var roll := Rng.randf() * total
	for faction_id in ids:
		roll -= claim_weight(faction_id, district_id, ore_type)
		if roll < 0.0:
			return faction_id
	return ids[-1]


# Instant vein for a claiming faction: oreType/district/hospitability come from the
# site, growth is the caller's choice, security tier and features are rolled
# fresh (roll_security_tier(), roll_vein_features()).
static func create_faction_vein(faction_id: String, site: Dictionary, growth: int) -> Dictionary:
	var hospitability := { "tier": site["tier"], "bonuses": site["bonuses"] }
	var vein := Cultivating.make_vein(site["oreType"], growth, site["district"], site["id"], hospitability)
	vein["factionId"] = faction_id
	vein["guards"] = Muscle.empty_counts()
	vein["security"] = roll_security_tier(faction_id, site["oreType"])
	vein["features"] = roll_vein_features(faction_id, site["oreType"], site["id"])
	sync_ward(vein)
	vein["kit"] = {}
	return vein


# The ward type a faction lays (R§3.12 "Wards"): its primaryOre when wards.json
# defines that type, else the fallback type.
static func ward_type_for(faction_id: String) -> String:
	var primary := String(GameData.FACTIONS.get(faction_id, {}).get("primaryOre", ""))
	return primary if GameData.WARDS["types"].has(primary) else String(GameData.WARDS["fallback"])


# Keeps a faction vein's features.ward in step with its tier: warded and above
# carry the owner's ward type (an existing one is kept), below that none.
static func sync_ward(vein: Dictionary) -> void:
	var order: Array[String] = Cultivating.VEIN_SECURITY_ORDER
	if order.find(String(vein.get("security", ""))) < order.find(Cultivating.WARDED_TIER_ID):
		if vein.get("features") is Dictionary:
			vein["features"].erase("ward")
		return
	var features: Dictionary = vein.get("features", {})
	if String(features.get("ward", "")) == "":
		features["ward"] = ward_type_for(String(vein["factionId"]))
	vein["features"] = features


# Security-tier roll from three signed tilts on SECURITY_BASE_WEIGHTS -- faction
# flavour bias, vein value (basePrice), faction resource balance -- toward warded.
static func roll_security_tier(faction_id: String, ore_type: String) -> String:
	var weights: Dictionary = SECURITY_BASE_WEIGHTS.duplicate()
	var opulence := _security_opulence(faction_id, ore_type, float(GameState.state["factions"][faction_id]["resources"]))

	weights["warded"] = maxf(0.0, weights["warded"] + opulence * 4.0)
	weights["basic"] = maxf(0.0, weights["basic"] - opulence * 1.0)
	weights["none"] = maxf(0.0, weights["none"] - opulence * 3.0)

	return _weighted_security_roll(weights)


# A faction vein's mutable security extras {cameras: int, alarm: bool}
# (R§3.12 "Security profile"), tilted by the same opulence as the tier roll:
# each of maxCameras rolls cameraChance + opulence × cameraPerOpulence, the
# alarm line alarmChance + opulence × alarmPerOpulence. Rolls are stable
# hashes of rollSeed, day, site and faction, so they never shift the global
# stream. state defaults to the live state; a save backfill passes the save.
static func roll_vein_features(faction_id: String, ore_type: String, site_id: String, state: Dictionary = {}) -> Dictionary:
	var s: Dictionary = state if not state.is_empty() else GameState.state
	var cfg: Dictionary = GameData.RAID_SECURITY["features"]
	var balance := float(s.get("factions", {}).get(faction_id, {}).get("resources", RESOURCE_OPULENCE_BASELINE))
	var opulence := _security_opulence(faction_id, ore_type, balance)
	var key := "%d|%d|%s|%s|features" % [int(s["world"]["rollSeed"]), int(s["world"]["day"]), site_id, faction_id]
	var camera_p := float(cfg["cameraChance"]) + opulence * float(cfg["cameraPerOpulence"])
	var cameras := 0
	for i in int(cfg["maxCameras"]):
		if Rng.stable_unit("%s|camera|%d" % [key, i]) < camera_p:
			cameras += 1
	var alarm_p := float(cfg["alarmChance"]) + opulence * float(cfg["alarmPerOpulence"])
	return { "cameras": cameras, "alarm": Rng.stable_unit(key + "|alarm") < alarm_p }


# ore basePrice (R§1.1, per 10-unit lot) centres on the roster's ~90 midpoint, so an average-value
# ore contributes ~0 tilt; ORE_VALUE_SPREAD is a basePrice step worth 1 tilt. Resource input is the faction's real dynamic balance
# (state.factions[id].resources), not a static placeholder, so a faction that's
# spent itself poor on security rolls toward cheaper tiers next time.
# RESOURCE_OPULENCE_BASELINE is the 5 factions' mean starting resources;
# RESOURCE_OPULENCE_DIVISOR scales the 200-1200 starting spread to value_tilt's range.
const RESOURCE_OPULENCE_BASELINE := 660.0
const RESOURCE_OPULENCE_DIVISOR := 360.0
const ORE_VALUE_MIDPOINT := 90.0
const ORE_VALUE_SPREAD := 18.75


static func _security_opulence(faction_id: String, ore_type: String, balance: float) -> float:
	var faction: Dictionary = GameData.FACTIONS[faction_id]
	var flavour_bias: float = faction.get("securityBias", 0.0)
	var resource_tilt: float = (balance - RESOURCE_OPULENCE_BASELINE) / RESOURCE_OPULENCE_DIVISOR
	var ore_value: float = GameData.ORE_TYPES.get(ore_type, {}).get("basePrice", ORE_VALUE_MIDPOINT)
	var value_tilt: float = (ore_value - ORE_VALUE_MIDPOINT) / ORE_VALUE_SPREAD
	return flavour_bias + value_tilt + resource_tilt


static func _weighted_security_roll(weights: Dictionary) -> String:
	var order: Array = Cultivating.VEIN_SECURITY_ORDER
	var weight_list: Array[float] = []
	for tier in order:
		weight_list.append(weights[tier])
	return order[weighted_pick_index(weight_list)]


# Shared cumulative-weighted-roll: index i chosen with probability
# weights[i] / sum(weights). Used by the security-tier roll above.
static func weighted_pick_index(weights: Array[float]) -> int:
	var total: float = 0.0
	for w in weights:
		total += w

	var roll: float = Rng.randf() * total
	var cumulative: float = 0.0
	for i in range(weights.size()):
		cumulative += weights[i]
		if roll < cumulative:
			return i
	return weights.size() - 1


# ── Daily passive industry income ───────────────────────────────────────
# Non-calc income: each faction's factions.json `industryIncome` £/day, every
# daily tick regardless of vein count, cash, war or weakness (spec §Faction
# cash, §Floor). industryIncome is also its floor: nothing reduces it.
static func industry_income(faction_id: String) -> int:
	return int(GameData.FACTIONS[faction_id].get("industryIncome", 0))


static func apply_passive_income() -> void:
	for faction_id in GameState.state["factions"].keys():
		GameState.state["factions"][faction_id]["resources"] += industry_income(faction_id)


# ── Daily security-upgrade spend ─────────────────────────────────────────
# A faction with spare resources (£, after today's trading and Monday wages) quietly hardens one held vein
# each tick (spec §Faction guard upkeep, Hiring). Buy order: lock, then ward rune (table price,
# highest vein_value() vein first); then fill vein posts to Muscle.faction_vein_cap (highest-value vein first),
# the stockpile to its stockpile_guard_target, the Reserve to reserveGuards. Each hire rolls the
# faction's muscleOdds and needs the wage reserve (GuardUpkeep.faction_can_hire).
# Frozen veins are skipped; nothing eligible is a no-op. A warDoctrine.fortify
# faction at war buys vein alarms, then vein guards, before the rest. At war
# every faction tops its day up to factionWar.hiresPerDay guards, and one in
# its war prep window makes extra hires (R§3.1 "War raiders", "War prep").
static func apply_security_upgrades() -> void:
	for faction_id in GameState.state["factions"].keys():
		var veins := _guardable_veins(faction_id)
		var at_war := not FactionAI.wars_of(faction_id).is_empty()
		var guards_before := Muscle.counts_total(Muscle.faction_all_counts(faction_id))
		var fortified: bool = at_war and FactionAI.war_doctrine(faction_id).get("fortify", false) \
				and _fortify(faction_id, veins)
		if not fortified and not _apply_tier_upgrade(faction_id, veins):
			_hire_guard(faction_id, veins)
		if at_war:
			var hired := Muscle.counts_total(Muscle.faction_all_counts(faction_id)) - guards_before
			for i in int(GameData.FACTION_WAR["hiresPerDay"]) - hired:
				_hire_guard(faction_id, veins)
		if FactionAI.in_war_prep(faction_id):
			for i in int(FactionAI.war_doctrine(faction_id)["prep"]["extraHiresPerDay"]):
				_hire_guard(faction_id, veins)
		_free_guard(faction_id, veins)


# The faction's site veins whose security isn't frozen.
static func _guardable_veins(faction_id: String) -> Array:
	var veins: Array = []
	for site in GameState.state["world"]["sites"]:
		var vein: Variant = site["factionVein"]
		if vein != null and vein["factionId"] == faction_id and not NetworkHandler.is_security_frozen(site["id"]):
			veins.append(vein)
	return veins


# Up to `count` paid hires outside the daily spend: vein posts to their cap,
# then the stockpile, past its target if need be. Returns how many were hired.
static func hire_extra_guards(faction_id: String, count: int) -> int:
	var veins := _guardable_veins(faction_id)
	for i in count:
		var counts := _next_hire_place(faction_id, veins)
		if counts.is_empty() or is_same(counts, Muscle.faction_reserve(faction_id)):
			counts = Muscle.faction_guards_at(GameState.state["factions"][faction_id]["stockpile"])
		if not _hire_into(faction_id, counts):
			return i
	return count


# A faction with factions.json `freeGuardsPerWeek` gets up to that many level-1
# guards a week at no cost, one a day, into the first place short of guards.
# Its first `volunteerGuards` guards are never billed (GuardUpkeep Monday bill).
static func _free_guard(faction_id: String, veins: Array) -> void:
	var weekly := int(GameData.FACTIONS[faction_id].get("freeGuardsPerWeek", 0))
	if weekly <= 0:
		return
	var day := int(GameState.state["world"]["day"])
	var week_start := day - Calendar.weekday_index(day)
	var given: Dictionary = Muscle.faction_state(faction_id).get_or_add("freeHires", { "weekStart": -1, "count": 0 })
	if int(given["weekStart"]) != week_start:
		given["weekStart"] = week_start
		given["count"] = 0
	if int(given["count"]) >= weekly:
		return
	var counts := _next_hire_place(faction_id, veins)
	if counts.is_empty():
		return
	Muscle.faction_hire(faction_id, counts, 1)
	given["count"] = int(given["count"]) + 1


# One alarm line on the most valuable vein without one, else one vein guard;
# false when neither was bought.
static func _fortify(faction_id: String, veins: Array) -> bool:
	var faction_state: Dictionary = GameState.state["factions"][faction_id]
	var cost: int = int(GameData.VEIN_ALARM["alarm"]["cost"])
	var vein: Variant = _most_valuable(veins.filter(func(v: Dictionary) -> bool:
		return not v.get("features", {}).get("alarm", false)))
	if vein != null and faction_state["resources"] >= cost:
		faction_state["resources"] -= cost
		var features: Dictionary = vein.get("features", {})
		features["alarm"] = true
		vein["features"] = features
		return true
	var cap := Muscle.faction_vein_cap(faction_id)
	var open := veins.any(func(v: Dictionary) -> bool: return _vein_headcount(faction_id, v) < cap)
	return open and _hire_guard(faction_id, veins)


# One guard toward the first unfilled place in buy order; true if hired.
static func _hire_guard(faction_id: String, veins: Array) -> bool:
	var counts := _next_hire_place(faction_id, veins)
	return not counts.is_empty() and _hire_into(faction_id, counts)


# One paid hire into `counts`, under the wage reserve; true if hired.
static func _hire_into(faction_id: String, counts: Array) -> bool:
	if not GuardUpkeep.faction_can_hire(faction_id):
		return false
	var level := Muscle.faction_roll_level(faction_id)
	if not GuardUpkeep.faction_can_hire(faction_id, level):
		return false
	var advance := GuardUpkeep.faction_hire_advance(faction_id, level)
	GameState.state["factions"][faction_id]["resources"] -= advance
	Muscle.faction_hire(faction_id, counts, level)
	return true


# A vein's posted guards, counting those out on a raid.
static func _vein_headcount(faction_id: String, vein: Dictionary) -> int:
	return Muscle.counts_total(Muscle.faction_guards_at(vein)) + Muscle.faction_away_from(faction_id, str(vein["id"]))


# The count array of the first place short of guards: vein posts (highest vein_value first, to the
# post cap), stockpile (to stockpile_guard_target), Reserve (to reserveGuards, raised at war); [] when all
# are full. Guards out on a raid still fill their place.
static func _next_hire_place(faction_id: String, veins: Array) -> Array:
	var cap := Muscle.faction_vein_cap(faction_id)
	var ordered := veins.duplicate()
	ordered.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var value_a := vein_value(a)
		var value_b := vein_value(b)
		if value_a != value_b:
			return value_a > value_b
		return str(a["siteId"]) < str(b["siteId"]))
	for vein in ordered:
		if _vein_headcount(faction_id, vein) < cap:
			return Muscle.faction_guards_at(vein)
	var stockpile := Muscle.faction_guards_at(GameState.state["factions"][faction_id]["stockpile"])
	if Muscle.counts_total(stockpile) + Muscle.faction_away_from(faction_id, Muscle.POST_STOCKPILE) < FactionSim.stockpile_guard_target(faction_id):
		return stockpile
	var reserve := Muscle.faction_reserve(faction_id)
	var target := int(GameData.FACTIONS[faction_id]["reserveGuards"])
	if not FactionAI.wars_of(faction_id).is_empty():
		target += int(GameData.FACTION_WAR["extraGuards"])
	if FactionAI.in_war_prep(faction_id):
		target += int(FactionAI.war_doctrine(faction_id)["prep"]["extraReserve"])
	var away := Muscle.faction_away_from(faction_id, Muscle.POST_RESERVE)
	if Muscle.counts_total(reserve) + Muscle.faction_state(faction_id)["injured"].size() + away < target:
		return reserve
	return []


# The highest-value vein below "warded" whose next tier the faction can pay for; true if one was upgraded.
static func _apply_tier_upgrade(faction_id: String, veins: Array) -> bool:
	var faction_state: Dictionary = GameState.state["factions"][faction_id]
	var eligible: Array = veins.filter(func(vein: Dictionary) -> bool:
		var next_id: Variant = Cultivating.next_security_tier_id(vein["security"])
		if next_id == null:
			return false
		return faction_state["resources"] >= Cultivating.security_tier_cost(next_id))
	var vein: Variant = _most_valuable(eligible)
	if vein == null:
		return false
	var next_id: String = Cultivating.next_security_tier_id(vein["security"])
	faction_state["resources"] -= Cultivating.security_tier_cost(next_id)
	vein["security"] = next_id
	sync_ward(vein)
	return true


# A vein's worth in faction AI scoring: its ore's London quote (R§3.13) times combined_magnitude.
static func vein_value(vein: Dictionary) -> float:
	return float(Market.quote("ore", vein["oreType"])) * Cultivating.combined_magnitude(vein)


# What losing the vein costs its owner in weariness terms (R§3.1 "War and
# weariness"): its vein_value() plus a hire advance per guard on it.
static func lost_vein_value(vein: Dictionary) -> float:
	return vein_value(vein) + float(Cultivating.vein_guard_count(vein) * GuardUpkeep.hire_advance())


# R§3.12 "War sell-off": a war claimer may sell the vein it has just claimed
# (war_sell_chance()) to the highest bidder. A bid is VeinTrade.quote() x
# sellOffBias, capped at the bidder's resources; factions at war with the
# seller don't bid. No bid, no sale. Ties go to the first faction in data
# order.
static func sell_off_claimed_vein(site: Dictionary, seller_id: String) -> void:
	var seller: Dictionary = GameData.FACTIONS[seller_id]
	var vein: Dictionary = site["factionVein"]
	var ore_type: String = vein["oreType"]
	if not Rng.chance(war_sell_chance(seller_id, ore_type)):
		return

	var buyer_id := ""
	var price := 0
	for faction_id in GameData.FACTIONS.keys():
		if faction_id == seller_id or FactionAI.at_war(seller_id, faction_id):
			continue
		var bid := sell_off_bid(faction_id, vein)
		if bid > price:
			buyer_id = faction_id
			price = bid
	if buyer_id == "":
		return

	GameState.state["factions"][buyer_id]["resources"] -= price
	GameState.state["factions"][seller_id]["resources"] += price
	vein["factionId"] = buyer_id
	Perks.retarget_raid_loss(vein["id"], buyer_id)
	Grudges.drop_site(seller_id, site["id"])
	MapEvents.queue_seed_claim(site["district"], vein["id"], buyer_id)

	var log_cfg: Dictionary = GameData.FACTION_ESCALATION["log"]["sellOff"]
	var ore_name: String = GameData.ORE_TYPES[ore_type]["name"]
	var district_name: String = GameData.DISTRICTS[site["district"]]["name"]
	var seller_name: String = seller["shortName"]
	var buyer_name: String = GameData.FACTIONS[buyer_id]["shortName"]
	FactionAI.log_activity(seller_id, log_cfg["seller"] % [ore_name, district_name, buyer_name, price])
	FactionAI.log_activity(buyer_id, log_cfg["buyer"] % [ore_name, district_name, seller_name, price])
	Barometer.push_headline(GameData.FACTION_ESCALATION["headlines"]["sellOff"] % [seller_name, ore_name, district_name, buyer_name],
		"sellOff", { "attacker": seller_id, "defender": buyer_id, "ore": ore_type, "district": site["district"] })


static func war_sell_chance(seller_id: String, ore_type: String) -> float:
	var cfg: Dictionary = GameData.FACTION_ESCALATION["warSellOff"]
	var seller: Dictionary = GameData.FACTIONS[seller_id]
	var chance := float(FactionAI.war_doctrine(seller_id)["claimPolicy"]["sellChance"])
	chance *= FactionAI.ore_bias(seller_id, ore_type, cfg["oreMult"])
	var usual_cash := maxi(int(seller["startingResources"]), 1)
	var low_cash := clampf(1.0 - float(GameState.state["factions"][seller_id]["resources"]) / usual_cash, 0.0, 1.0)
	chance += float(cfg["lowCashWeight"]) * low_cash
	chance -= float(cfg["shortfallWeight"]) * vein_shortfall(seller_id)
	return clampf(chance, float(cfg["minChance"]), float(cfg["maxChance"]))


static func sell_off_bid(faction_id: String, vein: Dictionary) -> int:
	var mult := FactionAI.ore_bias(faction_id, vein["oreType"], GameData.FACTION_ESCALATION["sellOffBias"])
	var value := GameState.round_epsilon(VeinTrade.quote(vein) * mult)
	return maxi(0, mini(value, int(GameState.state["factions"][faction_id]["resources"])))


# Highest vein_value() vein, first in list order on a tie; null for an empty list.
static func _most_valuable(veins: Array) -> Variant:
	var best: Variant = null
	var best_value := -1.0
	for vein in veins:
		var value := vein_value(vein)
		if value > best_value:
			best_value = value
			best = vein
	return best


# ── Faction-to-faction relation matrix ──────────────────────────────────
# state.factionRelations holds one shared relation per pair, stored in both
# directions ([a][b] == [b][a]) -- distinct from the player-facing
# state.factions[id].relation the join logic above uses.

# self-vs-self is a documented no-op / always-0 read, not an error.
static func get_relation(faction_a: String, faction_b: String) -> int:
	if faction_a == faction_b:
		return 0
	return GameState.state["factionRelations"][faction_a][faction_b]


static func adjust_relation(faction_a: String, faction_b: String, delta: int) -> void:
	if faction_a == faction_b:
		return
	var relations: Dictionary = GameState.state["factionRelations"]
	var value := FactionAI.clamp_relation(int(relations[faction_a][faction_b]) + delta)
	relations[faction_a][faction_b] = value
	relations[faction_b][faction_a] = value


# ── Rivalry raids ───────────────────────────────────────────────────────
# FactionAI's raid rung (R§3.1 "Escalation") queues each faction-vs-faction
# vein raid; this turns the queue into attempts. Pure apart from the drain.

# Drains the queued faction-target raids; returns each vein raid still aimed
# at a vein its defender holds and that isn't quest-locked, as { attackerId,
# defenderId, veinSiteId, move, warnedBy? } (move: veinRaid or
# shortfallSteal; warnedBy: Partners.warn_factions).
static func queued_rivalry_attempts() -> Array:
	return _vein_attempts(FactionAI.take_queued_raids(false))


static func _vein_attempts(queued: Array) -> Array:
	var attempts := []
	for entry in queued:
		var move: String = entry.get("move", FactionAI.MOVE_VEIN_RAID)
		if move != FactionAI.MOVE_VEIN_RAID and move != FactionAI.MOVE_SHORTFALL_STEAL:
			continue
		var site: Variant = Sites.find_site(entry["siteId"])
		var vein: Variant = site.get("factionVein") if site != null else null
		if vein == null or vein["id"] != entry["veinId"] or vein["factionId"] != entry["targetId"] or Collective.is_quest_locked_vein(vein["id"]):
			Muscle.faction_settle_raiders(entry, false)
			continue
		var attempt := {
			"attackerId": entry["attackerId"],
			"defenderId": entry["targetId"],
			"veinSiteId": site["id"],
			"move": move,
		}
		if entry.has("warnedBy"):
			attempt["warnedBy"] = entry["warnedBy"]
		if entry.get("warRaid", false):
			attempt["warRaid"] = true
		if entry.has("squad"):
			attempt["squad"] = entry["squad"]
		attempts.append(attempt)
	return attempts


# ── Rivalry odds ─────────────────────────────────────────────────────────
# Scores one attempt and rolls success; no state mutation -- ownership transfer
# and relation writes are resolve_rivalry_outcome()'s job.

# Coin-flip baseline; the three tilts below push it up or down.
const RIVALRY_BASE_CHANCE := 0.5

# Normalises attacker-defender resource gap against the tens-of-thousands spread
# faction calc sales build within a couple of months (scripts/sim_faction_economy.gd),
# so the tilt stays roughly +/-1 before WEIGHT scales it rather than saturating.
const RIVALRY_RESOURCE_DIVISOR := 50000.0
const RIVALRY_RESOURCE_WEIGHT := 0.25

# Normalises against a warded vein with one level-1 guard (35 + 20 = 55) so the base tilt
# stays within [0, 1] before WEIGHT scales it. Not a hard ceiling -- more posted guards push
# raidResist past 55, pushing the tilt further negative (clamped by clampf below).
const RIVALRY_RAID_RESIST_DIVISOR := 55.0
const RIVALRY_RAID_RESIST_WEIGHT := 0.25

# Relation drift is unbounded over a long save unlike the other two inputs -- 100 is
# picked so a handful of grudge writes move the odds without one bad tick maxing it.
const RIVALRY_RELATION_DIVISOR := 100.0
const RIVALRY_RELATION_WEIGHT := 0.25


# Success chance for one attempt: higher attacker resources / lower defender
# resources, lower raidResist, a worse defender-toward-attacker relation and the
# attacker's intel on the defender (Intel.raid_odds_shift) all push it up,
# clamped to [0, 1]. A vein already claimed this tick reads as chance 0.
static func rivalry_success_chance(attempt: Dictionary) -> float:
	var site: Variant = Sites.find_site(attempt["veinSiteId"])
	if site == null:
		return 0.0
	var raid_resist: int = Cultivating.vein_raid_resist(site["factionVein"])
	# Network Targets intel is the Collective's own (spec §5.3), so it only tilts Collective attacks.
	var intel_bonus: float = NetworkHandler.claim_bonus(attempt["veinSiteId"]) if attempt["attackerId"] == "collective" else 0.0
	# oddsCut: a partner's warning (Partners.warned_odds_cut).
	return clampf(_rivalry_chance(attempt["attackerId"], attempt["defenderId"], raid_resist, intel_bonus) - float(attempt.get("oddsCut", 0.0)), 0.0, 1.0)


# rivalry_success_chance() against defender_id's stockpile: its guards'
# resist (Raiding.stockpile_raid_resist) in place of a vein's.
static func stockpile_rivalry_chance(attacker_id: String, defender_id: String) -> float:
	return _rivalry_chance(attacker_id, defender_id, Raiding.stockpile_raid_resist(defender_id), 0.0)


static func _rivalry_chance(attacker_id: String, defender_id: String, raid_resist: int, intel_bonus: float) -> float:
	var attacker_resources: int = GameState.state["factions"][attacker_id]["resources"]
	var defender_resources: int = GameState.state["factions"][defender_id]["resources"]
	var resource_tilt: float = float(attacker_resources - defender_resources) / RIVALRY_RESOURCE_DIVISOR * RIVALRY_RESOURCE_WEIGHT
	var security_tilt: float = -(float(raid_resist) / RIVALRY_RAID_RESIST_DIVISOR) * RIVALRY_RAID_RESIST_WEIGHT
	var relation: int = get_relation(defender_id, attacker_id)
	var relation_tilt: float = -(float(relation) / RIVALRY_RELATION_DIVISOR) * RIVALRY_RELATION_WEIGHT
	var meter_tilt: float = Intel.raid_odds_shift(attacker_id, defender_id)
	var chance: float = RIVALRY_BASE_CHANCE + resource_tilt + security_tilt + relation_tilt + intel_bonus + meter_tilt
	return clampf(chance, 0.0, 1.0)


# Rolls the chance above; returns the attempt annotated with its resolved "success" outcome (still pure, no mutation).
# A success then faces the defender vein's guard repel roll (Raiding.guards_repel,
# spec §Faction guard upkeep → faction vein guard repel): a repel flips it to a
# failure marked "repelled". Only rolled while the vein is still the defender's.
static func roll_rivalry_odds(attempt: Dictionary) -> Dictionary:
	var outcome: Dictionary = attempt.duplicate()
	outcome["success"] = Rng.chance(rivalry_success_chance(attempt))
	outcome["repelled"] = false
	if outcome["success"]:
		var site: Variant = Sites.find_site(attempt["veinSiteId"])
		var vein: Variant = site["factionVein"] if site != null else null
		if vein != null and vein["factionId"] == attempt["defenderId"] and Raiding.guards_repel(vein):
			outcome["success"] = false
			outcome["repelled"] = true
	return outcome


# ── Rivalry resolution ──────────────────────────────────────────────────
# Daily-tick hook, run right after NPC claims (before FactionSim, so it reads
# end-of-yesterday resources and its kit burns land in today's consume): rolls
# yesterday's queued raids through the odds above, applies
# resolve_rivalry_outcome() to each result and logs it on both factions.
# Queued stockpile raids resolve after them (Raiding.resolve_faction_stockpile_raid).

# Relation-feedback magnitude on success -- big enough that repeated losses to the
# same rival compound, small enough that one loss alone doesn't saturate the divisor.
const RIVALRY_RELATION_PENALTY := -15


static func apply_rivalry_resolution() -> void:
	var queued := FactionAI.take_queued_raids(false)
	for attempt in _vein_attempts(queued):
		# Every attempt, won or lost, burns both sides' raid kits (spec §Consumption).
		FactionSim.log_kit_burn(attempt["attackerId"], "attack", "rivalry")
		FactionSim.log_kit_burn(attempt["defenderId"], "defend", "rivalry")
		attempt["oddsCut"] = Partners.warned_odds_cut(str(attempt.get("warnedBy", "")))
		var outcome := roll_rivalry_odds(attempt)
		_injure_rivalry_loser(outcome)
		var district_id: String = Sites.find_site(attempt["veinSiteId"])["district"]
		if not outcome["success"]:
			FactionAI.note_fight_lost(attempt["attackerId"], attempt["defenderId"])
		var looted := false
		if attempt["move"] == FactionAI.MOVE_SHORTFALL_STEAL:
			resolve_steal_outcome(outcome)
		elif outcome.get("warRaid", false) and outcome["success"]:
			looted = not _resolve_war_outcome(outcome)
		else:
			resolve_rivalry_outcome(outcome)
		Muscle.faction_settle_raiders(outcome, not outcome["success"])
		FactionAI.report_pair_move(attempt["attackerId"], attempt["defenderId"], attempt["move"], district_id, outcome["success"], looted)
	for entry in queued:
		if entry.get("move", "") == FactionAI.MOVE_STOCKPILE_RAID:
			Raiding.resolve_faction_stockpile_raid(entry["attackerId"], entry["targetId"], str(entry.get("warnedBy", "")), entry)


# A won war raid, by the war claim odds (R§3.12 "War claim policy"):
# takes the vein (then any war sell-off), else strips it. True if claimed.
static func _resolve_war_outcome(outcome: Dictionary) -> bool:
	var attacker_id: String = outcome["attackerId"]
	var site: Dictionary = Sites.find_site(outcome["veinSiteId"])
	var vein: Dictionary = site["factionVein"]
	if vein["factionId"] != outcome["defenderId"]:
		return false
	if Raiding.rolls_war_claim(attacker_id, outcome["defenderId"], vein):
		resolve_rivalry_outcome(outcome)
		sell_off_claimed_vein(site, attacker_id)
		return true
	resolve_steal_outcome(outcome)
	FactionAI.note_war_loot(attacker_id, vein["id"], outcome["defenderId"])
	return false


# The losing side of a rolled attempt loses 1 guard to injury: the raided
# vein's posts on a success, the attacker's Reserve on a failure (a war raid's
# failure injures its squad instead, Muscle.faction_settle_raiders).
static func _injure_rivalry_loser(outcome: Dictionary) -> void:
	if not outcome["success"]:
		if not outcome.has("squad"):
			Muscle.faction_injure_lowest(outcome["attackerId"], Muscle.faction_reserve(outcome["attackerId"]))
		return
	var site: Variant = Sites.find_site(outcome["veinSiteId"])
	var vein: Variant = site["factionVein"] if site != null else null
	if vein != null and vein["factionId"] == outcome["defenderId"]:
		Muscle.faction_injure_lowest(outcome["defenderId"], Muscle.faction_guards_at(vein))


# Applies one already-rolled outcome; a failed attempt is a no-op. On success:
# reassigns factionId (other fields unchanged), worsens the defender's relation
# toward the attacker, and queues a seed_claim map event (MapCanvas reads factionId
# live, so this plays whether the vein is new or just changed hands). Re-checks the
# site's current factionId against the outcome's recorded defenderId, since two
# attempts in the same batch can target the same vein -- already-flipped veins are
# silently skipped rather than transferred twice. A transfer is a Ticker
# headline (Barometer.push_headline).
static func resolve_rivalry_outcome(outcome: Dictionary) -> void:
	if not outcome["success"]:
		return

	var site: Variant = Sites.find_site(outcome["veinSiteId"])
	if site == null:
		return
	var vein: Variant = site["factionVein"]
	if vein == null or vein["factionId"] != outcome["defenderId"]:
		return

	FactionAI.note_loss(outcome["defenderId"], outcome["attackerId"], lost_vein_value(vein))
	Intel.gain(outcome["attackerId"], outcome["defenderId"], Intel.SOURCE_RAID)
	vein["factionId"] = outcome["attackerId"]
	adjust_relation(outcome["defenderId"], outcome["attackerId"], RIVALRY_RELATION_PENALTY)
	Barometer.push_headline(GameData.FACTION_ESCALATION["headlines"]["veinTaken"] % [
		String(vein["oreType"]).capitalize(),
		GameData.DISTRICTS[site["district"]]["name"],
		GameData.FACTIONS[outcome["defenderId"]]["shortName"],
		GameData.FACTIONS[outcome["attackerId"]]["shortName"],
	], "veinTaken", {
		"attacker": outcome["attackerId"], "defender": outcome["defenderId"],
		"ore": vein["oreType"], "district": site["district"],
	})
	MapEvents.queue_seed_claim(site["district"], vein["id"], outcome["attackerId"])


# A won shortfall steal (R§3.1 "Shortfall steal"): the vein stays the
# defender's, hard-harvested into the attacker's holdings
# (FactionSim.raid_harvest). Same loss, intel and relation bookkeeping as a
# taken vein, at the stolen ore's value. A failed attempt is a no-op.
static func resolve_steal_outcome(outcome: Dictionary) -> void:
	if not outcome["success"]:
		return
	var site: Variant = Sites.find_site(outcome["veinSiteId"])
	if site == null:
		return
	var vein: Variant = site["factionVein"]
	if vein == null or vein["factionId"] != outcome["defenderId"]:
		return
	var stolen := FactionSim.raid_harvest(outcome["attackerId"], vein)
	FactionAI.note_loss(outcome["defenderId"], outcome["attackerId"], float(Market.line_total("ore", Market.quote("ore", vein["oreType"]), stolen)))
	Intel.gain(outcome["attackerId"], outcome["defenderId"], Intel.SOURCE_RAID)
	adjust_relation(outcome["defenderId"], outcome["attackerId"], RIVALRY_RELATION_PENALTY)


# ── Day-1 starting veins ─────────────────────────────────────────────────
# New-game-only seeding so the other 5 factions don't feel absent while the daily
# NPC-claim tick slowly builds up. Reuses the site+vein mechanism but fabricates a
# brand-new site per starting vein. Each roster entry is one vein's fixed ore type
# (~2/3 the faction's primaryOre, the rest its secondaryOre). vein_growth.json sets
# the rest (R§1.8 "Day-one roster"): every vein starts at dayOneFactionGrowth, its
# district-rolled terroir tier is raised dayOneFactionTierBump steps, and the first
# dayOneFactionMaxLevelShare of each faction's roster starts at its tier's level
# cap, the rest one level below. District counts match data/districts.json's
# siteCap bump -- each district below appears in exactly that many starting veins.
# Each faction's districts are adjacent on the hex map (R§1.8 "Day-one roster").
const DAY_ONE_ROSTER: Dictionary = {
	"collective": [
		{ "district": "shoreditch", "ores": ["life", "life", "emotion", "life", "fate"] },
		{ "district": "kingscross", "ores": ["life", "emotion"] },
		{ "district": "whitechapel", "ores": ["life", "emotion"] },
	],
	"firm": [
		{ "district": "battersea", "ores": ["physics", "life", "physics"] },
		{ "district": "clapham", "ores": ["physics", "time", "physics"] },
		{ "district": "chelsea", "ores": ["physics", "time", "time"] },
	],
	"guild": [
		{ "district": "greenwich", "ores": ["time", "life", "time", "time", "life", "physics", "time"] },
		{ "district": "whitechapel", "ores": ["time", "physics"] },
	],
	"network": [
		{ "district": "kingscross", "ores": ["emotion", "emotion", "fate"] },
		{ "district": "camden", "ores": ["emotion", "emotion"] },
	],
	"conclave": [
		{ "district": "city", "ores": ["fate", "fate", "time", "life", "time"] },
		{ "district": "kensington", "ores": ["time", "life", "life"] },
		{ "district": "camden", "ores": ["fate", "time", "time"] },
	],
}


# The faction's New Game vein count: its day-one roster plus its share of the
# unowned-district seeding.
static func starting_vein_count(faction_id: String) -> int:
	var total := 0
	for group in DAY_ONE_ROSTER.get(faction_id, []):
		total += group["ores"].size()
	for district_seeding in GameData.TURF["unownedSeeding"].values():
		total += int(district_seeding.get(faction_id, 0))
	return total


# How far below its starting vein count a faction is, 0..1.
static func vein_shortfall(faction_id: String) -> float:
	var usual := maxi(starting_vein_count(faction_id), 1)
	return clampf(1.0 - float(Muscle.faction_veins_low_to_high(faction_id).size()) / usual, 0.0, 1.0)


# Called by DebugStart and (via seed_new_game_veins) New Game, always right after GameState.reset() -- never folded into
# reset() itself, since tests expect reset() to produce a bare state with empty sites.
static func seed_day_one_veins() -> void:
	var share: float = GameData.VEIN_GROWTH["dayOneFactionMaxLevelShare"]
	for faction_id in DAY_ONE_ROSTER.keys():
		var total := 0
		for group in DAY_ONE_ROSTER[faction_id]:
			total += group["ores"].size()
		var at_cap: int = roundi(total * share)
		var placed := 0
		for group in DAY_ONE_ROSTER[faction_id]:
			for ore_type in group["ores"]:
				_seed_day_one_vein(faction_id, group["district"], ore_type, placed < at_cap)
				placed += 1
	EventBus.mark_changed()


# New Game entry point: the faction rosters plus the unowned-district veins.
# DebugStart calls seed_day_one_veins() alone.
static func seed_new_game_veins() -> void:
	seed_day_one_veins()
	_seed_unowned_districts(GameData.VEIN_GROWTH["dayOneFactionMaxLevelShare"])
	EventBus.mark_changed()


# Districts with no factionPresence start with a split of faction veins (constants.json
# turf.unownedSeeding: district -> faction -> count). Ore type is rolled from the
# district's oreBias, so the roster has no fixed ore list. Counts stay within
# controlMargin - 1 of each other, leaving the district uncontrolled.
static func _seed_unowned_districts(max_level_share: float) -> void:
	var seeding: Dictionary = GameData.TURF["unownedSeeding"]
	for district_id in seeding:
		var total := 0
		for count in seeding[district_id].values():
			total += int(count)
		var at_cap: int = roundi(total * max_level_share)
		var placed := 0
		for faction_id in seeding[district_id]:
			for i in int(seeding[district_id][faction_id]):
				_seed_day_one_vein(faction_id, district_id, "", placed < at_cap)
				placed += 1


# Site/security roll exactly as a normal NPC claim, with the roster's ore type
# (rolled from the district's oreBias when empty), growth, tier bump and level.
# No MapEvents queueing or Notify/XP -- these veins exist from game start,
# nothing to animate.
static func _seed_day_one_vein(faction_id: String, district_id: String, ore_type: String, at_cap: bool) -> void:
	var vg: Dictionary = GameData.VEIN_GROWTH
	var order: Array = GameData.SITE_TIER_ORDER
	var rolled := Sites.roll_tier(district_id)
	var tier: String = order[mini(order.find(rolled) + int(vg["dayOneFactionTierBump"]), order.size() - 1)]
	var site := Sites.roll_new_site(district_id, tier)
	if ore_type != "":
		site["oreType"] = ore_type

	var vein := create_faction_vein(faction_id, site, int(vg["dayOneFactionGrowth"]))
	var cap: int = Cultivating.level_cap(vein)
	vein["level"] = cap if at_cap else maxi(1, cap - 1)
	site["factionVein"] = vein

	GameState.state["world"]["sites"].append(site)
