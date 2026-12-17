class_name VeinTrade
extends RefCounted

# The player's way to *choose* to stop owning a vein, by selling it to a
# faction. quote()/sell_to_faction() are the mechanism only -- which scene
# unlocks Sell and which faction(s) have a lane are content decisions made
# elsewhere. sell_to_faction() stays generic on faction_id; Hakim's handback reuses it at a forced price of 0.

const SELL_FACTION_ID := "collective"
const AT_WAR_REASON := "At war with you."
const SOHO_NO_BUYER_REASON := "No buyers today."


# The ore's 2-day average London price (R§3.13) for veinSaleBaseUnits units,
# times terroir, scaled by how far above/below neutral the vein's growth
# sits. A fresh seed (growth 20) prices at 0.4x: 560 calc-worth x terroir at
# veinSaleBaseUnits 1400; no same-day-sale rule guards seed-and-flip. A
# faction_id prices it for that buyer (buyer_mult); "" is the base quote.
static func quote(vein: Dictionary, faction_id: String = "") -> int:
	var ore_price: int = Market.quote_avg2("ore", vein["oreType"])
	var terroir: float = Cultivating.terroir_yield_mult(vein)
	var growth_factor: float = float(vein["growth"]) / float(GameData.VEIN_GROWTH["neutral"])
	var units: float = float(GameData.VEIN_GROWTH["veinSaleBaseUnits"]) / Market.price_lot("ore")
	return GameState.round_epsilon(ore_price * terroir * units * growth_factor * buyer_mult(faction_id, vein["oreType"]))


# A faction's interest in a vein's ore (R§1.2 "Vein sale price"). The same
# multiplier applies when it sells the vein back, so a round trip makes nothing.
static func buyer_mult(faction_id: String, ore_type: String) -> float:
	if faction_id == "":
		return 1.0
	var faction: Dictionary = GameData.FACTIONS[faction_id]
	var mults: Dictionary = GameData.VEIN_GROWTH["veinSaleBuyerMults"]
	if faction.get("primaryOre", "") == ore_type:
		return mults["primary"]
	if faction.get("secondaryOre", "") == ore_type:
		return mults["secondary"]
	return mults["other"]


# Factions at war with the player never buy their veins.
static func can_buy(faction_id: String) -> bool:
	return not FactionAI.at_war("player", faction_id)


# Every faction's offer for this vein, in data order: { factionId, price, canBuy }.
static func buyer_quotes(vein: Dictionary) -> Array:
	var offers: Array = []
	for faction_id in GameData.FACTIONS:
		offers.append({ "factionId": faction_id, "price": quote(vein, faction_id), "canBuy": can_buy(faction_id) })
	return offers


# The highest price any willing buyer offers; 0 when nobody will buy.
static func best_offer(vein: Dictionary) -> int:
	var best := 0
	for offer in buyer_quotes(vein):
		if offer["canBuy"]:
			best = maxi(best, offer["price"])
	return best


# Soho's instant anonymous offer: a cut of the base quote (R§3.13 "Vein sale").
static func soho_quote(vein: Dictionary) -> int:
	return GameState.round_epsilon(quote(vein) * float(GameData.MARKET["soho"]["veinSaleRate"]))


# The faction behind a Soho sale: highest ore-matched quote among those not at
# war with the player, ties to data order; "" when none will buy. Never shown.
static func soho_buyer(vein: Dictionary) -> String:
	var buyer := ""
	var best := -1
	for offer in buyer_quotes(vein):
		if offer["canBuy"] and offer["price"] > best:
			buyer = offer["factionId"]
			best = offer["price"]
	return buyer


# Sells a vein through Soho: cash at soho_quote(), no relation or contact
# accrual, and not stamped `soldByPlayer` -- an objective must not reveal the buyer.
static func sell_through_soho(vein_id: String) -> Dictionary:
	if not Soho.is_unlocked():
		return { "ok": false, "reason": "Soho is closed to you." }
	var vein: Variant = Cultivating.find_vein(vein_id)
	if vein == null:
		return { "ok": false, "reason": "No such vein." }
	var buyer := soho_buyer(vein)
	if buyer == "":
		return { "ok": false, "reason": SOHO_NO_BUYER_REASON }
	var price := soho_quote(vein)
	var result := transfer_to_faction(vein_id, buyer, price, false, "", true)
	if not result.get("ok", false):
		return result

	Bank.credit(price, "Sold vein through Soho")
	BusinessStats.record_sale(price)
	EventBus.mark_changed()
	return { "ok": true, "price": price }


# Removes the vein from state.player.veins and re-creates it on its own site as
# site.factionVein via Factions.create_faction_vein(). Stamps `soldByPlayer` so
# Objectives' vein_sold_to_faction evaluator can tell a player sale apart from a
# natural NPC claim or rivalry capture. `price_override`: non-null only for
# Hakim's handback, forced to £0 -- a forced price means it isn't a genuine
# market sale, so `soldByPlayer` stays false (otherwise a handback could
# silently satisfy col_a1_nadia_vein over a vein Nadia never touched).
static func sell_to_faction(vein_id: String, faction_id: String, price_override: Variant = null, contact_id: String = "") -> Dictionary:
	var is_handback: bool = price_override != null
	if not is_handback and not can_buy(faction_id):
		return { "ok": false, "reason": AT_WAR_REASON }
	var vein: Variant = Cultivating.find_vein(vein_id)
	var price: int = price_override if is_handback else (quote(vein, faction_id) if vein != null else 0)
	return _sell(vein_id, faction_id, price, not is_handback, contact_id)


# A genuine player sale at a price the faction named (a lowball buyout,
# R§3.1 "Escalation"): sell_to_faction() at `price`, counted as a player sale.
static func sell_at_price(vein_id: String, faction_id: String, price: int) -> Dictionary:
	return _sell(vein_id, faction_id, price, true, "")


static func _sell(vein_id: String, faction_id: String, price: int, count_as_player_sale: bool, contact_id: String) -> Dictionary:
	var result := transfer_to_faction(vein_id, faction_id, price, count_as_player_sale, contact_id)
	if not result.get("ok", false):
		return result

	Bank.credit(price, "Sold vein to %s" % faction_id.capitalize())
	BusinessStats.record_sale(price)
	EventBus.mark_changed()
	return { "ok": true, "price": price, "factionId": faction_id, "factionVeinId": result["factionVeinId"] }


# Everything sell_to_faction() does *except* paying the player. Split out so
# Archie's cut-and-risk lane (Economy.execute_sale) can move the vein
# immediately while cash stays contingent on the mugging roll, settled later
# by Economy.complete_mugged_sale(); sell_to_faction() is just this plus an
# unconditional payout for risk-free lanes. `anonymous` (a Soho sale): no
# relation accrual, and the faction vein is stamped `anonymousSale` so no
# objective counts it and so names the buyer.
static func transfer_to_faction(vein_id: String, faction_id: String, price: int, count_as_player_sale: bool, contact_id: String = "", anonymous: bool = false) -> Dictionary:
	var vein: Variant = Cultivating.find_vein(vein_id)
	if vein == null:
		return { "ok": false, "reason": "No such vein." }

	var site: Variant = Sites.find_site(vein["siteId"])
	if site == null:
		return { "ok": false, "reason": "Site not found." }

	var player: Dictionary = GameState.state["player"]
	GuardKit.return_kit_to_inventory(vein)
	player["veins"] = player["veins"].filter(func(v): return v["id"] != vein_id)
	Sites.release_vein_slot(vein)

	var faction_vein: Dictionary = Factions.create_faction_vein(faction_id, site, vein["growth"])
	faction_vein["soldByPlayer"] = count_as_player_sale
	if anonymous:
		faction_vein["anonymousSale"] = true
	if vein.has("boosts"):
		faction_vein["boosts"] = GameState.deep_copy(vein["boosts"])
	site["claimed"] = false
	site["factionVein"] = faction_vein

	MapEvents.queue_seed_claim(site["district"], faction_vein["id"], faction_id)

	# A vein sale's price counts toward the selling faction's tradeProgress
	# like any other trade -- a no-op at price 0 (Hakim's handback). Relation
	# reflects the trade that happened, not what lands in pocket once a
	# mugging roll settles.
	if not anonymous:
		RelationAccrual.accrue_faction(faction_id, price)
	# Same "a trade is a trade" reasoning, for whichever vendor's door this
	# sale went through ("" -- every non-vendor-door caller -- is a no-op).
	if contact_id != "":
		RelationAccrual.accrue_contact_trade(contact_id, price)

	Objectives.refresh()
	# Content-specific hook, same shape Sites.prospect() uses for
	# Collective.maybe_trigger_weather_beat() -- this generic sale lane
	# stays ignorant of which faction/objective it is.
	Collective.maybe_trigger_nadia_vein_done()
	Collective.maybe_trigger_a2_checkpoint()
	EventBus.mark_changed()
	return { "ok": true, "factionVeinId": faction_vein["id"] }


# Exact inverse of sell_to_faction(): a faction's site vein stops being theirs
# and re-enters state.player.veins at that faction's quote(), no cut, no
# mugging roll. Mirrors transfer_to_faction()'s bookkeeping in reverse --
# deep_copy the faction vein wholesale, erase factionId, site["claimed"]
# flips true and site["factionVein"] to null. Collective.maybe_trigger_
# nadia_vein_done() is deliberately not called here: buying always clears
# site.factionVein, so it can never satisfy col_a1_nadia_vein's live-vein requirement.
static func buy_from_faction(vein_id: String, faction_id: String, contact_id: String = "") -> Dictionary:
	var site: Variant = _find_site_with_faction_vein(vein_id, faction_id)
	if site == null:
		return { "ok": false, "reason": "No such vein." }

	var faction_vein: Dictionary = site["factionVein"]
	var price: int = quote(faction_vein, faction_id)
	var player: Dictionary = GameState.state["player"]
	if player["cash"] < price:
		return { "ok": false, "reason": "Not enough cash." }

	_take_from_faction(site)
	Bank.debit(price, "Bought vein from %s" % faction_id.capitalize())

	# Same "a trade is a trade" reasoning as transfer_to_faction() -- relation
	# reflects trade volume regardless of which direction the vein moved.
	RelationAccrual.accrue_faction(faction_id, price)
	# Ditto, for the vendor whose door this buy-back went through ("" --
	# map.gd's direct Buy button has no contact conversation -- is a no-op).
	if contact_id != "":
		RelationAccrual.accrue_contact_trade(contact_id, price)

	Objectives.refresh()
	BusinessQuest.maybe_trigger_proposition()
	EventBus.mark_changed()
	return { "ok": true, "price": price, "factionId": faction_id }


# A faction's vein handed to the player with no money changing hands (a
# truce's vein swap). No relation accrual: nothing was traded.
static func transfer_from_faction(vein_id: String, faction_id: String) -> Dictionary:
	var site: Variant = _find_site_with_faction_vein(vein_id, faction_id)
	if site == null:
		return { "ok": false, "reason": "No such vein." }
	_take_from_faction(site)
	Objectives.refresh()
	BusinessQuest.maybe_trigger_proposition()
	EventBus.mark_changed()
	return { "ok": true }


# The site's faction vein becomes a player vein on the same site.
static func _take_from_faction(site: Dictionary) -> void:
	var faction_vein: Dictionary = site["factionVein"]
	var player_vein: Dictionary = GameState.deep_copy(faction_vein)
	player_vein.erase("weakened")
	player_vein.erase("factionId")
	player_vein.erase("kit")
	player_vein["guardKit"] = {}
	GameState.state["player"]["veins"].append(player_vein)
	site["claimed"] = true
	site["factionVein"] = null
	MapEvents.queue_seed_claim(site["district"], faction_vein["id"], "player")


static func _find_site_with_faction_vein(vein_id: String, faction_id: String) -> Variant:
	for site in Sites.sites_with_faction_vein(faction_id):
		if site["factionVein"]["id"] == vein_id:
			return site
	return null
