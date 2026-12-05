extends "res://tests/test_base.gd"

const NodeQuery := preload("res://tests/support/node_query.gd")

# Ticket 12: tapping outside the Bag drawer (_dim's gui_input) must close it,
# same as its own Close button — which is a bare Bag.close() with no other
# side effect (unlike sell_menu/james_job_offer in ModalLayer).
#
# BagDrawer.new() is safe to call _ready() on directly without adding it to
# a live scene tree, same reasoning tests/test_map_controls.gd already
# relies on for MapControls.
#
# 05-bag-drawer-promotion: management-mode gating and the ported
# equip/unequip weapon actions, queried via tests/support/node_query.gd.
#
# hq-diorama ticket 09: the Dial-lifecycle half of this file (seat/unseat
# Movement, wind, load/unload Complications, and their own _fresh_dial()
# fixture) is deleted -- that management moved entirely to
# tests/test_hq_dial.gd, covering the new scenes/screens/hq_dial.gd screen.
# This file keeps only the read-only Dial-summary assertions (still rendered
# by _build_dial_summary_label(), untouched by that ticket).


# Mirrors tests/test_events.gd's _install_choice_event: installs a synthetic
# event whose current card carries itemHooks, on a duplicated GameData.EVENTS
# so the real roster is untouched. Caller restores with the returned dict.
func _install_item_hook_event() -> Dictionary:
	var original_events: Dictionary = GameData.EVENTS
	GameData.EVENTS = GameData.EVENTS.duplicate()
	GameData.EVENTS["test_item_hook_event"] = {
		"id": "test_item_hook_event",
		"cards": [
			{ "type": "narration", "label": null, "speaker": null, "text": "Setup", "itemHooks": ["blast"] },
		],
	}
	GameState.state["event"] = { "eventId": "test_item_hook_event", "cardIndex": 0, "snapshots": [], "choiceResults": {}, "context": {} }
	return original_events


func _latest_button_containing(root: Node, text: String) -> Button:
	var latest: Button = null
	for b in root.find_children("", "Button", true, false):
		if not b.is_queued_for_deletion() and b.get_child_count() > 0 and NodeQuery.effective_text(b.get_child(0)).contains(text):
			latest = b
	return latest


func _button_effective_texts(root: Node) -> Array[String]:
	var texts: Array[String] = []
	for b in root.find_children("", "Button", true, false):
		var btn := b as Button
		texts.append(btn.text if btn.get_child_count() == 0 else NodeQuery.effective_text(btn.get_child(0) as Control))
	return texts


# Label texts outside any Button (headings, ore/consumable/summary rows).
func _non_button_texts(root: Node) -> String:
	var texts: Array[String] = []
	for l in root.find_children("", "Label", true, false):
		var inside_button := false
		var node: Node = l.get_parent()
		while node != null and node != root:
			if node is Button:
				inside_button = true
				break
			node = node.get_parent()
		if not inside_button:
			texts.append((l as Label).text)
	return "\n".join(texts)


func run() -> void:
	await run_case("tap_outside_the_open_bag_drawer_closes_it", func():
		GameState.reset()
		Bag.open()

		var drawer := BagDrawer.new()
		drawer._ready()

		var tap := InputEventScreenTouch.new()
		tap.pressed = true
		drawer._on_dim_gui_input(tap)
		assert_eq(GameState.state["bagDrawerOpen"], true, "touch close is deferred so the emulated twin can't fall through")
		await (Engine.get_main_loop() as SceneTree).process_frame

		assert_eq(GameState.state["bagDrawerOpen"], false, "outside tap closes the drawer")

		drawer.free()
	)

	run_case("emulated_mouse_twin_of_a_touch_neither_closes_nor_passes_through", func():
		GameState.reset()
		Bag.open()
		var drawer := BagDrawer.new()
		drawer._ready()

		var twin := InputEventMouseButton.new()
		twin.pressed = true
		twin.device = InputEvent.DEVICE_ID_EMULATION
		drawer._on_dim_gui_input(twin)
		assert_eq(GameState.state["bagDrawerOpen"], true, "emulated mouse press is ignored by the dim")

		var click := InputEventMouseButton.new()
		click.pressed = true
		drawer._on_dim_gui_input(click)
		assert_eq(GameState.state["bagDrawerOpen"], false, "real mouse press closes immediately")

		drawer.free()
	)

	run_case("non_press_input_on_the_dim_does_not_close_the_drawer", func():
		GameState.reset()
		Bag.open()

		var drawer := BagDrawer.new()
		drawer._ready()

		var release := InputEventScreenTouch.new()
		release.pressed = false
		drawer._on_dim_gui_input(release)

		assert_eq(GameState.state["bagDrawerOpen"], true, "a release event doesn't dismiss the drawer")

		drawer.free()
	)

	run_case("management_controls_present_and_drawer_taller_outside_combat_and_events", func():
		GameState.reset()
		Bag.open()

		var drawer := BagDrawer.new()
		drawer._ready()

		assert_true(NodeQuery.find_button_by_effective_text(drawer, "Equip") == null, "no weapon controls exist")
		assert_eq(drawer._card.offset_top, -BagDrawer.MANAGEMENT_DRAWER_HEIGHT, "drawer grows to the management height")

		drawer.free()
	)

	run_case("management_controls_hidden_and_drawer_shorter_during_combat", func():
		GameState.reset()
		Bag.open()
		GameState.state["combat"]["active"] = true

		var drawer := BagDrawer.new()
		drawer._ready()

		assert_eq(drawer._card.offset_top, -BagDrawer.DRAWER_HEIGHT, "drawer stays the short read-only height")

		drawer.free()
	)

	run_case("combat_drawer_is_read_only_stock_with_no_use_buttons", func():
		GameState.reset()
		Bag.open()
		GameState.state["combat"]["active"] = true
		GameState.state["combat"]["snapshots"] = [{}]
		var player: Dictionary = GameState.state["player"]
		player["inventory"]["timePearl"] = { "1": 1 }
		player["inventory"]["rewind"] = { "1": 1 }
		player["inventory"]["healingBurst"] = { "1": 1 }

		var drawer := BagDrawer.new()
		drawer._ready()

		var labels := _non_button_texts(drawer)
		assert_true(labels.contains("Time Pearl"), "combat drawer still lists stock")
		var buttons := _button_effective_texts(drawer)
		assert_true(not buttons.has("Use"), "no combat use buttons: %s" % [buttons])
		assert_true(buttons.has("?"), "combat keeps the ? button")
		assert_true(Loadout.equip(0, "timePearl", 1)["ok"] == false, "no loadout change mid-fight")
		assert_eq(Loadout.slot(0), null)

		drawer.free()
	)


	run_case("item_hook_event_drawer_keeps_the_full_read_only_view", func():
		GameState.reset()
		Bag.open()
		var original_events := _install_item_hook_event()

		var drawer := BagDrawer.new()
		drawer._ready()

		var labels := NodeQuery.label_texts_with_symbols(drawer)
		assert_true("\n".join(labels).contains("Time Orichalchum: 0"), "raw ore row outside combat")
		assert_true(labels.has("Equipped"), "Equipped heading")
		assert_true(labels.has("Equipped"), "read-only equipped summary outside combat")
		assert_true(labels.has("Dial: none"), "read-only Dial summary outside combat")

		drawer.free()
		GameData.EVENTS = original_events
		GameState.state["event"] = null
	)

	run_case("management_controls_hidden_during_an_item_hook_event_card", func():
		GameState.reset()
		Bag.open()
		var original_events := _install_item_hook_event()

		var drawer := BagDrawer.new()
		drawer._ready()

		assert_eq(drawer._card.offset_top, -BagDrawer.DRAWER_HEIGHT, "drawer stays the short read-only height")

		drawer.free()
		GameData.EVENTS = original_events
		GameState.state["event"] = null
	)

	# hq-diorama ticket 09: the drawer's Seat/Unseat/Load/Unload Dial cases
	# used to live here -- moved (not deleted) to tests/test_hq_dial.gd, since
	# that management now lives entirely on the full-bleed hq_dial.gd screen.

	run_case("healing_salve_and_healing_burst_get_use_buttons_outside_combat_and_events", func():
		GameState.reset()
		Bag.open()
		var player: Dictionary = GameState.state["player"]
		player["inventory"]["healingSalve"] = { "1": 1 }
		player["inventory"]["healingBurst"] = { "1": 1 }

		var drawer := BagDrawer.new()
		drawer._ready()

		assert_true(NodeQuery.find_button_by_effective_text(drawer, "Use") != null, "healingSalve should get a Use button outside combat/events")
		assert_true(NodeQuery.find_button_by_effective_text(drawer, "Use") != null, "healingBurst should get a Use button outside combat/events")

		drawer.free()
	)

	run_case("healing_salve_and_healing_burst_use_buttons_hidden_during_combat", func():
		GameState.reset()
		Bag.open()
		GameState.state["combat"]["active"] = true
		var player: Dictionary = GameState.state["player"]
		player["inventory"]["healingSalve"] = { "1": 1 }
		player["inventory"]["healingBurst"] = { "1": 1 }

		var drawer := BagDrawer.new()
		drawer._ready()

		assert_true(NodeQuery.find_button_by_effective_text(drawer, "Use") == null, "no out-of-combat healingSalve Use button during combat")

		drawer.free()
	)

	run_case("healing_salve_and_healing_burst_use_buttons_hidden_during_an_item_hook_event_card", func():
		GameState.reset()
		Bag.open()
		var player: Dictionary = GameState.state["player"]
		player["inventory"]["healingSalve"] = { "1": 1 }
		var original_events := _install_item_hook_event()

		var drawer := BagDrawer.new()
		drawer._ready()

		assert_true(NodeQuery.find_button_by_effective_text(drawer, "Use") == null, "no out-of-combat healingSalve Use button while the current event card carries itemHooks")

		drawer.free()
		GameData.EVENTS = original_events
		GameState.state["event"] = null
	)

	run_case("healing_salve_use_button_calls_through_to_consumables_system", func():
		GameState.reset()
		Bag.open()
		var player: Dictionary = GameState.state["player"]
		player["inventory"]["healingSalve"] = { "1": 1 }
		player["craftingSkill"] = 3

		var drawer := BagDrawer.new()
		drawer._ready()

		Rng.set_seed(1)
		var button := NodeQuery.find_button_by_effective_text(drawer, "Use")
		button.pressed.emit()

		assert_eq(Crafting.inventory_qty("healingSalve"), 0, "pressing Use should consume the item via Consumables.use_healing_salve()")
		assert_eq(GameState.state["player"]["healingSalveDaysLeft"], 2, "use_healing_salve() should start the 2-day HoT")
		assert_eq(GameState.state["bagDrawerOpen"], false, "using an item from the drawer should close it, same as combat's Use buttons")

		drawer.free()
	)

	run_case("active_healing_salve_hot_status_stays_visible_outside_combat_after_the_last_salve_is_used", func():
		GameState.reset()
		Bag.open()
		var player: Dictionary = GameState.state["player"]
		player["inventory"]["healingSalve"] = { "1": 0 }
		player["healingSalveDaysLeft"] = 1
		player["healingSalveDailyAmount"] = 5

		var drawer := BagDrawer.new()
		drawer._ready()

		var joined := "\n".join(NodeQuery.label_texts_with_symbols(drawer))
		assert_true(joined.contains("Healing Salve active"), "an active HoT should stay visible even once stock (qty 0) stops offering a Use button")
		assert_true(NodeQuery.find_button_by_effective_text(drawer, "Use") == null, "no Use button once stock is 0")

		drawer.free()
	)

	run_case("loaded_complications_show_effect_text_use_and_combat_only_flag", func():
		GameState.reset()
		var dial: Dictionary = Dial.new_dial()
		dial["capacityMax"] = 2
		dial["currentCharge"] = 1
		dial["loadedComplications"] = [{ "recipeKey": "healingBurst", "tier": 1, "detent": 0 }, { "recipeKey": "blast", "tier": 1, "detent": 1 }]
		GameState.state["player"]["dial"] = dial
		Bag.open()
		var drawer := BagDrawer.new()
		drawer._ready()
		var labels: String = _non_button_texts(drawer)
		assert_true(labels.contains(GameData.RECIPES["healingBurst"]["effectText"]), "heal how-it-works line")
		assert_true(labels.contains(GameData.RECIPES["blast"]["effectText"]), "blast how-it-works line")
		assert_true(labels.contains("Combat only"), "blast flagged")
		var cast: Button = NodeQuery.find_button_by_effective_text(drawer, "Use")
		assert_true(cast != null and cast.accessibility_name == "Cast Healing Burst", "heal Use button")
		GameState.state["player"]["hp"] = 1
		cast.pressed.emit()
		assert_eq(dial["currentCharge"], 0, "Use casts through the Dial")
		assert_true(GameState.state["player"]["hp"] > 1, "healed")
		drawer.free()
	)

	# hq-diorama ticket 09: "movement_crafted_at_hq_appears_in_the_bag_drawer_
	# seat_view" (the drawer's Seat button for a freshly-crafted Movement)
	# also moved to tests/test_hq_dial.gd, same reasoning as above.

