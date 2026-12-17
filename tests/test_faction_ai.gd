extends "res://tests/test_base.gd"

const Fixtures := preload("res://tests/support/fixtures.gd")

const FACTION_IDS := ["collective", "firm", "guild", "network", "conclave"]
const STABILISER_SAVE_SLOT := 86


static func _days(n: int) -> void:
	for i in n:
		FactionAI.update_stances()


static func _set_pair(a: String, b: String, value: int) -> void:
	Factions.adjust_relation(a, b, value - Factions.get_relation(a, b))


static func _log_texts(faction_id: String) -> Array:
	return FactionAI.activity_log(faction_id).map(func(e: Dictionary) -> String: return e["text"])


func run() -> void:
	run_case("london_starts_with_the_canonical_stances_inside_their_bands", func():
		GameState.reset()
		assert_eq(FactionAI.pair_stance("collective", "firm"), FactionAI.HOSTILE)
		assert_eq(FactionAI.pair_stance("firm", "collective"), FactionAI.HOSTILE, "pairs are symmetric")
		assert_eq(FactionAI.pair_stance("guild", "conclave"), FactionAI.BUSINESS_RIVAL)
		assert_eq(FactionAI.pair_stance("network", "conclave"), FactionAI.BUSINESS_RIVAL)
		assert_eq(FactionAI.pair_stance("collective", "guild"), FactionAI.PARTNER)
		assert_eq(FactionAI.pair_stance("firm", "guild"), FactionAI.NEUTRAL)
		assert_eq(FactionAI.pair_stance("collective", "network"), FactionAI.NEUTRAL)
		for faction_id in FACTION_IDS:
			assert_eq(FactionAI.player_stance(faction_id), FactionAI.NEUTRAL, "%s player stance" % faction_id)
		_days(10)
		for i in FACTION_IDS.size():
			for j in range(i + 1, FACTION_IDS.size()):
				var a: String = FACTION_IDS[i]
				var b: String = FACTION_IDS[j]
				assert_eq(FactionAI.pair_stance(a, b), FactionAI.starting_pair_stance(a, b), "%s-%s holds its starting stance" % [a, b])
	)

	run_case("a_new_band_flips_the_stance_only_after_the_hysteresis_days", func():
		GameState.reset()
		_set_pair("firm", "guild", 60)
		_days(2)
		assert_eq(FactionAI.pair_stance("firm", "guild"), FactionAI.NEUTRAL, "two days in the band is not enough")
		_days(1)
		assert_eq(FactionAI.pair_stance("firm", "guild"), FactionAI.PARTNER, "third day flips")
		assert_true(_log_texts("firm").has("Now Partner with The Guild."), "logged on the Firm")
		assert_true(_log_texts("guild").has("Now Partner with Firm."), "logged on the Guild")
	)

	run_case("a_pair_flip_to_hostile_or_partner_makes_a_headline_and_others_dont", func():
		GameState.reset()
		_set_pair("firm", "guild", 60)
		_days(3)
		var partner: String = GameData.FACTION_STANCES["headlines"]["partner"] % ["Firm", "The Guild"]
		assert_eq(Barometer.headlines().map(func(h: Dictionary) -> String: return h["text"]), [partner])
		_set_pair("firm", "guild", 0)
		_days(3)
		assert_eq(FactionAI.pair_stance("firm", "guild"), FactionAI.NEUTRAL)
		assert_eq(Barometer.headlines().size(), 1, "back to Neutral is no news")
		_set_pair("firm", "guild", -60)
		_days(3)
		assert_eq(Barometer.headlines()[0]["text"], GameData.FACTION_STANCES["headlines"]["hostile"] % ["Firm", "The Guild"])
	)

	run_case("the_stance_matrix_lists_the_player_then_every_pair_with_war_and_truce", func():
		GameState.reset()
		var rows := FactionAI.stance_matrix()
		var n := GameData.FACTIONS.size()
		assert_eq(rows.size(), n + n * (n - 1) / 2)
		assert_eq(rows[0]["a"], Shares.PLAYER)
		var collective_firm: Dictionary = rows.filter(func(r: Dictionary) -> bool: return r["a"] == "collective" and r["b"] == "firm")[0]
		assert_eq(collective_firm["stance"], FactionAI.HOSTILE)
		assert_true(not collective_firm["war"])
		assert_eq(int(collective_firm["truceEndDay"]), -1)
		FactionAI.sign_truce("collective", "firm", { "truceDays": 5 })
		collective_firm = FactionAI.stance_matrix().filter(func(r: Dictionary) -> bool: return r["a"] == "collective" and r["b"] == "firm")[0]
		assert_eq(int(collective_firm["truceEndDay"]), int(GameState.state["world"]["day"]) + 5)
	)

	run_case("leaving_the_new_band_resets_the_hysteresis_count", func():
		GameState.reset()
		_set_pair("firm", "guild", 60)
		_days(2)
		_set_pair("firm", "guild", 0)
		_days(1)
		_set_pair("firm", "guild", 60)
		_days(2)
		assert_eq(FactionAI.pair_stance("firm", "guild"), FactionAI.NEUTRAL, "count restarted")
		_days(1)
		assert_eq(FactionAI.pair_stance("firm", "guild"), FactionAI.PARTNER)
	)

	run_case("business_rival_needs_an_overlap_else_neutral", func():
		GameState.reset()
		_set_pair("firm", "guild", -20)
		_set_pair("collective", "guild", -20)
		_days(3)
		assert_eq(FactionAI.pair_stance("firm", "guild"), FactionAI.BUSINESS_RIVAL, "Firm and Guild share physics")
		assert_eq(FactionAI.pair_stance("collective", "guild"), FactionAI.NEUTRAL, "Collective and Guild share nothing")
		_set_pair("collective", "guild", -45)
		_days(3)
		assert_eq(FactionAI.pair_stance("collective", "guild"), FactionAI.HOSTILE, "Hostile needs no overlap")
	)

	run_case("player_business_rival_needs_five_percent_share_in_a_faction_ore", func():
		GameState.reset()
		Factions.adjust_player_relation("firm", -20)
		Shares.record_ore("player", "physics", 1)
		Shares.record_ore("firm", "physics", 24)
		_days(3)
		assert_eq(FactionAI.player_stance("firm"), FactionAI.NEUTRAL, "4% of physics is below the bar")
		Shares.record_craft("player", { "life": 1 })
		Shares.record_craft("firm", { "life": 9 })
		_days(3)
		assert_eq(FactionAI.player_stance("firm"), FactionAI.BUSINESS_RIVAL, "10% of life crafting overlaps")
	)

	run_case("a_player_stance_change_sends_a_key_member_message_and_logs_it", func():
		GameState.reset()
		Factions.adjust_player_relation("firm", 60)
		_days(3)
		assert_eq(FactionAI.player_stance("firm"), FactionAI.PARTNER)
		var thread: Array = GameState.state["messages"].get("lusk", [])
		var line: String = GameData.FACTION_STANCES["lines"]["firm"]["partner"]
		assert_true(thread.any(func(m: Dictionary) -> bool: return m["text"] == line), "Lusk sends the partner line")
		assert_true(_log_texts("firm").has("Your standing: Partner."), "activity log entry")
	)

	run_case("the_collective_player_stance_holds_neutral_until_its_questline_ends", func():
		GameState.reset()
		Factions.adjust_player_relation("collective", 60)
		_days(5)
		assert_eq(FactionAI.player_stance("collective"), FactionAI.NEUTRAL, "held mid-questline")
		GameState.state["flags"]["colA2Complete"] = true
		_days(3)
		assert_eq(FactionAI.player_stance("collective"), FactionAI.PARTNER, "follows relation once done")
	)

	run_case("the_activity_log_is_bounded_oldest_first_out", func():
		GameState.reset()
		var cap: int = GameData.FACTION_STANCES["activityLogCap"]
		for i in cap + 5:
			FactionAI.log_activity("guild", "entry %d" % i)
		var texts := _log_texts("guild")
		assert_eq(texts.size(), cap)
		assert_eq(texts[0], "entry 5", "oldest dropped")
		assert_eq(texts[-1], "entry %d" % (cap + 4), "newest kept")
	)

	run_case("the_daily_rollover_runs_the_stance_update", func():
		GameState.reset()
		Factions.adjust_player_relation("guild", -60)
		for i in 3:
			TimeSystem.daily_tick()
		assert_eq(FactionAI.player_stance("guild"), FactionAI.HOSTILE)
	)

	run_case("the_sealed_breakdown_names_each_term_and_totals_the_applied_change", func():
		_fresh()
		Shares.record_ore("player", "physics", 10)
		Shares.record_ore("firm", "physics", 10)
		var before := _player_relation("firm")
		Factions.adjust_player_relation("firm", Raiding.CLAIM_RELATION_HIT, "claim")
		_pressure_days(1)
		FactionAI.seal_breakdown()
		var breakdown := FactionAI.relation_breakdown("firm")
		assert_eq(int(breakdown["total"]), _player_relation("firm") - before, "total is the applied change")
		var values := {}
		var sum := 0.0
		for line in breakdown["lines"]:
			values[line["key"]] = float(line["value"])
			sum += float(line["value"])
		assert_almost_eq(sum, float(breakdown["total"]), 0.001, "lines add up to the total")
		assert_eq(values["claim"], float(Raiding.CLAIM_RELATION_HIT))
		assert_true(values["primaryOre"] < 0.0 and values["size"] < 0.0, "threat terms are negative")
		assert_true(values.has("limit"), "the daily cap shows as its own line")
		_pressure_days(1)
		FactionAI.seal_breakdown()
		var keys: Array = FactionAI.relation_breakdown("firm")["lines"].map(func(l: Dictionary) -> String: return l["key"])
		assert_true(not keys.has("claim"), "a hit shows for its own day only")
	)

	run_case("the_breakdown_total_is_the_clamped_change_and_held_factions_have_no_terms", func():
		_fresh()
		Factions.adjust_player_relation("guild", -95)
		_pressure_days(1)
		FactionAI.seal_breakdown()
		var before := _player_relation("guild")
		Factions.adjust_player_relation("guild", -40, "claim")
		Factions.adjust_player_relation("collective", 3, "gift")
		Factions.adjust_player_relation("collective", 2, "favour")
		Factions.adjust_player_relation("collective", -2, "favour")
		_pressure_days(1)
		FactionAI.seal_breakdown()
		assert_eq(int(FactionAI.relation_breakdown("guild")["total"]), _player_relation("guild") - before, "the clamped change, not the -40 asked")
		assert_eq(FactionAI.relation_breakdown("collective")["lines"], [{ "key": "gift", "value": 3 }])
	)

	run_case("the_daily_rollover_seals_the_breakdown", func():
		GameState.reset()
		var before := _player_relation("guild")
		Factions.adjust_player_relation("guild", -7, "marketMove")
		TimeSystem.daily_tick()
		assert_eq(int(FactionAI.relation_breakdown("guild")["total"]), _player_relation("guild") - before)
		assert_eq(GameState.state["factionPressure"]["hits"], {}, "log emptied")
	)

	run_case("a_high_player_share_of_the_firms_primary_ore_lowers_firm_relation_by_at_most_the_cap", func():
		_fresh()
		Shares.record_ore("player", "physics", 10)
		Shares.record_ore("firm", "physics", 10)
		_pressure_days(1)
		assert_eq(_player_relation("firm"), -2, "capped at dailyCap")
		_pressure_days(1)
		assert_eq(_player_relation("firm"), -4, "again the next day")
		var snapshot: Dictionary = GameState.state["factionPressure"]["snapshots"]["firm"]["player"]
		assert_almost_eq(snapshot["threat"], 2.25, 0.001, "primary 4 × 0.5 + size 0.5 × 0.5")
		assert_almost_eq(snapshot["dependence"], 0.0, 0.001)
		assert_almost_eq(snapshot["delta"], -2.0, 0.001)
	)

	run_case("an_active_supplier_contract_with_the_firm_offsets_the_drop", func():
		_fresh()
		Shares.record_ore("player", "physics", 10)
		Shares.record_ore("firm", "physics", 10)
		Shares.record_delivery("firm", 10)
		Shares.record_london_buy("firm", 20)
		GameState.state["sales"]["activeContracts"].append({ "counterparty": "firm" })
		_pressure_days(1)
		var snapshot: Dictionary = GameState.state["factionPressure"]["snapshots"]["firm"]["player"]
		assert_almost_eq(snapshot["dependence"], 8.0 / 3.0 + 1.0, 0.001, "supplier share 1/3 × 8 + one contract")
		assert_eq(_player_relation("firm"), 2, "clamp(1.69 × (3.67 − 2.25), ±2)")
	)

	run_case("supplying_the_collective_raises_the_firms_threat_from_the_player", func():
		_fresh()
		Shares.record_ore("player", "physics", 1)
		Shares.record_ore("firm", "physics", 9)
		var base := FactionAI.threat("firm", "player")
		_pressure_days(1)
		assert_eq(_player_relation("firm"), -1, "without supplying the Collective")
		_fresh()
		Shares.record_ore("player", "physics", 1)
		Shares.record_ore("firm", "physics", 9)
		Shares.record_delivery("collective", 10)
		assert_almost_eq(FactionAI.threat("firm", "player") - base, 3.0, 0.001, "jealousyHostile × supplier share 1.0")
		_pressure_days(1)
		assert_eq(_player_relation("firm"), -2, "falls faster")
	)

	run_case("being_partner_with_a_factions_partner_reduces_its_threat", func():
		_fresh()
		Shares.record_ore("player", "time", 10)
		Shares.record_ore("guild", "time", 10)
		assert_almost_eq(FactionAI.threat("guild", "player"), 2.25, 0.001)
		GameState.state["factionStances"]["player"]["collective"]["stance"] = FactionAI.PARTNER
		assert_almost_eq(FactionAI.threat("guild", "player"), 1.25, 0.001, "the Collective is the Guild's Partner")
	)

	run_case("faction_pairs_drift_under_the_same_model_scaled_by_personality", func():
		_fresh()
		assert_true(FactionAI.personality("firm") > FactionAI.personality("guild"), "the Firm is touchier")
		Shares.record_ore("conclave", "fate", 10)
		_pressure_days(1)
		var snapshots: Dictionary = GameState.state["factionPressure"]["snapshots"]
		assert_almost_eq(snapshots["firm"]["conclave"]["threat"], 0.5, 0.001, "size alone")
		assert_almost_eq(snapshots["guild"]["conclave"]["threat"], 0.5, 0.001, "same threat")
		assert_almost_eq(snapshots["firm"]["conclave"]["delta"], -0.5 * FactionAI.personality("firm"), 0.001)
		assert_almost_eq(snapshots["guild"]["conclave"]["delta"], -0.5 * FactionAI.personality("guild"), 0.001)
		assert_eq(Factions.get_relation("firm", "conclave"), 0, "mean of −0.845 and 0 rounds to 0")
		assert_eq(Factions.get_relation("guild", "conclave"), -20, "mean of −0.39 and 0 rounds to 0")
	)

	run_case("a_soured_pair_recovers_toward_its_starting_relation", func():
		_fresh()
		_set_pair("guild", "network", -60)
		var pull := 60.0 * float(GameData.FACTION_PRESSURE["pairRecoveryRate"])
		assert_almost_eq(FactionAI.pair_recovery("guild", "network"), pull, 0.001, "rate × gap to Neutral 0")
		_pressure_days(1)
		assert_eq(Factions.get_relation("guild", "network"), -60 + roundi(pull), "no threat between them, so only the pull moves it")
		_set_pair("collective", "guild", 60)
		assert_almost_eq(FactionAI.pair_recovery("collective", "guild"), 0.0, 0.001, "at its Partner start, no pull")
	)

	run_case("the_collective_firm_pair_holds_until_the_questline_completes_then_joins_hostile", func():
		_fresh()
		Shares.record_ore("collective", "physics", 10)
		Shares.record_ore("player", "life", 10)
		var collective_relation := _player_relation("collective")
		_pressure_days(3)
		assert_eq(Factions.get_relation("collective", "firm"), -50, "pair held")
		assert_eq(_player_relation("collective"), collective_relation, "player relation held with its stance")
		_set_pair("collective", "firm", 0)
		GameState.state["factionStances"]["pairs"][FactionAI.pair_key("collective", "firm")]["stance"] = FactionAI.NEUTRAL
		GameState.state["flags"]["colA2Complete"] = true
		_pressure_days(1)
		assert_eq(FactionAI.pair_stance("collective", "firm"), FactionAI.HOSTILE, "joins at Hostile")
		assert_eq(Factions.get_relation("collective", "firm"), -51, "Hostile start −50, then mean(−2, 0) → −1")
		assert_true(_player_relation("collective") < collective_relation, "player relation now drifts")
		_pressure_days(1)
		assert_eq(Factions.get_relation("collective", "firm"), -52, "drifts normally, no re-join")
	)

	run_case("the_pressure_label_reads_relation_and_last_drift", func():
		_fresh()
		assert_eq(FactionAI.pressure_label("guild"), "Calm", "no snapshot yet")
		GameState.state["factionPressure"]["snapshots"] = { "guild": { "player": { "threat": 2.0, "dependence": 0.0, "delta": -2.0 } } }
		Factions.adjust_player_relation("guild", 30)
		assert_eq(FactionAI.pressure_label("guild"), "Watching")
		Factions.adjust_player_relation("guild", FactionAI.warning_line("guild") - 1 - _player_relation("guild"))
		assert_eq(FactionAI.pressure_label("guild"), "Annoyed", "below the warning line")
		Factions.adjust_player_relation("guild", FactionAI.market_line("guild") - 1 - _player_relation("guild"))
		assert_eq(FactionAI.pressure_label("guild"), "Moving against you", "below the market line")
	)

	run_case("the_daily_rollover_stores_pressure_snapshots", func():
		GameState.reset()
		TimeSystem.daily_tick()
		var snapshots: Dictionary = GameState.state["factionPressure"]["snapshots"]
		for faction_id in FACTION_IDS:
			assert_true(snapshots[faction_id].has("player"), "%s → player" % faction_id)
			assert_eq(snapshots[faction_id].size(), FACTION_IDS.size(), "%s → player + 4 factions" % faction_id)
	)

	run_case("faction_vein_valuation_uses_the_market_quote", func():
		GameState.reset()
		var vein := { "oreType": "time", "growth": 50, "level": 1 }
		if Market.is_running():
			GameState.state["market"]["goods"]["ore"]["time"]["price"] = 999
		assert_almost_eq(Factions.vein_value(vein), float(Market.quote("ore", "time")) * Cultivating.combined_magnitude(vein), 0.001)
	)


	# ── Escalation ─────────────────────────────────────────────────────────

	run_case("a_key_member_warning_precedes_the_first_move_in_each_new_band", func():
		_fresh()
		_under_pressure("guild")
		Factions.adjust_player_relation("guild", -34)
		_escalate_on(1)
		assert_eq(_last_message("ingram"), _warning("crafter", "warning"))
		assert_eq(_target_entry("guild")["warnedBand"], FactionAI.BAND_WARNING, "flag stored guild → player")
		Factions.adjust_player_relation("guild", -18)
		_escalate_on(1 + _cooldown())
		assert_eq(_last_message("ingram"), _warning("crafter", "raid"), "below raidThreshold −50 → raid band")
		assert_eq(_target_entry("guild")["warnedBand"], FactionAI.BAND_RAID)
		assert_true(_log_texts("guild").has(GameData.FACTION_ESCALATION["log"]["warningPlayer"]))
		_under_pressure("collective")
		Factions.adjust_player_relation("collective", -55 - _player_relation("collective"))
		_escalate_on(1 + 2 * _cooldown())
		assert_eq(_target_entry("collective")["warnedBand"], FactionAI.BAND_MARKET, "market band warned on entry, above raidThreshold −60")
	)

	run_case("no_warning_without_pressure_below_the_raid_band", func():
		_fresh()
		Factions.adjust_player_relation("guild", -10)
		_escalate_on(1)
		assert_true(not GameState.state["messages"].has("ingram"), "calm faction stays quiet")
	)

	run_case("recovering_a_band_rearms_its_warning", func():
		_fresh()
		_under_pressure("guild")
		Factions.adjust_player_relation("guild", -34)
		_escalate_on(1)
		Factions.adjust_player_relation("guild", 30)
		_escalate_on(2)
		assert_eq(_target_entry("guild")["warnedBand"], FactionAI.BAND_NONE)
		Factions.adjust_player_relation("guild", -30)
		_escalate_on(1 + _cooldown())
		assert_eq(_last_message("ingram"), _warning("crafter", "warning"))
	)

	run_case("the_cooldown_stops_a_second_move_against_the_same_target", func():
		_fresh()
		_raid_ready("firm", -50)
		for day in range(1, 1 + _cooldown()):
			_escalate_on(day)
		assert_eq(_queued().size(), 0, "warning on day 1, then cooling")
		_escalate_on(1 + _cooldown())
		assert_eq(_queued().size(), 1, "first raid once the warning's cooldown ends")
		GameState.state["factionEscalation"]["queuedRaids"] = []
		for day in range(2 + _cooldown(), 1 + 2 * _cooldown()):
			_escalate_on(day)
		assert_eq(_queued().size(), 0, "no second move inside the cooldown")
		_escalate_on(1 + 2 * _cooldown())
		assert_eq(_queued().size(), 1)
	)

	run_case("every_faction_warns_then_moves_in_the_market_before_it_raids", func():
		_fresh()
		for faction_id in FACTION_IDS:
			var raid: int = GameData.FACTIONS[faction_id]["raidThreshold"]
			assert_true(FactionAI.warning_line(faction_id) > FactionAI.market_line(faction_id), "%s warning above market" % faction_id)
			assert_true(FactionAI.market_line(faction_id) > raid, "%s market above raid" % faction_id)
			Factions.adjust_player_relation(faction_id, FactionAI.warning_line(faction_id) - 1 - _player_relation(faction_id))
			assert_eq(FactionAI.band(faction_id, "player"), FactionAI.BAND_WARNING, "%s just below its warning line" % faction_id)
			Factions.adjust_player_relation(faction_id, FactionAI.market_line(faction_id) - 1 - _player_relation(faction_id))
			assert_eq(FactionAI.band(faction_id, "player"), FactionAI.BAND_MARKET, "%s just below its market line" % faction_id)
			Factions.adjust_player_relation(faction_id, raid - _player_relation(faction_id))
			assert_eq(FactionAI.band(faction_id, "player"), FactionAI.BAND_MARKET, "%s at its raidThreshold" % faction_id)
	)

	run_case("the_raid_rung_opens_below_raid_threshold_or_at_hostile", func():
		_fresh()
		for faction_id in FACTION_IDS:
			var threshold: int = GameData.FACTIONS[faction_id]["raidThreshold"]
			Factions.adjust_player_relation(faction_id, threshold - _player_relation(faction_id))
			assert_true(FactionAI.band(faction_id, "player") != FactionAI.BAND_RAID, "%s at its raidThreshold" % faction_id)
			Factions.adjust_player_relation(faction_id, -1)
			assert_eq(FactionAI.band(faction_id, "player"), FactionAI.BAND_RAID, "%s just below" % faction_id)
		Factions.adjust_player_relation("guild", 20 - _player_relation("guild"))
		GameState.state["factionStances"]["player"]["guild"]["stance"] = FactionAI.HOSTILE
		assert_eq(FactionAI.band("guild", "player"), FactionAI.BAND_RAID, "Hostile stance opens it too")
	)

	run_case("only_the_raid_band_queues_a_vein_raid", func():
		_fresh()
		_raid_ready("collective", -20)
		_under_pressure("collective")
		_target_entry("collective")["warnedBand"] = FactionAI.BAND_MARKET
		for ore_type in GameData.ORE_TYPES:
			FactionSim.add_ore("firm", ore_type, 100000)  # no Firm shortfall steal on pv
		for day in range(1, 30):
			_escalate_on(day)
		assert_eq(_queued().size(), 0, "market band: no raid")
		Factions.adjust_player_relation("collective", -45)
		_escalate_on(30)
		assert_eq(_queued().size(), 0, "raid band entered: warning first")
		_escalate_on(30 + _cooldown())
		assert_eq(_queued().size(), 1)
		assert_eq(_queued()[0]["attackerId"], "collective")
	)

	run_case("a_faction_that_cannot_afford_the_move_does_not_raid", func():
		_fresh()
		_raid_ready("firm", -50)
		_target_entry("firm")["warnedBand"] = FactionAI.BAND_RAID
		GameState.state["factions"]["firm"]["resources"] = int(GameData.FACTION_ESCALATION["moveCosts"]["veinRaid"]) - 1
		_escalate_on(1)
		assert_eq(_queued().size(), 0)
		GameState.state["factions"]["firm"]["resources"] = 10000
		_escalate_on(1)
		assert_eq(_queued().size(), 1)
		assert_eq(GameState.state["factions"]["firm"]["resources"], 10000 - int(GameData.FACTION_ESCALATION["moveCosts"]["veinRaid"]), "move cost paid")
	)

	run_case("a_queued_raid_resolves_on_the_next_rollover_and_is_reported", func():
		_fresh()
		_raid_ready("firm", -80)
		_target_entry("firm")["warnedBand"] = FactionAI.BAND_RAID
		TimeSystem.daily_tick()
		assert_eq(_queued().size(), 1, "decided today")
		assert_eq(_queued()[0]["targetId"], "player")
		assert_true(FactionAI.moves_against_player().is_empty(), "not resolved yet")
		TimeSystem.daily_tick()
		assert_eq(_queued().size(), 0, "drained by the raid step; the cooldown holds today's decision")
		var moves := FactionAI.moves_against_player()
		assert_eq(moves.size(), 1, "one move against you")
		assert_eq(moves[0]["factionId"], "firm", "actor named")
		assert_eq(moves[0]["move"], FactionAI.MOVE_VEIN_RAID)
		assert_true(GameState.state["messages"].has("lusk"), "key member sends it")
		assert_eq(_explainer_count(), 1, "Archie explains the first raid")
	)

	run_case("among_equal_candidates_the_raid_pick_prefers_the_attackers_primary_then_secondary_ore", func():
		_fresh()
		Rng.set_seed(2201)
		assert_eq(Intel.meter("firm", "player"), 0, "blind: every vein scores alike")
		Fixtures.seed_vein("pv_time", 60, "time")
		Fixtures.seed_vein("pv_life", 60, "life")
		assert_eq(FactionAI._vein_raid_candidate("firm", "player")["veinId"], "pv_life", "secondary beats an off-ore vein")
		Fixtures.seed_vein("pv_physics", 60, "physics")
		assert_eq(FactionAI._vein_raid_candidate("firm", "player")["veinId"], "pv_physics", "primary beats secondary")
		assert_eq(FactionAI.raid_bias("firm", "time"), 1.0, "no bias off its ores")
	)

	run_case("the_firm_short_of_an_ore_for_n_days_queues_a_steal_on_a_vein_of_it_at_neutral", func():
		var ore_type := _shortfall_ready()
		assert_eq(FactionAI.player_stance("firm"), FactionAI.NEUTRAL)
		var days: int = GameData.FACTION_ESCALATION["shortfallSteal"]["days"]
		for day in range(1, days):
			_escalate_on(day)
		assert_eq(_steals().size(), 0, "not yet a full run")
		_escalate_on(days)
		assert_eq(_steals().size(), 1, "a full run: steal queued")
		assert_eq(_steals()[0]["targetId"], "player")
		assert_eq(_steals()[0]["veinId"], "pv_short", "a vein of the short ore (%s)" % ore_type)
		assert_eq(GameState.state["factions"]["firm"]["resources"], 10000 - int(GameData.FACTION_ESCALATION["moveCosts"]["shortfallSteal"]), "move cost paid")
		assert_eq(FactionAI.shortfall_days("firm", ore_type), 0, "the run restarts")
	)

	run_case("the_firm_never_shortfall_steals_from_a_partner", func():
		_shortfall_ready()
		GameState.state["factionStances"]["player"]["firm"]["stance"] = FactionAI.PARTNER
		for day in range(1, int(GameData.FACTION_ESCALATION["shortfallSteal"]["days"]) * 3):
			_escalate_on(day)
		assert_eq(_steals().size(), 0)
	)

	run_case("a_queued_shortfall_steal_resolves_as_a_hostile_act_and_is_reported", func():
		_shortfall_ready()
		FactionAI._queue_shortfall_steal("firm", { "targetId": "player", "veinId": "pv_short", "siteId": "site_pv_short" })
		Raiding.apply_raid_resolution()
		assert_eq(FactionAI.moves_against_player()[0]["move"], FactionAI.MOVE_SHORTFALL_STEAL)
		assert_eq(int(GameState.state["factionWar"]["lastHostile"][FactionAI.war_key("firm", "player")]), int(GameState.state["world"]["day"]), "a hostile act")
	)

	run_case("a_hostile_faction_with_location_intel_raids_a_rivals_stockpile_over_the_rollover", func():
		_stockpile_raid_ready()
		Rng.set_seed(1818)
		TimeSystem.daily_tick()
		var queued := _queued().filter(func(e: Dictionary) -> bool: return e.get("move", "") == FactionAI.MOVE_STOCKPILE_RAID)
		assert_eq(queued.size(), 1, "the stockpile raid is queued today")
		assert_eq([queued[0]["attackerId"], queued[0]["targetId"]], ["firm", "guild"])
		var district: String = GameData.DISTRICTS[Raiding.stockpile_district("guild")]["name"]
		FactionSim.set_stockpile_guards("guild", 0)
		var stockpile: Dictionary = GameState.state["factions"]["guild"]["stockpile"]
		TimeSystem.daily_tick()
		assert_true(_log_texts("firm").has(GameData.FACTION_ESCALATION["log"]["stockpileRaid"]["attackerHit"] % [GameData.FACTIONS["guild"]["shortName"], district]), "the haul is logged")
		var headline: String = GameData.FACTION_ESCALATION["headlines"]["stockpileRaid"] % [GameData.FACTIONS["firm"]["shortName"], GameData.FACTIONS["guild"]["shortName"], district]
		assert_true(Barometer.headlines().any(func(h: Dictionary) -> bool: return h["text"] == headline), "a haul worth the headline moved")
		assert_true(not is_same(GameState.state["factions"]["guild"]["stockpile"], stockpile), "the stockpile relocated")
		assert_true(FactionAI.at_war("firm", "guild"), "the raid starts the war")
		GameData.FACTION_RIVALRY = false
	)

	run_case("a_faction_stockpile_raid_moves_holdings_relocates_and_extends_the_war", func():
		_stockpile_raid_ready()
		var recipe_key: String = GameData.RECIPES.keys()[0]
		FactionSim.add_item("guild", recipe_key, 2, 10)
		FactionAI.note_hostile_act("firm", "guild")
		GameState.state["world"]["day"] = 5
		var district_id := Raiding.stockpile_district("guild")
		var firm_time := FactionSim.ore_held("firm", "time")
		var firm_items := FactionSim.item_held("firm", recipe_key)
		var firm_tier_2 := int(GameState.state["factions"]["firm"]["holdings"]["items"].get(recipe_key, {}).get("2", 0))
		Raiding.resolve_faction_stockpile_raid("firm", "guild")
		var share := float(GameData.STOCKPILE_RAID["stashLootShare"])
		var stolen := floori(1000 * share)
		assert_eq(FactionSim.ore_held("guild", "time"), 1000 - stolen, "stash intel takes the stash share")
		assert_eq(FactionSim.ore_held("firm", "time"), firm_time + stolen, "the ore goes to the raider")
		assert_eq(FactionSim.item_held("firm", recipe_key), firm_items + floori(10 * share), "items too, at their tiers")
		assert_eq(int(GameState.state["factions"]["firm"]["holdings"]["items"][recipe_key].get("2", 0)), firm_tier_2 + floori(10 * share))
		assert_true(Intel.meter("firm", "guild") < Intel.level_at(Intel.STOCKPILE_LOCATION), "relocation drops the raider below location")
		assert_eq(int(GameState.state["factionWar"]["lastHostile"][FactionAI.war_key("firm", "guild")]), 5, "the war clock restarts")
		assert_eq(Barometer.headlines()[0]["text"], GameData.FACTION_ESCALATION["headlines"]["stockpileRaid"] % [
			GameData.FACTIONS["firm"]["shortName"], GameData.FACTIONS["guild"]["shortName"], GameData.DISTRICTS[district_id]["name"],
		], "a big haul makes the Ticker")
		GameData.FACTION_RIVALRY = false
	)

	run_case("a_faction_stockpile_raid_costs_the_pair_its_pair_relation_hit", func():
		_stockpile_raid_ready()
		_set_pair("firm", "guild", -40)
		Raiding.resolve_faction_stockpile_raid("firm", "guild")
		assert_eq(Factions.get_relation("firm", "guild"), -40 + int(GameData.STOCKPILE_RAID["pairRelationHit"]))
		GameData.FACTION_RIVALRY = false
	)

	run_case("a_small_stockpile_haul_makes_no_headline", func():
		_stockpile_raid_ready()
		FactionSim.take_ore("guild", "time", 1000)
		FactionSim.add_ore("guild", "time", 10)
		Raiding.resolve_faction_stockpile_raid("firm", "guild")
		assert_eq(Barometer.headlines(), [])
		GameData.FACTION_RIVALRY = false
	)

	run_case("with_faction_rivalry_off_no_faction_raids_a_rivals_stockpile", func():
		_stockpile_raid_ready()
		GameData.FACTION_RIVALRY = false
		assert_eq(FactionAI._move_candidate("firm", "guild", FactionAI.MOVE_STOCKPILE_RAID), {}, "the rung stays shut")
		GameState.state["factionEscalation"]["queuedRaids"].append({ "attackerId": "firm", "targetId": "guild", "move": FactionAI.MOVE_STOCKPILE_RAID })
		Factions.apply_rivalry_resolution()
		assert_eq(FactionSim.ore_held("guild", "time"), 1000, "a queued raid from before the switch does nothing")
		assert_eq(_queued(), [], "and is drained")
	)

	run_case("the_stockpile_raid_rung_is_never_picked_against_the_player", func():
		_fresh()
		_raid_ready("firm", -80)
		GameData.FACTION_RIVALRY = true
		GameState.state["player"]["veins"] = []
		Intel.raise("firm", "player", int(GameData.INTEL["max"]))
		assert_eq(FactionAI._move_candidate("firm", "player", FactionAI.MOVE_STOCKPILE_RAID), {})
		_target_entry("firm")["warnedBand"] = FactionAI.BAND_RAID
		_escalate_on(1)
		assert_eq(_queued(), [], "no raid queued against the player")
		GameData.FACTION_RIVALRY = false
	)

	run_case("archies_explainer_fires_once_per_move_type", func():
		_fresh()
		var vein := Fixtures.seed_vein("pv", 60)
		for i in 2:
			FactionAI.report_player_move("firm", FactionAI.MOVE_VEIN_RAID, vein["district"], i == 0)
		assert_eq(_explainer_count(), 1)
		assert_eq(FactionAI.moves_against_player().size(), 2)
	)

	run_case("the_collective_firm_pair_makes_no_moves_until_the_questline_completes", func():
		_fresh()
		GameData.FACTION_RIVALRY = true
		Fixtures.seed_faction_vein("fv_c", 60, "collective")
		GameState.state["factions"]["firm"]["resources"] = 10000
		FactionAI._target_entry("firm", "collective")["warnedBand"] = FactionAI.BAND_RAID
		for day in range(1, 20):
			_escalate_on(day)
		assert_eq(_queued().size(), 0, "held pair")
		GameState.state["flags"]["colA2Complete"] = true
		_escalate_on(20)
		assert_eq(_queued().size(), 1, "joins once the questline ends")
		assert_eq(_queued()[0]["targetId"], "collective")
		GameData.FACTION_RIVALRY = false
	)

	run_case("faction_vs_faction_raids_stay_off_while_factionRivalry_is_off", func():
		_fresh()
		Fixtures.seed_faction_vein("fv_g", 60, "guild")
		_set_pair("firm", "guild", -60)
		GameState.state["factions"]["firm"]["resources"] = 10000
		FactionAI._target_entry("firm", "guild")["warnedBand"] = FactionAI.BAND_RAID
		_escalate_on(1)
		assert_eq(_queued().size(), 0)
	)

	run_case("a_firm_flood_records_supply_annotates_lowers_the_price_and_costs_the_firm", func():
		_market_fresh(5)
		Shares.record_ore("player", "time", 100)
		_move_ready("firm", -35)
		_holdings("firm")["time"] = 200
		var qty: int = int(GameData.FACTION_ESCALATION["flood"]["qty"])
		var value: int = Market.line_total("ore", Market.quote("ore", "time"), qty)
		var untouched: Dictionary = GameState.deep_copy(GameState.state["market"])
		Market.daily_reprice()
		var control_price := Market.quote("ore", "time")
		GameState.state["market"] = untouched
		FactionAI.apply_escalation()
		assert_eq(int(_holdings("firm")["time"]), 200 - qty, "ore sold off")
		assert_eq(int(GameState.state["market"]["supply"]["ore"]["time"]["firm"]), qty, "recorded as Firm supply")
		var gained: int = int(GameState.state["factions"]["firm"]["resources"]) - 10000
		assert_true(gained > 0 and gained < value, "sold below value: %d of %d" % [gained, value])
		Market.daily_reprice()
		assert_true(Market.quote("ore", "time") < control_price, "flood lowers the reprice")
		var floods: Array = Market.annotations_for("ore", "time").filter(func(n: Dictionary) -> bool: return n["kind"] == "flood")
		assert_eq(floods.size(), 1, "one flood annotation")
		assert_eq(floods[0]["source"], "firm", "named for the Firm")
		assert_eq(floods[0]["value"], qty)
		var moves := FactionAI.moves_against_player()
		assert_eq(moves[0]["move"], FactionAI.MOVE_FLOOD)
		assert_eq(_last_message("lusk"), GameData.FACTION_ESCALATION["moveLines"]["firm"]["flood"] % "time")
		assert_true(Barometer.headlines().is_empty(), "a flood on the player is no headline")
	)

	run_case("withhold_stops_the_faction_selling_that_ore_for_the_duration", func():
		_market_fresh(5)
		Shares.record_craft("player", { "life": 50 })
		_move_ready("firm", -35)
		_holdings("firm")["life"] = 5000
		FactionSim.trade()
		assert_true(_firm_sold("life"), "control: the Firm sells its surplus life")
		_market_fresh(5)
		Shares.record_craft("player", { "life": 50 })
		_move_ready("firm", -35)
		_holdings("firm")["life"] = 5000
		FactionAI.apply_escalation()
		assert_eq(FactionAI.moves_against_player()[0]["move"], FactionAI.MOVE_WITHHOLD)
		assert_eq(int(GameState.state["factions"]["firm"]["resources"]), 10000 - int(GameData.FACTION_ESCALATION["moveCosts"]["withhold"]), "cost paid")
		var days: int = int(GameData.FACTION_ESCALATION["withhold"]["days"])
		for day in range(6, 6 + days):
			GameState.state["world"]["day"] = day
			FactionSim.trade()
			assert_true(not _firm_sold("life"), "withheld on day %d" % day)
			GameState.state["market"]["supply"] = { "ore": {}, "consumable": {} }
		GameState.state["world"]["day"] = 6 + days
		FactionSim.trade()
		assert_true(_firm_sold("life"), "selling again once it lapses")
	)

	# §Floor: a broke faction's menu is filtered to moves it can afford.
	run_case("a_broke_faction_picks_only_affordable_moves", func():
		for broke in [false, true]:
			_market_fresh(5)
			Shares.record_ore("player", "time", 100)
			Shares.record_craft("player", { "life": 50 })
			_move_ready("firm", -35)
			_holdings("firm")["time"] = 200
			_holdings("firm")["life"] = 5000
			if broke:
				GameState.state["factions"]["firm"]["resources"] = 0
			FactionAI.apply_escalation()
			var moves := FactionAI.moves_against_player()
			assert_eq(moves.size(), 1, "one move (broke=%s)" % broke)
			if broke:
				assert_eq(moves[0]["move"], FactionAI.MOVE_FLOOD, "broke: the free flood, not the costlier withhold")
				assert_true(int(GameState.state["factions"]["firm"]["resources"]) >= 0, "never overspends")
			else:
				assert_eq(moves[0]["move"], FactionAI.MOVE_WITHHOLD, "funded: withhold does the most damage")
	)

	run_case("outbid_claims_a_site_the_player_found_and_tells_the_player", func():
		_market_fresh(5)
		var site := Fixtures.site("site_found", "life", "rich")
		GameState.state["world"]["sites"].append(site)
		_move_ready("firm", -35)
		FactionAI.apply_escalation()
		assert_true(site["factionVein"] != null, "site claimed")
		assert_eq(site["factionVein"]["factionId"], "firm")
		assert_eq(int(GameState.state["factions"]["firm"]["resources"]), 10000 - int(GameData.FACTION_ESCALATION["moveCosts"]["outbid"]))
		var district_name: String = GameData.DISTRICTS[site["district"]]["name"]
		assert_eq(_last_message("lusk"), GameData.FACTION_ESCALATION["moveLines"]["firm"]["outbid"] % district_name)
		assert_eq(FactionAI.moves_against_player()[0]["move"], FactionAI.MOVE_OUTBID)
		assert_eq(_explainer_count(FactionAI.MOVE_OUTBID), 1, "Archie explains the first outbid")
	)

	run_case("market_moves_wait_for_the_band_and_the_cash", func():
		_market_fresh(5)
		var site := Fixtures.site("site_found", "life", "rich")
		GameState.state["world"]["sites"].append(site)
		_move_ready("collective", FactionAI.warning_line("collective") - 1)
		assert_eq(FactionAI.band("collective", "player"), FactionAI.BAND_WARNING)
		FactionAI.apply_escalation()
		assert_eq(site["factionVein"], null, "warning band: no market move")
		_move_ready("collective", FactionAI.market_line("collective") - 1)
		assert_eq(FactionAI.band("collective", "player"), FactionAI.BAND_MARKET)
		GameState.state["factions"]["collective"]["resources"] = int(GameData.FACTION_ESCALATION["moveCosts"]["outbid"]) - 1
		FactionAI.apply_escalation()
		assert_eq(site["factionVein"], null, "market band but can't afford it")
		GameState.state["factions"]["collective"]["resources"] = 10000
		FactionAI.apply_escalation()
		assert_eq(site["factionVein"]["factionId"], "collective", "market band and funded")
	)

	run_case("a_faction_flood_on_a_faction_is_a_headline_and_outbid_is_player_only", func():
		_market_fresh(5)
		Shares.record_ore("guild", "time", 100)
		GameState.state["world"]["sites"].append(Fixtures.site("site_found", "life", "rich"))
		_set_pair("firm", "guild", -60)
		GameState.state["factions"]["firm"]["resources"] = 10000
		FactionAI._target_entry("firm", "guild")["warnedBand"] = FactionAI.BAND_RAID
		_holdings("firm")["time"] = 200
		FactionAI.apply_escalation()
		var ore_name: String = GameData.ORE_TYPES["time"]["name"]
		var headline: String = GameData.FACTION_ESCALATION["headlines"]["flood"] % ["Firm", ore_name, "The Guild"]
		assert_eq(Barometer.headlines()[0]["text"], headline)
		assert_true(_log_texts("guild").has(GameData.FACTION_ESCALATION["log"]["flood"]["defender"] % ["Firm", ore_name]), "logged on the target")
		assert_eq(GameState.state["world"]["sites"][0]["factionVein"], null, "no outbid against a faction")
		assert_true(FactionAI.moves_against_player().is_empty())
	)

	run_case("a_conclave_undercut_hits_the_players_top_seller_of_the_week_and_lowers_its_price", func():
		_market_fresh(3)
		GameState.state["player"]["cash"] = 100000
		Market.record_supply("ore", "physics", 80, "player")
		Market.daily_reprice()
		GameState.state["world"]["day"] = 5
		Market.record_supply("ore", "time", 30, "player")
		_move_ready("conclave", -35)
		_holdings("conclave")["physics"] = 500
		_holdings("conclave")["time"] = 500
		var qty: int = int(GameData.FACTION_ESCALATION["undercut"]["qty"]["ore"])
		var value: int = Market.line_total("ore", Market.quote("ore", "physics"), qty)
		var untouched: Dictionary = GameState.deep_copy(GameState.state["market"])
		Market.daily_reprice()
		var control_price := Market.quote("ore", "physics")
		GameState.state["market"] = untouched
		FactionAI.apply_escalation()
		assert_eq(FactionAI.moves_against_player()[0]["move"], FactionAI.MOVE_UNDERCUT)
		assert_eq(int(_holdings("conclave")["physics"]), 500 - qty, "stock sold")
		assert_eq(int(GameState.state["market"]["supply"]["ore"]["physics"]["conclave"]), qty, "recorded as Conclave supply")
		var gained: int = int(GameState.state["factions"]["conclave"]["resources"]) - 10000
		assert_true(gained > 0 and gained < value, "sold under the price: %d of %d" % [gained, value])
		Market.daily_reprice()
		assert_true(Market.quote("ore", "physics") < control_price, "undercut lowers the reprice")
		var notes: Array = Market.annotations_for("ore", "physics")
		var undercuts: Array = notes.filter(func(n: Dictionary) -> bool: return n["kind"] == "undercut")
		assert_eq(undercuts.size(), 1, "one undercut annotation")
		assert_eq(undercuts[0]["source"], "conclave", "named for the Conclave")
		assert_eq(undercuts[0]["value"], qty)
		assert_true(notes.filter(func(n: Dictionary) -> bool: return n["kind"] == "dump" and n["source"] == "conclave").is_empty(), "not also a dump")
		var ore_name: String = GameData.ORE_TYPES["physics"]["name"]
		assert_eq(_last_message(KeyMembers.speaker_for("conclave")), GameData.FACTION_ESCALATION["moveLines"]["conclave"]["undercut"] % ore_name)
		assert_eq(_explainer_count(FactionAI.MOVE_UNDERCUT), 1)
	)

	run_case("a_conclave_deny_buys_up_what_the_player_needs_and_holds_it", func():
		_market_fresh(5)
		GameState.state["player"]["cash"] = 100000
		Shares.record_craft("player", { "life": 50 })
		_move_ready("conclave", -35)
		var held_before: int = FactionSim.ore_held("conclave", "life")
		var qty: int = mini(int(GameData.FACTION_ESCALATION["deny"]["qty"]["ore"]), Market.affordable_qty("ore", Market.quote("ore", "life"), 10000))
		var untouched: Dictionary = GameState.deep_copy(GameState.state["market"])
		Market.daily_reprice()
		var control_price := Market.quote("ore", "life")
		var control_stock := int(GameState.state["market"]["goods"]["ore"]["life"]["stock"])
		GameState.state["market"] = untouched
		FactionAI.apply_escalation()
		assert_eq(FactionAI.moves_against_player()[0]["move"], FactionAI.MOVE_DENY)
		assert_true(qty > 0, "the Conclave can afford some")
		assert_eq(FactionSim.ore_held("conclave", "life"), held_before + qty, "holdings rise")
		assert_eq(int(GameState.state["market"]["demand"]["ore"]["life"]["conclave"]), qty, "recorded as Conclave demand")
		assert_eq(int(GameState.state["factions"]["conclave"]["resources"]), 10000 - Market.line_total("ore", Market.quote("ore", "life"), qty), "paid at the quote")
		assert_true(FactionAI.is_withholding("conclave", "ore", "life"), "held, not resold")
		Market.daily_reprice()
		assert_true(Market.quote("ore", "life") > control_price, "deny raises the reprice")
		assert_true(int(GameState.state["market"]["goods"]["ore"]["life"]["stock"]) < control_stock, "and thins the stock")
		var notes: Array = Market.annotations_for("ore", "life")
		var denials: Array = notes.filter(func(n: Dictionary) -> bool: return n["kind"] == "deny")
		assert_eq(denials.size(), 1, "one deny annotation")
		assert_eq(denials[0]["source"], "conclave")
		assert_eq(denials[0]["value"], qty)
		assert_true(notes.filter(func(n: Dictionary) -> bool: return n["kind"] == "buy" and n["source"] == "conclave").is_empty(), "not also a buy")
		var ore_name: String = GameData.ORE_TYPES["life"]["name"]
		assert_eq(_last_message(KeyMembers.speaker_for("conclave")), GameData.FACTION_ESCALATION["moveLines"]["conclave"]["denyGoods"] % ore_name)
		GameState.state["world"]["day"] = 6
		FactionSim.trade()
		assert_true(not GameState.state["market"]["supply"]["ore"].get("life", {}).has("conclave"), "denied stock isn't sold back")
	)

	run_case("a_conclave_move_on_a_faction_is_logged_on_both_sides", func():
		_market_fresh(5)
		Shares.record_craft("guild", { "fate": 50 })
		_set_pair("conclave", "guild", -60)
		GameState.state["factions"]["conclave"]["resources"] = 10000
		FactionAI._target_entry("conclave", "guild")["warnedBand"] = FactionAI.BAND_RAID
		FactionAI.apply_escalation()
		var denied: Array = FactionAI._withholds().filter(func(e: Dictionary) -> bool: return e["factionId"] == "conclave" and e["targetId"] == "guild")
		assert_eq(denied.size(), 1, "the Conclave denies the Guild something")
		var entry: Dictionary = denied[0]
		var good_name: String = GameData.ORE_TYPES[entry["good"]]["name"] if entry["kind"] == "ore" else GameData.RECIPES[entry["good"]]["name"]
		var log_cfg: Dictionary = GameData.FACTION_ESCALATION["log"][FactionAI.MOVE_DENY]
		assert_true(_log_texts("guild").has(log_cfg["defender"] % [GameData.FACTIONS["conclave"]["shortName"], good_name]), "logged on the target")
		assert_true(_log_texts("conclave").has(log_cfg["attacker"] % [good_name, GameData.FACTIONS["guild"]["shortName"]]), "logged on the Conclave")
	)

	run_case("the_conclave_has_a_raid_rung_only_when_its_raid_chance_rolls", func():
		_market_fresh(5)
		GameData.FACTION_RIVALRY = true
		var chances: Dictionary = GameData.FACTION_ESCALATION["raidChance"]
		chances["conclave"] = 0.0
		Fixtures.seed_vein("pv", 60)
		Fixtures.seed_faction_vein("fv_g", 60, "guild")
		Factions.adjust_player_relation("conclave", -100 - _player_relation("conclave"))
		_set_pair("conclave", "guild", -100)
		for day in range(5, 40):
			GameState.state["factions"]["conclave"]["resources"] = 100000
			_escalate_on(day)
		assert_true(_queued().filter(func(e: Dictionary) -> bool: return e["attackerId"] == "conclave").is_empty(), "no Conclave raids at chance 0")
		assert_true(FactionAI._open_moves("conclave", FactionAI.BAND_RAID).filter(func(m: String) -> bool: return m == FactionAI.MOVE_VEIN_RAID).is_empty(), "no raid rung at chance 0")
		chances["conclave"] = 1.0
		assert_true(FactionAI._open_moves("conclave", FactionAI.BAND_RAID).has(FactionAI.MOVE_VEIN_RAID), "raid rung at chance 1")
		chances["conclave"] = 0.2
		GameData.FACTION_RIVALRY = false
	)

	run_case("a_poached_renewal_the_player_matches_stays_at_the_matched_price", func():
		var harass_menu := _mute_harass("crafter")
		_market_fresh(5)
		var offer := _renewal("firm")
		_move_ready("guild", -55)
		FactionAI.apply_escalation()
		assert_eq(FactionAI.moves_against_player()[0]["move"], FactionAI.MOVE_POACH)
		assert_eq(offer["poach"]["factionId"], "guild")
		var rival_price: int = int(offer["poach"]["payment"])
		assert_true(rival_price < int(offer["quote"]["payment"]), "the rival undercuts")
		assert_true(not Offers.accept_offer(offer["id"])["ok"], "can't accept at the old price")
		var result := Offers.match_poach(offer["id"])
		assert_true(result["ok"], "matched")
		assert_eq(int(result["contract"]["signedQuote"]["payment"]), rival_price, "signed at the matched price")
		assert_eq(result["contract"]["counterparty"], "firm", "the buyer stays")
		_restore_harass("crafter", harass_menu)
	)

	run_case("an_unmatched_poached_renewal_lapses_to_the_rival", func():
		var harass_menu := _mute_harass("crafter")
		_market_fresh(5)
		var offer := _renewal("firm")
		_move_ready("guild", -55)
		FactionAI.apply_escalation()
		GameState.state["world"]["day"] = int(offer["expiresDay"])
		Offers.expire_pending_offers()
		assert_true(Offers.pending_offers().is_empty(), "the renewal is gone")
		assert_true(Offers.active_contracts().is_empty())
		var lapsed: String = GameData.FACTION_ESCALATION["log"]["poach"]["lapsed"] % "Firm"
		assert_true(_log_texts("guild").has(lapsed), "the Guild took the buyer")
		_restore_harass("crafter", harass_menu)
	)

	run_case("poach_is_skipped_between_factions", func():
		_market_fresh(5)
		var offer := _renewal("collective")
		_set_pair("guild", "firm", -60)
		GameState.state["factions"]["guild"]["resources"] = 10000
		FactionAI._target_entry("guild", "firm")["warnedBand"] = FactionAI.BAND_RAID
		FactionAI.apply_escalation()
		assert_true(not offer.has("poach"), "no poach against a faction")
		assert_true(FactionAI.moves_against_player().is_empty())
	)

	run_case("withhold_items_removes_the_item_from_the_guild_for_sale_stock_for_the_duration", func():
		_market_fresh(5)
		_owe_item("timePearl")
		FactionSim.add_item("guild", "timePearl", 1, 10)
		var stock := FactionSim.for_sale("guild", "consumable", "timePearl")
		assert_true(stock >= 10, "control: on sale")
		_move_ready("guild", -55)
		FactionAI.apply_escalation()
		assert_eq(FactionAI.moves_against_player()[0]["move"], FactionAI.MOVE_WITHHOLD_ITEMS)
		var item_name: String = GameData.RECIPES["timePearl"]["name"]
		assert_eq(_last_message("ingram"), GameData.FACTION_ESCALATION["moveLines"]["guild"]["withholdItems"] % item_name)
		var days: int = int(GameData.FACTION_ESCALATION["withhold"]["days"])
		for day in range(5, 6 + days):
			GameState.state["world"]["day"] = day
			assert_eq(FactionSim.for_sale("guild", "consumable", "timePearl"), 0, "withheld on day %d" % day)
		GameState.state["world"]["day"] = 6 + days
		assert_eq(FactionSim.for_sale("guild", "consumable", "timePearl"), stock, "back on sale once it lapses")
	)

	run_case("a_lowball_buyout_is_below_the_quote_and_accepting_sells_the_vein", func():
		var harass_menu := _mute_harass("crafter")
		_market_fresh(5)
		var vein := Fixtures.seed_vein("pv", 60)
		GameState.state["player"]["cash"] = 100
		var quote := VeinTrade.quote(vein)
		_move_ready("guild", -55)
		GameState.state["factions"]["guild"]["resources"] = quote * 2
		FactionAI.apply_escalation()
		var pending := Messages.pending_for("ingram")
		assert_eq(pending.size(), 1, "an actionable message")
		assert_eq(pending[0]["kind"], FactionAI.LOWBALL_KIND)
		var price: int = int(pending[0]["payload"]["price"])
		assert_true(price > 0 and price < quote, "below the quote: %d of %d" % [price, quote])
		var result := FactionAI.accept_lowball(pending[0]["id"])
		assert_true(result["ok"], "sold")
		assert_true(GameState.state["player"]["veins"].is_empty(), "the vein is gone")
		assert_eq(Sites.find_site("site_pv")["factionVein"]["factionId"], "guild", "the Guild has it")
		assert_eq(int(GameState.state["player"]["cash"]), 100 + price, "paid")
		assert_eq(int(GameState.state["factions"]["guild"]["resources"]), quote * 2 - price, "from the Guild's cash")
		assert_true(Messages.pending_for("ingram").is_empty(), "resolved")
		_restore_harass("crafter", harass_menu)
	)

	run_case("lowball_waits_for_a_squeeze_and_a_lost_vein_counts", func():
		var harass_menu := _mute_harass("crafter")
		_market_fresh(5)
		Fixtures.seed_vein("pv", 60)
		GameState.state["player"]["cash"] = 100000
		_move_ready("guild", -55)
		GameState.state["factions"]["guild"]["resources"] = 1000000
		FactionAI.apply_escalation()
		assert_true(Messages.pending_for("ingram").is_empty(), "flush player: no lowball")
		FactionAI.note_player_vein_lost()
		_target_entry("guild")["lastMoveDay"] = -1
		FactionAI.apply_escalation()
		assert_eq(Messages.pending_for("ingram").size(), 1, "just lost a vein: lowball")
		GameState.state["world"]["day"] = 5 + int(GameData.FACTION_ESCALATION["lowball"]["expiryDays"]) + 1
		_target_entry("guild")["lastMoveDay"] = GameState.state["world"]["day"]
		FactionAI.apply_escalation()
		assert_true(Messages.pending_for("ingram").is_empty(), "an unanswered lowball lapses")
		_restore_harass("crafter", harass_menu)
	)

	run_case("a_spike_held_for_the_run_gets_a_conclave_sell_at_a_loss", func():
		_stabiliser_fresh()
		_holdings("conclave")["physics"] = 500
		_stock("ore", "physics", 180)
		GameState.state["factions"]["conclave"]["resources"] = 10000
		var price: int = _hold_quote("ore", "physics", 1.5)
		var qty: int = int(_stabiliser()["qty"]["ore"])
		_stabilise_days(_run_days() - 1)
		assert_eq(int(_holdings("conclave")["physics"]), 500, "no trade before the run completes")
		assert_eq(FactionAI.stabiliser_run("ore", "physics"), _run_days() - 1)
		_stabilise_days(1)
		assert_eq(int(_holdings("conclave")["physics"]), 500 - qty, "sold into the spike")
		assert_eq(FactionAI.stockpile_held("conclave", "ore", "physics"), 180 - qty, "sold from the stockpile")
		var gained: int = int(GameState.state["factions"]["conclave"]["resources"]) - 10000
		var value: int = Market.line_total("ore", price, qty)
		assert_true(gained > 0 and gained < value, "sold below value: %d of %d" % [gained, value])
		assert_eq(int(GameState.state["market"]["supply"]["ore"]["physics"]["conclave"]), qty, "recorded as Conclave supply")
		assert_eq(FactionAI.stabiliser_run("ore", "physics"), 0, "run restarts after the trade")
		Market.daily_reprice()
		var notes: Array = Market.annotations_for("ore", "physics").filter(func(n: Dictionary) -> bool: return n["kind"] == "stabiliseSell")
		assert_eq(notes.size(), 1, "one stabiliser annotation")
		assert_eq(notes[0]["source"], "conclave")
		assert_eq(notes[0]["value"], qty)
	)

	run_case("a_crash_held_for_the_run_gets_a_conclave_buy_at_a_loss", func():
		_stabiliser_fresh()
		var qty: int = int(_stabiliser()["qty"]["ore"])
		var start: int = _target("ore")
		_holdings("conclave")["life"] = start
		_stock("ore", "life", start)
		GameState.state["factions"]["conclave"]["resources"] = 100000
		var price: int = _hold_quote("ore", "life", 0.5)
		_stabilise_days(_run_days())
		assert_eq(int(_holdings("conclave")["life"]), start + qty, "bought the crash")
		assert_eq(FactionAI.stockpile_held("conclave", "ore", "life"), start + qty, "into the stockpile, past its target")
		var spent: int = 100000 - int(GameState.state["factions"]["conclave"]["resources"])
		var value: int = Market.line_total("ore", price, qty)
		assert_true(spent > value, "paid over value: %d for %d" % [spent, value])
		assert_eq(int(GameState.state["market"]["demand"]["ore"]["life"]["conclave"]), qty, "recorded as Conclave demand")
		Market.daily_reprice()
		var notes: Array = Market.annotations_for("ore", "life").filter(func(n: Dictionary) -> bool: return n["kind"] == "stabiliseBuy")
		assert_eq(notes.size(), 1, "one stabiliser annotation")
		assert_eq(notes[0]["source"], "conclave")
	)

	run_case("a_short_excursion_triggers_no_conclave_trade", func():
		_stabiliser_fresh()
		_holdings("conclave")["physics"] = 500
		_stock("ore", "physics", _target("ore"))
		GameState.state["factions"]["conclave"]["resources"] = 100000
		_hold_quote("ore", "physics", 1.5)
		_stabilise_days(_run_days() - 1)
		_hold_quote("ore", "physics", 1.1)
		_stabilise_days(1)
		assert_eq(FactionAI.stabiliser_run("ore", "physics"), 0, "back inside the band clears the run")
		_hold_quote("ore", "physics", 1.5)
		_stabilise_days(_run_days() - 1)
		_hold_quote("ore", "physics", 0.5)
		_stabilise_days(_run_days() - 1)
		assert_eq(FactionAI.stabiliser_run("ore", "physics"), 1 - _run_days(), "flipping sides restarts the run")
		assert_eq(int(_holdings("conclave")["physics"]), 500, "nothing sold")
		assert_eq(int(GameState.state["factions"]["conclave"]["resources"]), 100000, "nothing bought")
	)

	run_case("the_rollover_counts_stabiliser_runs_and_they_survive_a_save", func():
		_stabiliser_fresh()
		_hold_quote("ore", "fate", 1.6)
		TimeSystem.daily_tick()
		assert_eq(FactionAI.stabiliser_run("ore", "fate"), 1, "the rollover counts a day beyond the band")
		GameState.state["factionConclave"]["runs"]["ore:fate"] = 2
		assert_true(SaveManager.save_to_slot(STABILISER_SAVE_SLOT)["ok"])
		GameState.reset()
		assert_true(SaveManager.load_from_slot(STABILISER_SAVE_SLOT)["ok"])
		SaveManager.delete_slot(STABILISER_SAVE_SLOT)
		assert_eq(FactionAI.stabiliser_run("ore", "fate"), 2)
		assert_eq(typeof(GameState.state["factionConclave"]["runs"]["ore:fate"]), TYPE_INT)
	)

	run_case("conclave_trading_never_sells_its_stockpile", func():
		_stabiliser_fresh()
		var stock: int = _target("ore")
		_holdings("conclave")["physics"] = stock
		_stock("ore", "physics", stock)
		GameState.state["factions"]["conclave"]["resources"] = 0
		_hold_quote("ore", "physics", 2.0)
		assert_true(2.0 > float(GameData.FACTIONS["conclave"]["trading"]["arbSellMult"]), "above the arbitrage sell line")
		assert_eq(FactionSim.for_sale("conclave", "ore", "physics"), 0, "stockpile is off sale")
		FactionSim.trade()
		assert_eq(int(_holdings("conclave")["physics"]), stock, "surplus selling and arbitrage left it")
		assert_eq(FactionAI.stockpile_held("conclave", "ore", "physics"), stock)
		_holdings("conclave")["physics"] = stock + 40
		assert_eq(FactionSim.for_sale("conclave", "ore", "physics"), 40, "only units above it are for sale")
	)

	run_case("the_stockpile_tops_up_at_or_under_base_within_cap_and_floor", func():
		_stabiliser_fresh()
		var top_up: Dictionary = _stabiliser()["stockpile"]["topUp"]
		var cap: int = int(top_up["dailyCap"]["ore"])
		var floor_cash: int = int(top_up["cashFloor"])
		_holdings("conclave")["physics"] = 0
		GameState.state["factions"]["conclave"]["resources"] = 1000000
		_stabilise_days(1)
		assert_eq(FactionAI.stockpile_held("conclave", "ore", "physics"), 0, "no top-up above base")
		_hold_quote("ore", "physics", 1.0)
		_stabilise_days(1)
		assert_eq(FactionAI.stockpile_held("conclave", "ore", "physics"), cap, "one day's cap at base")
		assert_eq(int(_holdings("conclave")["physics"]), cap)
		assert_eq(int(GameState.state["market"]["demand"]["ore"]["physics"]["conclave"]), cap, "London demand")
		_stabilise_days(ceili(float(_target("ore")) / cap) + 2)
		assert_eq(FactionAI.stockpile_held("conclave", "ore", "physics"), _target("ore"), "stops at the target")
		_hold_quote("ore", "life", 0.9)
		_holdings("conclave")["life"] = 0
		GameState.state["factions"]["conclave"]["resources"] = floor_cash + Market.line_total("ore", Market.quote("ore", "life"), 5)
		_stabilise_days(2)
		assert_eq(FactionAI.stockpile_held("conclave", "ore", "life"), 5, "spends only cash above the floor")
		assert_true(int(GameState.state["factions"]["conclave"]["resources"]) >= floor_cash, "never below the floor")
	)

	run_case("the_stockpile_survives_a_save_and_an_old_save_gets_one", func():
		_stabiliser_fresh()
		_holdings("conclave")["fate"] = 30
		_stock("ore", "fate", 30)
		assert_true(SaveManager.save_to_slot(STABILISER_SAVE_SLOT)["ok"])
		GameState.reset()
		assert_true(SaveManager.load_from_slot(STABILISER_SAVE_SLOT)["ok"])
		SaveManager.delete_slot(STABILISER_SAVE_SLOT)
		assert_eq(typeof(GameState.state["factionConclave"]["stockpile"]["ore:fate"]), TYPE_INT)
		assert_eq(int(GameState.state["factionConclave"]["stockpile"]["ore:fate"]), 30)
		var old: Dictionary = GameState.deep_copy(GameState.state)
		old["factionConclave"].erase("stockpile")
		assert_eq(SaveManager.backfill_defaults(old)["factionConclave"]["stockpile"], {}, "old save backfilled")
	)

	run_case("a_long_war_gets_conclave_deny_and_undercut_on_each_side_scaled_by_weariness", func():
		_squeeze_fresh(40.0, 20.0, _min_war_days())
		FactionAI.squeeze_wars()
		for side in [["firm", "time", 0.4], ["guild", "life", 0.2]]:
			var deny: Dictionary = _conclave_denial(side[0])
			assert_true(not deny.is_empty(), "%s denied" % side[0])
			var want: int = roundi(float(GameData.FACTION_ESCALATION["deny"]["qty"][deny["kind"]]) * side[2])
			assert_eq(int(GameState.state["market"]["demand"][deny["kind"]][deny["good"]]["conclave"]), want, "%s deny scaled" % side[0])
			var cut: int = roundi(float(GameData.FACTION_ESCALATION["undercut"]["qty"]["ore"]) * side[2])
			assert_eq(int(GameState.state["market"]["supply"]["ore"][side[1]]["conclave"]), cut, "%s undercut scaled" % side[0])
		assert_true(_log_texts("firm").has(GameData.FACTION_ESCALATION["log"][FactionAI.MOVE_UNDERCUT]["defender"] % [GameData.FACTIONS["conclave"]["shortName"], GameData.ORE_TYPES["time"]["name"]]), "logged on the side")
	)

	run_case("a_young_war_is_not_squeezed_and_the_squeeze_cools_down", func():
		_squeeze_fresh(40.0, 20.0, _min_war_days() - 1)
		FactionAI.squeeze_wars()
		assert_true(_conclave_denial("firm").is_empty(), "too young")
		assert_eq(GameState.state["factionConclave"]["squeezed"], {})
		GameState.state["world"]["day"] += 1
		FactionAI.squeeze_wars()
		assert_eq(int(GameState.state["factionConclave"]["squeezed"]["firm"]), int(GameState.state["world"]["day"]))
		var withheld: int = FactionAI._withholds().size()
		GameState.state["world"]["day"] += int(GameData.FACTION_CONCLAVE["squeeze"]["cooldownDays"]) - 1
		FactionAI.squeeze_wars()
		assert_eq(FactionAI._withholds().size(), withheld, "cooling: no second squeeze")
	)

	run_case("a_far_wearier_side_is_spared_and_the_fresher_side_takes_the_heavier_squeeze", func():
		_squeeze_fresh(80.0, 20.0, _min_war_days())
		var dominance: Dictionary = GameData.FACTION_CONCLAVE["squeeze"]["dominance"]
		var mult: float = 0.8 * float(dominance["dominantMult"])
		FactionAI.squeeze_wars()
		assert_true(_conclave_denial("firm").is_empty(), "the weary Firm is not denied")
		assert_true(not GameState.state["market"]["supply"]["ore"].get("time", {}).has("conclave"), "nor undercut")
		var deny: Dictionary = _conclave_denial("guild")
		var want: int = roundi(float(GameData.FACTION_ESCALATION["deny"]["qty"][deny["kind"]]) * mult)
		assert_eq(int(GameState.state["market"]["demand"][deny["kind"]][deny["good"]]["conclave"]), want, "the Guild is denied at the Firm's weariness × dominantMult")
		assert_eq(int(GameState.state["market"]["supply"]["ore"]["life"]["conclave"]), roundi(float(GameData.FACTION_ESCALATION["undercut"]["qty"]["ore"]) * mult))
	)

	run_case("the_rollover_squeezes_both_sides_of_a_long_war", func():
		_squeeze_fresh(40.0, 20.0, _min_war_days())
		_live_war("firm", "guild")
		TimeSystem.daily_tick()
		assert_true(FactionAI.at_war("firm", "guild"), "the war survives the rollover")
		for side in ["firm", "guild"]:
			assert_eq(int(GameState.state["factionConclave"]["squeezed"].get(side, -1)), int(GameState.state["world"]["day"]), "%s squeezed" % side)
			assert_true(not _conclave_denial(side).is_empty(), "%s denied" % side)
	)

	run_case("the_rollover_spares_a_far_wearier_side", func():
		_squeeze_fresh(80.0, 20.0, _min_war_days())
		_live_war("firm", "guild")
		TimeSystem.daily_tick()
		assert_true(not GameState.state["factionConclave"]["squeezed"].has("firm"), "the weary Firm is spared")
		assert_true(_conclave_denial("firm").is_empty())
		assert_true(not _conclave_denial("guild").is_empty(), "the fresher Guild is squeezed")
	)

	run_case("the_squeeze_brokers_no_peace_between_the_sides", func():
		_squeeze_fresh(40.0, 20.0, _min_war_days())
		FactionAI.squeeze_wars()
		assert_eq(FactionAI.truces(), [], "squeezing signs nothing")
		assert_true(GameState.state["pendingMessages"].filter(func(e: Dictionary) -> bool: return e["kind"] == FactionAI.PEACE_OFFER_KIND).is_empty(), "and offers nothing")
	)

	run_case("the_conclave_offers_peace_in_its_own_wars", func():
		_squeeze_fresh(40.0, 20.0, _min_war_days())
		GameState.state["factionWar"]["wars"] = [{ "parties": ["conclave", "network"], "startDay": 1, "lastHostileDay": 20, "weariness": { "conclave": 100.0, "network": 50.0 } }]
		FactionAI._make_faction_peace()
		assert_true(FactionAI.in_truce("conclave", "network"), "a worn-out Conclave offers the Network a truce")
		GameState.state["factionWar"]["wars"] = [{ "parties": ["player", "conclave"], "startDay": 1, "lastHostileDay": 20, "weariness": { "player": 0.0, "conclave": 100.0 } }]
		FactionAI._offer_player_peace()
		var offers: Array = GameState.state["pendingMessages"].filter(func(e: Dictionary) -> bool: return e["kind"] == FactionAI.PEACE_OFFER_KIND)
		assert_eq(offers.size(), 1, "and the player a peace offer")
		assert_eq(offers[0]["payload"]["factionId"], "conclave")
	)

	run_case("squeeze_stamps_survive_a_save_and_an_old_save_gets_them", func():
		_squeeze_fresh(40.0, 20.0, _min_war_days())
		GameState.state["factionConclave"]["squeezed"]["firm"] = 12
		assert_true(SaveManager.save_to_slot(STABILISER_SAVE_SLOT)["ok"])
		GameState.reset()
		assert_true(SaveManager.load_from_slot(STABILISER_SAVE_SLOT)["ok"])
		SaveManager.delete_slot(STABILISER_SAVE_SLOT)
		assert_eq(typeof(GameState.state["factionConclave"]["squeezed"]["firm"]), TYPE_INT)
		var old: Dictionary = GameState.deep_copy(GameState.state)
		old["factionConclave"].erase("squeezed")
		assert_eq(SaveManager.backfill_defaults(old)["factionConclave"]["squeezed"], {}, "old save backfilled")
	)

	run_case("a_held_position_pushes_the_ticker_toward_its_paying_state_within_the_cap_and_the_cooldown_blocks_a_repeat", func():
		_positions_fresh()
		var snapshot: Dictionary = GameState.deep_copy(GameState.state)
		Rng.set_seed(4242)
		TimeSystem.daily_tick()
		var pushed_day := int(GameState.state["factionConclave"]["lastPushDay"])
		var position: Dictionary = FactionAI.positions()[0]
		assert_eq([position["section"], position["state"], position["ore"]], ["social", "festival", "physics"], "festival pays physics")
		assert_eq(int(position["pushed"]), _push_strength())
		TimeSystem.daily_tick()
		var pushed: int = int(GameState.state["barometer"]["progress"]["social"]["festival"])
		assert_eq(int(GameState.state["factionConclave"]["lastPushDay"]), pushed_day, "the cooldown blocks a repeat")
		assert_eq(Barometer.queued_pushes(), [], "nothing queued on the cooling day")
		GameState.state = snapshot
		GameState.state["factionConclave"]["lastPushDay"] = 100000
		Rng.set_seed(4242)
		TimeSystem.daily_tick()
		TimeSystem.daily_tick()
		var control: int = int(GameState.state["barometer"]["progress"]["social"]["festival"])
		assert_eq(pushed - control, _push_strength(), "one push's worth of progress toward festival")
	)

	run_case("position_pushes_stop_at_the_cap", func():
		_positions_fresh()
		var cfg: Dictionary = GameData.FACTION_CONCLAVE["positions"]
		var total := 0
		for i in int(cfg["pushCap"]) / _push_strength() + 1:
			FactionAI.run_positions()
			for push in Barometer.queued_pushes():
				total += int(push["strength"])
			GameState.state["barometer"]["pushes"] = []
			GameState.state["world"]["day"] += int(cfg["pushCooldownDays"])
		assert_eq(total, int(cfg["pushCap"]), "capped in all")
		assert_eq(int(FactionAI.positions()[0]["pushed"]), int(cfg["pushCap"]))
	)

	run_case("a_position_over_the_hint_size_is_a_ticker_headline", func():
		_positions_fresh()
		TimeSystem.daily_tick()
		var hint: String = GameData.FACTION_CONCLAVE["headlines"]["position"] % GameData.ORE_TYPES["physics"]["name"]
		assert_true(Barometer.headlines().any(func(h: Dictionary) -> bool: return h["text"] == hint), "hint headline fired")
	)

	run_case("a_position_under_the_hint_size_makes_no_headline", func():
		_positions_fresh()
		var cfg: Dictionary = GameData.FACTION_CONCLAVE["positions"]
		GameState.state["factions"]["conclave"]["resources"] = int(cfg["cashFloor"]) + Market.line_total("ore", Market.quote("ore", "physics"), int(cfg["hintQty"]) - 10)
		FactionAI.run_positions()
		assert_true(int(FactionAI.positions()[0]["units"]) < int(cfg["hintQty"]), "a small lot")
		assert_eq(Barometer.headlines(), [])
	)

	run_case("a_position_is_held_off_sale_and_sold_when_its_state_goes_active", func():
		_positions_fresh()
		FactionAI.run_positions()
		var units := int(FactionAI.positions()[0]["units"])
		assert_eq(int(_holdings("conclave")["physics"]), units, "bought")
		assert_eq(FactionSim.for_sale("conclave", "ore", "physics"), 0, "held off sale")
		assert_eq(int(GameState.state["market"]["demand"]["ore"]["physics"]["conclave"]), units, "recorded as Conclave demand")
		GameState.state["barometer"]["social"] = "festival"
		GameState.state["world"]["day"] += 1
		FactionAI.run_positions()
		assert_true(FactionAI.positions().all(func(p: Dictionary) -> bool: return p["state"] != "festival"), "festival position closed")
		assert_eq(int(GameState.state["market"]["supply"]["ore"]["physics"]["conclave"]), units, "sold at the quote")
	)

	run_case("a_conclave_ticker_push_leans_on_the_state_that_cuts_the_players_sales", func():
		_ticker_push_fresh()
		FactionAI.apply_escalation()
		assert_eq(FactionAI.moves_against_player()[0]["move"], FactionAI.MOVE_TICKER_PUSH)
		var queued: Array = Barometer.queued_pushes()
		assert_eq(queued.size(), 1)
		assert_eq([queued[0]["state"], int(queued[0]["strength"])], ["recession", _push_strength()], "recession cuts every item's demand")
		assert_eq(int(GameState.state["factions"]["conclave"]["resources"]), 10000 - int(GameData.FACTION_ESCALATION["moveCosts"]["tickerPush"]))
		var label: String = GameData.BAROMETER_STATES["economic"]["recession"]["label"]
		assert_eq(_last_message(KeyMembers.speaker_for("conclave")), GameData.FACTION_ESCALATION["moveLines"]["conclave"]["tickerPush"] % label)
		assert_eq(_explainer_count(FactionAI.MOVE_TICKER_PUSH), 1)
		_ticker_push_fresh()
		GameState.state["factionConclave"]["lastPushDay"] = 5
		FactionAI.apply_escalation()
		assert_eq(FactionAI.moves_against_player(), [], "no push while pushes cool")
	)

	run_case("positions_survive_a_save_and_an_old_save_gets_them", func():
		_positions_fresh()
		FactionAI.run_positions()
		var position: Dictionary = GameState.deep_copy(FactionAI.positions()[0])
		assert_true(SaveManager.save_to_slot(STABILISER_SAVE_SLOT)["ok"])
		GameState.reset()
		assert_true(SaveManager.load_from_slot(STABILISER_SAVE_SLOT)["ok"])
		SaveManager.delete_slot(STABILISER_SAVE_SLOT)
		assert_eq(FactionAI.positions()[0], position)
		assert_eq(typeof(FactionAI.positions()[0]["units"]), TYPE_INT)
		assert_eq(typeof(GameState.state["factionConclave"]["lastPushDay"]), TYPE_INT)
		var old: Dictionary = GameState.deep_copy(GameState.state)
		old["factionConclave"].erase("positions")
		old["factionConclave"].erase("lastPushDay")
		var backfilled: Dictionary = SaveManager.backfill_defaults(old)["factionConclave"]
		assert_eq([backfilled["positions"], backfilled["lastPushDay"]], [[], -1], "old save backfilled")
	)


static func _push_strength() -> int:
	return int(GameData.FACTION_CONCLAVE["positions"]["pushStrength"])


# Day 20, market at rest, a flush Conclave holding no ore; festival the
# leading non-active Ticker state.
static func _positions_fresh() -> void:
	_stabiliser_fresh()
	GameState.state["world"]["day"] = 20
	GameState.state["factions"]["conclave"]["resources"] = 1000000
	var holdings: Dictionary = _holdings("conclave")
	for ore_type in holdings.keys():
		holdings[ore_type] = 0
	Barometer.ensure_progress()
	GameState.state["barometer"]["progress"]["social"]["festival"] = 60


# A Conclave ready to move on a flush player who sold blast this week; it
# holds no items, so it has nothing to undercut with.
static func _ticker_push_fresh() -> void:
	_market_fresh(5)
	GameState.state["player"]["cash"] = 100000
	Market.record_supply("consumable", "blast", 20, "player")
	_move_ready("conclave", -35)
	GameState.state["factions"]["conclave"]["holdings"]["items"] = {}


static func _stabiliser() -> Dictionary:
	return GameData.FACTION_CONCLAVE["stabiliser"]


static func _min_war_days() -> int:
	return int(GameData.FACTION_CONCLAVE["squeeze"]["minWarDays"])


# Day 20, market at rest, a Firm–Guild war begun `age` days ago at the given
# weariness. The Firm sold time this week, the Guild life; the Conclave
# holds only those two ores and is flush.
static func _squeeze_fresh(firm_weariness: float, guild_weariness: float, age: int) -> void:
	_stabiliser_fresh()
	GameState.state["world"]["day"] = 20
	GameState.state["factions"]["conclave"]["resources"] = 1000000
	var holdings: Dictionary = _holdings("conclave")
	for ore_type in holdings.keys():
		holdings[ore_type] = 0
	holdings["time"] = 5000
	holdings["life"] = 5000
	Market.record_supply("ore", "time", 1000, "firm")
	Market.record_supply("ore", "life", 1000, "guild")
	GameState.state["factionWar"]["wars"] = [{
		"parties": ["firm", "guild"], "startDay": 20 - age, "lastHostileDay": 20,
		"weariness": { "firm": firm_weariness, "guild": guild_weariness },
	}]
	GameState.state["factionWar"]["weariness"] = { "firm": firm_weariness, "guild": guild_weariness }


# A Hostile Firm–Guild pair hit today, so the rollover keeps the war live;
# the Conclave neutral to both, so escalation leaves them alone.
static func _live_war(a: String, b: String) -> void:
	_set_pair(a, b, -60)
	GameState.state["factionStances"]["pairs"][FactionAI.pair_key(a, b)]["stance"] = FactionAI.HOSTILE
	GameState.state["factionWar"]["lastHostile"][FactionAI.war_key(a, b)] = int(GameState.state["world"]["day"])
	for side in [a, b]:
		_set_pair("conclave", side, 0)


# The Conclave's deny withhold against target, or {}.
static func _conclave_denial(target: String) -> Dictionary:
	for entry in FactionAI._withholds():
		if entry["factionId"] == "conclave" and entry["targetId"] == target:
			return entry
	return {}


static func _target(kind: String) -> int:
	return int(_stabiliser()["stockpile"]["target"][kind])


static func _stock(kind: String, good_type: String, units: int) -> void:
	GameState.state["factionConclave"]["stockpile"][kind + ":" + good_type] = units


static func _run_days() -> int:
	return int(_stabiliser()["runDays"])


# Pins a good's quote at mult × base; returns the quote.
static func _hold_quote(kind: String, good_type: String, mult: float) -> int:
	var price: int = roundi(Market.base_price(kind, good_type) * mult)
	GameState.state["market"]["goods"][kind][good_type]["price"] = price
	return price


# _market_fresh(5) with every good quoted at 1.1 × base: inside the band,
# above the stockpile top-up's price ceiling.
static func _stabiliser_fresh() -> void:
	_market_fresh(5)
	for kind in Market.KINDS:
		for good_type in GameState.state["market"]["goods"][kind]:
			_hold_quote(kind, good_type, 1.1)


static func _stabilise_days(n: int) -> void:
	for i in n:
		FactionAI.stabilise()


static func _cooldown() -> int:
	return int(GameData.FACTION_ESCALATION["cooldownDays"])


static func _warning(archetype: String, band_id: String) -> String:
	return GameData.FACTION_ESCALATION["warnings"][archetype][band_id]


static func _last_message(contact_id: String) -> String:
	var thread: Array = GameState.state["messages"].get(contact_id, [])
	return thread.back()["text"] if not thread.is_empty() else ""


static func _target_entry(faction_id: String) -> Dictionary:
	return FactionAI._target_entry(faction_id, "player")


# A negative last drift toward the player, as the pressure step would store.
static func _under_pressure(faction_id: String) -> void:
	var snapshots: Dictionary = GameState.state["factionPressure"]["snapshots"]
	if not snapshots.has(faction_id):
		snapshots[faction_id] = {}
	snapshots[faction_id]["player"] = { "threat": 2.0, "dependence": 0.0, "delta": -2.0 }


# Firm Hostile with the Guild, rich, already warned about the raid band and
# with stash intel on it; the Guild holds 1000 time ore and no stockpile
# guards or items, so the raid always lands. Turns factionRivalry on; each
# case turns it back off. Firm holds no ore of its own.
static func _stockpile_raid_ready() -> void:
	_fresh()
	Factions.adjust_relation("firm", "guild", -100 - Factions.get_relation("firm", "guild"))
	GameState.state["factionStances"]["pairs"][FactionAI.pair_key("firm", "guild")]["stance"] = FactionAI.HOSTILE
	GameState.state["factions"]["firm"]["resources"] = 1000000
	GameState.state["factions"]["guild"]["resources"] = 0
	GameState.state["factions"]["firm"]["holdings"]["ore"] = {}
	GameState.state["factions"]["guild"]["holdings"]["ore"] = { "time": 1000 }
	GameState.state["factions"]["guild"]["holdings"]["items"] = {}
	FactionSim.set_stockpile_guards("guild", 0)
	Intel.raise("firm", "guild", int(GameData.INTEL["max"]))
	FactionAI._target_entry("firm", "guild")["warnedBand"] = FactionAI.BAND_RAID
	GameData.FACTION_RIVALRY = true


static func _escalate_on(day: int) -> void:
	GameState.state["world"]["day"] = day
	FactionAI.apply_escalation()


static func _queued() -> Array:
	return GameState.state["factionEscalation"]["queuedRaids"]


# A player vein to hit, a funded faction, and its player relation.
static func _raid_ready(faction_id: String, relation: int) -> void:
	Fixtures.seed_vein("pv", 60)
	GameState.state["factions"][faction_id]["resources"] = 1000000
	Factions.adjust_player_relation(faction_id, relation - _player_relation(faction_id))


# A funded Firm holding no ore, so it is short of every ore it consumes, and
# player veins of the first such ore (pv_short) and an ore it doesn't
# consume (pv_other). Returns the short ore.
static func _shortfall_ready() -> String:
	_fresh()
	GameState.state["factions"]["firm"]["resources"] = 10000
	GameState.state["factions"]["firm"]["holdings"]["ore"] = {}
	Factions.adjust_player_relation("firm", -_player_relation("firm"))
	var consumed: Array = GameData.ORE_TYPES.keys().filter(func(o: String) -> bool: return FactionSim.ore_reserve("firm", o) > 0)
	var spare: Array = GameData.ORE_TYPES.keys().filter(func(o: String) -> bool: return not consumed.has(o))
	Fixtures.seed_vein("pv_short", 60, consumed[0])
	if not spare.is_empty():
		Fixtures.seed_vein("pv_other", 90, spare[0])
	return consumed[0]


static func _steals() -> Array:
	return _queued().filter(func(e: Dictionary) -> bool: return e.get("move", "") == FactionAI.MOVE_SHORTFALL_STEAL)


static func _explainer_count(move_id: String = FactionAI.MOVE_VEIN_RAID) -> int:
	var text: String = GameData.FACTION_ESCALATION["explainers"][move_id]
	return GameState.state["messages"].get("archie", []).filter(func(m: Dictionary) -> bool: return m["text"] == text).size()


static func _fresh() -> void:
	GameState.reset()
	GameState.state["shares"] = Shares.new_state()
	GameState.state["world"]["sites"] = []
	GameState.state["player"]["veins"] = []


# _fresh() on day `day` with the London market running at rest.
static func _market_fresh(day: int) -> void:
	_fresh()
	GameState.state["world"]["day"] = day
	GameState.state["market"] = Market.new_state()
	GameState.state["market"]["startedDay"] = 1


# A funded faction under pressure at `relation` with the player, already
# warned about that band, so its next escalation is a move.
static func _move_ready(faction_id: String, relation: int) -> void:
	GameState.state["factions"][faction_id]["resources"] = 10000
	Factions.adjust_player_relation(faction_id, relation - _player_relation(faction_id))
	_under_pressure(faction_id)
	_target_entry(faction_id)["warnedBand"] = FactionAI.band(faction_id, "player")


# Market-move tests drive one archetype's market band; its harass menu would outbid the move.
static func _mute_harass(archetype: String) -> Array:
	var menu: Dictionary = GameData.FACTION_ESCALATION["menus"][archetype]
	var saved: Array = menu["harass"]
	menu["harass"] = []
	return saved


static func _restore_harass(archetype: String, saved: Array) -> void:
	GameData.FACTION_ESCALATION["menus"][archetype]["harass"] = saved


static func _holdings(faction_id: String) -> Dictionary:
	return GameState.state["factions"][faction_id]["holdings"]["ore"]


static func _firm_sold(ore_type: String) -> bool:
	return GameState.state["market"]["supply"]["ore"].get(ore_type, {}).has("firm")


static func _pressure_days(n: int) -> void:
	for i in n:
		FactionAI.apply_pressure()


# A pending renewal offer for 5 time ore from counterparty.
static func _renewal(counterparty: String) -> Dictionary:
	return Offers.create_renewal_offer({ "templateId": "", "request": { "kind": "ore", "type": "time", "qty": 5 }, "counterparty": counterparty })


# An active one-off contract still owing 5 of recipe_key.
static func _owe_item(recipe_key: String) -> void:
	var template := { "id": "", "source": "scripted", "contractType": "oneOff", "request": { "kind": "consumable", "type": recipe_key, "qty": 5 } }
	var offer: Dictionary = Offers.create_offer(template)["offer"]
	Offers.accept_offer(offer["id"])


static func _player_relation(faction_id: String) -> int:
	return GameState.state["factions"][faction_id]["relation"]
