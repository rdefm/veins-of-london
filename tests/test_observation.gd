extends "res://tests/test_base.gd"

const Fixtures := preload("res://tests/support/fixtures.gd")

const ALWAYS := { "min": 1.0, "max": 1.0 }
const NEVER := { "min": 0.0, "max": 0.0 }


func _tier(text: String, rule: Dictionary, base: float = 0.5, effects: Array = []) -> Dictionary:
	var tier := { "base": base, "text": text, "effects": effects }
	tier.merge(rule)
	return tier


func _install(observations: Dictionary, cards: Array) -> void:
	GameData.EVENTS["obs_test"] = { "id": "obs_test", "cards": cards, "observations": observations, "on_complete": [] }
	Events.start_event("obs_test")


func _card(extra: Dictionary = {}) -> Dictionary:
	var card := { "type": "text", "label": null, "speaker": null, "text": "t" }
	card.merge(extra)
	return card


func _choice_card(choices: Array) -> Dictionary:
	return { "type": "choice", "label": null, "speaker": null, "text": "t", "key": "k", "choices": choices }


func _rows_by_ore(rows: Array) -> Dictionary:
	var out := {}
	for row in rows:
		out[row["ore"]] = row
	return out


# A warded faction vein with two posted guards.
func _defended_vein() -> Dictionary:
	return { "id": "fv_t", "factionId": "guild", "oreType": "physics", "growth": 90, "security": "warded", "alarmUpgrades": [], "location": "x", "claimedOnDay": 0, "district": "shoreditch", "siteId": "s1", "hospitability": { "tier": "fair", "bonuses": [] }, "rampantDays": 0, "guards": [2, 0, 0] }


# The raid events' two-tier shape: best base 0.25, lower base 0.55.
func _raid_obs() -> Dictionary:
	return { "blocks": { "physics": { "tiers": [{ "base": 0.25, "text": "best" }, { "base": 0.55, "text": "lower" }], "miss": "m" } } }


func _cleanup() -> void:
	GameData.EVENTS.erase("obs_test")
	GameState.state["event"] = null


func run() -> void:
	run_case("every_observation_mod_source_has_an_explanation", func():
		var keys: Array = ["intel", "disinformation"]
		var pattern := RegEx.create_from_string("_add_(?:mod|factor)\\(out, \"(\\w+)\"")
		for path in ["res://systems/observation.gd", "res://systems/raiding.gd"]:
			for found in pattern.search_all(FileAccess.get_file_as_string(path)):
				keys.append(found.get_string(1))
		assert_true(keys.size() >= 13, "sources found")
		for key in keys:
			assert_true(Observation.mod_explanation({ "key": key }) != "", "modExplain.%s" % key)
	)

	run_case("observation_in_effect_inherits_and_null_clears", func():
		GameState.reset()
		_install({ "o": { "blocks": { "time": { "tiers": [_tier("a", ALWAYS)], "miss": "m" } } } },
			[_card({ "observe": "o" }), _card(), _card({ "observe": null }), _card()])
		assert_eq(Observation.in_effect(), "o", "card 0 names it")
		assert_true(Observation.is_unread(), "unread before the read")
		Events.advance()
		assert_eq(Observation.in_effect(), "o", "card 1 inherits")
		Events.advance()
		assert_eq(Observation.in_effect(), "", "null clears")
		assert_true(not Observation.is_unread(), "nothing to read once cleared")
		Events.advance()
		assert_eq(Observation.in_effect(), "", "stays cleared")
		assert_eq(Observation.read(), [], "read with nothing in effect is empty")
		_cleanup()
	)

	run_case("observation_rolls_each_ore_with_nested_tiers_and_miss_text", func():
		GameState.reset()
		_install({ "o": { "blocks": {
			"physics": { "tiers": [_tier("sharp", NEVER), _tier("rough", ALWAYS)], "miss": "pm" },
			"life": { "tiers": [_tier("sharp", ALWAYS), _tier("rough", ALWAYS)], "miss": "lm" },
			"time": { "tiers": [_tier("only", NEVER)], "miss": "nothing there" },
		} } }, [_card({ "observe": "o" })])
		var rows := Observation.read()
		assert_eq(rows.size(), 3, "one row per listed ore")
		assert_eq(rows.map(func(r): return r["ore"]), ["physics", "life", "time"], "fixed ore order")
		var by := _rows_by_ore(rows)
		assert_eq([by["physics"]["level"], by["physics"]["text"], by["physics"]["hit"], by["physics"]["tiers"]], [1, "rough", true, 2], "worse tier lands alone")
		assert_eq([by["life"]["level"], by["life"]["text"]], [2, "sharp"], "best tier wins when both land")
		assert_eq([by["time"]["level"], by["time"]["text"], by["time"]["hit"]], [0, "nothing there", false], "miss returns miss text")
		assert_true(by["life"]["roll"] >= 1 and by["life"]["roll"] <= 100, "shown roll is d100")
		assert_true(not Observation.is_unread(), "read clears unread")
		_cleanup()
	)

	run_case("observation_sums_sense_and_own_mods_and_clamps_per_tier", func():
		GameState.reset()
		GameState.state["flags"]["keen"] = true
		GameState.state["player"]["senseSkill"] = 5
		_install({ "o": {
			"mods": [{ "flag": "keen", "add": 0.2, "label": "Keen eye" }],
			"blocks": { "life": { "tiers": [{ "base": 0.1, "text": "a", "max": 0.5 }, { "base": 0.3, "text": "b" }], "miss": "m" } },
		} }, [_card({ "observe": "o" })])
		var row: Dictionary = Observation.read()[0]
		var sense: float = float(GameData.OBSERVATION["sensePerLevel"]) * 4
		assert_eq(row["mods"].size(), 2, "Sense and the own mod are listed")
		assert_almost_eq(float(row["mods"][0]["delta"]) + float(row["mods"][1]["delta"]), sense + 0.2, 0.0001, "mods sum")
		assert_eq(row["bonus"], roundi((sense + 0.2) * 100.0), "bonus is the mods in points")
		assert_eq(row["roll"], row["natural"] + row["bonus"], "roll is d100 + bonus")
		assert_eq(row["needed"], 91 if row["level"] == 2 else 71, "needed is the landed (or easiest) tier's fixed threshold")
		_cleanup()
	)

	run_case("fate_lens_adds_a_labelled_mod_to_every_ore", func():
		GameState.reset()
		var dial: Dictionary = Dial.new_dial()
		dial["lenses"] = [{ "ore": "fate", "tier": 4 }]
		GameState.state["player"]["dial"] = dial
		var miss := { "tiers": [_tier("a", ALWAYS)], "miss": "m" }
		_install({ "o": { "blocks": { "time": miss, "fate": miss } } }, [_card({ "observe": "o" })])
		var rows := _rows_by_ore(Observation.read())
		var bonus: float = float(GameData.DIAL_LENS["fateAllRollsBonusByTier"][4])
		var attune: float = float(GameData.DIAL_ATTUNEMENT_BONUS_BY_TIER[4])
		for ore in ["time", "fate"]:
			var fate_mods: Array = rows[ore]["mods"].filter(func(m): return m["label"] == Lenses.fate_label())
			assert_eq(fate_mods.size(), 1, "%s: one Fate Lens line" % ore)
			assert_almost_eq(float(fate_mods[0]["delta"]), bonus, 0.0001, "%s: tier bonus" % ore)
		var attune_mods: Array = rows["fate"]["mods"].filter(func(m): return m["label"] == GameData.OBSERVATION["attunementLabel"])
		assert_almost_eq(float(attune_mods[0]["delta"]), attune, 0.0001, "fate ore also gets its attunement")
		assert_true(not rows["time"]["mods"].any(func(m): return m["label"] == GameData.OBSERVATION["attunementLabel"]), "time gets no attunement")
		_cleanup()
	)

	run_case("observation_replays_per_run_key_and_varies_by_day", func():
		GameState.reset()
		var obs := { "o": { "blocks": {} } }
		for ore in ["physics", "life", "emotion", "time", "fate"]:
			obs["o"]["blocks"][ore] = { "tiers": [_tier("a", {}, 0.5)], "miss": "m" }
		GameState.state["world"]["day"] = 3
		_install(obs, [_card({ "observe": "o" })])
		var first: Array = Observation.read().map(func(r): return r["roll"])
		GameState.state["event"] = null
		Events.start_event("obs_test")
		var again: Array = Observation.read().map(func(r): return r["roll"])
		assert_eq(again, first, "same run key replays")
		GameState.state["event"] = null
		GameState.state["world"]["day"] = 4
		Events.start_event("obs_test")
		var other: Array = Observation.read().map(func(r): return r["roll"])
		assert_true(other != first, "another day rolls fresh")
		_cleanup()
	)

	run_case("observation_reads_once_and_awards_sense_xp_for_blocks_and_tiers", func():
		GameState.reset()
		_install({ "o": { "blocks": {
			"life": { "tiers": [_tier("a", ALWAYS), _tier("b", ALWAYS)], "miss": "m" },
			"time": { "tiers": [_tier("a", NEVER)], "miss": "m" },
		} } }, [_card({ "observe": "o" })])
		var first := Observation.read()
		var expected: int = 2 * int(GameData.OBSERVATION["xpPerBlock"]) + 2 * int(GameData.OBSERVATION["xpPerTier"])
		assert_eq(GameState.state["player"]["senseXP"], expected, "XP per block rolled plus per tier landed")
		var second := Observation.read()
		assert_eq(second, first, "second read returns stored results")
		assert_eq(GameState.state["player"]["senseXP"], expected, "no XP on a re-read")
		_cleanup()
	)

	run_case("observation_tier_effects_run_once_for_reached_tiers", func():
		GameState.reset()
		_install({ "o": { "blocks": { "time": { "tiers": [
			_tier("a", NEVER, 0.1, [{ "op": "set_flag", "flag": "sharpSeen", "value": true }]),
			_tier("b", ALWAYS, 0.5, [{ "op": "set_flag", "flag": "roughSeen", "value": true }]),
		], "miss": "m" } } } }, [_card({ "observe": "o" })])
		Observation.read()
		assert_eq(GameState.state["flags"].get("roughSeen", false), true, "reached tier's effects ran")
		assert_eq(GameState.state["flags"].get("sharpSeen", false), false, "unreached tier's effects did not")
		_cleanup()
	)

	run_case("rewind_keeps_reads_and_rearms_exactly_one_extra_roll", func():
		GameState.reset()
		GameState.state["player"]["inventory"]["rewind"] = { "1": 3 }
		_install({ "o": { "blocks": { "time": { "tiers": [_tier("a", ALWAYS)], "miss": "m" } } },
			"u": { "blocks": { "time": { "tiers": [_tier("a", ALWAYS)], "miss": "m" } } } },
			[_card(), _card({ "observe": "o" }), _card({ "observe": "u" }), _card()])
		Events.advance()
		Observation.read()
		var xp: int = GameState.state["player"]["senseXP"]
		Events.advance()
		assert_true(Observation.is_unread(), "u unread")
		var result := Events.rewind()
		assert_eq(result["rearmed"], ["o"], "only the read observation re-arms")
		assert_true(Observation.rows("o").size() == 1, "read survives the Rewind")
		assert_true(not Observation.is_unread(), "o still read")
		assert_true(Observation.is_armed(), "o armed")
		var obs: Dictionary = GameState.state["event"]["observations"]
		assert_true(not obs.has("u"), "unread observation untouched")
		Observation.read()
		assert_eq(obs["o"]["rollCount"], 2, "one extra roll")
		assert_true(not Observation.is_armed(), "armed cleared by the re-roll")
		assert_true(GameState.state["player"]["senseXP"] > xp, "XP on the re-roll")
		Observation.read()
		assert_eq(obs["o"]["rollCount"], 2, "no further roll without another Rewind")
		_cleanup()
	)

	run_case("reroll_keeps_best_tier_and_shows_only_the_kept_roll", func():
		GameState.reset()
		_install({ "o": { "blocks": { "time": { "tiers": [
			_tier("a", NEVER, 0.1, [{ "op": "add", "path": "player.cash", "value": 1 }]),
			_tier("b", ALWAYS, 0.5, [{ "op": "add", "path": "player.cash", "value": 10 }]),
		], "miss": "m" } } } }, [_card({ "observe": "o" })])
		Observation.read()
		var cash: int = GameState.state["player"]["cash"]
		var stored: Dictionary = GameState.state["event"]["observations"]["o"]
		stored["armed"] = true
		stored["results"]["time"]["level"] = 2
		stored["results"]["time"]["roll"] = 73
		var worse: Dictionary = Observation.read()[0]
		assert_eq(worse["level"], 2, "worse re-roll never downgrades")
		assert_eq(worse["roll"], 73, "kept roll")
		assert_true(not worse.has("rerolled") and not worse.has("last"), "no re-roll fields")
		assert_true(not EventScreen.roll_line_text(worse).contains("kept"), "no kept prose")
		assert_eq(GameState.state["player"]["cash"], cash, "no effects for tiers already reached")
		stored = GameState.state["event"]["observations"]["o"]
		stored["armed"] = true
		stored["results"]["time"]["level"] = 0
		var better: Dictionary = Observation.read()[0]
		assert_eq(better["level"], 1, "better re-roll replaces")
		assert_eq(better["roll"], better["natural"] + better["bonus"], "the new roll is shown")
		assert_eq(GameState.state["player"]["cash"], cash + 10, "newly reached tier's effects run")
		_cleanup()
	)

	run_case("observed_condition_gates_requires_mods_and_goto", func():
		GameState.reset()
		var cond := { "observed": { "id": "o", "ore": "time", "atLeast": 1 } }
		var cond_deep := { "observed": { "id": "o", "ore": "time", "atLeast": 2 } }
		_install({ "o": { "blocks": { "time": { "tiers": [_tier("a", NEVER, 0.1), _tier("b", ALWAYS)], "miss": "m" } } } },
			[_card({ "observe": "o", "goto": [{ "if": cond, "card": 2 }, { "card": 1 }] }), _card({ "text": "no" }), _card({ "text": "yes" })])
		assert_true(not Events.condition_met(cond), "false before the read")
		Observation.read()
		assert_true(Events.condition_met(cond), "true at the landed level")
		assert_true(not Events.condition_met(cond_deep), "false above the landed level")
		assert_true(not Events.condition_met({ "observed": { "event": "other", "id": "o", "ore": "time", "atLeast": 1 } }), "cross-event form is not yet held")
		var boost: Dictionary = cond.duplicate()
		boost["observed"] = cond["observed"]
		boost["add"] = 0.25
		boost["label"] = "Saw it"
		assert_almost_eq(Events.odds_for({ "base": 0.4, "mods": [boost] })["probability"], 0.65, 0.0001, "a mod boosts on observed")
		Events.advance()
		assert_eq(GameState.state["event"]["cardIndex"], 2, "conditional goto follows observed")
		_cleanup()
	)

	run_case("observation_state_is_pure_data", func():
		GameState.reset()
		_install({ "o": { "blocks": { "life": { "tiers": [_tier("a", ALWAYS)], "miss": "m" } } } },
			[_card({ "observe": "o" }), _card()])
		Observation.read()
		var stored: Variant = GameState.state["event"]["observations"]
		assert_eq(JSON.parse_string(JSON.stringify(stored)) != null, true, "round-trips as JSON")
		Events.advance()
		assert_eq(Observation.rows("o").size(), 1, "rows still readable after a snapshot and advance")
		_cleanup()
	)

	run_case("observation_kit_mods_attunement_lady_breath_items", func():
		GameState.reset()
		GameState.state["player"]["dial"] = { "movement": null, "lenses": [{ "ore": "life", "tier": 3 }] }
		GameState.state["player"]["activeEffects"] = [
			{ "item": ActiveEffects.LADY, "level": 2, "expiresAtBlock": 999 },
			{ "item": ActiveEffects.PROPHETS_BREATH, "level": 1, "expiresAtBlock": 999 },
		]
		var blocks := {}
		for ore in ["life", "time", "fate"]:
			blocks[ore] = { "tiers": [_tier("a", {}, 0.5)], "miss": "m" }
		_install({ "o": { "blocks": blocks } }, [_card({ "observe": "o" })])
		var by := _rows_by_ore(Observation.read())
		var labels := func(row: Dictionary) -> Array: return row["mods"].map(func(m): return m["label"])
		assert_eq(labels.call(by["life"]), ["Attunement", "Be A Lady"], "life: attunement, Lady")
		assert_eq(labels.call(by["time"]), ["Be A Lady", "Prophet's Breath"], "time: Breath only on time")
		assert_almost_eq(Observation.mods_total(by["fate"]["mods"]), 0.10, 0.0001, "fate: Lady only")
		assert_almost_eq(Observation.mods_total(by["life"]["mods"]), float(GameData.DIAL_ATTUNEMENT_BONUS_BY_TIER[3]) + 0.10, 0.0001, "life total")
		_cleanup()
	)

	run_case("happy_accident_boosts_exactly_one_read_scaled_by_tier", func():
		GameState.reset()
		GameState.state["player"]["activeEffects"] = [{ "item": ActiveEffects.HAPPY_ACCIDENT, "level": 2, "expiresAtBlock": 999 }]
		_install({
			"a": { "blocks": { "time": { "tiers": [_tier("a", {}, 0.5)], "miss": "m" } } },
			"b": { "blocks": { "time": { "tiers": [_tier("a", {}, 0.5)], "miss": "m" } } },
		}, [_card({ "observe": "a" }), _card({ "observe": "b" })])
		var per: float = GameData.ACTIVE_EFFECTS["happyAccident"]["observationPerLevel"]
		assert_almost_eq(Observation.mods_total(Observation.read()[0]["mods"]), 2.0 * per, 0.0001, "first read gets tier-scaled bonus")
		assert_true(ActiveEffects.is_active(ActiveEffects.HAPPY_ACCIDENT), "effect keeps running for crafts")
		Events.advance()
		assert_almost_eq(Observation.mods_total(Observation.read()[0]["mods"]), 0.0, 0.0001, "second read gets none")
		_cleanup()
	)

	run_case("memory_written_on_completion_keeps_best_and_gates_event_condition", func():
		GameState.reset()
		_install({ "o": { "blocks": { "time": { "tiers": [_tier("hi", NEVER), _tier("lo", ALWAYS)], "miss": "m" } } } },
			[_card({ "observe": "o" }), _card()])
		var cond := { "event": "obs_test", "id": "o", "ore": "time", "atLeast": 1 }
		assert_true(not Observation.observed(cond), "no memory before completion")
		Observation.read()
		Events.advance()
		Events.advance()
		assert_eq(GameState.state["observationMemory"]["obs_test"]["o"]["time"], 1, "best level stored")
		assert_true(Observation.observed(cond), "event form reads memory outside the event")
		assert_true(not Observation.observed({ "event": "obs_test", "id": "o", "ore": "time", "atLeast": 2 }), "atLeast above stored fails")
		GameState.state["observationMemory"]["obs_test"]["o"]["time"] = 2
		Events.start_event("obs_test")
		Observation.read()
		Events.advance()
		Events.advance()
		assert_eq(GameState.state["observationMemory"]["obs_test"]["o"]["time"], 2, "a worse later run never lowers it")
		assert_eq(JSON.parse_string(JSON.stringify(GameState.state["observationMemory"])) != null, true, "pure data")
		_cleanup()
	)

	# ── observation pick ────────────────────────────────────────────────

	run_case("pick_option_shows_only_when_an_ore_qualifies_else_greys_with_reason", func():
		GameState.reset()
		var pick := { "observation": "o", "ores": {
			"time": [{ "atLeast": 2, "result_text": "deep" }, { "atLeast": 1, "result_text": "shallow" }],
			"life": { "atLeast": 1, "result_text": "life" } } }
		_install({ "o": { "blocks": {
			"time": { "tiers": [_tier("a", NEVER, 0.1), _tier("b", ALWAYS)], "miss": "m" },
			"life": { "tiers": [_tier("a", NEVER)], "miss": "m" } } } },
			[_card({ "observe": "o" }), _choice_card([{ "id": "mention", "label": "Say", "pick": pick }, { "label": "Leave", "result_text": "x" }])])
		Events.advance()
		var gate := Events.option_gate(0)
		assert_eq([gate["display"], gate["reason"]], ["disable", GameData.OBSERVATION["pickReason"]], "unobserved: greyed, default reason")
		Events.choose(0, "time")
		assert_true(Events.is_awaiting_choice(), "disabled pick can't be committed")
		Observation.read()
		assert_eq(Events.option_gate(0)["display"], "show", "qualifies once read")
		assert_eq(Observation.pick_ores(Events.current_card()["choices"][0]), ["time"], "life missed; time at tier 1")
		Events.choose(0, "life")
		assert_true(Events.is_awaiting_choice(), "non-qualifying ore refused")
		Events.choose(0)
		assert_true(Events.is_awaiting_choice(), "no ore refused")
		Events.choose(0, "time")
		assert_eq(Events.current_card()["choices"][0]["id"], "mention")
		var resolution: Dictionary = GameState.state["event"]["choiceResults"]["1"]
		assert_eq(resolution["text"], "shallow", "level 1 takes the atLeast 1 entry")
		_cleanup()
	)

	run_case("pick_records_ore_in_choice_memory_and_condition_matches", func():
		GameState.reset()
		var pick := { "observation": "o", "reason": "Nothing.", "ores": { "time": { "atLeast": 1, "result_text": "t", "effects": [{ "op": "add", "path": "player.cash", "value": 7 }] } } }
		_install({ "o": { "blocks": { "time": { "tiers": [_tier("a", ALWAYS)], "miss": "m" } } } },
			[_card({ "observe": "o" }), _choice_card([{ "id": "mention", "label": "Say", "pick": pick }])])
		Events.advance()
		assert_eq(Events.option_gate(0)["reason"], "Nothing.", "authored reason overrides")
		Observation.read()
		var cash: int = GameState.state["player"]["cash"]
		Events.choose(0, "time")
		assert_eq(GameState.state["player"]["cash"], cash + 7, "outcome effects run")
		assert_eq(Events.choice_record("obs_test", "k"), { "id": "mention", "ore": "time" }, "ore remembered")
		assert_true(Events.condition_met({ "choice": { "event": "obs_test", "card": "k", "option": "mention", "ore": "time" } }), "ore-specific match")
		assert_true(not Events.condition_met({ "choice": { "event": "obs_test", "card": "k", "option": "mention", "ore": "life" } }), "other ore fails")
		assert_true(Events.condition_met({ "choice": { "event": "obs_test", "card": "k", "option": "mention" } }), "ore-less form still matches")
		_cleanup()
	)

	run_case("pick_becomes_available_after_rewind_reroll_improves_level", func():
		GameState.reset()
		GameState.state["player"]["inventory"]["rewind"] = { "1": 3 }
		var pick := { "observation": "o", "ores": { "time": { "atLeast": 2, "result_text": "deep" } } }
		_install({ "o": { "blocks": { "time": { "tiers": [_tier("a", NEVER, 0.1), _tier("b", ALWAYS)], "miss": "m" } } } },
			[_card({ "observe": "o" }), _choice_card([{ "id": "mention", "label": "Say", "pick": pick }, { "label": "Leave", "result_text": "x" }])])
		Events.advance()
		Observation.read()
		assert_eq(Events.option_gate(0)["display"], "disable", "level 1 below atLeast 2")
		var result := Events.rewind()
		assert_true(not result["rearmed"].is_empty(), "armed")
		GameState.state["event"]["observations"]["o"]["results"]["time"]["level"] = 0
		GameData.EVENTS["obs_test"]["observations"]["o"]["blocks"]["time"]["tiers"][0] = _tier("a", ALWAYS, 0.9)
		Observation.read()
		Events.advance()
		assert_eq(Events.option_gate(0)["display"], "show", "re-roll reached the top tier")
		_cleanup()
	)

	# ── why-available explainer ─────────────────────────────────────────

	run_case("explainers_cover_unlock_boost_and_pick_and_ignore_other_options", func():
		GameState.reset()
		var pick := { "observation": "o", "ores": { "time": { "atLeast": 1, "result_text": "t" } } }
		var unlock := { "label": "Door", "requires": { "observed": { "id": "o", "ore": "time", "atLeast": 1 } }, "result_text": "x" }
		var boost := { "label": "Force", "check": { "base": 0.5, "mods": [{ "observed": { "id": "o", "ore": "time", "atLeast": 1 }, "add": 0.15, "label": "Sharp" }] }, "success": { "result_text": "s" }, "failure": { "result_text": "f" } }
		var plain := { "label": "Plain", "result_text": "x" }
		_install({ "o": { "name": "The doorway", "blocks": { "time": { "tiers": [_tier("one way in", ALWAYS)], "miss": "m" } } } },
			[_card({ "observe": "o" }), _choice_card([unlock, boost, { "id": "mention", "label": "Say", "pick": pick }, plain])])
		Events.advance()
		var choices: Array = Events.current_card()["choices"]
		assert_eq(Observation.explainers(choices[0]).size(), 0, "unread: nothing holds")
		assert_eq(Observation.chips(choices[0]), [], "no chip before the read")
		Observation.read()
		var u: Array = Observation.explainers(choices[0])
		assert_eq([u[0]["kind"], u[0]["ore"], u[0]["level"], u[0]["tiers"], u[0]["tier_text"], u[0]["obs"]], ["unlock", "time", 1, 1, "one way in", "The doorway"], "unlock entry")
		assert_eq(Observation.chips(choices[0]), ["The doorway · Time ●"], "unlock chip, no tier prose")
		assert_true("You noticed: one way in" in Observation.explain_modal_lines(choices[0]), "modal keeps the tier text")
		var b: Array = Observation.explainers(choices[1])
		assert_eq([b[0]["kind"], b[0]["add"]], ["boost", 0.15], "boost entry")
		assert_eq(Observation.chips(choices[1]), ["The doorway · Time ●"], "boost chip")
		assert_true("Improved its odds by 15%." in Observation.explain_modal_lines(choices[1]), "boost effect line")
		assert_eq(Observation.explainers(choices[2])[0]["kind"], "pick", "pick entry")
		assert_eq(Observation.chips(choices[2]), ["The doorway · Time ●"], "pick chip")
		assert_eq(Observation.option_ores(choices[2]), ["time"], "pick ore gets a glyph")
		assert_eq([Observation.explainers(choices[3]).size(), Observation.chips(choices[3]), Observation.explain_modal_lines(choices[3])], [0, [], []], "plain option unchanged")
		var authored := unlock.duplicate()
		authored["explain"] = "Custom."
		assert_eq(Observation.chips(authored), ["Custom."], "authored override")
		_cleanup()
	)

	run_case("chip_pips_fill_to_tier_reached_out_of_tier_count_and_unnamed_falls_back", func():
		GameState.reset()
		var unlock := { "label": "Door", "requires": { "observed": { "id": "o", "ore": "time", "atLeast": 1 } }, "result_text": "x" }
		_install({ "o": { "blocks": { "time": { "tiers": [_tier("best", ALWAYS), _tier("mid", ALWAYS), _tier("low", ALWAYS)], "miss": "m" } } } },
			[_card({ "observe": "o" }), _choice_card([unlock])])
		Events.advance()
		Observation.read()
		GameState.state["event"]["observations"]["o"]["results"]["time"]["level"] = 2
		var choice: Dictionary = Events.current_card()["choices"][0]
		var e: Dictionary = Observation.explainers(choice)[0]
		assert_eq([e["level"], e["tiers"], e["at_least"], e["tier_text"]], [2, 3, 1, "mid"], "reached 2 of 3, needs 1")
		assert_eq(Observation.chip_text(e), "Your read · Time ●●○", "unnamed observation uses the chip default")
		_cleanup()
	)

	run_case("observed_nested_in_requires_all_gets_an_explainer", func():
		GameState.reset()
		var nested := { "label": "Flap", "requires": { "all": [{ "flag": "door" }, { "observed": { "id": "o", "ore": "physics", "atLeast": 1 } }], "display": "disable" }, "result_text": "x" }
		_install({ "o": { "name": "Raid", "blocks": { "physics": { "tiers": [_tier("top", ALWAYS), _tier("rotten flap", ALWAYS)], "miss": "m" } } } },
			[_card({ "observe": "o" }), _choice_card([nested])])
		GameState.state["flags"]["door"] = true
		Events.advance()
		var choice: Dictionary = Events.current_card()["choices"][0]
		assert_eq(Observation.explainers(choice), [], "nothing before the read")
		Observation.read()
		GameState.state["event"]["observations"]["o"]["results"]["physics"]["level"] = 1
		var entries: Array = Observation.explainers(choice)
		assert_eq(entries.size(), 1, "nested observed explained")
		assert_eq([entries[0]["kind"], entries[0]["level"], entries[0]["tiers"]], ["unlock", 1, 2], "unlock at 1 of 2")
		assert_eq(Observation.chips(choice), ["Raid · Physics ●○"], "nested chip")
		var lines: Array = Observation.explain_modal_lines(choice)
		assert_true("You noticed: rotten flap" in lines and "Unlocked this option (needs tier 1)." in lines, "modal lines")
		assert_eq(Observation.option_ores(choice), ["physics"], "nested ore gets a glyph")
		GameState.state["flags"]["door"] = false
		assert_eq(Observation.explainers(choice), [], "no explainer while the option is locked")
		_cleanup()
	)

	# ── raid factors (vein raids only) ──────────────────────────────────

	run_case("raid_observation_carries_labelled_raid_factor_mods_and_disinformation_lowers_them", func():
		GameState.reset()
		var vein := { "id": "fv_t", "factionId": "guild", "oreType": "physics", "growth": 50, "security": "warded", "alarmUpgrades": [], "location": "x", "claimedOnDay": 0, "district": "shoreditch", "siteId": "s1", "hospitability": { "tier": "fair", "bonuses": [] }, "rampantDays": 0 }
		GameState.state["world"]["sites"] = [Fixtures.site_with_vein("s1", vein)]
		GameState.state["intel"][Shares.PLAYER]["guild"] = int(GameData.INTEL["max"])
		GameData.EVENTS["obs_test"] = { "id": "obs_test", "cards": [_card({ "observe": "o" })], "on_complete": [],
			"observations": { "o": { "blocks": { "time": { "tiers": [_tier("a", ALWAYS)], "miss": "m" } } } } }
		Events.start_event("obs_test", { "site_id": "s1" })
		var labels: Dictionary = GameData.OBSERVATION["raidLabels"]
		var mods: Array = _rows_by_ore(Observation.read())["time"]["mods"]
		var by_label := {}
		for mod in mods:
			by_label[mod["label"]] = float(mod["delta"])
		assert_true(not by_label.has("Security") and not by_label.has("Value"), "site defences and value never touch the read")
		assert_true(by_label.has(labels["intel"]) and by_label[labels["intel"]] > 0.0, "intel mod positive")
		var with_intel := Observation.mods_total(mods)
		_cleanup()

		Intel.set_disinformation(Shares.PLAYER, "guild", Intel.DISINFO_OVERESTIMATE, 5)
		GameData.EVENTS["obs_test"] = { "id": "obs_test", "cards": [_card({ "observe": "o" })], "on_complete": [],
			"observations": { "o": { "blocks": { "time": { "tiers": [_tier("a", ALWAYS)], "miss": "m" } } } } }
		Events.start_event("obs_test", { "site_id": "s1" })
		var misled: Array = _rows_by_ore(Observation.read())["time"]["mods"]
		assert_true(Observation.mods_total(misled) < with_intel, "disinformation lowers the total")
		var found := false
		for mod in misled:
			found = found or mod["label"] == labels["disinformation"]
		assert_true(found, "disinformation labelled")
		_cleanup()
	)

	run_case("check_with_raidFactors_adds_the_raid_factor_mods_to_its_odds", func():
		GameState.reset()
		var vein := { "id": "fv_t", "factionId": "guild", "oreType": "physics", "growth": 50, "security": "warded", "alarmUpgrades": [], "location": "x", "claimedOnDay": 0, "district": "shoreditch", "siteId": "s1", "hospitability": { "tier": "fair", "bonuses": [] }, "rampantDays": 0 }
		GameState.state["world"]["sites"] = [Fixtures.site_with_vein("s1", vein)]
		GameState.state["intel"][Shares.PLAYER]["guild"] = int(GameData.INTEL["max"])
		var check := { "base": 0.5, "raidFactors": true, "mods": [] }
		var plain := Events.odds_for({ "base": 0.5, "mods": [] })
		assert_eq(plain["mods"].size(), 0)
		GameData.EVENTS["obs_test"] = { "id": "obs_test", "cards": [_card({})], "on_complete": [] }
		Events.start_event("obs_test", { "site_id": "s1" })
		var odds := Events.odds_for(check)
		assert_true(odds["mods"].size() > 0, "raid factors listed as labelled mods")
		assert_true(odds["probability"] > 0.5, "intel lifts the odds; security and value don't apply")
		_cleanup()
	)

	run_case("defended_raid_read_keeps_fixed_thresholds_and_no_penalty", func():
		GameState.reset()
		var vein := _defended_vein()
		GameState.state["world"]["sites"] = [Fixtures.site_with_vein("s1", vein)]
		GameData.EVENTS["obs_test"] = { "id": "obs_test", "cards": [_card({ "observe": "o" })], "on_complete": [],
			"observations": { "o": _raid_obs() } }
		Events.start_event("obs_test", { "site_id": "s1" })
		var row: Dictionary = Observation.read()[0]
		for mod in row["mods"]:
			assert_true(float(mod["delta"]) >= 0.0, "no negative raid mod without disinformation: %s" % mod["label"])
		assert_eq(row["needed"], 76 if row["level"] == 2 else 46, "fixed thresholds: best tier 76+, lower tier 46+")
		_cleanup()
	)

	run_case("raid_read_tiers_spread_across_seeds_sense_and_mind", func():
		for levels in [[1, 1], [3, 1], [5, 4]]:
			var counts := [0, 0, 0]
			for seed in range(60):
				GameState.reset()
				GameState.state["world"]["rollSeed"] = 1000 + seed
				GameState.state["player"]["senseSkill"] = levels[0]
				GameState.state["player"]["mindSkill"] = levels[1]
				GameState.state["world"]["sites"] = [Fixtures.site_with_vein("s1", _defended_vein())]
				GameData.EVENTS["obs_test"] = { "id": "obs_test", "cards": [_card({ "observe": "o" })], "on_complete": [],
					"observations": { "o": _raid_obs() } }
				Events.start_event("obs_test", { "site_id": "s1" })
				counts[int(Observation.read()[0]["level"])] += 1
				_cleanup()
			assert_true(counts[0] > 0 and counts[1] > 0 and counts[2] > 0, "Sense %d Mind %d gives miss/lower/best: %s" % [levels[0], levels[1], str(counts)])
	)

	run_case("tier_lands_on_total_with_natural_floor_and_cap", func():
		var tier := { "base": 0.55, "text": "t" }
		assert_true(Observation._tier_lands(tier, 40, 6), "40 + 6 = 46 meets 46")
		assert_true(not Observation._tier_lands(tier, 40, 5), "45 misses")
		assert_true(not Observation._tier_lands(tier, 5, 100), "a natural 5 always misses")
		assert_true(Observation._tier_lands(tier, 96, -100), "a natural 96 always lands")
	)

	run_case("load_drops_observation_reads_without_a_natural_roll", func():
		var old_read := { "rollCount": 1, "results": { "time": { "roll": 50, "needed": 96, "level": 0, "mods": [] } } }
		var new_read := { "rollCount": 1, "results": { "time": { "roll": 50, "natural": 40, "bonus": 10, "needed": 46, "level": 1, "mods": [] } } }
		var save := {
			"siteObservations": { "old": { "security": "x", "observations": { "o": old_read.duplicate(true) } }, "new": { "security": "x", "observations": { "o": new_read.duplicate(true) } } },
			"event": { "observations": { "a": old_read.duplicate(true), "b": new_read.duplicate(true) },
				"snapshots": [{ "siteObservations": { "old": { "security": "x", "observations": { "o": old_read.duplicate(true) } } } }] },
		}
		SaveManager._migrate_observation_rolls(save)
		assert_eq(save["siteObservations"].keys(), ["new"], "old site read dropped")
		assert_eq(save["event"]["observations"].keys(), ["b"], "old live read dropped")
		assert_true(save["event"]["snapshots"][0]["siteObservations"].is_empty(), "old read inside a snapshot dropped")
	)

	run_case("non_raid_observation_has_no_raid_factor_mods", func():
		GameState.reset()
		_install({ "o": { "blocks": { "time": { "tiers": [_tier("a", ALWAYS)], "miss": "m" } } } }, [_card({ "observe": "o" })])
		assert_eq(Observation.read()[0]["mods"].size(), 0, "no mods outside a raid")
		_cleanup()
	)

	run_case("reduce_raid_guards_lowers_count_and_zero_skips_the_fight", func():
		GameState.reset()
		var vein := { "id": "fv_t", "factionId": "guild", "oreType": "physics", "growth": 50, "security": "none", "alarmUpgrades": [], "location": "x", "claimedOnDay": 0, "district": "shoreditch", "siteId": "s1", "hospitability": { "tier": "fair", "bonuses": [] }, "rampantDays": 0 }
		GameState.state["world"]["sites"] = [Fixtures.site_with_vein("s1", vein)]
		GameData.EVENTS["obs_test"] = { "id": "obs_test", "cards": [_card()], "on_complete": [] }
		Events.start_event("obs_test", { "site_id": "s1" })
		Events.apply_effects([{ "op": "reduce_raid_guards" }, { "op": "start_raid_combat", "guards": 3, "template": "veinGuard" }])
		var total: int = GameState.state["combat"]["enemies"].size() + GameState.state["combat"]["enemyQueue"].size()
		assert_eq(total, 2, "3 guards less 1")
		GameState.state["combat"] = null
		Events.apply_effects([{ "op": "reduce_raid_guards", "count": 2 }, { "op": "start_raid_combat", "guards": 3, "template": "veinGuard" }])
		assert_eq(GameState.state["combat"], null, "zero guards left starts no fight")
		_cleanup()
	)

	run_case("observation_tier_variant_first_match_wins_else_plain_text", func():
		GameState.reset()
		var tier := _tier("plain", ALWAYS)
		tier["variants"] = [
			{ "when": { "security": { "feature": "alarm" } }, "text": "alarm box" },
			{ "when": { "security": { "feature": "alarm" } }, "text": "second" },
		]
		_install({ "o": { "blocks": { "time": { "tiers": [tier], "miss": "m" } } } }, [_card({ "observe": "o" })])
		GameState.state["event"]["context"]["securityProfile"] = { "alarm": true }
		var rows := Observation.read()
		assert_eq(rows[0]["text"], "alarm box", "first matching variant shown")
		GameState.state["event"]["context"]["securityProfile"] = { "alarm": false }
		assert_eq(Observation.rows("o")[0]["text"], "plain", "no match falls back to plain text")
		_cleanup()
	)

	run_case("observation_variants_leave_roll_and_level_unchanged", func():
		GameState.reset()
		var tier := _tier("plain", ALWAYS)
		tier["variants"] = [{ "when": { "security": { "feature": "alarm" } }, "text": "alarm box" }]
		_install({ "o": { "blocks": { "time": { "tiers": [tier], "miss": "m" } } } }, [_card({ "observe": "o" })])
		GameState.state["event"]["context"]["securityProfile"] = { "alarm": true }
		var with_variant: Dictionary = Observation.read()[0]
		GameState.state["event"]["context"]["securityProfile"] = {}
		var plain: Dictionary = Observation.rows("o")[0]
		assert_eq([with_variant["text"], plain["text"]], ["alarm box", "plain"], "only the text differs")
		for key in ["roll", "needed", "level", "tiers", "hit"]:
			assert_eq(with_variant[key], plain[key], "%s identical across variants" % key)
		_cleanup()
	)

	run_case("glimpse_rerolls_one_lensed_read_ore_once_per_event", func():
		var gate := Lenses.gate_level("glimpse")
		var setup := func(sense: int) -> void:
			GameState.reset()
			GameState.state["player"]["inventory"]["rewind"] = { "1": 3 }
			var dial: Dictionary = Dial.new_dial()
			dial["lenses"] = [{ "ore": "time", "tier": 1 }]
			GameState.state["player"]["dial"] = dial
			GameState.state["player"]["senseSkill"] = sense
			var tiers := [
				_tier("a", NEVER, 0.1, [{ "op": "add", "path": "player.cash", "value": 1 }]),
				_tier("b", ALWAYS, 0.5, [{ "op": "add", "path": "player.cash", "value": 10 }]),
			]
			_install({ "o": { "blocks": {
				"time": { "tiers": tiers, "miss": "m" },
				"life": { "tiers": [_tier("l", ALWAYS)], "miss": "lm" },
			} } }, [_card({ "observe": "o" }), _card(), _card()])
		setup.call(gate - 1)
		Observation.read()
		assert_eq(Observation.glimpse_block_reason("time"), Lenses.glimpse_text("reasonLocked") % gate, "below the Sense gate")
		assert_eq(Observation.glimpse_ores(), [], "nothing offered")
		_cleanup()

		setup.call(gate)
		assert_eq(Observation.glimpse_block_reason("time"), Lenses.glimpse_text("reasonUnread"), "not before the read")
		Observation.read()
		assert_eq(Observation.glimpse_ores(), ["time"], "only the lensed ore")
		assert_eq(Observation.glimpse_block_reason("life"), Lenses.glimpse_text("reasonNoLens"), "no Life Lens")
		var stored: Dictionary = GameState.state["event"]["observations"]["o"]
		stored["results"]["time"]["level"] = 2
		stored["results"]["time"]["roll"] = 73
		var life_before: Dictionary = stored["results"]["life"].duplicate(true)
		var cash: int = GameState.state["player"]["cash"]
		var result := Observation.glimpse("time")
		assert_true(result["ok"], "glimpsed")
		var by := _rows_by_ore(result["rows"])
		assert_eq(by["time"]["level"], 2, "worse re-roll keeps the better level")
		assert_eq(by["time"]["roll"], 73, "kept roll shown")
		assert_eq(GameState.state["player"]["cash"], cash, "no effects for tiers already reached")
		stored = GameState.state["event"]["observations"]["o"]
		assert_eq(stored["results"]["life"], life_before, "other ores untouched")
		assert_eq(stored["rollCount"], 2, "one roll")
		assert_eq(Observation.glimpse_block_reason("time"), Lenses.glimpse_text("reasonUsed"), "once per event")
		assert_true(not Observation.glimpse("time")["ok"], "second refused")
		_cleanup()

		setup.call(gate)
		Observation.read()
		Events.advance()
		GameState.state["event"]["observations"]["o"]["results"]["time"]["level"] = 0
		cash = GameState.state["player"]["cash"]
		assert_true(Observation.glimpse("time")["ok"], "glimpse on a later card")
		assert_eq(_rows_by_ore(Observation.rows("o"))["time"]["level"], 1, "better re-roll replaces")
		assert_eq(GameState.state["player"]["cash"], cash + 10, "newly reached tier's effects run")
		assert_true(Events.rewind()["ok"], "rewind")
		assert_true(not GameState.state["event"].get("glimpseUsed", false), "Rewind before the use gives it back")
		assert_eq(Observation.glimpse_block_reason("time"), "", "usable again")
		_cleanup()
	)
