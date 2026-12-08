extends "res://tests/test_base.gd"

const Fixtures := preload("res://tests/support/fixtures.gd")


# A war with the player started on day 1, the faction holding one vein.
static func _at_war(faction_id: String, day: int, war: bool = true) -> Dictionary:
	GameState.reset()
	GameState.state["world"]["sites"] = []
	var vein := { "id": "fv_prep", "siteId": "site_prep", "factionId": faction_id, "oreType": "time",
		"growth": 50, "level": 1, "security": "none", "features": { "cameras": 0, "alarm": false }, "district": "shoreditch" }
	GameState.state["world"]["sites"].append({ "id": "site_prep", "district": "shoreditch", "factionVein": vein })
	GameState.state["factions"][faction_id]["resources"] = 100000
	if war:
		FactionAI._war()["wars"].append({ "parties": [Shares.PLAYER, faction_id], "startDay": 1, "lastHostileDay": 1,
			"weariness": { Shares.PLAYER: 0.0, faction_id: 0.0 } })
	GameState.state["world"]["day"] = day
	return vein


static func _guard_total(faction_id: String) -> int:
	return Muscle.counts_total(Muscle.faction_all_counts(faction_id))


func test_conclave_prep_window_raises_guards_and_stock() -> void:
	var prep: Dictionary = FactionAI.war_doctrine("conclave")["prep"]
	var due := 1 + int(FactionAI.war_doctrine("conclave")["raidDayIntervalDays"])
	var first := due - int(FactionAI.war_doctrine("conclave")["prepDays"])

	_at_war("conclave", first - 1)
	assert_true(not FactionAI.in_war_prep("conclave"), "not yet prepping")
	var reserve_before := FactionSim.item_reserve("conclave", "nearMiss")

	GameState.state["world"]["day"] = first
	assert_true(FactionAI.in_war_prep("conclave"), "prepping")
	assert_eq(FactionSim.item_reserve("conclave", "nearMiss"), reserve_before + int(prep["itemStock"]["nearMiss"]))
	var before := _guard_total("conclave")
	Factions.apply_security_upgrades()
	assert_eq(_guard_total("conclave") - before, int(prep["extraHiresPerDay"]), "extra hires on top of the tier buy")


func test_conclave_prep_buys_up_its_holdings_and_banks_the_spend() -> void:
	_at_war("conclave", 20)
	GameState.state["factions"]["conclave"]["holdings"] = FactionSim.new_holdings()
	var shelf: Array[int] = []
	shelf.resize(Market.tier_count())
	shelf.fill(20)
	Market._set_tier_stocks("consumable", "nearMiss", shelf)
	FactionSim._buy_shortfall("conclave", "consumable", "nearMiss")
	assert_eq(FactionSim.item_held("conclave", "nearMiss"), FactionSim.reserve("conclave", "consumable", "nearMiss"))
	assert_true(FactionSim.item_held("conclave", "nearMiss") >= FactionAI.war_prep_stock("conclave", "nearMiss"), "stocked up")
	assert_true(float(FactionAI._war()["spend"].get("conclave", 0.0)) > 0.0, "spend noted")


func test_conclave_big_raid_squad_is_boosted() -> void:
	_at_war("conclave", 20)
	FactionAI._queue_vein_raid("conclave", Shares.PLAYER, { "veinId": "v", "siteId": "s" }, true, true)
	var entry: Dictionary = GameState.state["factionEscalation"]["queuedRaids"].back()
	var base: int = FactionAI.war_doctrine("conclave")["squad"]["levelOffset"]
	assert_eq(Raiding.war_squad(entry)["levelOffset"], base + int(entry["levelBonus"]))
	assert_true(int(entry["levelBonus"]) > 0, "bonus stamped")


func test_fortify_buys_alarm_then_guard_at_war() -> void:
	for faction_id in ["collective", "guild"]:
		var vein := _at_war(faction_id, 2)
		Factions.apply_security_upgrades()
		assert_true(vein["features"]["alarm"], "%s alarms first" % faction_id)
		assert_eq(vein["security"], "none")
		assert_true(float(FactionAI._war().get("spend", {}).get(faction_id, 0.0)) > 0.0, "spend noted")
		Factions.apply_security_upgrades()
		assert_eq(Muscle.counts_total(Muscle.faction_guards_at(vein)), 1, "%s then guards" % faction_id)


func test_no_fortify_at_peace() -> void:
	var vein := _at_war("guild", 2, false)
	Factions.apply_security_upgrades()
	assert_true(not vein["features"]["alarm"], "no alarm bought")
	assert_true(vein["security"] != "none", "usual tier buy")


func test_faction_guard_pay() -> void:
	GameState.reset()
	assert_eq(Muscle.faction_level_wage("collective", 1), 0)
	assert_eq(Muscle.faction_level_wage("guild", 4), 2 * Muscle.level_wage(4))
	assert_eq(Muscle.faction_level_wage("firm", 2), Muscle.level_wage(2))
	assert_eq(Muscle.faction_roll_level("collective"), 1)
	assert_true(Muscle.faction_roll_level("guild") >= 4, "mercenaries")


func run() -> void:
	run_case("conclave_prep_buys_up_its_holdings_and_banks_the_spend", test_conclave_prep_buys_up_its_holdings_and_banks_the_spend)
	run_case("conclave_prep_window_raises_guards_and_stock", test_conclave_prep_window_raises_guards_and_stock)
	run_case("conclave_big_raid_squad_is_boosted", test_conclave_big_raid_squad_is_boosted)
	run_case("fortify_buys_alarm_then_guard_at_war", test_fortify_buys_alarm_then_guard_at_war)
	run_case("no_fortify_at_peace", test_no_fortify_at_peace)
	run_case("faction_guard_pay", test_faction_guard_pay)
