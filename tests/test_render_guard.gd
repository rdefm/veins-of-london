extends "res://tests/test_base.gd"


func run() -> void:
	run_case("phone_active_app_survives_unrelated_change", func():
		GameState.reset()
		PhoneNav.open_app("settings")
		var phone := PhoneScreen.new()
		phone._ready()
		var first: Node = phone._content.get_child(0)
		EventBus.state_changed.emit()
		assert_true(phone._content.get_child(0) == first, "no state change: view kept")
		GameState.state["player"]["cash"] += 1
		EventBus.state_changed.emit()
		assert_true(phone._content.get_child(0) == first, "change outside the app's slice: view kept")
		GameState.state["meta"]["reducedMotion"] = not GameState.state["meta"].get("reducedMotion", false)
		EventBus.state_changed.emit()
		assert_true(not is_instance_valid(first) or first.is_queued_for_deletion(), "change in slice: view rebuilt")
		phone.free()
	)

	run_case("phone_default_app_rebuilds_on_any_change", func():
		GameState.reset()
		PhoneNav.open_app("dialer")
		var phone := PhoneScreen.new()
		phone._ready()
		var first: Node = phone._content.get_child(0)
		GameState.state["player"]["cash"] += 1
		EventBus.state_changed.emit()
		assert_true(first.is_queued_for_deletion(), "app without a slice rebuilds")
		phone.free()
	)

	run_case("phone_nav_change_rebuilds", func():
		GameState.reset()
		PhoneNav.open_app("settings")
		var phone := PhoneScreen.new()
		phone._ready()
		var first: Node = phone._content.get_child(0)
		PhoneNav.go_home()
		EventBus.state_changed.emit()
		assert_true(first.is_queued_for_deletion(), "navigating rebuilds")
		phone.free()
	)
