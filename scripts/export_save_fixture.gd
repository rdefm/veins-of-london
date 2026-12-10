extends SceneTree

# Writes a warmed-game save (plain JSON) for tests/fixtures/saves/. Run it from
# a worktree checked out at the commit that last wrote the target save version
# (see tests/fixtures/saves/README.md), passing the output path:
#   godot --headless -s scripts/export_save_fixture.gd -- <out.json> [legacy]
# `legacy` seeds v16-only state (a Dial and a crafted Movement) so the v16->v17
# migration has something to drop.

const WARM_DAYS := 9


func _initialize() -> void:
	await process_frame
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		print("export_save_fixture: needs an output path")
		quit(1)
		return
	var gs: Node = root.get_node("GameState")
	var sm: Node = root.get_node("SaveManager")
	var time_system: GDScript = load("res://systems/time_system.gd")
	gs.reset()
	var state: Dictionary = gs.state
	state["player"]["cash"] = 4321
	for i in WARM_DAYS:
		time_system.call("daily_tick")
	if args.has("legacy"):
		state["player"]["dial"] = { "loaded": [], "charge": 2 }
		state["player"]["movementInventory"] = [{ "recipe": "x", "tier": 1 }]
	var file := FileAccess.open(args[0], FileAccess.WRITE)
	if file == null:
		print("export_save_fixture: can't write %s" % args[0])
		quit(1)
		return
	file.store_string(JSON.stringify(sm.call("_saveable_state"), "  ", true) + "\n")
	file.close()
	print("export_save_fixture: wrote %s (saveVersion %s)" % [args[0], sm.SAVE_VERSION])
	quit(0)
