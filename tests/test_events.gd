extends "res://tests/test_base.gd"

const Fixtures := preload("res://tests/support/fixtures.gd")
const Preferences := preload("res://systems/preferences.gd")


# M1-LONDON D5's `choices` card type — installed as a synthetic event so
# these tests don't depend on ticket 09's real content. Returns the
# original GameData.EVENTS so callers can restore it afterward.
func _install_choice_event() -> Dictionary:
	var original_events: Dictionary = GameData.EVENTS
	GameData.EVENTS = GameData.EVENTS.duplicate()
	GameData.EVENTS["test_choice_event"] = {
		"id": "test_choice_event",
		"cards": [
			{ "type": "narration", "key": "setup", "label": null, "speaker": null, "text": "Setup" },
			{
				"type": "choice", "key": "pick", "label": null, "speaker": null, "text": "Pick one",
				"choices": [
					{ "label": "Give £20", "effects": [{ "op": "add", "path": "player.cash", "value": -20 }], "result_text": "You handed over the cash." },
					{ "label": "Walk away", "effects": [], "result_text": "You walked away." },
				],
			},
			{ "type": "narration", "key": "aftermath", "label": null, "speaker": null, "text": "Aftermath" },
		],
		"on_complete": [{ "op": "set_flag", "flag": "choiceEventDone", "value": true }],
	}
	return original_events


# A one-card event with `at` timing; returns the original GameData.EVENTS.
func _install_timed_event(block: String, advance: bool) -> Dictionary:
	var original_events: Dictionary = GameData.EVENTS
	GameData.EVENTS = GameData.EVENTS.duplicate()
	GameData.EVENTS["test_timed_event"] = {
		"id": "test_timed_event",
		"at": { "block": block, "advance": advance },
		"cards": [{ "type": "narration", "label": null, "speaker": null, "text": "Later." }],
		"on_complete": [{ "op": "set_screen", "screen": "phone" }],
	}
	return original_events


# A choice card whose first option is a check at fixed odds `p` (no mods,
# clamp [0, 1]) and whose second is a plain option.
static func _check_choice_card(p: float) -> Dictionary:
	return {
		"type": "choice", "key": "push", "label": null, "speaker": null, "text": "Push your luck?",
		"choices": [
			{
				"id": "push", "label": "Push for more",
				"check": { "base": p, "mods": [], "min": 0.0, "max": 1.0 },
				"success": { "result_text": "It worked.", "effects": [{ "op": "add", "path": "player.cash", "value": 30 }], "goto": null },
				"fail": { "result_text": "It didn't.", "effects": [{ "op": "set_flag", "flag": "checkFailed", "value": true }], "goto": null },
			},
			{ "id": "leave", "label": "Leave it", "effects": [], "result_text": "You left it." },
		],
	}


func _install_check_event(p: float) -> Dictionary:
	var original_events: Dictionary = GameData.EVENTS
	GameData.EVENTS = GameData.EVENTS.duplicate()
	GameData.EVENTS["test_check_event"] = {
		"id": "test_check_event",
		"cards": [
			{ "type": "narration", "key": "setup", "label": null, "speaker": null, "text": "Setup" },
			_check_choice_card(p),
			{ "type": "narration", "key": "aftermath", "label": null, "speaker": null, "text": "Aftermath" },
		],
		"on_complete": [],
	}
	return original_events


# The check event with an optional Prophet's Breath mod (+0.25) on its check option.
func _install_item_check_event(p: float, consume: bool) -> Dictionary:
	var original_events := _install_check_event(p)
	GameData.EVENTS["test_check_event"]["cards"][1]["choices"][0]["check"]["mods"] = [
		{ "item": "prophetsBreath", "optional": true, "consume": consume, "add": 0.25, "label": "Breath" },
	]
	return original_events


func _load_dial_complication(recipe: String, tier: int, charge: int) -> void:
	var dial: Dictionary = Dial.new_dial()
	dial["currentCharge"] = charge
	dial["maxCharge"] = charge
	dial["loadedComplications"] = [{ "recipeKey": recipe, "tier": tier, "detent": 0 }]
	GameState.state["player"]["dial"] = dial


# The check event with an Enhancement Powder `bonus` effect (+0.15, lasting
# for later "physical" entry checks) on its check option.
func _install_powder_event(p: float) -> Dictionary:
	var original_events := _install_check_event(p)
	var check: Dictionary = GameData.EVENTS["test_check_event"]["cards"][1]["choices"][0]["check"]
	check["tags"] = ["physical"]
	check["mods"] = [
		{ "item": "enhancementPowder", "optional": true, "label": "Powder", "effect": { "kind": "bonus", "add": 0.15, "tags": ["physical"], "label": "Powder" } },
	]
	return original_events


# The check event with `tags` on its check (clamp [0, 1]) and no authored mods.
func _install_tagged_event(p: float, tags: Array) -> Dictionary:
	var original_events := _install_check_event(p)
	GameData.EVENTS["test_check_event"]["cards"][1]["choices"][0]["check"]["tags"] = tags
	return original_events


# A no-roll item option: card 1's option 0 needs a toggled Blast (unlock, plus
# a −0.15 next-check-only mod); card 2 and card 3 are plain checks.
func _install_no_roll_item_event() -> Dictionary:
	var original_events: Dictionary = GameData.EVENTS
	GameData.EVENTS = GameData.EVENTS.duplicate()
	var second_check := _check_choice_card(0.5)
	second_check["key"] = "push2"
	GameData.EVENTS["test_no_roll_item"] = {
		"id": "test_no_roll_item",
		"cards": [
			{ "type": "narration", "key": "c1", "label": null, "speaker": null, "text": "Setup" },
			{
				"type": "choice", "key": "window", "label": null, "speaker": null, "text": "The window.",
				"choices": [
					{
						"id": "blast", "label": "Blow it in",
						"requires": { "item": "blast", "optional": true, "display": "disable" },
						"items": [{ "item": "blast", "optional": true, "label": "Blast", "effect": { "kind": "unlock", "nextCheck": { "add": -0.15 } } }],
						"effects": [{ "op": "set_flag", "flag": "windowBlown", "value": true }],
						"result_text": "Glass everywhere.",
					},
					{ "id": "walk", "label": "Walk", "effects": [], "result_text": "Walked." },
				],
			},
			_check_choice_card(0.5),
			second_check,
			{ "type": "narration", "key": "c5", "label": null, "speaker": null, "text": "Aftermath" },
		],
		"on_complete": [],
	}
	return original_events


# The check event with a multi-attempt check: each success adds one Time
# Pearl, result text keyed by success count for 0 and 2 (others fall back).
func _install_attempts_check_event(p: float, attempts: int) -> Dictionary:
	var original_events := _install_check_event(p)
	var option: Dictionary = GameData.EVENTS["test_check_event"]["cards"][1]["choices"][0]
	option["check"]["attempts"] = attempts
	option["check"]["perSuccess"] = [{ "op": "add_item", "item": "timePearl", "qty": 1 }]
	option["bySuccesses"] = {
		"0": { "result_text": "None took.", "effects": [{ "op": "set_flag", "flag": "noneTook", "value": true }] },
		"2": { "result_text": "Two took.", "effects": [] },
	}
	return original_events


# Gated options and short branches: option 0 needs £50 (disabled with a
# reason) and jumps to card 3; option 1 needs secretFlag (hidden); option 2
# is plain; option 3 is a sure check whose success jumps to card 3. Card 2
# is the branch a goto skips.
func _install_demo_hub() -> Dictionary:
	var original_events: Dictionary = GameData.EVENTS
	var f := FileAccess.open("res://tests/fixtures/demo_hub_questions.json", FileAccess.READ)
	GameData.EVENTS = original_events.duplicate()
	GameData.EVENTS["demo_hub_questions"] = JSON.parse_string(f.get_as_text())
	f.close()
	return original_events


func _install_gated_event() -> Dictionary:
	var original_events: Dictionary = GameData.EVENTS
	GameData.EVENTS = GameData.EVENTS.duplicate()
	GameData.EVENTS["test_gated_event"] = {
		"id": "test_gated_event",
		"cards": [
			{ "type": "narration", "key": "setup", "label": null, "speaker": null, "text": "Setup" },
			{
				"type": "choice", "key": "pick", "label": null, "speaker": null, "text": "Pick one",
				"choices": [
					{ "id": "pay", "label": "Pay", "requires": { "cash": { "atLeast": 50 }, "display": "disable", "reason": "Needs £50" }, "effects": [{ "op": "add", "path": "player.cash", "value": -50 }], "result_text": "Paid.", "goto": 3 },
					{ "id": "secret", "label": "Secret", "requires": { "flag": "secretFlag" }, "effects": [], "result_text": "Secret." },
					{ "id": "walk", "label": "Walk", "effects": [], "result_text": "Walked." },
					{
						"id": "push", "label": "Push",
						"check": { "base": 1.0, "mods": [], "min": 0.0, "max": 1.0 },
						"success": { "result_text": "Pushed through.", "effects": [], "goto": 3 },
						"fail": { "result_text": "Stalled.", "effects": [], "goto": null },
					},
				],
			},
			{ "type": "narration", "key": "branch", "label": null, "speaker": null, "text": "Branch", "image": "res://branch.png" },
			{ "type": "narration", "key": "rejoin", "label": null, "speaker": null, "text": "Rejoin" },
		],
		"on_complete": [],
	}
	return original_events


static func _texts(cards: Array) -> Array:
	return cards.map(func(c: Dictionary) -> String: return c["text"])


# ui-vision.md §11: a choice event whose first option carries an "image"
# key, followed by a card with no "image" key (sticky) and a card that
# explicitly clears it (image: null) -- Events.current_image_path()'s own
# fixtures.
# Card-level routing (R§3.9a "Goto"): card 0 routes to 3 on routeFlag, else
# to 2; card 2 ends the event; card 3 jumps to 5. Cards 1 and 4 are skipped.
func _install_routed_event() -> Dictionary:
	var original_events: Dictionary = GameData.EVENTS
	GameData.EVENTS = GameData.EVENTS.duplicate()
	GameData.EVENTS["test_routed_event"] = {
		"id": "test_routed_event",
		"cards": [
			{ "type": "narration", "key": "setup", "label": null, "speaker": null, "text": "Setup", "goto": [{ "if": { "flag": "routeFlag" }, "card": 3 }, { "card": 2 }] },
			{ "type": "narration", "key": "skipped", "label": null, "speaker": null, "text": "Skipped", "image": "res://skipped.png" },
			{ "type": "narration", "key": "else", "label": null, "speaker": null, "text": "Else", "image": "res://else.png", "end": true },
			{ "type": "narration", "key": "flagged", "label": null, "speaker": null, "text": "Flagged", "image": "res://flagged.png", "goto": 5 },
			{ "type": "narration", "key": "never", "label": null, "speaker": null, "text": "Never", "image": "res://never.png" },
			{ "type": "narration", "key": "finale", "label": null, "speaker": null, "text": "Finale" },
		],
		"on_complete": [{ "op": "set_flag", "flag": "routedDone", "value": true }],
	}
	return original_events


# An alert fixture: card 1 raises/lowers alert; card 2 holds an Unseen-only
# option, a Suspicious-or-worse option, an alertByTier check and a loot option.
func _install_alert_event() -> Dictionary:
	var original_events: Dictionary = GameData.EVENTS
	GameData.EVENTS = GameData.EVENTS.duplicate()
	GameData.EVENTS["test_alert_event"] = {
		"id": "test_alert_event",
		"cards": [
			{ "type": "narration", "label": null, "speaker": null, "text": "Setup" },
			{ "type": "choice", "key": "noise", "label": null, "speaker": null, "text": "Noise?", "choices": [
				{ "label": "Kick it", "effects": [{ "op": "alert", "add": 1 }], "result_text": "Bang." },
				{ "label": "Blast it", "effects": [{ "op": "alert", "atLeast": 2 }], "result_text": "BANG." },
				{ "label": "Wait", "effects": [], "result_text": "Quiet." },
			] },
			{ "type": "choice", "key": "gate", "label": null, "speaker": null, "text": "Gate", "choices": [
				{ "label": "Sneak", "requires": { "alert": { "atMost": 0 }, "display": "disable" }, "effects": [], "result_text": "In." },
				{ "label": "Calm them", "requires": { "alert": { "atLeast": 1 }, "display": "disable" }, "effects": [], "result_text": "Calm." },
				{ "label": "Creep", "check": { "base": 0.5, "mods": [{ "alertByTier": [0.0, -0.10, -0.25] }], "min": 0.0, "max": 1.0 },
					"success": { "result_text": "s", "effects": [] }, "fail": { "result_text": "f", "effects": [] } },
				{ "label": "Loot", "effects": [{ "op": "loot_raid_vein" }], "result_text": "Pockets full." },
			] },
		],
		"on_complete": [{ "op": "set_screen", "screen": "phone" }],
	}
	return original_events


# Gives the alert fixture's "Kick it" option (card 1, option 0) a cover.
func _set_kick_cover(cover: Dictionary) -> void:
	GameData.EVENTS["test_alert_event"]["cards"][1]["choices"][0]["effects"] = [{ "op": "alert", "add": 1, "cover": cover }]


func _install_image_choice_event() -> Dictionary:
	var original_events: Dictionary = GameData.EVENTS
	GameData.EVENTS = GameData.EVENTS.duplicate()
	GameData.EVENTS["test_image_choice_event"] = {
		"id": "test_image_choice_event",
		"cards": [
			{ "type": "narration", "label": null, "speaker": null, "text": "Setup" },
			{
				"type": "choice", "label": null, "speaker": null, "text": "Pick one",
				"choices": [
					{ "label": "With image", "effects": [], "result_text": "Resolved with image.", "image": "res://assets/combat/dummy/attack.png" },
					{ "label": "No image", "effects": [], "result_text": "Resolved with no image." },
				],
			},
			{ "type": "narration", "label": null, "speaker": null, "text": "Sticky" },
			{ "type": "narration", "label": null, "speaker": null, "text": "Cleared", "image": null },
		],
		"on_complete": [{ "op": "set_flag", "flag": "imageChoiceEventDone", "value": true }],
	}
	return original_events


# vein-raiding ticket 02: fixtures for a faction-owned site (paired with
# Fixtures.site_with_vein).
static func _faction_vein_of_level(level: int, ore_type: String, security: String = "none", faction_id: String = "collective") -> Dictionary:
	return {
		"id": "fv_test", "factionId": faction_id, "oreType": ore_type, "growth": 20 * level - 10,
		"rampantDays": 0, "security": "warded" if security == "guarded" else security, "guards": FactionSim.stockpile_counts(1 if security == "guarded" else 0),
		"location": "Test St, nowhere", "claimedOnDay": 0, "district": "shoreditch",
		"siteId": "s1", "hospitability": { "tier": "fair", "bonuses": [] },
	}


func _finish_scripted_fight() -> void:
	var fight: Dictionary = GameState.state["combat"]
	if CombatRounds.is_demo(fight):
		Combat.demo_step()
		Combat.demo_step()
	else:
		fight["coach"] = null
		fight["combatants"][1]["hp"] = 1
		Combat.choose_move("strike", 1)
	Combat.exit_combat()


func run() -> void:
	run_case("schema_all_event_files_validate", func():
		var errors := GameData.validate_tables(GameData.snapshot())
		var relevant := errors.filter(func(e): return e.begins_with("events"))
		assert_eq(relevant, [], "event tables should validate cleanly: %s" % str(relevant))
		assert_true(not GameData.EVENTS.is_empty(), "no event files were loaded from data/events/")
	)

	run_case("sell_ore_at_market_pays_todays_quote_and_removes_ore", func():
		GameState.reset()
		var ore: Dictionary = GameState.state["player"]["orichalchum"]
		ore["time"] = 5
		var cash_before: int = GameState.state["player"]["cash"]
		var unit: int = Market.quote("ore", "time")
		Events.apply_effects([{ "op": "sell_ore_at_market", "type": "time", "qtyContextKey": "calcQty" }], { "calcQty": 3 })
		assert_eq(ore["time"], 2, "3 calc removed")
		assert_eq(GameState.state["player"]["cash"], cash_before + Market.line_total("ore", unit, 3), "paid quote x qty")
	)

	run_case("sell_ore_at_market_caps_at_held_ore", func():
		GameState.reset()
		var ore: Dictionary = GameState.state["player"]["orichalchum"]
		ore["time"] = 1
		Events.apply_effects([{ "op": "sell_ore_at_market", "type": "time", "qty": 4 }])
		assert_eq(ore["time"], 0, "only the held calc goes")
	)

	run_case("sell_ore_at_market_spends_shared_then_stash", func():
		GameState.reset()
		GameState.state["player"]["orichalchum"]["time"] = 2
		GameState.state["player"]["stash"]["orichalchum"]["time"] = 3
		Events.apply_effects([{ "op": "sell_ore_at_market", "type": "time", "qty": 4 }])
		assert_eq(GameState.state["player"]["orichalchum"]["time"], 0, "shared first")
		assert_eq(Stash.stashed_ore_qty("time"), 1, "stash covers the rest")
	)

	run_case("ore_path_condition_met_by_stash_alone", func():
		GameState.reset()
		GameState.state["player"]["stash"]["orichalchum"]["fate"] = 2
		assert_true(Events.condition_met({ "path": "player.orichalchum.fate", "atLeast": 2 }), "stash counts")
		assert_true(not Events.condition_met({ "path": "player.orichalchum.fate", "atLeast": 3 }), "not more than held")
	)

	run_case("item_requirement_and_spend_use_stash_keep_tier", func():
		GameState.reset()
		GameState.state["player"]["stash"]["inventory"]["rewind"] = { "3": 1 }
		assert_true(Events.condition_met({ "item": "rewind" }), "stash-only item meets requirement")
		assert_eq(Events.item_source("rewind"), "inventory", "payable")
		assert_eq(Events.item_tier_scale("rewind"), Events.item_tier_scale("rewind", 3), "scale reads stashed tier")
		assert_eq(Events._pay_item("rewind", "inventory"), 3, "tier spent")
		assert_eq(Stash.stashed_item_qty("rewind"), 0, "stash unit gone")
	)

	run_case("item_spend_prefers_shared_over_stash", func():
		GameState.reset()
		Crafting.inventory_add("rewind", 2, 1)
		GameState.state["player"]["stash"]["inventory"]["rewind"] = { "2": 1 }
		Events._pay_item("rewind", "inventory")
		assert_eq(Crafting.inventory_qty("rewind"), 0, "shared spent first")
		assert_eq(Stash.stashed_item_qty("rewind"), 1, "stash untouched")
	)

	# Bugfixes ticket (col_a1_intro Continue softlock): screens only swap on
	# EventBus.screen_changed, fired by Nav.go_to() -- Events.advance() never
	# calls that on its own, so on_complete is the only place left to
	# navigate away once an event finishes. An event that forgets a
	# "set_screen" op (or a self-navigating op like "start_home_raid_combat")
	# leaves the EventScreen mounted forever with a Continue button that now
	# dereferences a null state.event: it visibly does nothing. This is a
	# future-facing guard -- any event authored from now on that forgets to
	# navigate away fails schema validation immediately, the same way
	# grant_vein_is_no_longer_a_valid_effect_op below catches a retired op.
	run_case("schema_validation_flags_an_event_whose_on_complete_never_navigates_away", func():
		var original_events: Dictionary = GameData.EVENTS
		GameData.EVENTS = GameData.EVENTS.duplicate()
		GameData.EVENTS["test_stuck_on_complete"] = {
			"id": "test_stuck_on_complete",
			"cards": [{ "type": "narration", "label": null, "speaker": null, "text": "Card 1" }],
			"on_complete": [{ "op": "set_flag", "flag": "someFlag", "value": true }],
		}

		var errors := GameData.validate_tables(GameData.snapshot())
		var relevant := errors.filter(func(e): return e.begins_with("events.test_stuck_on_complete"))
		assert_true(relevant.size() > 0, "an on_complete with no set_screen (and no self-navigating op) should fail validation")

		GameData.EVENTS = original_events
	)

	run_case("schema_validation_accepts_an_on_complete_ending_in_set_screen", func():
		var original_events: Dictionary = GameData.EVENTS
		GameData.EVENTS = GameData.EVENTS.duplicate()
		GameData.EVENTS["test_navigates_fine"] = {
			"id": "test_navigates_fine",
			"cards": [{ "key": "c1", "type": "narration", "label": null, "speaker": null, "text": "Card 1" }],
			"on_complete": [{ "op": "set_flag", "flag": "someFlag", "value": true }, { "op": "set_screen", "screen": "map" }],
		}

		var errors := GameData.validate_tables(GameData.snapshot())
		var relevant := errors.filter(func(e): return e.begins_with("events.test_navigates_fine"))
		assert_eq(relevant, [], "an on_complete ending in set_screen should validate cleanly")

		GameData.EVENTS = original_events
	)

	run_case("schema_validation_accepts_an_on_complete_that_only_launches_home_raid_combat", func():
		var original_events: Dictionary = GameData.EVENTS
		GameData.EVENTS = GameData.EVENTS.duplicate()
		GameData.EVENTS["test_combat_navigates_itself"] = {
			"id": "test_combat_navigates_itself",
			"cards": [{ "key": "c1", "type": "narration", "label": null, "speaker": null, "text": "Card 1" }],
			"on_complete": [{ "op": "start_home_raid_combat" }],
		}

		var errors := GameData.validate_tables(GameData.snapshot())
		var relevant := errors.filter(func(e): return e.begins_with("events.test_combat_navigates_itself"))
		assert_eq(relevant, [], "start_home_raid_combat navigates itself (systems/combat.gd's _start_combat) -- no separate set_screen needed")

		GameData.EVENTS = original_events
	)

	run_case("schema_validation_accepts_an_on_complete_that_only_chains_into_another_event", func():
		var original_events: Dictionary = GameData.EVENTS
		GameData.EVENTS = GameData.EVENTS.duplicate()
		GameData.EVENTS["test_chains_on"] = {
			"id": "test_chains_on",
			"cards": [{ "key": "c1", "type": "narration", "label": null, "speaker": null, "text": "Card 1" }],
			"on_complete": [{ "op": "start_event", "event": "prologue_cold_open" }],
		}

		var errors := GameData.validate_tables(GameData.snapshot())
		var relevant := errors.filter(func(e): return e.begins_with("events.test_chains_on"))
		assert_eq(relevant, [], "start_event navigates to the chained event -- no separate set_screen needed")

		GameData.EVENTS = original_events
	)

	run_case("card_key_helpers_and_capped_walks", func():
		GameState.reset()
		var original_events: Dictionary = GameData.EVENTS
		GameData.EVENTS = GameData.EVENTS.duplicate()
		GameData.EVENTS["test_walk_event"] = {
			"id": "test_walk_event",
			"cards": [
				{ "type": "narration", "key": "a", "label": null, "speaker": null, "text": "A" },
				{ "type": "narration", "key": "b", "label": null, "speaker": null, "text": "B" },
				{ "type": "narration", "key": "c", "label": null, "speaker": null, "text": "C" },
			],
			"on_complete": [],
		}
		assert_eq(Events.card_index("test_walk_event", "c"), 2)
		Events.start_event("test_walk_event")
		assert_eq(Events.current_card_key(), "a")
		assert_true(advance_to_card("c"), "walk reaches c")
		assert_eq(Events.current_card_key(), "c")
		assert_true(finish_event(), "finish ends the event")
		assert_eq(GameState.state["event"], null)
		assert_eq(Events.current_card_key(), "")

		# Cap trips with a clear message instead of hanging.
		Events.start_event("test_walk_event")
		assert_true(not advance_to_card("c", 1), "cap of 1 cannot reach c")
		assert_true(not finish_event(1), "cap of 1 cannot finish")
		var failures: Array = _case_failures.duplicate()
		_case_failures.clear()
		assert_eq(failures.size(), 2)
		assert_true("test_walk_event" in failures[0] and "'c'" in failures[0] and "last key seen: 'a'" in failures[0], failures[0])
		assert_true("test_walk_event" in failures[1] and "exceeded 1 steps" in failures[1], failures[1])

		# Unknown key is an error, not a silent pass (push_error -> -1).
		assert_eq(Events.card_index("test_walk_event", "nope"), -1)
		GameData.EVENTS = original_events
	)

	run_case("start_event_sets_state_and_screen", func():
		GameState.reset()
		Events.start_event("prologue_cold_open")
		assert_eq(GameState.state["event"]["eventId"], "prologue_cold_open")
		assert_eq(Events.current_card_key(), "c1")
		assert_eq(GameState.state["event"]["snapshots"], [])
		assert_eq(GameState.state["currentScreen"], "event")
	)

	run_case("advance_reveals_next_card_and_pushes_a_snapshot", func():
		GameState.reset()
		Events.start_event("prologue_cold_open")
		Events.advance()
		assert_eq(Events.current_card_key(), "c2", "should advance to card 1")
		assert_eq(GameState.state["event"]["snapshots"].size(), 1, "should push one snapshot")
	)

	run_case("revealed_cards_grows_with_cardIndex", func():
		GameState.reset()
		Events.start_event("prologue_cold_open")
		assert_eq(Events.revealed_cards().size(), 1, "only card 0 revealed at the start")
		Events.advance()
		assert_eq(Events.revealed_cards().size(), 2, "advancing reveals one more card")
	)

	run_case("apply_effects_covers_every_op", func():
		GameState.reset()
		var original_events: Dictionary = GameData.EVENTS
		GameData.EVENTS = GameData.EVENTS.duplicate()
		GameData.EVENTS["test_all_ops"] = {
			"id": "test_all_ops",
			"cards": [{ "type": "narration", "label": null, "speaker": null, "text": "Card 1" }],
			"on_complete": [
				{ "op": "set_flag", "flag": "metArchie", "value": true },
				{ "op": "add", "path": "player.cash", "value": 10 },
				{ "op": "add", "path": "contacts.james.unlocked", "value": true },
				{ "op": "add_ore", "type": "time", "qty": 5 },
				{ "op": "add_item", "item": "timePearl", "qty": 2 },
				{ "op": "relation", "contact": "archie", "value": 3 },
				{ "op": "notify", "text": "Test notification" },
				{ "op": "set_stage", "value": "free" },
				{ "op": "set_screen", "screen": "home" },
			],
		}

		var cash_before: int = GameState.state["player"]["cash"]
		var archie_relation_before: int = GameState.state["contacts"]["archie"]["relation"]

		Events.start_event("test_all_ops")
		Events.advance()  # only card -> final continue -> on_complete + clear

		assert_eq(GameState.state["event"], null, "event should clear after the final continue")
		assert_true(GameState.state["flags"]["metArchie"], "set_flag")
		assert_eq(GameState.state["player"]["cash"], cash_before + 10, "add: numeric + numeric sums")
		assert_eq(GameState.state["contacts"]["james"]["unlocked"], true, "add: non-numeric target assigns outright")
		assert_eq(GameState.state["player"]["orichalchum"]["time"], 5, "add_ore")
		assert_eq(Crafting.inventory_qty("timePearl"), 2, "add_item")
		assert_eq(GameState.state["contacts"]["archie"]["relation"], archie_relation_before + 3, "relation")

		var found_notif := false
		for n in GameState.state["notifications"]:
			if n["text"] == "Test notification":
				found_notif = true
		assert_true(found_notif, "notify")
		assert_eq(GameState.state["flags"]["tutorialStage"], "free", "set_stage")
		assert_eq(GameState.state["currentScreen"], "home", "set_screen")

		GameData.EVENTS = original_events
	)

	# Ticket 12: set_screen targeting "phone" specifically must also reset
	# phoneNav to its home view (same as every other route-to-phone-home
	# call site) -- a plain set_screen to anything else must leave phoneNav
	# alone.
	run_case("set_screen_to_phone_also_resets_phoneNav_to_home", func():
		GameState.reset()
		GameState.state["phoneNav"]["app"] = "messages"
		GameState.state["phoneNav"]["selectedAxis"] = "economic"
		GameState.state["phoneNav"]["confirmingNewGame"] = true
		var original_events: Dictionary = GameData.EVENTS
		GameData.EVENTS = GameData.EVENTS.duplicate()
		GameData.EVENTS["test_set_screen_phone"] = {
			"id": "test_set_screen_phone",
			"cards": [{ "type": "narration", "label": null, "speaker": null, "text": "Card 1" }],
			"on_complete": [{ "op": "set_screen", "screen": "phone" }],
		}

		Events.start_event("test_set_screen_phone")
		Events.advance()

		assert_eq(GameState.state["currentScreen"], "phone", "set_screen should navigate to phone")
		assert_eq(GameState.state["phoneNav"]["app"], "home", "targeting phone should reset phoneNav to the grid")
		assert_eq(GameState.state["phoneNav"]["selectedAxis"], null, "phoneNav.selectedAxis should reset")
		assert_eq(GameState.state["phoneNav"]["confirmingNewGame"], false, "phoneNav.confirmingNewGame should reset")

		GameData.EVENTS = original_events
	)

	run_case("set_screen_to_a_non_phone_target_leaves_phoneNav_untouched", func():
		GameState.reset()
		GameState.state["phoneNav"]["app"] = "messages"
		var original_events: Dictionary = GameData.EVENTS
		GameData.EVENTS = GameData.EVENTS.duplicate()
		GameData.EVENTS["test_set_screen_hq"] = {
			"id": "test_set_screen_hq",
			"cards": [{ "type": "narration", "label": null, "speaker": null, "text": "Card 1" }],
			"on_complete": [{ "op": "set_screen", "screen": "hq" }],
		}

		Events.start_event("test_set_screen_hq")
		Events.advance()

		assert_eq(GameState.state["currentScreen"], "hq", "set_screen should navigate to hq")
		assert_eq(GameState.state["phoneNav"]["app"], "messages", "a non-phone target must not touch phoneNav")

		GameData.EVENTS = original_events
	)

	# ── grant_vein retired (vein-raiding ticket 09) ─────────────────────

	run_case("grant_vein_is_no_longer_a_valid_effect_op", func():
		assert_true(not GameData.VALID_EFFECT_OPS.has("grant_vein"), "grant_vein must not be in the effect-op vocabulary")

		var original_events: Dictionary = GameData.EVENTS
		GameData.EVENTS = GameData.EVENTS.duplicate()
		GameData.EVENTS["test_grant_vein_retired"] = {
			"id": "test_grant_vein_retired",
			"cards": [{ "type": "narration", "label": null, "speaker": null, "text": "Card 1" }],
			"on_complete": [
				{ "op": "grant_vein", "vein": { "oreType": "fate", "growth": 20, "rampantDays": 0, "security": "none", "location": "Test St, nowhere", "district": "shoreditch", "hospitability": { "tier": "fair", "bonuses": [] } } },
			],
		}

		var errors := GameData.validate_tables(GameData.snapshot())
		var relevant := errors.filter(func(e): return e.begins_with("events.test_grant_vein_retired"))
		assert_true(relevant.size() > 0, "an event referencing grant_vein should fail validation")

		GameData.EVENTS = original_events
	)

	# ── grant_vein_with_site (D7) ────────────────────────────────────────

	run_case("grant_vein_with_site_creates_a_matching_claimed_site_and_links_it", func():
		GameState.reset()
		var world_day: int = GameState.state["world"]["day"]
		Events.apply_effects([
			{ "op": "grant_vein_with_site", "vein": { "oreType": "time", "growth": 20, "rampantDays": 0, "security": "none", "location": "Whitechapel, behind the old brewery", "district": "whitechapel", "hospitability": { "tier": "fair", "bonuses": [] } } },
		])

		assert_eq(GameState.state["world"]["sites"].size(), 1, "creates exactly one site")
		var site: Dictionary = GameState.state["world"]["sites"][0]
		assert_eq(site["district"], "whitechapel")
		assert_eq(site["tier"], "fair")
		assert_eq(site["oreType"], "time")
		assert_eq(site["bonuses"], [])
		assert_true(site["claimed"])
		assert_eq(site["factionVein"], null)
		assert_true(not site["hasNaturalVein"])
		assert_eq(site["discoveredDay"], world_day)

		assert_eq(GameState.state["player"]["veins"].size(), 1, "appends a vein")
		var vein: Dictionary = GameState.state["player"]["veins"][0]
		assert_eq(vein["siteId"], site["id"], "vein.siteId links back to the created site")
		assert_eq(vein["claimedOnDay"], world_day)
	)

	run_case("grant_vein_with_site_derives_site_tier_and_bonuses_from_hospitability", func():
		GameState.reset()
		Events.apply_effects([
			{ "op": "grant_vein_with_site", "vein": { "oreType": "physics", "growth": 20, "rampantDays": 0, "security": "none", "location": "Test St, nowhere", "district": "camden", "hospitability": { "tier": "rich", "bonuses": ["yield"] } } },
		])
		var site: Dictionary = GameState.state["world"]["sites"][0]
		assert_eq(site["tier"], "rich")
		assert_eq(site["bonuses"], ["yield"])
	)

	# ── tutorial_cultivate (D6) ───────────────────────────────────────────

	run_case("tutorial_cultivate_adds_gain_to_the_whitechapel_time_vein", func():
		GameState.reset()
		GameState.state["player"]["cultivatingSkill"] = 1
		Events.apply_effects([
			{ "op": "grant_vein_with_site", "vein": { "oreType": "time", "growth": 20, "rampantDays": 0, "security": "none", "location": "Whitechapel, behind the old brewery", "district": "whitechapel", "hospitability": { "tier": "fair", "bonuses": [] } } },
		])
		Events.apply_effects([{ "op": "tutorial_cultivate" }])

		var vein: Dictionary = GameState.state["player"]["veins"][0]
		# cultivation-refining ticket 03: cultivate_gain is a random uniform
		# roll, so this checks skill 1's [6,10] range rather than an exact value.
		assert_true(vein["growth"] >= 20 + 6 and vein["growth"] <= 20 + 10, "growth increases by cultivate_gain (skill 1: [6,10]), no roll to fail")
	)

	run_case("tutorial_cultivate_can_push_growth_up_from_any_starting_point", func():
		GameState.reset()
		GameState.state["player"]["cultivatingSkill"] = 2
		Events.apply_effects([
			{ "op": "grant_vein_with_site", "vein": { "oreType": "time", "growth": 60, "rampantDays": 0, "security": "none", "location": "Whitechapel, behind the old brewery", "district": "whitechapel", "hospitability": { "tier": "fair", "bonuses": [] } } },
		])
		Events.apply_effects([{ "op": "tutorial_cultivate" }])

		var vein: Dictionary = GameState.state["player"]["veins"][0]
		assert_true(vein["growth"] > 60, "tutorial_cultivate should raise growth above its starting point")
	)

	run_case("tutorial_cultivate_is_a_no_op_with_no_matching_vein", func():
		GameState.reset()
		var snapshot: Dictionary = GameState.deep_copy(GameState.state["player"])
		Events.apply_effects([{ "op": "tutorial_cultivate" }])
		assert_eq(GameState.state["player"], snapshot, "nothing to cultivate, nothing crashes or mutates")
	)

	run_case("continue_on_a_choice_prompt_enters_the_option_step_without_resolving", func():
		GameState.reset()
		var original_events := _install_choice_event()

		Events.start_event("test_choice_event")
		assert_true(not Events.is_choosing(), "a narration card isn't choosing")
		Events.advance()
		assert_true(not Events.is_choosing(), "a choice card starts at its prompt")
		var snapshots_before: int = GameState.state["event"]["snapshots"].size()
		Events.advance()
		assert_true(Events.is_choosing() and Events.is_awaiting_choice(), "Continue swaps to the options")
		assert_eq(GameState.state["event"]["snapshots"].size(), snapshots_before, "the swap takes no snapshot")
		Events.choose(0)
		assert_true(not Events.is_choosing(), "a pick ends the option step")

		GameData.EVENTS = original_events
	)

	run_case("is_awaiting_choice_true_only_on_an_unresolved_choice_card", func():
		GameState.reset()
		var original_events := _install_choice_event()

		Events.start_event("test_choice_event")
		assert_true(not Events.is_awaiting_choice(), "card 0 is a narration card")

		Events.advance()
		assert_true(Events.is_awaiting_choice(), "card 1 is an unresolved choice card")

		Events.choose(0)
		assert_true(not Events.is_awaiting_choice(), "choosing resolves the choice card")

		GameData.EVENTS = original_events
	)

	run_case("advance_is_a_no_op_while_awaiting_a_choice", func():
		GameState.reset()
		var original_events := _install_choice_event()

		Events.start_event("test_choice_event")
		Events.advance()
		assert_eq(Events.current_card_key(), "pick", "sanity: on the choice card")

		Events.advance()
		assert_eq(Events.current_card_key(), "pick", "advance() must not skip an unresolved choice card")

		GameData.EVENTS = original_events
	)

	run_case("choose_applies_effects_and_records_result_text", func():
		GameState.reset()
		var original_events := _install_choice_event()

		Events.start_event("test_choice_event")
		Events.advance()  # -> choice card
		var cash_before: int = GameState.state["player"]["cash"]

		Events.choose(0)  # "Give £20"
		assert_eq(GameState.state["player"]["cash"], cash_before - 20, "the picked choice's effects should apply")

		var cards := Events.revealed_cards()
		assert_eq(cards.size(), 3, "choice card + its synthetic resolution card, revealed so far")
		assert_eq(cards[1]["type"], "choice")
		assert_eq(cards[2]["type"], "resolution")
		assert_eq(cards[2]["text"], "You handed over the cash.", "resolution card carries the picked choice's result_text")

		GameData.EVENTS = original_events
	)

	run_case("choosing_the_other_option_applies_its_own_effects_and_text", func():
		GameState.reset()
		var original_events := _install_choice_event()

		Events.start_event("test_choice_event")
		Events.advance()
		var cash_before: int = GameState.state["player"]["cash"]

		Events.choose(1)  # "Walk away" — no effects
		assert_eq(GameState.state["player"]["cash"], cash_before, "no-effect choice should leave cash untouched")
		assert_eq(Events.revealed_cards()[2]["text"], "You walked away.")

		GameData.EVENTS = original_events
	)

	# ── choice memory (opening-choices spec "Choice memory") ────────────

	run_case("choose_records_the_option_id_under_event_id_and_card_key", func():
		GameState.reset()
		var original_events := _install_choice_event()
		GameData.EVENTS["test_choice_event"] = GameData.EVENTS["test_choice_event"].duplicate(true)
		GameData.EVENTS["test_choice_event"]["cards"][1]["choices"][0]["id"] = "pay"

		Events.start_event("test_choice_event")
		Events.advance()
		assert_eq(Events.choice_id("test_choice_event", "pick"), null, "nothing recorded before the pick")
		Events.choose(0)
		assert_eq(Events.choice_id("test_choice_event", "pick"), "pay")
		assert_eq(GameState.state["flags"]["choices"]["test_choice_event"]["pick"], { "id": "pay" })

		GameData.EVENTS = original_events
	)

	run_case("choose_records_the_index_for_an_option_without_an_id", func():
		GameState.reset()
		var original_events := _install_choice_event()

		Events.start_event("test_choice_event")
		Events.advance()
		Events.choose(1)
		assert_eq(Events.choice_id("test_choice_event", "pick"), "1", "falls back to the option's index")
		assert_eq(Events.choice_record("test_choice_event", "pick"), { "id": "1" })
		assert_eq(Events.choice_record("test_choice_event", "nothere"), {}, "unpicked card reads empty")
		assert_eq(Events.choice_record("no_such_event", "pick"), {}, "unknown event reads empty")

		GameData.EVENTS = original_events
	)

	run_case("buyer_refs_survive_a_card_inserted_before_cold_open_choice", func():
		GameState.reset()
		var original_events: Dictionary = GameData.EVENTS
		GameData.EVENTS = GameData.EVENTS.duplicate()
		var cold: Dictionary = GameData.EVENTS["prologue_cold_open"].duplicate(true)
		cold["cards"].insert(1, { "key": "inserted", "type": "narration", "label": null, "speaker": null, "text": "New." })
		GameData.EVENTS["prologue_cold_open"] = cold
		GameState.state["flags"]["choices"]["prologue_cold_open"] = { "c4": { "id": "askBuyers" } }
		var met := 0
		for option in GameData.EVENTS["prologue_buyer"]["cards"][_card_index("prologue_buyer", "c6")]["choices"]:
			if Events.condition_met(option["requires"]):
				met += 1
				assert_eq(option["id"], "splitAsked", "askBuyers pick opens its own option")
		assert_eq(met, 1, "exactly one option gated open after the insert")
		GameData.EVENTS = original_events
	)

	run_case("rewind_removes_the_choice_record", func():
		GameState.reset()
		var original_events := _install_choice_event()
		GameState.state["player"]["inventory"]["rewind"] = { "1": 1 }

		Events.start_event("test_choice_event")
		Events.advance()
		Events.choose(0)
		assert_eq(Events.choice_id("test_choice_event", "pick"), "0")
		assert_true(Events.rewind()["ok"])
		assert_eq(Events.choice_id("test_choice_event", "pick"), null, "rewind past the pick drops its record")

		GameData.EVENTS = original_events
	)

	run_case("choice_memory_backfills_empty_for_saves_missing_it", func():
		var save: Dictionary = GameState.new_game_state()
		save["flags"].erase("choices")
		var backfilled: Dictionary = SaveManager.backfill_defaults(save)
		assert_eq(backfilled["flags"]["choices"], {})
	)

	# ── checks (opening-choices spec "Event engine") ────────────────────

	run_case("check_odds_is_empty_for_a_plain_option", func():
		GameState.reset()
		var original_events := _install_choice_event()
		Events.start_event("test_choice_event")
		Events.advance()
		assert_eq(Events.check_odds(0), {})
		GameData.EVENTS = original_events
	)

	run_case("odds_are_base_plus_mods_clamped_to_min_and_max", func():
		GameState.reset()
		GameState.state["flags"]["testFlag"] = true
		var mod := { "flag": "testFlag", "add": 0.3, "label": "Flag" }
		assert_almost_eq(Events.odds_for({ "base": 0.4, "mods": [mod], "min": 0.0, "max": 1.0 })["probability"], 0.7, 0.0001, "unclamped sum")
		assert_almost_eq(Events.odds_for({ "base": 0.8, "mods": [mod], "min": 0.05, "max": 0.95 })["probability"], 0.95, 0.0001, "clamped to max")
		assert_almost_eq(Events.odds_for({ "base": 0.0, "mods": [], "min": 0.05, "max": 0.95 })["probability"], 0.05, 0.0001, "clamped to min")
		assert_almost_eq(Events.odds_for({ "base": 0.0 })["probability"], GameData.EVENT_CHECKS["defaultMin"], 0.0001, "default min from data")
		var odds := Events.odds_for({ "base": 0.4, "mods": [mod, { "flag": "unsetFlag", "add": 0.2, "label": "Unset" }] })
		assert_eq(odds["mods"].size(), 1, "only matching mods are listed")
		assert_eq(odds["mods"][0]["label"], "Flag")
		assert_almost_eq(odds["mods"][0]["delta"], 0.3, 0.0001)
		assert_true(not (odds.has("show") or odds.has("hint")), "no hint-word display mode")
	)

	run_case("lady_adds_labelled_mod_to_every_check_within_clamp", func():
		GameState.reset()
		var check := { "base": 0.4, "min": 0.0, "max": 0.6 }
		var per_level: float = GameData.EVENT_CHECKS["ladyBonusPerLevel"]
		var plain := Events.odds_for(check)
		assert_almost_eq(plain["probability"], 0.4, 0.0001, "no Lady, unchanged")
		assert_eq(plain["mods"], [], "no Lady mod listed")
		GameState.state["player"]["activeEffects"] = [{ "item": ActiveEffects.LADY, "level": 2, "expiresAtBlock": 99999 }]
		var odds := Events.odds_for(check)
		assert_almost_eq(odds["probability"], 0.4 + 2 * per_level, 0.0001, "base + 2 levels")
		assert_eq(odds["mods"][0]["label"], GameData.EVENT_CHECKS["ladyLabel"])
		assert_almost_eq(odds["mods"][0]["delta"], 2 * per_level, 0.0001)
		assert_almost_eq(Events.odds_for({ "base": 0.58, "min": 0.0, "max": 0.6 })["probability"], 0.6, 0.0001, "clamped to max")
		assert_almost_eq(Events.odds_for({ "base": 0.5, "min": 0.0, "max": 1.0 })["probability"], 0.5 + 2 * per_level, 0.0001, "boosted")
	)

	run_case("flag_mod_applies_only_when_the_flag_is_set", func():
		GameState.reset()
		var check := { "base": 0.4, "mods": [{ "flag": "testFlag", "add": 0.15, "label": "F" }], "min": 0.0, "max": 1.0 }
		assert_almost_eq(Events.odds_for(check)["probability"], 0.4, 0.0001, "unset")
		GameState.state["flags"]["testFlag"] = true
		assert_almost_eq(Events.odds_for(check)["probability"], 0.55, 0.0001, "set")
	)

	run_case("choice_mod_reads_choice_memory_by_card_key", func():
		GameState.reset()
		var by_id := { "base": 0.4, "mods": [{ "choice": { "event": "intro", "card": "brave_card", "option": "brave" }, "add": 0.1, "label": "C" }], "min": 0.0, "max": 1.0 }
		var by_index := { "base": 0.4, "mods": [{ "choice": { "event": "intro", "card": "brave_card", "option": 1 }, "add": 0.1, "label": "C" }], "min": 0.0, "max": 1.0 }
		assert_almost_eq(Events.odds_for(by_id)["probability"], 0.4, 0.0001, "no memory")
		GameState.state["flags"]["choices"]["intro"] = { "brave_card": { "id": "brave" } }
		assert_almost_eq(Events.odds_for(by_id)["probability"], 0.5, 0.0001, "matching id")
		assert_almost_eq(Events.odds_for(by_index)["probability"], 0.4, 0.0001, "other option")
		GameState.state["flags"]["choices"]["intro"] = { "brave_card": { "id": "1" } }
		assert_almost_eq(Events.odds_for(by_index)["probability"], 0.5, 0.0001, "matching index")
	)

	run_case("path_mod_adds_per_point_above_the_floor", func():
		GameState.reset()
		var check := { "base": 0.4, "mods": [{ "path": "player.craftingSkill", "perPoint": 0.05, "above": 1, "label": "P" }], "min": 0.0, "max": 1.0 }
		GameState.state["player"]["craftingSkill"] = 1
		assert_almost_eq(Events.odds_for(check)["probability"], 0.4, 0.0001, "at the floor")
		assert_eq(Events.odds_for(check)["mods"], [], "zero delta isn't listed")
		GameState.state["player"]["craftingSkill"] = 4
		assert_almost_eq(Events.odds_for(check)["probability"], 0.55, 0.0001, "3 points above")
	)

	run_case("relation_mod_applies_at_least_the_threshold", func():
		GameState.reset()
		var check := { "base": 0.4, "mods": [{ "relation": "archie", "atLeast": 15, "add": 0.1, "label": "R" }], "min": 0.0, "max": 1.0 }
		GameState.state["contacts"]["archie"]["relation"] = 14
		assert_almost_eq(Events.odds_for(check)["probability"], 0.4, 0.0001, "below")
		GameState.state["contacts"]["archie"]["relation"] = 15
		assert_almost_eq(Events.odds_for(check)["probability"], 0.5, 0.0001, "at threshold")
	)

	run_case("cash_mod_applies_at_least_the_threshold", func():
		GameState.reset()
		var check := { "base": 0.4, "mods": [{ "cash": { "atLeast": 50 }, "add": -0.05, "label": "£" }], "min": 0.0, "max": 1.0 }
		GameState.state["player"]["cash"] = 49
		assert_almost_eq(Events.odds_for(check)["probability"], 0.4, 0.0001, "below")
		GameState.state["player"]["cash"] = 50
		assert_almost_eq(Events.odds_for(check)["probability"], 0.35, 0.0001, "at threshold, signed delta")
		assert_almost_eq(Events.odds_for(check)["mods"][0]["delta"], -0.05, 0.0001)
	)

	run_case("a_sure_check_resolves_success_text_effects_and_memory", func():
		GameState.reset()
		var original_events := _install_check_event(1.0)
		var cash_before: int = GameState.state["player"]["cash"]
		Events.start_event("test_check_event")
		Events.advance()
		Events.choose(0)
		assert_eq(Events.choice_record("test_check_event", "push"), { "id": "push", "outcome": "success" })
		var resolution: Dictionary = Events.revealed_cards().back()
		assert_eq(resolution["text"], "It worked.")
		assert_eq(resolution["outcome"], "success")
		assert_eq(GameState.state["player"]["cash"], cash_before + 30, "success effects applied")
		assert_true(not GameState.state["flags"].get("checkFailed", false), "fail effects not applied")
		GameData.EVENTS = original_events
	)

	run_case("a_hopeless_check_resolves_fail_text_effects_and_memory", func():
		GameState.reset()
		var original_events := _install_check_event(0.0)
		var cash_before: int = GameState.state["player"]["cash"]
		Events.start_event("test_check_event")
		Events.advance()
		Events.choose(0)
		assert_eq(Events.choice_record("test_check_event", "push"), { "id": "push", "outcome": "fail" })
		assert_eq(Events.revealed_cards().back()["text"], "It didn't.")
		assert_eq(Events.revealed_cards().back()["outcome"], "fail")
		assert_eq(GameState.state["player"]["cash"], cash_before, "success effects not applied")
		assert_true(GameState.state["flags"]["checkFailed"], "fail effects applied")
		GameData.EVENTS = original_events
	)

	run_case("a_rewound_check_rerolls_best_of_two_and_lists_the_advantage", func():
		GameState.reset()
		GameState.state["player"]["inventory"]["rewind"] = { "1": 1 }
		var original_events := _install_check_event(0.5)
		Events.start_event("test_check_event")
		Events.advance()
		assert_almost_eq(Events.check_odds(0)["probability"], 0.5, 0.0001, "first roll: plain odds")
		var first_roll: float = Events.check_roll(0)
		Events.choose(0)
		assert_true(Events.rewind()["ok"])
		assert_eq(Events.prior_rolls(0), 1, "roll count survives the rewind")
		var odds: Dictionary = Events.check_odds(0)
		assert_almost_eq(odds["probability"], 0.75, 0.0001, "best of two: 1 - 0.5^2")
		assert_eq(odds["mods"].back()["label"], GameData.EVENT_CHECKS["rewoundLabel"])
		assert_almost_eq(odds["mods"].back()["delta"], 0.25, 0.0001)
		assert_true(Events.check_roll(0) != first_roll, "a fresh roll, not a replay")
		assert_eq(Events.check_odds(1), {}, "plain option untouched")
		GameData.EVENTS = original_events
	)

	run_case("a_check_rewound_past_keeps_its_advantage_when_reached_again", func():
		GameState.reset()
		GameState.state["player"]["inventory"]["rewind"] = { "1": 2 }
		var original_events := _install_check_event(0.5)
		Events.start_event("test_check_event")
		Events.advance()
		Events.choose(0)
		assert_true(Events.rewind()["ok"])
		assert_true(Events.rewind()["ok"])
		assert_eq(Events.current_card_key(), "setup", "back before the check card")
		Events.advance()
		assert_almost_eq(Events.check_odds(0)["probability"], 0.75, 0.0001, "still advantaged")
		GameData.EVENTS = original_events
	)

	run_case("advantaged_rerolls_succeed_about_three_quarters_of_the_time_at_even_odds", func():
		var successes := 0
		for roll_seed in range(1, 201):
			GameState.reset()
			GameState.state["world"]["rollSeed"] = roll_seed
			GameState.state["player"]["inventory"]["rewind"] = { "1": 1 }
			var original_events := _install_check_event(0.5)
			Events.start_event("test_check_event")
			Events.advance()
			Events.choose(0)
			Events.rewind()
			Events.choose(0)
			if Events.choice_record("test_check_event", "push")["outcome"] == "success":
				successes += 1
			GameData.EVENTS = original_events
		assert_true(successes > 130 and successes < 170, "best-of-two near 75%% (got %d/200)" % successes)
	)

	run_case("same_seed_and_roll_count_give_the_same_roll", func():
		var outcomes: Array = []
		for i in range(2):
			GameState.reset()
			GameState.state["world"]["rollSeed"] = 99
			var original_events := _install_check_event(0.5)
			Events.start_event("test_check_event")
			Events.advance()
			outcomes.append(Events.check_roll(0))
			GameData.EVENTS = original_events
		assert_eq(outcomes[0], outcomes[1], "a reload can't fish for a new roll")
	)

	run_case("run_key_is_the_day_plus_the_context_site", func():
		GameState.reset()
		GameState.state["world"]["day"] = 4
		var original_events := _install_check_event(0.5)
		Events.start_event("test_check_event")
		assert_eq(Events.run_key(), "4")
		Events.start_event("test_check_event", { "site_id": "s1" })
		assert_eq(Events.run_key(), "4:s1")
		GameData.EVENTS = original_events
	)

	run_case("a_repeatable_events_check_varies_by_run_key_and_replays_within_one", func():
		# Rolls for one fixed seed across (day, site) runs; a repeat run replays.
		var roll_for := func(day: int, context: Dictionary, repeatable: bool) -> float:
			GameState.reset()
			GameState.state["world"]["rollSeed"] = 99
			GameState.state["world"]["day"] = day
			var original_events := _install_check_event(0.5)
			GameData.EVENTS["test_check_event"]["repeatable"] = repeatable
			Events.start_event("test_check_event", context)
			Events.advance()
			var roll: float = Events.check_roll(0)
			GameData.EVENTS = original_events
			return roll
		var base: float = roll_for.call(3, { "site_id": "s1" }, true)
		assert_eq(roll_for.call(3, { "site_id": "s1" }, true), base, "same run key replays (reload)")
		assert_true(roll_for.call(4, { "site_id": "s1" }, true) != base, "another day rolls fresh")
		assert_true(roll_for.call(3, { "site_id": "s2" }, true) != base, "another site rolls fresh")
		var one_shot: float = roll_for.call(3, {}, false)
		assert_eq(roll_for.call(9, { "site_id": "s2" }, false), one_shot, "a non-repeatable event ignores the run key")
	)

	run_case("a_check_never_touches_the_global_rng_stream", func():
		# The global stream after the same flow with the plain option: the
		# check must leave it exactly where a plain choice does.
		GameState.reset()
		GameState.state["player"]["inventory"]["rewind"] = { "1": 1 }
		var plain_events := _install_check_event(0.5)
		Rng.set_seed(4242)
		Events.start_event("test_check_event")
		Events.advance()
		Events.choose(1)
		assert_true(Events.rewind()["ok"])
		Events.choose(1)
		var expected_first: float = Rng.randf()
		GameData.EVENTS = plain_events
		# Different roll seeds give both outcomes at even odds, so this
		# also shows the roll isn't constant.
		var seen := {}
		for roll_seed in range(1, 41):
			GameState.reset()
			GameState.state["world"]["rollSeed"] = roll_seed
			GameState.state["player"]["inventory"]["rewind"] = { "1": 1 }
			var original_events := _install_check_event(0.5)
			Rng.set_seed(4242)
			Events.start_event("test_check_event")
			Events.advance()
			Events.choose(0)
			var first: Variant = Events.choice_record("test_check_event", "push")["outcome"]
			assert_true(Events.rewind()["ok"])
			Events.choose(0)
			assert_eq(Rng.randf(), expected_first, "global stream untouched (seed %d)" % roll_seed)
			seen[first] = true
			GameData.EVENTS = original_events
		assert_eq(seen.size(), 2, "different seeds reach both outcomes")
	)

	# ── check item mods (spec "Item toggle in state") ───────────────────

	run_case("an_equipped_item_mod_counts_only_when_equipped", func():
		GameState.reset()
		var check := { "base": 0.4, "mods": [{ "item": "timePearl", "equipped": true, "add": 0.15, "label": "Pearl" }], "min": 0.0, "max": 1.0 }
		Crafting.inventory_add("timePearl", 1, 1)
		assert_almost_eq(Events.odds_for(check)["probability"], 0.4, 0.0001, "held but not equipped")
		assert_true(Loadout.equip(0, "timePearl", 1)["ok"])
		assert_almost_eq(Events.odds_for(check)["probability"], 0.55, 0.0001, "equipped")
	)

	run_case("an_optional_toggle_lives_in_event_state_and_moves_the_odds", func():
		GameState.reset()
		var original_events := _install_item_check_event(0.4, true)
		Events.start_event("test_check_event")
		Events.advance()
		assert_eq(Events.item_toggles(0)[0]["held"], false, "none held")
		assert_true(not Events.toggle_item(0, "prophetsBreath")["ok"], "can't switch on without one")
		Crafting.inventory_add("prophetsBreath", 1, 1)
		assert_true(Events.toggle_item(0, "prophetsBreath")["ok"])
		assert_eq(GameState.state["event"]["toggles"], { "1|0": ["prophetsBreath"] }, "pure data in state.event")
		assert_almost_eq(Events.check_odds(0)["probability"], 0.65, 0.0001, "counted while on")
		assert_eq(Events.check_odds(0)["mods"][0]["label"], "Breath")
		assert_true(not Events.toggle_item(1, "prophetsBreath")["ok"], "not an item for the plain option")
		assert_true(Events.toggle_item(0, "prophetsBreath")["ok"])
		assert_almost_eq(Events.check_odds(0)["probability"], 0.4, 0.0001, "off again")
		GameData.EVENTS = original_events
	)

	run_case("a_toggled_consumable_is_spent_only_on_committing_its_option", func():
		GameState.reset()
		GameState.state["player"]["inventory"]["rewind"] = { "1": 1 }
		Crafting.inventory_add("prophetsBreath", 1, 1)
		var original_events := _install_item_check_event(0.4, true)
		Events.start_event("test_check_event")
		Events.advance()
		Events.toggle_item(0, "prophetsBreath")
		Events.choose(1)
		assert_eq(Crafting.inventory_qty("prophetsBreath"), 1, "picking the other option spends nothing")
		assert_true(Events.rewind()["ok"])
		assert_eq(Events.active_toggles(0), ["prophetsBreath"], "Rewind keeps the preparation")
		Events.choose(0)
		assert_eq(Crafting.inventory_qty("prophetsBreath"), 0, "spent on commit")
		GameData.EVENTS = original_events
	)

	run_case("deja_vu_reveals_the_committed_roll_for_the_card_and_spends_one_unit", func():
		GameState.reset()
		Crafting.inventory_add("dejaVu", 1, 2)
		Crafting.inventory_add("prophetsBreath", 1, 1)
		GameState.state["player"]["inventory"]["rewind"] = { "1": 1 }
		var original_events := _install_item_check_event(0.4, true)
		Events.start_event("test_check_event")
		Events.advance()
		assert_eq(Events.revealed_roll(0), {}, "nothing shown before the reveal")
		assert_eq(Events.reveal_offer()["item"], "dejaVu")
		var roll_before := Events.check_roll(0)
		assert_true(Events.reveal_card()["ok"])
		assert_eq(Crafting.inventory_qty("dejaVu"), 1, "one unit per card")
		assert_eq(GameState.state["event"]["revealed"], { "1": true }, "pure data")
		assert_eq(Events.reveal_offer(), {}, "no second spend on the card")
		assert_true(not Events.reveal_card()["ok"])
		assert_eq(Events.check_roll(0), roll_before, "flag is not in the roll key")
		assert_eq(Events.revealed_roll(1), {}, "plain option shows nothing")
		var shown := Events.revealed_roll(0)
		assert_eq(shown["roll"], clampi(ceili(snappedf(100.0 - Events.check_roll(0) * 100.0, 0.000001)), 1, 100))
		# Toggling an item changes the committed roll; the display follows it.
		Events.toggle_item(0, "prophetsBreath")
		var shown_on := Events.revealed_roll(0)
		assert_eq(shown_on["roll"], clampi(ceili(snappedf(100.0 - Events.check_roll(0) * 100.0, 0.000001)), 1, 100))
		assert_eq(Crafting.inventory_qty("dejaVu"), 1, "loadout changes spend nothing")
		Events.choose(0)
		assert_eq(Events.choice_record("test_check_event", "push").get("outcome") == "success", shown_on["roll"] >= shown_on["needed"], "reveal matches the outcome")
		assert_true(Events.rewind()["ok"])
		assert_eq(GameState.state["event"]["revealed"], {}, "Rewind clears the reveal")
		assert_eq(Events.revealed_roll(0), {})
		assert_eq(Crafting.inventory_qty("dejaVu"), 1, "must be bought again")
		GameData.EVENTS = original_events
	)

	run_case("fate_lens_roll_range_contains_the_committed_roll", func():
		GameState.reset()
		Crafting.inventory_add("prophetsBreath", 1, 1)
		Crafting.inventory_add("dejaVu", 1, 1)
		var original_events := _install_item_check_event(0.4, true)
		Events.start_event("test_check_event")
		Events.advance()
		var dial: Dictionary = Dial.new_dial()
		GameState.state["player"]["dial"] = dial
		GameState.state["player"]["senseSkill"] = Lenses.gate_level("world")
		assert_eq(Events.roll_range(0), {}, "no Fate Lens, no band")
		dial["lenses"] = [{ "ore": "fate", "tier": 1 }]
		GameState.state["player"]["senseSkill"] = Lenses.gate_level("world") - 1
		assert_eq(Events.roll_range(0), {}, "below the Sense gate")
		GameState.state["player"]["senseSkill"] = Lenses.gate_level("world")
		assert_eq(Events.roll_range(1), {}, "plain option shows nothing")
		var curve: Array = GameData.DIAL_LENS["fateRollRangeWidthByTier"]
		var offsets := {}
		for tier in range(1, 6):
			dial["lenses"] = [{ "ore": "fate", "tier": tier }]
			for seed in range(40):
				GameState.state["world"]["rollSeed"] = seed
				for toggled in [false, true]:
					if Events.active_toggles(0).has("prophetsBreath") != toggled:
						Events.toggle_item(0, "prophetsBreath")
					var band := Events.roll_range(0)
					var roll: int = clampi(ceili(snappedf(100.0 - Events.check_roll(0) * 100.0, 0.000001)), 1, 100)
					assert_eq(band["high"] - band["low"], int(curve[tier]), "width follows tier %d" % tier)
					assert_true(band["low"] >= 1 and band["high"] <= 100, "band inside d100")
					assert_true(band["low"] <= roll and roll <= band["high"], "band contains roll (tier %d seed %d)" % [tier, seed])
					offsets[roll - band["low"]] = true
		assert_true(offsets.size() > 3, "offset varies, not always centred")
		var p: float = Events.check_odds(0)["probability"]
		assert_eq(Events.roll_range(0)["needed"], floori(snappedf(100.0 - p * 100.0, 0.000001)) + 1)
		assert_true(Events.reveal_card()["ok"])
		assert_eq(Events.roll_range(0), {}, "Déjà Vu's exact roll replaces the band")
		assert_true(not Events.revealed_roll(0).is_empty())
		GameData.EVENTS = original_events
	)

	run_case("powder_bonus_is_spent_on_a_failed_roll_and_not_when_merely_held", func():
		GameState.reset()
		Crafting.inventory_add("enhancementPowder", 1, 2)
		var original_events := _install_powder_event(0.4)
		Events.start_event("test_check_event")
		Events.advance()
		assert_almost_eq(Events.check_odds(0)["probability"], 0.4, 0.0001, "held but not toggled: no bonus")
		Events.toggle_item(0, "enhancementPowder")
		assert_almost_eq(Events.check_odds(0)["probability"], 0.55, 0.0001, "toggled: bonus in the breakdown")
		assert_eq(Events.check_odds(0)["mods"][0]["label"], "Powder")
		GameData.EVENTS["test_check_event"]["cards"][1]["choices"][0]["check"]["max"] = 0.0
		Events.choose(0)
		assert_eq(GameState.state["event"]["choiceResults"]["1"]["outcome"], "fail")
		assert_eq(Crafting.inventory_qty("enhancementPowder"), 1, "spent though the roll failed")
		GameData.EVENTS = original_events
	)

	run_case("powder_bonus_persists_to_later_entry_checks_in_the_event_only", func():
		GameState.reset()
		Crafting.inventory_add("enhancementPowder", 1, 1)
		var original_events := _install_powder_event(0.4)
		Events.start_event("test_check_event")
		Events.advance()
		Events.toggle_item(0, "enhancementPowder")
		Events.choose(0)
		var later := { "base": 0.3, "tags": ["physical"], "mods": [] }
		assert_almost_eq(Events.odds_for(later)["probability"], 0.45, 0.0001, "bonus carries to a later physical entry")
		assert_almost_eq(Events.odds_for({ "base": 0.3, "mods": [] })["probability"], 0.3, 0.0001, "untagged check unaffected")
		Events.start_event("test_check_event")
		assert_almost_eq(Events.odds_for(later)["probability"], 0.3, 0.0001, "gone in the next event")
		GameData.EVENTS = original_events
	)

	run_case("powder_can_be_used_again_in_the_same_event_when_held", func():
		GameState.reset()
		Crafting.inventory_add("enhancementPowder", 1, 2)
		var original_events := _install_powder_event(0.4)
		Events.start_event("test_check_event")
		Events.advance()
		Events.toggle_item(0, "enhancementPowder")
		Events.choose(0)
		assert_eq(Crafting.inventory_qty("enhancementPowder"), 1)
		assert_true(Events.item_toggles(0)[0]["held"], "second one still offered")
		GameData.EVENTS = original_events
	)

	run_case("holding_t1_and_t3_powder_spends_t3_and_applies_the_t3_bonus", func():
		GameState.reset()
		Crafting.inventory_add("enhancementPowder", 1, 1)
		Crafting.inventory_add("enhancementPowder", 3, 1)
		var original_events := _install_powder_event(0.4)
		Events.start_event("test_check_event")
		Events.advance()
		Events.toggle_item(0, "enhancementPowder")
		var t3_add: float = 0.15 * float(GameData.EVENT_CHECKS["itemTierScale"][2])
		assert_almost_eq(Events.check_odds(0)["mods"][0]["delta"], t3_add, 0.0001, "breakdown shows the T3 value")
		assert_almost_eq(Events.item_toggles(0)[0]["delta"], t3_add, 0.0001, "toggle shows the T3 value")
		Events.choose(0)
		assert_eq(GameState.state["player"]["inventory"]["enhancementPowder"], { "1": 1 }, "the T3 unit was spent")
		var later := { "base": 0.3, "tags": ["physical"], "mods": [], "max": 1.0 }
		assert_almost_eq(Events.odds_for(later)["probability"], 0.3 + t3_add, 0.0001, "lasting entry carries the T3 value")
		GameData.EVENTS = original_events
	)

	run_case("an_exit_item_option_is_hidden_without_the_item_and_spends_it_when_taken", func():
		GameState.reset()
		var original_events := _install_check_event(0.5)
		var choices: Array = GameData.EVENTS["test_check_event"]["cards"][1]["choices"]
		choices.append({ "label": "Slip out", "exitItem": "coldFeet", "result_text": "Gone.", "effects": [] })
		Events.start_event("test_check_event")
		Events.advance()
		var exit_index := choices.size() - 1
		assert_eq(Events.option_gate(exit_index)["display"], "hide", "hidden without Cold Feet")
		Crafting.inventory_add("coldFeet", 1, 1)
		assert_eq(Events.option_gate(exit_index)["display"], "show", "shown with Cold Feet")
		Events.choose(exit_index)
		assert_eq(Crafting.inventory_qty("coldFeet"), 0, "spent on commit")
		GameState.reset()
		_load_dial_complication("coldFeet", 1, 2)
		Events.start_event("test_check_event")
		Events.advance()
		assert_eq(Events.option_gate(exit_index)["display"], "show", "Dial copy shows it")
		Events.choose(exit_index)
		assert_eq(GameState.state["player"]["dial"]["currentCharge"], 1, "Dial paid one charge")
		GameData.EVENTS = original_events
	)

	run_case("a_toggle_with_the_item_only_on_the_dial_pays_from_the_dial", func():
		GameState.reset()
		_load_dial_complication("enhancementPowder", 1, 3)
		var original_events := _install_powder_event(0.4)
		Events.start_event("test_check_event")
		Events.advance()
		var toggle: Dictionary = Events.item_toggles(0)[0]
		assert_true(toggle["held"], "offered from the Dial alone")
		assert_eq(toggle["source"], Events.ITEM_SOURCE_DIAL)
		Events.toggle_item(0, "enhancementPowder")
		assert_almost_eq(Events.check_odds(0)["mods"][0]["delta"], 0.15, 0.0001, "same bonus as an inventory unit")
		GameData.EVENTS["test_check_event"]["cards"][1]["choices"][0]["check"]["max"] = 0.0
		Events.choose(0)
		assert_eq(GameState.state["event"]["choiceResults"]["1"]["outcome"], "fail")
		assert_eq(GameState.state["player"]["dial"]["currentCharge"], 2, "the cast was spent on a failed roll")
		GameData.EVENTS = original_events
	)

	run_case("inventory_is_preferred_to_the_dial_when_both_are_held", func():
		GameState.reset()
		Crafting.inventory_add("enhancementPowder", 1, 1)
		_load_dial_complication("enhancementPowder", 1, 3)
		var original_events := _install_powder_event(0.4)
		Events.start_event("test_check_event")
		Events.advance()
		assert_eq(Events.item_toggles(0)[0]["source"], Events.ITEM_SOURCE_INVENTORY)
		Events.toggle_item(0, "enhancementPowder")
		Events.choose(0)
		assert_eq(Crafting.inventory_qty("enhancementPowder"), 0)
		assert_eq(GameState.state["player"]["dial"]["currentCharge"], 3, "Dial untouched")
		GameData.EVENTS = original_events
	)

	run_case("a_dial_paid_bonus_uses_the_loaded_complications_stored_tier", func():
		GameState.reset()
		_load_dial_complication("enhancementPowder", 3, 3)
		var original_events := _install_powder_event(0.4)
		Events.start_event("test_check_event")
		Events.advance()
		Events.toggle_item(0, "enhancementPowder")
		var t3_add: float = 0.15 * float(GameData.EVENT_CHECKS["itemTierScale"][2])
		assert_almost_eq(Events.check_odds(0)["mods"][0]["delta"], t3_add, 0.0001)
		Events.choose(0)
		var later := { "base": 0.3, "tags": ["physical"], "mods": [], "max": 1.0 }
		assert_almost_eq(Events.odds_for(later)["probability"], 0.3 + t3_add, 0.0001, "lasting entry carries the stored tier")
		GameData.EVENTS = original_events
	)

	run_case("rewind_restores_a_dial_cast_item", func():
		GameState.reset()
		_load_dial_complication("enhancementPowder", 1, 3)
		Crafting.inventory_add("rewind", 1, 1)
		var original_events := _install_powder_event(0.4)
		Events.start_event("test_check_event")
		Events.advance()
		Events.toggle_item(0, "enhancementPowder")
		Events.choose(0)
		assert_eq(GameState.state["player"]["dial"]["currentCharge"], 2)
		assert_true(Events.rewind("consumable")["ok"])
		assert_eq(GameState.state["player"]["dial"]["currentCharge"], 3, "the cast came back with the snapshot")
		GameData.EVENTS = original_events
	)

	run_case("a_no_roll_option_pays_from_the_dial", func():
		GameState.reset()
		_load_dial_complication("blast", 1, 3)
		var original_events := _install_no_roll_item_event()
		Events.start_event("test_no_roll_item")
		Events.advance()
		assert_true(Events.item_toggles(0)[0]["held"])
		Events.choose(0)
		assert_true(GameState.state["flags"].get("windowBlown", false))
		assert_eq(GameState.state["player"]["dial"]["currentCharge"], 2)
		GameData.EVENTS = original_events
	)

	run_case("a_bypass_base_shrinks_its_miss_chance_by_the_tier_scale", func():
		GameState.reset()
		var original_events := _install_check_event(0.85)
		var check: Dictionary = GameData.EVENTS["test_check_event"]["cards"][1]["choices"][0]["check"]
		check["mods"] = [{ "item": "wormhole", "optional": true, "label": "Wormhole", "effect": { "kind": "unlock" } }]
		Crafting.inventory_add("wormhole", 1, 1)
		Events.start_event("test_check_event")
		Events.advance()
		Events.toggle_item(0, "wormhole")
		assert_almost_eq(Events.check_odds(0)["probability"], 0.85, 0.0001, "T1: base as authored")
		assert_eq(Events.check_odds(0)["mods"], [], "no gain line at T1")
		Crafting.inventory_add("wormhole", 5, 1)
		var scale: float = float(GameData.EVENT_CHECKS["itemTierScale"][4])
		var odds := Events.check_odds(0)
		assert_almost_eq(odds["probability"], 1.0 - 0.15 / scale, 0.0001, "T5: miss chance ÷ scale")
		assert_eq(odds["mods"][0]["label"], "Wormhole", "gain shown under the item")
		GameData.EVENTS = original_events
	)

	run_case("no_roll_item_effects_are_identical_at_every_tier", func():
		var seen: Array = []
		for tier in [1, 5]:
			GameState.reset()
			Crafting.inventory_add("blast", tier, 1)
			var original_events := _install_no_roll_item_event()
			Events.start_event("test_no_roll_item")
			Events.advance()
			Events.choose(0)
			seen.append([GameState.state["flags"].get("windowBlown", false), GameState.state["event"]["lasting"][0]["add"]])
			GameData.EVENTS = original_events
		assert_eq(seen[0], seen[1])
		assert_almost_eq(float(seen[0][1]), -0.15, 0.0001, "next-check mod unscaled")
	)

	run_case("an_item_boosted_check_clamps_at_0_97_a_plain_check_at_0_95", func():
		GameState.reset()
		Crafting.inventory_add("enhancementPowder", 5, 1)
		var original_events := _install_powder_event(0.9)
		var check: Dictionary = GameData.EVENTS["test_check_event"]["cards"][1]["choices"][0]["check"]
		check.erase("max")
		Events.start_event("test_check_event")
		Events.advance()
		assert_almost_eq(Events.check_odds(0)["probability"], 0.9, 0.0001)
		Events.toggle_item(0, "enhancementPowder")
		assert_almost_eq(Events.check_odds(0)["probability"], float(GameData.EVENT_CHECKS["itemBoostedMax"]), 0.0001, "boosted: 0.97")
		assert_almost_eq(Events.odds_for({ "base": 1.5, "mods": [] })["probability"], float(GameData.EVENT_CHECKS["defaultMax"]), 0.0001, "plain: 0.95")
		GameData.EVENTS = original_events
	)

	run_case("a_no_roll_item_option_is_locked_naming_the_item_until_owned", func():
		GameState.reset()
		var original_events := _install_no_roll_item_event()
		Events.start_event("test_no_roll_item")
		Events.advance()
		var blast_name: String = GameData.RECIPES["blast"]["name"]
		assert_eq(Events.option_gate(0)["display"], "disable")
		assert_eq(Events.unmet_requirement_lines(0), [GameData.EVENT_CHECKS["unmet"]["itemOptional"] % blast_name], "locked reason names the item")
		assert_eq(Events.item_toggles(0)[0]["held"], false)
		assert_true(not Events.toggle_item(0, "blast")["ok"], "can't switch on without one")
		Events.choose(0)
		assert_true(Events.is_awaiting_choice(), "locked option can't commit")
		Crafting.inventory_add("blast", 1, 1)
		assert_eq(Events.option_gate(0)["display"], "show", "owned unlock item is on by default")
		assert_true(Events.item_toggles(0)[0]["on"], "shown pre-toggled")
		assert_eq(Crafting.inventory_qty("blast"), 1, "owning and viewing spend nothing")
		GameData.EVENTS = original_events
	)

	run_case("a_tagged_check_auto_offers_matching_items_greyed_when_none_held", func():
		GameState.reset()
		var original_events := _install_tagged_event(0.4, ["physical"])
		Events.start_event("test_check_event")
		Events.advance()
		var toggles: Array = Events.item_toggles(0)
		assert_eq(toggles.map(func(t: Dictionary) -> String: return t["item"]), ["enhancementPowder"])
		assert_true(not toggles[0]["held"] and not toggles[0]["on"], "greyed, off")
		assert_true(not Events.toggle_item(0, "enhancementPowder")["ok"], "refused with none held")
		Crafting.inventory_add("enhancementPowder", 1, 1)
		assert_true(not Events.item_toggles(0)[0]["on"], "starts off")
		assert_true(Events.toggle_item(0, "enhancementPowder")["ok"])
		assert_almost_eq(Events.check_odds(0)["probability"], 0.55, 0.0001)
		GameData.EVENTS = original_events
	)

	run_case("an_untagged_check_offers_no_items", func():
		GameState.reset()
		var original_events := _install_tagged_event(0.4, [])
		Events.start_event("test_check_event")
		Events.advance()
		assert_eq(Events.item_toggles(0), [])
		GameData.EVENTS = original_events
	)

	run_case("exclude_items_and_authored_mods_suppress_the_auto_offer", func():
		GameState.reset()
		var original_events := _install_tagged_event(0.4, ["physical"])
		var choice: Dictionary = GameData.EVENTS["test_check_event"]["cards"][1]["choices"][0]
		choice["excludeItems"] = ["enhancementPowder"]
		Events.start_event("test_check_event")
		Events.advance()
		assert_eq(Events.item_toggles(0), [], "excluded")
		choice.erase("excludeItems")
		choice["check"]["mods"] = [{ "item": "enhancementPowder", "optional": true, "add": 0.1, "label": "Mine" }]
		assert_eq(Events.item_toggles(0).size(), 1, "authored entry only, no duplicate")
		assert_almost_eq(Events.item_toggles(0)[0]["delta"], 0.1, 0.0001, "authored value wins")
		GameData.EVENTS = original_events
	)

	run_case("an_auto_offered_toggle_spends_on_fail_and_rewind_refunds", func():
		GameState.reset()
		Crafting.inventory_add("enhancementPowder", 1, 1)
		Crafting.inventory_add("rewind", 1, 1)
		var original_events := _install_tagged_event(0.0, ["physical"])
		Events.start_event("test_check_event")
		Events.advance()
		Events.toggle_item(0, "enhancementPowder")
		# The toggle lifts p above 0, so pin a rollSeed whose roll misses it (reset draws a random one).
		for seed_value in range(1, 200):
			GameState.state["world"]["rollSeed"] = seed_value
			if Events.check_roll(0) >= 0.5:
				break
		assert_true(Events.check_roll(0) >= 0.5, "found a missing roll seed")
		Events.choose(0)
		assert_eq(GameState.state["event"]["choiceResults"]["1"]["outcome"], "fail")
		assert_eq(Crafting.inventory_qty("enhancementPowder"), 0, "spent though failed")
		assert_true(Events.rewind("consumable")["ok"])
		assert_eq(Crafting.inventory_qty("enhancementPowder"), 1, "Rewind refunds")
		GameData.EVENTS = original_events
	)

	run_case("an_auto_offered_toggle_pays_from_the_dial_like_inventory", func():
		GameState.reset()
		_load_dial_complication("enhancementPowder", 1, 2)
		var original_events := _install_tagged_event(0.0, ["physical"])
		Events.start_event("test_check_event")
		Events.advance()
		assert_eq(Events.item_toggles(0)[0]["source"], "dial")
		Events.toggle_item(0, "enhancementPowder")
		Events.choose(0)
		assert_eq(GameState.state["player"]["dial"]["currentCharge"], 1, "one charge spent")
		GameData.EVENTS = original_events
	)

	run_case("second_impression_offered_on_social_prophets_breath_clamped_sods_law_authored_only", func():
		GameState.reset()
		Crafting.inventory_add("secondImpression", 1, 1)
		Crafting.inventory_add("prophetsBreath", 1, 1)
		Crafting.inventory_add("sodsLaw", 1, 1)
		var original_events := _install_tagged_event(0.4, ["social"])
		Events.start_event("test_check_event")
		Events.advance()
		var ids := func() -> Array: return Events.item_toggles(0).map(func(t: Dictionary) -> String: return t["item"])
		assert_eq(ids.call(), ["secondImpression"], "social: Second Impression only; Sod's Law never auto")
		Events.toggle_item(0, "secondImpression")
		assert_almost_eq(Events.check_odds(0)["probability"], 0.55, 0.0001)
		GameData.EVENTS["test_check_event"]["cards"][1]["choices"][0]["check"]["tags"] = ["discovery"]
		assert_eq(ids.call(), ["prophetsBreath"])
		Events.toggle_item(0, "prophetsBreath")
		assert_almost_eq(Events.check_odds(0)["probability"], 0.9, 0.0001)
		GameData.EVENTS["test_check_event"]["cards"][1]["choices"][0]["check"]["base"] = 0.6
		GameData.EVENTS["test_check_event"]["cards"][1]["choices"][0]["check"].erase("max")
		assert_almost_eq(Events.check_odds(0)["probability"], float(GameData.EVENT_CHECKS["itemBoostedMax"]), 0.0001, "clamped at 0.97")
		GameData.EVENTS["test_check_event"]["cards"][1]["choices"][0]["check"]["mods"] = [{ "item": "sodsLaw", "optional": true, "consume": true, "label": "x", "effect": GameData.RECIPES["sodsLaw"]["eventProfile"]["effect"] }]
		assert_true(ids.call().has("sodsLaw"), "offered where authored")
		GameData.EVENTS = original_events
	)

	run_case("clean_slate_social_fail_is_held_pending_and_continue_applies_it", func():
		GameState.reset()
		Crafting.inventory_add("cleanSlate", 1, 1)
		var original_events := _install_tagged_event(0.0, ["social"])
		Events.start_event("test_check_event")
		Events.advance()
		Events.choose(0)
		var res: Dictionary = GameState.state["event"]["choiceResults"]["1"]
		assert_eq(res["outcome"], "fail")
		assert_true(Events.is_fail_pending())
		assert_true(not GameState.state["flags"].get("checkFailed", false), "fail effects held")
		assert_true(Events.revealed_cards().any(func(c: Dictionary) -> bool: return c.get("text") == "It didn't."))
		Events.advance()
		assert_true(not Events.is_fail_pending())
		assert_true(GameState.state["flags"].get("checkFailed", false), "Continue applies the fail")
		assert_eq(Crafting.inventory_qty("cleanSlate"), 1, "not spent")
		assert_eq(Events.current_card_key(), "aftermath")
		GameData.EVENTS = original_events
	)

	run_case("use_clean_slate_resolves_as_success_and_never_applies_the_fail", func():
		GameState.reset()
		Crafting.inventory_add("cleanSlate", 1, 1)
		var original_events := _install_tagged_event(0.0, ["social"])
		Events.start_event("test_check_event")
		Events.advance()
		var cash: int = GameState.state["player"]["cash"]
		Events.choose(0)
		Events.use_clean_slate()
		var res: Dictionary = GameState.state["event"]["choiceResults"]["1"]
		assert_eq(res["outcome"], "success")
		assert_eq(res["text"], "It worked.")
		assert_true(res["recovered"])
		assert_true(not res.has("roll") and not res.has("pending"))
		assert_eq(Crafting.inventory_qty("cleanSlate"), 0, "spent")
		assert_eq(GameState.state["player"]["cash"], cash + 30, "success effects")
		assert_true(not GameState.state["flags"].get("checkFailed", false), "fail effects never")
		assert_eq(Events.choice_record("test_check_event", "push")["outcome"], "success")
		assert_true(Events.choice_record("test_check_event", "push")["recovered"])
		assert_true(Events.revealed_cards().back().get("recovered", false))
		assert_true(not Events.is_fail_pending())
		GameData.EVENTS = original_events
	)

	run_case("use_clean_slate_is_refused_when_none_held_and_continue_still_applies_fail", func():
		GameState.reset()
		var original_events := _install_tagged_event(0.0, ["social"])
		Events.start_event("test_check_event")
		Events.advance()
		Events.choose(0)
		assert_true(not Events.clean_slate_payable())
		Events.use_clean_slate()
		assert_true(Events.is_fail_pending(), "refused")
		assert_eq(GameState.state["event"]["choiceResults"]["1"]["outcome"], "fail")
		Events.advance()
		assert_true(GameState.state["flags"].get("checkFailed", false))
		GameData.EVENTS = original_events
	)

	run_case("clean_slate_is_not_offered_on_non_social_or_excluded_checks_nor_on_success", func():
		GameState.reset()
		Crafting.inventory_add("cleanSlate", 3, 1)
		var original_events := _install_tagged_event(0.0, ["physical"])
		Events.start_event("test_check_event")
		Events.advance()
		Events.choose(0)
		assert_true(not Events.is_fail_pending(), "non-social")
		GameData.EVENTS = original_events
		original_events = _install_tagged_event(0.0, ["social"])
		GameData.EVENTS["test_check_event"]["cards"][1]["choices"][0]["excludeItems"] = ["cleanSlate"]
		Events.start_event("test_check_event")
		Events.advance()
		Events.choose(0)
		assert_true(not Events.is_fail_pending(), "excluded")
		GameData.EVENTS = original_events
		original_events = _install_tagged_event(1.0, ["social"])
		Events.start_event("test_check_event")
		Events.advance()
		Events.choose(0)
		assert_true(not Events.is_fail_pending(), "success")
		var toggled_ids: Array = Events.item_toggles(0).map(func(t: Dictionary) -> String: return t["item"])
		assert_true(not toggled_ids.has("cleanSlate"), "never a roll toggle")
		GameData.EVENTS = original_events
	)

	run_case("clean_slate_on_a_zero_success_attempts_check_recovers_to_success_once", func():
		GameState.reset()
		Crafting.inventory_add("cleanSlate", 1, 1)
		var original_events := _install_attempts_check_event(0.0, 3)
		GameData.EVENTS["test_check_event"]["cards"][1]["choices"][0]["check"]["tags"] = ["social"]
		Events.start_event("test_check_event")
		Events.advance()
		Events.choose(0)
		assert_true(Events.is_fail_pending())
		assert_true(not GameState.state["flags"].get("noneTook", false))
		Events.use_clean_slate()
		var res: Dictionary = GameState.state["event"]["choiceResults"]["1"]
		assert_eq(res["outcome"], "success")
		assert_true(not res.has("attempts"))
		assert_eq(Crafting.inventory_qty("timePearl"), 1, "one success's perSuccess")
		assert_true(not GameState.state["flags"].get("noneTook", false))
		assert_eq(Events.choice_record("test_check_event", "push")["successes"], 1)
		GameData.EVENTS = original_events
	)

	run_case("clean_slate_pending_survives_save_reload_and_rewind_refunds_it", func():
		GameState.reset()
		Crafting.inventory_add("cleanSlate", 1, 1)
		Crafting.inventory_add("rewind", 1, 1)
		var original_events := _install_tagged_event(0.0, ["social"])
		Events.start_event("test_check_event")
		Events.advance()
		Events.choose(0)
		var results: Dictionary = GameState.state["event"]["choiceResults"]
		GameState.state["event"]["choiceResults"] = JSON.parse_string(JSON.stringify(results))  # as JSON reloads it
		assert_true(Events.is_fail_pending(), "pending after reload")
		Events.use_clean_slate()
		assert_eq(Crafting.inventory_qty("cleanSlate"), 0)
		assert_true(Events.rewind("consumable")["ok"])
		assert_eq(Crafting.inventory_qty("cleanSlate"), 1, "refunded")
		assert_true(not Events.is_fail_pending())
		GameData.EVENTS = original_events
	)

	run_case("auto_offer_bonus_scales_with_tier", func():
		GameState.reset()
		Crafting.inventory_add("enhancementPowder", 5, 1)
		var original_events := _install_tagged_event(0.4, ["physical"])
		Events.start_event("test_check_event")
		Events.advance()
		Events.toggle_item(0, "enhancementPowder")
		assert_almost_eq(Events.check_odds(0)["probability"], 0.4 + 0.15 * 2.2, 0.0001)
		GameData.EVENTS = original_events
	)

	run_case("invisibility_auto_offered_on_stealth_check_only", func():
		GameState.reset()
		Crafting.inventory_add("invisibility", 1, 1)
		var original_events := _install_tagged_event(0.0, ["stealth"])
		Events.start_event("test_check_event")
		Events.advance()
		var offered := Events.item_toggles(0).map(func(t): return t["item"])
		assert_true(offered.has("invisibility"), "stealth check offers it")
		GameData.EVENTS["test_check_event"]["cards"][1]["choices"][0]["check"]["tags"] = ["physical"]
		assert_true(not (Events.item_toggles(0).any(func(t): return t["item"] == "invisibility")), "other tag: not offered")
		GameData.EVENTS["test_check_event"]["cards"][1]["choices"][0]["check"]["tags"] = ["stealth"]
		GameData.EVENTS["test_check_event"]["cards"][1]["choices"][0]["excludeItems"] = ["invisibility"]
		assert_true(not (Events.item_toggles(0).any(func(t): return t["item"] == "invisibility")), "excludeItems wins")
		GameData.EVENTS = original_events
	)

	run_case("stutter_is_authored_only_never_auto_offered", func():
		GameState.reset()
		Crafting.inventory_add("stutter", 1, 1)
		var original_events := _install_tagged_event(0.0, ["stealth", "physical", "social", "discovery", "barrier"])
		Events.start_event("test_check_event")
		Events.advance()
		assert_true(not Events.item_toggles(0).any(func(t): return t["item"] == "stutter"), "never auto-offered")
		var profile: Dictionary = GameData.RECIPES["stutter"]["eventProfile"]
		assert_eq(profile["tags"], [])
		assert_eq(profile["effect"]["kind"], "unlock", "no-roll item-gated shape, no built-in alert")
		assert_true(not profile.has("alert"))
		GameData.EVENTS = original_events
	)

	run_case("invisibility_not_held_is_greyed_and_refused", func():
		GameState.reset()
		var original_events := _install_tagged_event(0.0, ["stealth"])
		Events.start_event("test_check_event")
		Events.advance()
		var toggle: Dictionary = Events.item_toggles(0).filter(func(t): return t["item"] == "invisibility")[0]
		assert_true(not toggle["held"])
		assert_true(not Events.toggle_item(0, "invisibility")["ok"])
		GameData.EVENTS = original_events
	)

	run_case("invisibility_toggled_skips_roll_alert_and_spends_item", func():
		GameState.reset()
		Crafting.inventory_add("invisibility", 1, 1)
		var original_events := _install_tagged_event(0.0, ["stealth"])
		var option: Dictionary = GameData.EVENTS["test_check_event"]["cards"][1]["choices"][0]
		option["success"]["effects"] = [{ "op": "alert", "add": 1, "cover": { "base": 0.0, "text": "x" } }, { "op": "add", "path": "player.cash", "value": 30 }]
		Events.start_event("test_check_event")
		Events.advance()
		Events.toggle_item(0, "invisibility")
		assert_almost_eq(Events.check_odds(0)["probability"], 1.0, 0.0001)
		Events.choose(0)
		var res: Dictionary = GameState.state["event"]["choiceResults"]["1"]
		assert_eq(res["outcome"], "success", "p=0 still succeeds")
		assert_eq(res["autoItem"], "invisibility")
		assert_true(not (res.has("roll")), "no d100 line")
		assert_eq(Events.alert_level(), 0, "alert raise skipped")
		assert_eq(Crafting.inventory_qty("invisibility"), 0, "spent")
		assert_eq(GameState.state["event"].get("rolled", {}), {}, "nothing rolled")
		GameData.EVENTS = original_events
	)

	run_case("invisibility_dial_paid_behaves_the_same", func():
		GameState.reset()
		_load_dial_complication("invisibility", 1, 2)
		var original_events := _install_tagged_event(0.0, ["stealth"])
		Events.start_event("test_check_event")
		Events.advance()
		assert_true(Events.toggle_item(0, "invisibility")["ok"])
		Events.choose(0)
		assert_eq(GameState.state["event"]["choiceResults"]["1"]["outcome"], "success")
		assert_eq(int(GameState.state["player"]["dial"]["currentCharge"]), 1, "one charge paid")
		GameData.EVENTS = original_events
	)

	run_case("invisibility_rewind_refunds_the_item", func():
		GameState.reset()
		Crafting.inventory_add("invisibility", 1, 1)
		Crafting.inventory_add("rewind", 1, 1)
		var original_events := _install_tagged_event(0.0, ["stealth"])
		Events.start_event("test_check_event")
		Events.advance()
		Events.toggle_item(0, "invisibility")
		Events.choose(0)
		assert_eq(Crafting.inventory_qty("invisibility"), 0)
		Events.rewind("consumable")
		assert_eq(Crafting.inventory_qty("invisibility"), 1, "refunded")
		GameData.EVENTS = original_events
	)

	run_case("untoggling_an_owned_unlock_item_greys_the_option", func():
		GameState.reset()
		Crafting.inventory_add("blast", 1, 1)
		var original_events := _install_no_roll_item_event()
		Events.start_event("test_no_roll_item")
		Events.advance()
		assert_true(Events.toggle_item(0, "blast")["ok"])
		assert_eq(GameState.state["event"]["toggles"], { "1|0": [] }, "explicit off stored")
		assert_eq(Events.option_gate(0)["display"], "disable", "greys once untoggled")
		Events.choose(0)
		assert_true(Events.is_awaiting_choice(), "and can't commit")
		assert_true(Events.toggle_item(0, "blast")["ok"])
		assert_eq(Events.option_gate(0)["display"], "show", "back on")
		GameData.EVENTS = original_events
	)

	run_case("an_owned_unlock_item_commits_on_one_tap_and_is_spent_once", func():
		GameState.reset()
		GameState.state["player"]["inventory"]["rewind"] = { "1": 1 }
		Crafting.inventory_add("blast", 1, 2)
		var original_events := _install_no_roll_item_event()
		Events.start_event("test_no_roll_item")
		Events.advance()
		Events.choose(0)
		assert_true(not Events.is_awaiting_choice(), "committed without a manual toggle")
		assert_eq(Crafting.inventory_qty("blast"), 1, "one unit spent")
		assert_true(GameState.state["flags"].get("windowBlown", false))
		assert_true(Events.rewind()["ok"])
		assert_eq(Crafting.inventory_qty("blast"), 2, "Rewind refunds it")
		assert_eq(Events.active_toggles(0), ["blast"], "and it's still on")
		GameData.EVENTS = original_events
	)

	run_case("an_untoggled_unlock_item_stays_off_across_rewind", func():
		GameState.reset()
		GameState.state["player"]["inventory"]["rewind"] = { "1": 1 }
		Crafting.inventory_add("blast", 1, 1)
		var original_events := _install_no_roll_item_event()
		Events.start_event("test_no_roll_item")
		Events.advance()
		Events.toggle_item(0, "blast")
		Events.choose(1)
		assert_true(Events.rewind()["ok"])
		assert_eq(Events.active_toggles(0), [], "the explicit off survives Rewind")
		assert_eq(Events.option_gate(0)["display"], "disable")
		GameData.EVENTS = original_events
	)

	run_case("a_bonus_only_optional_item_starts_off", func():
		GameState.reset()
		Crafting.inventory_add("enhancementPowder", 1, 1)
		var original_events := _install_powder_event(0.4)
		Events.start_event("test_check_event")
		Events.advance()
		assert_eq(Events.active_toggles(0), [], "not named in requires: off until toggled")
		assert_eq(Events.item_toggles(0)[0]["on"], false)
		GameData.EVENTS = original_events
	)

	run_case("a_no_roll_item_option_spends_on_commit_applies_effects_and_rewind_refunds", func():
		GameState.reset()
		GameState.state["player"]["inventory"]["rewind"] = { "1": 2 }
		Crafting.inventory_add("blast", 1, 1)
		var original_events := _install_no_roll_item_event()
		Events.start_event("test_no_roll_item")
		Events.advance()
		Events.choose(1)
		assert_eq(Crafting.inventory_qty("blast"), 1, "the other option spends nothing")
		assert_true(Events.rewind()["ok"])
		Events.choose(0)
		assert_eq(Crafting.inventory_qty("blast"), 0, "spent on commit with no roll")
		assert_true(GameState.state["flags"].get("windowBlown", false), "option effects applied")
		assert_eq(GameState.state["event"]["lasting"].size(), 1, "next-check mod recorded")
		assert_true(Events.rewind()["ok"])
		assert_eq(Crafting.inventory_qty("blast"), 1, "Rewind refunds it")
		assert_eq(GameState.state["event"].get("lasting", []), [], "and drops its lasting mod")
		GameData.EVENTS = original_events
	)

	run_case("blast_raises_alert_one_tier_from_its_profile_clamped_and_skeleton_key_does_not", func():
		var original_events := _install_no_roll_item_event()
		var top: int = (GameData.EVENT_CHECKS["alert"]["tiers"] as Array).size() - 1
		# Blast's profile alert has a cover roll (random rollSeed per reset); zero it so the raise is certain.
		var cover: Dictionary = GameData.RECIPES["blast"]["eventProfile"]["alert"]["cover"]
		var original_cover_base: float = cover["base"]
		cover["base"] = 0.0
		# odds_for clamps to defaultMin, so a zero base alone still covers on a tiny roll.
		var had_min: bool = cover.has("min")
		var original_cover_min: Variant = cover.get("min")
		cover["min"] = 0.0
		for start in [0, top]:
			GameState.reset()
			Crafting.inventory_add("blast", 1, 1)
			Events.start_event("test_no_roll_item", { "startAlert": start })
			Events.advance()
			assert_eq(Events.alert_level(), start, "no raise before commit")
			Events.choose(0)
			assert_eq(Events.alert_level(), mini(start + 1, top), "Blast +1 tier, clamped (start %d)" % start)
			assert_eq(Crafting.inventory_qty("blast"), 0, "spent")
		GameState.reset()
		Crafting.inventory_add("skeletonKey", 1, 1)
		GameData.EVENTS["test_no_roll_item"]["cards"][1]["choices"][0]["requires"]["item"] = "skeletonKey"
		var items: Array = GameData.EVENTS["test_no_roll_item"]["cards"][1]["choices"][0]["items"]
		items[0] = { "item": "skeletonKey", "optional": true, "label": "Skeleton Key", "effect": { "kind": "unlock" } }
		Events.start_event("test_no_roll_item")
		Events.advance()
		Events.choose(0)
		assert_eq(Events.alert_level(), 0, "Skeleton Key leaves the alert alone")
		assert_eq(Crafting.inventory_qty("skeletonKey"), 0, "spent")
		cover["base"] = original_cover_base
		if had_min:
			cover["min"] = original_cover_min
		else:
			cover.erase("min")
		GameData.EVENTS = original_events
	)

	run_case("a_next_check_only_mod_applies_to_the_next_check_only", func():
		GameState.reset()
		Crafting.inventory_add("blast", 1, 1)
		var original_events := _install_no_roll_item_event()
		Events.start_event("test_no_roll_item")
		Events.advance()
		Events.choose(0)
		Events.advance()
		assert_eq(Events.current_card_key(), "push")
		var odds := Events.check_odds(0)
		assert_almost_eq(odds["probability"], 0.35, 0.0001, "next check takes −0.15")
		assert_true(odds["mods"].any(func(m: Dictionary) -> bool: return m["label"] == GameData.RECIPES["blast"]["name"] and is_equal_approx(m["delta"], -0.15)), "shown under the item's name")
		GameData.EVENTS["test_no_roll_item"]["cards"][2]["choices"][0]["check"]["max"] = 0.0
		Events.choose(0)
		assert_eq(GameState.state["event"]["choiceResults"]["2"]["outcome"], "fail")
		Events.advance()
		assert_eq(Events.current_card_key(), "push2")
		assert_almost_eq(Events.check_odds(0)["probability"], 0.5, 0.0001, "gone after one check, though it failed")
		GameData.EVENTS = original_events
	)

	run_case("rewinding_a_committed_toggle_returns_the_item", func():
		GameState.reset()
		GameState.state["player"]["inventory"]["rewind"] = { "1": 1 }
		Crafting.inventory_add("prophetsBreath", 1, 1)
		var original_events := _install_item_check_event(0.4, true)
		Events.start_event("test_check_event")
		Events.advance()
		Events.toggle_item(0, "prophetsBreath")
		Events.choose(0)
		assert_true(Events.rewind()["ok"])
		assert_eq(Crafting.inventory_qty("prophetsBreath"), 1, "rewind loses nothing")
		GameData.EVENTS = original_events
	)

	run_case("a_non_consuming_optional_item_is_kept_on_commit", func():
		GameState.reset()
		Crafting.inventory_add("prophetsBreath", 1, 1)
		var original_events := _install_item_check_event(0.4, false)
		Events.start_event("test_check_event")
		Events.advance()
		Events.toggle_item(0, "prophetsBreath")
		Events.choose(0)
		assert_eq(Crafting.inventory_qty("prophetsBreath"), 1)
		GameData.EVENTS = original_events
	)

	run_case("the_toggled_item_set_is_part_of_the_roll_key", func():
		GameState.reset()
		GameState.state["world"]["rollSeed"] = 99
		Crafting.inventory_add("prophetsBreath", 1, 1)
		var original_events := _install_item_check_event(0.4, true)
		Events.start_event("test_check_event")
		Events.advance()
		var bare: float = Events.check_roll(0)
		Events.toggle_item(0, "prophetsBreath")
		var prepared: float = Events.check_roll(0)
		assert_true(prepared != bare, "changed preparation, different roll")
		Events.toggle_item(0, "prophetsBreath")
		assert_eq(Events.check_roll(0), bare, "same preparation, same roll")
		GameData.EVENTS = original_events
	)

	run_case("roll_seed_is_backfilled_for_saves_missing_it", func():
		var save: Dictionary = GameState.new_game_state()
		save["world"].erase("rollSeed")
		var backfilled: Dictionary = SaveManager.backfill_defaults(save)
		assert_true(backfilled["world"].has("rollSeed"))
	)

	run_case("check_events_pass_the_event_validator", func():
		var errors: Array[String] = []
		GameData._validate_choice_card(_check_choice_card(0.5), "test", errors)
		assert_eq(errors, [] as Array[String])
	)

	# ── multi-attempt checks (R§3.9a "Attempts") ────────────────────────

	run_case("a_sure_multi_attempt_check_applies_per_success_effects_and_count_text", func():
		GameState.reset()
		var original_events := _install_attempts_check_event(1.0, 2)
		var cash_before: int = GameState.state["player"]["cash"]
		Events.start_event("test_check_event")
		Events.advance()
		assert_eq(Events.check_odds(0)["attempts"], 2)
		Events.choose(0)
		assert_eq(Crafting.inventory_qty("timePearl"), 2, "one pearl per success")
		assert_eq(Events.choice_record("test_check_event", "push"), { "id": "push", "outcome": "success", "successes": 2 })
		var resolution: Dictionary = Events.revealed_cards().back()
		assert_eq(resolution["text"], "Two took.", "text keyed by success count")
		assert_eq([resolution["successes"], resolution["attempts"]], [2, 2])
		assert_eq(GameState.state["player"]["cash"], cash_before, "a keyed outcome replaces the success fallback")
		GameData.EVENTS = original_events
	)

	run_case("a_hopeless_multi_attempt_check_uses_the_zero_count_outcome", func():
		GameState.reset()
		var original_events := _install_attempts_check_event(0.0, 4)
		Events.start_event("test_check_event")
		Events.advance()
		Events.choose(0)
		assert_eq(Crafting.inventory_qty("timePearl"), 0)
		assert_eq(Events.choice_record("test_check_event", "push"), { "id": "push", "outcome": "fail", "successes": 0 })
		assert_eq(Events.revealed_cards().back()["text"], "None took.")
		assert_true(GameState.state["flags"].get("noneTook", false))
		assert_true(not GameState.state["flags"].get("checkFailed", false), "fail fallback not used")
		GameData.EVENTS = original_events
	)

	run_case("an_unkeyed_success_count_falls_back_to_success", func():
		GameState.reset()
		var original_events := _install_attempts_check_event(1.0, 3)
		var cash_before: int = GameState.state["player"]["cash"]
		Events.start_event("test_check_event")
		Events.advance()
		Events.choose(0)
		assert_eq(Crafting.inventory_qty("timePearl"), 3)
		assert_eq(Events.revealed_cards().back()["text"], "It worked.")
		assert_eq(GameState.state["player"]["cash"], cash_before + 30)
		GameData.EVENTS = original_events
	)

	run_case("each_attempt_rolls_its_own_deterministic_value", func():
		var counts: Array = []
		for i in range(2):
			GameState.reset()
			GameState.state["world"]["rollSeed"] = 77
			var original_events := _install_attempts_check_event(0.5, 4)
			Events.start_event("test_check_event")
			Events.advance()
			var rolls: Array = []
			for a in range(4):
				rolls.append(Events.check_roll(0, a))
			assert_eq(rolls[0], Events.check_roll(0), "attempt 0 is the single-check roll")
			assert_true(rolls[1] != rolls[0] and rolls[2] != rolls[1], "attempts roll independently")
			Events.choose(0)
			var expected: int = rolls.filter(func(r: float) -> bool: return r < 0.5).size()
			assert_eq(Events.choice_record("test_check_event", "push")["successes"], expected, "one success per roll under p")
			counts.append(expected)
			GameData.EVENTS = original_events
		assert_eq(counts[0], counts[1], "same seed, same rolls")
	)

	run_case("a_rewound_multi_attempt_check_rerolls_every_attempt_best_of_two", func():
		var successes := 0
		for roll_seed in range(1, 201):
			GameState.reset()
			GameState.state["world"]["rollSeed"] = roll_seed
			GameState.state["player"]["inventory"]["rewind"] = { "1": 1 }
			var original_events := _install_attempts_check_event(0.5, 2)
			Events.start_event("test_check_event")
			Events.advance()
			var first: Array = [Events.check_roll(0, 0), Events.check_roll(0, 1)]
			Events.choose(0)
			Events.rewind()
			assert_eq(Crafting.inventory_qty("timePearl"), 0, "rewind returns the pearls")
			assert_true(Events.check_roll(0, 1) != first[1], "attempt re-rolls fresh")
			Events.choose(0)
			successes += int(Events.choice_record("test_check_event", "push")["successes"])
			GameData.EVENTS = original_events
		assert_true(successes > 260 and successes < 340, "best-of-two per attempt near 75%% (got %d/400)" % successes)
	)

	run_case("an_earlier_check_outcome_mod_applies_to_every_attempt", func():
		GameState.reset()
		GameState.state["world"]["rollSeed"] = 5
		var original_events := _install_check_event(1.0)
		GameData.EVENTS["test_check_event"]["cards"][1]["choices"][0]["success"]["effects"] = [{ "op": "set_flag", "flag": "jamesWatching", "value": true }]
		Events.start_event("test_check_event")
		Events.advance()
		Events.choose(0)
		GameData.EVENTS = original_events

		original_events = _install_attempts_check_event(0.45, 4)
		GameData.EVENTS["test_check_event"]["cards"][1]["choices"][0]["check"]["mods"] = [{ "flag": "jamesWatching", "add": 0.1, "label": "James is watching" }]
		Events.start_event("test_check_event")
		Events.advance()
		assert_almost_eq(Events.check_odds(0)["probability"], 0.55, 0.0001, "the earlier success lifts the odds")
		var expected := 0
		for a in range(4):
			if Events.check_roll(0, a) < 0.55:
				expected += 1
		Events.choose(0)
		assert_eq(Events.choice_record("test_check_event", "push")["successes"], expected, "every attempt rolls against the lifted odds")
		GameData.EVENTS = original_events
	)

	run_case("multi_attempt_checks_pass_the_event_validator", func():
		var original_events := _install_attempts_check_event(0.5, 2)
		var errors: Array[String] = []
		GameData._validate_choice_card(GameData.EVENTS["test_check_event"]["cards"][1], "test", errors)
		assert_eq(errors, [] as Array[String])
		var bad: Dictionary = GameData.EVENTS["test_check_event"]["cards"][1].duplicate(true)
		bad["choices"][0]["bySuccesses"]["many"] = { "result_text": "x", "effects": [] }
		GameData._validate_choice_card(bad, "test", errors)
		assert_eq(errors.size(), 1, "a non-count key is flagged")
		GameData.EVENTS = original_events
	)

	# ── requires and goto (R§3.9a "Requires", "Goto") ───────────────────

	run_case("requires_and_mods_share_one_condition_evaluator", func():
		GameState.reset()
		var conditions: Array = [
			{ "flag": "condFlag" },
			{ "choice": { "event": "condEvent", "card": "bravery", "option": "brave" } },
			{ "path": "player.craftingSkill", "atLeast": 3 },
			{ "relation": "archie", "atLeast": 15 },
			{ "cash": { "atLeast": 50 } },
			{ "item": "enhancementPowder" },
			{ "item": "timePearl", "equipped": true },
		]
		GameState.state["player"]["cash"] = 0
		GameState.state["player"]["craftingSkill"] = 1
		for cond in conditions:
			assert_true(not Events.condition_met(cond), "unmet: %s" % str(cond))
			var mod: Dictionary = cond.duplicate()
			mod["add"] = 0.1
			assert_almost_eq(Events.odds_for({ "base": 0.4, "mods": [mod], "min": 0.0, "max": 1.0 })["probability"], 0.4, 0.0001, "mod off: %s" % str(cond))
		GameState.state["flags"]["condFlag"] = true
		GameState.state["flags"]["choices"]["condEvent"] = { "bravery": { "id": "brave" } }
		GameState.state["player"]["craftingSkill"] = 3
		GameState.state["contacts"]["archie"]["relation"] = 15
		GameState.state["player"]["cash"] = 50
		Crafting.inventory_add("timePearl", 1, 1)
		Crafting.inventory_add("enhancementPowder", 1, 1)
		assert_true(Loadout.equip(0, "timePearl", 1)["ok"])
		for cond in conditions:
			assert_true(Events.condition_met(cond), "met: %s" % str(cond))
			var mod: Dictionary = cond.duplicate()
			mod["add"] = 0.1
			assert_almost_eq(Events.odds_for({ "base": 0.4, "mods": [mod], "min": 0.0, "max": 1.0 })["probability"], 0.5, 0.0001, "mod on: %s" % str(cond))
	)

	run_case("a_gated_option_hides_or_disables_and_cant_be_committed", func():
		GameState.reset()
		var original_events := _install_gated_event()
		GameState.state["player"]["cash"] = 20
		Events.start_event("test_gated_event")
		Events.advance()
		var snapshots_before: int = GameState.state["event"]["snapshots"].size()
		assert_eq(Events.option_gate(0)["display"], "disable")
		assert_eq(Events.option_gate(0)["reason"], "Needs £50")
		assert_eq(Events.option_gate(1)["display"], "hide", "display defaults to hide")
		assert_eq(Events.option_gate(2)["display"], "show", "no requires: shows")
		Events.choose(0)
		Events.choose(1)
		assert_true(Events.is_awaiting_choice(), "neither gated option commits")
		assert_eq(GameState.state["player"]["cash"], 20, "no effects ran")
		assert_eq(Events.choice_record("test_gated_event", "pick"), {}, "nothing remembered")
		assert_eq(GameState.state["event"]["snapshots"].size(), snapshots_before, "no snapshot taken")
		GameState.state["player"]["cash"] = 60
		GameState.state["flags"]["secretFlag"] = true
		assert_eq(Events.option_gate(0)["display"], "show", "met: shows")
		assert_eq(Events.option_gate(1)["display"], "show")
		Events.choose(0)
		assert_eq(GameState.state["player"]["cash"], 10, "a met gate commits")
		GameData.EVENTS = original_events
	)

	run_case("unmet_requirement_lines_list_only_the_unmet_parts", func():
		GameState.reset()
		var original_events := _install_gated_event()
		var obs := { "id": "raid", "ore": "physics", "atLeast": 1 }
		var def: Dictionary = GameData.EVENTS["test_gated_event"]
		def["observations"] = { "raid": { "name": "The yard", "mods": [], "blocks": { "physics": { "tiers": [{ "base": 0.5, "text": "A latch." }] } } } }
		var choices: Array = def["cards"][1]["choices"]
		choices[0]["requires"] = { "observed": obs, "display": "disable" }
		choices[1]["requires"] = { "item": "timePearl", "display": "disable" }
		choices[2]["requires"] = { "all": [{ "observed": obs }, { "item": "timePearl" }], "display": "disable" }
		Events.start_event("test_gated_event")
		Events.advance()
		assert_eq(Events.unmet_requirement_lines(0), ["Needs: The yard, Physics tier 1"], "observation only")
		assert_eq(Events.unmet_requirement_lines(1), ["Needs: Time Pearl in your bag"], "item only")
		assert_eq(Events.unmet_requirement_lines(2).size(), 2, "combined lists both")
		Crafting.inventory_add("timePearl", 1, 1)
		assert_eq(Events.unmet_requirement_lines(1), [], "met item: none")
		assert_eq(Events.unmet_requirement_lines(2), ["Needs: The yard, Physics tier 1"], "only the unmet part")
		assert_eq(Events.unmet_requirement_lines(3), [], "no requires: none")
		GameData.EVENTS = original_events
	)

	run_case("a_plain_option_goto_jumps_forward_past_the_branch", func():
		GameState.reset()
		var original_events := _install_gated_event()
		GameState.state["player"]["cash"] = 60
		Events.start_event("test_gated_event")
		Events.advance()
		Events.choose(0)
		Events.advance()
		assert_eq(Events.current_card_key(), "rejoin")
		assert_eq(_texts(Events.revealed_cards()), ["Setup", "Pick one", "Paid.", "Rejoin"], "the skipped card is never revealed")
		assert_eq(Events.current_image_path(), null, "the skipped card's image never shows")
		assert_true(Events.is_last_card())
		GameData.EVENTS = original_events
	)

	run_case("a_blank_result_text_shows_no_resolution_and_moves_straight_on", func():
		GameState.reset()
		var original_events := _install_gated_event()
		var options: Array = GameData.EVENTS["test_gated_event"]["cards"][1]["choices"]
		options[0]["result_text"] = null
		options[2]["result_text"] = "  "
		GameState.state["player"]["cash"] = 60
		Events.start_event("test_gated_event")
		Events.advance()
		var snapshots_before: int = GameState.state["event"]["snapshots"].size()
		Events.choose(0)
		assert_eq(Events.current_card_key(), "rejoin", "null result_text: straight to the goto card")
		assert_eq(_texts(Events.revealed_cards()), ["Setup", "Pick one", "Rejoin"], "no resolution card")
		assert_eq(GameState.state["player"]["cash"], 10, "the option's effects still apply")
		assert_eq(GameState.state["event"]["snapshots"].size(), snapshots_before + 1, "one Rewind step for pick + move on")
		GameState.reset()
		Events.start_event("test_gated_event")
		Events.advance()
		Events.choose(2)
		assert_eq(Events.current_card_key(), "branch", "blank result_text, no goto: the next card")
		assert_eq(_texts(Events.revealed_cards()), ["Setup", "Pick one", "Branch"])
		GameData.EVENTS = original_events
	)

	run_case("a_blank_result_text_on_the_last_card_finishes_the_event", func():
		GameState.reset()
		var original_events := _install_gated_event()
		var event: Dictionary = GameData.EVENTS["test_gated_event"]
		event["cards"] = event["cards"].slice(0, 2)
		event["cards"][1]["choices"][2]["result_text"] = ""
		event["on_complete"] = [{ "op": "set_flag", "flag": "gatedDone", "value": true }]
		Events.start_event("test_gated_event")
		Events.advance()
		Events.choose(2)
		assert_eq(GameState.state["event"], null, "the event finished")
		assert_true(GameState.state["flags"].get("gatedDone", false), "on_complete ran")
		GameData.EVENTS = original_events
	)

	run_case("an_option_without_goto_plays_on_to_the_next_card", func():
		GameState.reset()
		var original_events := _install_gated_event()
		Events.start_event("test_gated_event")
		Events.advance()
		Events.choose(2)
		Events.advance()
		assert_eq(_texts(Events.revealed_cards()), ["Setup", "Pick one", "Walked.", "Branch"])
		assert_eq(Events.current_image_path(), "res://branch.png")
		Events.advance()
		assert_eq(_texts(Events.revealed_cards()), ["Setup", "Pick one", "Walked.", "Branch", "Rejoin"])
		GameData.EVENTS = original_events
	)

	run_case("a_check_outcome_goto_jumps_forward", func():
		GameState.reset()
		var original_events := _install_gated_event()
		Events.start_event("test_gated_event")
		Events.advance()
		Events.choose(3)
		Events.advance()
		assert_eq(_texts(Events.revealed_cards()), ["Setup", "Pick one", "Pushed through.", "Rejoin"])
		GameData.EVENTS = original_events
	)

	run_case("a_backwards_non_choice_or_out_of_range_goto_is_rejected", func():
		var original_events := _install_gated_event()
		for bad in [0, 4, 99, -1, "3"]:
			GameState.reset()
			GameState.state["player"]["cash"] = 60
			GameData.EVENTS["test_gated_event"]["cards"][1]["choices"][0]["goto"] = bad
			Events.start_event("test_gated_event")
			Events.advance()
			Events.choose(0)
			assert_true(not GameState.state["event"]["choiceResults"]["1"].has("goto"), "goto %s not recorded" % str(bad))
			Events.advance()
			assert_eq(Events.current_card_key(), "branch", "goto %s falls through to the next card" % str(bad))
		GameData.EVENTS = original_events
	)

	run_case("a_backward_goto_to_a_choice_card_loops_back_to_an_unresolved_hub", func():
		GameState.reset()
		var original_events := _install_gated_event()
		var cards: Array = GameData.EVENTS["test_gated_event"]["cards"]
		cards[1]["choices"][2]["goto"] = 1  # "Walk": back to the hub
		cards[1]["choices"][2]["reselectable"] = true
		cards[1]["choices"][0]["goto"] = null
		GameState.state["player"]["cash"] = 60
		Crafting.inventory_add("rewind", 1, 2)
		Events.start_event("test_gated_event")
		Events.advance()
		Events.choose(2)
		assert_eq(GameState.state["event"]["choiceResults"]["1"]["goto"], 1, "backward goto to a choice card recorded")
		Events.advance()
		assert_eq(Events.current_card_key(), "pick", "cursor back on the hub")
		assert_true(Events.is_awaiting_choice(), "hub is selectable again")
		assert_eq(_texts(Events.revealed_cards()), ["Setup", "Pick one"], "no stale result, no duplicate cards")
		Events.choose(2)
		Events.advance()
		Events.choose(0)  # Pay: exits the loop forward, no goto -> next card
		assert_eq(_texts(Events.revealed_cards()), ["Setup", "Pick one", "Paid."])
		assert_true(Events.rewind()["ok"])
		assert_true(Events.is_awaiting_choice(), "rewind mid-loop restores the hub")
		assert_eq(_texts(Events.revealed_cards()), ["Setup", "Pick one"])
		GameData.EVENTS = original_events
	)

	run_case("a_picked_one_shot_option_is_hidden_on_hub_return_unless_reselectable", func():
		GameState.reset()
		var original_events := _install_gated_event()
		var cards: Array = GameData.EVENTS["test_gated_event"]["cards"]
		cards[1]["choices"][2]["goto"] = 1  # "Walk": back-edge
		cards[1]["choices"][0]["goto"] = null
		GameState.state["player"]["cash"] = 60
		Events.start_event("test_gated_event")
		Events.advance()
		assert_eq(Events.option_gate(2)["display"], "show", "unpicked shows")
		Events.choose(2)
		Events.advance()
		assert_eq(Events.option_gate(2)["display"], "hide", "picked one-shot hidden on return")
		Events.choose(2)
		assert_true(Events.is_awaiting_choice(), "a hidden one-shot cannot be re-picked")
		assert_true(GameState.state["event"]["picked"]["1"].has(2), "pick recorded as plain data")
		cards[1]["choices"][2]["reselectable"] = true
		assert_eq(Events.option_gate(2)["display"], "show", "reselectable stays shown")
		cards[1]["choices"][2].erase("reselectable")
		# resets when the event runs again
		GameState.state["event"] = null
		Events.start_event("test_gated_event")
		Events.advance()
		assert_eq(Events.option_gate(2)["display"], "show", "fresh run resets picks")
		GameData.EVENTS = original_events
	)

	run_case("pub_finished_conversation_returns_to_the_choice_options_and_exit_still_works", func():
		GameState.reset()
		Events.start_event("prologue_pub")
		Events.advance()  # prompt -> options
		Events.choose(0)
		Events.advance()  # answer card -> back to hub
		assert_eq(Events.current_card_key(), "c1", "back on the choice card")
		assert_true(Events.is_choosing(), "lands on the options, not the intro prompt")
		assert_true(Events.is_awaiting_choice(), "hub selectable again")
		assert_true(Events.hub_exit_available(), "the way out is still offered")
		Events.choose(Events.hub_exit_index())
		Events.advance()
		assert_true(Events.current_card_key() != "c1", "exit moves on past the hub")
		GameState.reset()
	)

	run_case("the_demo_hub_event_asks_all_questions_then_the_exit_opens", func():
		GameState.reset()
		var original_events := _install_demo_hub()
		Events.start_event("demo_hub_questions")
		Events.advance()
		assert_true(Events.is_awaiting_choice(), "at the hub")
		assert_eq(Events.hub_exit_index(), 3, "exit option found")
		assert_true(not Events.hub_exit_available(), "advance 'all': exit hidden at first")
		Events.choose(3)
		assert_true(Events.is_awaiting_choice(), "a locked exit can't be committed")
		Events.choose(0)  # lease: one-card branch
		Events.advance()
		assert_true(Events.is_awaiting_choice(), "hub again")
		assert_eq(Events.option_gate(0)["display"], "hide", "asked one-shot removed")
		Events.choose(1)  # neighbours: two-card branch
		Events.advance()
		Events.advance()
		assert_true(Events.is_awaiting_choice(), "two-card branch returns to the hub")
		assert_true(not Events.hub_exit_available(), "the reselectable roof question is still unasked")
		Events.choose(2)  # roof
		Events.advance()
		assert_true(Events.hub_exit_available(), "all asked: exit open")
		assert_eq(Events.option_gate(2)["display"], "show", "reselectable stays")
		assert_true(Events.option_gate(2)["asked"], "reselectable marked asked")
		Events.choose(3)
		assert_true(not Events.is_awaiting_choice(), "past the hub")
		assert_true(_texts(Events.revealed_cards()).has("You take the keys. They are warmer than they should be."), "closing card reached")
		GameData.EVENTS = original_events
	)

	run_case("a_context_hub_offers_context_options_with_tokens_filled_then_its_exit", func():
		GameState.reset()
		var original_events := _install_context_hub()
		var context := { "who": "James", "agenda": [
			{ "id": "a", "label": "{who}'s plan", "effects": [{ "op": "add", "path": "player.cash", "value": 5 }], "result_text": "{who} nods." },
			{ "id": "b", "label": "Other plan", "effects": [], "result_text": "Fine." },
		] }
		Events.start_event("test_context_hub", context)
		Events.advance()
		var choices: Array = Events.current_card()["choices"]
		assert_eq(choices.size(), 3, "two context options + authored exit")
		assert_eq(choices[0]["label"], "James's plan", "label tokens filled")
		assert_eq(Events.hub_exit_index(), 2, "authored exit after generated options")
		assert_true(Events.hub_exit_available(), "anytime exit")
		GameState.state["player"]["inventory"]["rewind"] = { "1": 1 }
		var cash: int = int(GameState.state["player"]["cash"])
		Events.choose(0)
		assert_eq(int(GameState.state["player"]["cash"]), cash + 5, "generated option's effect applied")
		assert_true(_texts(Events.revealed_cards()).has("James nods."), "result_text tokens filled")
		assert_eq(Events.choice_id("test_context_hub", "agenda"), "a")
		assert_true(Events.rewind()["ok"])
		assert_eq(int(GameState.state["player"]["cash"]), cash, "Rewind undoes the effect")
		assert_eq(Events.current_card()["choices"][1]["label"], "Other plan", "context options restored after Rewind")
		Events.choose(1)
		Events.advance()
		assert_true(_texts(Events.revealed_cards()).has("After."), "event continues past the hub")
		Events.start_event("test_context_hub", context)
		Events.advance()
		Events.choose(2)
		assert_true(not Events.is_awaiting_choice(), "exit taken")
		assert_true(_texts(Events.revealed_cards()).has("After."), "exit continues too")
		GameData.EVENTS = original_events
		GameState.state["event"] = null
	)

	run_case("a_card_list_stored_in_event_state_is_the_live_card_list", func():
		GameState.reset()
		var original_events := _install_context_hub()
		Events.start_event("test_context_hub", {})
		assert_eq(Events.live_cards().size(), 3, "no stored list: authored cards")
		var stored: Array = [
			{ "type": "narration", "label": null, "speaker": null, "text": "Stored one." },
			{ "type": "narration", "label": null, "speaker": null, "text": "Stored two." },
		]
		GameState.state["event"]["cards"] = stored
		# Index kept: the stored list has no keys; the cursor is set directly.
		GameState.state["event"]["cardIndex"] = 0
		assert_eq(Events.live_cards().size(), 2, "stored list wins")
		assert_eq(Events.current_card()["text"], "Stored one.", "current_card reads stored list")
		Events.advance()
		assert_eq(Events.current_card()["text"], "Stored two.", "advance walks stored list")
		GameData.EVENTS = original_events
		GameState.state["event"] = null
	)

	run_case("splice_cards_expand_at_start_and_play_with_gotos_and_context_fill", func():
		GameState.reset()
		var original_events: Dictionary = GameData.EVENTS
		GameData.EVENTS = GameData.EVENTS.duplicate()
		var splices: Array = [
			{ "type": "splice", "key": "slotA" },
			{ "type": "splice", "key": "slotB" },
			{ "type": "splice", "key": "slotC" },
		]
		GameData.EVENTS["test_splice_in"] = { "id": "test_splice_in", "fillFromContext": true, "on_complete": [], "cards": [
			{ "type": "narration", "label": null, "speaker": null, "text": "A", "goto": "slotB.third" },
		] + splices + [{ "type": "narration", "key": "tail", "label": null, "speaker": null, "text": "Z" }] }
		GameData.EVENTS["test_splice_local"] = { "id": "test_splice_local", "fillFromContext": true, "on_complete": [], "cards": [
			{ "type": "narration", "label": null, "speaker": null, "text": "A" },
		] + splices + [{ "type": "narration", "key": "tail", "label": null, "speaker": null, "text": "Z" }] }
		var slot_b: Array = [
			{ "type": "speaker", "key": "first", "label": null, "speaker": "{who}", "text": "{who} one", "goto": "third" },
			{ "type": "narration", "key": "second", "label": null, "speaker": null, "text": "two" },
			{ "type": "narration", "key": "third", "label": null, "speaker": null, "text": "three", "goto": "tail" },
		]
		# slotA is absent, slotC empty: both add nothing.
		var context := { "who": "Zed", "slotB": slot_b, "slotC": [] }
		var runs := { "test_splice_in": ["A", "three", "Z"], "test_splice_local": ["A", "Zed one", "three", "Z"] }
		for event_id in runs:
			Events.start_event(event_id, context.duplicate(true))
			assert_eq(Events.live_cards().size(), 5,"%s: expanded list" % event_id)
			var played: Array = []
			for _i in 12:
				if GameState.state["event"] == null:
					break
				played.append(Events.current_card()["text"].format(GameState.state["event"]["context"]))
				if played.size() == 1:
					# Snapshot -> restore as pure data resumes on the same card with the same list.
					var copy: Dictionary = JSON.parse_string(JSON.stringify(GameState.state["event"]))
					assert_eq(copy["cards"].size(), Events.live_cards().size(), "%s: stored list survives a round trip" % event_id)
				Events.advance()
			assert_eq(played, runs[event_id], "%s: played run" % event_id)
		var first_card: Dictionary = GameData.EVENTS["test_splice_local"]["cards"][1]
		assert_eq(first_card["type"], "splice", "authored definition keeps its splice cards")
		GameData.EVENTS = original_events
		GameState.state["event"] = null
	)

	run_case("event_validation_accepts_splice_and_rejects_one_without_a_context_key", func():
		var tables: Dictionary = GameData.snapshot().duplicate(true)
		var ok_cards: Array = [{ "type": "splice", "key": "slotB" }, { "type": "narration", "label": null, "speaker": null, "text": "x", "key": "k" }]
		tables["events"]["lint_splice_ok"] = { "id": "lint_splice_ok", "cards": ok_cards, "on_complete": [{ "op": "set_screen", "screen": "phone" }] }
		tables["events"]["lint_splice_bad"] = { "id": "lint_splice_bad", "cards": [{ "type": "splice" }, ok_cards[1]], "on_complete": [{ "op": "set_screen", "screen": "phone" }] }
		var errors: Array = GameData.validate_tables(tables).filter(func(e): return e.contains("lint_splice"))
		assert_eq(errors.size(), 1, "only the keyless splice flagged: %s" % [errors])
		assert_true(String(errors[0]).contains("lint_splice_bad") and String(errors[0]).contains("splice"), "names the bad event: %s" % [errors])
	)

	run_case("splice_namespaces_keys_and_fills_speaker", func():
		GameState.reset()
		var original_events: Dictionary = GameData.EVENTS
		GameData.EVENTS = GameData.EVENTS.duplicate()
		GameData.EVENTS["test_splice_ns"] = { "id": "test_splice_ns", "fillFromContext": true, "on_complete": [], "cards": [
			{ "type": "splice", "key": "slotB" },
		] }
		var context := { "who": "Zed", "slotB": [
			{ "type": "speaker", "key": "first", "label": null, "speaker": "{who}", "text": "{who} one" },
		] }
		Events.start_event("test_splice_ns", context)
		var cards: Array = Events.live_cards()
		assert_eq(cards[0]["key"], "slotB.first", "key namespaced by the splice key")
		var revealed: Array = Events.revealed_cards()
		assert_eq(revealed[0]["text"], "Zed one", "token filled in spliced card")
		assert_eq(revealed[0]["speaker"], "Zed", "speaker filled in spliced card")
		GameData.EVENTS = original_events
		GameState.state["event"] = null
	)

	run_case("a_hub_advance_rule_of_n_opens_the_exit_after_n_questions", func():
		GameState.reset()
		var original_events := _install_demo_hub()
		GameData.EVENTS["demo_hub_questions"]["cards"][1]["advance"] = 1
		Events.start_event("demo_hub_questions")
		Events.advance()
		assert_true(not Events.hub_exit_available(), "none asked")
		Events.choose(0)
		Events.advance()
		assert_true(Events.hub_exit_available(), "one asked meets N=1")
		GameData.EVENTS["demo_hub_questions"]["cards"][1]["advance"] = "anytime"
		assert_true(Events.hub_exit_available(), "anytime")
		GameData.EVENTS = original_events
	)

	run_case("an_unmeetable_hub_advance_rule_still_shows_the_exit", func():
		GameState.reset()
		var original_events := _install_demo_hub()
		GameData.EVENTS["demo_hub_questions"]["cards"][1]["advance"] = 9
		Events.start_event("demo_hub_questions")
		Events.advance()
		assert_true(Events.hub_exit_available(), "exit opens despite N=9 > 3 questions")
		GameData.EVENTS = original_events
	)

	run_case("a_reasked_hub_question_does_not_refire_its_effects", func():
		GameState.reset()
		var original_events := _install_demo_hub()
		var roof: Dictionary = GameData.EVENTS["demo_hub_questions"]["cards"][1]["choices"][2]
		roof["effects"] = [{ "op": "add", "path": "player.cash", "value": 5 }]
		var before: int = GameState.state["player"]["cash"]
		Events.start_event("demo_hub_questions")
		Events.advance()
		Events.choose(2)
		Events.advance()
		assert_eq(GameState.state["player"]["cash"], before + 5, "first ask fires")
		Events.choose(2)
		Events.advance()
		assert_eq(GameState.state["player"]["cash"], before + 5, "second ask doesn't re-fire")
		assert_true(GameState.state["event"]["picked"]["1"].has(2), "asked set is plain state data")
		GameData.EVENTS = original_events
	)

	run_case("the_last_forward_exit_stays_visible_so_a_hub_cannot_soft_lock", func():
		GameState.reset()
		var original_events := _install_gated_event()
		var cards: Array = GameData.EVENTS["test_gated_event"]["cards"]
		cards[1]["choices"][2]["goto"] = 1
		GameState.state["player"]["cash"] = 60
		Events.start_event("test_gated_event")
		Events.advance()
		GameState.state["event"]["picked"] = { "1": [0, 1, 2, 3] }
		var shown := 0
		for i in range(cards[1]["choices"].size()):
			if Events.option_gate(i)["display"] == "show":
				shown += 1
		assert_true(shown >= 1, "a forward exit is still shown")
		GameData.EVENTS = original_events
	)

	run_case("a_backward_goto_to_a_non_choice_card_still_errors", func():
		GameState.reset()
		var original_events := _install_gated_event()
		GameData.EVENTS["test_gated_event"]["cards"][2]["goto"] = 0
		Events.start_event("test_gated_event")
		Events.advance()
		Events.choose(2)
		Events.advance()
		Events.advance()
		assert_eq(Events.current_card_key(), "rejoin", "rejected: plays on to the next card")
		GameData.EVENTS = original_events
	)

	run_case("rewind_across_a_goto_restores_the_revealed_history", func():
		GameState.reset()
		var original_events := _install_gated_event()
		GameState.state["player"]["cash"] = 60
		Crafting.inventory_add("rewind", 1, 2)
		Events.start_event("test_gated_event")
		Events.advance()
		Events.choose(0)
		Events.advance()
		assert_eq(Events.current_card_key(), "rejoin")
		assert_true(Events.rewind()["ok"])
		assert_eq(Events.current_card_key(), "pick", "back on the resolved choice card")
		assert_eq(_texts(Events.revealed_cards()), ["Setup", "Pick one", "Paid."])
		assert_true(Events.rewind()["ok"])
		assert_true(Events.is_awaiting_choice(), "the pick is undone")
		assert_eq(_texts(Events.revealed_cards()), ["Setup", "Pick one"])
		assert_eq(GameState.state["player"]["cash"], 60)
		Events.choose(2)
		Events.advance()
		assert_eq(_texts(Events.revealed_cards()), ["Setup", "Pick one", "Walked.", "Branch"], "a different pick takes the branch")
		GameData.EVENTS = original_events
	)

	run_case("a_goto_survives_a_save_round_trip_as_a_float", func():
		GameState.reset()
		var original_events := _install_gated_event()
		GameState.state["player"]["cash"] = 60
		Events.start_event("test_gated_event")
		Events.advance()
		Events.choose(0)
		GameState.state["event"]["choiceResults"]["1"]["goto"] = 3.0  # as JSON reloads it
		Events.advance()
		assert_eq(Events.current_card_key(), "rejoin")
		assert_eq(_texts(Events.revealed_cards()), ["Setup", "Pick one", "Paid.", "Rejoin"])
		GameData.EVENTS = original_events
	)

	run_case("a_key_goto_jumps_forward_like_its_index", func():
		GameState.reset()
		var original_events := _install_gated_event()
		var cards: Array = GameData.EVENTS["test_gated_event"]["cards"]
		cards[3]["key"] = "rejoin"
		cards[1]["choices"][0]["goto"] = "rejoin"
		GameState.state["player"]["cash"] = 60
		Events.start_event("test_gated_event")
		Events.advance()
		Events.choose(0)
		assert_eq(GameState.state["event"]["choiceResults"]["1"]["goto"], 3, "recorded as the card's index")
		Events.advance()
		assert_eq(_texts(Events.revealed_cards()), ["Setup", "Pick one", "Paid.", "Rejoin"])
		GameData.EVENTS = original_events
	)

	run_case("a_key_goto_back_to_a_choice_card_loops_to_the_hub", func():
		GameState.reset()
		var original_events := _install_gated_event()
		var cards: Array = GameData.EVENTS["test_gated_event"]["cards"]
		cards[1]["choices"][2]["goto"] = "pick"
		cards[1]["choices"][2]["reselectable"] = true
		Events.start_event("test_gated_event")
		Events.advance()
		Events.choose(2)
		Events.advance()
		assert_eq(Events.current_card_key(), "pick", "cursor back on the hub")
		assert_true(Events.is_awaiting_choice(), "hub is selectable again")
		GameData.EVENTS = original_events
	)

	run_case("an_illegal_or_unknown_key_goto_is_rejected", func():
		var original_events := _install_gated_event()
		GameData.EVENTS["test_gated_event"]["cards"][0]["key"] = "setup"
		for bad in ["setup", "nowhere"]:
			GameState.reset()
			GameState.state["player"]["cash"] = 60
			GameData.EVENTS["test_gated_event"]["cards"][1]["choices"][0]["goto"] = bad
			Events.start_event("test_gated_event")
			Events.advance()
			Events.choose(0)
			assert_true(not GameState.state["event"]["choiceResults"]["1"].has("goto"), "goto %s not recorded" % bad)
			Events.advance()
			assert_eq(Events.current_card_key(), "branch", "goto %s falls through to the next card" % bad)
		GameData.EVENTS = original_events
	)

	# ── card-level goto and end (R§3.9a "Goto") ─────────────────────────

	run_case("a_card_key_goto_and_a_conditional_key_entry_jump_on_continue", func():
		GameState.reset()
		var original_events := _install_routed_event()
		var cards: Array = GameData.EVENTS["test_routed_event"]["cards"]
		cards[3]["key"] = "flagged"
		cards[5]["key"] = "finale"
		cards[0]["goto"] = [{ "if": { "flag": "routeFlag" }, "card": "flagged" }, { "card": 2 }]
		cards[3]["goto"] = "finale"
		GameState.state["flags"]["routeFlag"] = true
		Events.start_event("test_routed_event")
		Events.advance()
		Events.advance()
		assert_eq(_texts(Events.revealed_cards()), ["Setup", "Flagged", "Finale"])
		GameData.EVENTS = original_events
	)

	run_case("a_card_goto_and_a_matching_conditional_entry_jump_on_continue", func():
		GameState.reset()
		var original_events := _install_routed_event()
		GameState.state["flags"]["routeFlag"] = true
		Events.start_event("test_routed_event")
		Events.advance()
		assert_eq(Events.current_card_key(), "flagged", "the first matching entry wins")
		Events.advance()
		assert_eq(Events.current_card_key(), "finale", "a plain card goto jumps")
		assert_eq(_texts(Events.revealed_cards()), ["Setup", "Flagged", "Finale"])
		assert_eq(Events.current_image_path(), "res://flagged.png", "skipped cards' images never show")
		GameState.state["flags"]["routeFlag"] = false
		assert_eq(_texts(Events.revealed_cards()), ["Setup", "Flagged", "Finale"], "the path is fixed once taken")
		assert_true(Events.is_last_card())
		GameData.EVENTS = original_events
	)

	run_case("the_else_entry_routes_and_end_finishes_the_event_there", func():
		GameState.reset()
		var original_events := _install_routed_event()
		Events.start_event("test_routed_event")
		Events.advance()
		assert_eq(_texts(Events.revealed_cards()), ["Setup", "Else"])
		assert_eq(Events.current_image_path(), "res://else.png")
		assert_true(Events.is_last_card(), "an end card is the last card")
		Events.advance()
		assert_eq(GameState.state["event"], null, "Continue on an end card finishes the event")
		assert_true(GameState.state["flags"].get("routedDone", false), "on_complete ran")
		GameData.EVENTS = original_events
	)

	run_case("a_conditional_goto_with_no_match_plays_on_to_the_next_card", func():
		GameState.reset()
		var original_events := _install_routed_event()
		GameData.EVENTS["test_routed_event"]["cards"][0]["goto"] = [{ "if": { "flag": "routeFlag" }, "card": 3 }]
		Events.start_event("test_routed_event")
		Events.advance()
		assert_eq(Events.current_card_key(), "skipped")
		assert_eq(Events.current_image_path(), "res://skipped.png")
		GameData.EVENTS = original_events
	)

	run_case("a_context_flag_goto_skips_a_slot_only_when_the_key_is_truthy", func():
		var original_events := _install_routed_event()
		var cond := { "context_flag": "slot" }
		for case in [["text", true], ["", false], [true, true], [false, false], [null, false]]:
			GameState.reset()
			GameData.EVENTS["test_routed_event"]["cards"][0]["goto"] = [{ "if": cond, "card": 3 }]
			Events.start_event("test_routed_event", { "slot": case[0] })
			assert_eq(Events.condition_met(cond), case[1], "context %s" % str(case[0]))
			Events.advance()
			assert_eq(Events.current_card_key(), "flagged" if case[1] else "skipped", "routes on %s" % str(case[0]))
		GameState.reset()
		Events.start_event("test_routed_event")
		assert_true(not Events.condition_met(cond), "a missing key is false")
		GameData.EVENTS = original_events
	)

	run_case("a_backwards_or_out_of_range_card_goto_is_rejected", func():
		var original_events := _install_routed_event()
		for bad in [0, 3, 99, "5", [{ "card": 1 }]]:
			GameState.reset()
			GameState.state["flags"]["routeFlag"] = true
			GameData.EVENTS["test_routed_event"]["cards"][3]["goto"] = bad
			Events.start_event("test_routed_event")
			Events.advance()
			Events.advance()
			assert_eq(Events.current_card_key(), "never", "card goto %s falls through to the next card" % str(bad))
		GameData.EVENTS = original_events
	)

	run_case("rewind_across_a_card_goto_reroutes_on_the_live_condition", func():
		GameState.reset()
		var original_events := _install_routed_event()
		Crafting.inventory_add("rewind", 1, 2)
		GameState.state["flags"]["routeFlag"] = true
		Events.start_event("test_routed_event")
		Events.advance()
		Events.advance()
		assert_true(Events.rewind()["ok"])
		assert_eq(Events.current_card_key(), "flagged")
		assert_eq(_texts(Events.revealed_cards()), ["Setup", "Flagged"])
		assert_true(Events.rewind()["ok"])
		assert_eq(_texts(Events.revealed_cards()), ["Setup"])
		GameState.state["flags"]["routeFlag"] = false
		Events.advance()
		assert_eq(_texts(Events.revealed_cards()), ["Setup", "Else"], "a re-continue evaluates the conditions afresh")
		GameData.EVENTS = original_events
	)

	run_case("an_option_goto_overrides_its_choice_cards_end", func():
		var original_events := _install_gated_event()
		GameData.EVENTS["test_gated_event"]["cards"][1]["end"] = true
		GameState.reset()
		Events.start_event("test_gated_event")
		Events.advance()
		Events.choose(2)
		assert_true(Events.is_last_card(), "an option without goto ends at an end card")
		Events.advance()
		assert_eq(GameState.state["event"], null)
		GameState.reset()
		GameState.state["player"]["cash"] = 60
		Events.start_event("test_gated_event")
		Events.advance()
		Events.choose(0)
		assert_true(not Events.is_last_card(), "an option goto overrides end")
		Events.advance()
		assert_eq(Events.current_card_key(), "rejoin")
		GameData.EVENTS = original_events
	)

	run_case("a_choice_cards_own_goto_applies_when_its_option_has_none", func():
		var original_events := _install_gated_event()
		GameData.EVENTS["test_gated_event"]["cards"][1]["goto"] = 3
		GameState.reset()
		Events.start_event("test_gated_event")
		Events.advance()
		Events.choose(2)
		Events.advance()
		assert_eq(_texts(Events.revealed_cards()), ["Setup", "Pick one", "Walked.", "Rejoin"])
		GameData.EVENTS = original_events
	)

	# ── current_image_path (ui-vision.md §11) ───────────────────────────

	run_case("current_image_path_is_null_when_nothing_has_specified_one", func():
		GameState.reset()
		var original_events := _install_image_choice_event()

		Events.start_event("test_image_choice_event")
		assert_eq(Events.current_image_path(), null, "the opening narration card sets no image")

		GameData.EVENTS = original_events
	)

	run_case("current_image_path_carries_through_a_picked_choices_image_via_the_resolution_card", func():
		GameState.reset()
		var original_events := _install_image_choice_event()

		Events.start_event("test_image_choice_event")
		Events.advance()  # -> choice card
		assert_eq(Events.current_image_path(), null, "the choice prompt itself sets no image")

		Events.choose(0)  # "With image"
		assert_eq(Events.current_image_path(), "res://assets/combat/dummy/attack.png", "the picked choice's image should surface via its synthetic resolution card")

		GameData.EVENTS = original_events
	)

	run_case("current_image_path_stays_sticky_then_clears_on_an_explicit_null", func():
		GameState.reset()
		var original_events := _install_image_choice_event()

		Events.start_event("test_image_choice_event")
		Events.advance()
		Events.choose(0)
		Events.advance()  # -> "Sticky" card, no "image" key at all
		assert_eq(Events.current_image_path(), "res://assets/combat/dummy/attack.png", "omitting the key means no change")

		Events.advance()  # -> "Cleared" card, image: null
		assert_eq(Events.current_image_path(), null, "an explicit null should clear it")

		GameData.EVENTS = original_events
	)

	run_case("current_image_path_ignores_the_unpicked_choice_option", func():
		GameState.reset()
		var original_events := _install_image_choice_event()

		Events.start_event("test_image_choice_event")
		Events.advance()
		Events.choose(1)  # "No image" -- the option that never sets one
		assert_eq(Events.current_image_path(), null, "picking the imageless option should not surface the other option's image")

		GameData.EVENTS = original_events
	)

	# event-images ticket 01: the pilot content wiring on the real "prologue_cold_open"
	# event -- real cards each
	# set a different res://assets/events/intro/<n>.png, proving both the
	# static-image path and the sticky-until-next-entry swap against real
	# data, not a synthetic fixture, and that the wired files actually
	# exist on disk (docs/adr/0005-event-image-asset-contract.md).
	run_case("intro_pilot_images_swap_at_their_wired_cards_and_resolve_to_real_files", func():
		GameState.reset()
		Events.start_event("prologue_cold_open")
		var expected: Variant = "res://assets/events/intro/intro_card1.png"
		assert_eq(Events.current_image_path(), expected, "opening card discovers intro_card1.png")

		# card indexes are zero-based; every wired card is an explicit key
		var wired_at := { 11: "res://assets/events/intro/intro_card5.png", 13: "res://assets/events/intro/intro_card6.png", 14: "res://assets/events/intro/intro_card7.png", 16: "res://assets/events/intro/intro_card8.png", 17: "res://assets/events/intro/intro_card9.png" }
		# The fight card (16) opens a scripted fight, so play stops there and
		# the resume card (17) is entered by hand.
		for i in range(40):
			if Events.is_awaiting_choice():
				Events.choose(0)
			Events.advance()
			# Index kept: image wiring is keyed by card position (1-based filenames).
			var card_index: int = GameState.state["event"]["cardIndex"]
			if wired_at.has(card_index):
				expected = wired_at[card_index]
				assert_true(ResourceLoader.exists(expected), "wired image should exist on disk: %s" % expected)
			assert_eq(Events.current_image_path(), expected, "card %d's image should be whatever the last wired card set" % card_index)
			if card_index >= 16:
				break
		GameState.state["event"]["cardIndex"] = 17
		expected = wired_at[17]
		assert_true(ResourceLoader.exists(expected), "wired image should exist on disk: %s" % expected)
		assert_eq(Events.current_image_path(), expected, "the resume card shows the freeze art")
	)

	run_case("event_card_images_are_discovered_by_event_id_and_one_based_card_index", func():
		GameState.reset()
		Events.start_event("prologue_buyer")

		var wired_at := {
			0: "res://assets/events/prologue_buyer/prologue_buyer_card1.jpg",
			6: "res://assets/events/prologue_buyer/prologue_buyer_card7.jpg",
			8: "res://assets/events/prologue_buyer/prologue_buyer_card9.jpg",
		}
		var expected: String = wired_at[0]
		assert_eq(Events.current_image_path(), expected, "card 1 should discover buyer_card1.jpg")

		var card_count: int = GameData.EVENTS["prologue_buyer"]["cards"].size()
		for i in range(card_count - 1):
			Events.advance()
			# Index kept: image wiring is keyed by card position (1-based filenames).
			var card_index: int = GameState.state["event"]["cardIndex"]
			if wired_at.has(card_index):
				expected = wired_at[card_index]
			assert_eq(Events.current_image_path(), expected, "card %d should use the latest convention-named image" % (card_index + 1))
	)

	run_case("continue_after_choosing_proceeds_to_the_next_card_and_on_complete_still_runs", func():
		GameState.reset()
		var original_events := _install_choice_event()

		Events.start_event("test_choice_event")
		Events.advance()       # -> choice card
		Events.choose(1)       # resolve it
		Events.advance()       # -> "Aftermath" card
		assert_eq(Events.current_card_key(), "aftermath", "Continue after a resolved choice moves to the next real card")

		Events.advance()       # last card -> on_complete
		assert_eq(GameState.state["event"], null, "event should clear after the final continue")
		assert_true(GameState.state["flags"]["choiceEventDone"], "on_complete still runs after a choice card mid-event")

		GameData.EVENTS = original_events
	)

	run_case("rewind_undoes_a_choice_pick", func():
		GameState.reset()
		var original_events := _install_choice_event()
		GameState.state["player"]["inventory"]["rewind"] = { "1": 1 }

		Events.start_event("test_choice_event")
		Events.advance()  # -> choice card
		var cash_before: int = GameState.state["player"]["cash"]

		Events.choose(0)  # "Give £20"
		assert_eq(GameState.state["player"]["cash"], cash_before - 20)

		var result := Events.rewind()
		assert_true(result["ok"])
		assert_eq(GameState.state["player"]["cash"], cash_before, "rewind should undo the choice's effects")
		assert_true(Events.is_awaiting_choice(), "rewind should un-resolve the choice card")

		GameData.EVENTS = original_events
	)

	run_case("rewind_keeps_the_live_presentation_preferences", func():
		GameState.reset()
		var original_events := _install_choice_event()
		GameState.state["player"]["inventory"]["rewind"] = { "1": 1 }

		Events.start_event("test_choice_event")
		Events.advance()  # -> choice card
		Events.choose(0)  # snapshot taken with mapDarkMode absent
		Preferences.set_map_dark_mode(true)
		Preferences.set_reduced_motion(true)

		assert_true(Events.rewind()["ok"])
		assert_eq(GameState.state["meta"].get("mapDarkMode"), true, "rewind never flips the Map dark mode")
		assert_eq(GameState.state["meta"].get("reducedMotion"), true, "rewind never flips reduced motion")

		GameData.EVENTS = original_events
	)

	# ── vein-raiding ticket 02: start_raid_combat /
	# claim_raid_vein / loot_raid_vein ops ───────────────────────────────

	run_case("retired_stealth_ops_fail_effect_validation", func():
		for op in ["stealth_check", "stockpile_stealth_check"]:
			var errors: Array[String] = []
			GameData._validate_effect_list([{ "op": op }], "test", errors)
			assert_eq(errors.size(), 1, "%s should be an unknown effect op" % op)
	)

	run_case("start_raid_combat_op_launches_combat_with_event_raid_context", func():
		GameState.reset()
		var vein := _faction_vein_of_level(2, "physics", "warded")
		GameState.state["world"]["sites"] = [Fixtures.site_with_vein("s1", vein)]
		Events.apply_effects([{ "op": "start_raid_combat", "site_id": "s1" }])
		assert_true(GameState.state["combat"]["active"], "combat should be launched")
		assert_eq(GameState.state["combat"]["context"], Combat.CONTEXT_EVENT_RAID)
		assert_eq(GameState.state["combat"]["veinId"], "fv_test")
	)

	run_case("start_raid_combat_vein_guards_spawns_one_enemy_per_vein_guard_extras_queue", func():
		for case in [["guarded", 0, 1], ["guarded", 1, 2], ["guarded", 3, 4]]:
			GameState.reset()
			var vein := _faction_vein_of_level(2, "physics", case[0])
			vein["guards"] = FactionSim.stockpile_counts(1 + (case[1]))
			GameState.state["world"]["sites"] = [Fixtures.site_with_vein("s1", vein)]
			Events.apply_effects([{ "op": "start_raid_combat", "site_id": "s1", "guards": Events.RAID_GUARDS_FROM_VEIN }])
			var combat: Dictionary = GameState.state["combat"]
			assert_eq(combat["enemies"].size() + combat["enemyQueue"].size(), case[2], "%s + %d extras -> %d enemies" % case)
	)

	run_case("start_raid_combat_integer_guards_still_spawns_that_many", func():
		GameState.reset()
		var vein := _faction_vein_of_level(2, "physics", "guarded")
		vein["guards"] = FactionSim.stockpile_counts(1 + (3))
		GameState.state["world"]["sites"] = [Fixtures.site_with_vein("s1", vein)]
		Events.apply_effects([{ "op": "start_raid_combat", "site_id": "s1", "guards": 2 }])
		assert_eq(GameState.state["combat"]["enemies"].size(), 2, "a literal count ignores the vein's guards")
	)

	run_case("vein_raid_event_uses_the_vein_guards_form", func():
		var fights: Array = []
		for card in GameData.EVENTS["vein_raid"]["cards"]:
			for choice in card.get("choices", []):
				for outcome in [choice, choice.get("fail", {}), choice.get("success", {})]:
					for op in outcome.get("effects", []):
						if op["op"] == "start_raid_combat":
							fights.append(Events.fight_setup(op, GameData.EVENTS["vein_raid"].get("fightPresets", {})))
		assert_true(fights.size() >= 7, "loud, just-go-in fail, and each route's fail / incapacitate success")
		assert_true(fights.all(func(op): return op["guards"] == Events.RAID_GUARDS_FROM_VEIN), "vein_raid sizes its squad to the vein's guards")
	)

	run_case("claim_raid_vein_op_transfers_ownership", func():
		GameState.reset()
		GameState.state["world"]["sites"] = [Fixtures.site_with_vein("s1", _faction_vein_of_level(1, "time"))]
		Events.apply_effects([{ "op": "claim_raid_vein", "site_id": "s1" }])
		assert_eq(GameState.state["player"]["veins"].size(), 1, "the vein should transfer to the player")
		assert_eq(GameState.state["world"]["sites"][0]["factionVein"], null, "the site should no longer be faction-owned")
	)

	run_case("loot_raid_vein_op_grants_ore_without_transferring_ownership", func():
		GameState.reset()
		var vein := _faction_vein_of_level(1, "life")
		GameState.state["world"]["sites"] = [Fixtures.site_with_vein("s1", vein)]
		var ore_before: int = GameState.state["player"]["orichalchum"].get("life", 0)
		Events.apply_effects([{ "op": "loot_raid_vein", "site_id": "s1", "caught": true }])
		assert_true(GameState.state["player"]["orichalchum"]["life"] > ore_before, "loot should grant ore")
		assert_eq(GameState.state["player"]["veins"].size(), 0, "ownership should not transfer")
		assert_true(GameState.state["world"]["sites"][0]["factionVein"] != null, "the site should still be faction-owned")
	)

	run_case("start_home_raid_combat_op_launches_home_raid_combat", func():
		GameState.reset()
		Events.start_event("prologue_home_raid_intro")
		for i in range(GameData.EVENTS["prologue_home_raid_intro"]["cards"].size()):
			Events.advance()
		assert_true(CombatPrep.commit()["ok"])
		assert_eq(GameState.state["event"], null, "event should clear")
		assert_true(GameState.state["combat"]["active"], "start_home_raid_combat should launch combat")
		assert_eq(GameState.state["combat"]["context"], Combat.CONTEXT_HOME_RAID)
	)

	run_case("home_raid_debrief_loss_unlocks_hq_and_fires_workbench_notification", func():
		GameState.reset()
		Events.start_event("prologue_home_raid_debrief_loss")
		for i in range(GameData.EVENTS["prologue_home_raid_debrief_loss"]["cards"].size()):
			Events.advance()
		assert_true(GameState.state["flags"]["homeUnlocked"], "debrief_loss: homeUnlocked")
		assert_true(Fixtures.has_notification("HQ's workbench is open now."), "debrief_loss: HQ nudge notification")
	)

	run_case("rewind_restores_full_state_without_corruption", func():
		GameState.reset()
		GameState.state["player"]["inventory"]["rewind"] = { "1": 1 }
		Events.start_event("prologue_cold_open")
		var snapshot_before: Dictionary = GameState.deep_copy(GameState.state)
		Events.advance()
		assert_eq(Events.current_card_key(), "c2", "sanity: advanced to card 1")

		var result := Events.rewind()
		assert_true(result["ok"], "rewind should succeed with a rewind consumable in hand")
		assert_eq(Events.current_card_key(), "c1", "cardIndex restored to 0")
		assert_eq(Crafting.inventory_qty("rewind"), 0, "the rewind consumable should be spent")

		var expected: Dictionary = GameState.deep_copy(snapshot_before)
		# Crafting.inventory_remove() erases a bucket once it empties out.
		expected["player"]["inventory"]["rewind"] = {}
		expected.erase("notifications")  # rewind pushes its own "time unspools" notification
		var actual: Dictionary = GameState.deep_copy(GameState.state)
		actual.erase("notifications")
		assert_eq(actual, expected, "the entire state tree (minus notifications, minus the spent charge) should exactly match the pre-advance snapshot")
	)

	run_case("rewind_pops_one_frame_at_a_time", func():
		GameState.reset()
		GameState.state["player"]["inventory"]["rewind"] = { "1": 2 }
		Events.start_event("prologue_cold_open")
		Events.advance()  # -> card 1
		Events.advance()  # -> card 2
		assert_eq(Events.current_card_key(), "c13")

		Events.rewind()
		assert_eq(Events.current_card_key(), "c2", "one rewind steps back exactly one card")

		Events.rewind()
		assert_eq(Events.current_card_key(), "c1", "a second rewind steps back another card")
	)

	run_case("rewind_blocked_with_no_snapshots_or_no_resource", func():
		GameState.reset()
		Events.start_event("prologue_cold_open")
		var no_snapshots := Events.rewind()
		assert_true(not no_snapshots["ok"], "no snapshots yet -> nothing to rewind")

		Events.advance()
		var no_resource := Events.rewind()
		assert_true(not no_resource["ok"], "a snapshot exists but no rewind consumable/device -> blocked")
	)

	run_case("full_tutorial_playthrough_lands_every_r311_change", func():
		GameState.reset()

		# 1. Cold open chains into the pub (first option at every choice; a hub's exit when it has one)
		Events.start_event("prologue_cold_open")
		for step in range(100):
			if GameState.state["combat"]["active"]:
				_finish_scripted_fight()
			elif GameState.state["event"] == null:
				break
			elif Events.is_awaiting_choice():
				Events.choose(maxi(Events.hub_exit_index(), 0))
			else:
				Events.advance()
		assert_true(GameState.state["flags"]["rentGoal"], "prologue_cold_open: rent goal row on")
		assert_true(GameState.state["flags"]["metArchie"], "pub: metArchie")
		assert_eq(GameState.state["flags"]["tutorialStage"], "buyer_event", "pub: stage")
		assert_eq(GameState.state["currentScreen"], "phone", "pub: -> phone home")

		# 2. Buyer event
		var cash_before: int = GameState.state["player"]["cash"]
		Events.start_event("prologue_buyer")
		for step in range(100):
			if GameState.state["event"] == null:
				break
			if Events.is_awaiting_choice():
				Events.choose(0)
			Events.advance()
		assert_eq(GameState.state["player"]["cash"], cash_before + 40, "buyer: cash +40")
		assert_true(GameState.state["flags"]["buyerEventSeen"], "buyer: buyerEventSeen")
		assert_eq(GameState.state["flags"]["tutorialStage"], "sms_archie", "buyer: stage")
		# 83-contacts-archie-james-sms-port: ARCHIE_SMS_1's content now lands
		# in the generic message thread, ending in a pendingMessages entry
		# that starts prologue_james_meeting on Continue.
		var archie_thread_after_buyer: Array = GameState.state["messages"]["archie"]
		assert_eq(archie_thread_after_buyer.size(), 2, "buyer: ARCHIE_SMS_1 lines pushed (1 push_message + the pending entry's own text)")
		assert_eq(Messages.pending_for("archie").size(), 1, "buyer: one pending entry queued")
		assert_eq(Messages.pending_for("archie")[0]["kind"], "prologue_james_meeting", "buyer: pending entry starts prologue_james_meeting")

		# 3. James meeting (SMS thread 1 has no state effects of its own)
		# First option at every choice: tell James about the jar (+5), bench lesson (1 pearl).
		var james_relation_before_meeting: int = GameState.state["contacts"]["james"]["relation"]
		Events.start_event("prologue_james_meeting")
		for step in range(100):
			if GameState.state["event"] == null:
				break
			if Events.is_awaiting_choice():
				Events.choose(0)
				if LessonSession.is_open():
					Lab.add_ore("timePearl", "time")
					Lab.perform_step("compression", 70.0)
					Lab.perform_step("heat", 25.0)
					Lab.finish_run()
					LessonSession.resume()
			Events.advance()
		var pearls: int = Crafting.inventory_qty("timePearl")
		assert_true(pearls >= 1, "prologue_james_meeting: the guided first craft yields a timePearl (the Lab bonus roll may add one)")
		assert_true(GameState.state["flags"]["metJames"], "prologue_james_meeting: metJames")
		assert_true(Lab.is_known("timePearl"), "prologue_james_meeting: grants timePearl")
		assert_true(GameState.state["flags"]["craftingUnlocked"], "prologue_james_meeting: knowing timePearl completes the crafting checkpoint")
		assert_true(GameState.state["contacts"]["james"]["unlocked"], "prologue_james_meeting: james unlocked")
		assert_eq(GameState.state["contacts"]["james"]["relation"], james_relation_before_meeting + 15, "prologue_james_meeting: james relation +5 (told) +10 (on_complete)")
		assert_eq(GameState.state["currentScreen"], "phone", "prologue_james_meeting: -> phone home, no longer hq")
		assert_true(not Fixtures.has_notification("Crafting unlocked. Try the workbench in HQ."), "prologue_james_meeting: no longer fires the HQ notification")
		var gym_pending := Messages.pending_for("archie")
		assert_true(gym_pending.size() > 0 and gym_pending.back()["kind"] == "prologue_gym", "prologue_james_meeting: queues the gym pending entry")

		# 4. Gym
		Events.start_event("prologue_gym")
		for i in range(30):
			if GameState.state["combat"]["active"]:
				_finish_scripted_fight()
			elif GameState.state["event"] == null:
				break
			elif Events.is_awaiting_choice():
				Events.choose(0)
			else:
				Events.advance()
		assert_true(GameState.state["flags"]["gymUnlocked"], "gym: gymUnlocked")
		assert_eq(Messages.pending_for("archie").back()["kind"], "prologue_archie_sells_pearls", "gym: queues prologue_archie_sells_pearls")

		# 5. Archie sells your pearls
		var ore_before: int = GameState.state["player"]["orichalchum"].get("time", 0)
		var archie_relation_before: int = GameState.state["contacts"]["archie"]["relation"]
		var sale_cash_before: int = GameState.state["player"]["cash"]
		Events.start_event("prologue_archie_sells_pearls")
		for i in range(GameData.EVENTS["prologue_archie_sells_pearls"]["cards"].size()):
			Events.advance()
		assert_eq(GameState.state["player"]["cash"], sale_cash_before + 120, "prologue_archie_sells_pearls: cash up")
		assert_true(Loadout.find_slot("timePearl") >= 0, "prologue_archie_sells_pearls: kept pearls in loadout")
		assert_true(GameState.state["flags"]["archieSoldPearls"], "prologue_archie_sells_pearls: seen")
		assert_true(GameState.state["flags"]["canSellConsumables"], "prologue_archie_sells_pearls: canSellConsumables")
		assert_eq(GameState.state["contacts"]["archie"]["relation"], archie_relation_before + 5, "prologue_archie_sells_pearls: archie relation +5")
		assert_eq(GameState.state["player"]["orichalchum"]["time"], ore_before + 20, "prologue_archie_sells_pearls: +20 time ore")
		assert_true(GameState.state["flags"]["homeRaidEventPending"], "prologue_archie_sells_pearls: homeRaidEventPending")

		# 6. Home raid chain (R§3.8) — home.gd's _ready() fires this on next
		# visit; drive it the same way here since this test has no screen tree.
		assert_true(GameState.state["flags"]["homeRaidEventPending"] and not GameState.state["flags"]["homeRaidEventSeen"])
		Events.start_event("prologue_home_raid_intro")
		for i in range(GameData.EVENTS["prologue_home_raid_intro"]["cards"].size()):
			Events.advance()
		assert_true(CombatPrep.commit()["ok"])
		assert_true(GameState.state["combat"]["active"], "prologue_home_raid_intro: combat started")
		assert_eq(GameState.state["combat"]["context"], Combat.CONTEXT_HOME_RAID)

		# Force a deterministic win.
		var you: Dictionary = GameState.state["combat"]["combatants"][CombatRounds.PLAYER_INDEX]
		you["attackMin"] = 999
		you["attackMax"] = 999
		# The prologue raid needs its pearl thrown before it can be won.
		assert_true(Combat.choose_item(Loadout.find_slot("timePearl"))["ok"], "prologue_home_raid_intro: pearl thrown")
		# Strikes until it lands, whatever the rolled enemy plans guard or dodge.
		for i in range(10):
			if GameState.state["combat"]["outcome"] != null:
				break
			Combat.choose_move("strike", 1)
		assert_eq(GameState.state["combat"]["outcome"], "win", "sanity: forced win")

		var veins_before: int = GameState.state["player"]["veins"].size()
		Combat.exit_combat()
		assert_eq(GameState.state["event"]["eventId"], "prologue_home_raid_debrief_win", "win should chain into the win debrief")

		for i in range(GameData.EVENTS["prologue_home_raid_debrief_win"]["cards"].size()):
			Events.advance()
		assert_true(GameState.state["flags"]["homeRaidEventSeen"], "debrief: homeRaidEventSeen")
		assert_true(GameState.state["flags"]["homeRaidWon"], "debrief: homeRaidWon")
		assert_true(GameState.state["flags"]["archiePartnerSeen"], "debrief: archiePartnerSeen")
		assert_true(GameState.state["flags"]["homeUnlocked"], "debrief: homeUnlocked")
		assert_true(GameState.state["flags"]["securityContactUnlocked"], "debrief: securityContactUnlocked")
		assert_eq(GameState.state["flags"]["depositGoalTier"], "studio", "debrief: sets the deposit goal")
		assert_true(not Home.deposit_goal().is_empty(), "debrief: deposit goal row live")
		assert_eq(GameState.state["player"]["veins"].size(), veins_before + 1, "debrief: grants a vein")
		var granted: Dictionary = GameState.state["player"]["veins"][veins_before]
		assert_eq(granted["oreType"], "time", "granted vein: time-type")
		assert_eq(granted["growth"], GameData.VEIN_GROWTH["seedGrowth"], "granted vein: seedGrowth")
		assert_eq(granted["district"], "whitechapel", "granted vein: whitechapel")
		assert_eq(GameState.state["currentScreen"], "phone", "debrief: -> phone home")
		assert_true(Fixtures.has_notification("HQ's workbench is open now."), "debrief: HQ nudge notification")

		# D7: the granted vein comes with a matching claimed site.
		assert_eq(GameState.state["world"]["sites"].size(), 1, "debrief: creates exactly one site")
		var granted_site: Dictionary = GameState.state["world"]["sites"][0]
		assert_eq(granted_site["district"], "whitechapel", "granted site: whitechapel")
		assert_eq(granted_site["tier"], "fair", "granted site: fair tier")
		assert_eq(granted_site["bonuses"], [], "granted site: no bonuses")
		assert_true(granted_site["claimed"], "granted site: claimed")
		assert_eq(granted_site["factionVein"], null, "granted site: not faction-claimed")
		assert_eq(granted["siteId"], granted_site["id"], "granted vein: siteId links back to the granted site")

		# 5b. Cultivating tutorial (D6) — real play starts this by tapping its
		# Network-map contact pin (M1.5 T13, systems/map_pins.gd); drive it
		# directly here since this test has no screen tree.
		assert_true(GameState.state["flags"]["archiePartnerSeen"] and not GameState.state["flags"]["cultivationTutorialSeen"])
		var archie_relation_before_cultivation: int = GameState.state["contacts"]["archie"]["relation"]
		var growth_before: int = granted["growth"]
		var skill: int = GameState.state["player"]["cultivatingSkill"]
		var min_gain: int = Cultivating.cultivate_min_gain(skill)
		var max_gain: int = Cultivating.cultivate_max_gain(skill)
		Events.start_event("prologue_archie_cultivation")
		for i in range(GameData.EVENTS["prologue_archie_cultivation"]["cards"].size()):
			Events.advance()
		assert_true(GameState.state["flags"]["cultivationTutorialSeen"], "prologue_archie_cultivation: cultivationTutorialSeen")
		assert_eq(GameState.state["contacts"]["archie"]["relation"], archie_relation_before_cultivation + 2, "prologue_archie_cultivation: archie relation +2")
		# cultivation-refining ticket 03: cultivate_gain is a random uniform roll,
		# so this checks the skill-dependent range rather than an exact value.
		assert_true(granted["growth"] >= growth_before + min_gain and granted["growth"] <= growth_before + max_gain, "prologue_archie_cultivation: tutorial_cultivate added a cultivate_gain-range growth")
		assert_eq(GameState.state["currentScreen"], "map", "prologue_archie_cultivation: -> map")

		# 6. Post-tutorial motion events
		Events.start_event("archie_motion")
		for i in range(GameData.EVENTS["archie_motion"]["cards"].size()):
			Events.advance()
		assert_true(GameState.state["flags"]["archieMotionEventSeen"], "archie_motion: seen")
		# 83-contacts-archie-james-sms-port: the "visit James" trigger now
		# arrives as a pendingMessages entry on James's own thread.
		# james_experiment (with its bench lesson) plays in test_james_experiment.gd.
		var james_pending := Messages.pending_for("james")
		assert_true(james_pending.size() > 0 and james_pending.back()["kind"] == "james_experiment", "archie_motion: queues the james_experiment pending entry")
	)

	run_case("start_event_with_an_unknown_id_opens_nothing", func():
		GameState.reset()
		var screen_before = GameState.state["currentScreen"]
		Events.start_event("no_such_event")
		assert_eq(GameState.state["event"], null, "no state.event for an id with no definition")
		assert_eq(GameState.state["currentScreen"], screen_before, "no navigation to a blank event screen")
	)


	run_case("at_advance_moves_the_clock_forward_running_skipped_staff_blocks", func():
		GameState.reset()
		Rng.set_seed(99)
		GameState.state["flags"]["bizA1JamesJoined"] = true  # LodedInnit posts once per staff block step
		var original_events := _install_timed_event("evening", true)
		Events.start_event("test_timed_event")
		var world: Dictionary = GameState.state["world"]
		GameData.EVENTS = original_events
		assert_eq(world["timeBlock"], 2, "moved to evening")
		assert_eq(world["timeBlocksDone"], [0, 1], "skipped blocks counted as done")
		assert_eq(world["day"], 1, "same day")
		assert_eq(GameState.state["hiring"]["feed"].size(), 2, "one staff block step per skipped block")
	)

	run_case("at_advance_never_moves_backwards", func():
		GameState.reset()
		GameState.state["world"]["timeBlock"] = 2
		GameState.state["world"]["timeBlocksDone"] = [0, 1]
		var original_events := _install_timed_event("morning", true)
		Events.start_event("test_timed_event")
		GameData.EVENTS = original_events
		assert_eq(GameState.state["world"]["timeBlock"], 2, "a passed block runs in the current one")
		assert_eq(GameState.state["world"]["day"], 1)
		assert_eq(GameState.state["event"]["eventId"], "test_timed_event", "the event still runs")
	)

	run_case("at_night_never_moves_the_clock", func():
		GameState.reset()
		var original_events := _install_timed_event("night", true)
		Events.start_event("test_timed_event")
		GameData.EVENTS = original_events
		assert_eq(GameState.state["world"]["timeBlock"], 0)
		assert_eq(GameState.state["world"]["timeBlocksDone"], [])
		assert_eq(GameState.state["world"]["day"], 1)
	)

	run_case("at_without_advance_leaves_the_clock", func():
		GameState.reset()
		var original_events := _install_timed_event("evening", false)
		Events.start_event("test_timed_event")
		GameData.EVENTS = original_events
		assert_eq(GameState.state["world"]["timeBlock"], 0)
	)

	run_case("new_game_intro_runs_in_the_evening_of_tuesday_day_one", func():
		GameState.reset()
		Events.start_event("prologue_cold_open")
		assert_eq(GameState.state["world"]["day"], 1)
		assert_eq(GameState.state["world"]["timeBlock"], 2, "intro runs in Evening")
		assert_eq(Calendar.format_day(1).substr(0, 3), "TUE")
	)

	# ── alert level (R§3.9a "Alert") ──

	run_case("alert_op_raises_and_lowers_within_the_tier_range", func():
		GameState.reset()
		var original_events := _install_alert_event()
		Events.start_event("test_alert_event")
		assert_eq(Events.alert_level(), 0, "starts Unseen")
		Events.apply_effects([{ "op": "alert", "add": 5 }])
		assert_eq(Events.alert_level(), 2, "raise clamps to Alarm")
		Events.apply_effects([{ "op": "alert", "atLeast": 1 }])
		assert_eq(Events.alert_level(), 2, "atLeast never lowers")
		Events.apply_effects([{ "op": "alert", "add": -9 }])
		assert_eq(Events.alert_level(), 0, "lower clamps to Unseen")
		Events.apply_effects([{ "op": "alert", "atLeast": 1 }])
		assert_eq(Events.alert_level(), 1, "atLeast raises to that tier")
		GameData.EVENTS = original_events
		GameState.state["event"] = null
	)

	run_case("alert_condition_gates_options_and_names_the_unmet_tier", func():
		GameState.reset()
		var original_events := _install_alert_event()
		Events.start_event("test_alert_event")
		Events.advance()
		Events.choose(2)
		Events.advance()
		var unmet: Dictionary = GameData.EVENT_CHECKS["unmet"]
		assert_eq(Events.option_gate(0)["display"], "show", "Unseen-only option shows at Unseen")
		assert_eq(Events.option_gate(1)["display"], "disable", "Suspicious option greyed at Unseen")
		assert_eq(Events.unmet_requirement_lines(1), [unmet["alertAtLeast"] % "Suspicious"])
		GameState.state["event"]["alert"] = 2
		assert_eq(Events.option_gate(0)["display"], "disable", "Unseen-only option greyed at Alarm")
		assert_eq(Events.unmet_requirement_lines(0), [unmet["alertAtMost"] % "Unseen"])
		assert_eq(Events.option_gate(1)["display"], "show")
		GameData.EVENTS = original_events
		GameState.state["event"] = null
	)

	run_case("alert_mod_shows_in_the_odds_breakdown_with_its_tier_name", func():
		GameState.reset()
		var original_events := _install_alert_event()
		Events.start_event("test_alert_event")
		Events.advance()
		Events.choose(2)
		Events.advance()
		assert_eq(Events.check_odds(2)["mods"], [], "no alert mod at Unseen")
		GameState.state["event"]["alert"] = 1
		var odds := Events.check_odds(2)
		assert_eq(odds["mods"], [{ "label": GameData.EVENT_CHECKS["alert"]["modFormat"] % "Suspicious", "delta": -0.10 }])
		assert_almost_eq(odds["probability"], 0.40, 0.0001)
		GameState.state["event"]["alert"] = 2
		assert_almost_eq(Events.check_odds(2)["probability"], 0.25, 0.0001)
		GameData.EVENTS = original_events
		GameState.state["event"] = null
	)

	run_case("alert_clears_at_event_end_and_does_not_leak", func():
		GameState.reset()
		var original_events := _install_alert_event()
		Events.start_event("test_alert_event")
		Events.advance()
		Events.choose(1)
		assert_eq(Events.alert_level(), 2)
		Events.advance()
		Events.choose(3)
		Events.advance()
		assert_eq(GameState.state["event"], null, "event ended")
		assert_eq(Events.alert_level(), 0, "no event, no alert")
		Events.start_event("test_alert_event")
		assert_eq(Events.alert_level(), 0, "the next run starts Unseen")
		GameData.EVENTS = original_events
		GameState.state["event"] = null
	)

	run_case("rewind_restores_the_earlier_alert_level", func():
		GameState.reset()
		var original_events := _install_alert_event()
		GameState.state["player"]["inventory"]["rewind"] = { "1": 1 }
		Events.start_event("test_alert_event")
		Events.advance()
		Events.choose(0)
		assert_eq(Events.alert_level(), 1)
		assert_true(Events.rewind()["ok"])
		assert_eq(Events.alert_level(), 0, "Rewind's snapshot holds the earlier level")
		GameData.EVENTS = original_events
		GameState.state["event"] = null
	)

	# ── cover roll on alert (R§3.9a "Alert") ──

	run_case("cover_success_leaves_alert_and_adds_the_cover_line", func():
		GameState.reset()
		var original_events := _install_alert_event()
		_set_kick_cover({ "base": 1.0, "min": 0.0, "max": 1.0, "text": "A car backfires." })
		Events.start_event("test_alert_event")
		Events.advance()
		Events.choose(0)
		assert_eq(Events.alert_level(), 0, "covered: no rise")
		assert_eq(GameState.state["event"]["choiceResults"]["1"]["text"], "Bang.\n\nA car backfires.")
		GameData.EVENTS = original_events
		GameState.state["event"] = null
	)

	run_case("cover_failure_raises_alert_without_the_cover_line", func():
		GameState.reset()
		var original_events := _install_alert_event()
		_set_kick_cover({ "base": 0.0, "min": 0.0, "max": 0.0, "text": "A car backfires." })
		Events.start_event("test_alert_event")
		Events.advance()
		Events.choose(0)
		assert_eq(Events.alert_level(), 1, "uncovered: rises")
		assert_eq(GameState.state["event"]["choiceResults"]["1"]["text"], "Bang.")
		GameData.EVENTS = original_events
		GameState.state["event"] = null
	)

	run_case("no_cover_raises_unconditionally", func():
		GameState.reset()
		var original_events := _install_alert_event()
		Events.start_event("test_alert_event")
		Events.advance()
		Events.choose(0)
		assert_eq(Events.alert_level(), 1)
		assert_true(not GameState.state["event"].has("covers"), "no cover rolled")
		GameData.EVENTS = original_events
		GameState.state["event"] = null
	)

	run_case("be_a_lady_raises_cover_odds", func():
		for lady in [false, true]:
			GameState.reset()
			var original_events := _install_alert_event()
			Events.start_event("test_alert_event")
			Events.advance()
			var roll := Events.cover_roll()
			_set_kick_cover({ "base": roll - 0.01, "min": 0.0, "max": 1.0, "text": "Covered." })
			if lady:
				GameState.state["player"]["activeEffects"] = [{ "item": ActiveEffects.LADY, "level": 2, "expiresAtBlock": 99999 }]
			Events.choose(0)
			assert_eq(Events.alert_level(), 0 if lady else 1, "Lady %s" % str(lady))
			GameData.EVENTS = original_events
			GameState.state["event"] = null
	)

	run_case("profile_alert_cover_rolls_per_use_and_shows_a_line", func():
		var alert: Dictionary = GameData.RECIPES["blast"]["eventProfile"]["alert"]
		var original_cover: Variant = alert["cover"]
		var lines: Dictionary = GameData.EVENT_CHECKS["profileCover"]
		for lady in [false, true]:
			GameState.reset()
			Crafting.inventory_add("blast", 1, 1)
			var original_events := _install_no_roll_item_event()
			Events.start_event("test_no_roll_item")
			Events.advance()
			var roll := Events.cover_roll()
			alert["cover"] = { "base": roll - 0.01, "min": 0.0, "max": 1.0 }
			if lady:
				GameState.state["player"]["activeEffects"] = [{ "item": ActiveEffects.LADY, "level": 2, "expiresAtBlock": 99999 }]
			Events.choose(0)
			var text: String = GameState.state["event"]["choiceResults"]["1"]["text"]
			assert_eq(Events.alert_level(), 0 if lady else 1, "Lady %s" % str(lady))
			assert_true(text.ends_with(lines["covered" if lady else "uncovered"]), "line shown, Lady %s" % str(lady))
			assert_eq(GameState.state["event"]["covers"]["1"], 1, "one roll")
			GameData.EVENTS = original_events
			GameState.state["event"] = null
		# Option overrides replace the generic lines.
		GameState.reset()
		Crafting.inventory_add("blast", 1, 1)
		var original := _install_no_roll_item_event()
		GameData.EVENTS["test_no_roll_item"]["cards"][1]["choices"][0]["uncoveredText"] = "Custom loud."
		alert["cover"] = { "base": 0.0, "min": 0.0, "max": 0.0 }
		Events.start_event("test_no_roll_item")
		Events.advance()
		Events.choose(0)
		assert_true(str(GameState.state["event"]["choiceResults"]["1"]["text"]).ends_with("Custom loud."))
		alert["cover"] = original_cover
		GameData.EVENTS = original
		GameState.state["event"] = null
	)

	run_case("an_authored_observation_mod_applies_to_cover", func():
		for read in [false, true]:
			GameState.reset()
			var original_events := _install_alert_event()
			Events.start_event("test_alert_event")
			Events.advance()
			var roll := Events.cover_roll()
			var mod := { "observed": { "event": "test_alert_event", "id": "yard", "ore": "fate", "atLeast": 1 }, "add": 0.5, "label": "Fate read" }
			_set_kick_cover({ "base": roll - 0.01, "mods": [mod], "min": 0.0, "max": 1.0, "text": "Covered." })
			if read:
				GameState.state["observationMemory"] = { "test_alert_event": { "yard": { "fate": 1 } } }
			Events.choose(0)
			assert_eq(Events.alert_level(), 0 if read else 1, "read %s" % str(read))
			GameData.EVENTS = original_events
			GameState.state["event"] = null
	)

	run_case("a_next_check_bonus_neither_counts_toward_nor_is_spent_by_cover", func():
		GameState.reset()
		var original_events := _install_alert_event()
		Events.start_event("test_alert_event")
		Events.advance()
		var roll := Events.cover_roll()
		_set_kick_cover({ "base": roll - 0.01, "min": 0.0, "max": 1.0, "text": "Covered." })
		GameState.state["event"]["lasting"] = [{ "item": "timePearl", "next": true, "add": 0.5, "label": "Pearl" }]
		Events.choose(0)
		assert_eq(Events.alert_level(), 1, "the bonus doesn't cover")
		assert_eq(GameState.state["event"]["lasting"].size(), 1, "still waiting for the next check")
		GameData.EVENTS = original_events
		GameState.state["event"] = null
	)

	run_case("rewind_replays_the_same_cover_roll", func():
		GameState.reset()
		var original_events := _install_alert_event()
		GameState.state["player"]["inventory"]["rewind"] = { "1": 1 }
		Events.start_event("test_alert_event")
		Events.advance()
		var roll := Events.cover_roll()
		_set_kick_cover({ "base": roll + 0.01, "min": 0.0, "max": 1.0, "text": "Covered." })
		Events.choose(0)
		assert_eq(Events.alert_level(), 0)
		assert_true(Events.rewind()["ok"])
		assert_almost_eq(Events.cover_roll(), roll, 0.000001, "same roll after Rewind")
		Events.choose(0)
		assert_eq(Events.alert_level(), 0, "covered again")
		GameData.EVENTS = original_events
		GameState.state["event"] = null
	)

	run_case("start_alert_from_context_applies_from_the_first_card", func():
		GameState.reset()
		var original_events := _install_alert_event()
		Events.start_event("test_alert_event", { "startAlert": 1 })
		assert_eq(Events.alert_level(), 1, "Suspicious on card 0")
		Events.start_event("test_alert_event", { "startAlert": 9 })
		assert_eq(Events.alert_level(), 2, "start clamps to the tier range")
		GameData.EVENTS = original_events
		GameState.state["event"] = null
	)

	run_case("loot_relation_hit_derives_from_alert", func():
		for case in [[0, 0], [1, Raiding.LOOT_RELATION_HIT], [2, Raiding.LOOT_RELATION_HIT]]:
			GameState.reset()
			var original_events := _install_alert_event()
			GameState.state["world"]["sites"] = [Fixtures.site_with_vein("s1", _faction_vein_of_level(1, "life"))]
			var before: int = int(GameState.state["factions"]["collective"]["relation"])
			Events.start_event("test_alert_event", { "site_id": "s1", "startAlert": case[0] })
			Events.apply_effects([{ "op": "loot_raid_vein" }])
			assert_eq(int(GameState.state["factions"]["collective"]["relation"]) - before, case[1], "alert %d -> relation %d" % case)
			GameData.EVENTS = original_events
			GameState.state["event"] = null
	)


	run_case("loot_and_claim_work_in_non_raid_event_with_site_context", func():
		GameState.reset()
		GameState.state["world"]["sites"] = [Fixtures.site_with_vein("s1", _faction_vein_of_level(1, "life"))]
		var original_events := _install_check_event(0.5)
		Events.start_event("test_check_event", { "site_id": "s1" })
		Events.apply_effects([{ "op": "loot_raid_vein", "depth": 5, "caught": false }])
		assert_true(GameState.state["player"]["orichalchum"].get("life", 0) > 0, "loot pays via context site")
		Events.apply_effects([{ "op": "claim_raid_vein" }])
		assert_eq(GameState.state["player"]["veins"].size(), 1, "claim goes to the player")
		GameData.EVENTS = original_events
		GameState.state["event"] = null
	)

# A hub whose options come from context["agenda"], with one authored exit.
func _install_context_hub() -> Dictionary:
	var original_events: Dictionary = GameData.EVENTS
	GameData.EVENTS = GameData.EVENTS.duplicate()
	GameData.EVENTS["test_context_hub"] = {
		"id": "test_context_hub",
		"cards": [
			{ "type": "narration", "label": null, "speaker": null, "text": "Before." },
			{
				"type": "choice", "key": "agenda", "label": null, "speaker": null, "text": "Pick one",
				"choicesFromContext": "agenda",
				"choices": [{ "id": "skip", "label": "Skip", "exit": true, "effects": [], "result_text": "" }],
			},
			{ "type": "narration", "label": null, "speaker": null, "text": "After." },
		],
		"on_complete": [],
	}
	return original_events


func _card_index(event_id: String, card_key: String) -> int:
	var cards: Array = GameData.EVENTS[event_id]["cards"]
	for i in range(cards.size()):
		if cards[i].get("key") == card_key:
			return i
	return -1
