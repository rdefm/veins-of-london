extends "res://tests/test_base.gd"

const Fixtures := preload("res://tests/support/fixtures.gd")


static func _cfg() -> Dictionary:
	return GameData.FACTION_FAVOURS


static func _relation(faction_id: String) -> int:
	return int(GameState.state["factions"][faction_id]["relation"])


static func _staff_sales() -> void:
	GameState.state["contacts"]["archie"]["recruited"] = true
	Contacts.assign_to_room("archie", "ops")


# Queues faction_id's favour_id as a pending request, as issue_favours does.
static func _ask(faction_id: String, favour_id: String) -> Dictionary:
	var favour := Diplomacy.favour_def(faction_id, favour_id)
	var payload := { "factionId": faction_id, "favourId": favour_id, "expiresDay": int(GameState.state["world"]["day"]) + int(_cfg()["expiryDays"]) }
	KeyMembers.send(faction_id, favour["text"], Diplomacy.FAVOUR_KIND, payload)
	return Diplomacy.pending_for(faction_id)[0]


static func _accept(faction_id: String, favour_id: String) -> Dictionary:
	return Diplomacy.accept(_ask(faction_id, favour_id)["id"])


static func _tick_on(day: int) -> void:
	GameState.state["world"]["day"] = day
	var chance: float = _cfg()["issueChance"]
	_cfg()["issueChance"] = 0.0
	Diplomacy.daily_tick()
	_cfg()["issueChance"] = chance


static func _set_pair_relation(a: String, b: String, value: int) -> void:
	GameState.state["factionRelations"][a][b] = value
	GameState.state["factionRelations"][b][a] = value


static func _set_pair(faction_a: String, faction_b: String, stance: String) -> void:
	GameState.state["factionStances"]["pairs"][FactionAI.pair_key(faction_a, faction_b)]["stance"] = stance


func run() -> void:
	run_case("the_rollover_issues_favour_requests_as_actionable_key_member_messages_that_expire", func():
		GameState.reset()
		var chance: float = _cfg()["issueChance"]
		_cfg()["issueChance"] = 1.0
		TimeSystem.daily_tick()
		_cfg()["issueChance"] = chance
		var day: int = GameState.state["world"]["day"]
		var pending := Messages.pending_for("lusk")
		assert_eq(pending.size(), 1, "the Firm's key member asks")
		assert_eq(pending[0]["kind"], Diplomacy.FAVOUR_KIND)
		assert_eq(pending[0]["payload"]["favourId"], "firm_sit_out", "no Sales staff: only the sit-out is doable")
		assert_eq(int(pending[0]["payload"]["expiresDay"]), day + int(_cfg()["expiryDays"]))
		assert_true(Diplomacy.pending_for("collective").is_empty(), "a quest-locked key member can't ask")
		_tick_on(day + int(_cfg()["expiryDays"]))
		assert_eq(Diplomacy.pending_for("firm").size(), 1, "still open on its last day")
		_tick_on(day + int(_cfg()["expiryDays"]) + 1)
		assert_true(Diplomacy.pending_for("firm").is_empty(), "withdrawn once lapsed")
	)

	run_case("a_faction_waits_out_its_cooldown_and_asks_one_at_a_time", func():
		GameState.reset()
		GameState.state["world"]["day"] = 10
		var chance: float = _cfg()["issueChance"]
		_cfg()["issueChance"] = 1.0
		Diplomacy.issue_favours()
		Diplomacy.decline(Diplomacy.pending_for("firm")[0]["id"])
		GameState.state["world"]["day"] = 10 + int(_cfg()["cooldownDays"]) - 1
		Diplomacy.issue_favours()
		assert_true(Diplomacy.pending_for("firm").is_empty(), "cooling")
		GameState.state["world"]["day"] = 10 + int(_cfg()["cooldownDays"])
		Diplomacy.issue_favours()
		assert_eq(Diplomacy.pending_for("firm").size(), 1, "asks again")
		Diplomacy.accept(Diplomacy.pending_for("firm")[0]["id"])
		GameState.state["world"]["day"] += int(_cfg()["cooldownDays"])
		Diplomacy.issue_favours()
		assert_true(Diplomacy.pending_for("firm").is_empty(), "not while one is owed")
		_cfg()["issueChance"] = chance
	)

	run_case("ignoring_a_favour_costs_nothing", func():
		GameState.reset()
		var before := _relation("firm")
		_ask("firm", "firm_sit_out")
		_tick_on(int(GameState.state["world"]["day"]) + int(_cfg()["expiryDays"]) + 1)
		assert_true(Diplomacy.pending_for("firm").is_empty())
		assert_eq(_relation("firm"), before)
		var declined := _ask("guild", "guild_time_supply")
		before = _relation("guild")
		Diplomacy.decline(declined["id"])
		assert_eq(_relation("guild"), before, "declining costs nothing either")
	)

	run_case("keeping_a_sit_out_raises_relation", func():
		GameState.reset()
		var before := _relation("firm")
		var result := _accept("firm", "firm_sit_out")
		assert_true(result["ok"])
		assert_true(Diplomacy.pending_for("firm").is_empty(), "answered")
		_tick_on(int(result["favour"]["dueDay"]) - 1)
		assert_eq(_relation("firm"), before, "not yet due")
		_tick_on(int(result["favour"]["dueDay"]))
		assert_eq(_relation("firm"), before + int(_cfg()["relationGain"]))
		assert_true(Diplomacy.accepted().is_empty())
		assert_eq(Messages.latest_preview("lusk"), _cfg()["lines"]["firm"]["done"])
	)

	run_case("a_hostile_act_on_the_sit_out_target_fails_it_a_little", func():
		GameState.reset()
		var before := _relation("firm")
		_accept("firm", "firm_sit_out")
		FactionAI.note_hostile_act(Shares.PLAYER, "guild")
		assert_eq(Diplomacy.accepted().size(), 1, "another faction doesn't count")
		FactionAI.note_hostile_act(Shares.PLAYER, "collective")
		assert_eq(_relation("firm"), before - int(_cfg()["failRelationLoss"]))
		assert_true(Diplomacy.accepted().is_empty())
		assert_eq(Messages.latest_preview("lusk"), _cfg()["lines"]["firm"]["failed"])
	)

	run_case("a_guard_favour_fails_when_a_vein_is_lost_and_is_kept_when_held", func():
		GameState.reset()
		Fixtures.seed_vein("pv", 60)
		var before := _relation("conclave")
		var result := _accept("conclave", "conclave_hold_ground")
		GameState.state["player"]["veins"].clear()
		_tick_on(int(GameState.state["world"]["day"]) + 1)
		assert_eq(_relation("conclave"), before - int(_cfg()["failRelationLoss"]), "lost a vein")
		Fixtures.seed_vein("pv2", 60)
		before = _relation("conclave")
		result = _accept("conclave", "conclave_hold_ground")
		_tick_on(int(result["favour"]["dueDay"]))
		assert_eq(_relation("conclave"), before + int(_cfg()["relationGain"]), "held")
	)

	run_case("a_guard_favour_needs_a_vein", func():
		GameState.reset()
		var result := _accept("conclave", "conclave_hold_ground")
		assert_true(not result["ok"])
		assert_true(Diplomacy.accepted().is_empty())
	)

	run_case("a_deliver_favour_signs_a_contract_and_filling_it_raises_relation", func():
		GameState.reset()
		_staff_sales()
		var before := _relation("guild")
		var day: int = GameState.state["world"]["day"]
		var result := _accept("guild", "guild_time_supply")
		assert_true(result["ok"], str(result))
		var contract: Dictionary = Contracts.active_contracts()[0]
		assert_eq(contract["counterparty"], "guild")
		assert_eq(int(contract["dueDay"]), day + 6)
		assert_eq(int(contract["request"]["qty"]), 15)
		var live: int = Offers.quote_for_request(contract["request"], 1)["liveValue"]
		assert_eq(int(contract["signedQuote"]["payment"]), GameState.round_epsilon(float(live) * float(_cfg()["deliverPriceMult"])))
		GameState.state["player"]["orichalchum"]["time"] = 15
		Contracts.process_sales_deliveries()
		assert_true(Contracts.active_contracts().is_empty(), "settled")
		assert_eq(_relation("guild"), before + int(_cfg()["relationGain"]) + int(GameData.OFFER_RELATION["otherGain"]), "favour plus filled contract")
		assert_true(Diplomacy.accepted().is_empty())
	)

	run_case("a_deliver_favour_unfilled_by_its_day_fails_a_little", func():
		GameState.reset()
		_staff_sales()
		var before := _relation("guild")
		var result := _accept("guild", "guild_time_supply")
		GameState.state["world"]["day"] = int(result["favour"]["dueDay"])
		Contracts.daily_tick()
		assert_eq(_relation("guild"), before - int(_cfg()["failRelationLoss"]))
		assert_true(Diplomacy.accepted().is_empty())
	)

	run_case("a_sell_below_favour_is_priced_under_london_value", func():
		GameState.reset()
		_staff_sales()
		var result := _accept("firm", "firm_cheap_life")
		assert_true(result["ok"], str(result))
		var contract: Dictionary = Contracts.active_contracts()[0]
		var live: int = Offers.quote_for_request(contract["request"], 1)["liveValue"]
		assert_eq(int(contract["signedQuote"]["payment"]), GameState.round_epsilon(float(live) * 0.8))
		assert_eq(int(contract["dueDay"]), int(GameState.state["world"]["day"]) + int(_cfg()["sellBelowDays"]))
	)

	run_case("goods_favours_need_sales_staff", func():
		GameState.reset()
		var result := _accept("guild", "guild_time_supply")
		assert_true(not result["ok"])
		assert_eq(Diplomacy.pending_for("guild").size(), 1, "still open")
	)

	run_case("a_kept_favour_raises_intel_on_the_askers_enemies", func():
		GameState.reset()
		_set_pair("firm", "collective", FactionAI.HOSTILE)
		_set_pair("firm", "guild", FactionAI.NEUTRAL)
		var result := _accept("firm", "firm_sit_out")
		_tick_on(int(result["favour"]["dueDay"]))
		assert_eq(Intel.meter(Shares.PLAYER, "collective"), int(GameData.INTEL["gain"]["favour"]))
		assert_eq(Intel.meter(Shares.PLAYER, "guild"), 0, "not an enemy")
	)

	run_case("pending_and_accepted_favours_survive_save_load", func():
		GameState.reset()
		GameState.state["world"]["day"] = 4
		_ask("firm", "firm_sit_out")
		Fixtures.seed_vein("pv", 60)
		assert_true(_accept("conclave", "conclave_hold_ground")["ok"])
		GameState.state["favours"]["lastIssued"]["firm"] = 4
		assert_true(SaveManager.import_string(SaveManager.export_string())["ok"])
		assert_eq(Diplomacy.pending_for("firm").size(), 1)
		assert_true(Diplomacy.pending_for("firm")[0]["payload"]["expiresDay"] is int, "request expiry loaded as int")
		assert_true(Diplomacy.accepted_for("conclave")["params"]["days"] is int)
		assert_eq(Diplomacy.accepted_for("conclave")["veinIds"], ["pv"])
		assert_true(Diplomacy.accepted_for("conclave")["dueDay"] is int, "loaded as int")
		assert_true(GameState.state["favours"]["lastIssued"]["firm"] is int)
	)

	run_case("an_old_save_without_favours_gets_the_empty_state", func():
		GameState.reset()
		GameState.state.erase("favours")
		assert_true(SaveManager.import_string(SaveManager.export_string())["ok"])
		assert_eq(GameState.state["favours"], Diplomacy.new_state())
	)

	run_case("calling_for_aid_needs_a_war_with_the_enemy_and_respects_the_cooldown", func():
		GameState.reset()
		assert_true(Diplomacy.aid_block("network", "guild") != "", "not at war")
		FactionAI.enter_war(Shares.PLAYER, "guild")
		assert_eq(Diplomacy.aid_block("network", "guild"), "")
		assert_true(Diplomacy.aid_block("guild", "guild") != "", "can't ask the enemy itself")
		var aid: Dictionary = GameData.CALL_FOR_AID
		var base: float = aid["baseChance"]
		aid["baseChance"] = -5.0
		aid["minChance"] = 0.0
		Rng.set_seed(1)
		assert_true(Diplomacy.ask_aid("network", "guild")["ok"])
		assert_true(Diplomacy.aid_block("network", "guild") != "", "cooling")
		GameState.state["world"]["day"] += int(aid["cooldownDays"])
		assert_eq(Diplomacy.aid_block("network", "guild"), "")
		aid["baseChance"] = base
		aid["minChance"] = 0.05
	)

	run_case("the_aid_chance_follows_relation_pair_relation_weariness_and_warmonger", func():
		GameState.reset()
		var aid: Dictionary = GameData.CALL_FOR_AID
		GameState.state["factions"]["network"]["relation"] = 100
		_set_pair_relation("network", "guild", -100)
		assert_eq(Diplomacy.aid_chance("network", "guild"), float(aid["maxChance"]), "friend of a rival: capped")
		GameState.state["factions"]["network"]["relation"] = -100
		_set_pair_relation("network", "guild", 100)
		FactionAI._war()["weariness"]["network"] = 100.0
		assert_eq(Diplomacy.aid_chance("network", "guild"), float(aid["minChance"]), "enemy of the player, tired: floored")
		GameState.state["factions"]["network"]["relation"] = 0
		_set_pair_relation("network", "guild", 0)
		FactionAI._war()["weariness"]["network"] = 0.0
		var calm := Diplomacy.aid_chance("network", "guild")
		assert_eq(calm, float(aid["baseChance"]))
		GameState.state["warmonger"]["score"] = 1000.0
		assert_eq(Diplomacy.aid_chance("network", "guild"), calm - float(aid["warmongerWeight"]), "a warmonger gets less help")
	)

	run_case("accepted_aid_starts_their_war_and_leaves_a_debt_that_refusing_costs_relation", func():
		GameState.reset()
		FactionAI.enter_war(Shares.PLAYER, "guild")
		var aid: Dictionary = GameData.CALL_FOR_AID
		var base: float = aid["baseChance"]
		var max_chance: float = aid["maxChance"]
		aid["baseChance"] = 5.0
		aid["maxChance"] = 1.0
		var result := Diplomacy.ask_aid("firm", "guild")
		aid["baseChance"] = base
		aid["maxChance"] = max_chance
		assert_true(result["accepted"])
		assert_true(FactionAI.at_war("firm", "guild"))
		assert_true(Diplomacy.is_owed("firm"))
		assert_true(Diplomacy.aid_block("firm", "guild") != "", "can't ask while owing")
		var before := _relation("firm")
		var chance: float = _cfg()["issueChance"]
		_cfg()["issueChance"] = 0.0
		GameState.state["world"]["day"] += 1
		Diplomacy.issue_favours()
		_cfg()["issueChance"] = chance
		var asks := Diplomacy.pending_for("firm")
		assert_eq(asks.size(), 1, "the debt is called regardless of the roll")
		assert_true(asks[0]["payload"]["owed"])
		Diplomacy.decline(asks[0]["id"])
		assert_true(not Diplomacy.is_owed("firm"))
		assert_eq(_relation("firm"), before - int(aid["refuseRelationLoss"]))
	)

	run_case("honouring_the_owed_favour_clears_the_debt_for_free_and_a_lapse_counts_as_refusing", func():
		GameState.reset()
		GameState.state["favours"]["owed"].append({ "factionId": "firm", "sinceDay": 0 })
		var before := _relation("firm")
		var payload := { "factionId": "firm", "favourId": "firm_sit_out", "expiresDay": 5, "owed": true }
		KeyMembers.send("firm", "x", Diplomacy.FAVOUR_KIND, payload)
		assert_true(Diplomacy.accept(Diplomacy.pending_for("firm")[0]["id"])["ok"])
		assert_true(not Diplomacy.is_owed("firm"))
		assert_eq(_relation("firm"), before)
		GameState.state["favours"]["owed"].append({ "factionId": "guild", "sinceDay": 0 })
		var guild_before := _relation("guild")
		KeyMembers.send("guild", "x", Diplomacy.FAVOUR_KIND, { "factionId": "guild", "favourId": "guild_time_supply", "expiresDay": 5, "owed": true })
		_tick_on(6)
		assert_true(not Diplomacy.is_owed("guild"))
		assert_eq(_relation("guild"), guild_before - int(GameData.CALL_FOR_AID["refuseRelationLoss"]))
	)

	run_case("a_cash_gift_raises_the_members_and_factions_relation_and_takes_the_cash", func():
		GameState.reset()
		GameState.state["player"]["cash"] = 1000
		var faction_before := _relation("firm")
		var member_before := int(GameState.state["contacts"]["lusk"]["relation"])
		var expected := Diplomacy.gift_gain("lusk", 250, false)
		var result := Diplomacy.gift_cash("lusk", 250)
		assert_true(result["ok"])
		assert_eq(int(result["gain"]), expected)
		assert_true(expected > 0)
		assert_eq(_relation("firm"), faction_before + expected)
		assert_eq(int(GameState.state["contacts"]["lusk"]["relation"]), member_before + expected)
		assert_eq(int(GameState.state["player"]["cash"]), 750)
		assert_eq(int(GameState.state["bankLog"][-1]["amount"]), -250)
		assert_true(GameState.state["contacts"]["lusk"]["unlocked"], "a first-message member is introduced")
		assert_eq(Messages.latest_preview("lusk"), GameData.FACTION_GIFTS["lines"]["lusk"]["cash"])
	)

	run_case("a_repeat_gift_within_a_week_is_refused", func():
		GameState.reset()
		GameState.state["player"]["cash"] = 1000
		GameState.state["world"]["day"] = 10
		assert_true(Diplomacy.gift_cash("lusk", 100)["ok"])
		GameState.state["world"]["day"] = 10 + int(GameData.FACTION_GIFTS["cooldownDays"]) - 1
		var relation := _relation("firm")
		assert_true(not Diplomacy.gift_cash("lusk", 100)["ok"])
		assert_eq(int(GameState.state["player"]["cash"]), 900, "no cash taken")
		assert_eq(_relation("firm"), relation)
		assert_true(Diplomacy.gift_cash("ingram", 100)["ok"], "the cooldown is per member")
		GameState.state["world"]["day"] = 10 + int(GameData.FACTION_GIFTS["cooldownDays"])
		assert_true(Diplomacy.gift_cash("lusk", 100)["ok"])
	)

	run_case("repeated_gifts_yield_less_until_they_recover", func():
		GameState.reset()
		GameState.state["player"]["cash"] = 5000
		var cooldown := int(GameData.FACTION_GIFTS["cooldownDays"])
		GameState.state["world"]["day"] = 1
		var first := int(Diplomacy.gift_cash("lusk", 400)["gain"])
		GameState.state["world"]["day"] = 1 + cooldown
		var second := int(Diplomacy.gift_cash("lusk", 400)["gain"])
		assert_true(second < first, "%d < %d" % [second, first])
		assert_eq(Diplomacy.recent_gifts("lusk"), 2)
		GameState.state["world"]["day"] = 1 + cooldown + int(GameData.FACTION_GIFTS["diminishRecoveryDays"])
		assert_eq(Diplomacy.recent_gifts("lusk"), 1, "one recent gift drops off")
	)

	run_case("a_preferred_item_beats_a_plain_one_of_equal_value", func():
		GameState.reset()
		assert_true(Diplomacy.gift_gain("lusk", 180, true) > Diplomacy.gift_gain("lusk", 180, false))
		Crafting.inventory_add("prophetsBreath", 1, 2)
		var expected := Diplomacy.gift_gain("lusk", Diplomacy.item_value("prophetsBreath"), true)
		var result := Diplomacy.gift_item("lusk", "prophetsBreath")
		assert_true(result["ok"])
		assert_eq(int(result["gain"]), expected)
		assert_eq(Crafting.inventory_qty("prophetsBreath"), 1, "one unit given")
		assert_eq(Messages.latest_preview("lusk"), GameData.FACTION_GIFTS["lines"]["lusk"]["liked"])
		Crafting.inventory_add("shield", 1, 1)
		assert_true(Diplomacy.gift_item("ingram", "shield")["ok"])
		assert_eq(Crafting.inventory_qty("shield"), 0)
		assert_eq(Messages.latest_preview("ingram"), GameData.FACTION_GIFTS["lines"]["ingram"]["item"])
		assert_true(not Diplomacy.gift_item("fairweather", "shield")["ok"], "none left")
	)

	run_case("an_event_favour_queues_its_event_and_the_ops_settle_the_ledger_with_all_three_deltas", func():
		GameState.reset()
		var result := _accept("conclave", "conclave_sealed_errand")
		assert_true(result["ok"])
		assert_eq(result["favour"]["eventId"], "fav_conclave_sealed_errand")
		assert_eq(GameState.state["event"]["eventId"], "fav_conclave_sealed_errand", "accepting starts the event")
		assert_eq(GameState.state["event"]["context"]["favour_id"], "conclave_sealed_errand")
		var before := _relation("conclave")
		var firm_before := _relation("firm")
		var member_before := int(GameState.state["contacts"]["fairweather"]["relation"])
		Events.apply_effects([{ "op": "favour_kept", "relation": 8, "rival": "firm", "rivalRelation": -5, "memberRelation": 3 }])
		assert_true(Diplomacy.accepted_for("conclave").is_empty(), "ledger entry closed")
		assert_eq(_relation("conclave"), before + 8)
		assert_eq(_relation("firm"), firm_before - 5)
		assert_eq(int(GameState.state["contacts"]["fairweather"]["relation"]), member_before + 3)
	)

	run_case("a_failed_event_favour_defaults_to_the_fail_loss_and_a_lapsed_one_fails", func():
		GameState.reset()
		_accept("conclave", "conclave_sealed_errand")
		var before := _relation("conclave")
		Events.apply_effects([{ "op": "favour_failed" }])
		assert_eq(_relation("conclave"), before - int(_cfg()["failRelationLoss"]))
		Events.apply_effects([{ "op": "favour_kept", "relation": 8 }])
		assert_eq(_relation("conclave"), before - int(_cfg()["failRelationLoss"]), "no entry: no-op")
		GameState.state["event"] = null
		var result := _accept("conclave", "conclave_sealed_errand")
		_tick_on(int(result["favour"]["dueDay"]))
		assert_true(Diplomacy.accepted_for("conclave").is_empty(), "abandoned errand lapses as failed")
	)

	run_case("a_quest_locked_member_takes_no_gifts", func():
		GameState.reset()
		GameState.state["player"]["cash"] = 1000
		assert_true(not Diplomacy.gift_cash("nadia", 100)["ok"])
		assert_eq(int(GameState.state["player"]["cash"]), 1000)
		GameState.state["contacts"]["nadia"]["unlocked"] = true
		assert_true(Diplomacy.gift_cash("nadia", 100)["ok"])
	)

	run_case("gift_cooldowns_survive_save_load_and_an_old_save_backfills_them", func():
		GameState.reset()
		GameState.state["player"]["cash"] = 1000
		GameState.state["world"]["day"] = 5
		Diplomacy.gift_cash("lusk", 100)
		assert_true(SaveManager.import_string(SaveManager.export_string())["ok"])
		assert_true(GameState.state["gifts"]["lusk"]["lastDay"] is int, "loaded as int")
		assert_true(GameState.state["gifts"]["lusk"]["count"] is int, "loaded as int")
		assert_eq(Diplomacy.next_gift_day("lusk"), 5 + int(GameData.FACTION_GIFTS["cooldownDays"]))
		GameState.state.erase("gifts")
		assert_true(SaveManager.import_string(SaveManager.export_string())["ok"])
		assert_eq(GameState.state["gifts"], {})
	)
