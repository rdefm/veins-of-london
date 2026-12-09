extends "res://tests/test_base.gd"

const Fixtures := preload("res://tests/support/fixtures.gd")


static func _fresh() -> void:
	GameState.reset()
	GameState.state["shares"] = Shares.new_state()
	GameState.state["world"]["sites"] = []
	GameState.state["player"]["veins"] = []
	GameData.FACTION_WAR["curb"]["protectBelowVeins"] = -1


static func _hostile_pair(a: String, b: String) -> void:
	Factions.adjust_relation(a, b, -60 - Factions.get_relation(a, b))
	GameState.state["factionStances"]["pairs"][FactionAI.pair_key(a, b)]["stance"] = FactionAI.HOSTILE


static func _hostile_player(faction_id: String) -> void:
	Factions.adjust_player_relation(faction_id, -60 - int(GameState.state["factions"][faction_id]["relation"]))
	GameState.state["factionStances"]["player"][faction_id]["stance"] = FactionAI.HOSTILE


# One day of the stance and war steps.
static func _war_day(day: int) -> void:
	GameState.state["world"]["day"] = day
	FactionAI.update_stances()
	FactionAI.update_wars()


static func _raid_on(day: int, attacker: String, defender: String) -> void:
	GameState.state["world"]["day"] = day
	FactionAI.report_pair_move(attacker, defender, FactionAI.MOVE_VEIN_RAID, "shoreditch", false)


static func _war_weariness(a: String, b: String, party: String) -> float:
	for war in FactionAI.wars_of(a):
		if FactionAI.war_enemy(war, a) == b:
			return float(war["weariness"][party])
	return -1.0


static func _texts(contact_id: String) -> Array:
	return GameState.state["messages"].get(contact_id, []).map(func(m: Dictionary) -> String: return m["text"])


static func _truce_cfg() -> Dictionary:
	return GameData.FACTION_WAR["truce"]


static func _just_above_hostile() -> int:
	return int(GameData.FACTION_STANCES["hostileAtOrBelow"]) + int(_truce_cfg()["relationAboveHostile"])


static func _nag(index: int) -> String:
	return GameData.FACTION_WAR["nags"][index]["text"]


static func _player_war(faction_id: String, faction_weariness: float) -> void:
	_hostile_player(faction_id)
	GameState.state["world"]["day"] = 1
	FactionAI.note_hostile_act(faction_id, "player")
	_war_day(1)
	FactionAI.wars_of("player")[0]["weariness"][faction_id] = faction_weariness


static func _peace_offers() -> Array:
	return GameState.state["pendingMessages"].filter(func(e: Dictionary) -> bool: return e["kind"] == FactionAI.PEACE_OFFER_KIND)


static func _player_relation(faction_id: String) -> int:
	return int(GameState.state["factions"][faction_id]["relation"])


static func _fail_relation() -> int:
	return int(GameData.FACTION_WAR["negotiation"]["failRelation"])


# A war with the player, a funded faction and `veins` player veins to hit.
static func _raid_war(faction_id: String, veins: int) -> void:
	_fresh()
	for i in veins:
		Fixtures.seed_vein("pv_%d" % i, 50)
	GameState.state["factions"][faction_id]["resources"] = 100000
	Muscle.faction_reserve(faction_id)[0] = 60
	_player_war(faction_id, 0.0)


# The days (from 1 to `days`) on which escalation queued a raid on the player.
static func _raid_days(faction_id: String, days: int) -> Array:
	var raided := []
	for day in range(1, days + 1):
		GameState.state["world"]["day"] = day
		FactionAI.apply_escalation()
		for raid in FactionAI.take_queued_raids(true):
			if raid["attackerId"] == faction_id:
				raided.append(day)
	return raided


# A fresh state and a loose vein dict for war_claim_chance().
static func _odds_vein(ore_type: String, growth: int) -> Dictionary:
	_fresh()
	return { "oreType": ore_type, "growth": growth, "level": 1 }


static func _hold_veins(faction_id: String, count: int) -> void:
	for i in count:
		GameState.state["world"]["sites"].append({ "id": "s%d" % i, "factionVein": { "id": "fv%d" % i, "siteId": "s%d" % i, "factionId": faction_id, "oreType": "time", "growth": 20, "level": 1 } })


static func _base_plus_value(faction_id: String, vein: Dictionary) -> float:
	var cfg: Dictionary = GameData.FACTION_ESCALATION["warClaim"]
	return float(FactionAI.war_doctrine(faction_id)["claimPolicy"]["baseChance"]) + float(cfg["valueWeight"]) * minf(Factions.vein_value(vein) / float(cfg["valueRef"]), 1.0)


# The enemy roster of a defend fight on a fresh vein against faction_id.
static func _defend_roster(faction_id: String, war: bool) -> Array:
	_fresh()
	var vein := Fixtures.seed_vein("pv_squad", 50)
	var raid := { "attackerId": faction_id, "veinId": vein["id"], "warRaid": war }
	if war:
		raid["squad"] = [{ "level": 4, "post": "reserve" }, { "level": 2, "post": "reserve" }]
	Raiding._start_defend_combat(raid, vein, [])
	var combat: Dictionary = GameState.state["combat"]
	return combat["enemies"] + combat.get("enemyQueue", [])


# Pins the sell-off roll to 1.0 or 0.0; _unpin_sell() restores the clamp.
static func _pin_sell(chance: float) -> void:
	GameData.FACTION_ESCALATION["warSellOff"]["minChance"] = chance
	GameData.FACTION_ESCALATION["warSellOff"]["maxChance"] = chance


static func _unpin_sell(saved: Dictionary) -> void:
	GameData.FACTION_ESCALATION["warSellOff"] = saved


# The Collective at its usual cash and size, so no modifier applies.
static func _usual_collective() -> void:
	_fresh()
	GameState.state["world"]["sites"] = []
	_hold_veins("collective", Factions.starting_vein_count("collective"))
	GameState.state["factions"]["collective"]["resources"] = int(GameData.FACTIONS["collective"]["startingResources"])


# The Collective claims a player vein of ore_type in a war raid and puts it up
# for sale (unless sell is 0.0), with the other factions holding `resources`;
# returns what the Collective was paid.
static func _collective_claim(ore_type: String, resources: Dictionary, enemy: String = "", sell: float = 1.0) -> int:
	_fresh()
	if enemy != "":
		_hostile_pair("collective", enemy)
		_raid_on(1, "collective", enemy)
		_war_day(1)
	for faction_id in resources:
		GameState.state["factions"][faction_id]["resources"] = resources[faction_id]
	var vein := Fixtures.seed_vein("pv_sell", 50)
	vein["oreType"] = ore_type
	var before := int(GameState.state["factions"]["collective"]["resources"])
	var saved: Dictionary = GameData.FACTION_ESCALATION["warSellOff"].duplicate()
	_pin_sell(sell)
	Raiding.resolve_raid_outcome({ "attackerId": "collective", "veinId": "pv_sell", "siteId": "site_pv_sell", "success": true, "outcomeType": "claim", "warRaid": true })
	_unpin_sell(saved)
	return int(GameState.state["factions"]["collective"]["resources"]) - before


static func _claim_owner() -> String:
	return Sites.find_site("site_pv_sell")["factionVein"]["factionId"]


func run() -> void:
	run_case("hostile_plus_a_raid_starts_a_war_on_the_rollover_and_quiet_days_end_it", func():
		_fresh()
		_hostile_pair("firm", "guild")
		_raid_on(1, "firm", "guild")
		TimeSystem.daily_tick()
		assert_true(FactionAI.at_war("guild", "firm"), "Hostile + raid is war")
		assert_eq(int(FactionAI.wars()[0]["startDay"]), 1)
		assert_eq(Barometer.headlines()[0]["text"], GameData.FACTION_WAR["headlines"]["warDeclared"] % ["Firm", "The Guild"], "war declared on the wires")
		for day in range(2, 9):
			_war_day(day)
		assert_true(FactionAI.at_war("firm", "guild"), "still at war on the last day of the window")
		_war_day(9)
		assert_true(not FactionAI.at_war("firm", "guild"), "quiet past the window ends it")
		var ended: String = GameData.FACTION_WAR["log"]["endedPair"] % "The Guild"
		assert_true(FactionAI.activity_log("firm").any(func(e: Dictionary) -> bool: return e["text"] == ended), "logged")
	)

	run_case("a_raid_without_a_hostile_stance_is_no_war", func():
		_fresh()
		_raid_on(1, "firm", "network")
		_war_day(1)
		assert_true(FactionAI.wars().is_empty())
	)

	run_case("a_new_raid_keeps_the_war_going", func():
		_fresh()
		_hostile_pair("firm", "guild")
		_raid_on(1, "firm", "guild")
		_war_day(1)
		_raid_on(6, "guild", "firm")
		for day in range(6, 14):
			_war_day(day)
		assert_true(FactionAI.at_war("firm", "guild"))
		assert_eq(int(FactionAI.wars()[0]["lastHostileDay"]), 6)
	)

	run_case("losses_wear_a_side_down_faster_than_days_at_war", func():
		_fresh()
		_hostile_pair("firm", "guild")
		Fixtures.seed_faction_vein("fv_g", 60, "guild")
		_raid_on(1, "firm", "guild")
		Factions.resolve_rivalry_outcome({ "success": true, "attackerId": "firm", "defenderId": "guild", "veinSiteId": "site_fv_g" })
		_war_day(1)
		var days_only := float(GameData.FACTION_WAR["weights"]["dayAtWar"])
		assert_eq(FactionAI.weariness("firm"), days_only, "the winner only pays the day")
		assert_true(FactionAI.weariness("guild") > days_only * 5.0, "the loser pays for the vein")
	)

	run_case("a_second_war_multiplies_weariness", func():
		_fresh()
		_hostile_pair("firm", "guild")
		_hostile_pair("firm", "network")
		_raid_on(1, "firm", "guild")
		_raid_on(1, "firm", "network")
		for day in range(1, 4):
			_war_day(day)
		assert_eq(FactionAI.wars_of("firm").size(), 2)
		var firm := _war_weariness("firm", "guild", "firm")
		var guild := _war_weariness("firm", "guild", "guild")
		assert_true(firm > guild, "two fronts wear faster than one (%s vs %s)" % [firm, guild])
	)

	run_case("the_conclave_leans_on_the_stronger_side_of_a_war_once_the_weaker_is_low", func():
		_fresh()
		_hostile_pair("firm", "guild")
		for i in 3:
			Fixtures.seed_faction_vein("fv_f%d" % i, 60, "firm")
		Fixtures.seed_faction_vein("fv_g", 60, "guild")
		_raid_on(1, "firm", "guild")
		_war_day(1)
		var curb: Dictionary = GameData.FACTION_WAR["curb"]
		curb["protectBelowVeins"] = 2
		GameState.state["factions"]["conclave"]["resources"] = 1000
		var before := FactionAI.weariness("firm")
		FactionAI._curb_wars()
		assert_eq(FactionAI.weariness("firm"), before + float(curb["weariness"]), "the stronger side is leaned on")
		assert_true(int(GameState.state["factions"]["conclave"]["resources"]) <= 1000 - int(curb["cost"]), "the Conclave pays")
		FactionAI._curb_wars()
		assert_eq(FactionAI.weariness("firm"), before + float(curb["weariness"]), "once per cooldown")
		curb["protectBelowVeins"] = -1
	)

	run_case("weariness_decays_out_of_war", func():
		_fresh()
		_hostile_pair("firm", "guild")
		_raid_on(1, "firm", "guild")
		FactionAI.note_loss("guild", "firm", 400.0)
		for day in range(1, 10):
			_war_day(day)
		assert_true(not FactionAI.at_war("firm", "guild"))
		var after_war := FactionAI.weariness("guild")
		assert_true(after_war > 0.0)
		_war_day(10)
		assert_almost_eq(FactionAI.weariness("guild"), after_war - float(GameData.FACTION_WAR["decayPerDay"]), 0.001, "eases a step a day")
	)

	run_case("a_losing_day_at_war_adds_flat_weariness_once", func():
		_fresh()
		_hostile_pair("firm", "guild")
		_raid_on(1, "firm", "guild")
		_war_day(1)
		var weights: Dictionary = GameData.FACTION_WAR["weights"]
		var day_at_war := float(weights["dayAtWar"])
		var before := FactionAI.weariness("guild")
		var firm_before := FactionAI.weariness("firm")
		GameState.state["factions"]["guild"]["resources"] -= 500
		GameState.state["factions"]["firm"]["resources"] += 500
		_war_day(2)
		assert_eq(FactionAI.weariness("guild"), before + day_at_war + float(weights["losingDay"]), "loser")
		assert_eq(FactionAI.weariness("firm"), firm_before + day_at_war, "profit adds none")
		before = FactionAI.weariness("guild")
		_war_day(3)
		assert_eq(FactionAI.weariness("guild"), before + day_at_war, "break-even adds none")
	)

	run_case("a_save_without_a_cash_mark_adds_no_losing_day", func():
		_fresh()
		_hostile_pair("firm", "guild")
		_raid_on(1, "firm", "guild")
		GameState.state["factionWar"].erase("cashMark")
		_war_day(1)
		assert_eq(FactionAI.weariness("guild"), float(GameData.FACTION_WAR["weights"]["dayAtWar"]))
		assert_true(GameState.state["factionWar"].has("cashMark"))
	)

	run_case("the_players_weariness_crossing_nag_sends_escalating_messages", func():
		_fresh()
		GameState.state["contacts"]["james"]["unlocked"] = false
		_hostile_player("firm")
		GameState.state["world"]["day"] = 1
		FactionAI.note_hostile_act("firm", "player")
		FactionAI.note_loss("player", "firm", 800.0)
		_war_day(1)
		assert_true(FactionAI.at_war("player", "firm"))
		assert_true(Barometer.headlines().is_empty(), "the player's wars aren't on the wires")
		assert_true(_texts("archie").has(_nag(0)), "first nag")
		assert_true(not _texts("archie").has(_nag(1)))
		_war_day(2)
		assert_eq(_texts("archie").filter(func(t: String) -> bool: return t == _nag(0)).size(), 1, "no repeat at the same level")
		GameState.state["contacts"]["james"]["unlocked"] = true
		FactionAI.note_loss("player", "firm", 400.0)
		_war_day(3)
		assert_true(_texts("james").has(_nag(1)), "James takes the second")
		FactionAI.note_loss("player", "firm", 2000.0)
		_war_day(4)
		assert_true(FactionAI.player_extreme())
		assert_true(_texts("james").has(GameData.FACTION_WAR["extremeNag"]["text"]), "extreme")
	)

	run_case("two_weary_factions_sign_a_truce_on_the_rollover", func():
		_fresh()
		_hostile_pair("firm", "guild")
		_raid_on(1, "firm", "guild")
		_war_day(1)
		var war: Dictionary = FactionAI.wars()[0]
		war["weariness"]["firm"] = 86.0
		war["weariness"]["guild"] = 50.0
		GameState.state["world"]["day"] = 2
		TimeSystem.daily_tick()
		assert_true(not FactionAI.at_war("firm", "guild"), "the war ends")
		assert_true(FactionAI.in_truce("guild", "firm"))
		var signed: String = _truce_cfg()["headlines"]["signed"] % ["Firm", "The Guild"]
		assert_true(Barometer.headlines().any(func(h: Dictionary) -> bool: return h["text"] == signed), "truce on the wires")
		assert_eq(Factions.get_relation("firm", "guild"), _just_above_hostile(), "relation just above Hostile")
	)

	run_case("a_side_short_of_accept_peace_keeps_fighting", func():
		_fresh()
		_hostile_pair("firm", "guild")
		_raid_on(1, "firm", "guild")
		_war_day(1)
		FactionAI.wars()[0]["weariness"]["firm"] = 90.0
		FactionAI.wars()[0]["weariness"]["guild"] = 20.0
		_war_day(2)
		assert_true(FactionAI.at_war("firm", "guild"))
		assert_true(FactionAI.truces().is_empty())
	)

	run_case("the_weary_side_pays_to_lift_a_bare_truce_to_the_others_bar", func():
		_fresh()
		_hostile_pair("firm", "guild")
		_raid_on(1, "firm", "guild")
		_war_day(1)
		FactionAI.wars()[0]["weariness"]["firm"] = 90.0
		FactionAI.wars()[0]["weariness"]["guild"] = 36.0
		GameState.state["factions"]["firm"]["resources"] = 10000
		var guild_before := int(GameState.state["factions"]["guild"]["resources"])
		_war_day(2)
		assert_true(FactionAI.in_truce("firm", "guild"))
		var paid := int(GameState.state["factions"]["guild"]["resources"]) - guild_before
		assert_true(paid > 0, "the Guild is paid to sign")
		assert_eq(int(GameState.state["factions"]["firm"]["resources"]), 10000 - paid, "by the Firm")
	)

	run_case("the_less_weary_side_offers_when_only_it_is_at_offer_peace", func():
		_fresh()
		_hostile_pair("firm", "guild")
		_raid_on(1, "firm", "guild")
		_war_day(1)
		FactionAI.wars()[0]["weariness"]["firm"] = 80.0
		FactionAI.wars()[0]["weariness"]["guild"] = 70.0
		_war_day(2)
		assert_true(FactionAI.in_truce("firm", "guild"), "the Guild offers, the Firm accepts")
	)

	run_case("signing_drops_raids_queued_between_the_parties", func():
		_fresh()
		GameState.state["world"]["day"] = 1
		var queued: Array = GameState.state["factionEscalation"]["queuedRaids"]
		queued.append({ "attackerId": "guild", "targetId": "firm", "veinId": "v1", "siteId": "s1" })
		queued.append({ "attackerId": "guild", "targetId": "network", "veinId": "v2", "siteId": "s2" })
		FactionAI.sign_truce("firm", "guild", {})
		var left: Array = GameState.state["factionEscalation"]["queuedRaids"]
		assert_eq(left.size(), 1)
		assert_eq(left[0]["targetId"], "network", "other raids stand")
	)

	run_case("a_truce_blocks_moves_and_adds_its_daily_bonus_until_it_ends", func():
		_fresh()
		_hostile_pair("firm", "guild")
		GameState.state["world"]["day"] = 1
		FactionAI.sign_truce("firm", "guild", { "truceDays": 5 })
		TimeSystem.daily_tick()
		var warned_firm: String = GameData.FACTION_ESCALATION["log"]["warningPair"] % "The Guild"
		var warned_guild: String = GameData.FACTION_ESCALATION["log"]["warningPair"] % "Firm"
		assert_true(not FactionAI.activity_log("firm").any(func(e: Dictionary) -> bool: return e["text"] == warned_firm), "no move by the Firm")
		assert_true(not FactionAI.activity_log("guild").any(func(e: Dictionary) -> bool: return e["text"] == warned_guild), "no move by the Guild")
		var before := Factions.get_relation("firm", "guild")
		_war_day(3)
		assert_eq(Factions.get_relation("firm", "guild"), before + int(_truce_cfg()["dailyBonus"]), "daily bonus")
		_war_day(6)
		assert_true(not FactionAI.in_truce("firm", "guild"), "lapses at its end day")
	)

	run_case("without_a_truce_the_same_pair_warns", func():
		_fresh()
		_hostile_pair("firm", "guild")
		GameState.state["world"]["day"] = 1
		TimeSystem.daily_tick()
		var warned: String = GameData.FACTION_ESCALATION["log"]["warningPair"] % "The Guild"
		assert_true(FactionAI.activity_log("firm").any(func(e: Dictionary) -> bool: return e["text"] == warned))
	)

	run_case("a_faction_breaking_a_truce_loses_relation_with_every_faction", func():
		_fresh()
		_hostile_pair("firm", "guild")
		GameState.state["world"]["day"] = 1
		FactionAI.sign_truce("firm", "guild", {})
		var before := {}
		for faction_id in GameData.FACTIONS.keys():
			before[faction_id] = Factions.get_relation("firm", faction_id)
		_raid_on(2, "firm", "guild")
		assert_true(not FactionAI.in_truce("firm", "guild"), "broken")
		var penalty := int(_truce_cfg()["breakPenalty"])
		for faction_id in GameData.FACTIONS.keys():
			if faction_id != "firm":
				assert_eq(Factions.get_relation("firm", faction_id), before[faction_id] - penalty, faction_id)
		assert_eq(Factions.get_relation("guild", "network"), FactionAI.starting_pair_relation("guild", "network"), "bystander pairs untouched")
	)

	run_case("the_player_breaking_a_truce_loses_relation_with_every_faction", func():
		_fresh()
		GameState.state["world"]["day"] = 1
		FactionAI.sign_truce("player", "firm", {})
		var before := {}
		for faction_id in GameData.FACTIONS.keys():
			before[faction_id] = int(GameState.state["factions"][faction_id]["relation"])
		FactionAI.note_hostile_act("player", "firm")
		assert_true(not FactionAI.in_truce("firm", "player"))
		for faction_id in GameData.FACTIONS.keys():
			assert_eq(int(GameState.state["factions"][faction_id]["relation"]), before[faction_id] - int(_truce_cfg()["breakPenalty"]), faction_id)
	)

	run_case("a_faction_at_offer_peace_sends_an_actionable_peace_offer_on_the_rollover", func():
		_fresh()
		_player_war("firm", FactionAI.offer_peace_at("firm") + 1.0)
		GameState.state["world"]["day"] = 2
		TimeSystem.daily_tick()
		var offers := _peace_offers()
		assert_eq(offers.size(), 1, "one offer")
		assert_eq(offers[0]["payload"]["factionId"], "firm")
		assert_true(not FactionAI.peace_offer_binding(offers[0]), "not binding")
		_war_day(3)
		assert_eq(_peace_offers().size(), 1, "not re-sent while pending")
		assert_true(FactionAI.answer_peace_offer(offers[0]["id"], true)["ok"])
		assert_eq(FactionAI.negotiation()["factionId"], "firm", "talks open")
		assert_true(not FactionAI.negotiation()["counter"].is_empty(), "on their opening terms")
	)

	run_case("a_faction_under_offer_peace_sends_no_offer", func():
		_fresh()
		_player_war("firm", FactionAI.offer_peace_at("firm") - 10.0)
		_war_day(2)
		assert_true(_peace_offers().is_empty())
	)

	run_case("a_proposal_below_accept_peace_is_refused_and_costs_relation", func():
		_fresh()
		_player_war("firm", FactionAI.accept_peace_at("firm") - 10.0)
		var before := _player_relation("firm")
		assert_true(FactionAI.open_talks("firm")["ok"])
		assert_eq(FactionAI.propose_terms()["result"], "refused")
		assert_true(FactionAI.negotiation().is_empty(), "talks over")
		assert_eq(_player_relation("firm"), before - _fail_relation())
		assert_true(not FactionAI.can_open_talks("firm")["ok"], "cooling down")
		assert_true(not FactionAI.in_truce("player", "firm"))
	)

	run_case("an_acceptable_proposal_signs_a_truce", func():
		_fresh()
		_player_war("firm", 90.0)
		FactionAI.open_talks("firm")
		assert_eq(FactionAI.propose_terms()["result"], "accepted")
		assert_true(FactionAI.in_truce("firm", "player"))
		assert_true(not FactionAI.at_war("firm", "player"), "war over")
		assert_true(FactionAI.negotiation().is_empty())
	)

	run_case("a_marginal_proposal_gets_the_nearest_acceptable_counter", func():
		_fresh()
		_player_war("firm", 70.0)
		GameState.state["factions"]["firm"]["resources"] = 10000
		FactionAI.open_talks("firm")
		FactionAI.set_draft_term(FactionAI.TERM_CASH_TO_PLAYER, 2000)
		var asked := { "truceDays": 14, "cash": [{ "from": "firm", "to": "player", "amount": 2000 }] }
		var short := ceili(FactionAI.acceptance_bar(70.0) - FactionAI.score_proposal("firm", asked, 70.0))
		assert_eq(FactionAI.propose_terms()["result"], "countered")
		var counter: Dictionary = FactionAI.negotiation()["counter"]
		assert_eq(int(counter[FactionAI.TERM_CASH_TO_PLAYER]), 2000 - short, "trimmed by the shortfall only")
		assert_eq(int(FactionAI.negotiation()["round"]), 2)
		var cash := int(GameState.state["player"]["cash"])
		assert_true(FactionAI.accept_counter()["ok"])
		assert_true(FactionAI.in_truce("firm", "player"))
		assert_eq(int(GameState.state["player"]["cash"]), cash + 2000 - short, "paid on signing")
		assert_eq(int(GameState.state["factions"]["firm"]["resources"]), 10000 - 2000 + short)
	)

	run_case("a_fourth_round_is_impossible", func():
		_fresh()
		_player_war("firm", 70.0)
		GameState.state["factions"]["firm"]["resources"] = 10000
		var before := _player_relation("firm")
		FactionAI.open_talks("firm")
		FactionAI.set_draft_term(FactionAI.TERM_CASH_TO_PLAYER, 5000)
		assert_eq(FactionAI.propose_terms()["result"], "countered", "round 1")
		assert_eq(FactionAI.propose_terms()["result"], "countered", "round 2")
		assert_eq(FactionAI.propose_terms()["result"], "failed", "round 3 is the last")
		assert_true(not FactionAI.propose_terms()["ok"], "no round 4")
		assert_eq(_player_relation("firm"), before - _fail_relation())
		assert_true(FactionAI.peace_cooling("firm"))
	)

	run_case("abandoning_costs_relation_and_sets_the_cooldown", func():
		_fresh()
		_player_war("firm", 70.0)
		var before := _player_relation("firm")
		FactionAI.open_talks("firm")
		assert_true(FactionAI.abandon_talks()["ok"])
		assert_true(FactionAI.negotiation().is_empty())
		assert_eq(_player_relation("firm"), before - _fail_relation())
		assert_true(not FactionAI.can_open_talks("firm")["ok"], "cooling down")
		GameState.state["world"]["day"] = 1 + int(GameData.FACTION_WAR["negotiation"]["cooldownDays"])
		assert_true(FactionAI.can_open_talks("firm")["ok"], "talks reopen after the cooldown")
	)

	run_case("declining_one_factions_offer_leaves_talks_with_another_open", func():
		_fresh()
		_player_war("firm", 70.0)
		FactionAI.open_talks("firm")
		_hostile_player("guild")
		FactionAI.note_hostile_act("guild", "player")
		_war_day(2)
		for war in FactionAI.wars_of("player"):
			war["weariness"]["guild"] = FactionAI.offer_peace_at("guild") + 1.0
		_war_day(3)
		var offer: Dictionary = _peace_offers()[0]
		assert_eq(offer["payload"]["factionId"], "guild")
		assert_true(FactionAI.answer_peace_offer(offer["id"], false)["ok"])
		assert_eq(FactionAI.negotiation().get("factionId", ""), "firm", "Firm talks untouched")
		assert_true(FactionAI.peace_cooling("guild"))
	)

	run_case("a_binding_negotiation_cant_be_abandoned_and_raids_stay_allowed", func():
		_fresh()
		_player_war("firm", FactionAI.offer_peace_at("firm") + 1.0)
		FactionAI.wars_of("player")[0]["weariness"]["player"] = 95.0
		GameState.state["factionWar"]["weariness"]["player"] = 95.0
		_war_day(2)
		var offer: Dictionary = _peace_offers()[0]
		assert_true(FactionAI.peace_offer_binding(offer), "binds at extreme weariness")
		assert_true(not FactionAI.answer_peace_offer(offer["id"], false)["ok"], "can't decline")
		assert_true(FactionAI.answer_peace_offer(offer["id"], true)["ok"])
		assert_true(not FactionAI.abandon_talks()["ok"], "can't walk away")
		assert_true(not FactionAI.negotiation().is_empty())
		var vein := Fixtures.seed_faction_vein("fv_bind", 50, "firm")
		Raiding.claim_vein("site_fv_bind")
		assert_true(Cultivating.find_vein(vein["id"]) != null, "the raid lands")
		assert_true(FactionAI.negotiation()["binding"], "talks still bind")
		GameState.state["factions"]["firm"]["resources"] = 100000
		FactionAI.set_draft_term(FactionAI.TERM_CASH_TO_PLAYER, 50000)
		for i in 3:
			FactionAI.propose_terms()
		assert_true(FactionAI.negotiation()["final"], "out of rounds, their last word stands")
		assert_true(FactionAI.accept_counter()["ok"])
		assert_true(FactionAI.in_truce("player", "firm"))
	)

	run_case("weekly_payments_are_collected_on_mondays", func():
		_fresh()
		var monday := 2
		while not Calendar.is_monday(monday):
			monday += 1
		GameState.state["world"]["day"] = monday - 1
		FactionAI.sign_truce("player", "firm", { "truceDays": 28, "weekly": [
			{ "from": "player", "to": "firm", "amount": 200 }, { "from": "firm", "to": "player", "amount": 50 },
		] })
		GameState.state["player"]["cash"] = 1000
		var firm := int(GameState.state["factions"]["firm"]["resources"])
		FactionAI.settle_truce_payments()
		assert_eq(int(GameState.state["player"]["cash"]), 1000, "nothing off a Monday")
		GameState.state["world"]["day"] = monday
		FactionAI.settle_truce_payments()
		assert_eq(int(GameState.state["player"]["cash"]), 850)
		assert_eq(int(GameState.state["factions"]["firm"]["resources"]), firm + 150)
	)

	run_case("vein_swaps_transfer_on_signing", func():
		_fresh()
		_player_war("firm", 90.0)
		var mine := Fixtures.seed_vein("pv_swap", 50)
		var theirs := Fixtures.seed_faction_vein("fv_swap", 50, "firm")
		FactionAI.open_talks("firm")
		FactionAI.toggle_draft_vein(FactionAI.TERM_VEINS_TO_FACTION, mine["id"])
		FactionAI.toggle_draft_vein(FactionAI.TERM_VEINS_TO_PLAYER, theirs["id"])
		assert_eq(FactionAI.propose_terms()["result"], "accepted")
		assert_true(Cultivating.find_vein(theirs["id"]) != null, "theirs is mine")
		assert_true(Cultivating.find_vein(mine["id"]) == null, "mine is theirs")
		assert_eq(Sites.find_site("site_pv_swap")["factionVein"]["factionId"], "firm")
	)

	run_case("a_war_with_the_player_raids_on_the_doctrine_cadence", func():
		for faction_id in GameData.FACTIONS.keys():
			_raid_war(faction_id, 1)
			var cadence := int(FactionAI.war_doctrine(faction_id)["raidCadenceDays"])
			var interval := int(FactionAI.war_doctrine(faction_id)["raidDayIntervalDays"])
			assert_eq(_raid_days(faction_id, interval), range(1, interval + 1, cadence), faction_id)
	)

	run_case("a_war_raid_costs_the_vein_raid_price_and_is_skipped_unaffordable", func():
		_raid_war("firm", 1)
		var cost := int(GameData.FACTION_ESCALATION["moveCosts"]["veinRaid"])
		GameState.state["factions"]["firm"]["resources"] = cost - 1
		assert_eq(_raid_days("firm", 1), [], "can't pay")
		assert_eq(int(FactionAI.war_plan("firm", "player")["lastRaidDay"]), -1, "not stamped")
	)

	run_case("the_conclave_raids_only_at_war", func():
		_fresh()
		GameData.FACTION_ESCALATION["raidChance"]["conclave"] = 0.0
		Fixtures.seed_vein("pv_peace", 50)
		GameState.state["factions"]["conclave"]["resources"] = 100000
		_hostile_player("conclave")
		assert_eq(_raid_days("conclave", 8), [], "Hostile without a war: no raids")
		_raid_war("conclave", 1)
		assert_true(not _raid_days("conclave", 1).is_empty(), "raids at war")
		FactionAI.sign_truce("player", "conclave", {})
		assert_eq(FactionAI.war_plan("player", "conclave"), {}, "plan cleared on truce")
		assert_eq(_raid_days("conclave", 8), [], "no raids once the war is over")
		GameData.FACTION_ESCALATION["raidChance"]["conclave"] = 0.2
	)

	run_case("a_war_that_goes_quiet_drops_its_plan", func():
		_raid_war("firm", 1)
		assert_eq(FactionAI.war_plan("player", "firm"), FactionAI.new_war_plan())
		_war_day(2 + int(GameData.FACTION_WAR["windowDays"]))
		assert_eq(FactionAI.war_plan("player", "firm"), {})
	)

	run_case("a_big_raid_day_queues_one_raid_on_every_affordable_vein", func():
		_raid_war("firm", 1)
		for id in ["pv_big_b", "pv_big_c", "pv_big_d"]:
			Fixtures.seed_vein(id, 50)
		var cost := int(GameData.FACTION_ESCALATION["moveCosts"]["veinRaid"])
		var day := 1 + int(FactionAI.war_doctrine("firm")["raidDayIntervalDays"])
		GameState.state["world"]["day"] = day
		GameState.state["factions"]["firm"]["resources"] = cost * 10
		FactionAI.apply_escalation()
		var queued := FactionAI.take_queued_raids(true).filter(func(r: Dictionary) -> bool: return r.get("bigRaid", false))
		var vein_ids := {}
		for raid in queued:
			vein_ids[raid["veinId"]] = true
		assert_eq(queued.size(), GameState.state["player"]["veins"].size(), "every vein")
		assert_eq(vein_ids.size(), queued.size(), "distinct veins")
		assert_eq(int(FactionAI.war_plan("firm", "player")["lastBigRaidDay"]), day)
	)

	run_case("a_big_raid_day_waits_until_the_minimum_is_affordable", func():
		_raid_war("firm", 1)
		for id in ["pv_big_b", "pv_big_c", "pv_big_d"]:
			Fixtures.seed_vein(id, 50)
		var cost := int(GameData.FACTION_ESCALATION["moveCosts"]["veinRaid"])
		GameState.state["world"]["day"] = 1 + int(FactionAI.war_doctrine("firm")["raidDayIntervalDays"])
		GameState.state["factions"]["firm"]["resources"] = cost * 2
		FactionAI.apply_escalation()
		var queued := FactionAI.take_queued_raids(true)
		assert_eq(queued.size(), 1, "regular raid only")
		assert_true(not queued[0].get("bigRaid", false))
		assert_eq(int(FactionAI.war_plan("firm", "player")["lastBigRaidDay"]), -1, "not stamped")
	)

	run_case("a_defended_war_raid_fields_the_drawn_guards", func():
		var levels: Array = _defend_roster("firm", true).map(func(e: Dictionary) -> int: return int(e["level"]))
		assert_eq(levels, [4, 2])
	)

	run_case("raiders_are_drawn_reserve_first_leaving_one_at_each_post", func():
		_fresh()
		var sites := []
		for id in ["a", "b"]:
			var vein := { "id": "fv_" + id, "siteId": "site_" + id, "factionId": "firm", "oreType": "time",
				"growth": 50 if id == "a" else 90, "level": 1, "security": "none", "features": {}, "district": "shoreditch", "guards": [1, 0, 1, 0, 0] }
			sites.append({ "id": "site_" + id, "district": "shoreditch", "factionVein": vein })
		GameState.state["world"]["sites"] = sites
		Muscle.faction_state("firm")["reserve"] = [1, 1, 0, 0, 0]
		GameState.state["factions"]["firm"]["stockpile"]["guards"] = [1, 0, 0, 0, 0]
		assert_eq(Muscle.faction_spare_raiders("firm"), 4)
		var total := Muscle.counts_total(Muscle.faction_all_counts("firm"))
		var squad := Muscle.faction_draw_raiders("firm", 9)
		assert_eq(squad.map(func(r: Dictionary) -> int: return r["level"]), [2, 1, 3, 3])
		assert_eq(squad.map(func(r: Dictionary) -> String: return r["post"]), ["reserve", "reserve", "fv_a", "fv_b"])
		var raid := { "attackerId": "firm", "targetId": "player", "squad": squad }
		GameState.state["factionEscalation"]["queuedRaids"].append(raid)
		GameState.state = JSON.parse_string(JSON.stringify(GameState.state))
		assert_eq(Muscle.counts_total(Muscle.faction_all_counts("firm")), total, "away guards stay employed")
		GameState.state["world"]["sites"].remove_at(1)
		Muscle.faction_settle_raiders(GameState.state["factionEscalation"]["queuedRaids"][0], false)
		assert_eq(Muscle.faction_away("firm").size(), 0)
		assert_eq(Muscle.counts_total(Muscle.faction_reserve("firm")), 3, "the lost vein's raider joins the Reserve")
		assert_eq(Muscle.counts_total(Muscle.faction_guards_at(GameState.state["world"]["sites"][0]["factionVein"])), 2)
	)

	run_case("no_spare_guards_means_no_raid_and_no_cadence_spent", func():
		_raid_war("firm", 1)
		Muscle.faction_state("firm")["reserve"] = Muscle.empty_counts()
		GameState.state["factions"]["firm"]["stockpile"]["guards"] = Muscle.empty_counts()
		FactionAI._apply_war_raids()
		assert_eq(FactionAI.take_queued_raids(true).size(), 0)
		assert_eq(int(FactionAI.war_plan("firm", "player")["lastRaidDay"]), -1)
	)

	run_case("a_big_raid_day_queues_only_what_it_can_man", func():
		_raid_war("firm", 4)
		Muscle.faction_state("firm")["reserve"] = [4, 0, 0, 0, 0]
		GameState.state["factions"]["firm"]["stockpile"]["guards"] = Muscle.empty_counts()
		GameState.state["world"]["day"] = 1 + int(FactionAI.war_doctrine("firm")["raidDayIntervalDays"])
		Intel.set_privacy(Shares.PLAYER, 30)  # no HQ intel purchase on the bill
		var cash := int(GameState.state["factions"]["firm"]["resources"])
		FactionAI._apply_war_raids()
		var queued := FactionAI.take_queued_raids(true)
		assert_eq(queued.map(func(r: Dictionary) -> int: return r["squad"].size()), [3, 1])
		assert_eq(cash - int(GameState.state["factions"]["firm"]["resources"]), 2 * int(GameData.FACTION_ESCALATION["moveCosts"]["veinRaid"]))
	)

	run_case("a_defend_win_injures_the_raiders_bar_the_escaped_and_a_loss_returns_them", func():
		for won in [true, false]:
			_fresh()
			var vein := Fixtures.seed_vein("pv_fight", 50)
			GameState.state["world"]["activeDefendRaid"] = { "attackerId": "firm", "veinId": vein["id"], "siteId": vein["siteId"],
				"success": true, "outcomeType": "loot", "warRaid": true,
				"squad": [{ "level": 1, "post": "reserve" }, { "level": 1, "post": "reserve" }] }
			Raiding.resolve_defend_outcome(won, {}, [0] if won else [])
			assert_eq(Muscle.faction_state("firm")["injured"].size(), 1 if won else 0)
			assert_eq(int(Muscle.faction_reserve("firm")[0]), 1 if won else 2)
	)

	run_case("a_planned_ambush_fields_the_war_raids_guards", func():
		_fresh()
		var vein := Fixtures.seed_vein("pv_ambush", 50)
		GameState.state["world"]["pendingDefendRaids"].append({ "attackerId": "firm", "veinId": vein["id"], "warRaid": true,
			"squad": [{ "level": 5, "post": "reserve" }, { "level": 2, "post": "reserve" }] })
		Combat.start_faction_ambush("firm", vein["district"], { "veinId": vein["id"], "notificationId": "" })
		var combat: Dictionary = GameState.state["combat"]
		var levels: Array = (combat["enemies"] + combat.get("enemyQueue", [])).map(func(e: Dictionary) -> int: return int(e["level"]))
		assert_eq(levels, [5, 2])
	)

	run_case("an_unpaid_bill_walks_raiders_and_calls_off_an_empty_raid", func():
		_fresh()
		GameState.state["factions"]["firm"]["stockpile"]["guards"] = Muscle.empty_counts()
		GameState.state["world"]["pendingDefendRaids"].append({ "attackerId": "firm", "veinId": "v",
			"squad": [{ "level": 2, "post": "reserve" }] })
		GameState.state["factions"]["firm"]["resources"] = 0
		for day in range(1, 8):
			GameState.state["world"]["day"] = day
			GuardUpkeep.pay_faction_monday_bills()
		assert_eq(GameState.state["world"]["pendingDefendRaids"], [])
		assert_eq(Muscle.counts_total(Muscle.faction_all_counts("firm")), 0)
	)

	run_case("a_defended_non_war_raid_is_a_single_raider_at_the_vein_level", func():
		var enemies := _defend_roster("collective", false)
		var vein: Dictionary = Cultivating.find_vein("pv_squad")
		assert_eq(enemies.size(), 1)
		assert_eq(int(enemies[0]["level"]), Combat.enemy_level_for_magnitude(Cultivating.combined_magnitude(vein)))
	)

	run_case("war_plan_raids_are_marked_through_to_the_attempt", func():
		_raid_war("firm", 1)
		FactionAI.apply_escalation()
		var attempts := Raiding.queued_raid_attempts()
		assert_eq(attempts.size(), 1)
		assert_true(attempts[0]["warRaid"])
	)

	run_case("guard_repel_takes_the_squad_penalty_only_for_war_raids", func():
		assert_eq(Raiding.war_repel_penalty(Raiding.war_squad({ "attackerId": "firm" })), 0.0, "non-war raid")
		var squad := Raiding.war_squad({ "squad": [{ "level": 3 }, { "level": 2 }, { "level": 1 }] })
		assert_almost_eq(Raiding.war_repel_penalty(squad), GameData.GUARD_REPEL_WAR_PER_RAIDER * 2 + GameData.GUARD_REPEL_WAR_PER_LEVEL, 0.0001)
	)

	run_case("the_repel_roll_applies_the_war_penalty_floored_at_zero", func():
		# One level-1 guard (0.15) against a 4-strong level-1 squad (0.15).
		var repels := { true: 0, false: 0 }
		for war in [true, false]:
			_fresh()
			var vein := Fixtures.seed_vein("pv_repel", 50)
			var guard := Muscle.create_guard(1)
			guard["traits"] = []
			guard["post"] = vein["id"]
			Muscle.guards().append(guard)
			for i in 100:
				var squad := []
				if war:
					squad.resize(4)
					squad.fill({ "level": 1, "post": "reserve" })
				if Raiding._guards_repel_defend_raid({ "attackerId": "conclave", "veinId": vein["id"], "warRaid": war, "squad": squad }, false):
					repels[war] += 1
		assert_eq(repels[true], 0, "war raid floored at 0")
		assert_true(repels[false] > 0, "non-war raid keeps the plain odds")
	)

	run_case("guards_at_least_the_squads_strength_always_repel_a_war_raid", func():
		var held := { 3: 0, 2: 0 }
		for guards in [3, 2]:
			_fresh()
			var vein := Fixtures.seed_vein("pv_hold", 50)
			for i in guards:
				var guard := Muscle.create_guard(1)
				guard["traits"] = []
				guard["post"] = vein["id"]
				Muscle.guards().append(guard)
			for i in 50:
				var squad := [{ "level": 1, "post": "reserve" }, { "level": 1, "post": "reserve" }, { "level": 1, "post": "reserve" }]
				if Raiding._guards_repel_defend_raid({ "attackerId": "firm", "veinId": vein["id"], "warRaid": true, "squad": squad }, false):
					held[guards] += 1
		assert_eq(held[3], 50, "3 L1 guards vs 3 L1 raiders always hold")
		assert_true(held[2] < 50, "2 guards vs 3 raiders still roll")
		assert_true(not Raiding.guards_hold_against([], 99.0), "non-war raids keep the plain roll")
	)

	run_case("the_forecast_lists_the_next_war_raid", func():
		_raid_war("guild", 2)
		_raid_days("guild", 1)
		var raids := FactionAI.planned_moves(7).filter(func(p: Dictionary) -> bool:
			return p["factionId"] == "guild" and p["move"] == FactionAI.MOVE_VEIN_RAID)
		assert_eq(raids.size(), 1)
		assert_eq(int(raids[0]["day"]), 1 + int(FactionAI.war_doctrine("guild")["raidCadenceDays"]))
	)

	run_case("each_factions_base_claim_chance_leans_as_its_doctrine", func():
		for faction_id in GameData.FACTIONS.keys():
			var base := float(FactionAI.war_doctrine(faction_id)["claimPolicy"]["baseChance"])
			assert_true(base > 0.0, "%s never says never" % faction_id)
			assert_eq(base > 0.5, faction_id in ["conclave", "collective"], faction_id)
	)

	run_case("fewer_veins_than_usual_raises_the_claim_chance", func():
		var vein := _odds_vein("emotion", 20)
		_hold_veins("guild", Factions.starting_vein_count("guild"))
		var full := Raiding.war_claim_chance("guild", Shares.PLAYER, vein)
		assert_almost_eq(full, _base_plus_value("guild", vein), 0.0001, "no shortfall at usual size")
		GameState.state["world"]["sites"] = []
		var none := Raiding.war_claim_chance("guild", Shares.PLAYER, vein)
		assert_almost_eq(none - full, float(GameData.FACTION_ESCALATION["warClaim"]["shortfallWeight"]), 0.0001)
	)

	run_case("a_more_valuable_vein_raises_the_claim_chance_whatever_its_terroir", func():
		var poor := _odds_vein("physics", 10)
		var rich := _odds_vein("physics", 90)
		assert_true(Raiding.war_claim_chance("guild", Shares.PLAYER, rich) > Raiding.war_claim_chance("guild", Shares.PLAYER, poor))
		var saturated := poor.duplicate()
		saturated["hospitability"] = { "tier": "saturated" }
		assert_eq(Raiding.war_claim_chance("guild", Shares.PLAYER, saturated), Raiding.war_claim_chance("guild", Shares.PLAYER, poor))
	)

	run_case("a_defender_with_a_big_ore_share_raises_the_claim_chance", func():
		var vein := _odds_vein("physics", 20)
		var before := Raiding.war_claim_chance("guild", Shares.PLAYER, vein)
		Shares.record_ore(Shares.PLAYER, "physics", 100)
		var share := Shares.ore_share(Shares.PLAYER, "physics")
		assert_true(share > 0.0)
		assert_almost_eq(Raiding.war_claim_chance("guild", Shares.PLAYER, vein) - before, share * float(GameData.FACTION_ESCALATION["warClaim"]["oreShareWeight"]), 0.0001)
	)

	run_case("a_faction_defender_gets_the_same_odds_as_the_player", func():
		var vein := _odds_vein("physics", 20)
		var even := Raiding.war_claim_chance("guild", Shares.PLAYER, vein)
		assert_eq(Raiding.war_claim_chance("guild", "firm", vein), even)
		Shares.record_ore("firm", "physics", 100)
		assert_true(Raiding.war_claim_chance("guild", "firm", vein) > even)
	)

	run_case("the_attackers_own_ores_raise_the_claim_chance", func():
		var cfg: Dictionary = GameData.FACTION_ESCALATION["warClaim"]
		for slot in ["primaryOre", "secondaryOre"]:
			var vein := _odds_vein(GameData.FACTIONS["guild"][slot], 20)
			assert_almost_eq(Raiding.war_claim_chance("guild", Shares.PLAYER, vein) - _base_plus_value("guild", vein),
				float(cfg["shortfallWeight"]) + float(cfg[slot]), 0.0001, slot)
	)

	run_case("the_claim_chance_is_clamped", func():
		var vein := _odds_vein("physics", 90)
		var policy: Dictionary = FactionAI.war_doctrine("guild")["claimPolicy"]
		var base: float = policy["baseChance"]
		policy["baseChance"] = 5.0
		var high := Raiding.war_claim_chance("guild", Shares.PLAYER, vein)
		policy["baseChance"] = -5.0
		var low := Raiding.war_claim_chance("guild", Shares.PLAYER, vein)
		policy["baseChance"] = base
		assert_almost_eq(high, 0.95, 0.0001)
		assert_almost_eq(low, 0.05, 0.0001)
	)

	run_case("a_non_war_raid_still_claims_at_terroir_odds", func():
		_fresh()
		Factions.adjust_player_relation("guild", -100 - int(GameState.state["factions"]["guild"]["relation"]))
		var vein := Fixtures.seed_vein("pv_claim", 50)
		vein["hospitability"] = { "tier": "saturated" }
		var claims := 0
		for i in 400:
			if Raiding.roll_raid_odds({ "attackerId": "guild", "veinId": "pv_claim", "jointBonus": 1.0 })["outcomeType"] == "claim":
				claims += 1
		assert_true(claims > 250 and claims < 350, "saturated 0.75, got %d" % claims)
		var steal := Raiding.roll_raid_odds({ "attackerId": "firm", "veinId": "pv_claim", "warRaid": true, "move": FactionAI.MOVE_SHORTFALL_STEAL, "jointBonus": 1.0 })
		assert_eq(steal["outcomeType"], "loot")
	)

	run_case("the_collective_sells_a_claimed_vein_to_the_highest_bidder", func():
		var price := _collective_claim("time", { "firm": 100, "guild": 300, "network": 200, "conclave": 0 })
		assert_eq(_claim_owner(), "guild")
		assert_eq(price, 300, "bid capped at resources")
		assert_eq(int(GameState.state["factions"]["guild"]["resources"]), 0)
		assert_eq(Barometer.headlines()[0]["source"], "sellOff")
		assert_eq(GameState.state["perks"]["raidLost"][0]["attacker"], "guild", "recovery follows the vein")
		assert_true(not GameState.state["grudges"]["collective"].has("siteId"), "grudge keeps the district only")
		assert_eq(FactionAI.activity_log("guild").size(), 1, "purchase logged")
	)

	run_case("ore_skew_changes_the_sell_off_winner", func():
		var rich := { "firm": 1000000, "guild": 1000000, "network": 1000000, "conclave": 1000000 }
		for ore_type in ["time", "physics", "fate"]:
			_collective_claim(ore_type, rich)
			assert_eq(GameData.FACTIONS[_claim_owner()]["primaryOre"], ore_type, ore_type)
	)

	run_case("a_claimer_that_keeps_or_finds_no_bidder_holds_the_vein", func():
		var rich := { "firm": 1000000, "guild": 1000000, "network": 1000000, "conclave": 1000000 }
		assert_eq(_collective_claim("time", rich, "", 0.0), 0)
		assert_eq(_claim_owner(), "collective", "roll says keep")
		_collective_claim("time", { "firm": 0, "guild": 0, "network": 0, "conclave": 0 })
		assert_eq(_claim_owner(), "collective", "no money, no sale")
	)

	run_case("each_factions_sell_rate_leans_as_its_personality", func():
		var rate := func(faction_id: String) -> float:
			return float(FactionAI.war_doctrine(faction_id)["claimPolicy"]["sellChance"])
		for rare in ["conclave", "guild"]:
			for often in ["collective", "firm"]:
				assert_true(rate.call(rare) < rate.call(often))
				assert_true(rate.call(often) < rate.call("network"))
	)

	run_case("own_ores_are_sold_less_often", func():
		_usual_collective()
		var other := Factions.war_sell_chance("collective", "time")
		assert_almost_eq(other, float(FactionAI.war_doctrine("collective")["claimPolicy"]["sellChance"]), 0.0001)
		var secondary := Factions.war_sell_chance("collective", GameData.FACTIONS["collective"]["secondaryOre"])
		var primary := Factions.war_sell_chance("collective", GameData.FACTIONS["collective"]["primaryOre"])
		assert_true(primary < secondary and secondary < other)
	)

	run_case("low_cash_raises_and_few_veins_lowers_the_sell_chance", func():
		var cfg: Dictionary = GameData.FACTION_ESCALATION["warSellOff"]
		_usual_collective()
		var usual := Factions.war_sell_chance("collective", "time")
		GameState.state["factions"]["collective"]["resources"] = 0
		assert_almost_eq(Factions.war_sell_chance("collective", "time") - usual, float(cfg["lowCashWeight"]), 0.0001)
		_usual_collective()
		GameState.state["world"]["sites"] = []
		assert_almost_eq(usual - Factions.war_sell_chance("collective", "time"), float(cfg["shortfallWeight"]), 0.0001)
	)

	run_case("the_sell_chance_is_clamped", func():
		_usual_collective()
		var policy: Dictionary = FactionAI.war_doctrine("collective")["claimPolicy"]
		var base: float = policy["sellChance"]
		policy["sellChance"] = 5.0
		var high := Factions.war_sell_chance("collective", "time")
		policy["sellChance"] = -5.0
		var low := Factions.war_sell_chance("collective", "time")
		policy["sellChance"] = base
		assert_almost_eq(high, 0.95, 0.0001)
		assert_almost_eq(low, 0.05, 0.0001)
	)

	run_case("a_war_claim_on_a_faction_can_be_sold_too", func():
		_fresh()
		GameState.state["world"]["sites"] = []
		_hold_veins("guild", 1)
		Sites.find_site("s0")["district"] = GameData.DISTRICTS.keys()[0]
		GameState.state["factions"]["firm"]["resources"] = 1000000
		var saved: Dictionary = GameData.FACTION_ESCALATION["warSellOff"].duplicate()
		_pin_sell(1.0)
		Factions.sell_off_claimed_vein(Sites.find_site("s0"), "guild")
		_unpin_sell(saved)
		assert_true(Sites.find_site("s0")["factionVein"]["factionId"] != "guild")
	)

	run_case("a_faction_at_war_with_the_collective_does_not_bid", func():
		_collective_claim("time", { "firm": 100, "guild": 300, "network": 200, "conclave": 0 }, "guild")
		assert_true(FactionAI.at_war("collective", "guild"))
		assert_eq(_claim_owner(), "network")
	)

	run_case("the_firm_goes_back_to_a_vein_it_looted_and_the_guild_does_not", func():
		for faction_id in ["firm", "guild"]:
			_raid_war(faction_id, 0)
			Fixtures.seed_vein("pv_poor", 10)
			Fixtures.seed_vein("pv_fat", 90)
			assert_eq(FactionAI._war_raid_candidate(faction_id, Shares.PLAYER)["veinId"], "pv_fat")
			Raiding.resolve_raid_outcome({ "attackerId": faction_id, "veinId": "pv_poor", "siteId": "site_pv_poor", "success": true, "outcomeType": "loot", "warRaid": true })
			var expected := "pv_poor" if faction_id == "firm" else "pv_fat"
			assert_eq(FactionAI._war_raid_candidate(faction_id, Shares.PLAYER)["veinId"], expected, faction_id)
	)
