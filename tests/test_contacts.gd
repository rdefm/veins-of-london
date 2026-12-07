extends "res://tests/test_base.gd"


func run() -> void:
	run_case("hiring_roles_registry_loads_per_spec", func():
		var roles: Dictionary = GameData.HIRING_ROLES
		assert_eq(roles.keys().size(), 4)
		assert_eq(roles["cultivation"], {"label": "Cultivator", "room": "veinStation", "freeSeats": 1, "skill": "cultivating", "enabled": true})
		assert_eq(roles["production"], {"label": "Crafter", "room": "lab", "skill": "crafting", "enabled": true})
		assert_eq(roles["sales"], {"label": "Sales", "room": "ops", "skill": "sales", "enabled": false})
		assert_eq(roles["security"], {"label": "Security", "room": null, "skill": null, "enabled": false})
	)

	run_case("room_lookups_derive_from_registry_including_disabled_roles", func():
		assert_eq(Contacts.room_roles(), {"veinStation": "cultivation", "lab": "production", "ops": "sales"})
		assert_eq(Payroll.role_skill_keys(), {"veinStation": "cultivatingSkill", "lab": "craftingSkill", "ops": "salesSkill"})
	)

	run_case("award_relation_adds_to_the_named_contact", func():
		GameState.reset()
		Contacts.award_relation("archie", 15)
		assert_eq(GameState.state["contacts"]["archie"]["relation"], 25, "10 default + 15")
	)

	run_case("can_recruit_requires_unlocked_not_recruited_and_threshold_met", func():
		GameState.reset()
		_make_recruitable("des")
		assert_true(not Contacts.can_recruit("des"), "relation 10 < threshold 80")

		GameState.state["contacts"]["des"]["relation"] = 80
		assert_true(Contacts.can_recruit("des"), "unlocked, not recruited, relation meets threshold")

		GameState.state["contacts"]["des"]["recruited"] = true
		assert_true(not Contacts.can_recruit("des"), "already recruited")

		_make_recruitable("nadia")
		GameState.state["contacts"]["nadia"]["unlocked"] = false
		GameState.state["contacts"]["nadia"]["relation"] = 1000
		assert_true(not Contacts.can_recruit("nadia"), "not unlocked yet, regardless of relation")
	)

	run_case("archie_and_james_are_never_relation_recruitable", func():
		GameState.reset()
		GameState.state["contacts"]["archie"]["relation"] = 1000
		GameState.state["contacts"]["james"]["unlocked"] = true
		GameState.state["contacts"]["james"]["relation"] = 1000
		assert_true(not Contacts.can_recruit("archie"))
		assert_true(not Contacts.can_recruit("james"))
	)

	# collective1-07, spec §7.1: Des/Nadia/Hakim are never recruitable, even
	# once unlocked with a met (zero) relation threshold.
	run_case("can_recruit_is_false_when_recruitable_is_false_even_with_threshold_met", func():
		GameState.reset()
		GameState.state["contacts"]["des"] = { "unlocked": true, "recruited": false, "relation": 0, "recruitThreshold": 0, "recruitable": false }
		assert_true(not Contacts.can_recruit("des"), "recruitable:false blocks recruiting regardless of relation/threshold")
	)

	run_case("recruit_sets_recruited_and_notifies", func():
		GameState.reset()
		_make_recruitable("des")
		GameState.state["contacts"]["des"]["relation"] = 80
		var result := Contacts.recruit("des")
		assert_true(result["ok"], "should succeed once eligible")
		assert_true(GameState.state["contacts"]["des"]["recruited"], "recruited flag set")
		var found := false
		for n in GameState.state["notifications"]:
			if n["text"].contains("now working with you"):
				found = true
		assert_true(found, "should notify on recruit")
	)

	run_case("recruit_fails_when_not_eligible", func():
		GameState.reset()
		_make_recruitable("des")
		var result := Contacts.recruit("des")
		assert_true(not result["ok"], "relation 10 < threshold 80, should fail")
		assert_true(not GameState.state["contacts"]["des"]["recruited"], "not recruited")
	)

	run_case("assigning_into_a_full_room_is_refused_without_eviction", func():
		GameState.reset()
		GameState.state["contacts"]["des"]["recruited"] = true
		GameState.state["contacts"]["hakim"]["recruited"] = true

		assert_true(Contacts.assign_to_room("des", "lab")["ok"])
		var result: Dictionary = Contacts.assign_to_room("hakim", "lab")
		assert_true(not result["ok"], "a one-seat lab is full")
		assert_eq(result["reason"], "No free seat.")
		assert_eq(Contacts.contacts_in_room("lab"), ["des"], "des keeps the seat")
		assert_eq(GameState.state["contacts"]["hakim"]["assignedRoom"], null)
	)

	run_case("assigning_fills_free_seats_without_eviction", func():
		GameState.reset()
		GameState.state["home"]["roomSeats"]["lab"] = 2
		GameState.state["contacts"]["des"]["recruited"] = true
		GameState.state["contacts"]["hakim"]["recruited"] = true
		Contacts.assign_to_room("des", "lab")
		assert_true(Contacts.assign_to_room("hakim", "lab")["ok"])
		assert_eq(Contacts.contacts_in_room("lab"), ["des", "hakim"])
		Contacts.unassign_from_room("des")
		assert_eq(Contacts.contacts_in_room("lab"), ["hakim"], "unassign frees only that seat")
	)

	run_case("room_free_contacts_hold_no_seat", func():
		GameState.reset()
		GameState.state["contacts"]["archie"]["recruited"] = true
		GameState.state["contacts"]["des"]["recruited"] = true
		Contacts.assign_to_room("archie", "lab")
		assert_eq(Contacts.room_seats_used("lab"), 0)
		assert_true(Contacts.assign_to_room("des", "lab")["ok"], "a room-free contact in the room leaves its seat free")
	)

	# 21-contact-roles-sales-skill, business-spec.md: "a Sales, Production or
	# Procurement assignment replaces any room assignment on that contact,
	# and vice versa" -- assignedRoom is a single scalar field, so assigning
	# a contact to a different room type (here "ops"/Sales) automatically
	# clears whatever room-type assignment (here "lab"/Production) they held
	# before, with no parallel state model needed.
	run_case("assigning_a_different_role_replaces_the_contacts_prior_room_assignment", func():
		GameState.reset()
		GameState.state["contacts"]["archie"]["recruited"] = true

		Contacts.assign_to_room("archie", "lab")
		assert_eq(GameState.state["contacts"]["archie"]["assignedRoom"], "lab")

		Contacts.assign_to_room("archie", "ops")
		assert_eq(GameState.state["contacts"]["archie"]["assignedRoom"], "ops", "assigning to ops (Sales) must replace the prior lab (Production) assignment")
		assert_eq(Contacts.contacts_in_room("lab"), [], "lab must be vacated once archie moves to ops")
		assert_eq(Contacts.contacts_in_room("ops"), ["archie"])
	)

	run_case("assign_none_vacates_without_assigning_anyone", func():
		GameState.reset()
		GameState.state["contacts"]["archie"]["recruited"] = true
		Contacts.assign_to_room("archie", "lab")
		Contacts.assign_to_room("none", "lab")
		assert_eq(Contacts.contacts_in_room("lab"), [], "'none' should vacate the room")
	)

	run_case("award_contact_xp_levels_up_and_notifies", func():
		GameState.reset()
		GameState.state["contacts"]["archie"]["recruited"] = true
		Contacts.award_contact_xp("archie", "crafting", 80)
		assert_eq(GameState.state["contacts"]["archie"]["craftingSkill"], 2, "80 xp should cross the level-2 crafting threshold")
		var found := false
		for n in GameState.state["notifications"]:
			if n["text"].contains("Archie's crafting skill reached level 2"):
				found = true
		assert_true(found, "should notify on contact skill level-up")
	)

	# 21-contact-roles-sales-skill: salesSkill/salesXP use the same
	# skill-threshold-ladder mechanism (GameData.SALES_XP_LEVELS, business-
	# spec.md's [0, 0, 80, 220, 500, 1000]) as crafting/cultivating above.
	run_case("award_contact_xp_levels_up_sales_skill_and_notifies", func():
		GameState.reset()
		GameState.state["contacts"]["archie"]["recruited"] = true
		assert_eq(GameState.state["contacts"]["archie"]["salesSkill"], 1, "starts at level 1, same as crafting/cultivating")
		Contacts.award_contact_xp("archie", "sales", 80)
		assert_eq(GameState.state["contacts"]["archie"]["salesSkill"], 2, "80 xp should cross the level-2 sales threshold")
		var found := false
		for n in GameState.state["notifications"]:
			if n["text"].contains("Archie's sales skill reached level 2"):
				found = true
		assert_true(found, "should notify on contact skill level-up")
	)

	run_case("display_name_maps_known_contacts", func():
		assert_eq(Contacts.display_name("archie"), "Archie", "archie display name")
		assert_eq(Contacts.display_name("james"), "James", "james display name")
	)

	# ── 44-archie-combat-ally ────────────────────────────────────────────

	run_case("can_join_combat_requires_recruited_and_a_combat_kit", func():
		GameState.reset()
		assert_true(not Contacts.can_join_combat("archie"), "not recruited yet")

		GameState.state["contacts"]["archie"]["recruited"] = true
		assert_true(Contacts.can_join_combat("archie"), "recruited with a combat kit")

		# des has no combat kit defined in constants.json (combatHpMax 0)
		GameState.state["contacts"]["des"]["recruited"] = true
		assert_true(not Contacts.can_join_combat("des"), "recruited but no combat kit -- never eligible")
	)

	run_case("can_join_combat_needs_no_relation_threshold_once_recruited", func():
		GameState.reset()
		GameState.state["contacts"]["archie"]["recruited"] = true
		GameState.state["contacts"]["archie"]["relation"] = 0
		assert_true(Contacts.can_join_combat("archie"), "joining a defense fight needs no relation threshold, unlike can_recruit")
	)

	run_case("can_join_combat_blocks_while_on_ko_cooldown_then_reopens", func():
		GameState.reset()
		GameState.state["contacts"]["archie"]["recruited"] = true
		GameState.state["world"]["day"] = 5
		GameState.state["contacts"]["archie"]["koCooldownUntilDay"] = 7
		assert_true(not Contacts.can_join_combat("archie"), "still on cooldown")

		GameState.state["world"]["day"] = 7
		assert_true(Contacts.can_join_combat("archie"), "available again once the day reaches the cooldown day")
	)

	run_case("build_combat_ally_snapshots_the_contacts_current_combat_kit", func():
		GameState.reset()
		GameState.state["contacts"]["archie"]["combatHp"] = 30
		var ally := Contacts.build_combat_ally("archie")
		assert_eq(ally["contactId"], "archie")
		assert_eq(ally["name"], "Archie")
		assert_eq(ally["hp"], 30, "current combatHp, not combatHpMax")
		assert_eq(ally["hpMax"], 50)
		assert_eq(ally["attackMin"], 4)
		assert_eq(ally["attackMax"], 9)
		assert_eq(ally["slots"], [null, null])
		assert_true(not ally["koed"], "joins alive")
	)

	run_case("smelling_salts_clears_a_ko_cooldown_and_is_spent", func():
		GameState.reset()
		GameState.state["contacts"]["archie"]["recruited"] = true
		GameState.state["world"]["day"] = 10
		assert_eq(Contacts.ko_cooldown_contacts(), [], "nobody down")
		Crafting.inventory_add("smellingSalts", 1, 1)
		assert_true(not Contacts.use_smelling_salts("archie")["ok"], "not on cooldown")
		Contacts.knock_out("archie", 10)
		assert_eq(Contacts.ko_cooldown_contacts(), ["archie"])
		assert_true(not Contacts.can_join_combat("archie"))
		assert_true(Contacts.use_smelling_salts("archie")["ok"])
		assert_eq(GameState.state["contacts"]["archie"]["koCooldownUntilDay"], null)
		assert_true(Contacts.can_join_combat("archie"), "back on call")
		assert_eq(Crafting.inventory_qty("smellingSalts"), 0, "spent")
	)

	run_case("knock_out_sets_a_cooldown_relative_to_the_current_day", func():
		GameState.reset()
		Contacts.knock_out("archie", 10)
		assert_eq(GameState.state["contacts"]["archie"]["koCooldownUntilDay"], 12, "10 + koCooldownDays(2)")
	)

	run_case("replenish_after_combat_tops_up_hp_for_every_ally_that_fought", func():
		GameState.reset()
		GameState.state["contacts"]["archie"]["combatHp"] = 5
		Contacts.replenish_after_combat([{ "contactId": "archie" }])
		assert_eq(GameState.state["contacts"]["archie"]["combatHp"], 50)
	)

	# ── 45-archie-raid-assist ────────────────────────────────────────────

	run_case("can_assist_raid_requires_relation_at_or_above_the_raid_assist_threshold", func():
		GameState.reset()
		GameState.state["contacts"]["archie"]["recruited"] = true
		GameState.state["contacts"]["archie"]["relation"] = 49
		assert_true(not Contacts.can_assist_raid("archie"), "relation 49 < raidAssistThreshold 50")

		GameState.state["contacts"]["archie"]["relation"] = 50
		assert_true(Contacts.can_assist_raid("archie"), "relation meets the threshold exactly")
	)

	run_case("can_assist_raid_still_requires_can_join_combats_own_gates", func():
		GameState.reset()
		GameState.state["contacts"]["archie"]["relation"] = 100
		assert_true(not Contacts.can_assist_raid("archie"), "high relation alone isn't enough -- not recruited yet")

		GameState.state["contacts"]["archie"]["recruited"] = true
		assert_true(Contacts.can_assist_raid("archie"), "recruited and relation met")

		GameState.state["world"]["day"] = 5
		GameState.state["contacts"]["archie"]["koCooldownUntilDay"] = 7
		assert_true(not Contacts.can_assist_raid("archie"), "still on KO cooldown, regardless of relation")
	)

	run_case("can_assist_raid_is_false_for_a_contact_with_no_raid_assist_threshold_defined", func():
		GameState.reset()
		GameState.state["contacts"]["des"]["recruited"] = true
		GameState.state["contacts"]["des"]["relation"] = 1000
		assert_true(not Contacts.can_assist_raid("des"), "des has no combat kit -- can_join_combat excludes him regardless")
	)

	run_case("recruited_james_joins_combat_with_his_kit", func():
		GameState.reset()
		GameState.state["contacts"]["james"]["recruited"] = true
		assert_true(Contacts.can_join_combat("james"))
		var ally := Contacts.build_combat_ally("james")
		assert_eq(ally["hpMax"], 35)
		assert_eq(ally["attackMin"], 2)
		assert_eq(ally["attackMax"], 4)
		assert_eq(ally["speed"], 6)
	)

	run_case("recruiting_james_grants_a_level_2_dial_at_full_charge", func():
		GameState.reset()
		var stock_before: Dictionary = GameState.deep_copy(GameState.state["player"]["inventory"])
		var movements_before: Array = GameState.deep_copy(GameState.state["player"]["movementInventory"])
		assert_eq(GameState.state["contacts"]["james"]["dial"], null)
		Contacts.force_recruit("james")
		var dial: Dictionary = GameState.state["contacts"]["james"]["dial"]
		assert_eq(dial["level"], 2)
		assert_eq(dial["movement"]["archetype"], "recharge")
		assert_eq(dial["movement"], { "archetype": "recharge", "tier": 1 }, "the Movement carries no ore")
		assert_eq(dial["lenses"], [{ "ore": "time", "tier": 1 }], "a tier-1 time Lens is loaded")
		assert_eq(dial["loadedComplications"].size(), 2)
		assert_eq(dial["loadedComplications"][0]["recipeKey"], "timePearl")
		assert_eq(dial["loadedComplications"][0]["tier"], 3)
		assert_eq(dial["loadedComplications"][1]["recipeKey"], "healingBurst")
		assert_eq(dial["loadedComplications"][1]["tier"], 3)
		assert_eq(dial["currentCharge"], float(dial["maxCharge"]), "charge starts full")
		assert_eq(GameState.state["player"]["inventory"], stock_before, "player stock untouched")
		assert_eq(GameState.state["player"]["movementInventory"], movements_before)
		assert_eq(GameState.state["contacts"]["archie"]["dial"], null, "archie gets no Dial")
	)

	run_case("ally_dial_regens_daily_by_the_player_rules", func():
		GameState.reset()
		Contacts.force_recruit("james")
		var dial: Dictionary = GameState.state["contacts"]["james"]["dial"]
		dial["currentCharge"] = 0.0
		GameState.state["world"]["day"] += 1
		Dial.daily_regen()
		assert_eq(dial["currentCharge"], dial["rechargeRate"])
		Dial.daily_regen()
		assert_eq(dial["currentCharge"], dial["rechargeRate"], "once per day")
	)

	run_case("ally_dial_winds_and_levels_like_the_players", func():
		GameState.reset()
		Contacts.force_recruit("james")
		var dial: Dictionary = GameState.state["contacts"]["james"]["dial"]
		dial["currentCharge"] = 0.0
		GameState.state["player"]["orichalchum"]["time"] = 100
		assert_true(not Dial.wind(2, "james", "life")["ok"], "James has no life Lens to wind with")
		var result := Dial.wind(2, "james", "time")
		assert_true(result["ok"])
		assert_eq(dial["currentCharge"], 2.0)
		assert_true(GameState.state["player"]["orichalchum"]["time"] < 100, "calc comes from the player")
		dial["xp"] = GameData.DIAL_XP_LEVELS[3] - 10
		Dial.cast_complication(0, "james")
		assert_eq(dial["level"], 3)
		assert_eq(dial["capacityMax"], Dial.capacity_max(3))
	)

	run_case("old_save_with_kitless_james_adopts_the_new_combat_kit", func():
		GameState.reset()
		var save: Dictionary = GameState.state.duplicate(true)
		var james: Dictionary = save["contacts"]["james"]
		for key in ["combatHpMax", "combatHp", "combatAttackMin", "combatAttackMax", "combatSpeed", "koCooldownDays"]:
			james[key] = 0
		save["contacts"]["archie"]["combatHp"] = 7
		var out: Dictionary = SaveManager.backfill_defaults(save)
		assert_eq(out["contacts"]["james"]["combatHpMax"], 35)
		assert_eq(out["contacts"]["james"]["combatSpeed"], 6)
		assert_eq(out["contacts"]["archie"]["combatHp"], 7, "a contact that already had a kit is untouched")
	)

	run_case("owen_is_hidden_unrecruitable_and_has_no_combat_kit", func():
		GameState.reset()
		var owen: Dictionary = GameState.state["contacts"]["owen"]
		assert_true(not owen["unlocked"])
		assert_true(not owen["recruitable"])
		assert_eq(owen["combatHpMax"], 0)
		assert_eq(Contacts.display_name("owen"), "Owen")
	)

	run_case("recruiting_owen_applies_his_starting_cultivating_xp_once", func():
		GameState.reset()
		var owen: Dictionary = GameState.state["contacts"]["owen"]
		assert_eq(owen["cultivatingXP"], 0, "nothing before he joins")
		Contacts.force_recruit("owen")
		assert_eq(owen["cultivatingXP"], 40)
		assert_eq(owen["cultivatingSkill"], 1)
		assert_eq(owen["craftingXP"], 0)
		Contacts.force_recruit("owen")
		assert_eq(owen["cultivatingXP"], 40, "a repeat recruit adds nothing")
	)

	run_case("loading_a_save_with_owen_already_recruited_adds_no_starting_xp", func():
		GameState.reset()
		var save: Dictionary = GameState.state.duplicate(true)
		save["contacts"]["owen"]["recruited"] = true
		save["contacts"]["owen"]["cultivatingXP"] = 6
		var out: Dictionary = SaveManager.backfill_defaults(save)
		assert_eq(out["contacts"]["owen"]["cultivatingXP"], 6)
	)

	run_case("a_contact_without_starting_xp_joins_with_none", func():
		GameState.reset()
		Contacts.force_recruit("james")
		assert_eq(GameState.state["contacts"]["james"]["cultivatingXP"], 0)
		assert_eq(GameState.state["contacts"]["james"]["craftingXP"], 0)
	)

	run_case("owen_contact_xp_never_levels_past_his_skill_cap_of_3", func():
		GameState.reset()
		Contacts.award_contact_xp("owen", "cultivating", 1000000)
		Contacts.award_contact_xp("owen", "crafting", 1000000)
		assert_eq(GameState.state["contacts"]["owen"]["cultivatingSkill"], 3)
		assert_eq(GameState.state["contacts"]["owen"]["craftingSkill"], 3)
		Contacts.award_contact_xp("archie", "crafting", 1000000)
		assert_eq(GameState.state["contacts"]["archie"]["craftingSkill"], GameData.CRAFTING_XP_LEVELS.size() - 1, "uncapped contacts still reach the ladder max")
	)

	run_case("room_free_roles_open_only_via_their_role_flags", func():
		GameState.reset()
		Contacts.force_recruit("archie")
		assert_eq(Contacts.available_roles("archie"), [])
		assert_true(not Contacts.set_role("archie", "sales")["ok"], "Sales not open before its flag")
		GameState.state["flags"]["bizArchieSalesRole"] = true
		assert_eq(Contacts.available_roles("archie"), ["sales"])
		assert_true(not Contacts.set_role("archie", "production")["ok"], "Archie never gets Production")
		GameState.state["flags"]["bizOwenCultivationRole"] = true
		assert_eq(Contacts.available_roles("owen"), ["cultivation"])
		GameState.state["flags"]["bizOwenProductionRole"] = true
		GameState.state["flags"]["bizJamesProductionRole"] = true
		assert_eq(Contacts.available_roles("owen"), ["cultivation", "production"])
		assert_eq(Contacts.available_roles("james"), ["production"])
	)

	run_case("set_role_and_assign_to_room_are_mutually_exclusive", func():
		GameState.reset()
		Contacts.force_recruit("archie")
		GameState.state["flags"]["bizArchieSalesRole"] = true
		Contacts.assign_to_room("archie", "lab")
		assert_true(Contacts.set_role("archie", "sales")["ok"])
		assert_eq(GameState.state["contacts"]["archie"]["assignedRoom"], null, "role clears the room")
		assert_eq(Contacts.role_of("archie"), "sales")
		Contacts.assign_to_room("archie", "lab")
		assert_eq(GameState.state["contacts"]["archie"]["assignedRole"], null, "room clears the role")
		assert_eq(Contacts.role_of("archie"), "production")
	)

	run_case("seated_contacts_hold_a_role_only_by_staffing_its_room", func():
		GameState.reset()
		GameState.state["contacts"]["des"]["recruited"] = true
		assert_true(not Contacts.holds_room_free_role("des"))
		assert_true(not Contacts.set_role("des", "sales")["ok"])
		Contacts.assign_to_room("des", "ops")
		assert_eq(Contacts.contacts_in_role("sales"), ["des"])
	)

	run_case("several_contacts_may_share_a_role", func():
		GameState.reset()
		for id in ["owen", "james"]:
			Contacts.force_recruit(id)
		GameState.state["flags"]["bizOwenProductionRole"] = true
		GameState.state["flags"]["bizJamesProductionRole"] = true
		Contacts.set_role("owen", "production")
		Contacts.set_role("james", "production")
		assert_eq(Contacts.contacts_in_role("production"), ["james", "owen"])
	)

	run_case("home_raid_debrief_recruits_archie", func():
		GameState.reset()
		for event_id in ["prologue_home_raid_debrief_win", "prologue_home_raid_debrief_loss"]:
			GameState.reset()
			var recruit_ops: Array = GameData.EVENTS[event_id]["on_complete"].filter(func(e): return e["op"] == "recruit_contact")
			Events.apply_effects(recruit_ops)
			assert_true(GameState.state["contacts"]["archie"]["recruited"], "%s recruits Archie" % event_id)
	)


func _make_recruitable(contact_id: String) -> void:
	var c: Dictionary = GameState.state["contacts"][contact_id]
	c["unlocked"] = true
	c["recruitable"] = true
	c["relation"] = 10
	c["recruitThreshold"] = 80
