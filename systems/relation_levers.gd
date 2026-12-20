class_name RelationLevers
extends RefCounted

# The Register's lever rows: what the player can pull on one
# faction, with a live hint each (R§3.10 "Key members", R§3.1 pressure).
# Pure reads over GameState.state; the screen routes each lever's `kind`.
# Lever: { kind, text, button ("" = hint only), disabled, reason, contactId,
# oreType, tally ("ore" | "craft") }. Copy: constants.json
# factionPressure.levers.

const KIND_QUEST := "quest"
const KIND_GIFT := "gift"
const KIND_OFFER := "offer"
const KIND_JOB := "job"
const KIND_BACK := "back"
const KIND_LEAK := "leak"
const KIND_BUY_DIRT := "buyDirt"
const KIND_THREAT := "threat"

# Threat terms keyed by the faction data field naming their ore.
const ORE_TERMS: Array[String] = ["primaryOre", "secondaryOre"]


static func _copy() -> Dictionary:
	return GameData.FACTION_PRESSURE["levers"]


static func for_faction(faction_id: String) -> Array[Dictionary]:
	var levers: Array[Dictionary] = []
	_quest_levers(faction_id, levers)
	_offer_levers(faction_id, levers)
	_gift_levers(faction_id, levers)
	_back_levers(faction_id, levers)
	_dirt_levers(faction_id, levers)
	_threat_levers(faction_id, levers)
	return levers


static func _lever(kind: String, text: String, button: String = "", extra: Dictionary = {}) -> Dictionary:
	var lever := { "kind": kind, "text": text, "button": button, "disabled": false, "reason": "", "contactId": "", "oreType": "", "tally": "" }
	lever.merge(extra, true)
	return lever


# Objectives left in a started questline that a contender wants done.
static func _quest_levers(faction_id: String, levers: Array[Dictionary]) -> void:
	var runtime: Dictionary = GameState.state["objectives"]
	for m in KeyMembers.contenders(faction_id):
		var questline := str(m.get("want", ""))
		var started := false
		var left := 0
		for id in GameData.OBJECTIVES:
			if GameData.OBJECTIVES[id]["questline"] != questline:
				continue
			var run: Dictionary = runtime.get(id, {})
			started = started or bool(run.get("active", false))
			left += 0 if run.get("complete", false) else 1
		if not started or left == 0 or not KeyMembers.reachable(m["contactId"]):
			continue
		var text := String(_copy()["questOne" if left == 1 else "quest"]).format({
			"name": Contacts.display_name(m["contactId"]),
			"left": left,
			"questline": GameData.TODO_PAGES["questlines"][questline]["label"],
		})
		levers.append(_lever(KIND_QUEST, text, _copy()["questButton"], { "contactId": m["contactId"] }))


# An unanswered secret offer, or a job taken and not yet done.
static func _offer_levers(faction_id: String, levers: Array[Dictionary]) -> void:
	for m in KeyMembers.contenders(faction_id):
		var contact_id: String = m["contactId"]
		var kind := ""
		if KeyMembers.active_job(contact_id) != "":
			kind = KIND_JOB
		elif _offer_waiting(contact_id):
			kind = KIND_OFFER
		if kind == "":
			continue
		var text := String(_copy()[kind]).format({ "name": Contacts.display_name(contact_id) })
		levers.append(_lever(kind, text, _copy()["messageButton"], { "contactId": contact_id }))


static func _offer_waiting(contact_id: String) -> bool:
	for pending in Messages.pending_for(contact_id):
		if pending["kind"] != FactionIncidents.PENDING_KIND:
			continue
		for queued in FactionIncidents.queued():
			if queued["queueId"] == pending["payload"].get("queueId", "") \
					and GameData.FACTION_INCIDENTS["entries"].get(queued["incidentId"], {}).get("trigger", "") == "secretOffer":
				return true
	return false


# One lever for every key member the player can reach; the picker it opens
# (gift_rows) says who can take a gift now.
static func _gift_levers(faction_id: String, levers: Array[Dictionary]) -> void:
	var leader := KeyMembers.leader_of(faction_id)
	var lines: PackedStringArray = []
	for row in gift_rows(faction_id):
		var key := "giftLeader" if row["contactId"] == leader else "gift"
		if row["likes"] == "":
			key += "Unknown"
		lines.append(String(_copy()[key]).format({ "name": row["name"], "items": row["likes"] }))
	if not lines.is_empty():
		levers.append(_lever(KIND_GIFT, " ".join(lines), _copy()["giftButton"]))


# Reachable key members in data order: { contactId, name, seat (display),
# likes ("" = unknown), ok, reason (why they can't take a gift now) }.
static func gift_rows(faction_id: String) -> Array[Dictionary]:
	var leader := KeyMembers.leader_of(faction_id)
	var picker: Dictionary = _copy()["giftPicker"]
	var rows: Array[Dictionary] = []
	for m in KeyMembers.members(faction_id):
		var contact_id: String = m["contactId"]
		if not KeyMembers.reachable(contact_id):
			continue
		var liked: PackedStringArray = []
		for recipe_key in m.get("giftPrefs", []):
			liked.append(GameData.RECIPES[recipe_key]["name"])
		var check := Diplomacy.can_gift(contact_id)
		rows.append({
			"contactId": contact_id,
			"name": Contacts.display_name(contact_id),
			"seat": picker["inCharge"] if contact_id == leader else picker["seats"][m["seat"]],
			"likes": ", ".join(liked),
			"ok": check["ok"],
			"reason": check.get("reason", ""),
		})
	return rows


static func _back_levers(faction_id: String, levers: Array[Dictionary]) -> void:
	var cfg: Dictionary = GameData.FACTION_INCIDENTS["succession"]["backing"]
	for m in KeyMembers.contenders(faction_id):
		var contact_id: String = m["contactId"]
		if not KeyMembers.backable(contact_id):
			continue
		var values := { "name": Contacts.display_name(contact_id), "cost": int(cfg["cost"]), "gain": int(cfg["standingGain"]) }
		var check := KeyMembers.can_back(contact_id)
		levers.append(_lever(KIND_BACK, String(_copy()["back"]).format(values), String(_copy()["backButton"]).format(values), {
			"contactId": contact_id, "disabled": not check["ok"], "reason": check["reason"],
		}))


# Dirt in hand, else dirt the Handler will sell on the current leader.
static func _dirt_levers(faction_id: String, levers: Array[Dictionary]) -> void:
	var held := NetworkHandler.held_dirt(faction_id)
	for contact_id in held:
		var text := String(_copy()["leak"]).format({ "name": Contacts.display_name(contact_id) })
		levers.append(_lever(KIND_LEAK, text, _copy()["leakButton"], { "contactId": contact_id }))
	var leader := KeyMembers.leader_of(faction_id)
	if held.has(leader) or not NetworkHandler.intel_targets().has(faction_id) \
			or not GameState.state["flags"].get("networkHandlerUnlocked", false) \
			or not NetworkHandler.product_open(NetworkHandler.PRODUCT_DIRT):
		return
	var text := String(_copy()["buyDirt"]).format({
		"name": Contacts.display_name(leader),
		"cost": NetworkHandler.product_price(NetworkHandler.PRODUCT_DIRT),
	})
	levers.append(_lever(KIND_BUY_DIRT, text, _copy()["buyDirtButton"], { "contactId": leader }))


# The threat terms pushing the relation down, biggest first. None while the
# faction's relation is held.
static func _threat_levers(faction_id: String, levers: Array[Dictionary]) -> void:
	if FactionAI.is_player_drift_held(faction_id):
		return
	var f: Dictionary = GameData.FACTIONS[faction_id]
	var terms := FactionAI.threat_terms(faction_id, Shares.PLAYER)
	var keys: Array = terms.keys().filter(func(key: String) -> bool: return float(terms[key]) > float(_copy()["minTerm"]))
	keys.sort_custom(func(a: String, b: String) -> bool: return float(terms[a]) > float(terms[b]))
	for key in keys:
		var extra := {}
		var share := 0.0
		if ORE_TERMS.has(key):
			var ore_type: String = f[key]
			share = Shares.ore_share(Shares.PLAYER, ore_type)
			extra = { "oreType": ore_type, "tally": "ore" }
		elif key == "crafting":
			var ore_type := FactionAI.top_crafting_ore(faction_id, Shares.PLAYER)
			share = Shares.crafting_share(Shares.PLAYER, ore_type)
			extra = { "oreType": ore_type, "tally": "craft" }
		elif key == "homeVeins":
			share = FactionAI.home_vein_share(faction_id, Shares.PLAYER)
		var text := String(_copy()["threats"][key]).format({
			"share": roundi(share * 100.0),
			"ore": GameData.ORE_TYPES.get(extra.get("oreType", ""), {}).get("name", ""),
			"districts": Turf.player_controlled_count(),
		})
		levers.append(_lever(KIND_THREAT, text, _copy()["sharesButton"] if not extra.is_empty() else "", extra))
