extends "res://tests/test_base.gd"

const Fixtures := preload("res://tests/support/fixtures.gd")


# A war with the Network from day 1: it knows where HQ is, has `reserve`
# (level counts) and no other guards; the player carries 40 time ore.
static func _war(reserve: Array = [0, 0, 3, 0, 0], intel: bool = true) -> void:
	GameState.reset()
	GameState.state["shares"] = Shares.new_state()
	GameState.state["world"]["sites"] = []
	GameState.state["factions"]["network"]["resources"] = 100000
	Muscle.faction_state("network")["reserve"] = reserve.duplicate()
	GameState.state["factions"]["network"]["stockpile"]["guards"] = Muscle.empty_counts()
	FactionAI._war()["wars"].append({ "parties": [Shares.PLAYER, "network"], "startDay": 1, "lastHostileDay": 1,
		"weariness": { Shares.PLAYER: 0.0, "network": 0.0 } })
	FactionAI._war()["plans"][FactionAI.war_key(Shares.PLAYER, "network")] = FactionAI.new_war_plan()
	if intel:
		Intel.raise("network", Shares.PLAYER, Intel.level_at(Intel.STOCKPILE_LOCATION))
	GameState.state["world"]["day"] = 3
	for ore_type in GameState.state["player"]["orichalchum"]:
		GameState.state["player"]["orichalchum"][ore_type] = 0
	GameState.state["player"]["orichalchum"]["time"] = 40


static func _land() -> void:
	FactionAI._apply_war_raids()
	GameState.state["world"]["day"] = 5
	Raiding.apply_raid_resolution()


static func _carried() -> int:
	return int(GameState.state["player"]["orichalchum"]["time"])


static func _home_guard(level: int) -> void:
	var g := Muscle.create_guard(level)
	g["post"] = Muscle.POST_HOME
	Muscle.guards().append(g)


static func _reserve_total(faction_id: String) -> int:
	return Muscle.counts_total(Muscle.faction_reserve(faction_id))


static func _injured(faction_id: String) -> int:
	return Muscle.faction_state(faction_id)["injured"].size()


func run() -> void:
	run_case("no_location_intel_no_hq_raid", func():
		_war([0, 0, 3, 0, 0], false)
		FactionAI._apply_war_raids()
		assert_eq(FactionAI.upcoming_hq_raids().size(), 0)
		assert_eq(_reserve_total("network"), 3)
	)

	run_case("scheduled_two_days_out_and_party_leaves_its_posts", func():
		_war()
		FactionAI._apply_war_raids()
		assert_eq(FactionAI.upcoming_hq_raids(), [{ "factionId": "network", "day": 5 }])
		assert_eq(Muscle.faction_away("network").size(), 1, "an undefended HQ takes one raider")
		assert_eq(_reserve_total("network"), 2)
		GameState.state["world"]["day"] = 4
		Raiding.apply_raid_resolution()
		assert_eq(FactionAI.upcoming_hq_raids().size(), 1)
	)

	run_case("party_is_the_fewest_guards_at_1_5x_defence", func():
		_war([0, 0, 0, 0, 0])
		GameState.state["world"]["sites"] = []
		Muscle.faction_state("network")["reserve"] = [6, 0, 0, 0, 0]
		_home_guard(2)
		_home_guard(2)
		var needed := float(GameData.HQ_RAID["strengthRatio"]) * FactionAI.hq_defence(Shares.PLAYER)
		var size := FactionAI.hq_party_size("network", Shares.PLAYER)
		assert_true(size > 0, "six L1 raiders can beat two L2 guards")
		var levels := Muscle.faction_raider_levels("network")
		assert_true(FactionAI.hq_party_strength("network", levels.slice(0, size)) >= needed)
		assert_true(FactionAI.hq_party_strength("network", levels.slice(0, size - 1)) < needed, "one fewer falls short")
		FactionAI._apply_war_raids()
		assert_eq(Muscle.faction_away("network").size(), size)
	)

	run_case("hq_kit_counts_toward_defence", func():
		_war()
		_home_guard(1)
		var bare := FactionAI.hq_defence(Shares.PLAYER)
		Fixtures.craft("shield", 1)
		GuardKit.stock_hq("shield", 1, 1)
		assert_almost_eq(FactionAI.hq_defence(Shares.PLAYER), bare + float(GameData.HQ_RAID["kitUnitWeight"]), 0.0001)
	)

	run_case("too_weak_a_party_no_raid", func():
		_war([1, 0, 0, 0, 0])
		for i in 4:
			_home_guard(3)
		FactionAI._apply_war_raids()
		assert_eq(FactionAI.upcoming_hq_raids().size(), 0)
		assert_eq(_reserve_total("network"), 1, "nobody left their post")
		assert_eq(int(GameState.state["factions"]["network"]["resources"]), 100000, "nothing paid")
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

	run_case("alarm_defend_fields_the_real_raiders", func():
		_war([0, 0, 0, 0, 0])
		Muscle.faction_state("network")["reserve"] = [0, 0, 0, 2, 0]
		_home_guard(1)
		GameState.state["home"]["security"].append(Home.ALARM_SECURITY_ID)
		_land()
		assert_eq(Home.pending_raid_by(), "network")
		assert_eq(_carried(), 40)
		var raiders := Home.hq_raider_levels()
		assert_true(not raiders.is_empty())
		assert_true(Home.trigger_defend())
		var enemies: Array = GameState.state["combat"]["enemies"] + GameState.state["combat"]["enemyQueue"]
		assert_eq(enemies.map(func(e: Dictionary) -> int: return int(e["level"])), raiders)
		assert_eq(GameState.state["combat"]["hqRaidBy"], "network")
		Home.resolve_defend_outcome(false, "network")
		assert_eq(_carried(), 20)
		assert_eq(Muscle.faction_away("network").size(), 0, "the party went home")
		assert_eq(_reserve_total("network"), 2)
	)

	run_case("defend_win_keeps_ore_and_injures_the_party", func():
		_war()
		GameState.state["home"]["security"].append(Home.ALARM_SECURITY_ID)
		_land()
		var size := Home.hq_raider_levels().size()
		Home.resolve_defend_outcome(true, "network")
		assert_eq(_carried(), 40)
		assert_eq(_injured("network"), size)
		assert_eq(Muscle.faction_away("network").size(), 0)
	)

	run_case("no_alarm_loses_ore_at_once", func():
		_war()
		_land()
		assert_true(not Home.has_pending_raid())
		assert_eq(_carried(), 20)
		assert_eq(_reserve_total("network"), 3, "a raid that got in returns its party")
	)

	run_case("ignored_alarm_loses_ore", func():
		_war()
		GameState.state["home"]["security"].append(Home.ALARM_SECURITY_ID)
		_land()
		Home._expire_pending_raid()
		assert_eq(_carried(), 20)
		assert_eq(Home.pending_raid_by(), "")
		assert_true(not GameState.state["home"].has("hqRaiders"))
	)

	run_case("raider_loses_hq_location_after_the_raid", func():
		_war()
		_land()
		assert_eq(Intel.meter("network", Shares.PLAYER), Intel.level_at(Intel.HOLDINGS) - 1)
		GameState.state["world"]["day"] = 6
		FactionAI._apply_war_raids()
		assert_eq(FactionAI.upcoming_hq_raids().size(), 0, "no repeat until the intel is back")
	)

	run_case("a_second_hq_raid_lands_the_first_undefended", func():
		_war()
		GameState.state["home"]["security"].append(Home.ALARM_SECURITY_ID)
		_land()
		Home.land_hq_raid({ "attackerId": "firm", "squad": [{ "level": 1, "post": "reserve" }] })
		assert_eq(_carried(), 20, "the first raid got in")
		assert_eq(Home.pending_raid_by(), "firm")
		assert_eq(Muscle.faction_away("network").size(), 0)
	)

	run_case("a_party_with_nobody_left_is_called_off", func():
		_war()
		GameState.state["home"]["security"].append(Home.ALARM_SECURITY_ID)
		_land()
		GameState.state["home"]["hqRaiders"]["squad"] = []
		assert_true(not Home.trigger_defend())
		assert_eq(_carried(), 40)
		assert_true(not Home.has_pending_raid())
	)

	run_case("war_ending_first_returns_the_party", func():
		_war()
		FactionAI._apply_war_raids()
		FactionAI._drop_war(FactionAI.wars_of(Shares.PLAYER)[0])
		assert_eq(Muscle.faction_away("network").size(), 0)
		assert_eq(_reserve_total("network"), 3)
	)

	run_case("away_party_survives_save_and_load", func():
		_war()
		FactionAI._apply_war_raids()
		var total := Muscle.counts_total(Muscle.faction_all_counts("network"))
		GameState.state = JSON.parse_string(JSON.stringify(GameState.state))
		assert_eq(Muscle.counts_total(Muscle.faction_all_counts("network")), total)
		GameState.state["world"]["day"] = 5
		Raiding.apply_raid_resolution()
		assert_eq(Muscle.counts_total(Muscle.faction_all_counts("network")), total)
	)

	run_case("every_war_raid_on_the_player_gains_intel", func():
		_war([0, 0, 3, 0, 0], false)
		var vein := Fixtures.seed_vein("pv_hq", 50)
		GameState.state["factionEscalation"]["queuedRaids"].append({ "attackerId": "network", "targetId": Shares.PLAYER,
			"veinId": vein["id"], "move": FactionAI.MOVE_VEIN_RAID, "warRaid": true, "squad": Muscle.faction_draw_raiders("network", 1) })
		var before := Intel.meter("network", Shares.PLAYER)
		Raiding.apply_raid_resolution()
		assert_eq(Intel.meter("network", Shares.PLAYER), before + int(GameData.INTEL["gain"]["raid"]))
	)

	run_case("an_enemy_short_of_location_buys_it_from_the_network", func():
		_war([0, 0, 0, 0, 0], false)
		FactionAI._war()["wars"].append({ "parties": [Shares.PLAYER, "firm"], "startDay": 1, "lastHostileDay": 1,
			"weariness": { Shares.PLAYER: 0.0, "firm": 0.0 } })
		FactionAI._war()["plans"][FactionAI.war_key(Shares.PLAYER, "firm")] = FactionAI.new_war_plan()
		GameState.state["factions"]["firm"]["resources"] = 1000
		var price := int(GameData.FACTION_ESCALATION["sellIntel"]["price"])
		FactionAI._buy_hq_intel()
		assert_eq(Intel.meter("firm", Shares.PLAYER), int(GameData.FACTION_ESCALATION["sellIntel"]["amount"]))
		assert_eq(int(GameState.state["factions"]["firm"]["resources"]), 1000 - price)
		assert_eq(Intel.meter("network", Shares.PLAYER), 0, "the broker doesn't buy from itself")
		Intel.set_privacy(Shares.PLAYER, 5)
		FactionAI._buy_hq_intel()
		assert_eq(int(GameState.state["factions"]["firm"]["resources"]), 1000 - price, "privacy stops the sale")
	)

	run_case("hq_squad_doctrine_is_gone", func():
		for faction_id in GameData.FACTIONS:
			var doctrine: Dictionary = FactionAI.war_doctrine(faction_id)
			assert_true(not doctrine.has("hqSquad") and not doctrine.has("hqRaidAfterRaids"), faction_id)
	)

	run_case("faction_hq_raid_loots_stockpile", func():
		var was := GameData.FACTION_RIVALRY
		GameData.FACTION_RIVALRY = true
		GameState.reset()
		Intel.raise("network", "firm", Intel.level_at(Intel.STOCKPILE_LOCATION))
		GameState.state["factions"]["firm"]["stockpile"]["guards"] = Muscle.empty_counts()
		GameState.state["factions"]["network"]["resources"] = 1000000000
		GameState.state["factions"]["firm"]["resources"] = 0
		FactionSim.add_ore("firm", "time", 100)
		var before := FactionSim.ore_held("firm", "time")
		var raid := { "attackerId": "network", "squad": Muscle.faction_draw_raiders("network", 1) }
		Raiding.resolve_faction_stockpile_raid("network", "firm", "", raid)
		assert_true(FactionSim.ore_held("firm", "time") < before)
		assert_eq(Muscle.faction_away("network").size(), 0)
		assert_eq(_injured("network"), 0, "a won raid sends its party home")
		GameData.FACTION_RIVALRY = was
	)

	run_case("faction_hq_raid_failure_injures_its_party", func():
		var was := GameData.FACTION_RIVALRY
		GameData.FACTION_RIVALRY = true
		GameState.reset()
		Intel.raise("network", "firm", Intel.level_at(Intel.STOCKPILE_LOCATION))
		GameState.state["factions"]["network"]["resources"] = 0
		GameState.state["factions"]["firm"]["resources"] = 1000000000
		Muscle.faction_state("network")["reserve"] = [0, 2, 0, 0, 0]
		var raid := { "attackerId": "network", "squad": Muscle.faction_draw_raiders("network", 2) }
		Raiding.resolve_faction_stockpile_raid("network", "firm", "", raid)
		assert_eq(_injured("network"), 2)
		GameData.FACTION_RIVALRY = was
	)

	run_case("faction_pair_queues_hq_raid_with_its_party", func():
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
	FactionAI._war()["plans"][FactionAI.war_key("network", "firm")] = FactionAI.new_war_plan()
	Muscle.faction_state("network")["reserve"] = [0, 0, 0, 6, 0]
	GameState.state["factions"]["firm"]["stockpile"]["guards"] = [2, 0, 0, 0, 0]
	FactionAI._queue_pair_hq_raids()
	assert_eq(GameState.state["factionEscalation"]["queuedRaids"].size(), 0, "no location intel, no raid")
	Intel.raise("network", "firm", Intel.level_at(Intel.STOCKPILE_LOCATION))
	FactionAI._queue_pair_hq_raids()
	var queued: Array = GameState.state["factionEscalation"]["queuedRaids"]
	assert_eq(queued.size(), 1)
	if queued.size() == 1:
		assert_true(queued[0]["hq"])
		assert_eq(queued[0]["targetId"], "firm")
		assert_true(not queued[0]["squad"].is_empty())
		var levels: Array = queued[0]["squad"].map(func(r: Dictionary) -> int: return int(r["level"]))
		assert_true(FactionAI.hq_party_strength("network", levels) >= float(GameData.HQ_RAID["strengthRatio"]) * FactionAI.hq_defence("firm"))
