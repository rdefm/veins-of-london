extends "res://tests/test_base.gd"

# D4.4's global bag drawer toggle. Mirrors test_modal.gd's shape.


func run() -> void:
	run_projection()
	run_targets()
	run_complications()
	run_case("open_sets_bagDrawerOpen_and_emits", func():
		GameState.reset()
		var received := [false]
		var on_change := func(): received[0] = true
		EventBus.state_changed.connect(on_change)
		Bag.open()
		EventBus.flush_now()
		EventBus.state_changed.disconnect(on_change)

		assert_eq(GameState.state["bagDrawerOpen"], true, "bagDrawerOpen set")
		assert_true(received[0], "state_changed should fire")
	)

	run_case("close_clears_bagDrawerOpen", func():
		GameState.reset()
		Bag.open()
		Bag.close()
		assert_eq(GameState.state["bagDrawerOpen"], false, "bagDrawerOpen cleared")
	)

	run_case("new_game_state_starts_closed", func():
		GameState.reset()
		assert_eq(GameState.state["bagDrawerOpen"], false, "closed by default")
	)


func _give(key: String, tier: int, qty: int) -> void:
	Crafting.inventory_add(key, tier, qty)


func _find_row(proj: Dictionary, key: String) -> Dictionary:
	for category in proj["categories"]:
		for row in category["rows"]:
			if row["key"] == key:
				return row
	return {}


func run_projection() -> void:
	run_case("projection_lists_only_held_items_and_hides_empty_categories", func():
		GameState.reset()
		var empty: Dictionary = Bag.projection("", true)
		assert_eq(empty["categories"].size(), 0, "nothing held -> no categories")
		assert_eq(empty["filters"].size(), 0, "nothing held -> no filters")
		_give("timePearl", 1, 2)
		var proj: Dictionary = Bag.projection("", true)
		assert_eq(proj["categories"].size(), 1, "one category")
		assert_eq(proj["categories"][0]["ore"], "time", "time pearl under time")
		assert_eq(proj["filters"], ["time"], "filter for held ore only")
	)

	run_case("projection_row_carries_total_stash_tiers_and_use", func():
		GameState.reset()
		_give("healingSalve", 1, 1)
		_give("healingSalve", 3, 2)
		Stash.move_item_to_stash("healingSalve", 1)
		var row: Dictionary = _find_row(Bag.projection("", true), "healingSalve")
		assert_eq(row["total"], 3, "total counts shared + stash")
		assert_eq(row["stash"], 1, "stash quantity")
		assert_eq(row["tiers"], [1, 3], "held tiers")
		assert_true(row["usable"], "usable in management")
		assert_eq(row["useAction"], "healingSalve", "use action")
	)

	run_case("projection_use_hidden_outside_management_and_filter_narrows", func():
		GameState.reset()
		_give("healingSalve", 1, 1)
		_give("timePearl", 1, 1)
		var row: Dictionary = _find_row(Bag.projection("", false), "healingSalve")
		assert_true(not row["usable"], "no Use in combat")
		var narrowed: Dictionary = Bag.projection("time", true)
		assert_eq(narrowed["categories"].size(), 1, "filter shows one category")
		assert_eq(narrowed["categories"][0]["ore"], "time", "filtered to time")
		assert_eq(narrowed["filters"].size(), 2, "filters stay full")
	)

	run_case("projection_multi_variant_gets_its_own_row_and_no_use", func():
		GameState.reset()
		_give("blast", 1, 1)
		_give("blast_multi", 1, 1)
		var found: Array = []
		for category in Bag.projection("", true)["categories"]:
			for row in category["rows"]:
				if row["key"] == "blast":
					found.append(row)
		assert_true(found.size() >= 2, "single and multi rows")
		for row in found:
			if row["multi"]:
				assert_true(not row["usable"], "multi never usable")
	)

	run_case("use_with_tier_consumes_that_tier", func():
		GameState.reset()
		_give("healingSalve", 1, 1)
		_give("healingSalve", 3, 1)
		var result: Dictionary = Bag.use("healingSalve", 3)
		assert_true(result["ok"], "used")
		assert_eq(Stash.player_item_tier_qty("healingSalve", 3), 0, "tier 3 spent")
		assert_eq(Stash.player_item_tier_qty("healingSalve", 1), 1, "tier 1 kept")
	)


func run_targets() -> void:
	run_case("targeted_rows_need_a_valid_target_and_use_stashed_stock", func():
		GameState.reset()
		GameState.state["player"]["veins"].clear()
		_give("rootFeed", 2, 1)
		Stash.move_item_to_stash("rootFeed", 1)
		var row: Dictionary = _find_row(Bag.projection("", true), "rootFeed")
		assert_true(not row["usable"] and not row["targeted"], "no veins -> no Use")
		GameState.state["player"]["veins"].append({ "id": "vt", "oreType": "life", "location": "Elm St, X" })
		row = _find_row(Bag.projection("", true), "rootFeed")
		assert_true(row["usable"] and row["targeted"], "vein -> Use")
		var result: Dictionary = Bag.use_on("rootFeed", "vt")
		assert_true(result["ok"], "applied from stash-only stock")
		assert_true(GameState.state["player"]["veins"][0]["boosts"].has("rootFeed"), "boost recorded")
	)

	run_case("deadweight_offers_hq_and_applies_to_it", func():
		GameState.reset()
		_give("deadweight", 3, 1)
		var ids: Array = Bag.targets("deadweight").map(func(t): return t["id"])
		assert_eq(ids, ["hq"], "HQ only")
		assert_true(Bag.use_on("deadweight", "hq")["ok"], "applied")
		assert_true(GameState.state["home"]["boosts"].has("deadweight"), "home boost")
		assert_true(not Bag.use_on("deadweight", "nope")["ok"], "invalid target refused")
	)

	run_case("clean_slate_targets_grudges", func():
		GameState.reset()
		_give("cleanSlate", 1, 1)
		assert_eq(Bag.targets("cleanSlate").size(), GameState.state["grudges"].size(), "one per grudge")
	)


# A player Dial with `keys` loaded at tier 2 and `charge` charge.
func _dial_with(keys: Array, charge: int) -> Dictionary:
	var dial: Dictionary = Dial.new_dial()
	dial["capacityMax"] = keys.size()
	dial["currentCharge"] = charge
	for key in keys:
		dial["loadedComplications"].append({ "recipeKey": key, "tier": 2, "detent": dial["loadedComplications"].size() })
	GameState.state["player"]["dial"] = dial
	return dial


func run_complications() -> void:
	run_case("complication_rows_flag_combat_only_and_carry_effect_text", func():
		GameState.reset()
		assert_eq(Bag.projection("", true)["complications"], [], "no Dial -> no rows")
		_dial_with(["healingBurst", "blast"], 1)
		var rows: Array = Bag.projection("", true)["complications"]
		assert_eq(rows.size(), 2, "one row per loaded unit")
		assert_eq(rows[0]["key"], "healingBurst", "first loaded")
		assert_eq(rows[0]["tier"], 2, "loaded tier")
		assert_eq(rows[0]["effectText"], GameData.RECIPES["healingBurst"]["effectText"], "how-it-works line")
		assert_true(rows[0]["outOfCombat"] and rows[0]["usable"], "heal castable out of combat")
		assert_true(not rows[1]["outOfCombat"] and not rows[1]["usable"], "blast flagged combat only")
	)

	run_case("complication_rows_not_usable_in_combat_or_without_charge", func():
		GameState.reset()
		_dial_with(["healingBurst"], 1)
		assert_true(not Bag.complication_rows(false)[0]["usable"], "read-only mode -> no Use")
		GameState.state["player"]["dial"]["currentCharge"] = 0
		assert_true(not Bag.complication_rows(true)[0]["usable"], "no charge -> no Use")
		assert_true(Bag.complication_rows(true)[0]["outOfCombat"], "still marked out-of-combat")
		assert_eq(Bag.complication_rows(true)[0]["flag"], "No charge", "no-charge flag")
		assert_eq(Bag.complication_rows(false)[0]["flag"], "Not here", "read-only flag")
	)

	run_case("complication_multi_unit_is_combat_only", func():
		GameState.reset()
		var dial: Dictionary = _dial_with(["healingBurst"], 1)
		dial["loadedComplications"][0]["multi"] = true
		var row: Dictionary = Bag.complication_rows(true)[0]
		assert_true(not row["outOfCombat"] and not row["usable"], "multi never castable from Bag")
	)

	run_case("use_complication_heals_spends_charge_awards_xp_keeps_unit_and_stock", func():
		GameState.reset()
		var dial: Dictionary = _dial_with(["healingBurst"], 2)
		var player: Dictionary = GameState.state["player"]
		player["hp"] = 1
		var expected: int = int(Dial.cast_magnitude(dial, dial["loadedComplications"][0])["power"])
		Bag.open()
		var result: Dictionary = Bag.use_complication(0)
		assert_true(result["ok"], "cast ok")
		assert_eq(player["hp"], mini(1 + expected, player["hpMax"]), "healed by amplified power")
		assert_eq(dial["currentCharge"], 1, "one charge spent")
		assert_eq(dial["xp"], Dial.cast_xp(), "cast XP awarded")
		assert_eq(dial["loadedComplications"].size(), 1, "unit stays loaded")
		assert_eq(Stash.player_item_qty("healingBurst"), 0, "no stock drawn")
		assert_eq(GameState.state["bagDrawerOpen"], false, "drawer closes")
	)

	run_case("use_complication_salve_starts_heal_over_time", func():
		GameState.reset()
		var dial: Dictionary = _dial_with(["healingSalve"], 1)
		var expected: int = int(Dial.cast_magnitude(dial, dial["loadedComplications"][0])["power"])
		assert_true(Bag.use_complication(0)["ok"], "cast ok")
		assert_eq(GameState.state["player"]["healingSalveDaysLeft"], 2, "salve running")
		assert_eq(GameState.state["player"]["healingSalveDailyAmount"], expected, "daily amount from cast")
	)

	run_case("use_complication_timed_effect_runs_at_loaded_tier", func():
		GameState.reset()
		var item: String = str(ActiveEffects.usable_items()[0])
		_dial_with([item], 1)
		assert_true(Bag.use_complication(0)["ok"], "cast ok")
		assert_true(ActiveEffects.is_active(item), "effect running")
		assert_eq(int(ActiveEffects.find(item)["level"]), 2, "loaded tier")
	)

	run_case("use_complication_borrowed_time_banks_charges", func():
		GameState.reset()
		_dial_with([TimeSystem.BORROWED_TIME], 1)
		assert_true(Bag.use_complication(0)["ok"], "cast ok")
		assert_true(int(GameState.state["world"].get("borrowedCharges", 0)) >= 1, "charges banked")
	)

	run_case("use_complication_refused_for_combat_only_no_charge_bad_index_or_combat", func():
		GameState.reset()
		var dial: Dictionary = _dial_with(["blast", "healingBurst"], 1)
		assert_true(not Bag.use_complication(0)["ok"], "combat-only refused")
		assert_true(not Bag.use_complication(5)["ok"], "bad index refused")
		GameState.state["combat"]["active"] = true
		assert_true(not Bag.use_complication(1)["ok"], "refused in combat")
		GameState.state["combat"]["active"] = false
		dial["currentCharge"] = 0
		assert_true(not Bag.use_complication(1)["ok"], "no charge refused")
		assert_eq(dial["xp"], 0, "refusals award nothing")
	)
