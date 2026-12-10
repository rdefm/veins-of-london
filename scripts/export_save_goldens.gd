extends SceneTree

# Rewrites tests/fixtures/saves/save_v<N>.golden.json: the state each fixture
# becomes after SaveManager.import_string(). Regenerate after an intended
# change to load/backfill/migration, and review the golden diff:
#   godot --headless -s scripts/export_save_goldens.gd

const DIR := "res://tests/fixtures/saves/"
const VERSIONS := [16, 17, 18]


func _initialize() -> void:
	await process_frame
	var save_manager: Node = root.get_node("SaveManager")
	var game_data: Node = root.get_node("GameData")
	if not game_data.loaded:
		game_data.load_all()
	for version in VERSIONS:
		var text := FileAccess.get_file_as_string(DIR + "save_v%d.json" % version)
		var result: Dictionary = save_manager.import_string(text)
		if not result.get("ok", false):
			print("export_save_goldens: v%d failed to load: %s" % [version, result.get("reason", "")])
			quit(1)
			return
		var file := FileAccess.open(DIR + "save_v%d.golden.json" % version, FileAccess.WRITE)
		file.store_string(JSON.stringify(root.get_node("GameState").state, "  ", true) + "\n")
		file.close()
		print("export_save_goldens: wrote v%d" % version)
	quit(0)
