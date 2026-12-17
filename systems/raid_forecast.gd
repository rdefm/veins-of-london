class_name RaidForecast
extends RefCounted

# R§3.1 "Raid-day warning": which upcoming big raid days (FactionAI.
# upcoming_big_raids) and HQ raids the player can see coming, and the one
# message each sends. Data in constants.json raidForecast.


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


# Scheduled HQ raids some source shows, as upcoming_hq_raids entries.
static func visible_hq_raids() -> Array:
	return FactionAI.upcoming_hq_raids().filter(func(r: Dictionary) -> bool: return _has_source(r["factionId"]))


static func _sender(faction_id: String) -> Array:
	var inside := KeyMembers.inside_man(faction_id)
	if inside != "":
		return [inside, "insideMan"]
	return [_cfg()["fallbackContact"], "archie"]


# One message per scheduled HQ raid (war plan hqRaidTold).
static func _send_hq_warnings() -> void:
	for raid in visible_hq_raids():
		var plan := FactionAI.war_plan(raid["factionId"], Shares.PLAYER)
		if plan.has("hqRaidTold"):
			continue
		plan["hqRaidTold"] = true
		var sender := _sender(raid["factionId"])
		_text(sender[0], "%sHq" % sender[1], raid["factionId"], int(raid["day"]), [], int(raid["size"]))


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
# else the fallback contact. That sender then follows up, source or not, when
# the day moves, is put on hold or comes back. war plan raidDayTold =
# { day (-1 = on hold), sender }.
static func send_warnings() -> void:
	_send_hq_warnings()
	var upcoming := {}
	for raid in FactionAI.upcoming_big_raids():
		upcoming[raid["factionId"]] = raid
	var visible := {}
	for raid in visible_raids():
		visible[raid["factionId"]] = raid
	for war in FactionAI.wars_of(Shares.PLAYER):
		var faction_id := FactionAI.war_enemy(war, Shares.PLAYER)
		var plan := FactionAI.war_plan(faction_id, Shares.PLAYER)
		if plan.is_empty():
			continue
		var raid: Dictionary = upcoming.get(faction_id, {})
		var key := "queuedRaidDayTold" if raid.get("queued", false) else "raidDayTold"
		var day := int(raid.get("day", -1))
		var shown: Array = visible.get(faction_id, {}).get("veinIds", [])
		if not plan.has(key):
			if not visible.has(faction_id):
				continue
			var sender := _sender(faction_id)
			plan[key] = { "day": day, "sender": sender[0] }
			_text(sender[0], sender[1], faction_id, day, shown)
		elif int(plan[key]["day"]) != day:
			var line_id := "moved"
			if day < 0:
				line_id = "off"
			elif int(plan[key]["day"]) < 0:
				line_id = "backOn"
			plan[key]["day"] = day
			_text(plan[key]["sender"], line_id, faction_id, day, shown)


static func _text(sender: String, line_id: String, faction_id: String, day: int, vein_ids: Array, size: int = 0) -> void:
	var values := {
		"size": size,
		"faction": GameData.FACTIONS[faction_id]["shortName"],
		"day": NetworkHandler.when_text(day),
		"places": places_text(vein_ids),
	}
	var text := String(_cfg()["lines"][line_id]).format(values)
	if not vein_ids.is_empty():
		text = "%s %s" % [text, String(_cfg()["lines"]["targets"]).format(values)]
	Messages.append(sender, "them", "\"%s\"" % text)
	EventBus.mark_changed()
