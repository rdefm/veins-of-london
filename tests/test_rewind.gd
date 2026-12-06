extends "res://tests/test_base.gd"

const TEST_SLOT := 88
const Fixtures := preload("res://tests/support/fixtures.gd")

# systems/rewind.gd: the time-block Rewind (.scratch/lab-port/spec.md
# § Rewind) and Rewind payment.


func _player() -> Dictionary:
	return GameState.state["player"]


func _fresh_block() -> Dictionary:
	GameState.reset()
	TimeSystem.advance_time_block()
	return _player()


func run() -> void:
	run_case("deep_copy_equals_and_shares_nothing", func():
		GameState.reset()
		var copy: Dictionary = GameState.deep_copy(GameState.state)
		assert_true(copy == GameState.state, "equal")
		assert_true(not is_same(copy, GameState.state), "new root")
		copy["player"]["cash"] = int(copy["player"]["cash"]) + 999
		copy["market"]["__probe"] = [1, {"a": 1}]
		assert_true(copy != GameState.state, "mutation diverges")
		assert_true(not GameState.state["market"].has("__probe"), "original untouched")
		assert_eq(GameState.deep_copy(5), 5, "primitive as-is")
	)

	run_case("snapshot_state_omits_block_start_and_event_stack", func():
		_fresh_block()
		GameState.state["event"] = { "id": "x", "snapshots": [{ "old": 1 }] }
		var snap: Dictionary = GameState.snapshot_state()
		assert_eq(snap["blockStart"], null, "no blockStart")
		assert_eq(snap["event"]["snapshots"], [], "no nested stack")
		assert_eq(snap["event"]["id"], "x", "rest of event kept")
		assert_true(Rewind.has_block_start(), "live blockStart untouched")
		assert_eq(GameState.state["event"]["snapshots"].size(), 1, "live stack untouched")
		assert_eq(GameState.snapshot_state(true)["event"]["snapshots"].size(), 1, "kept for saves")
	)

	run_case("event_card_pushes_one_whole_state_copy", func():
		_fresh_block()
		GameState.state["event"] = { "id": "x", "snapshots": [] }
		Events._snapshot_before_mutation()
		Events._snapshot_before_mutation()
		var stack: Array = GameState.state["event"]["snapshots"]
		assert_eq(stack.size(), 2, "one frame per card")
		assert_eq(stack[1]["blockStart"], null, "no blockStart in frame")
		assert_eq(stack[1]["event"]["snapshots"], [], "frame holds no stack")
	)

	run_case("a_block_opening_takes_the_rewind_point", func():
		GameState.reset()
		assert_true(not Rewind.has_block_start(), "none before the clock moves")
		Crafting.inventory_add("rewind", 1, 1)
		assert_true(not Rewind.rewind_to_block_start()["ok"], "refused with no point")
		TimeSystem.advance_time_block()
		assert_true(Rewind.has_block_start(), "taken as the block opens")
		assert_eq(GameState.state["blockStart"]["blockStart"], null, "the copy holds no copy")
	)

	run_case("block_rewind_refused_without_a_rewind", func():
		var player := _fresh_block()
		player["cash"] = int(player["cash"]) + 500
		assert_true(not Rewind.rewind_to_block_start()["ok"], "refused")
		assert_eq(Rewind.rewind_to_block_start("dial")["ok"], false, "no Dial either")
	)

	run_case("block_rewind_restores_the_world_but_keeps_xp", func():
		GameState.reset()
		Crafting.inventory_add("rewind", 1, 2)
		TimeSystem.advance_time_block()
		var player := _player()
		var cash := int(player["cash"])
		var block := int(GameState.state["world"]["timeBlock"])
		player["cash"] = cash + 500
		Crafting.inventory_add("timePearl", 3, 2)
		Crafting.award_crafting_xp(40)
		var xp := int(player["craftingXP"])
		Lab.grant_recipe("timePearl")
		assert_true(Rewind.rewind_to_block_start()["ok"], "rewound")
		player = _player()
		assert_eq(int(player["cash"]), cash, "cash back")
		assert_eq(Crafting.inventory_qty("timePearl"), 0, "items made this block gone")
		assert_eq(int(player["craftingXP"]), xp, "XP kept")
		assert_true(Lab.is_known("timePearl"), "Lab knowledge kept")
		assert_eq(int(GameState.state["world"]["timeBlock"]), block, "clock at the block start")
		assert_eq(Crafting.inventory_qty("rewind"), 1, "one Rewind spent")
		assert_true(Rewind.has_block_start(), "can rewind to the same block again")
	)

	run_case("block_rewind_pulls_an_open_threads_reveal_point_inside_the_restored_thread", func():
		GameState.reset()
		Crafting.inventory_add("rewind", 1, 2)
		Messages.append("des", "them", "Old.")
		Messages.mark_read("des")
		TimeSystem.advance_time_block()
		PhoneNav.select_conversation("des")
		Messages.append("des", "player", "Reply.")
		Messages.append("des", "them", "Answer.")
		PhoneNav.mark_thread_seen("des")
		assert_true(Rewind.rewind_to_block_start()["ok"], "rewound")
		assert_eq(GameState.state["phoneNav"]["selectedContactId"], "des", "sanity: the thread stays open")
		assert_eq(GameState.state["phoneNav"]["revealFromIndex"], 1, "the reveal point sits at the restored thread's end")
		Messages.append("des", "them", "After.")
		assert_eq(PhoneNav.reveal_from("des"), 1, "a message arriving after the rewind is revealed")
	)

	run_case("block_rewind_restores_the_muscle_roster_exactly", func():
		GameState.reset()
		Crafting.inventory_add("rewind", 1, 2)
		Rng.set_seed(5)
		var hired := Muscle.create_guard(2)
		GameState.state["muscle"]["guards"].append(hired)
		TimeSystem.advance_time_block()
		var before: Dictionary = GameState.deep_copy(GameState.state["muscle"])
		GameState.state["muscle"]["guards"].append(Muscle.create_guard(3))
		GameState.state["muscle"]["guards"][0]["xp"] = 99
		assert_true(Rewind.rewind_to_block_start()["ok"], "rewound")
		assert_eq(GameState.state["muscle"], before, "roster back exactly")
	)

	run_case("block_rewind_restores_tiered_market_stock_as_ints", func():
		GameState.reset()
		Crafting.inventory_add("rewind", 1, 2)
		TimeSystem.advance_time_block()
		var at_start: Dictionary = GameState.deep_copy(GameState.state["market"])
		Market.record_supply("consumable", "timePearl", 25, "player", 4)
		Market.record_supply("consumable", "timePearl", 5, "player", 2)
		Market.daily_reprice()
		assert_true(GameState.state["market"] != at_start, "market moved after the block opened")
		assert_true(Rewind.rewind_to_block_start()["ok"], "rewound")
		var market: Dictionary = GameState.state["market"]
		assert_eq(market, at_start, "market equals its block-start copy")
		var pearl: Dictionary = market["goods"]["consumable"]["timePearl"]
		for tier in pearl["tiers"]:
			assert_eq(typeof(pearl["tiers"][tier]), TYPE_INT, "tier %s stock is an int" % tier)
		assert_eq(typeof(pearl["price"]), TYPE_INT, "price is an int")
		for tier in market["supplyTiers"].get("timePearl", {}):
			assert_eq(typeof(market["supplyTiers"]["timePearl"][tier]), TYPE_INT, "tier %s tally is an int" % tier)
	)

	run_case("block_rewind_neither_loses_nor_doubles_equipped_units", func():
		GameState.reset()
		Crafting.inventory_add("rewind", 1, 1)
		Crafting.inventory_add("blast", 2, 1)
		Crafting.inventory_add("shield", 1, 1)
		Loadout.equip(1, "shield", 1)
		TimeSystem.advance_time_block()
		Loadout.equip(0, "blast", 2)
		Loadout.unequip(1)
		assert_true(Rewind.rewind_to_block_start()["ok"], "rewound")
		var slots: Array = _player()["loadout"]["slots"]
		assert_eq(slots[0]["recipe"], "blast", "loadout kept")
		assert_eq(slots[1], null, "unequip kept")
		assert_eq(Crafting.inventory_qty("blast"), 0, "equipped blast not doubled")
		assert_eq(Crafting.inventory_qty("shield"), 1, "unequipped shield not lost")
	)

	run_case("block_rewind_pays_with_the_kept_dial", func():
		var player := _fresh_block()
		player["dial"] = Fixtures.dial_with_loaded("rewind", 1, 5)
		assert_true(Rewind.rewind_to_block_start("dial")["ok"], "rewound")
		assert_eq(int(_player()["dial"]["currentCharge"]), 4, "charge spent on the live Dial")
	)

	run_case("block_rewind_refused_mid_event_or_fight", func():
		_fresh_block()
		Crafting.inventory_add("rewind", 1, 1)
		GameState.state["event"] = { "snapshots": [] }
		assert_true(not Rewind.rewind_to_block_start()["ok"], "mid-event")
		GameState.state["event"] = null
		GameState.state["combat"]["active"] = true
		assert_true(not Rewind.rewind_to_block_start()["ok"], "mid-fight")
		assert_eq(Crafting.inventory_qty("rewind"), 1, "nothing spent")
	)

	run_case("a_block_opened_mid_event_has_no_point", func():
		_fresh_block()
		GameState.state["event"] = { "snapshots": [] }
		TimeSystem.advance_time_block()
		assert_true(not Rewind.has_block_start(), "no point taken mid-event")
	)

	run_case("block_start_is_never_saved", func():
		_fresh_block()
		assert_true(SaveManager.save_to_slot(TEST_SLOT)["ok"], "saved")
		assert_true(Rewind.has_block_start(), "live point untouched by saving")
		GameState.reset()
		assert_true(SaveManager.load_from_slot(TEST_SLOT)["ok"], "loaded")
		SaveManager.delete_slot(TEST_SLOT)
		assert_true(not Rewind.has_block_start(), "no point after a load")
		assert_true(not SaveManager.export_string().contains("\"blockStart\":{"), "export leaves it out")
	)
