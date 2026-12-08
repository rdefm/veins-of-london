class_name RaidForecast
extends RefCounted

# R§3.1 "Raid-day warning": which upcoming big raid days (FactionAI.
# upcoming_big_raids) the player can see coming, and the one message each
# sends. Data in constants.json raidForecast.


static func _cfg() -> Dictionary:
	return GameData.RAID_FORECAST


static func _has_source(faction_id: String) -> bool:
	return Intel.meter(Shares.PLAYER, faction_id) >= Intel.level_at(_cfg()["intelLevel"]) \
		or ActiveEffects.prophets_breath_active() \
		or Intel.raid_warnings_active(Shares.PLAYER) \
		or Perks.forewarning_active()


# Big raid days within leadDays that some source shows, as upcoming_big_raids
# entries; veinIds is empty below the targetsLevel intel level.
static func visible_raids() -> Array:
	var today: int = GameState.state["world"]["day"]
	var raids := []
	for raid in FactionAI.upcoming_big_raids():
		var faction_id: String = raid["factionId"]
		if int(raid["day"]) - today > int(_cfg()["leadDays"]) or not _has_source(faction_id):
			continue
		if Intel.meter(Shares.PLAYER, faction_id) < Intel.level_at(_cfg()["targetsLevel"]):
			raid["veinIds"] = []
		raids.append(raid)
	return raids


# One raidForecast.targetEntry (district, ore, vein level) per given player vein.
static func places_text(vein_ids: Array) -> String:
	var entries := PackedStringArray()
	for vein in GameState.state["player"]["veins"]:
		if vein["id"] in vein_ids:
			entries.append(String(_cfg()["targetEntry"]).format({
				"district": GameData.DISTRICTS[vein["district"]]["name"],
				"ore": GameData.ORE_TYPES[vein["oreType"]]["name"],
				"level": int(vein.get("level", 1)),
			}))
	return ", ".join(entries)


# Texts each newly visible raid day once, from the faction's inside man or
# else the fallback contact.
static func send_warnings() -> void:
	for raid in visible_raids():
		var faction_id: String = raid["factionId"]
		var plan := FactionAI.war_plan(faction_id, Shares.PLAYER)
		var flag := "queuedRaidDayWarned" if raid["queued"] else "raidDayWarned"
		if plan.is_empty() or plan.get(flag, false):
			continue
		plan[flag] = true
		var lines: Dictionary = _cfg()["lines"]
		var sender := KeyMembers.inside_man(faction_id)
		var line_id := "insideMan"
		if sender == "":
			sender = _cfg()["fallbackContact"]
			line_id = "archie"
		var values := {
			"faction": GameData.FACTIONS[faction_id]["shortName"],
			"day": NetworkHandler.when_text(raid["day"]),
			"places": places_text(raid["veinIds"]),
		}
		var text := String(lines[line_id]).format(values)
		if not raid["veinIds"].is_empty():
			text = "%s %s" % [text, String(lines["targets"]).format(values)]
		Messages.append(sender, "them", "\"%s\"" % text)
		EventBus.mark_changed()
