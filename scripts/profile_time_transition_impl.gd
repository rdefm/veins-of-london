extends RefCounted

# Body of scripts/profile_time_transition.gd (see there for usage).

const Overlay := preload("res://scenes/components/time_transition.gd")
const FRAME_SECONDS := 1.0 / 60.0


func run(tree: SceneTree) -> void:
	var main: Node = load("res://scenes/Main.tscn").instantiate()
	tree.root.add_child(main)
	for i in 30:
		await tree.process_frame
	GameState.state["currentScreen"] = "hq"
	GameState.state["modal"] = null
	GameState.state["event"] = null
	EventBus.state_changed.emit()
	var overlay: Control = null
	for child in main.get_children():
		if child.get_script() == Overlay:
			overlay = child
	for label in ["ordinary", "overnight"]:
		if label == "overnight":
			GameState.state["world"]["timeBlock"] = 2
			GameState.state["world"]["timeBlocksDone"] = [0, 1]
		await _profile(tree, label, overlay)


func _profile(tree: SceneTree, label: String, overlay: Control) -> void:
	var t0 := Time.get_ticks_usec()
	TimeSystem.advance_time_block()
	print("== %s: advance_time_block %.2f ms ==" % [label, (Time.get_ticks_usec() - t0) / 1000.0])
	var last := Time.get_ticks_usec()
	var started := false
	for i in 600:
		await tree.process_frame
		var now := Time.get_ticks_usec()
		var ms := (now - last) / 1000.0
		if overlay.active:
			started = true
		var flag := " <-- SLOW" if ms > FRAME_SECONDS * 1000.0 else ""
		print("frame %3d %7.2f ms active=%s elapsed=%.3f pending=%d lowproc=%s%s" % [i, ms, overlay.active, overlay.elapsed, overlay.pending.size(), OS.low_processor_usage_mode, flag])
		if started and not overlay.active:
			break
		# Pad to a 60 Hz frame so delta matches a device; the pad is not counted.
		OS.delay_usec(int(FRAME_SECONDS * 1e6))
		last = Time.get_ticks_usec()
