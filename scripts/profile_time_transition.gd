extends SceneTree

# Headless frame-timing profile of the time-block transition in the live Main
# scene: ends a block (ordinary, then overnight) and prints per-frame CPU msec
# and the overlay's elapsed time from the block end to the end of playback.
#   godot --headless -s scripts/profile_time_transition.gd


func _initialize() -> void:
	var game_data: Node = root.get_node("GameData")
	if not game_data.loaded:
		game_data.load_all()
	await process_frame
	await load("res://scripts/profile_time_transition_impl.gd").new().run(self)
	quit(0)
