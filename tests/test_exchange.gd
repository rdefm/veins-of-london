extends "res://tests/test_base.gd"


# Only faction_id's first key member is a contact; its holdings are empty.
static func _meet_only(faction_id: String) -> void:
	GameState.reset()
	for contact_id in GameState.state["contacts"]:
		GameState.state["contacts"][contact_id]["unlocked"] = false
	GameState.state["contacts"][KeyMembers.members(faction_id)[0]["contactId"]]["unlocked"] = true
	GameState.state["factions"][faction_id]["holdings"] = FactionSim.new_holdings()
	GameState.state["factionStances"]["player"][faction_id]["stance"] = "neutral"
	TickMemo.clear()


static func _qty(faction_id: String, kind: String, good_type: String) -> int:
	for good in Exchange.wanted_goods(faction_id):
		if good["kind"] == kind and good["type"] == good_type:
			return good["qty"]
	return 0


static func _deliver(kind: String, good_type: String, qty: int) -> void:
	if kind == "ore":
		FactionSim.add_ore("collective", good_type, qty)
	else:
		FactionSim.add_item("collective", good_type, 1, qty)


func run() -> void:
	run_case("only_met_factions_are_listed", func():
		_meet_only("collective")
		var rows: Array = Exchange.who_wants_what()
		assert_eq(rows.size(), 1)
		assert_eq(rows[0]["factionId"], "collective")
		assert_eq(rows[0]["relation"], int(GameState.state["factions"]["collective"]["relation"]))
		assert_true(not rows[0]["goods"].is_empty())
		for good in rows[0]["goods"]:
			assert_true(good["qty"] > 0, "only wanted goods")
			assert_true(good["quote"] > 0, "priced: %s" % good["type"])
			assert_eq(good["quote"], Market.quote(good["kind"], good["type"]))
	)

	run_case("hostile_faction_lists_no_goods", func():
		_meet_only("collective")
		GameState.state["factionStances"]["player"]["collective"]["stance"] = FactionAI.HOSTILE
		var rows: Array = Exchange.who_wants_what()
		assert_true(rows[0]["hostile"])
		assert_true(rows[0]["goods"].is_empty())
	)

	run_case("wanted_is_the_shortfall_under_the_reserve", func():
		for faction_id in GameData.FACTIONS:
			_meet_only(faction_id)
			for good in FactionSim.traded_goods(faction_id):
				var reserve := FactionSim.reserve(faction_id, good["kind"], good["type"])
				assert_eq(_qty(faction_id, good["kind"], good["type"]), reserve, "%s %s" % [faction_id, good["type"]])
	)

	run_case("deliveries_shrink_the_want_to_nothing", func():
		_meet_only("collective")
		var kinds := {}
		for good in Exchange.wanted_goods("collective"):
			if kinds.has(good["kind"]):
				continue
			kinds[good["kind"]] = true
			# Re-read: delivering an item also lowers the ore reserve.
			var before := _qty("collective", good["kind"], good["type"])
			_deliver(good["kind"], good["type"], 1)
			assert_eq(_qty("collective", good["kind"], good["type"]), before - 1, good["type"])
			_deliver(good["kind"], good["type"], 100000)
			assert_eq(_qty("collective", good["kind"], good["type"]), 0, good["type"])
		assert_eq(kinds.size(), 2, "an ore and an item are wanted with nothing held")
	)
