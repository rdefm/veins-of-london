extends "res://tests/test_base.gd"

const FACTION := "collective"


# Only the Collective is met, holds nothing, and a Sales contact of the given
# skill works; relation is zeroed.
static func _setup(skill: int = 1) -> void:
	GameState.reset()
	for contact_id in GameState.state["contacts"]:
		GameState.state["contacts"][contact_id]["unlocked"] = false
	GameState.state["contacts"][KeyMembers.members(FACTION)[0]["contactId"]]["unlocked"] = true
	var sales_id: String = GameState.state["contacts"].keys()[-1]
	GameState.state["contacts"][sales_id]["recruited"] = true
	GameState.state["contacts"][sales_id]["assignedRole"] = "sales"
	GameState.state["contacts"][sales_id]["salesSkill"] = skill
	GameState.state["factions"][FACTION]["holdings"] = FactionSim.new_holdings()
	GameState.state["factions"][FACTION]["relation"] = 0
	GameState.state["factionStances"]["player"][FACTION]["stance"] = "neutral"
	TickMemo.clear()


static func _wanted() -> int:
	return Exchange.wanted_qty(FACTION, "ore", "life")


# The ceiling per unit as a multiple of the quote, with today's mood taken out.
static func _multiple(qty: int) -> float:
	var ceiling := float(Proposals.terms(FACTION, "ore", "life", qty)["ceiling"])
	return ceiling / float(Market.quote("ore", "life")) - Proposals.mood(FACTION)


func run() -> void:
	run_case("ceiling_blends_wanted_and_resale_by_volume", func():
		_setup()
		var wanted := _wanted()
		assert_true(wanted > 0, "something is wanted")
		assert_almost_eq(_multiple(wanted), 1.25, 0.0001, "all wanted")
		assert_almost_eq(_multiple(wanted * 2), 1.05, 0.0001, "half resale")
		GameState.state["factions"][FACTION]["holdings"]["ore"]["life"] = 100000
		TickMemo.clear()
		assert_almost_eq(_multiple(10), 0.85, 0.0001, "all resale")
	)

	run_case("relation_and_sales_level_move_the_ceiling", func():
		_setup(3)
		var qty := _wanted()
		assert_almost_eq(_multiple(qty), 1.31, 0.0001, "two Sales levels")
		GameState.state["factions"][FACTION]["relation"] = 25
		assert_almost_eq(_multiple(qty), 1.36, 0.0001, "relation")
		GameState.state["factions"][FACTION]["relation"] = -100
		assert_almost_eq(_multiple(qty), 1.21, 0.0001, "relation clamped")
	)

	run_case("verdict_bands_follow_the_mood_range", func():
		_setup()
		var terms := { "sure": 100.0, "top": 110.0 }
		assert_eq(Proposals.verdict(terms, 100), Proposals.VERDICT_ACCEPT)
		assert_eq(Proposals.verdict(terms, 105), Proposals.VERDICT_TOUCH)
		assert_eq(Proposals.verdict(terms, 115), Proposals.VERDICT_DEAR)
	)

	run_case("mood_is_stable_for_the_day_and_moves_the_ceiling", func():
		_setup()
		var first := Proposals.mood(FACTION)
		assert_true(absf(first) <= 0.05)
		Rng.randf()
		assert_eq(Proposals.mood(FACTION), first)
		var terms := Proposals.terms(FACTION, "ore", "life", _wanted())
		assert_almost_eq(float(terms["ceiling"]), terms["quote"] * (1.25 + first), 0.0001)
		GameState.state["world"]["day"] += 1
		assert_true(Proposals.mood(FACTION) != first, "a new day, a new mood")
	)

	run_case("be_a_lady_scales_with_level_and_ends_with_the_effect", func():
		_setup()
		var qty := _wanted()
		for level in [1, 3]:
			ActiveEffects.apply(ActiveEffects.LADY, level)
			assert_almost_eq(_multiple(qty), 1.25 + 0.02 * level, 0.0001, "level %d" % level)
			assert_eq(float(Proposals.terms(FACTION, "ore", "life", qty)["ladyPotential"]), 0.0)
		GameState.state["world"]["day"] += 10
		assert_almost_eq(_multiple(qty), 1.25, 0.0001, "expired")
	)

	run_case("lady_preview_takes_held_then_crafted_then_level_one", func():
		_setup()
		assert_eq(Proposals.lady_preview_level(), 1)
		Lab.set_best_rank(ActiveEffects.LADY, 4)
		assert_eq(Proposals.lady_preview_level(), 4)
		Crafting.inventory_add(ActiveEffects.LADY, 1, 1)
		Crafting.inventory_add(ActiveEffects.LADY, 2, 1)
		assert_eq(Proposals.lady_preview_level(), 2, "held beats crafted")
		assert_almost_eq(float(Proposals.terms(FACTION, "ore", "life", 20)["ladyPotential"]), 0.04, 0.0001)
	)

	run_case("prophets_breath_collapses_amber_to_the_ceiling", func():
		_setup()
		ActiveEffects.apply(ActiveEffects.PROPHETS_BREATH, 1)
		var terms := Proposals.terms(FACTION, "ore", "life", _wanted())
		assert_eq(terms["sure"], terms["ceiling"])
		assert_eq(terms["top"], terms["ceiling"])
		var ceiling := floori(float(terms["ceiling"]))
		assert_eq(Proposals.verdict(terms, ceiling), Proposals.VERDICT_ACCEPT)
		assert_eq(Proposals.verdict(terms, ceiling + 1), Proposals.VERDICT_DEAR)
	)

	run_case("sheet_shows_effects_and_sending_consumes_nothing", func():
		_setup()
		Proposals.open_sheet(FACTION, "ore", "life")
		var data: Dictionary = GameState.state["modal"]["data"]
		var box := VBoxContainer.new()
		ModalRegistry.REGISTRY[Proposals.MODAL].build(box, data)
		assert_true(box.find_child("LadyHint", true, false) != null)
		assert_true((box.find_child("PriceMeter", true, false) as PriceMeter).stretch > 0.0)
		box.free()
		Crafting.inventory_add(ActiveEffects.LADY, 2, 1)
		ActiveEffects.apply(ActiveEffects.LADY, 2)
		ActiveEffects.apply(ActiveEffects.PROPHETS_BREATH, 2)
		box = VBoxContainer.new()
		ModalRegistry.REGISTRY[Proposals.MODAL].build(box, data)
		assert_true(box.find_child("LadyHint", true, false) == null)
		assert_true((box.find_child("Top", true, false) as Label).text.begins_with("Ceiling"))
		box.free()
		Modal.close()
		var inventory: Dictionary = GameState.deep_copy(GameState.state["player"]["inventory"])
		var effects: Array = ActiveEffects.effects().duplicate(true)
		assert_true(Proposals.send(FACTION, "ore", "life", 20, 5)["accepted"])
		assert_true(not Proposals.send(FACTION, "ore", "time", 20, 100000)["accepted"])
		assert_eq(GameState.state["player"]["inventory"], inventory)
		assert_eq(ActiveEffects.effects(), effects)
	)

	run_case("accepted_proposal_signs_at_the_players_price", func():
		_setup()
		var result := Proposals.send(FACTION, "ore", "life", 20, 5)
		assert_true(result["ok"] and result["accepted"])
		var contract: Dictionary = result["contract"]
		assert_true(contract["proposal"])
		assert_eq(contract["contractType"], "oneOff")
		assert_eq(contract["counterparty"], FACTION)
		assert_eq(int(contract["signedQuote"]["payment"]), Market.line_total("ore", 5, 20))
		assert_eq(GameState.state["sales"]["priorityOrder"][-1], contract["id"])
		assert_true(GameState.state["sales"]["pendingOffers"].is_empty())
		assert_eq(Proposals.blocked_reason(FACTION, "ore", "life"), Proposals.REASON_DUPLICATE)
		assert_eq(Proposals.blocked_reason(FACTION, "ore", "time"), "")
		assert_true(not Proposals.send(FACTION, "ore", "life", 20, 5)["ok"])
	)

	run_case("a_weekly_proposal_runs_as_a_recurring_contract", func():
		_setup()
		var contract: Dictionary = Proposals.send(FACTION, "ore", "life", 20, 5, 3)["contract"]
		assert_eq(contract["contractType"], "recurring")
		assert_eq(int(contract["termWeeks"]), 3)
		assert_eq(int(contract["signedQuote"]["payment"]), Market.line_total("ore", 5, 20))
		assert_true(Calendar.is_monday(int(contract["dueDay"])))
		assert_eq(int(contract["expiryDay"]), int(contract["dueDay"]) + 14, "three paid periods")
		assert_eq(int(Proposals.default_pitch(FACTION, "ore", "life")["weeks"]), 4)
		assert_eq(Proposals.clamp_weeks(0), 1)
		assert_eq(Proposals.clamp_weeks(20), 8)
	)

	run_case("a_proposal_renews_at_todays_ceiling_and_keeps_its_mark", func():
		_setup()
		var contract: Dictionary = Proposals.send(FACTION, "ore", "life", 20, 5, 3)["contract"]
		Contracts.active_contracts().erase(contract)
		GameState.state["world"]["day"] += 21
		TickMemo.clear()
		var offer := Offers.create_renewal_offer(contract)
		assert_true(offer["proposal"])
		assert_eq(int(offer["request"]["qty"]), 20)
		assert_eq(int(offer["quote"]["payment"]), Proposals.ceiling_payment(FACTION, "ore", "life", 20))
		offer["poach"] = { "factionId": "firm", "payment": 1 }
		Offers.sign_favour_contract("favour", FACTION, { "kind": "ore", "type": "life", "qty": 5 }, 100, 3)
		assert_true(not Offers.match_poach(offer["id"])["ok"], "good already contracted")
		assert_true(offer.has("poach") and int(offer["quote"]["payment"]) > 1, "left as it was")
		Contracts.active_contracts().clear()
		offer.erase("poach")
		var renewed: Dictionary = Offers.accept_offer(offer["id"])["contract"]
		assert_true(renewed["proposal"])
		assert_eq(int(renewed["termWeeks"]), 3)
	)

	run_case("no_proposal_renewal_when_unwanted_or_hostile", func():
		_setup()
		var contract: Dictionary = Proposals.send(FACTION, "ore", "life", 20, 5, 2)["contract"]
		Contracts.active_contracts().erase(contract)
		GameState.state["factionStances"]["player"][FACTION]["stance"] = FactionAI.HOSTILE
		assert_true(Offers.create_renewal_offer(contract).is_empty())
		GameState.state["factionStances"]["player"][FACTION]["stance"] = "neutral"
		GameState.state["factions"][FACTION]["holdings"]["ore"]["life"] = 100000
		TickMemo.clear()
		assert_true(Offers.create_renewal_offer(contract).is_empty())
		assert_true(Offers.pending_offers().is_empty())
		contract.erase("proposal")
		assert_true(not Offers.create_renewal_offer(contract).is_empty(), "passive contracts renew as before")
	)

	run_case("a_passive_contract_also_blocks_the_good", func():
		_setup()
		Offers.sign_favour_contract("favour", FACTION, { "kind": "ore", "type": "life", "qty": 5 }, 100, 3)
		assert_eq(Proposals.blocked_reason(FACTION, "ore", "life"), Proposals.REASON_DUPLICATE)
	)

	run_case("refusal_locks_faction_and_good_until_tomorrow", func():
		_setup()
		var result := Proposals.send(FACTION, "ore", "life", 20, 100000)
		assert_true(result["ok"])
		assert_true(not result["accepted"])
		assert_true(Contracts.active_contracts().is_empty())
		assert_eq(Proposals.blocked_reason(FACTION, "ore", "life"), Proposals.REASON_REFUSED)
		assert_eq(Proposals.blocked_reason(FACTION, "ore", "time"), "")
		GameState.state["world"]["day"] += 1
		assert_eq(Proposals.blocked_reason(FACTION, "ore", "life"), "")
	)

	run_case("unavailable_without_sales_or_when_hostile_or_unmet", func():
		_setup()
		assert_eq(Proposals.blocked_reason("guild", "ore", "life"), Proposals.REASON_UNMET)
		GameState.state["factionStances"]["player"][FACTION]["stance"] = FactionAI.HOSTILE
		assert_eq(Proposals.blocked_reason(FACTION, "ore", "life"), Proposals.REASON_HOSTILE)
		assert_true(Proposals.open_factions().is_empty())
		_setup()
		for contact_id in GameState.state["contacts"]:
			GameState.state["contacts"][contact_id]["assignedRole"] = null
			GameState.state["contacts"][contact_id]["assignedRoom"] = null
		assert_eq(Proposals.blocked_reason(FACTION, "ore", "life"), Proposals.REASON_NO_SALES)
	)

	run_case("volume_snaps_and_filter_lists_multi_ore_items_under_each", func():
		_setup()
		assert_eq(Proposals.clamp_qty("ore", 4), 10)
		assert_eq(Proposals.clamp_qty("ore", 999), 300)
		assert_eq(Proposals.clamp_qty("consumable", 0), 1)
		for ore_type in ["time", "life"]:
			assert_true(Proposals.goods_for_filter(ore_type).has({ "kind": "consumable", "type": "healingBurst" }))
		assert_true(not Proposals.goods_for_filter("fate").has({ "kind": "consumable", "type": "healingBurst" }))
		assert_eq(Proposals.all_goods()[0]["kind"], "ore")
	)

	run_case("sheet_builds_and_follows_filter_and_good", func():
		_setup()
		Proposals.open_sheet(FACTION, "ore", "life")
		var data: Dictionary = GameState.state["modal"]["data"]
		assert_eq(data["type"], "life")
		Proposals.set_filter("time")
		assert_eq(data["type"], "time", "moved to the filter's first good")
		var box := VBoxContainer.new()
		ModalRegistry.REGISTRY[Proposals.MODAL].build(box, data)
		assert_true(box.find_child("PriceMeter", true, false) != null)
		assert_true(box.find_child("GoodPicker", true, false) != null)
		assert_true(box.find_child("LengthStepper", true, false) != null)
		assert_true(not (box.find_child("SendProposal", true, false) as Button).disabled)
		box.free()
		Modal.close()
	)

	run_case("old_save_gains_proposal_state", func():
		_setup()
		var save: Dictionary = GameState.deep_copy(GameState.state)
		save["sales"].erase("proposalRefused")
		SaveManager._merge_defaults(save, GameState.state)
		assert_true(save["sales"].has("proposalRefused"))
	)
