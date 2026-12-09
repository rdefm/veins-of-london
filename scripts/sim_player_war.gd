extends SceneTree

# Headless player-war balance sim (war-raids ticket 11): puts the player at
# war with each faction on a fresh GameState holding V veins and G guards, runs
# the real daily rollover, and prints one averaged row per faction x guards x
# veins cell: veins lost (claimed by the faction / stripped), raid days, war
# length, weariness, faction vein and cash change, HQ raids.
#   godot --headless -s scripts/sim_player_war.gd
#   godot --headless -s scripts/sim_player_war.gd -- days=60 n=4 seed=1 factions=firm,collective guards=0,1,3 veins=1,3,5 defend=skip rivalry=0
# defend=skip: the player never goes to a defend window (guards repel or the
# raid lands). defend=win: the player wins up to `defends` (default 1) defend
# windows a day. rivalry=1 turns faction-vs-faction rivalry on. The player
# never answers a peace offer. Autosaves go to a throwaway folder. The body
# lives in sim_player_war_impl.gd, load()ed after autoloads are live.

func _initialize() -> void:
	var game_data: Node = root.get_node("GameData")
	if not game_data.loaded:
		game_data.load_all()
	await process_frame
	var opts := {}
	for arg in OS.get_cmdline_user_args():
		var kv: PackedStringArray = arg.split("=")
		if kv.size() == 2:
			opts[kv[0]] = kv[1]
	load("res://scripts/sim_player_war_impl.gd").new().run(opts)
	quit(0)
