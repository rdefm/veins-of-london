extends "res://tests/test_base.gd"


# attacker and defender at war since day 1, the defender holding two veins
# with no guards or security, the attacker rich. Turns factionRivalry on.
static func _at_war(attacker: String, defender: String, day: int) -> void:
	GameState.reset()
	GameData.FACTION_RIVALRY = true
	GameState.state["world"]["sites"] = []
	for i in 2:
		var vein := { "id": "fv_pair%d" % i, "siteId": "site_pair%d" % i, "factionId": defender, "oreType": "time",
			"growth": 80, "level": 1, "security": "none", "features": { "cameras": 0, "alarm": false },
			"district": "shoreditch", "hospitability": { "tier": "saturated", "bonuses": [] } }
		GameState.state["world"]["sites"].append({ "id": "site_pair%d" % i, "district": "shoreditch", "tier": "saturated", "factionVein": vein })
	GameState.state["factions"][attacker]["resources"] = 1000000
	Muscle.faction_reserve(attacker)[0] = 30
	FactionAI._war()["wars"].append({ "parties": [attacker, defender], "startDay": 1, "lastHostileDay": 1,
		"weariness": { attacker: 0.0, defender: 0.0 } })
	FactionAI._war()["plans"][FactionAI.war_key(attacker, defender)] = FactionAI.new_war_plan()
	GameState.state["world"]["day"] = day


static func _queued_by(attacker: String) -> Array:
	return GameState.state["factionEscalation"]["queuedRaids"].filter(func(e: Dictionary) -> bool:
		return e["attackerId"] == attacker)


# Repeats a war raid on fv_pair0 (capped) until it is taken, or, unless
# claim_wanted, until it is first stripped; the site.
static func _land_war_raid(attacker: String, defender: String, claim_wanted: bool) -> Dictionary:
	for i in 40:
		GameState.state["factionEscalation"]["queuedRaids"] = [{ "attackerId": attacker, "targetId": defender,
			"veinId": "fv_pair0", "siteId": "site_pair0", "warRaid": true }]
		GameState.state["world"]["sites"][0]["factionVein"]["growth"] = 80
		Factions.apply_rivalry_resolution()
		var vein: Dictionary = GameState.state["world"]["sites"][0]["factionVein"]
		if vein["factionId"] != defender or (not claim_wanted and int(vein["growth"]) < 80):
			break
	return GameState.state["world"]["sites"][0]


func test_pair_war_queues_regular_then_big_raids() -> void:
	_at_war("firm", "guild", 2)
	FactionAI._apply_war_raids()
	var queued := _queued_by("firm")
	assert_eq(queued.size(), 1, "one regular raid")
	assert_true(queued[0]["warRaid"] and not queued[0].has("ambush"), "war raid, no ambush")
	assert_eq(int(FactionAI.side_plan("firm", "guild")["lastRaidDay"]), 2)

	_at_war("firm", "guild", 1 + int(FactionAI.war_doctrine("firm")["raidDayIntervalDays"]))
	FactionAI._apply_war_raids()
	queued = _queued_by("firm")
	assert_eq(queued.size(), 2, "every vein on a big raid day")
	assert_true(queued[0]["bigRaid"])
	GameData.FACTION_RIVALRY = false


func test_pair_war_claim_or_loot_by_doctrine() -> void:
	# Bases pushed past the clamp (0.05 / 0.95) and seeded, so each result is fixed.
	var guild: Dictionary = FactionAI.war_doctrine("guild")["claimPolicy"]
	var conclave: Dictionary = FactionAI.war_doctrine("conclave")["claimPolicy"]
	var bases := [guild["baseChance"], conclave["baseChance"]]
	guild["baseChance"] = -5.0
	conclave["baseChance"] = 5.0

	_at_war("guild", "firm", 2)
	Rng.set_seed(1)
	var site := _land_war_raid("guild", "firm", false)
	assert_eq(site["factionVein"]["factionId"], "firm", "stripped, not taken")
	assert_true(int(site["factionVein"]["growth"]) < 80, "stripped")

	_at_war("conclave", "firm", 2)
	site = _land_war_raid("conclave", "firm", true)
	assert_eq(site["factionVein"]["factionId"], "conclave", "claimed")

	guild["baseChance"] = bases[0]
	conclave["baseChance"] = bases[1]
	GameData.FACTION_RIVALRY = false


func test_pair_war_collective_sells_off_claim() -> void:
	_at_war("collective", "firm", 2)
	var data: Dictionary = GameData.FACTIONS["collective"]
	var spare: Array = GameData.ORE_TYPES.keys().filter(func(o: String) -> bool:
		return o != data["primaryOre"] and o != data["secondaryOre"])
	GameState.state["world"]["sites"][0]["factionVein"]["oreType"] = spare[0]
	var cfg: Dictionary = GameData.FACTION_ESCALATION["warSellOff"]
	var saved := cfg.duplicate()
	cfg["minChance"] = 1.0
	cfg["maxChance"] = 1.0
	var site := _land_war_raid("collective", "firm", true)
	cfg.merge(saved, true)
	assert_true(not ["collective", "firm"].has(site["factionVein"]["factionId"]), "sold on")
	GameData.FACTION_RIVALRY = false


func test_pair_war_prep() -> void:
	_at_war("conclave", "firm", 20)
	assert_true(FactionAI.in_war_prep("conclave"))
	GameData.FACTION_RIVALRY = false
	assert_true(not FactionAI.in_war_prep("conclave"), "no pair raids coming")


func test_truce_and_hold_stop_the_plan() -> void:
	_at_war("firm", "guild", 2)
	FactionAI.sign_truce("firm", "guild", {})
	FactionAI._apply_war_raids()
	assert_eq(_queued_by("firm").size(), 0, "truce")

	_at_war("firm", "collective", 2)
	FactionAI._apply_war_raids()
	assert_eq(_queued_by("firm").size(), 0, "held pair")
	GameData.FACTION_RIVALRY = false


func test_pair_war_raiders_return_or_are_injured() -> void:
	var seen := {}
	for i in 60:
		_at_war("firm", "guild", 2)
		FactionAI._apply_war_raids()
		var size := int(FactionAI.war_doctrine("firm")["squad"]["size"])
		assert_eq(Muscle.faction_away("firm").size(), size, "drawn")
		var before := int(Muscle.faction_reserve("firm")[0])
		GameState.state["factions"]["firm"]["resources"] = GameState.state["factions"]["guild"]["resources"]
		Rng.set_seed(i)
		Factions.apply_rivalry_resolution()
		var injured: int = Muscle.faction_state("firm")["injured"].size()
		var back := int(Muscle.faction_reserve("firm")[0]) - before
		assert_true((injured == size and back == 0) or (injured == 0 and back == size), "all hurt or all home")
		assert_eq(Muscle.faction_away("firm").size(), 0)
		seen[injured == 0] = true
		if seen.size() == 2:
			break
	assert_eq(seen.size(), 2, "saw both a success and a failure")
	GameData.FACTION_RIVALRY = false


func run() -> void:
	run_case("pair_war_raiders_return_or_are_injured", test_pair_war_raiders_return_or_are_injured)
	run_case("pair_war_queues_regular_then_big_raids", test_pair_war_queues_regular_then_big_raids)
	run_case("pair_war_claim_or_loot_by_doctrine", test_pair_war_claim_or_loot_by_doctrine)
	run_case("pair_war_collective_sells_off_claim", test_pair_war_collective_sells_off_claim)
	run_case("pair_war_prep", test_pair_war_prep)
	run_case("truce_and_hold_stop_the_plan", test_truce_and_hold_stop_the_plan)
