extends RefCounted

# Body of scripts/sim_player_war.gd (see there for usage).

const DEFAULTS := {
	"days": "60", "n": "4", "seed": "1", "factions": "firm,collective,guild,network,conclave",
	"guards": "0,1,3", "veins": "1,3,5", "defend": "skip", "defends": "1", "rivalry": "0",
	"cash": "1000000", "focus": "0", "glevel": "1",
}
const ORES := ["time", "physics", "life", "fate", "emotion"]


func run(raw: Dictionary) -> void:
	var opts := DEFAULTS.duplicate()
	opts.merge(raw, true)
	for key in raw.keys():
		if not DEFAULTS.has(key):
			print("Unknown option: %s" % key)
			return
	if not ["skip", "win"].has(opts["defend"]):
		print("defend must be skip or win")
		return
	var real_dirs := [SaveManager.saves_dir, SaveManager.autosave_dir]
	SaveManager.saves_dir = "user://sim_saves/"
	SaveManager.autosave_dir = "user://sim_autosave/"
	GameData.FACTION_RIVALRY = int(opts["rivalry"]) != 0
	print("Player war sim (live rollover): days=%s n=%s seed=%s defend=%s rivalry=%s cash=%s" % [opts["days"], opts["n"], opts["seed"], opts["defend"], opts["rivalry"], opts["cash"]])
	print("%-10s %2s %2s | %5s %5s %7s %5s %5s %5s %5s | %6s %6s | %6s %6s %5s %6s %5s" % [
		"faction", "G", "V", "taken", "strip", "raids/d", "bigR", "hqR", "wins", "left", "len", "ended", "wearP", "wearF", "dVein", "fCash", "sqLvl"])
	for faction_id in String(opts["factions"]).split(","):
		if not GameData.FACTIONS.has(faction_id):
			print("Unknown faction: %s" % faction_id)
			continue
		for g in String(opts["guards"]).split(","):
			for v in String(opts["veins"]).split(","):
				_print_cell(opts, faction_id, int(g), int(v))
	SaveManager.saves_dir = real_dirs[0]
	SaveManager.autosave_dir = real_dirs[1]
	GameState.reset()


func _print_cell(opts: Dictionary, faction_id: String, guards: int, veins: int) -> void:
	var n := int(opts["n"])
	var sum := {}
	for i in n:
		var r := _run_one(opts, faction_id, guards, veins, int(opts["seed"]) + i)
		for key in r.keys():
			sum[key] = float(sum.get(key, 0.0)) + float(r[key])
	var days := float(opts["days"]) * n
	print("%-10s %2d %2d | %5.1f %5.1f %7.2f %5.1f %5.1f %5.1f %5.1f | %6.1f %5.0f%% | %6.1f %6.1f %+5.1f %6.0f %5.1f" % [
		faction_id, guards, veins,
		sum["taken"] / n, sum["strip"] / n, sum["raidDays"] / days, sum["big"] / n, sum["hq"] / n, sum["wins"] / n, sum["left"] / n,
		sum["warLen"] / n, 100.0 * sum["ended"] / n, sum["wearP"] / n, sum["wearF"] / n, sum["dVein"] / n, sum["fCash"] / n, sum["sqLvl"] / n])


# One run: returns the cell's raw metrics.
func _run_one(opts: Dictionary, faction_id: String, guards: int, veins: int, seed_value: int) -> Dictionary:
	Rng.set_seed(seed_value)
	GameState.reset()
	Rng.set_seed(seed_value)
	Factions.seed_day_one_veins()
	GameState.state["player"]["cash"] = int(opts["cash"])
	_focus = int(opts["focus"]) != 0
	_glevel = int(opts["glevel"])
	_alarmed = opts["defend"] == "win"
	_give_veins(veins)
	_give_guards(guards)
	var faction_veins_before := _faction_veins(faction_id).size()
	var player_ids := _player_vein_ids()
	var m := { "taken": 0.0, "strip": 0.0, "raidDays": 0.0, "big": 0.0, "hq": 0.0, "wins": 0.0, "left": 0.0,
		"warLen": 0.0, "ended": 0.0, "wearP": 0.0, "wearF": 0.0, "dVein": 0.0, "fCash": 0.0, "sqLvl": _top_raider_level_avg(faction_id, 3) }
	GameState.state["flags"]["colA2Complete"] = true
	GameState.state["factions"][faction_id]["relation"] = -50
	GameState.state["factionStances"]["player"][faction_id]["stance"] = FactionAI.HOSTILE
	FactionAI.enter_war(Shares.PLAYER, faction_id)
	var days := int(opts["days"])
	var war_over := false
	var seen_big := -1
	var seen_hq := -1
	for i in days:
		var world: Dictionary = GameState.state["world"]
		world["day"] += 1
		var day: int = world["day"]
		if opts["defend"] == "win":
			m["wins"] += _win_defends(int(opts["defends"]))
		for vein in GameState.state["player"]["veins"]:
			vein["growth"] = 40
		TimeSystem.daily_tick()
		var plan := FactionAI.war_plan(Shares.PLAYER, faction_id)
		if not war_over and not FactionAI.at_war(Shares.PLAYER, faction_id):
			war_over = true
			m["ended"] = 1.0
			m["warLen"] = float(day - 1)
		if not plan.is_empty():
			if int(plan["lastRaidDay"]) == day:
				m["raidDays"] += 1.0
			if int(plan["lastBigRaidDay"]) != seen_big and int(plan["lastBigRaidDay"]) >= 0:
				m["big"] += 1.0
			seen_big = int(plan["lastBigRaidDay"])
			var hq_day := int(plan.get("hqRaidDay", -1))
			if hq_day != seen_hq and hq_day >= 0:
				m["hq"] += 1.0
			seen_hq = hq_day
		for vid in player_ids.keys():
			if player_ids[vid] == "mine" and Cultivating.find_vein(vid) == null:
				var owner := _faction_owner(vid)
				player_ids[vid] = owner if owner != "" else "gone"
				if owner != "":
					m["taken"] += 1.0
				else:
					m["strip"] += 1.0
	if not war_over:
		m["warLen"] = float(days)
	m["left"] = float(GameState.state["player"]["veins"].size())
	m["wearP"] = FactionAI.weariness(Shares.PLAYER)
	m["wearF"] = FactionAI.weariness(faction_id)
	m["dVein"] = float(_faction_veins(faction_id).size() - faction_veins_before)
	m["fCash"] = float(GameState.state["factions"][faction_id]["resources"])
	return m


var _alarmed := false
var _focus := false
var _glevel := 1


func _give_veins(count: int) -> void:
	var districts: Array = GameData.DISTRICTS.keys()
	for i in count:
		var id := "simv%d" % i
		var ore: String = ORES[i % ORES.size()]
		var district: String = districts[i % districts.size()]
		GameState.state["world"]["sites"].append({
			"id": "site_%s" % id, "district": district, "tier": "fair", "oreType": ore,
			"bonuses": [], "discoveredDay": 1, "claimed": true, "factionVein": null, "hasNaturalVein": false,
		})
		GameState.state["player"]["veins"].append({
			"id": id, "district": district, "oreType": ore, "growth": 40,
			"security": "none", "alarmUpgrades": [Cultivating.ALARM_UPGRADE_ID] if _alarmed else [], "location": "Sim Alley",
			"claimedOnDay": 1, "siteId": "site_%s" % id, "hospitability": { "tier": "fair", "bonuses": [] },
			"rampantDays": 0,
		})


# Guards of level `glevel` posted round-robin over the veins (home when there are none).
func _give_guards(count: int) -> void:
	var player_veins: Array = GameState.state["player"]["veins"]
	for i in count:
		var g := Muscle.create_guard(_glevel)
		g["post"] = player_veins[0 if _focus else i % player_veins.size()]["id"] if not player_veins.is_empty() else Muscle.POST_HOME
		Muscle.guards().append(g)


# Mean level of the faction's `size` strongest spare raiders (a war squad's likely level).
func _top_raider_level_avg(faction_id: String, size: int) -> float:
	var levels := Muscle.faction_raider_levels(faction_id).slice(0, size)
	if levels.is_empty():
		return 0.0
	var total := 0.0
	for level in levels:
		total += float(level)
	return total / levels.size()


func _player_vein_ids() -> Dictionary:
	var ids := {}
	for vein in GameState.state["player"]["veins"]:
		ids[vein["id"]] = "mine"
	return ids


func _faction_veins(faction_id: String) -> Array:
	return Muscle.faction_veins_low_to_high(faction_id)


func _faction_owner(vein_id: String) -> String:
	var site: Variant = Sites.find_site("site_%s" % vein_id)
	if site != null and site["factionVein"] != null:
		return String(site["factionVein"]["factionId"])
	return ""


# The player fights up to `limit` pending defend raids today and wins them all.
func _win_defends(limit: int) -> int:
	var pending: Array = GameState.state["world"]["pendingDefendRaids"]
	var won := 0
	while won < limit and not pending.is_empty():
		var outcome: Dictionary = pending.pop_front()
		FactionAI.note_fight_lost(outcome["attackerId"], Shares.PLAYER)
		Muscle.faction_settle_raiders(outcome, true)
		won += 1
	return won
