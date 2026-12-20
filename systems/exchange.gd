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


# Sales filter match for an offer or contract (both carry request and
# counterparty). "" matches any faction or ore. An item counts as each of its
# recipe's ingredient ores.
static func entry_matches(entry: Dictionary, faction_id: String, ore_type: String) -> bool:
	if faction_id != "" and entry.get("counterparty", "") != faction_id:
		return false
	return ore_type == "" or Contracts.request_ore_types(entry["request"]).has(ore_type)


# who_wants_what() rows under the same filter. With an ore filter, rows keep
# only matching goods and a row left with none is dropped.
static func filtered_wants(rows: Array, faction_id: String, ore_type: String) -> Array:
	var filtered: Array = []
	for row in rows:
		if faction_id != "" and row["factionId"] != faction_id:
			continue
		if ore_type == "":
			filtered.append(row)
			continue
		var goods: Array = row["goods"].filter(func(good: Dictionary) -> bool: return Contracts.request_ore_types(good).has(ore_type))
		if goods.is_empty():
			continue
		var narrowed: Dictionary = row.duplicate()
		narrowed["goods"] = goods
		filtered.append(narrowed)
	return filtered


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
