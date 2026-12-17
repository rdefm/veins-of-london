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
	Muscle.faction_reserve(faction_id)[0] = 4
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
	assert_eq(_guard_total("conclave") - before, int(GameData.FACTION_WAR["hiresPerDay"]) + int(prep["extraHiresPerDay"]), "extra hires on top of the war hires")


func test_conclave_prep_buys_up_its_holdings() -> void:
	_at_war("conclave", 20)
	GameState.state["factions"]["conclave"]["holdings"] = FactionSim.new_holdings()
	var shelf: Array[int] = []
	shelf.resize(Market.tier_count())
	shelf.fill(20)
	Market._set_tier_stocks("consumable", "sodsLaw", shelf)
	FactionSim._buy_shortfall("conclave", "consumable", "sodsLaw")
	assert_eq(FactionSim.item_held("conclave", "sodsLaw"), FactionSim.reserve("conclave", "consumable", "sodsLaw"))
	assert_true(FactionSim.item_held("conclave", "sodsLaw") >= FactionAI.war_prep_stock("conclave", "sodsLaw"), "stocked up")


func test_fortify_buys_alarm_then_guard_at_war() -> void:
	for faction_id in ["collective", "guild"]:
		var vein := _at_war(faction_id, 2)
		Factions.apply_security_upgrades()
		assert_true(vein["features"]["alarm"], "%s alarms first" % faction_id)
		assert_eq(vein["security"], "none")
		var posted := Muscle.counts_total(Muscle.faction_guards_at(vein))
		Factions.apply_security_upgrades()
		assert_true(Muscle.counts_total(Muscle.faction_guards_at(vein)) > posted, "%s then guards" % faction_id)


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


# Fills the faction's vein and stockpile with every hire it will make, all hires rolling level 1.
static func _garrison(faction_id: String) -> Dictionary:
	var vein := _at_war(faction_id, 2, false)
	Muscle.faction_reserve(faction_id)[0] = 0
	GameState.state["factions"][faction_id]["stockpile"] = FactionSim.pick_stockpile(faction_id)
	for i in 40:
		Factions._hire_guard(faction_id, [vein])
	return {
		"vein": Muscle.faction_guards_at(vein).duplicate(),
		"stockpile": Muscle.faction_guards_at(GameState.state["factions"][faction_id]["stockpile"]).duplicate(),
	}


func test_establishment_fields_more_and_better_guards() -> void:
	var data: Dictionary = GameData.FACTIONS["conclave"]
	var authored: Dictionary = data.duplicate(true)
	data["muscleOdds"] = [100, 0, 0, 0, 0]
	var established := _garrison("conclave")
	data.erase("establishment")
	var plain := _garrison("conclave")
	data.merge(authored, true)
	for place in ["vein", "stockpile"]:
		assert_true(Muscle.counts_total(established[place]) > Muscle.counts_total(plain[place]), "more guards on the %s" % place)
		assert_eq(int(plain[place][0]), Muscle.counts_total(plain[place]), "plain %s is level 1" % place)
		assert_eq(int(established[place][1]), Muscle.counts_total(established[place]), "established %s is level 2" % place)


func test_establishment_raises_peace_lines() -> void:
	var lines: Dictionary = GameData.FACTIONS["conclave"]["establishment"]["weariness"]
	assert_eq(FactionAI.accept_peace_at("conclave"), int(lines["acceptPeace"]))
	assert_eq(FactionAI.offer_peace_at("conclave"), int(lines["offerPeace"]))
	for faction_id in GameData.FACTIONS:
		if faction_id != "conclave":
			assert_true(FactionAI.accept_peace_at("conclave") > FactionAI.accept_peace_at(faction_id), "harder to accept than %s" % faction_id)
			assert_true(FactionAI.offer_peace_at("conclave") > FactionAI.offer_peace_at(faction_id), "slower to offer than %s" % faction_id)

	_at_war("conclave", 20)
	var war: Dictionary = FactionAI._war()["wars"][0]
	war["weariness"]["conclave"] = float(lines["acceptPeace"]) - 1.0
	FactionAI._offer_player_peace()
	assert_true(GameState.state["pendingMessages"].filter(func(e: Dictionary) -> bool: return e["kind"] == FactionAI.PEACE_OFFER_KIND).is_empty(), "no offer below the line")
	assert_true(FactionAI.open_talks("conclave")["ok"])
	assert_eq(FactionAI.propose_terms()["result"], "refused", "no peace below the line")

	_at_war("conclave", 20)
	FactionAI._war()["wars"][0]["weariness"]["conclave"] = float(lines["acceptPeace"])
	assert_true(FactionAI.open_talks("conclave")["ok"])
	assert_true(FactionAI.propose_terms()["result"] != "refused", "hears terms at the line")

	_at_war("conclave", 20)
	FactionAI._war()["wars"][0]["weariness"]["conclave"] = float(lines["offerPeace"])
	FactionAI._offer_player_peace()
	assert_eq(GameState.state["pendingMessages"].filter(func(e: Dictionary) -> bool: return e["kind"] == FactionAI.PEACE_OFFER_KIND).size(), 1, "offers at the line")


func run() -> void:
	run_case("establishment_fields_more_and_better_guards", test_establishment_fields_more_and_better_guards)
	run_case("establishment_raises_peace_lines", test_establishment_raises_peace_lines)
	run_case("conclave_prep_buys_up_its_holdings", test_conclave_prep_buys_up_its_holdings)
	run_case("conclave_prep_window_raises_guards_and_stock", test_conclave_prep_window_raises_guards_and_stock)
	run_case("fortify_buys_alarm_then_guard_at_war", test_fortify_buys_alarm_then_guard_at_war)
	run_case("no_fortify_at_peace", test_no_fortify_at_peace)
	run_case("faction_guard_pay", test_faction_guard_pay)
