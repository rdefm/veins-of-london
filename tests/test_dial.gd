extends "res://tests/test_base.gd"

const SeedSearch := preload("res://tests/support/seed_search.gd")

# dial-device ticket 01. Every case calls Dial.* directly against
# GameState.state, same seam as test_sites.gd/test_devices.gd. Rng.set_seed
# determinism follows test_devices.gd's own
# device_build_progress_ladder_10_to_100_in_18_successes pattern: loop
# seeds until the desired success/failure outcome is observed.

const LENS_ORE := "fate"

static func _fund_seed_cost(multiplier: int = 1) -> void:
	var orichalchum: Dictionary = GameState.state["player"]["orichalchum"]
	for ore_type in GameData.DIAL_SEED_COST:
		orichalchum[ore_type] = GameData.DIAL_SEED_COST[ore_type] * multiplier


# ticket 02 fixtures.

static func _dial_no_movement() -> Dictionary:
	return { "level": 1, "xp": 0, "currentCharge": 0, "maxCharge": 0, "rechargeRate": 0, "combatRegenTurnCounter": 0, "lastRegenDay": 1, "capacityMax": 0, "movement": null, "loadedComplications": [], "lenses": [] }


static func _fund_all_ores(qty: int) -> void:
	for ore in GameData.ORE_TYPES:
		GameState.state["player"]["orichalchum"][ore] = qty


func run() -> void:
	run_case("attempt_seed_refuses_with_no_gift_flag", func():
		GameState.reset()
		_fund_seed_cost(10)
		var result := Dial.attempt_seed(LENS_ORE)
		assert_true(not result["ok"], "seeding should be refused with no gift flag")
		assert_eq(GameState.state["player"]["dial"], null, "no dial should be created")
	)

	run_case("attempt_seed_refuses_without_enough_calc", func():
		GameState.reset()
		GameState.state["flags"]["dialGiftGranted"] = true
		var result := Dial.attempt_seed(LENS_ORE)
		assert_true(not result["ok"], "seeding should be refused without the full mixed cost on hand")
	)

	run_case("attempt_seed_consumes_the_full_mixed_cost_on_success", func():
		GameState.reset()
		GameState.state["flags"]["dialGiftGranted"] = true
		GameState.state["player"]["craftingSkill"] = 5
		GameState.state["player"]["cultivatingSkill"] = 5  # high combined chance, fewer seed retries needed
		_fund_seed_cost(1)

		var success := false
		var seed := 0
		while not success and seed < 2000:
			var snapshot: Dictionary = GameState.deep_copy(GameState.state)
			Rng.set_seed(seed)
			var result := Dial.attempt_seed(LENS_ORE)
			seed += 1
			if result["success"]:
				success = true
			else:
				GameState.state = snapshot
				_fund_seed_cost(1)

		assert_true(success, "should find a successful seed within 2000 tries at high combined skill")
		for ore_type in GameData.DIAL_SEED_COST:
			assert_eq(GameState.state["player"]["orichalchum"][ore_type], 0, "%s should be fully spent on a successful seed" % ore_type)
	)

	run_case("attempt_seed_consumes_the_full_mixed_cost_on_failure_with_no_partial_dial", func():
		GameState.reset()
		GameState.state["flags"]["dialGiftGranted"] = true
		GameState.state["player"]["craftingSkill"] = 1
		GameState.state["player"]["cultivatingSkill"] = 1  # low combined chance, plenty of fails to observe

		var found_failure := false
		var seed := 0
		while not found_failure and seed < 2000:
			GameState.state["player"]["dial"] = null
			_fund_seed_cost(1)
			Rng.set_seed(seed)
			var result := Dial.attempt_seed(LENS_ORE)
			seed += 1
			if not result["success"]:
				found_failure = true
				for ore_type in GameData.DIAL_SEED_COST:
					assert_eq(GameState.state["player"]["orichalchum"][ore_type], 0, "%s should be fully spent even on a failed seed" % ore_type)
				assert_eq(GameState.state["player"]["dial"], null, "a failed seed must leave no partial dial state")
				assert_eq(GameState.state["player"]["lensInventory"], [], "a failed seed grants no lens")

		assert_true(found_failure, "should find a failed seed within 2000 tries at low combined skill")
	)

	run_case("attempt_seed_success_produces_an_inert_no_movement_dial", func():
		GameState.reset()
		GameState.state["flags"]["dialGiftGranted"] = true
		GameState.state["player"]["craftingSkill"] = 5
		GameState.state["player"]["cultivatingSkill"] = 5
		_fund_seed_cost(1)

		var success := false
		var seed := 0
		while not success and seed < 2000:
			var snapshot: Dictionary = GameState.deep_copy(GameState.state)
			Rng.set_seed(seed)
			var result := Dial.attempt_seed(LENS_ORE)
			seed += 1
			if result["success"]:
				success = true
			else:
				GameState.state = snapshot
				_fund_seed_cost(1)

		assert_true(success, "should find a successful seed within 2000 tries")
		var dial: Variant = GameState.state["player"]["dial"]
		assert_true(dial != null, "a successful seed should produce a non-null dial")
		assert_eq(dial["movement"], null, "a freshly-seeded dial has no Movement seated")
		assert_eq(dial["currentCharge"], 0, "a freshly-seeded dial has no charge")
		assert_eq(dial["maxCharge"], 0, "a freshly-seeded dial has no charge pool")
		assert_eq(dial["rechargeRate"], 0, "a freshly-seeded dial has no regen")
		assert_eq(dial["loadedComplications"], [], "a freshly-seeded dial has no loaded Complications")
		assert_eq(dial["level"], 1, "a freshly-seeded dial starts at level 1")
		assert_eq(dial["xp"], 0, "a freshly-seeded dial starts at 0 xp")
		assert_true(not dial.has("haftId"), "a seeded dial stores no haft")
		assert_eq(dial["lenses"], [{ "ore": LENS_ORE, "tier": 5 }], "a seeded dial loads the chosen-ore lens in slot 1 at the seed-time crafting skill")
		assert_eq(GameState.state["player"]["lensInventory"], [], "the first lens is loaded, not added to inventory")
	)

	run_case("attempt_seed_refuses_an_invalid_lens_ore_and_spends_nothing", func():
		GameState.reset()
		GameState.state["flags"]["dialGiftGranted"] = true
		_fund_seed_cost(1)
		for bad_ore in ["", "void"]:
			var result := Dial.attempt_seed(bad_ore)
			assert_true(not result["ok"], "seeding should be refused for lens ore '%s'" % bad_ore)
		assert_eq(GameState.state["player"]["dial"], null, "no dial should be created")
		for ore_type in GameData.DIAL_SEED_COST:
			assert_eq(GameState.state["player"]["orichalchum"][ore_type], GameData.DIAL_SEED_COST[ore_type], "%s should be untouched by a refused seed" % ore_type)
	)

	run_case("attempt_seed_refuses_outright_once_a_dial_already_exists", func():
		GameState.reset()
		GameState.state["flags"]["dialGiftGranted"] = true
		GameState.state["player"]["dial"] = { "level": 1, "xp": 0, "currentCharge": 0, "maxCharge": 0, "rechargeRate": 0, "capacityMax": 0, "movement": null, "loadedComplications": [] }
		_fund_seed_cost(10)

		var result := Dial.attempt_seed(LENS_ORE)
		assert_true(not result["ok"], "seeding a second dial should be refused outright")
	)

	# ── ticket 02: Movement crafting ────────────────────────────────────

	run_case("attempt_craft_movement_refuses_an_unknown_archetype", func():
		GameState.reset()
		var result := Dial.attempt_craft_movement("not_a_real_archetype", 1)
		assert_true(not result["ok"], "an unknown archetype should be refused")
	)

	run_case("attempt_craft_movement_refuses_when_any_one_ore_is_short", func():
		GameState.reset()
		_fund_all_ores(100)
		GameState.state["player"]["orichalchum"]["fate"] = 1
		var result := Dial.attempt_craft_movement("impact", 1)
		assert_true(not result["ok"], "one ore short of the per-ore cost should refuse the craft")
		assert_eq(GameState.state["player"]["orichalchum"]["time"], 100, "a refused craft spends nothing")
	)

	run_case("movement_calc_cost_per_ore_is_the_total_split_across_five_ores", func():
		GameState.reset()
		assert_eq(Dial.movement_calc_cost_per_ore("impact", 1), 4, "ingredientBase 20 split five ways at skill 1")
	)

	run_case("attempt_craft_movement_spends_the_per_ore_cost_of_every_ore_regardless_of_outcome", func():
		GameState.reset()
		GameState.state["player"]["craftingSkill"] = 1
		_fund_all_ores(100)
		Dial.attempt_craft_movement("impact", 1)
		for ore in GameData.ORE_TYPES:
			assert_eq(GameState.state["player"]["orichalchum"][ore], 96, "%s: 4 spent regardless of success/fail" % ore)
	)

	run_case("attempt_craft_movement_success_carries_no_ore_and_tier_from_level", func():
		var seed := SeedSearch.find_seed_for(200, func():
			GameState.reset()
			GameState.state["player"]["craftingSkill"] = 5
			GameState.state["player"]["movementLevelsCrafted"] = { "capacitor": 2 }
			_fund_all_ores(1000)
			var result := Dial.attempt_craft_movement("capacitor", 3)
			return result.get("success", false)
		)
		assert_true(seed != -1, "should find a successful Movement craft within 200 tries")

		var inventory: Array = GameState.state["player"]["movementInventory"]
		assert_eq(inventory.size(), 1, "one crafted Movement lands in movementInventory")
		assert_eq(inventory[0], { "archetype": "capacitor", "tier": 3 }, "a Movement is archetype + tier (= level) only, no ore")
		assert_eq(Dial.movement_level_crafted("capacitor"), 3, "crafting L3 records it")
		assert_eq(Dial.movement_level_lock_reason("capacitor", 4), "", "L4 opens once L3 is crafted")
	)

	run_case("crafting_l5_from_scratch_is_refused_and_spends_nothing", func():
		GameState.reset()
		GameState.state["player"]["craftingSkill"] = 5
		_fund_all_ores(1000)
		var result := Dial.attempt_craft_movement("impact", 5)
		assert_true(not result["ok"], "L5 with no L4 crafted is refused")
		assert_eq(result["reason"], "Craft L4 first.", "the refusal names the missing level")
		assert_eq(GameState.state["player"]["orichalchum"]["time"], 1000, "a locked craft spends nothing")
		assert_true(not Dial.can_craft_movement("impact", 5), "can_craft_movement agrees")
	)

	run_case("movement_levels_unlock_one_at_a_time_per_archetype", func():
		GameState.reset()
		assert_eq(Dial.movement_max_level("recharge"), 5, "five levels, one per tier")
		assert_eq(Dial.movement_level_lock_reason("recharge", 1), "", "L1 always open")
		assert_eq(Dial.movement_level_lock_reason("recharge", 2), "Craft L1 first.", "L2 locked from scratch")
		assert_eq(Dial.movement_level_lock_reason("recharge", 6), "No such Movement level.", "past max refused")
		GameState.state["player"]["movementLevelsCrafted"] = { "recharge": 4 }
		assert_eq(Dial.movement_level_lock_reason("recharge", 5), "", "L5 open after L4")
		assert_eq(Dial.movement_level_lock_reason("impact", 2), "Craft L1 first.", "unlocks are per archetype")
	)

	run_case("a_failed_or_lower_level_craft_never_lowers_the_record", func():
		var seed := SeedSearch.find_seed_for(200, func():
			GameState.reset()
			GameState.state["player"]["craftingSkill"] = 5
			GameState.state["player"]["movementLevelsCrafted"] = { "spread": 3 }
			_fund_all_ores(1000)
			return Dial.attempt_craft_movement("spread", 1).get("success", false)
		)
		assert_true(seed != -1, "should find a successful L1 craft within 200 tries")
		assert_eq(Dial.movement_level_crafted("spread"), 3, "re-crafting L1 keeps L3 recorded")
	)

	run_case("movement_craft_chance_drops_per_level_above_skill", func():
		GameState.reset()
		var l1 := Dial.movement_craft_chance("impact", 3, 1)
		var l3 := Dial.movement_craft_chance("impact", 3, 3)
		assert_almost_eq(l1 - l3, 0.26, 0.0001, "0.13 per level")
		assert_almost_eq(Dial.movement_craft_chance("impact", 1, 5), 0.05, 0.0001, "floors at 0.05")
	)

	run_case("attempt_craft_movement_failure_leaves_no_partial_movement", func():
		var seed := SeedSearch.find_seed_for(200, func():
			GameState.reset()
			GameState.state["player"]["craftingSkill"] = 1
			_fund_all_ores(1000)
			var result := Dial.attempt_craft_movement("recharge", 1)
			return not result.get("success", true)
		)
		assert_true(seed != -1, "should find a failed Movement craft within 200 tries")
		assert_eq(GameState.state["player"]["movementInventory"], [], "a failed craft must leave no partial Movement in inventory")
	)

	# ── ticket 02: seating / unseating ───────────────────────────────────

	run_case("seat_movement_refuses_with_no_dial", func():
		GameState.reset()
		GameState.state["player"]["movementInventory"] = [{ "archetype": "impact", "tier": 1 }]
		var result := Dial.seat_movement(0)
		assert_true(not result["ok"], "seating with no Dial should be refused")
	)

	run_case("seat_movement_refuses_an_out_of_range_index", func():
		GameState.reset()
		GameState.state["player"]["dial"] = _dial_no_movement()
		var result := Dial.seat_movement(0)
		assert_true(not result["ok"], "seating from an empty movementInventory should be refused")
	)

	run_case("seat_movement_moves_it_out_of_inventory_and_into_the_dial", func():
		GameState.reset()
		GameState.state["player"]["dial"] = _dial_no_movement()
		GameState.state["player"]["movementInventory"] = [{ "archetype": "impact", "tier": 3 }]

		var result := Dial.seat_movement(0)
		assert_true(result["ok"], "seating a valid inventory index should succeed")
		assert_eq(GameState.state["player"]["movementInventory"], [], "the seated Movement leaves movementInventory")
		assert_eq(GameState.state["player"]["dial"]["movement"], { "archetype": "impact", "tier": 3 }, "the Movement is now seated on the dial")
	)

	run_case("seat_movement_swaps_the_previously_seated_movement_back_into_inventory", func():
		GameState.reset()
		var dial := _dial_no_movement()
		dial["movement"] = { "archetype": "recharge", "tier": 2 }
		GameState.state["player"]["dial"] = dial
		GameState.state["player"]["movementInventory"] = [{ "archetype": "impact", "tier": 3 }]

		Dial.seat_movement(0)
		assert_eq(GameState.state["player"]["dial"]["movement"], { "archetype": "impact", "tier": 3 }, "the newly chosen Movement is now seated")
		assert_eq(GameState.state["player"]["movementInventory"], [{ "archetype": "recharge", "tier": 2 }], "the previously seated Movement returns to inventory intact, not destroyed")
	)

	run_case("unseat_movement_refuses_with_no_dial", func():
		GameState.reset()
		var result := Dial.unseat_movement()
		assert_true(not result["ok"], "unseating with no Dial should be refused")
	)

	run_case("unseat_movement_refuses_with_nothing_seated", func():
		GameState.reset()
		GameState.state["player"]["dial"] = _dial_no_movement()
		var result := Dial.unseat_movement()
		assert_true(not result["ok"], "unseating an already-empty Dial should be refused")
	)

	run_case("unseat_movement_returns_it_to_inventory_intact", func():
		GameState.reset()
		var dial := _dial_no_movement()
		dial["movement"] = { "archetype": "spread", "tier": 4 }
		GameState.state["player"]["dial"] = dial

		var result := Dial.unseat_movement()
		assert_true(result["ok"], "unseating a seated Movement should succeed")
		assert_eq(GameState.state["player"]["dial"]["movement"], null, "the dial has no Movement seated afterward")
		assert_eq(GameState.state["player"]["movementInventory"], [{ "archetype": "spread", "tier": 4 }], "the unseated Movement returns to inventory intact, not destroyed")
	)

	# ── ticket 02: attunement bonus ──────────────────────────────────────

	run_case("attunement_bonus_is_zero_with_no_dial", func():
		GameState.reset()
		assert_eq(Dial.attunement_bonus("time"), 0.0, "no Dial means no attunement bonus")
	)

	run_case("attunement_bonus_is_zero_with_a_dial_but_no_lens_loaded", func():
		GameState.reset()
		var dial := _dial_no_movement()
		dial["movement"] = { "archetype": "impact", "tier": 5 }
		GameState.state["player"]["dial"] = dial
		assert_eq(Dial.attunement_bonus("time"), 0.0, "a seated Movement alone grants no attunement bonus")
	)

	run_case("attunement_bonus_is_zero_on_an_ore_with_no_lens_loaded", func():
		GameState.reset()
		var dial := _dial_no_movement()
		dial["lenses"] = [{ "ore": "physics", "tier": 3 }]
		GameState.state["player"]["dial"] = dial
		assert_eq(Dial.attunement_bonus("time"), 0.0, "an ore without a loaded Lens must not receive the bonus")
	)

	run_case("attunement_bonus_matches_the_loaded_lens_tier_on_its_ore", func():
		GameState.reset()
		var dial := _dial_no_movement()
		dial["lenses"] = [{ "ore": "physics", "tier": 3 }, { "ore": "time", "tier": 1 }]
		GameState.state["player"]["dial"] = dial
		assert_almost_eq(Dial.attunement_bonus("physics"), GameData.DIAL_ATTUNEMENT_BONUS_BY_TIER[3], 0.0001, "physics gets the physics Lens's tier-3 bonus")
		assert_almost_eq(Dial.attunement_bonus("time"), GameData.DIAL_ATTUNEMENT_BONUS_BY_TIER[1], 0.0001, "time gets the time Lens's tier-1 bonus")
	)

	run_case("attunement_bonus_disappears_once_the_lens_is_unloaded", func():
		GameState.reset()
		var dial := _dial_no_movement()
		dial["lenses"] = [{ "ore": "time", "tier": 5 }]
		GameState.state["player"]["dial"] = dial
		assert_true(Dial.attunement_bonus("time") > 0.0, "a loaded time Lens should grant a nonzero bonus")

		Dial.unload_lens(0)
		assert_eq(Dial.attunement_bonus("time"), 0.0, "the bonus disappears once the Lens is unloaded")
	)

	run_case("attunement_bonus_ignores_a_contacts_lens", func():
		GameState.reset()
		GameState.state["player"]["dial"] = _dial_no_movement()
		var james_dial := _dial_no_movement()
		james_dial["lenses"] = [{ "ore": "time", "tier": 5 }]
		GameState.state["contacts"]["james"]["dial"] = james_dial
		assert_eq(Dial.attunement_bonus("time"), 0.0, "only the player's own Lenses feed the player's rolls")
	)

	run_case("attunement_bonus_is_unaffected_by_loadedComplications", func():
		GameState.reset()
		var dial := _dial_no_movement()
		dial["lenses"] = [{ "ore": "time", "tier": 3 }]
		dial["loadedComplications"] = [{ "recipeKey": "blast", "tier": 5, "detent": 0 }]
		GameState.state["player"]["dial"] = dial
		assert_almost_eq(Dial.attunement_bonus("time"), GameData.DIAL_ATTUNEMENT_BONUS_BY_TIER[3], 0.0001, "loadedComplications must never affect the attunement bonus")
	)

	# ── ticket 03: capacity budget ───────────────────────────────────────

	run_case("capacity_max_reads_the_dial_level_lookup_table", func():
		for level in range(GameData.DIAL_CAPACITY_BY_LEVEL.size()):
			assert_eq(Dial.capacity_max(level), GameData.DIAL_CAPACITY_BY_LEVEL[level], "capacity_max(%d) should match the data table" % level)
	)

	# ticket 14: pins the exact curve the ticket asks for -- the case above
	# is data-driven and would pass for any curve shape, so this asserts the
	# literal values instead of just "matches whatever's in the data file".
	run_case("capacity_max_curve_matches_the_flat_one_slot_per_level_shape", func():
		var expected: Array = [0, 1, 2, 3, 4, 4]
		for level in range(expected.size()):
			assert_eq(Dial.capacity_max(level), expected[level], "capacity_max(%d) should be %d" % [level, expected[level]])
	)

	run_case("capacityMax_is_unaffected_by_seating_or_unseating_a_movement", func():
		GameState.reset()
		var dial := _dial_no_movement()
		dial["capacityMax"] = 7
		GameState.state["player"]["dial"] = dial
		GameState.state["player"]["movementInventory"] = [{ "archetype": "capacitor", "tier": 5 }]

		Dial.seat_movement(0)
		assert_eq(GameState.state["player"]["dial"]["capacityMax"], 7, "seating a Movement (even a high-tier one) must not change capacityMax")

		Dial.unseat_movement()
		assert_eq(GameState.state["player"]["dial"]["capacityMax"], 7, "unseating a Movement must not change capacityMax either")
	)

	run_case("attempt_seed_success_populates_capacityMax_from_the_level_1_lookup", func():
		GameState.reset()
		GameState.state["flags"]["dialGiftGranted"] = true
		GameState.state["player"]["craftingSkill"] = 5
		GameState.state["player"]["cultivatingSkill"] = 5
		_fund_seed_cost(1)

		var success := false
		var seed := 0
		while not success and seed < 2000:
			var snapshot: Dictionary = GameState.deep_copy(GameState.state)
			Rng.set_seed(seed)
			var result := Dial.attempt_seed(LENS_ORE)
			seed += 1
			if result["success"]:
				success = true
			else:
				GameState.state = snapshot
				_fund_seed_cost(1)

		assert_true(success, "should find a successful seed within 2000 tries")
		assert_eq(GameState.state["player"]["dial"]["capacityMax"], GameData.DIAL_CAPACITY_BY_LEVEL[1], "a freshly-seeded level-1 dial's capacityMax comes from the lookup table, not zero")
	)

	# ── ticket 03: loading Complications ─────────────────────────────────

	run_case("load_complication_refuses_with_no_dial", func():
		GameState.reset()
		Crafting.inventory_add("timePearl", 3)
		var result := Dial.load_complication("timePearl", 3)
		assert_true(not result["ok"], "loading with no Dial should be refused")
	)

	run_case("load_complication_refuses_an_unknown_recipe", func():
		GameState.reset()
		var dial := _dial_no_movement()
		dial["capacityMax"] = 10
		GameState.state["player"]["dial"] = dial
		var result := Dial.load_complication("not_a_real_recipe", 1)
		assert_true(not result["ok"], "an unknown recipe should be refused")
	)

	run_case("load_complication_refuses_with_nothing_in_that_tier_bucket", func():
		GameState.reset()
		var dial := _dial_no_movement()
		dial["capacityMax"] = 10
		GameState.state["player"]["dial"] = dial
		Crafting.inventory_add("timePearl", 3, 1)
		var result := Dial.load_complication("timePearl", 2)
		assert_true(not result["ok"], "loading from a tier bucket with no stock should be refused")
		assert_eq(GameState.state["player"]["dial"]["loadedComplications"], [], "a refused load must not append anything")
	)

	run_case("load_complication_decrements_inventory_and_appends_at_a_flat_one_slot_cost", func():
		GameState.reset()
		var dial := _dial_no_movement()
		dial["capacityMax"] = 10
		GameState.state["player"]["dial"] = dial
		Crafting.inventory_add("blast", 4, 1)

		var result := Dial.load_complication("blast", 4)
		assert_true(result["ok"], "loading a unit that exists in that tier bucket should succeed")
		assert_eq(Crafting.inventory_qty("blast"), 0, "the loaded unit leaves the regular tiered inventory")
		var loaded: Array = GameState.state["player"]["dial"]["loadedComplications"]
		assert_eq(loaded.size(), 1, "one Complication should now be loaded")
		assert_eq(loaded[0]["recipeKey"], "blast", "recipeKey is recorded")
		assert_eq(loaded[0]["tier"], 4, "the loaded unit keeps the tier it was crafted at, unchanged")
		assert_eq(Dial.capacity_used(GameState.state["player"]["dial"]), 1, "a single loaded entry costs exactly one slot")
	)

	run_case("load_complication_slot_cost_is_flat_regardless_of_recipe_or_crafted_tier", func():
		GameState.reset()
		var dial := _dial_no_movement()
		dial["capacityMax"] = 10
		GameState.state["player"]["dial"] = dial
		Crafting.inventory_add("blast", 1, 1)
		Crafting.inventory_add("timePearl", 5, 1)

		Dial.load_complication("blast", 1)
		Dial.load_complication("timePearl", 5)
		assert_eq(Dial.capacity_used(GameState.state["player"]["dial"]), 2, "two loaded entries cost exactly two slots, regardless of which recipes or tiers they are")
	)

	run_case("load_complication_refuses_once_it_would_exceed_capacityMax", func():
		GameState.reset()
		var dial := _dial_no_movement()
		dial["capacityMax"] = 1  # room for exactly one loaded Complication
		GameState.state["player"]["dial"] = dial
		Crafting.inventory_add("blast", 1, 2)

		var first := Dial.load_complication("blast", 1)
		assert_true(first["ok"], "the first load within budget should succeed")
		var second := Dial.load_complication("blast", 1)
		assert_true(not second["ok"], "a load that would push capacityUsed past capacityMax should be refused")
		assert_eq(Crafting.inventory_qty("blast"), 1, "a refused load must not touch inventory")
		assert_eq(GameState.state["player"]["dial"]["loadedComplications"].size(), 1, "a refused load must not append anything")
	)

	run_case("load_unload_complication_works_identically_with_no_movement_seated", func():
		GameState.reset()
		var dial := _dial_no_movement()
		dial["capacityMax"] = 10
		assert_eq(dial["movement"], null, "fixture starts with no Movement seated")
		GameState.state["player"]["dial"] = dial
		Crafting.inventory_add("timePearl", 2, 1)

		var load_result := Dial.load_complication("timePearl", 2)
		assert_true(load_result["ok"], "loading should succeed with no Movement seated")
		var unload_result := Dial.unload_complication(0)
		assert_true(unload_result["ok"], "unloading should succeed with no Movement seated")
	)

	# ── ticket 03: unloading Complications ───────────────────────────────

	run_case("unload_complication_refuses_with_no_dial", func():
		GameState.reset()
		var result := Dial.unload_complication(0)
		assert_true(not result["ok"], "unloading with no Dial should be refused")
	)

	run_case("unload_complication_refuses_an_out_of_range_index", func():
		GameState.reset()
		GameState.state["player"]["dial"] = _dial_no_movement()
		var result := Dial.unload_complication(0)
		assert_true(not result["ok"], "unloading from an empty loadedComplications should be refused")
	)

	run_case("unload_complication_reverses_load_exactly_returning_the_unit_to_its_original_tier_bucket", func():
		GameState.reset()
		var dial := _dial_no_movement()
		dial["capacityMax"] = 10
		GameState.state["player"]["dial"] = dial
		Crafting.inventory_add("blast", 4, 1)
		Dial.load_complication("blast", 4)

		var result := Dial.unload_complication(0)
		assert_true(result["ok"], "unloading a valid loadedComplications index should succeed")
		assert_eq(GameState.state["player"]["dial"]["loadedComplications"], [], "the unloaded Complication leaves loadedComplications")
		var buckets: Dictionary = GameState.state["player"]["inventory"]["blast"]
		assert_eq(buckets, { "4": 1 }, "the unit returns to the exact tier bucket it was loaded from, not duplicated or destroyed")
	)

	run_case("unload_complication_frees_capacity_for_a_subsequent_load", func():
		GameState.reset()
		var dial := _dial_no_movement()
		dial["capacityMax"] = 1
		GameState.state["player"]["dial"] = dial
		Crafting.inventory_add("blast", 1, 2)

		Dial.load_complication("blast", 1)
		var blocked := Dial.load_complication("blast", 1)
		assert_true(not blocked["ok"], "no room for a second Blast yet")

		Dial.unload_complication(0)
		var retried := Dial.load_complication("blast", 1)
		assert_true(retried["ok"], "unloading should free enough capacity for the next load")
	)

	# ── ticket 04: charge pool activation/deactivation ───────────────────

	run_case("seat_movement_activates_the_charge_pool_sized_by_archetype_and_tier", func():
		GameState.reset()
		GameState.state["player"]["dial"] = _dial_no_movement()
		GameState.state["player"]["movementInventory"] = [{ "archetype": "recharge", "tier": 3 }]

		Dial.seat_movement(0)
		var dial: Dictionary = GameState.state["player"]["dial"]
		var m: Dictionary = GameData.DIAL_MOVEMENTS["recharge"]
		var expected_max: int = int(GameData.DIAL_BASE_MAX_CHARGE - m["downside"][3])
		var expected_rate: float = GameData.DIAL_BASE_RECHARGE_RATE + m["bonus"][3]
		assert_eq(dial["maxCharge"], expected_max, "Recharge's downside should lower maxCharge from the base")
		assert_almost_eq(dial["rechargeRate"], expected_rate, 0.0001, "Recharge's bonus should raise rechargeRate from the base")
		assert_eq(dial["currentCharge"], 0, "a freshly-activated charge pool starts empty")
	)

	run_case("seat_movement_biases_capacitor_toward_maxCharge_over_rechargeRate", func():
		GameState.reset()
		GameState.state["player"]["dial"] = _dial_no_movement()
		GameState.state["player"]["movementInventory"] = [{ "archetype": "capacitor", "tier": 3 }]

		Dial.seat_movement(0)
		var dial: Dictionary = GameState.state["player"]["dial"]
		var m: Dictionary = GameData.DIAL_MOVEMENTS["capacitor"]
		var expected_max: int = int(GameData.DIAL_BASE_MAX_CHARGE + m["bonus"][3])
		var expected_rate: float = GameData.DIAL_BASE_RECHARGE_RATE - m["downside"][3]
		assert_eq(dial["maxCharge"], expected_max, "Capacitor's bonus should raise maxCharge from the base")
		assert_almost_eq(dial["rechargeRate"], expected_rate, 0.0001, "Capacitor's downside should lower rechargeRate from the base, below tier 5")
	)

	run_case("tier_5_capacitor_movement_sets_natural_rechargeRate_to_zero", func():
		GameState.reset()
		GameState.state["player"]["dial"] = _dial_no_movement()
		GameState.state["player"]["movementInventory"] = [{ "archetype": "capacitor", "tier": 5 }]

		Dial.seat_movement(0)
		assert_eq(GameState.state["player"]["dial"]["rechargeRate"], 0.0, "tier-5 Capacitor's defining trait: zero natural rechargeRate")
		assert_true(GameState.state["player"]["dial"]["maxCharge"] > GameData.DIAL_BASE_MAX_CHARGE, "tier-5 Capacitor should still carry a much bigger reserve")
	)

	run_case("unseat_movement_deactivates_the_charge_pool", func():
		GameState.reset()
		var dial := _dial_no_movement()
		dial["movement"] = { "archetype": "capacitor", "tier": 5 }
		dial["maxCharge"] = 52
		dial["rechargeRate"] = 0
		dial["currentCharge"] = 30
		GameState.state["player"]["dial"] = dial

		Dial.unseat_movement()
		var d: Dictionary = GameState.state["player"]["dial"]
		assert_eq(d["maxCharge"], 0, "unseating should zero maxCharge, matching ticket 01's inert-Dial story")
		assert_eq(d["rechargeRate"], 0, "unseating should zero rechargeRate")
		assert_eq(d["currentCharge"], 0, "unseating should zero currentCharge")
	)

	run_case("reseating_a_different_movement_starts_the_charge_pool_fresh_not_inheriting_the_previous_reserve", func():
		GameState.reset()
		var dial := _dial_no_movement()
		dial["movement"] = { "archetype": "recharge", "tier": 3 }
		dial["maxCharge"] = 16
		dial["rechargeRate"] = 2.7
		dial["currentCharge"] = 12
		GameState.state["player"]["dial"] = dial
		GameState.state["player"]["movementInventory"] = [{ "archetype": "capacitor", "tier": 3 }]

		Dial.seat_movement(0)
		assert_eq(GameState.state["player"]["dial"]["currentCharge"], 0, "reseating a different Movement should not carry over the previous reserve")
	)

	# ── ticket 04: winding ────────────────────────────────────────────────

	run_case("wind_refuses_with_no_dial", func():
		GameState.reset()
		var result := Dial.wind(1)
		assert_true(not result["ok"], "winding with no Dial should be refused")
	)

	run_case("wind_refuses_with_no_movement_seated", func():
		GameState.reset()
		GameState.state["player"]["dial"] = _dial_no_movement()
		var result := Dial.wind(1, "", "time")
		assert_true(not result["ok"], "winding with no Movement seated should be refused")
	)

	run_case("wind_refuses_with_no_lens_loaded", func():
		GameState.reset()
		var dial := _dial_no_movement()
		dial["movement"] = { "archetype": "recharge", "tier": 2 }
		dial["maxCharge"] = 10
		GameState.state["player"]["dial"] = dial
		_fund_all_ores(100)
		var result := Dial.wind(1, "", "time")
		assert_true(not result["ok"], "winding with no Lens loaded should be refused")
		assert_eq(GameState.state["player"]["orichalchum"]["time"], 100, "a refused wind spends nothing")
	)

	run_case("wind_refuses_an_ore_with_no_lens_loaded", func():
		GameState.reset()
		var dial := _dial_no_movement()
		dial["movement"] = { "archetype": "recharge", "tier": 2 }
		dial["lenses"] = [{ "ore": "life", "tier": 1 }]
		dial["maxCharge"] = 10
		GameState.state["player"]["dial"] = dial
		_fund_all_ores(100)
		var result := Dial.wind(1, "", "time")
		assert_true(not result["ok"], "winding with an unloaded ore should be refused")
		assert_eq(GameState.state["player"]["dial"]["currentCharge"], 0, "a refused wind adds no charge")
	)

	run_case("wind_adds_charge_and_spends_the_chosen_loaded_lens_ore", func():
		GameState.reset()
		var dial := _dial_no_movement()
		dial["movement"] = { "archetype": "recharge", "tier": 2 }
		dial["lenses"] = [{ "ore": "life", "tier": 1 }, { "ore": "fate", "tier": 1 }]
		dial["level"] = 3
		dial["maxCharge"] = 10
		dial["currentCharge"] = 0
		dial["rechargeRate"] = 1
		GameState.state["player"]["dial"] = dial
		_fund_all_ores(100)

		var cost: int = Dial.winding_cost_per_charge("recharge", 2)
		var result := Dial.wind(1, "", "fate")
		assert_true(result["ok"], "winding with enough calc and headroom should succeed")
		assert_eq(GameState.state["player"]["dial"]["currentCharge"], 1, "winding should add exactly the requested charge")
		assert_eq(GameState.state["player"]["orichalchum"]["fate"], 100 - cost, "winding spends the chosen Lens's ore at its cost-per-charge")
		assert_eq(GameState.state["player"]["orichalchum"]["life"], 100, "the other loaded Lens's ore is untouched")
	)

	run_case("wind_refuses_without_enough_calc", func():
		GameState.reset()
		var dial := _dial_no_movement()
		dial["movement"] = { "archetype": "capacitor", "tier": 1 }
		dial["lenses"] = [{ "ore": "emotion", "tier": 1 }]
		dial["maxCharge"] = 10
		dial["currentCharge"] = 0
		GameState.state["player"]["dial"] = dial
		GameState.state["player"]["orichalchum"]["emotion"] = 0

		var result := Dial.wind(1, "", "emotion")
		assert_true(not result["ok"], "winding without enough calc should be refused")
		assert_eq(GameState.state["player"]["dial"]["currentCharge"], 0, "a refused wind must not add charge")
	)

	run_case("wind_refuses_when_charge_is_already_full", func():
		GameState.reset()
		var dial := _dial_no_movement()
		dial["movement"] = { "archetype": "recharge", "tier": 1 }
		dial["lenses"] = [{ "ore": "time", "tier": 1 }]
		dial["maxCharge"] = 5
		dial["currentCharge"] = 5
		GameState.state["player"]["dial"] = dial
		GameState.state["player"]["orichalchum"]["time"] = 1000

		var result := Dial.wind(1, "", "time")
		assert_true(not result["ok"], "winding a full charge pool should be refused")
	)

	run_case("wind_has_no_time_block_cost", func():
		GameState.reset()
		var dial := _dial_no_movement()
		dial["movement"] = { "archetype": "recharge", "tier": 1 }
		dial["lenses"] = [{ "ore": "time", "tier": 1 }]
		dial["maxCharge"] = 5
		dial["currentCharge"] = 0
		GameState.state["player"]["dial"] = dial
		GameState.state["player"]["orichalchum"]["time"] = 1000
		var blocks_before: Array = GameState.state["world"]["timeBlocksDone"].duplicate()

		Dial.wind(1, "", "time")
		assert_eq(GameState.state["world"]["timeBlocksDone"], blocks_before, "winding must not consume a time block")
	)

	run_case("winding_cost_per_charge_is_independent_of_dial_level_and_maxCharge", func():
		GameState.reset()
		var dial := _dial_no_movement()
		dial["movement"] = { "archetype": "impact", "tier": 3 }
		dial["lenses"] = [{ "ore": "fate", "tier": 1 }]
		dial["level"] = 1
		dial["capacityMax"] = 4
		dial["maxCharge"] = 5
		dial["currentCharge"] = 0
		GameState.state["player"]["dial"] = dial
		GameState.state["player"]["orichalchum"]["fate"] = 1000
		Dial.wind(1, "", "fate")
		var spent_low_level: int = 1000 - GameState.state["player"]["orichalchum"]["fate"]

		GameState.reset()
		dial = _dial_no_movement()
		dial["movement"] = { "archetype": "impact", "tier": 3 }
		dial["lenses"] = [{ "ore": "fate", "tier": 1 }]
		dial["level"] = 5
		dial["capacityMax"] = 16
		dial["maxCharge"] = 500  # a much bigger pool, simulating heavy dial-level growth
		dial["currentCharge"] = 0
		GameState.state["player"]["dial"] = dial
		GameState.state["player"]["orichalchum"]["fate"] = 1000
		Dial.wind(1, "", "fate")
		var spent_high_level: int = 1000 - GameState.state["player"]["orichalchum"]["fate"]

		assert_eq(spent_low_level, spent_high_level, "winding cost-per-charge must be unaffected by dial level/maxCharge at a fixed archetype/tier")
	)

	# ── ticket 04: daily regen ───────────────────────────────────────────

	run_case("daily_regen_adds_rechargeRate_once_per_day_capped_at_maxCharge", func():
		GameState.reset()
		var dial := _dial_no_movement()
		dial["maxCharge"] = 10
		dial["currentCharge"] = 3
		dial["rechargeRate"] = 4
		dial["lastRegenDay"] = 1
		GameState.state["player"]["dial"] = dial
		GameState.state["world"]["day"] = 1

		Dial.daily_regen()
		assert_eq(GameState.state["player"]["dial"]["currentCharge"], 3, "regen must not apply again on the same day")

		GameState.state["world"]["day"] = 2
		Dial.daily_regen()
		assert_eq(GameState.state["player"]["dial"]["currentCharge"], 7, "regen should add rechargeRate exactly once for the new day")

		GameState.state["world"]["day"] = 3
		GameState.state["player"]["dial"]["currentCharge"] = 9
		Dial.daily_regen()
		assert_eq(GameState.state["player"]["dial"]["currentCharge"], 10, "regen should cap at maxCharge, not overshoot")
	)

	run_case("daily_regen_is_a_no_op_with_no_dial", func():
		GameState.reset()
		Dial.daily_regen()
		assert_eq(GameState.state["player"]["dial"], null, "no dial means nothing to regen")
	)

	# ── ticket 05: casting a loaded Complication ─────────────────────────

	run_case("cast_complication_refuses_with_no_dial", func():
		GameState.reset()
		var result := Dial.cast_complication(0)
		assert_true(not result["ok"], "casting with no Dial should be refused")
	)

	run_case("cast_complication_refuses_an_out_of_range_index", func():
		GameState.reset()
		GameState.state["player"]["dial"] = _dial_no_movement()
		var result := Dial.cast_complication(0)
		assert_true(not result["ok"], "casting from an empty loadedComplications should be refused")
	)

	run_case("cast_complication_refuses_with_currentCharge_at_zero", func():
		GameState.reset()
		var dial := _dial_no_movement()
		dial["maxCharge"] = 10
		dial["currentCharge"] = 0
		dial["loadedComplications"] = [{ "recipeKey": "blast", "tier": 4, "detent": 0 }]
		GameState.state["player"]["dial"] = dial

		var result := Dial.cast_complication(0)
		assert_true(not result["ok"], "casting at 0 currentCharge should be refused")
	)

	run_case("cast_complication_spends_exactly_one_charge_and_does_not_touch_inventory", func():
		GameState.reset()
		var dial := _dial_no_movement()
		dial["maxCharge"] = 10
		dial["currentCharge"] = 5
		dial["loadedComplications"] = [{ "recipeKey": "blast", "tier": 4, "detent": 0 }]
		GameState.state["player"]["dial"] = dial

		var result := Dial.cast_complication(0)
		assert_true(result["ok"], "casting with charge available and a valid index should succeed")
		assert_eq(GameState.state["player"]["dial"]["currentCharge"], 4, "casting should spend exactly one charge")
		assert_eq(GameState.state["player"]["dial"]["loadedComplications"].size(), 1, "casting must not unload the Complication")
		assert_eq(Crafting.inventory_qty("blast"), 0, "casting must never touch the regular tiered inventory")
	)

	run_case("player_cast_pays_soul_a_share_and_projects_dial_under_soul", func():
		GameState.reset()
		var soul_row := func() -> Dictionary:
			for b in SkillTree.project():
				if b["id"] == "soul":
					return b
			return {}
		assert_eq(soul_row.call()["subSkills"].map(func(s): return s["id"]), ["cultivating"], "no Dial: Dial row hidden")
		var dial := _dial_no_movement()
		dial["maxCharge"] = 10
		dial["currentCharge"] = 5
		dial["loadedComplications"] = [{ "recipeKey": "blast", "tier": 4, "detent": 0 }]
		GameState.state["player"]["dial"] = dial
		var subs: Array = soul_row.call()["subSkills"]
		assert_eq(subs.map(func(s): return s["id"]), ["cultivating", "dial"], "Dial row shown under Soul")
		assert_eq(subs[1]["xpNext"], GameData.DIAL_XP_LEVELS[int(dial["level"]) + 1], "Dial row uses the Dial XP curve")
		Dial.cast_complication(0)
		assert_eq(GameState.state["player"]["soulXP"], 2, "10 Dial XP pays Soul 2")
	)

	run_case("cast_complication_effect_is_effect_power_at_the_loaded_tier_with_no_movement_seated", func():
		GameState.reset()
		var dial := _dial_no_movement()
		dial["maxCharge"] = 10
		dial["currentCharge"] = 5
		dial["loadedComplications"] = [{ "recipeKey": "blast", "tier": 4, "detent": 0 }]
		GameState.state["player"]["dial"] = dial

		var result := Dial.cast_complication(0)
		assert_eq(result["power"], GameState.round_epsilon(float(Crafting.effect_power("blast", 4)) * 1.25), "cast power should be effect_power() at the loaded tier times the level-1 multiplier, no Movement seated")
		assert_eq(result["targets"], 1, "no Movement seated means a single, unextended target")
	)

	run_case("cast_complication_ignores_the_players_current_crafting_skill_and_uses_the_loaded_tier_instead", func():
		GameState.reset()
		GameState.state["player"]["craftingSkill"] = 1  # would give a much lower effect_power if read instead of the loaded tier
		var dial := _dial_no_movement()
		dial["maxCharge"] = 10
		dial["currentCharge"] = 5
		dial["loadedComplications"] = [{ "recipeKey": "blast", "tier": 5, "detent": 0 }]
		GameState.state["player"]["dial"] = dial

		var result := Dial.cast_complication(0)
		assert_eq(result["power"], GameState.round_epsilon(float(Crafting.effect_power("blast", 5)) * 1.25), "cast power must come from the loaded tier, not the player's current crafting skill")
	)

	run_case("cast_complication_impact_movement_amplifies_power_by_its_tier_bonus", func():
		GameState.reset()
		var dial := _dial_no_movement()
		dial["maxCharge"] = 10
		dial["currentCharge"] = 5
		dial["movement"] = { "archetype": "impact", "tier": 5 }
		dial["loadedComplications"] = [{ "recipeKey": "blast", "tier": 4, "detent": 0 }]
		GameState.state["player"]["dial"] = dial

		var result := Dial.cast_complication(0)
		var base_power: int = Crafting.effect_power("blast", 4)
		var expected: int = GameState.round_epsilon(float(base_power) * (1.0 + GameData.DIAL_MOVEMENTS["impact"]["bonus"][5]) * 1.25)
		assert_eq(result["power"], expected, "an Impact Movement should multiply the base power by its tier-indexed bonus")
		assert_eq(result["targets"], 1, "Impact never extends the target count")
	)

	run_case("cast_complication_spread_movement_hits_every_target_at_full_power_no_dilution", func():
		GameState.reset()
		var dial := _dial_no_movement()
		dial["maxCharge"] = 10
		dial["currentCharge"] = 5
		dial["movement"] = { "archetype": "spread", "tier": 3 }
		dial["loadedComplications"] = [{ "recipeKey": "blast", "tier": 4, "detent": 0 }]
		GameState.state["player"]["dial"] = dial

		var result := Dial.cast_complication(0)
		var base_power: int = Crafting.effect_power("blast", 4)
		var expected_targets: int = 1 + int(GameData.DIAL_MOVEMENTS["spread"]["bonus"][3])
		assert_eq(result["power"], GameState.round_epsilon(float(base_power) * 1.25), "Spread must never dilute per-target power")
		assert_eq(result["targets"], expected_targets, "Spread's tier-indexed bonus is an extra-target count on top of the normal single target")
		assert_true(result["targets"] > 1, "a Spread cast at tier 3 should extend to more than one target")
	)

	run_case("cast_level_multiplier_is_1_plus_quarter_per_level", func():
		var expected := [1.25, 1.5, 1.75, 2.0, 2.25]
		for level in range(1, 6):
			assert_eq(Dial.cast_level_multiplier(level), expected[level - 1], "level %d multiplier" % level)
	)

	run_case("amplify_cast_composes_impact_and_level_with_a_single_rounding", func():
		var movement := { "archetype": "impact", "tier": 1 }
		var result := Dial._amplify_cast(10, movement, 2, "blast")
		assert_eq(result["power"], GameState.round_epsilon(10.0 * 1.15 * 1.5), "Impact and level multiply, rounded once")
		assert_eq(result["turnPower"], GameState.round_epsilon(10.0 * 1.15), "turnPower carries Impact only")
	)

	run_case("amplify_cast_time_pearl_and_prophets_breath_add_level_turns_not_multiplier", func():
		for key in ["timePearl", "prophetsBreath"]:
			var result := Dial._amplify_cast(2, null, 4, key)
			assert_eq(result["power"], 2, "%s base power untouched by the level multiplier" % key)
			assert_eq(result["turnBonus"], 4, "%s adds one turn per Dial level" % key)
	)

	run_case("amplify_cast_black_hole_freeze_bonus_by_level_and_damage_uses_multiplier", func():
		var bonuses := [0, 0, 0, 1, 1, 2]
		for level in range(1, 6):
			var result := Dial._amplify_cast(8, null, level, "blackHole")
			assert_eq(result["turnBonus"], bonuses[level], "black hole freeze bonus at level %d" % level)
			assert_eq(result["turnPower"], 8, "base freeze power not multiplied")
			assert_eq(result["power"], GameState.round_epsilon(8.0 * (1.0 + 0.25 * level)), "black hole damage multiplied at level %d" % level)
	)

	run_case("amplify_cast_enhancement_powder_power_is_multiplied_before_thresholds", func():
		var result := Dial._amplify_cast(2, null, 1, "enhancementPowder")
		assert_eq(result["power"], GameState.round_epsilon(2.0 * 1.25), "powder power takes the multiplier")
		var result5 := Dial._amplify_cast(2, null, 5, "enhancementPowder")
		assert_true(result5["power"] >= 3, "power 2 at level 5 reaches the 3+ extra-turn threshold")
	)

	run_case("cast_complication_recharge_or_capacitor_seated_leaves_the_cast_unamplified", func():
		GameState.reset()
		var dial := _dial_no_movement()
		dial["maxCharge"] = 10
		dial["currentCharge"] = 5
		dial["movement"] = { "archetype": "capacitor", "tier": 5 }
		dial["loadedComplications"] = [{ "recipeKey": "blast", "tier": 4, "detent": 0 }]
		GameState.state["player"]["dial"] = dial

		var result := Dial.cast_complication(0)
		assert_eq(result["power"], GameState.round_epsilon(float(Crafting.effect_power("blast", 4)) * 1.25), "Capacitor's bonus is charge economy, not effect magnitude -- only the level multiplier applies")
		assert_eq(result["targets"], 1, "Capacitor never extends the target count")
	)

	# ── ticket 05: tier-5 Recharge Movement's in-combat regen ────────────

	run_case("combat_turn_tick_is_a_no_op_with_no_dial", func():
		GameState.reset()
		Dial.combat_turn_tick()
		assert_eq(GameState.state["player"]["dial"], null, "no dial means nothing to tick")
	)

	run_case("combat_turn_tick_is_a_no_op_with_no_movement_seated", func():
		GameState.reset()
		GameState.state["player"]["dial"] = _dial_no_movement()
		Dial.combat_turn_tick()
		assert_eq(GameState.state["player"]["dial"]["currentCharge"], 0, "no Movement seated means nothing to tick")
	)

	run_case("combat_turn_tick_is_a_no_op_for_a_below_tier_5_recharge_movement", func():
		GameState.reset()
		var dial := _dial_no_movement()
		dial["movement"] = { "archetype": "recharge", "tier": 4 }
		dial["maxCharge"] = 20
		dial["currentCharge"] = 0
		GameState.state["player"]["dial"] = dial

		for i in range(GameData.DIAL_RECHARGE_COMBAT_REGEN_TURNS * 2):
			Dial.combat_turn_tick()
		assert_eq(GameState.state["player"]["dial"]["currentCharge"], 0, "only a tier-5 Recharge Movement gets in-combat regen")
	)

	run_case("combat_turn_tick_is_a_no_op_for_a_tier_5_non_recharge_movement", func():
		GameState.reset()
		var dial := _dial_no_movement()
		dial["movement"] = { "archetype": "capacitor", "tier": 5 }
		dial["maxCharge"] = 20
		dial["currentCharge"] = 0
		GameState.state["player"]["dial"] = dial

		for i in range(GameData.DIAL_RECHARGE_COMBAT_REGEN_TURNS * 2):
			Dial.combat_turn_tick()
		assert_eq(GameState.state["player"]["dial"]["currentCharge"], 0, "in-combat regen is exclusive to the Recharge archetype")
	)

	run_case("combat_turn_tick_regenerates_charge_every_n_turns_for_a_tier_5_recharge_movement", func():
		GameState.reset()
		var dial := _dial_no_movement()
		dial["movement"] = { "archetype": "recharge", "tier": 5 }
		dial["maxCharge"] = 20
		dial["currentCharge"] = 0
		GameState.state["player"]["dial"] = dial

		var turns: int = GameData.DIAL_RECHARGE_COMBAT_REGEN_TURNS
		for i in range(turns - 1):
			Dial.combat_turn_tick()
		assert_eq(GameState.state["player"]["dial"]["currentCharge"], 0, "no regen tick until the full turn cadence has elapsed")

		Dial.combat_turn_tick()
		assert_eq(GameState.state["player"]["dial"]["currentCharge"], GameData.DIAL_RECHARGE_COMBAT_REGEN_AMOUNT, "a full cadence of turns should add exactly one regen tick's worth of charge")

		for i in range(turns - 1):
			Dial.combat_turn_tick()
		assert_eq(GameState.state["player"]["dial"]["currentCharge"], GameData.DIAL_RECHARGE_COMBAT_REGEN_AMOUNT, "the counter should have reset after firing, not fire again early")
	)

	run_case("combat_turn_tick_caps_at_maxCharge", func():
		GameState.reset()
		var dial := _dial_no_movement()
		dial["movement"] = { "archetype": "recharge", "tier": 5 }
		dial["maxCharge"] = GameData.DIAL_RECHARGE_COMBAT_REGEN_AMOUNT
		dial["currentCharge"] = GameData.DIAL_RECHARGE_COMBAT_REGEN_AMOUNT
		GameState.state["player"]["dial"] = dial

		for i in range(GameData.DIAL_RECHARGE_COMBAT_REGEN_TURNS):
			Dial.combat_turn_tick()
		assert_eq(GameState.state["player"]["dial"]["currentCharge"], GameData.DIAL_RECHARGE_COMBAT_REGEN_AMOUNT, "in-combat regen should cap at maxCharge, not overshoot")
	)

	# ── ticket 06: Dial XP and leveling ──────────────────────────────────

	run_case("cast_complication_awards_dial_xp_mirroring_the_old_device_activation_award", func():
		GameState.reset()
		var dial := _dial_no_movement()
		dial["maxCharge"] = 10
		dial["currentCharge"] = 5
		dial["loadedComplications"] = [{ "recipeKey": "blast", "tier": 4, "detent": 0 }]
		GameState.state["player"]["dial"] = dial

		Dial.cast_complication(0)
		assert_eq(GameState.state["player"]["dial"]["xp"], 10, "casting should award 10 Dial XP, mirroring the old device-activation XP award")
	)

	run_case("level_progress_at_level_1_projects_the_level_2_threshold_and_gains_from_data", func():
		GameState.reset()
		var dial := _dial_no_movement()
		var p := Dial.level_progress(dial)
		assert_eq(p["level"], 1, "level 1")
		assert_eq(p["xp"], 0, "no xp yet")
		assert_true(not p["isMax"], "level 1 is not max")
		assert_eq(p["levelXp"], GameData.DIAL_XP_LEVELS[1], "floor is xpLevels[1]")
		assert_eq(p["nextXp"], GameData.DIAL_XP_LEVELS[2], "next threshold is xpLevels[2]")
		assert_eq(p["xpPerCast"], Dial.cast_xp(), "xp per cast matches what a cast awards")
		var n: Dictionary = p["next"]
		assert_eq(n["capacity"], GameData.DIAL_CAPACITY_BY_LEVEL[2] - GameData.DIAL_CAPACITY_BY_LEVEL[1], "capacity delta from capacityByLevel")
		var slots: Array = GameData.DIAL_LENS["lensSlotsByLevel"]
		assert_eq(n["lensSlots"], int(slots[2]) - int(slots[1]), "lens slot delta from lensSlotsByLevel")
		assert_eq(n["castMult"], 1.0 + 2 * GameData.DIAL_CAST_MAGNITUDE_PER_LEVEL, "next cast multiplier")
		var bh: Array = GameData.DIAL_CAST_BLACK_HOLE_FREEZE_BONUS_BY_LEVEL
		assert_eq(n["blackHoleFreeze"], int(bh[2]) - int(bh[1]), "black hole delta")
	)

	run_case("level_progress_mid_level_reports_xp_and_the_next_levels_deltas", func():
		GameState.reset()
		var dial := _dial_no_movement()
		dial["level"] = 2
		dial["xp"] = 70
		var p := Dial.level_progress(dial)
		assert_eq(p["xp"], 70, "current xp")
		assert_eq(p["levelXp"], GameData.DIAL_XP_LEVELS[2], "floor is xpLevels[2]")
		assert_eq(p["nextXp"], GameData.DIAL_XP_LEVELS[3], "next threshold is xpLevels[3]")
		var bh: Array = GameData.DIAL_CAST_BLACK_HOLE_FREEZE_BONUS_BY_LEVEL
		assert_eq(p["next"]["blackHoleFreeze"], int(bh[3]) - int(bh[2]), "black hole delta into level 3")
		assert_eq(p["next"]["castMultDelta"], GameData.DIAL_CAST_MAGNITUDE_PER_LEVEL, "one level's cast multiplier step")
	)

	run_case("level_progress_at_max_level_has_no_next_threshold_or_gains", func():
		GameState.reset()
		var dial := _dial_no_movement()
		var max_level: int = GameData.DIAL_XP_LEVELS.size() - 1
		dial["level"] = max_level
		dial["xp"] = int(GameData.DIAL_XP_LEVELS[max_level]) + 40
		var p := Dial.level_progress(dial)
		assert_true(p["isMax"], "max level")
		assert_eq(p["maxLevel"], max_level, "max level from xpLevels")
		assert_eq(p["nextXp"], -1, "no next threshold")
		assert_true(p["next"].is_empty(), "no next-level gains")
	)

	run_case("level_progress_on_a_contact_dial_uses_the_flat_cast_xp", func():
		GameState.reset()
		var dial := _dial_no_movement()
		var p := Dial.level_progress(dial, "james")
		assert_eq(p["xpPerCast"], GameData.DIAL_CAST_XP, "contact Dials take flat castXp, no Soul multiplier")
	)

	run_case("dial_level_2_at_50_xp_updates_capacityMax_and_maxCharge_from_the_level_2_lookup", func():
		GameState.reset()
		var dial := _dial_no_movement()
		dial["movement"] = { "archetype": "recharge", "tier": 1 }
		var m: Dictionary = GameData.DIAL_MOVEMENTS["recharge"]
		dial["capacityMax"] = GameData.DIAL_CAPACITY_BY_LEVEL[1]
		dial["maxCharge"] = int(GameData.DIAL_BASE_MAX_CHARGE - m["downside"][1])
		dial["rechargeRate"] = GameData.DIAL_BASE_RECHARGE_RATE + m["bonus"][1]
		dial["loadedComplications"] = [{ "recipeKey": "blast", "tier": 1, "detent": 0 }]
		GameState.state["player"]["dial"] = dial

		for i in range(5):
			dial["currentCharge"] = 1
			Dial.cast_complication(0)

		assert_eq(dial["xp"], 50, "5 casts * 10 xp = 50")
		assert_eq(dial["level"], 2, "50 xp crosses DIAL_XP_LEVELS[2]")
		assert_eq(dial["capacityMax"], GameData.DIAL_CAPACITY_BY_LEVEL[2], "capacityMax should update to the level-2 lookup value")
		var expected_max: int = int(GameData.DIAL_BASE_MAX_CHARGE - m["downside"][1] + GameData.DIAL_MAX_CHARGE_BONUS_BY_LEVEL[2])
		assert_eq(dial["maxCharge"], expected_max, "maxCharge should be re-derived from the seated Movement's stats plus the level-2 bonus")
		var found := false
		for n in GameState.state["notifications"]:
			if n["text"].contains("levelled up"):
				found = true
		assert_true(found, "levelling up should push a notification, mirroring Devices.activate()")
	)

	run_case("leveling_up_never_changes_the_seated_movement_or_its_attunement", func():
		GameState.reset()
		var dial := _dial_no_movement()
		var seated := { "archetype": "impact", "tier": 2 }
		dial["movement"] = seated
		dial["capacityMax"] = GameData.DIAL_CAPACITY_BY_LEVEL[1]
		var m: Dictionary = GameData.DIAL_MOVEMENTS["impact"]
		dial["maxCharge"] = int(GameData.DIAL_BASE_MAX_CHARGE - m["downside"][2])
		dial["rechargeRate"] = GameData.DIAL_BASE_RECHARGE_RATE
		dial["loadedComplications"] = [{ "recipeKey": "blast", "tier": 1, "detent": 0 }]
		GameState.state["player"]["dial"] = dial

		for i in range(5):
			dial["currentCharge"] = 1
			Dial.cast_complication(0)

		assert_eq(dial["level"], 2, "should have levelled up once within 5 casts")
		assert_eq(dial["movement"], { "archetype": "impact", "tier": 2 }, "levelling up must never change which Movement is seated or its attunement")
	)

	run_case("dial_xp_ladder_grows_maxCharge_and_capacityMax_on_the_primary_curve_and_rechargeRate_on_a_sparser_curve", func():
		GameState.reset()
		GameState.state["player"]["dial"] = _dial_no_movement()
		GameState.state["player"]["movementInventory"] = [{ "archetype": "recharge", "tier": 1 }]
		Dial.seat_movement(0)
		GameState.state["player"]["dial"]["capacityMax"] = GameData.DIAL_CAPACITY_BY_LEVEL[1]
		Crafting.inventory_add("blast", 1, 1)
		Dial.load_complication("blast", 1)

		var dial: Dictionary = GameState.state["player"]["dial"]
		var seated_movement_before: Dictionary = dial["movement"].duplicate()
		var levels_seen: Array = [dial["level"]]
		var max_charge_by_level: Array = [dial["maxCharge"]]
		var recharge_rate_by_level: Array = [dial["rechargeRate"]]
		var capacity_by_level: Array = [dial["capacityMax"]]

		var casts := 0
		while dial["level"] < 5 and casts < 500:
			dial["currentCharge"] = 1
			Dial.cast_complication(0)
			casts += 1
			if dial["level"] != levels_seen[levels_seen.size() - 1]:
				levels_seen.append(dial["level"])
				max_charge_by_level.append(dial["maxCharge"])
				recharge_rate_by_level.append(dial["rechargeRate"])
				capacity_by_level.append(dial["capacityMax"])

		assert_eq(dial["level"], 5, "should reach level 5 within 500 casts at 10 xp/cast")
		assert_eq(dial["movement"], seated_movement_before, "levelling up must never change which Movement is seated or its attunement")

		for i in range(1, capacity_by_level.size()):
			assert_true(capacity_by_level[i] >= capacity_by_level[i - 1], "capacityMax should never shrink on a level-up")
		assert_true(capacity_by_level[capacity_by_level.size() - 1] > capacity_by_level[0], "capacityMax should have grown by level 5")

		for i in range(1, max_charge_by_level.size()):
			assert_true(max_charge_by_level[i] >= max_charge_by_level[i - 1], "maxCharge should never shrink on a level-up")
		assert_true(max_charge_by_level[max_charge_by_level.size() - 1] > max_charge_by_level[0], "maxCharge should have grown by level 5")

		var recharge_increase_count := 0
		for i in range(1, recharge_rate_by_level.size()):
			if recharge_rate_by_level[i] > recharge_rate_by_level[i - 1]:
				recharge_increase_count += 1
		var max_charge_increase_count := 0
		for i in range(1, max_charge_by_level.size()):
			if max_charge_by_level[i] > max_charge_by_level[i - 1]:
				max_charge_increase_count += 1
		assert_true(recharge_increase_count < max_charge_increase_count, "rechargeRate should grow on a visibly sparser curve than maxCharge")
	)

	run_case("leveling_up_with_no_movement_seated_still_grows_capacityMax_but_stays_inert_on_charge", func():
		GameState.reset()
		var dial := _dial_no_movement()
		dial["capacityMax"] = GameData.DIAL_CAPACITY_BY_LEVEL[1]
		assert_eq(dial["movement"], null, "fixture starts with no Movement seated")
		dial["loadedComplications"] = [{ "recipeKey": "blast", "tier": 1, "detent": 0 }]
		GameState.state["player"]["dial"] = dial

		for i in range(5):
			dial["currentCharge"] = 1
			Dial.cast_complication(0)

		assert_eq(dial["level"], 2, "should have levelled up once within 5 casts")
		assert_eq(dial["capacityMax"], GameData.DIAL_CAPACITY_BY_LEVEL[2], "capacityMax should grow from the level lookup even with no Movement seated")
		assert_eq(dial["maxCharge"], 0, "an unseated Dial stays inert on the charge side regardless of level")
		assert_eq(dial["rechargeRate"], 0, "an unseated Dial stays inert on the charge side regardless of level")
	)
