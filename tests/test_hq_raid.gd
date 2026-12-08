extends "res://tests/test_base.gd"

const Fixtures := preload("res://tests/support/fixtures.gd")


# A war with the Network from day 1, its raid count at the HQ threshold.
static func _war(raids: int = -1) -> void:
	GameState.reset()
	GameState.state["shares"] = Shares.new_state()
	GameState.state["factions"]["network"]["resources"] = 100000
	FactionAI._war()["wars"].append({ "parties": [Shares.PLAYER, "network"], "startDay": 1, "lastHostileDay": 1,
		"weariness": { Shares.PLAYER: 0.0, "network": 0.0 } })
	var plan := FactionAI.new_war_plan()
	plan["raidsSinceHq"] = _after() if raids < 0 else raids
	FactionAI._war()["plans"][FactionAI.war_key(Shares.PLAYER, "network")] = plan
	GameState.state["world"]["day"] = 3
	for ore_type in GameState.state["player"]["orichalchum"]:
		GameState.state["player"]["orichalchum"][ore_type] = 0
	GameState.state["player"]["orichalchum"]["time"] = 40


static func _after() -> int:
	return int(FactionAI.war_doctrine("network")["hqRaidAfterRaids"])


static func _land() -> void:
	FactionAI._apply_war_raids()
	GameState.state["world"]["day"] = 5
	Raiding.apply_raid_resolution()


static func _carried() -> int:
	return int(GameState.state["player"]["orichalchum"]["time"])


func run() -> void:
	run_case("below_threshold_no_hq_raid", func():
		_war(_after() - 1)
		FactionAI._apply_war_raids()
		assert_eq(FactionAI.upcoming_hq_raids().size(), 0)
	)

	run_case("scheduled_two_days_out_and_count_restarts", func():
		_war()
		FactionAI._apply_war_raids()
		assert_eq(FactionAI.upcoming_hq_raids(), [{ "factionId": "network", "day": 5 }])
		assert_eq(int(FactionAI.war_plan("network", Shares.PLAYER)["raidsSinceHq"]), 0)
		GameState.state["world"]["day"] = 4
		Raiding.apply_raid_resolution()
		assert_eq(FactionAI.upcoming_hq_raids().size(), 1)
	)

	run_case("warned_with_a_source", func():
		_war()
		FactionAI._apply_war_raids()
		assert_eq(RaidForecast.visible_hq_raids().size(), 0)
		var before: int = GameState.state["messages"].get("archie", []).size()
		Intel.raise(Shares.PLAYER, "network", Intel.level_at(GameData.RAID_FORECAST["intelLevel"]))
		RaidForecast.send_warnings()
		RaidForecast.send_warnings()
		assert_eq(GameState.state["messages"].get("archie", []).size(), before + 1)
	)

	run_case("alarm_defend_fields_hq_squad", func():
		_war()
		GameState.state["home"]["security"].append(Home.ALARM_SECURITY_ID)
		_land()
		assert_eq(Home.pending_raid_by(), "network")
		assert_eq(_carried(), 40)
		assert_true(Home.trigger_defend())
		assert_eq(GameState.state["combat"]["enemies"].size() + GameState.state["combat"]["enemyQueue"].size(), int(FactionAI.war_doctrine("network")["hqSquad"]["size"]))
		assert_eq(GameState.state["combat"]["hqRaidBy"], "network")
		Home.resolve_defend_outcome(false, "network")
		assert_eq(_carried(), 20)
	)

	run_case("defend_win_keeps_ore", func():
		_war()
		Home.resolve_defend_outcome(true, "network")
		assert_eq(_carried(), 40)
	)

	run_case("no_alarm_loses_ore_at_once", func():
		_war()
		_land()
		assert_true(not Home.has_pending_raid())
		assert_eq(_carried(), 20)
	)

	run_case("ignored_alarm_loses_ore", func():
		_war()
		GameState.state["home"]["security"].append(Home.ALARM_SECURITY_ID)
		_land()
		Home._expire_pending_raid()
		assert_eq(_carried(), 20)
		assert_eq(Home.pending_raid_by(), "")
	)

	run_case("faction_hq_raid_loots_stockpile", func():
		var was := GameData.FACTION_RIVALRY
		GameData.FACTION_RIVALRY = true
		var squad: Dictionary = FactionAI.war_doctrine("network")["hqSquad"]
		var bonus: float = squad["oddsBonus"]
		squad["oddsBonus"] = 1.0
		GameState.reset()
		Intel.raise("network", "firm", Intel.level_at(Intel.STOCKPILE_LOCATION))
		GameState.state["factions"]["firm"]["stockpile"]["guards"] = {}
		FactionSim.add_ore("firm", "time", 100)
		var before := FactionSim.ore_held("firm", "time")
		Raiding.resolve_faction_stockpile_raid("network", "firm", "", true)
		assert_true(FactionSim.ore_held("firm", "time") < before)
		squad["oddsBonus"] = bonus
		GameData.FACTION_RIVALRY = was
	)

	run_case("faction_pair_queues_stockpile_raid_in_force", func():
		var was := GameData.FACTION_RIVALRY
		GameData.FACTION_RIVALRY = true
		_pair_case()
		GameData.FACTION_RIVALRY = was
	)


func _pair_case() -> void:
	GameState.reset()
	GameState.state["factions"]["network"]["resources"] = 100000
	FactionAI._war()["wars"].append({ "parties": ["network", "firm"], "startDay": 1, "lastHostileDay": 1,
		"weariness": { "network": 0.0, "firm": 0.0 } })
	var plan := FactionAI.new_war_plan()
	plan["sides"] = { "network": { "lastRaidDay": -1, "lastBigRaidDay": -1, "raidsSinceHq": _after() } }
	FactionAI._war()["plans"][FactionAI.war_key("network", "firm")] = plan
	Intel.raise("network", "firm", Intel.level_at(Intel.STOCKPILE_LOCATION))
	FactionAI._apply_war_raids()
	var queued: Array = GameState.state["factionEscalation"]["queuedRaids"]
	assert_eq(queued.size(), 1)
	if queued.size() == 1:
		assert_true(queued[0]["hq"])
		assert_eq(queued[0]["targetId"], "firm")
