extends "res://tests/test_base.gd"


static func _of_kind(faction_id: String, kind: String) -> Array:
	return RelationLevers.for_faction(faction_id).filter(func(l): return l["kind"] == kind)


static func _contacts(levers: Array) -> Array:
	return levers.map(func(l): return l["contactId"])


func run() -> void:
	run_case("quest_lever_counts_steps_left_in_a_started_questline", func():
		GameState.reset()
		var ids := GameData.OBJECTIVES.keys().filter(func(id): return GameData.OBJECTIVES[id]["questline"] == "collective")
		for id in ids:
			GameState.state["objectives"][id] = { "active": false, "complete": false }
		GameState.state["contacts"]["nadia"]["unlocked"] = true
		assert_true(_of_kind("collective", RelationLevers.KIND_QUEST).is_empty(), "nothing before the questline starts")

		GameState.state["objectives"][ids[0]] = { "active": true, "complete": true }
		var levers := _of_kind("collective", RelationLevers.KIND_QUEST)
		assert_eq(_contacts(levers), ["nadia"])
		assert_true(levers[0]["text"].contains(str(ids.size() - 1)), "shows steps left")

		for id in ids:
			GameState.state["objectives"][id] = { "active": true, "complete": true }
		assert_true(_of_kind("collective", RelationLevers.KIND_QUEST).is_empty(), "nothing once all done")
	)

	run_case("one_gift_lever_names_every_reachable_member_and_their_likes", func():
		GameState.reset()
		assert_true(_of_kind("collective", RelationLevers.KIND_GIFT).is_empty(), "quest members unknown")
		var levers := _of_kind("firm", RelationLevers.KIND_GIFT)
		assert_eq(levers.size(), 1, "one lever per faction")
		var text: String = levers[0]["text"]
		assert_true(text.contains("Lusk, in charge") and text.contains("Mercer"), "names both")
		assert_true(text.contains(GameData.RECIPES["rejuvenation"]["name"]), "names a liked item")

		GameState.state["contacts"]["hakim"]["unlocked"] = true
		assert_true(_of_kind("collective", RelationLevers.KIND_GIFT)[0]["text"].contains("Hakim"), "a non-contender counts")
	)

	run_case("gift_rows_carry_seat_likes_and_cooldown_reason", func():
		GameState.reset()
		GameState.state["gifts"]["lusk"] = { "lastDay": int(GameState.state["world"]["day"]), "count": 1 }
		var rows := RelationLevers.gift_rows("firm")
		assert_eq(_contacts(rows), ["lusk", "mercer"])
		assert_eq(rows[0]["seat"], "in charge")
		assert_eq(rows[1]["seat"], "lieutenant")
		assert_true(not rows[0]["ok"] and rows[0]["reason"] != "", "cooldown shown")
		assert_true(rows[1]["ok"] and rows[1]["likes"] != "")
		assert_true(not _of_kind("firm", RelationLevers.KIND_GIFT)[0]["disabled"], "picker stays reachable")
	)

	run_case("offer_and_job_levers_follow_the_pending_offer_and_taken_job", func():
		GameState.reset()
		assert_true(_of_kind("firm", RelationLevers.KIND_OFFER).is_empty())
		assert_true(_of_kind("firm", RelationLevers.KIND_JOB).is_empty())

		GameState.state["factionIncidents"]["queued"].append({ "queueId": "i99", "incidentId": "inc_secret_offer", "eventId": "inc_secret_offer", "context": {} })
		Messages.queue_pending("mercer", FactionIncidents.PENDING_KIND, "A word.", { "queueId": "i99" })
		assert_eq(_contacts(_of_kind("firm", RelationLevers.KIND_OFFER)), ["mercer"])

		var quest: Dictionary = GameData.FACTION_INCIDENTS["questOffers"]["mercer_weighbridge"]
		GameState.state["flags"][GameData.OBJECTIVES[quest["objective"]]["activateFlag"]] = true
		assert_eq(_contacts(_of_kind("firm", RelationLevers.KIND_JOB)), ["mercer"])
		assert_true(_of_kind("firm", RelationLevers.KIND_OFFER).is_empty(), "the job replaces the offer")
	)

	run_case("back_lever_only_for_a_known_trailing_contender", func():
		GameState.reset()
		assert_true(_of_kind("firm", RelationLevers.KIND_BACK).is_empty(), "not met")
		GameState.state["contacts"]["mercer"]["unlocked"] = true
		GameState.state["player"]["cash"] = 100000
		var levers := _of_kind("firm", RelationLevers.KIND_BACK)
		assert_eq(_contacts(levers), ["mercer"])
		assert_true(not levers[0]["disabled"])
		GameState.state["player"]["cash"] = 0
		assert_true(_of_kind("firm", RelationLevers.KIND_BACK)[0]["disabled"], "unaffordable")
	)

	run_case("dirt_levers_show_buyable_then_held", func():
		GameState.reset()
		assert_true(_of_kind("firm", RelationLevers.KIND_BUY_DIRT).is_empty(), "no Handler yet")
		GameState.state["flags"]["networkHandlerUnlocked"] = true
		GameState.state["factions"]["network"]["relation"] = 100
		assert_eq(_contacts(_of_kind("firm", RelationLevers.KIND_BUY_DIRT)), ["lusk"])
		assert_true(_of_kind("network", RelationLevers.KIND_BUY_DIRT).is_empty(), "never on the Network")
		assert_true(_of_kind("firm", RelationLevers.KIND_LEAK).is_empty())

		GameState.state["factions"]["firm"]["dirt"] = ["lusk"]
		assert_eq(_contacts(_of_kind("firm", RelationLevers.KIND_LEAK)), ["lusk"])
		assert_true(_of_kind("firm", RelationLevers.KIND_BUY_DIRT).is_empty(), "already held")
	)

	run_case("threat_levers_follow_the_players_share_of_their_ore", func():
		GameState.reset()
		var ore: String = GameData.FACTIONS["firm"]["primaryOre"]
		assert_true(not _of_kind("firm", RelationLevers.KIND_THREAT).any(func(l): return l["oreType"] == ore), "no share, no lever")
		Shares.record_ore(Shares.PLAYER, ore, 50)
		var levers := _of_kind("firm", RelationLevers.KIND_THREAT).filter(func(l): return l["oreType"] == ore)
		assert_true(not levers.is_empty(), "share raises the lever")
		assert_eq(levers[0]["tally"], "ore")
		assert_true(levers[0]["text"].contains("100%"), "states the share")

		Shares.record_ore(Shares.PLAYER, GameData.FACTIONS["collective"]["primaryOre"], 50)
		assert_true(_of_kind("collective", RelationLevers.KIND_THREAT).is_empty(), "held relation has no threat levers")
	)

	run_case("dossier_renders_the_levers_section", func():
		GameState.reset()
		PhoneNav.select_faction("firm")
		GameState.state["phoneNav"]["app"] = "factions"
		var phone := PhoneScreen.new()
		phone._ready()
		var sections := phone.find_children("", "Control", true, false).filter(func(n): return n.has_meta(FactionsApp.LEVERS_META))
		assert_eq(sections.size(), 1)
		phone.free()
	)
