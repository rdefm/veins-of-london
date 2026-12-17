extends "res://tests/test_base.gd"

# R§3.1 "War plans": an establishment faction's war-doctrine overrides.


static func _player_vein(id: String, growth: int) -> void:
	var site_id := "site_" + id
	GameState.state["world"]["sites"].append({ "id": site_id, "district": "shoreditch", "claimed": true, "factionVein": null })
	GameState.state["player"]["veins"].append({ "id": id, "siteId": site_id, "oreType": "time", "growth": growth,
		"level": 1, "security": "none", "guardKit": {}, "district": "shoreditch" })


static func _at_war(day: int) -> void:
	FactionAI._war()["wars"].append({ "parties": [Shares.PLAYER, "conclave"], "startDay": day, "lastHostileDay": day,
		"weariness": { Shares.PLAYER: 0.0, "conclave": 0.0 } })
	FactionAI._war()["plans"][FactionAI.war_key(Shares.PLAYER, "conclave")] = FactionAI.new_war_plan()


static func _fresh(day: int) -> void:
	GameState.reset()
	GameState.state["world"]["sites"] = []
	GameState.state["player"]["veins"] = []
	GameState.state["world"]["day"] = day
	GameState.state["factions"]["conclave"]["resources"] = 100000
	Muscle.faction_reserve("conclave")[0] = 40


# The Conclave vein the player claims, worth far less than their own.
static func _take_conclave_vein() -> void:
	var vein := { "id": "taken", "siteId": "site_taken", "factionId": "conclave", "oreType": "time",
		"growth": 10, "level": 1, "security": "none", "features": { "cameras": 0, "alarm": false }, "district": "shoreditch" }
	GameState.state["world"]["sites"].append({ "id": "site_taken", "district": "shoreditch", "claimed": false, "factionVein": vein })
	Raiding.claim_vein("site_taken")


# Vein ids of the war raids queued on each of `days` days.
static func _raid_days(days: int) -> Array:
	var raids := []
	for i in mini(days, 60):
		GameState.state["factionEscalation"]["queuedRaids"] = []
		FactionAI._apply_war_raids()
		var ids := []
		for entry in GameState.state["factionEscalation"]["queuedRaids"]:
			ids.append(entry["veinId"])
		if not ids.is_empty():
			raids.append(ids)
		GameState.state["world"]["day"] += 1
	return raids


func test_establishment_overrides_war_doctrine() -> void:
	var data: Dictionary = GameData.FACTIONS["conclave"]
	var overrides: Dictionary = data["establishment"]["warDoctrine"]
	var doctrine := FactionAI.war_doctrine("conclave")
	for key in overrides:
		assert_eq(doctrine[key], overrides[key], key)
	assert_eq(doctrine["squad"], data["warDoctrine"]["squad"], "unlisted keys keep the baseline")
	assert_eq(FactionAI.war_doctrine("firm"), GameData.FACTIONS["firm"]["warDoctrine"])


func test_taken_vein_is_retaken_first_within_delay() -> void:
	_fresh(10)
	_player_vein("rich", 100)
	_at_war(10)
	# A raid earlier today: even a slow cadence must not outlast the delay.
	FactionAI._war()["plans"][FactionAI.war_key(Shares.PLAYER, "conclave")]["lastRaidDay"] = 10
	_take_conclave_vein()
	var data: Dictionary = GameData.FACTIONS["conclave"]["establishment"]["warDoctrine"]
	var saved: int = data["raidCadenceDays"]
	data["raidCadenceDays"] = 30
	var delay: int = data["retakeDelayDays"]
	var raids := _raid_days(delay + 1)
	data["raidCadenceDays"] = saved
	assert_eq(raids, [["taken"]], "one retake raid, inside the delay")


func test_taken_vein_is_forgotten_once_retaken() -> void:
	_fresh(10)
	_take_conclave_vein()
	assert_eq(FactionAI.retake_targets("conclave"), ["taken"])
	var vein: Dictionary = Cultivating.find_vein("taken")
	Raiding.transfer_player_vein_to_faction(vein, Sites.find_site("site_taken"), "conclave")
	assert_eq(FactionAI.retake_targets("conclave"), [])


func test_only_an_establishment_faction_retakes() -> void:
	_fresh(10)
	FactionAI.note_vein_taken("firm", "anything")
	assert_eq(FactionAI.retake_targets("firm"), [])


func test_conclave_war_raids_tighter_than_baseline() -> void:
	var tight := _war_raid_count()
	var data: Dictionary = GameData.FACTIONS["conclave"]["establishment"]
	var saved: Dictionary = data["warDoctrine"]
	data.erase("warDoctrine")
	var baseline := _war_raid_count()
	data["warDoctrine"] = saved
	assert_true(tight[0] > baseline[0], "more raid days: %d v %d" % [tight[0], baseline[0]])
	assert_true(tight[1] > baseline[1], "more big raid days: %d v %d" % [tight[1], baseline[1]])


# [raid days, big raid days] over 20 days at war on two player veins.
static func _war_raid_count() -> Array:
	_fresh(1)
	_player_vein("one", 80)
	_player_vein("two", 80)
	_at_war(1)
	var raids := _raid_days(20)
	return [raids.size(), raids.filter(func(ids: Array) -> bool: return ids.size() > 1).size()]


func run() -> void:
	run_case("establishment_overrides_war_doctrine", test_establishment_overrides_war_doctrine)
	run_case("taken_vein_is_retaken_first_within_delay", test_taken_vein_is_retaken_first_within_delay)
	run_case("taken_vein_is_forgotten_once_retaken", test_taken_vein_is_forgotten_once_retaken)
	run_case("only_an_establishment_faction_retakes", test_only_an_establishment_faction_retakes)
	run_case("conclave_war_raids_tighter_than_baseline", test_conclave_war_raids_tighter_than_baseline)
