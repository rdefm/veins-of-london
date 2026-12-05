extends "res://tests/test_base.gd"

# The real Main tree, real touch input: tapping the top bar's Bag mid-event,
# using an item and closing the drawer leaves the player on the same event
# card in the same time block.

const MainScript := preload("res://scenes/Main.gd")
const NodeQuery := preload("res://tests/support/node_query.gd")


func run() -> void:
	await run_case("bag_tap_use_close_mid_raid_keeps_card_and_block", func():
		GameState.reset()
		GameState.state["currentScreen"] = "map"
		var main := MainScript.new()
		main.theme = Theme.new()  # the scene file supplies the theme; a bare script instance has none
		_tree().root.add_child(main)
		Events.start_event(Raiding.RAID_EVENT_ID, { "site_id": "", "ally_ids": [], "securityProfile": {}, "raidOre": "" })
		Events.advance()
		EventBus.flush_now()
		await _tree().process_frame
		var key_before := Events.current_card_key()
		var world: Dictionary = GameState.state["world"]
		var blocks_before: Array = world["timeBlocksDone"].duplicate()
		var day_before: Variant = world.get("day")
		var event_before: Dictionary = GameState.state["event"].duplicate(true)
		assert_eq(GameState.state["currentScreen"], "event", "on the event screen")
		assert_true(key_before != "" and key_before != Events.live_cards()[0].get("key", ""), "mid-event card")

		Crafting.inventory_add("healingBurst", 1, 1)
		_tap(main, main.top_bar._bag_button)
		EventBus.flush_now()
		assert_true(GameState.state["bagDrawerOpen"], "Bag tap opens the drawer")
		assert_eq(GameState.state["currentScreen"], "event", "Bag tap stays on the event")

		var use := _button_with_text(main.bag_drawer, "Use")
		assert_true(use != null, "held item is usable")
		use.pressed.emit()
		EventBus.flush_now()
		assert_eq(Stash.player_item_qty("healingBurst"), 0, "item used")
		assert_true(not GameState.state["bagDrawerOpen"], "using an item closes the drawer")

		_tap(main, main.top_bar._bag_button)
		EventBus.flush_now()
		assert_true(GameState.state["bagDrawerOpen"], "Bag reopens")
		var close := _button_with_text(main.bag_drawer, "Close")
		assert_true(close != null, "drawer has a Close button")
		if close == null:
			main.free()
			return
		_tap(main, close)
		EventBus.flush_now()
		await _tree().process_frame
		assert_true(not GameState.state["bagDrawerOpen"], "drawer closed")
		assert_eq(GameState.state["currentScreen"], "event", "back on the event screen")
		assert_true(GameState.state["event"] != null, "event still live")
		assert_eq(Events.current_card_key(), key_before, "same card")
		assert_eq(GameState.state["event"], event_before, "same event state")
		assert_eq(world["timeBlocksDone"], blocks_before, "no block spent")
		assert_eq(world.get("day"), day_before, "same day")
		main.free()
	)


func _tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree


# One physical tap: the real touch plus its emulated-mouse twin, press then release.
func _tap(main: Node, target: Control) -> void:
	var at: Vector2 = target.get_global_rect().get_center()
	var vp := main.get_viewport()
	for pressed in [true, false]:
		var touch := InputEventScreenTouch.new()
		touch.position = at
		touch.pressed = pressed
		vp.push_input(touch, true)
		var mouse := InputEventMouseButton.new()
		mouse.device = InputEvent.DEVICE_ID_EMULATION
		mouse.button_index = MOUSE_BUTTON_LEFT
		mouse.position = at
		mouse.pressed = pressed
		vp.push_input(mouse, true)


func _button_with_text(root: Node, text: String) -> Button:
	for b in root.find_children("", "Button", true, false):
		if b.is_queued_for_deletion():
			continue
		var label: String = (b as Button).text if b.get_child_count() == 0 else NodeQuery.effective_text(b.get_child(0) as Control)
		if label == text:
			return b
	return null
