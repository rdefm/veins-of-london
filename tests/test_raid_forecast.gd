extends "res://tests/test_base.gd"

const Fixtures := preload("res://tests/support/fixtures.gd")


# A war with the Firm from day 1, three player veins, `days_out` days before
# its first big raid day's alarms.
static func _war(days_out: int) -> void:
	GameState.reset()
	GameState.state["shares"] = Shares.new_state()
	GameState.state["world"]["sites"] = []
	GameState.state["player"]["veins"] = []
	for i in 3:
		Fixtures.seed_vein("pv_%d" % i, 50)
	GameState.state["factions"]["firm"]["resources"] = 100000
	Muscle.faction_reserve("firm")[0] = 30
	Factions.adjust_player_relation("firm", -60 - int(GameState.state["factions"]["firm"]["relation"]))
	GameState.state["factionStances"]["player"]["firm"]["stance"] = FactionAI.HOSTILE
	GameState.state["world"]["day"] = 1
	FactionAI.note_hostile_act("firm", "player")
	FactionAI.update_stances()
	FactionAI.update_wars()
	GameState.state["world"]["day"] = _land_day() - days_out


static func _land_day() -> int:
	return 1 + int(FactionAI.war_doctrine("firm")["raidDayIntervalDays"]) + 1


static func _lead() -> int:
	return int(GameData.RAID_FORECAST["leadDays"])


static func _set_intel(level_key: String) -> void:
	Intel.raise(Shares.PLAYER, "firm", Intel.level_at(GameData.RAID_FORECAST[level_key]))


static func _archie_count() -> int:
	return GameState.state["messages"].get("archie", []).size()


static func _last_archie() -> String:
	return GameState.state["messages"]["archie"][-1]["text"]


static func _brief_rows() -> Array:
	return DailyBrief.items().filter(func(r: Dictionary) -> bool: return r["kind"] == "raidDay")


func run() -> void:
	run_case("no_source_no_warning", func():
		_war(_lead())
		var before := _archie_count()
		RaidForecast.send_warnings()
		assert_true(RaidForecast.visible_raids().is_empty())
		assert_true(_brief_rows().is_empty())
		assert_eq(_archie_count(), before)
	)

	run_case("intel_unlocks_the_day_and_higher_intel_the_veins", func():
		_war(_lead())
		_set_intel("intelLevel")
		var raids := RaidForecast.visible_raids()
		assert_eq(raids.size(), 1)
		assert_eq(int(raids[0]["day"]), _land_day())
		assert_true(raids[0]["veinIds"].is_empty(), "no veins yet")
		_set_intel("targetsLevel")
		assert_eq(RaidForecast.visible_raids()[0]["veinIds"].size(), 3)
		assert_eq(_brief_rows().size(), 1)
		var entry: String = String(GameData.RAID_FORECAST["targetEntry"]).format({
			"district": GameData.DISTRICTS["shoreditch"]["name"], "ore": GameData.ORE_TYPES["life"]["name"], "level": 1,
		})
		assert_eq(String(_brief_rows()[0]["consequence"]).count(entry), 3, "every target listed")
	)

	run_case("prophets_breath_and_raid_warnings_each_unlock_it", func():
		_war(_lead())
		ActiveEffects.apply(ActiveEffects.PROPHETS_BREATH, 1)
		assert_eq(RaidForecast.visible_raids().size(), 1, "breath")
		_war(_lead())
		Intel.set_raid_warnings(Shares.PLAYER, 14)
		assert_eq(RaidForecast.visible_raids().size(), 1, "warnings")
	)

	run_case("nothing_before_the_lead_time", func():
		_war(_lead() + 1)
		Intel.set_raid_warnings(Shares.PLAYER, 14)
		assert_true(RaidForecast.visible_raids().is_empty())
	)

	run_case("an_intel_gain_texts_the_warning_at_once", func():
		_war(_lead())
		var before := _archie_count()
		_set_intel("intelLevel")
		assert_eq(_archie_count(), before + 1)
	)

	run_case("follow_ups_when_the_raid_is_held_back_on_and_moved", func():
		_war(_lead())
		Intel.set_raid_warnings(Shares.PLAYER, 14)
		RaidForecast.send_warnings()
		var before := _archie_count()
		GameState.state["factions"]["firm"]["resources"] = 0
		RaidForecast.send_warnings()
		RaidForecast.send_warnings()
		assert_eq(_archie_count(), before + 1, "on hold, once")
		assert_true(_last_archie().contains(GameData.RAID_FORECAST["lines"]["off"]))
		GameState.state["factions"]["firm"]["resources"] = 100000
		Muscle.faction_reserve("firm")[0] = 30
		GameState.state["world"]["day"] = _land_day()
		RaidForecast.send_warnings()
		assert_eq(_archie_count(), before + 2)
		assert_true(_last_archie().contains("back on"))
		GameState.state["world"]["day"] = _land_day() + 1
		RaidForecast.send_warnings()
		assert_eq(_archie_count(), before + 3)
		assert_true(_last_archie().contains("Change of plan"))
	)

	run_case("one_message_per_planned_raid_day", func():
		_war(_lead())
		Intel.set_raid_warnings(Shares.PLAYER, 14)
		Intel.set_privacy(Shares.PLAYER, 30)  # no Network sale message in the count
		var before := _archie_count()
		RaidForecast.send_warnings()
		assert_eq(_archie_count(), before + 1)
		# Every day up to and including the one that queues it.
		for day in range(_land_day() - _lead() + 1, _land_day()):
			GameState.state["world"]["day"] = day
			FactionAI.apply_escalation()
			RaidForecast.send_warnings()
		assert_eq(int(RaidForecast.visible_raids()[0]["day"]), _land_day(), "still shown once queued")
		assert_eq(_archie_count(), before + 1)
	)
