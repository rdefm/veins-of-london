extends "res://tests/test_base.gd"

const Fixtures := preload("res://tests/support/fixtures.gd")

# VeinTrade — collective1-05, spec.md §5.6/§8.3: quote()'s worked-example
# price table and sell_to_faction()'s transfer mechanics (removal from
# state.player.veins, faction-vein re-creation preserving growth/oreType/
# hospitability, the soldByPlayer marker Objectives' vein_sold_to_faction
# evaluator reads, the queued seed_claim map event, price-0 support for
# ticket 14's Hakim handback).


static func _seed_tiered_vein(growth: int, tier: String, ore_type: String = "life") -> Dictionary:
	var site := Fixtures.site("s1", ore_type, tier, true, null, "shoreditch")
	var vein := Fixtures.player_vein("v1", "s1", "shoreditch", ore_type, growth, tier)
	GameState.state["world"]["sites"] = [site]
	GameState.state["player"]["veins"] = [vein]
	return vein


# A faction-owned site vein, wired to its site, so buy_from_faction() can
# resolve site.factionVein -> Sites the same way it does in the real game.
static func _faction_seed_vein(growth: int, tier: String, ore_type: String = "life") -> Dictionary:
	var site := Fixtures.site("s1", ore_type, tier, true, null, "shoreditch")
	site["claimed"] = false
	var vein := Factions.create_faction_vein("collective", site, growth)
	site["factionVein"] = vein
	GameState.state["world"]["sites"] = [site]
	GameState.state["player"]["veins"] = []
	return vein


static func _modal_texts() -> String:
	var container := VBoxContainer.new()
	SellVeinQuoteModal.build(container, { "veinId": "v1", "factionId": "" })
	var texts := ""
	for button in container.find_children("*", "Button", true, false):
		texts += button.text + "\n"
	container.free()
	return texts


func run() -> void:
	# ── quote() — life calc (basePrice £88/10): 88 × 1400/10 × terroir × growth/50 ─

	run_case("quote_fresh_seed_fair", func():
		GameState.reset()
		var vein := _seed_tiered_vein(20, "fair")
		assert_eq(VeinTrade.quote(vein), 4928)
	)

	run_case("quote_uses_the_2_day_average_london_price", func():
		GameState.reset()
		var vein := _seed_tiered_vein(20, "fair")
		var good: Dictionary = GameState.state["market"]["goods"]["ore"]["life"]
		good["price"] = 200
		good["history"] = [80, 96]
		# avg 88 = base, so the base price holds despite today's 200
		assert_eq(VeinTrade.quote(vein), 4928)
		good["history"] = [100, 120]
		assert_eq(VeinTrade.quote(vein), 6160, "avg 110 -> 4928 × 110/88")
	)

	run_case("quote_fresh_seed_rich", func():
		GameState.reset()
		var vein := _seed_tiered_vein(20, "rich")
		assert_eq(VeinTrade.quote(vein), 7885)
	)

	run_case("quote_neutral_dormant_rich", func():
		GameState.reset()
		var vein := _seed_tiered_vein(50, "rich")
		assert_eq(VeinTrade.quote(vein), 19712)
	)

	run_case("quote_lush_85_fair", func():
		GameState.reset()
		var vein := _seed_tiered_vein(85, "fair")
		assert_eq(VeinTrade.quote(vein), 20944)
	)

	run_case("quote_lush_85_rich", func():
		GameState.reset()
		var vein := _seed_tiered_vein(85, "rich")
		assert_eq(VeinTrade.quote(vein), 33510)
	)

	run_case("quote_rampant_100_rich", func():
		GameState.reset()
		var vein := _seed_tiered_vein(100, "rich")
		assert_eq(VeinTrade.quote(vein), 39424)
	)

	run_case("quote_lush_85_saturated", func():
		GameState.reset()
		var vein := _seed_tiered_vein(85, "saturated")
		assert_eq(VeinTrade.quote(vein), 50266)
	)

	# ── sell_to_faction() ───────────────────────────────────────────────

	run_case("sell_to_faction_removes_the_vein_from_player_veins", func():
		GameState.reset()
		_seed_tiered_vein(50, "rich")

		VeinTrade.sell_to_faction("v1", "collective")

		assert_eq(GameState.state["player"]["veins"].size(), 0)
	)

	run_case("sell_to_faction_clears_the_veins_cultivator_assignment", func():
		GameState.reset()
		_seed_tiered_vein(50, "rich")
		GameState.state["cultivatorVeins"] = { "owen": ["v1", "v2"] }
		GameState.state["veinStationTargets"] = { "v1": 60, "v2": 80 }

		VeinTrade.sell_to_faction("v1", "collective")

		assert_eq(GameState.state["cultivatorVeins"], { "owen": ["v2"] }, "sold vein leaves the list")
		assert_eq(GameState.state["veinStationTargets"], { "v2": 80 }, "sold vein's target dropped")
	)

	run_case("sell_to_faction_pays_the_quoted_price_into_player_cash", func():
		GameState.reset()
		var vein := _seed_tiered_vein(50, "rich")
		var cash_before: int = GameState.state["player"]["cash"]
		var price: int = VeinTrade.quote(vein, "collective")

		var result := VeinTrade.sell_to_faction("v1", "collective")

		assert_eq(result["price"], price)
		assert_eq(GameState.state["player"]["cash"], cash_before + price)
	)

	run_case("sell_to_faction_records_the_payment_in_the_bank_log", func():
		GameState.reset()
		_seed_tiered_vein(50, "rich")

		VeinTrade.sell_to_faction("v1", "collective")

		var log: Array = GameState.state["bankLog"]
		assert_eq(log.size(), 1)
		assert_true(log[0]["amount"] > 0)
	)

	run_case("sell_to_faction_creates_a_faction_vein_preserving_growth_oreType_and_hospitability", func():
		GameState.reset()
		_seed_tiered_vein(85, "rich", "fate")

		VeinTrade.sell_to_faction("v1", "collective")

		var site: Variant = Sites.find_site("s1")
		var faction_vein: Variant = site["factionVein"]
		assert_true(faction_vein != null)
		assert_eq(faction_vein["factionId"], "collective")
		assert_eq(faction_vein["oreType"], "fate")
		assert_eq(faction_vein["growth"], 85)
		assert_eq(faction_vein["hospitability"]["tier"], "rich")
	)

	run_case("sell_to_faction_stamps_soldByPlayer_on_the_new_faction_vein", func():
		GameState.reset()
		_seed_tiered_vein(50, "fair")

		VeinTrade.sell_to_faction("v1", "collective")

		var site: Variant = Sites.find_site("s1")
		assert_true(site["factionVein"]["soldByPlayer"], "Objectives.vein_sold_to_faction reads this marker")
	)

	run_case("sell_to_faction_unclaims_the_site", func():
		GameState.reset()
		_seed_tiered_vein(50, "fair")

		VeinTrade.sell_to_faction("v1", "collective")

		var site: Variant = Sites.find_site("s1")
		assert_true(not site["claimed"])
	)

	run_case("sell_to_faction_queues_a_seed_claim_map_event_for_the_buying_faction", func():
		GameState.reset()
		_seed_tiered_vein(50, "fair")

		VeinTrade.sell_to_faction("v1", "collective")

		var queue: Array = GameState.state["mapEvents"]["queue"]
		assert_eq(queue.size(), 1)
		assert_eq(queue[0]["type"], "seed_claim")
		assert_eq(queue[0]["district"], "shoreditch")
		assert_eq(queue[0]["owner"], "collective")
	)

	run_case("sell_to_faction_supports_a_price_of_zero_for_the_hakim_handback_path", func():
		GameState.reset()
		var vein := _seed_tiered_vein(20, "fair")  # a fresh seed still quotes > 0 normally
		# Force a zero quote by zeroing growth -- the transfer path itself
		# must not reject or special-case a £0 sale.
		vein["growth"] = 0
		var cash_before: int = GameState.state["player"]["cash"]

		var result := VeinTrade.sell_to_faction("v1", "collective")

		assert_true(result["ok"])
		assert_eq(result["price"], 0)
		assert_eq(GameState.state["player"]["cash"], cash_before)
		assert_eq(GameState.state["player"]["veins"].size(), 0, "the vein still transfers even at price 0")
	)

	run_case("sell_to_faction_price_override_forces_the_price_regardless_of_quote", func():
		GameState.reset()
		var vein := _seed_tiered_vein(85, "rich")  # quote() would price this well above 0
		assert_true(VeinTrade.quote(vein) > 0)
		var cash_before: int = GameState.state["player"]["cash"]

		var result := VeinTrade.sell_to_faction("v1", "collective", 0)

		assert_eq(result["price"], 0)
		assert_eq(GameState.state["player"]["cash"], cash_before)
	)

	run_case("sell_to_faction_price_override_does_not_stamp_soldByPlayer", func():
		GameState.reset()
		_seed_tiered_vein(61, "fair")

		VeinTrade.sell_to_faction("v1", "collective", 0)

		var site: Variant = Sites.find_site("s1")
		assert_true(not site["factionVein"]["soldByPlayer"], "a forced price marks a handback, not a market sale (ticket 14)")
	)

	run_case("sell_to_faction_without_a_price_override_still_stamps_soldByPlayer", func():
		GameState.reset()
		_seed_tiered_vein(50, "fair")

		VeinTrade.sell_to_faction("v1", "collective")

		var site: Variant = Sites.find_site("s1")
		assert_true(site["factionVein"]["soldByPlayer"])
	)

	# ── 87-map-slot-index-recycling ───────────────────────────────────────

	run_case("sell_to_faction_releases_the_veins_own_slot_when_it_has_one", func():
		GameState.reset()
		# Only the saturated-site natural-vein bonus ever carries its own
		# stamped slotIndex (Sites.attempt_seed()) -- simulated here by
		# stamping it directly onto the fixture.
		var vein := _seed_tiered_vein(50, "rich")
		vein["slotIndex"] = 6

		VeinTrade.sell_to_faction("v1", "collective")

		assert_eq(Sites.next_slot_index("shoreditch"), 6, "the sold vein's own stamped slot must be recycled")
	)

	run_case("sell_to_faction_frees_nothing_extra_when_the_vein_reuses_its_sites_slot", func():
		GameState.reset()
		# An ordinary vein (no own slotIndex) hands the site off with a new
		# factionVein rather than deleting it -- the site keeps its slot, so
		# nothing should land in the free pool at all.
		_seed_tiered_vein(50, "rich")

		VeinTrade.sell_to_faction("v1", "collective")

		assert_eq(GameState.state["world"]["mapSlotFreePool"].get("shoreditch", []), [], "no slot should have been released")
	)

	run_case("sell_to_faction_fails_for_an_unknown_vein_id", func():
		GameState.reset()
		_seed_tiered_vein(50, "fair")

		var result := VeinTrade.sell_to_faction("not_a_real_vein", "collective")

		assert_true(not result["ok"])
		assert_eq(GameState.state["player"]["veins"].size(), 1, "an unknown vein id must not touch the real veins")
	)

	# ── vein-trade-assets ticket 02: transfer_to_faction() split-out ───────
	# (sell_to_faction() above is now transfer_to_faction() + an immediate,
	# unconditional cash payout -- Archie's cut-and-risk lane, Economy.
	# execute_sale, calls transfer_to_faction() directly and defers the cash
	# to the mugging roll instead.)

	run_case("transfer_to_faction_moves_the_vein_and_recreates_it_as_a_faction_vein_without_paying_cash", func():
		GameState.reset()
		_seed_tiered_vein(50, "rich")
		var cash_before: int = GameState.state["player"]["cash"]

		var result := VeinTrade.transfer_to_faction("v1", "collective", 500, true)

		assert_true(result["ok"])
		assert_eq(GameState.state["player"]["veins"].size(), 0, "the vein still leaves player.veins")
		assert_eq(GameState.state["player"]["cash"], cash_before, "transfer_to_faction must not itself pay the player -- that's the caller's job")
		var site: Variant = Sites.find_site("s1")
		assert_true(site["factionVein"] != null)
		assert_eq(site["factionVein"]["factionId"], "collective")
	)

	run_case("transfer_to_faction_still_accrues_tradeProgress_on_the_given_price", func():
		GameState.reset()
		_seed_tiered_vein(50, "rich")

		# 300 stays under RelationAccrual's £350 collective rate, so it lands
		# whole in tradeProgress with no point conversion complicating this
		# assertion.
		VeinTrade.transfer_to_faction("v1", "collective", 300, true)

		assert_eq(GameState.state["factions"]["collective"]["tradeProgress"], 300, "accrual runs off the given price even though no cash changed hands yet")
	)

	# ── 109-collective-vendor-door-personal-relation: contact_id threading ──

	run_case("transfer_to_faction_also_feeds_the_named_vendors_own_personal_relation_lane", func():
		GameState.reset()
		_seed_tiered_vein(50, "rich")

		VeinTrade.transfer_to_faction("v1", "collective", 300, true, "nadia")

		assert_eq(GameState.state["contacts"]["nadia"]["tradeProgress"], 300, "nadia's personal lane accrues the given price, same as the faction lane above")
		assert_eq(GameState.state["contacts"]["des"]["tradeProgress"], 0, "a vein sale through nadia's door doesn't touch des's personal lane")
		assert_eq(GameState.state["contacts"]["hakim"]["tradeProgress"], 0, "nor hakim's")
	)

	run_case("transfer_to_faction_leaves_every_personal_relation_lane_untouched_when_no_contact_id_is_given", func():
		GameState.reset()
		_seed_tiered_vein(50, "rich")

		VeinTrade.transfer_to_faction("v1", "collective", 300, true)

		assert_eq(GameState.state["contacts"]["nadia"]["tradeProgress"], 0, "no vendor door was involved (e.g. Archie fencing a vein, or a forced handback), so no personal lane moves")
	)

	run_case("transfer_to_faction_count_as_player_sale_false_does_not_stamp_soldByPlayer", func():
		GameState.reset()
		_seed_tiered_vein(50, "rich")

		VeinTrade.transfer_to_faction("v1", "collective", 0, false)

		var site: Variant = Sites.find_site("s1")
		assert_true(not site["factionVein"]["soldByPlayer"])
	)

	run_case("transfer_to_faction_fails_for_an_unknown_vein_id", func():
		GameState.reset()
		_seed_tiered_vein(50, "fair")

		var result := VeinTrade.transfer_to_faction("not_a_real_vein", "collective", 100, true)

		assert_true(not result["ok"])
		assert_eq(GameState.state["player"]["veins"].size(), 1, "an unknown vein id must not touch the real veins")
	)

	run_case("sell_to_faction_still_pays_cash_immediately_on_top_of_the_transfer", func():
		GameState.reset()
		var vein := _seed_tiered_vein(50, "rich")
		var price: int = VeinTrade.quote(vein, "collective")
		var cash_before: int = GameState.state["player"]["cash"]

		var result := VeinTrade.sell_to_faction("v1", "collective")

		assert_eq(result["price"], price)
		assert_eq(GameState.state["player"]["cash"], cash_before + price, "sell_to_faction's own immediate-payout behaviour is unchanged by the transfer_to_faction split")
	)

	run_case("sell_to_faction_passes_its_own_contact_id_through_to_the_transfer", func():
		GameState.reset()
		_seed_tiered_vein(1, "fair")
		var price: int = VeinTrade.quote(GameState.state["player"]["veins"][0], "collective")
		assert_true(price < 500, "sanity: keep this test under the personal-lane rate")

		VeinTrade.sell_to_faction("v1", "collective", null, "des")

		assert_eq(GameState.state["contacts"]["des"]["tradeProgress"], price, "the fourth contact_id argument reaches transfer_to_faction unchanged")
	)

	# ── VeinList wiring ──────────────────────────────────────────────────

	run_case("vein_list_actions_for_omits_sell_when_veinSaleUnlocked_is_false", func():
		GameState.reset()
		var vein := _seed_tiered_vein(50, "fair")

		var ids: Array = VeinList.actions_for(vein).map(func(g): return g["id"])

		assert_true(not ids.has(VeinList.SELL_ID))
	)

	run_case("vein_list_actions_for_includes_sell_once_veinSaleUnlocked_is_true", func():
		GameState.reset()
		GameState.state["flags"]["veinSaleUnlocked"] = true
		var vein := _seed_tiered_vein(50, "fair")

		var ids: Array = VeinList.actions_for(vein).map(func(g): return g["id"])

		assert_true(ids.has(VeinList.SELL_ID))
	)

	# ── vein-trade-assets ticket 03: buy_from_faction() ─────────────────────

	run_case("buy_from_faction_adds_the_vein_to_player_veins", func():
		GameState.reset()
		var faction_vein := _faction_seed_vein(50, "rich")
		GameState.state["player"]["cash"] = 100000

		VeinTrade.buy_from_faction(faction_vein["id"], "collective")

		assert_eq(GameState.state["player"]["veins"].size(), 1)
		assert_eq(GameState.state["player"]["veins"][0]["id"], faction_vein["id"])
	)

	run_case("buy_from_faction_strips_the_factionId_field", func():
		GameState.reset()
		var faction_vein := _faction_seed_vein(50, "rich")
		GameState.state["player"]["cash"] = 100000

		VeinTrade.buy_from_faction(faction_vein["id"], "collective")

		assert_true(not GameState.state["player"]["veins"][0].has("factionId"))
	)

	run_case("buy_from_faction_preserves_growth_oreType_and_hospitability", func():
		GameState.reset()
		var faction_vein := _faction_seed_vein(85, "rich", "fate")
		GameState.state["player"]["cash"] = 100000

		VeinTrade.buy_from_faction(faction_vein["id"], "collective")

		var player_vein: Dictionary = GameState.state["player"]["veins"][0]
		assert_eq(player_vein["oreType"], "fate")
		assert_eq(player_vein["growth"], 85)
		assert_eq(player_vein["hospitability"]["tier"], "rich")
	)

	run_case("buy_from_faction_charges_the_quoted_price", func():
		GameState.reset()
		var faction_vein := _faction_seed_vein(50, "rich")
		GameState.state["player"]["cash"] = 100000
		var cash_before: int = GameState.state["player"]["cash"]
		var price: int = VeinTrade.quote(faction_vein, "collective")

		var result := VeinTrade.buy_from_faction(faction_vein["id"], "collective")

		assert_eq(result["price"], price)
		assert_eq(GameState.state["player"]["cash"], cash_before - price)
	)

	run_case("buy_from_faction_records_the_payment_in_the_bank_log", func():
		GameState.reset()
		var faction_vein := _faction_seed_vein(50, "rich")
		GameState.state["player"]["cash"] = 100000

		VeinTrade.buy_from_faction(faction_vein["id"], "collective")

		var log: Array = GameState.state["bankLog"]
		assert_eq(log.size(), 1)
		assert_true(log[0]["amount"] < 0)
	)

	run_case("buy_from_faction_claims_the_site_and_clears_the_faction_vein", func():
		GameState.reset()
		var faction_vein := _faction_seed_vein(50, "rich")
		GameState.state["player"]["cash"] = 100000

		VeinTrade.buy_from_faction(faction_vein["id"], "collective")

		var site: Variant = Sites.find_site("s1")
		assert_true(site["claimed"])
		assert_eq(site["factionVein"], null)
	)

	run_case("buy_from_faction_queues_a_seed_claim_map_event_for_the_player", func():
		GameState.reset()
		var faction_vein := _faction_seed_vein(50, "rich")
		GameState.state["player"]["cash"] = 100000

		VeinTrade.buy_from_faction(faction_vein["id"], "collective")

		var queue: Array = GameState.state["mapEvents"]["queue"]
		assert_eq(queue.size(), 1)
		assert_eq(queue[0]["type"], "seed_claim")
		assert_eq(queue[0]["district"], "shoreditch")
		assert_eq(queue[0]["owner"], "player")
	)

	run_case("buy_from_faction_accrues_tradeProgress_on_the_price", func():
		GameState.reset()
		# growth 1 on "fair" keeps the quote below RelationAccrual's £350
		# collective rate, so tradeProgress lands at the raw price with no
		# daily-cap rollover complicating the assertion (see
		# transfer_to_faction_still_accrues_tradeProgress_on_the_given_price's
		# own low-price choice for the same reason).
		var faction_vein := _faction_seed_vein(1, "fair")
		GameState.state["player"]["cash"] = 100000
		var price: int = VeinTrade.quote(faction_vein, "collective")
		assert_true(price < 350, "sanity: keep this test under the accrual rate")

		VeinTrade.buy_from_faction(faction_vein["id"], "collective")

		assert_eq(GameState.state["factions"]["collective"]["tradeProgress"], price)
	)

	run_case("buy_from_faction_also_feeds_the_named_vendors_own_personal_relation_lane", func():
		GameState.reset()
		var faction_vein := _faction_seed_vein(1, "fair")
		GameState.state["player"]["cash"] = 100000
		var price: int = VeinTrade.quote(faction_vein, "collective")
		assert_true(price < 500, "sanity: keep this test under the personal-lane rate")

		VeinTrade.buy_from_faction(faction_vein["id"], "collective", "hakim")

		assert_eq(GameState.state["contacts"]["hakim"]["tradeProgress"], price, "buying a vein back through hakim's door feeds his own personal lane too")
		assert_eq(GameState.state["contacts"]["nadia"]["tradeProgress"], 0, "not nadia's")
	)

	run_case("buy_from_faction_leaves_every_personal_relation_lane_untouched_when_no_contact_id_is_given", func():
		GameState.reset()
		var faction_vein := _faction_seed_vein(5, "fair")
		GameState.state["player"]["cash"] = 100000

		VeinTrade.buy_from_faction(faction_vein["id"], "collective")

		assert_eq(GameState.state["contacts"]["hakim"]["tradeProgress"], 0, "map.gd's direct Buy button has no contact conversation attached")
	)

	run_case("buy_from_faction_fails_for_an_unknown_vein_id", func():
		GameState.reset()
		_faction_seed_vein(50, "rich")
		GameState.state["player"]["cash"] = 100000

		var result := VeinTrade.buy_from_faction("not_a_real_vein", "collective")

		assert_true(not result["ok"])
		assert_eq(GameState.state["player"]["veins"].size(), 0, "an unknown vein id must not touch real state")
	)

	run_case("buy_from_faction_rejects_when_cash_is_insufficient", func():
		GameState.reset()
		var faction_vein := _faction_seed_vein(85, "rich")
		var price: int = VeinTrade.quote(faction_vein)
		GameState.state["player"]["cash"] = price - 1

		var result := VeinTrade.buy_from_faction(faction_vein["id"], "collective")

		assert_true(not result["ok"])
		assert_eq(GameState.state["player"]["veins"].size(), 0, "a rejected purchase must not transfer the vein")
		var site: Variant = Sites.find_site("s1")
		assert_true(site["factionVein"] != null, "a rejected purchase must leave the faction vein in place")
	)

	# ── any faction buys, priced by its interest in the ore ────────────────
	# life is the Collective's primary ore, the Firm's secondary, nobody else's.

	run_case("buyer_quote_orders_primary_over_secondary_over_other", func():
		GameState.reset()
		var vein := _seed_tiered_vein(50, "rich")
		var primary := VeinTrade.quote(vein, "collective")
		var secondary := VeinTrade.quote(vein, "firm")
		var other := VeinTrade.quote(vein, "guild")
		assert_true(primary > secondary and secondary > other)
		assert_eq(other, VeinTrade.quote(vein), "any other ore is the base quote")
		assert_eq(VeinTrade.buyer_quotes(vein).size(), GameData.FACTIONS.size())
	)

	run_case("sell_to_non_collective_faction_transfers_the_vein_and_credits_its_price", func():
		GameState.reset()
		var vein := _seed_tiered_vein(50, "rich")
		var price := VeinTrade.quote(vein, "firm")
		var cash: int = GameState.state["player"]["cash"]

		assert_true(VeinTrade.sell_to_faction("v1", "firm")["ok"])

		assert_eq(GameState.state["player"]["cash"], cash + price)
		assert_eq(GameState.state["player"]["veins"].size(), 0)
		assert_eq(Sites.find_site("s1")["factionVein"]["factionId"], "firm")
	)

	run_case("faction_at_war_with_the_player_refuses_to_buy", func():
		GameState.reset()
		var vein := _seed_tiered_vein(50, "rich")
		FactionAI.enter_war("player", "firm")

		assert_true(not VeinTrade.sell_to_faction("v1", "firm")["ok"])

		assert_eq(GameState.state["player"]["veins"].size(), 1)
		for offer in VeinTrade.buyer_quotes(vein):
			assert_eq(offer["canBuy"], offer["factionId"] != "firm")
	)

	run_case("soho_pays_the_cut_rate_with_no_relation_or_trade_progress", func():
		GameState.reset()
		GameState.state["flags"]["sohoUnlocked"] = true
		var vein := _seed_tiered_vein(50, "rich")
		var price := VeinTrade.soho_quote(vein)
		assert_eq(price, GameState.round_epsilon(VeinTrade.quote(vein) * 0.7))
		var cash: int = GameState.state["player"]["cash"]
		var factions: Dictionary = GameState.deep_copy(GameState.state["factions"])

		var result := VeinTrade.sell_through_soho("v1")

		assert_true(result["ok"])
		assert_true(not result.has("factionId"), "the buyer is never reported")
		assert_eq(GameState.state["player"]["cash"], cash + price)
		assert_eq(GameState.state["player"]["veins"].size(), 0)
		assert_eq(GameState.state["factions"], factions)
		assert_true(not Sites.find_site("s1")["factionVein"]["soldByPlayer"])
	)

	run_case("soho_buyer_is_the_highest_willing_quote_ties_to_data_order", func():
		GameState.reset()
		GameState.state["flags"]["sohoUnlocked"] = true
		var vein := _seed_tiered_vein(50, "rich")
		var expected := ""
		for faction_id in GameData.FACTIONS:
			if expected == "" or VeinTrade.quote(vein, faction_id) > VeinTrade.quote(vein, expected):
				expected = faction_id

		assert_eq(VeinTrade.soho_buyer(vein), expected)
		FactionAI.enter_war("player", expected)
		var next := VeinTrade.soho_buyer(vein)
		assert_true(next != expected)
		assert_eq(VeinTrade.quote(vein, next), VeinTrade.best_offer(vein))
		assert_true(VeinTrade.sell_through_soho("v1")["ok"])
		assert_eq(Sites.find_site("s1")["factionVein"]["factionId"], next)
	)

	run_case("soho_tie_goes_to_the_first_willing_faction_in_data_order", func():
		GameState.reset()
		var vein := _seed_tiered_vein(50, "rich")
		var tied: Array = []
		for faction_id in GameData.FACTIONS:
			if VeinTrade.buyer_mult(faction_id, "life") == 1.0:
				tied.append(faction_id)
			else:
				FactionAI.enter_war("player", faction_id)

		assert_true(tied.size() > 1)
		assert_eq(VeinTrade.soho_buyer(vein), tied[0])
	)

	run_case("soho_sale_never_counts_as_seeding_a_vein_for_the_buyer", func():
		GameState.reset()
		GameState.state["flags"]["sohoUnlocked"] = true
		var vein := _seed_tiered_vein(50, "rich")
		var params := { "factionId": VeinTrade.soho_buyer(vein), "minCount": 1 }

		assert_true(VeinTrade.sell_through_soho("v1")["ok"])

		assert_true(not Objectives._eval_faction_vein_seeded_count(params, {}))
	)

	run_case("soho_refuses_when_locked_or_nobody_will_buy", func():
		GameState.reset()
		var vein := _seed_tiered_vein(50, "rich")
		assert_true(not VeinTrade.sell_through_soho("v1")["ok"])
		GameState.state["flags"]["sohoUnlocked"] = true
		for faction_id in GameData.FACTIONS:
			FactionAI.enter_war("player", faction_id)
		assert_eq(VeinTrade.soho_buyer(vein), "")
		assert_true(not VeinTrade.sell_through_soho("v1")["ok"])
		assert_eq(GameState.state["player"]["veins"].size(), 1)
	)

	run_case("quote_modal_offers_soho_only_once_unlocked", func():
		GameState.reset()
		_seed_tiered_vein(50, "rich")
		assert_true(not _modal_texts().contains("Soho"))
		GameState.state["flags"]["sohoUnlocked"] = true
		assert_true(_modal_texts().contains("Soho"))
	)

	run_case("buying_back_costs_what_that_faction_paid", func():
		GameState.reset()
		_seed_tiered_vein(50, "rich")
		var cash: int = GameState.state["player"]["cash"]
		assert_true(VeinTrade.sell_to_faction("v1", "collective")["ok"])
		var faction_vein_id: String = Sites.find_site("s1")["factionVein"]["id"]

		assert_true(VeinTrade.buy_from_faction(faction_vein_id, "collective")["ok"])

		assert_eq(GameState.state["player"]["cash"], cash, "a round trip makes nothing")
	)

	run_case("vein_list_apply_option_sell_opens_the_quote_modal_without_selling_yet", func():
		GameState.reset()
		GameState.state["flags"]["veinSaleUnlocked"] = true
		_seed_tiered_vein(50, "rich")

		var result := VeinList.apply_option(VeinList.SELL_ID, "v1")

		assert_true(result["ok"])
		assert_eq(GameState.state["player"]["veins"].size(), 1, "opening the confirm modal must not itself sell the vein")
		assert_eq(GameState.state["modal"]["type"], "sell_vein_quote")
		assert_eq(GameState.state["modal"]["data"]["veinId"], "v1")
		assert_eq(GameState.state["modal"]["data"]["factionId"], "", "no buyer preselected")
	)
