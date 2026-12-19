class_name Exchange
extends RefCounted

# Contract Exchange queries: which factions the player can see on Exchange and
# what each wants from the live sim (R§3.10 "Who wants what"). Read-only.


# True once any of faction_id's key members is a contact.
static func has_met(faction_id: String) -> bool:
	var contacts: Dictionary = GameState.state["contacts"]
	for member in KeyMembers.members(faction_id):
		if contacts.get(member["contactId"], {}).get("unlocked", false):
			return true
	return false


# The shortfall under the faction's reserve, which for items includes a week's
# consumption. Provisional, balance.
static func wanted_qty(faction_id: String, kind: String, good_type: String) -> int:
	return maxi(0, FactionSim.reserve(faction_id, kind, good_type) - FactionSim.held(faction_id, kind, good_type))


# [{ kind, type, qty, quote }] for every good faction_id wants; quote is
# today's London price per Market.price_lot(kind) units.
static func wanted_goods(faction_id: String) -> Array:
	var goods: Array = FactionSim.traded_goods(faction_id)
	# Root Feed and boost wants aren't necessarily among the traded goods.
	var extras: Array = [Cultivating.ROOT_FEED]
	extras.append_array(GameData.VEIN_GROWTH["factionBoosts"].keys())
	for recipe_key in extras:
		var extra := { "kind": "consumable", "type": recipe_key }
		if not goods.has(extra):
			goods.append(extra)
	var wanted: Array = []
	for good in goods:
		var qty := wanted_qty(faction_id, good["kind"], good["type"])
		if qty > 0:
			wanted.append({ "kind": good["kind"], "type": good["type"], "qty": qty, "quote": Market.quote(good["kind"], good["type"]) })
	return wanted


# Met factions in data order: [{ factionId, relation, hostile, goods }].
# A Hostile faction takes no proposals, so its goods are empty.
static func who_wants_what() -> Array:
	var rows: Array = []
	for faction_id in GameData.FACTIONS:
		if not has_met(faction_id):
			continue
		var hostile := FactionAI.player_stance(faction_id) == FactionAI.HOSTILE
		rows.append({
			"factionId": faction_id,
			"relation": int(GameState.state["factions"][faction_id]["relation"]),
			"hostile": hostile,
			"goods": [] if hostile else wanted_goods(faction_id),
		})
	return rows
