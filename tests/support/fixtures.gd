extends RefCounted

# Shared synthetic state-dict builders for tests. Static; use via
# `const Fixtures := preload("res://tests/support/fixtures.gd")`.
#   site(id, ore, tier, claimed, faction_vein, district, bonuses)  world site dict (shoreditch by default)
#   site_with_vein(id, vein)                               unclaimed shoreditch site holding a faction vein
#   player_vein(id, site_id, district, ore, growth, tier, bonuses)  claimed player vein dict
#   player_vein_with(overrides)                            default shoreditch player vein "v1", keys overridden
#   seed_vein(id, growth, ore) -> vein                     append a claimed site + its player vein to state
#   seed_faction_vein(id, growth, faction, ore) -> vein    append a site holding a real faction vein to state
#   alarmed_vein(id, district, ore)                        player vein with the "alarm" upgrade, growth 40
#   enemy(name, hp, hp_max, koed, speed, is_mugging, ability)  combat enemy dict
#   ally(name, hp, hp_max, koed, speed)                    combat ally dict
#   dial(loaded_recipe_keys, current_charge, max_charge)   tier-1 dial with the given complications loaded
#   dial_with_loaded(recipe_key, tier, charge)             impact-movement dial with one complication at detent 0
#   install_objectives(entries) -> original                swap GameData.OBJECTIVES; returns the table to restore
#   has_notification(text) -> bool                         any notification in state with exactly this text
#   craft(recipe_key, qty, tier)                           file crafted units through Crafting.file_crafted()
#   board_reserve_goal(weekly_expenses)                   enable meetings (day 10, week 1) and choose the real Financial reserve card
#   kit_units(pool) -> units                               a fight's kit pool's items + reserved + used, by recipe then tier


static func site(id: String, ore_type: String, tier: String, claimed: bool = false, faction_vein: Variant = null, district: String = "shoreditch", bonuses: Array = []) -> Dictionary:
	return {
		"id": id, "district": district, "tier": tier, "oreType": ore_type,
		"bonuses": bonuses, "discoveredDay": 1, "claimed": claimed, "factionVein": faction_vein,
		"hasNaturalVein": false,
	}


static func site_with_vein(id: String, vein: Dictionary) -> Dictionary:
	return {
		"id": id, "district": "shoreditch", "tier": "fair", "oreType": vein["oreType"],
		"bonuses": [], "discoveredDay": 1, "claimed": false, "factionVein": vein,
		"hasNaturalVein": false,
	}


static func player_vein(id: String, site_id: String, district: String, ore_type: String, growth: int, tier: String, bonuses: Array = []) -> Dictionary:
	return {
		"id": id, "district": district, "oreType": ore_type, "growth": growth,
		"security": "none", "alarmUpgrades": [], "location": "Test Alley",
		"claimedOnDay": 1, "siteId": site_id, "hospitability": { "tier": tier, "bonuses": bonuses },
		"rampantDays": 0,
	}


static func player_vein_with(overrides: Dictionary = {}) -> Dictionary:
	var vein := player_vein("v1", "s1", "shoreditch", "time", 20, "fair")
	for key in overrides:
		vein[key] = overrides[key]
	return vein


static func seed_vein(id: String, growth: int, ore_type: String = "life") -> Dictionary:
	var vein := player_vein(id, "site_%s" % id, "shoreditch", ore_type, growth, "fair")
	GameState.state["world"]["sites"].append(site("site_%s" % id, ore_type, "fair", true))
	GameState.state["player"]["veins"].append(vein)
	return vein


static func seed_faction_vein(id: String, growth: int, faction_id: String = "collective", ore_type: String = "life") -> Dictionary:
	var faction_site := site("site_%s" % id, ore_type, "fair")
	var vein := Factions.create_faction_vein(faction_id, faction_site, growth)
	vein["id"] = id
	faction_site["factionVein"] = vein
	GameState.state["world"]["sites"].append(faction_site)
	return vein


static func alarmed_vein(id: String, district: String, ore_type: String) -> Dictionary:
	return {
		"id": id, "siteId": "site_" + id, "district": district,
		"oreType": ore_type, "growth": 40, "security": "none",
		"alarmUpgrades": ["alarm"], "location": "Test Street",
	}


static func enemy(name: String, hp: int = 20, hp_max: int = 20, koed: bool = false, speed: int = 10, is_mugging: bool = false, ability = null) -> Dictionary:
	return {
		"name": name, "hp": hp, "hpMax": hp_max, "attackMin": 1, "attackMax": 1,
		"isMugging": is_mugging, "weapon": null, "ability": ability, "evadeChance": 0.0,
		"speed": speed, "koed": koed,
	}


static func ally(name: String, hp: int = 20, hp_max: int = 20, koed: bool = false, speed: int = 10) -> Dictionary:
	return {
		"contactId": name.to_lower(), "name": name, "hp": hp, "hpMax": hp_max,
		"attackMin": 1, "attackMax": 1, "stash": 0, "healAmount": 0, "speed": speed,
		"koed": koed,
	}


static func dial(loaded_recipe_keys: Array, current_charge: int = 3, max_charge: int = 5) -> Dictionary:
	var loaded: Array = []
	for key in loaded_recipe_keys:
		loaded.append({ "recipeKey": key, "tier": 1 })
	return {
		"level": 1, "xp": 0, "currentCharge": current_charge, "maxCharge": max_charge,
		"rechargeRate": 0, "combatRegenTurnCounter": 0, "lastRegenDay": 1,
		"capacityMax": Dial.capacity_max(1), "movement": null, "loadedComplications": loaded,
	}


static func dial_with_loaded(recipe_key: String, tier: int, charge: int) -> Dictionary:
	return {
		"level": 1, "xp": 0, "currentCharge": charge, "maxCharge": 20, "rechargeRate": 2.0,
		"combatRegenTurnCounter": 0, "lastRegenDay": GameState.state["world"]["day"],
		"capacityMax": 4, "movement": { "archetype": "impact", "tier": 1 },
		"loadedComplications": [{ "recipeKey": recipe_key, "tier": tier, "detent": 0 }],
	}


static func install_objectives(entries: Dictionary) -> Dictionary:
	var original: Dictionary = GameData.OBJECTIVES
	GameData.OBJECTIVES = entries.duplicate(true)
	return original


static func has_notification(text: String) -> bool:
	for n in GameState.state["notifications"]:
		if n["text"] == text:
			return true
	return false


# Files qty crafted units of recipe_key at tier through Crafting.file_crafted(),
# the path every player craft takes (inventory, craftedCounts, side effects).
static func craft(recipe_key: String, qty: int = 1, tier: int = 1) -> void:
	Crafting.file_crafted(recipe_key, tier, qty, false, Crafting.calc_cost(recipe_key, 1), int(GameData.RECIPES[recipe_key]["xpReward"]))


# Every unit a fight's kit pool holds, wherever it is: items, reserved
# (committed to a planned action) and used, merged by recipe then tier.
static func kit_units(pool: Dictionary) -> Dictionary:
	var units := {}
	for part in ["items", "reserved", "used"]:
		var buckets: Dictionary = pool.get(part, {})
		for recipe_key in buckets:
			if not units.has(recipe_key):
				units[recipe_key] = {}
			for tier_key in buckets[recipe_key]:
				units[recipe_key][tier_key] = int(units[recipe_key].get(tier_key, 0)) + int(buckets[recipe_key][tier_key])
	return units


# Enables board meetings and makes the real data's Financial reserve rung
# (fin_reserve) the active goal, against `weekly_expenses` of last-day
# expenses and an empty float.
static func board_reserve_goal(weekly_expenses: int = 100) -> void:
	GameState.state["world"]["day"] = 10
	GameState.state["boardMeetings"]["enabled"] = true
	GameState.state["boardMeetings"]["week"] = 1
	GameState.state["businessStats"]["days"] = [{ "day": 9, "expenses": weekly_expenses }]
	GameState.state["business"]["float"] = 0
	BoardMeetings.agenda(1)
	var result := BoardMeetings.choose(BoardMeetings.card_id("financial", "fin_reserve"))
	assert(result["ok"], "fin_reserve should be on the agenda")


# A faction vein hardened to a ward rune with `count` level-1 guards posted.
static func fortify(vein: Dictionary, count: int = 1) -> Dictionary:
	vein["security"] = "warded"
	vein["guards"] = FactionSim.stockpile_counts(count)
	return vein


# Puts a faction on the standard wage table and a mostly-L1 hiring mix, for
# tests of the wage mechanics; returns what restore_faction_pay() needs.
static func standard_faction_pay(faction_id: String) -> Dictionary:
	var data: Dictionary = GameData.FACTIONS[faction_id]
	var authored := { "guardWageMult": data["guardWageMult"], "muscleOdds": data["muscleOdds"], "freeGuardsPerWeek": data.get("freeGuardsPerWeek", 0), "volunteerGuards": data.get("volunteerGuards", 0) }
	data["guardWageMult"] = 1.0
	data["freeGuardsPerWeek"] = 0
	data["volunteerGuards"] = 0
	data["muscleOdds"] = [75, 20, 5, 0, 0]
	return authored


static func restore_faction_pay(faction_id: String, authored: Dictionary) -> void:
	GameData.FACTIONS[faction_id].merge(authored, true)
