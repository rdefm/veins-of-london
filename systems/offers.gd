class_name Offers
extends RefCounted

# Pending sales offers and their immutable quotes. Accepted entries become
# the ledger fulfilment/settlement (systems/contracts.gd) consume, carrying
# the offer's quote as signedQuote (R§3.10 "Offer price and expiry").

# Caps pending source:"random" offers only; scripted and renewal offers
# never count toward it (R§3.10 "Offer sourcing").
const PENDING_CAP := 4
const RANDOM_ONE_OFF_DEADLINE_MIN_DAYS := 3
const RANDOM_ONE_OFF_DEADLINE_MAX_DAYS := 7
const CONTRACT_MULTIPLIER := 1.25
const SALES_LEVEL_BONUS := 0.05
# Mixed one-offs (request.types.size() > 1): every requested type beyond
# the first adds this many days to the deadline and this bonus to payment.
const MIXED_TYPE_QTY_MIN := 2
const MIXED_TYPE_QTY_MAX := 5
const MIXED_EXTRA_TYPE_DEADLINE_DAYS := 2
const MIXED_EXTRA_TYPE_BONUS := 0.20
# Every offer's weekday is Monday (Calendar weekday index 0): a recurring
# contract falls due on the rollover into each Monday (R§3.10 "Weekly cadence").
const RECURRING_WEEKDAY := 0
const SOURCE_FAVOUR := "favour"
const SOURCE_ASSAY := "assay"
const SOURCE_PROPOSAL := "proposal"


static func pending_offers() -> Array:
	return GameState.state["sales"]["pendingOffers"]


static func random_pending_count() -> int:
	var count := 0
	for offer in pending_offers():
		if offer.get("source", "") == "random":
			count += 1
	return count


static func active_contracts() -> Array:
	return GameState.state["sales"]["activeContracts"]


static func sales_skill() -> int:
	var contact_id: Variant = Contacts.sales_contact()
	if contact_id == null:
		return 1
	return int(GameState.state["contacts"][contact_id].get("salesSkill", 1))


# Daily random-offer roll: offers.json randomChance, base + perSalesLevel ×
# (Sales level − 1), capped at max (R§3.10 "Offer sourcing").
static func random_offer_chance() -> float:
	var c: Dictionary = GameData.OFFER_RANDOM_CHANCE
	return minf(float(c["max"]), float(c["base"]) + float(c["perSalesLevel"]) * float(sales_skill() - 1))


static func daily_tick() -> void:
	expire_pending_offers()
	_maybe_guild_commission()
	_maybe_assay_commission()
	if random_pending_count() >= PENDING_CAP:
		return
	# An unpaid Sales occupant sources nothing; an unassigned room isn't gated
	# here since it never owes a wage (business-spec.md).
	for sales_id in Contacts.contacts_in_room("ops"):
		if not Payroll.is_working(sales_id):
			return
	if not Rng.chance(random_offer_chance()):
		return
	create_offer(random_variety_template())


# Sworn Guild: a high-margin commission may land in the pending list, one at a
# time, outside the random-offer cap (Perks.commission_params).
static func _maybe_guild_commission() -> void:
	var params := Perks.commission_params()
	if params.is_empty():
		return
	for offer in pending_offers():
		if offer.get("source", "") == "commission":
			return
	if not Rng.chance(float(params["chancePerDay"])):
		return
	var template: Dictionary = GameData.OFFER_TEMPLATES.get(Rng.rand_from(params["templates"]), {})
	if template.is_empty():
		return
	template = template.duplicate(true)
	template["request"] = _commission_request(params)
	var result := create_offer(template, true)
	if result["ok"]:
		var quote: Dictionary = result["offer"]["quote"]
		quote["payment"] = int(round(float(quote["payment"]) * float(params["margin"])))
		Notify.push("The Guild has a commission for you.", Notify.CATEGORY_INFO)


# A random good from the perk's pool in a random volume.
static func _commission_request(params: Dictionary) -> Dictionary:
	var request: Dictionary = Rng.rand_from(params["goods"]).duplicate()
	request["qty"] = Rng.randi_range(int(params["qtyMin"]), int(params["qtyMax"]))
	return request


# Wren's assay commission (offers.json assay): once its flag is set, one
# pending at a time, refused like a random offer when the cap is full.
static func _maybe_assay_commission() -> void:
	var cfg: Dictionary = GameData.OFFER_ASSAY
	if not GameState.state["flags"].get(cfg["unlockFlag"], false):
		return
	for offer in pending_offers():
		if offer.get("source", "") == SOURCE_ASSAY:
			return
	if not Rng.chance(float(cfg["chancePerDay"])):
		return
	create_assay_commission()


# Issues one assay commission now: a recipe item picked by the variety ramp, at
# the player's best rank for it or one above, paid at the quote x margin.
static func create_assay_commission() -> Dictionary:
	var cfg: Dictionary = GameData.OFFER_ASSAY
	var recipe_key := _pick_weighted(variety_weights(int(GameState.state["world"]["day"])), "consumable:").trim_prefix("consumable:")
	var template: Dictionary = GameData.OFFER_TEMPLATES[cfg["template"]].duplicate(true)
	template["request"] = {
		"kind": "consumable", "type": recipe_key,
		"qty": Rng.randi_range(int(cfg["qtyMin"]), int(cfg["qtyMax"])),
		"minTier": assay_rank(recipe_key),
	}
	var result := create_offer(template)
	if result["ok"]:
		var quote: Dictionary = result["offer"]["quote"]
		quote["payment"] = int(round(float(quote["payment"]) * float(cfg["margin"])))
		Notify.push(cfg["notify"], Notify.CATEGORY_INFO)
	return result


# The rank an assay commission demands: the player's best rank for the item
# (1 if none), 50/50 plus one even when locked, capped at assay.maxRank.
static func assay_rank(recipe_key: String) -> int:
	var rank := Lab.item_tier(recipe_key)
	if Rng.chance(0.5):
		rank += 1
	return mini(rank, int(GameData.OFFER_ASSAY["maxRank"]))


# A completely delivered assay commission adds the Guild relation it promised.
static func note_assay_complete(contract: Dictionary) -> void:
	if contract.get("templateId", "") == GameData.OFFER_ASSAY["template"]:
		Factions.adjust_player_relation("guild", int(GameData.OFFER_ASSAY["relation"]), "trade")


static func random_templates() -> Array:
	var templates: Array = []
	for template in GameData.OFFER_TEMPLATES.values():
		if template.get("source", "") == "random":
			templates.append(template)
	return templates


# R§3.10 "Offer sourcing": a random one-off for an item picked by the day's
# variety weights (every ore type and recipe item).
static func random_variety_template() -> Dictionary:
	var picked := _pick_weighted(variety_weights(int(GameState.state["world"]["day"])), "")
	var parts := picked.split(":")
	return { "id": "random_%s_%s" % [parts[0], parts[1]], "source": "random", "contractType": "oneOff", "request": { "kind": parts[0], "type": parts[1] } }


# A weighted pick among the `weights` keys starting with `prefix`.
static func _pick_weighted(weights: Dictionary, prefix: String) -> String:
	var keys: Array = weights.keys().filter(func(k: String) -> bool: return k.begins_with(prefix))
	var total := 0.0
	for key in keys:
		total += float(weights[key])
	var roll := Rng.randf() * total
	var picked: String = keys[keys.size() - 1]
	for key in keys:
		roll -= float(weights[key])
		if roll < 0.0:
			picked = key
			break
	return picked


# "kind:type" -> weight for every requestable item on `day`.
static func variety_weights(day: int) -> Dictionary:
	var starts: Dictionary = GameData.OFFER_VARIETY["startWeights"]
	var weights := {}
	for ore_type in GameData.ORE_TYPES:
		weights["ore:%s" % ore_type] = ramp_weight(float(starts["ore"]), day)
	for recipe_key in GameData.RECIPES:
		if recipe_key == Cultivating.ROOT_FEED and not RecipeKnowledge.owns_rung(recipe_key, "base"):
			continue
		var cls := "unknownRecipe"
		if recipe_key == "timePearl":
			cls = "pearl"
		elif Lab.is_known(recipe_key):
			cls = "knownRecipe"
		weights["consumable:%s" % recipe_key] = ramp_weight(float(starts[cls]), day)
	return weights


# 0 at variety.startDay, 1 at variety.endDay and after; shared ramp for
# anything that drifts from a starting bias to a uniform pick.
static func ramp_progress(day: int) -> float:
	var start := float(GameData.OFFER_VARIETY["startDay"])
	var end := float(GameData.OFFER_VARIETY["endDay"])
	return clampf((float(day) - start) / (end - start), 0.0, 1.0)


# A weight easing linearly from `start_weight` to 1 (uniform) over the ramp.
static func ramp_weight(start_weight: float, day: int) -> float:
	return lerpf(start_weight, 1.0, ramp_progress(day))


static func create_scripted_offer(template_id: String) -> Dictionary:
	var template: Dictionary = GameData.OFFER_TEMPLATES.get(template_id, {})
	if template.is_empty() or template.get("source", "") != "scripted":
		return { "ok": false, "reason": "Unknown scripted offer." }
	return create_offer(template)


static func create_offer(template: Dictionary, bypass_cap: bool = false) -> Dictionary:
	if not bypass_cap and random_pending_count() >= PENDING_CAP:
		return { "ok": false, "reason": "Pending offers are full." }
	var request: Dictionary = template.get("request", {}).duplicate(true)
	var contract_type: String = template.get("contractType", "oneOff")
	if contract_type != "oneOff" and contract_type != "recurring":
		return { "ok": false, "reason": "Invalid contract type." }
	if not _valid_request(request, contract_type):
		return { "ok": false, "reason": "Invalid offer request." }
	_fill_request_quantities(request, contract_type)
	var source: String = template.get("source", "random")
	var offer := _issue_offer(template.get("id", ""), source, contract_type, request, int(template.get("deadlineAfterDays", 0)), "")
	# Authored pay / term (landmark deals) replace the market quote and global term.
	if template.has("payment"):
		offer["quote"]["payment"] = int(template["payment"])
	if template.has("termWeeks"):
		offer["termWeeks"] = int(template["termWeeks"])
	if source == "random":
		var contact_id: Variant = Contacts.sales_contact()
		if contact_id != null:
			Contacts.award_contact_xp(contact_id, "sales", 5)
	EventBus.mark_changed()
	return { "ok": true, "offer": offer }


# R§3.10 "Renewal offer": an expired recurring contract's request and
# counterparty, quoted fresh today. Bypasses PENDING_CAP. A player proposal
# keeps its term and mark, is priced at today's ceiling, and returns {} when
# the faction won't renew.
static func create_renewal_offer(contract: Dictionary) -> Dictionary:
	var counterparty := ensure_counterparty(contract)
	var request: Dictionary = contract["request"].duplicate(true)
	var proposal: bool = contract.get("proposal", false)
	if proposal and not Proposals.would_renew(counterparty, request["kind"], request["type"]):
		return {}
	var offer := _issue_offer(contract.get("templateId", ""), "renewal", "recurring", request, 0, counterparty)
	if proposal:
		offer["proposal"] = true
		offer["termWeeks"] = int(contract["termWeeks"])
		offer["quote"]["payment"] = Proposals.ceiling_payment(counterparty, request["kind"], request["type"], int(request["qty"]))
	EventBus.mark_changed()
	return offer


# R§3.10 "Favours": an accepted goods favour signs at once as a one-off
# contract with the faction, due in days, at the favour's own payment.
static func sign_favour_contract(favour_id: String, faction_id: String, request: Dictionary, payment: int, days: int) -> Dictionary:
	return _sign_at_once(favour_id, SOURCE_FAVOUR, faction_id, request, payment, days)


# R§3.10 "Proposals": an accepted player proposal signs at once at the
# player's price (per week when weeks > 1), one-off or recurring.
static func sign_proposal_contract(faction_id: String, request: Dictionary, payment: int, weeks: int = 1) -> Dictionary:
	return _sign_at_once("", SOURCE_PROPOSAL, faction_id, request, payment, 0, weeks)


static func _sign_at_once(template_id: String, source: String, faction_id: String, request: Dictionary, payment: int, days: int, weeks: int = 1) -> Dictionary:
	var offer := _issue_offer(template_id, source, "recurring" if weeks > 1 else "oneOff", request, days, faction_id)
	offer["quote"]["payment"] = payment
	if weeks > 1:
		offer["termWeeks"] = weeks
	return accept_offer(offer["id"])


# Prices and appends one pending offer; an empty counterparty is picked.
static func _issue_offer(template_id: String, source: String, contract_type: String, request: Dictionary, deadline_after_days: int, counterparty: String) -> Dictionary:
	var today: int = GameState.state["world"]["day"]
	var quote := quote_for_request(request, sales_skill())
	var extra_types: int = maxi(0, quote["lines"].size() - 1)
	var sales: Dictionary = GameState.state["sales"]
	var offer := {
		"id": "offer-%d" % sales["nextOfferId"], "templateId": template_id,
		"source": source, "contractType": contract_type, "request": request,
		"createdDay": today, "expiresDay": today + GameData.OFFER_EXPIRY_DAYS, "weekday": RECURRING_WEEKDAY,
		"deadlineAfterDays": deadline_after_days,
		"extraTypeDeadlineDays": extra_types * MIXED_EXTRA_TYPE_DEADLINE_DAYS, "quote": quote,
		"counterparty": counterparty if counterparty != "" else pick_counterparty(template_id, request, int(quote["payment"])),
	}
	sales["nextOfferId"] += 1
	pending_offers().append(offer)
	return offer


# One quote.lines entry per requested type (single or mixed) so settle()
# never special-cases the two; quote.unitValue is kept for single-type callers.
static func quote_for_request(request: Dictionary, skill: int) -> Dictionary:
	var lines: Array = Contracts.request_lines(request)
	var extra_types: int = maxi(0, lines.size() - 1)
	var live_value := 0
	var quote_lines: Array = []
	for line in lines:
		var uv := unit_value(line["kind"], line["type"])
		var lv: int = Market.line_total(line["kind"], uv, int(line["qty"]))
		live_value += lv
		quote_lines.append({ "kind": line["kind"], "type": line["type"], "unitValue": uv, "liveValue": lv })
	var multiplier := CONTRACT_MULTIPLIER * (1.0 + MIXED_EXTRA_TYPE_BONUS * float(extra_types)) * (1.0 + SALES_LEVEL_BONUS * float(maxi(skill - 1, 0)))
	var payment := GameState.round_epsilon(float(live_value) * multiplier)
	var quote := { "liveValue": live_value, "payment": payment, "salesSkill": skill, "lines": quote_lines }
	if lines.size() == 1:
		quote["unitValue"] = quote_lines[0]["unitValue"]
	return quote


# Today's London quote (R§3.13), per Market.price_lot units of the kind.
static func unit_value(kind: String, item_type: String) -> int:
	return Market.quote(kind, item_type)


# R§3.10 "Counterparty": a template's authored counterparty wins;
# otherwise an offer paying at least smallOfferThreshold is weighted across
# every faction by identity, and a smaller one (or one no faction weights)
# goes to the Collective or the Firm by fit.
# `factions` is the state.factions dict to read relations from (a save being
# loaded); empty means the live GameState.
static func pick_counterparty(template_id: String, request: Dictionary, payment: int, factions: Dictionary = {}) -> String:
	var authored: String = GameData.OFFER_TEMPLATES.get(template_id, {}).get("counterparty", "")
	if authored != "":
		return authored
	if payment >= int(GameData.OFFER_COUNTERPARTY["smallOfferThreshold"]):
		var weights := identity_weights(request)
		if not weights.is_empty():
			return _weighted_pick(weights)
	return small_counterparty(request, factions)


# An offer or contract's counterparty, assigning one by pick_counterparty()
# first if it has none (old-save backfill).
static func ensure_counterparty(entry: Dictionary, factions: Dictionary = {}) -> String:
	if String(entry.get("counterparty", "")) == "":
		entry["counterparty"] = pick_counterparty(entry.get("templateId", ""), entry["request"], int(entry.get("quote", entry.get("signedQuote", {})).get("payment", 0)), factions)
	return entry["counterparty"]


# Ore goods weight each faction crafting with that ore by 1; item goods
# weight each faction consuming them by its base weekly qty.
static func identity_weights(request: Dictionary) -> Dictionary:
	var weights := {}
	for line in Contracts.request_lines(request):
		if line["kind"] == "ore":
			for faction_id in Factions.factions_crafting_with_ore(line["type"]):
				weights[faction_id] = int(weights.get(faction_id, 0)) + 1
		else:
			for faction_id in Factions.factions_consuming(line["type"]):
				weights[faction_id] = int(weights.get(faction_id, 0)) + Factions.consumption_qty(faction_id, line["type"])
	return weights


# Collective for life/emotion goods, Firm for physics goods (an item counts
# as its recipe's ingredient ores); anything else, or both, goes to the one
# the player stands better with, a tie rolled.
static func small_counterparty(request: Dictionary, factions: Dictionary = {}) -> String:
	var ores := {}
	for line in Contracts.request_lines(request):
		if line["kind"] == "ore":
			ores[line["type"]] = true
		else:
			for ore_type in GameData.RECIPES.get(line["type"], {}).get("ingredients", {}):
				ores[ore_type] = true
	var collective_fit: bool = ores.has("life") or ores.has("emotion")
	var firm_fit: bool = ores.has("physics")
	if collective_fit != firm_fit:
		return "collective" if collective_fit else "firm"
	if factions.is_empty():
		factions = GameState.state["factions"]
	var collective_rel := int(factions["collective"]["relation"])
	var firm_rel := int(factions["firm"]["relation"])
	if collective_rel != firm_rel:
		return "collective" if collective_rel > firm_rel else "firm"
	return Rng.rand_from(["collective", "firm"])


static func _weighted_pick(weights: Dictionary) -> String:
	var total := 0
	for weight in weights.values():
		total += int(weight)
	var roll := Rng.randf() * float(total)
	var last := ""
	for faction_id in weights:
		last = faction_id
		roll -= float(weights[faction_id])
		if roll < 0.0:
			return faction_id
	return last


static func accept_offer(offer_id: String) -> Dictionary:
	var pending := pending_offers()
	for index in pending.size():
		var offer: Dictionary = pending[index]
		if offer["id"] != offer_id:
			continue
		if is_expired(offer):
			pending.remove_at(index)
			_note_poach_lapsed(offer)
			BusinessQuest.note_starter_closed(offer.get("templateId", ""), false)
			BusinessQuest.note_recurring_closed(offer.get("templateId", ""))
			EventBus.mark_changed()
			return { "ok": false, "reason": "Offer expired." }
		if offer.has("poach"):
			return { "ok": false, "reason": "A rival has undercut this renewal. Match it or let it go." }
		if _duplicates_live_proposal(offer):
			return { "ok": false, "reason": Proposals.REASON_DUPLICATE }
		var proposal: bool = offer.get("proposal", false) or offer["source"] == SOURCE_PROPOSAL
		var sales: Dictionary = GameState.state["sales"]
		var accepted_day: int = GameState.state["world"]["day"]
		var due_day := accepted_day + Rng.randi_range(RANDOM_ONE_OFF_DEADLINE_MIN_DAYS, RANDOM_ONE_OFF_DEADLINE_MAX_DAYS)
		if offer["contractType"] == "recurring":
			due_day = Calendar.next_weekday_after(accepted_day, int(offer["weekday"]))
		elif offer["source"] == "scripted" or offer["source"] == SOURCE_FAVOUR or offer["source"] == SOURCE_ASSAY:
			due_day = accepted_day + int(offer["deadlineAfterDays"])
		# Extra requested types were fixed at offer-creation (quote) time; their
		# deadline bonus applies on top of whichever base above was picked.
		due_day += int(offer.get("extraTypeDeadlineDays", 0))
		var contract := { "id": "contract-%d" % sales["nextContractId"], "periodId": "period-%d" % sales["nextPeriodId"], "offerId": offer_id, "templateId": offer["templateId"], "contractType": offer["contractType"], "request": offer["request"].duplicate(true), "signedQuote": offer["quote"].duplicate(true), "acceptedDay": accepted_day, "dueDay": due_day, "weekday": offer["weekday"], "delivered": {}, "status": "active", "counterparty": ensure_counterparty(offer) }
		if proposal:
			contract["proposal"] = true
			var line: Dictionary = contract["request"]
			contract["relationGain"] = Proposals.relation_gain(contract["counterparty"], line["kind"], line["type"], int(line["qty"]), int(contract["signedQuote"]["payment"]))
		Contracts.start_period(contract)
		if contract["contractType"] == "recurring":
			Contracts.start_term(contract, accepted_day, int(offer.get("termWeeks", 0)))
			# A proposal's term is exactly termWeeks paid periods.
			if proposal:
				contract["expiryDay"] = due_day + (int(contract["termWeeks"]) - 1) * Calendar.days_per_week()
		sales["nextContractId"] += 1
		sales["nextPeriodId"] += 1
		pending.remove_at(index)
		active_contracts().append(contract)
		sales["priorityOrder"].append(contract["id"])
		EventBus.mark_changed()
		return { "ok": true, "contract": contract }
	return { "ok": false, "reason": "Offer not found." }


# R§3.10 "Poach": keeps a poached renewal by matching the rival's payment,
# then accepts it at that price.
static func match_poach(offer_id: String) -> Dictionary:
	for offer in pending_offers():
		if offer["id"] != offer_id:
			continue
		if not offer.has("poach"):
			return { "ok": false, "reason": "No rival offer to match." }
		if _duplicates_live_proposal(offer):
			return { "ok": false, "reason": Proposals.REASON_DUPLICATE }
		if not is_expired(offer):
			offer["quote"]["payment"] = int(offer["poach"]["payment"])
			offer.erase("poach")
		return accept_offer(offer_id)
	return { "ok": false, "reason": "Offer not found." }


# A proposal renewal can't sign while its faction and good are already contracted.
static func _duplicates_live_proposal(offer: Dictionary) -> bool:
	return offer.get("proposal", false) and Proposals.has_live_contract(offer["counterparty"], offer["request"]["kind"], offer["request"]["type"])


# A poached renewal leaving the pending list unmatched goes to the rival.
static func _note_poach_lapsed(offer: Dictionary) -> void:
	if offer.has("poach"):
		FactionAI.poach_lapsed(offer)


static func decline_offer(offer_id: String) -> Dictionary:
	var pending := pending_offers()
	for index in pending.size():
		if pending[index]["id"] == offer_id:
			var template_id: String = pending[index].get("templateId", "")
			_note_poach_lapsed(pending[index])
			pending.remove_at(index)
			BusinessQuest.note_starter_closed(template_id, false)
			BusinessQuest.note_recurring_closed(template_id)
			EventBus.mark_changed()
			return { "ok": true }
	return { "ok": false, "reason": "Offer not found." }


static func is_expired(offer: Dictionary) -> bool:
	return int(offer["expiresDay"]) <= int(GameState.state["world"]["day"])


static func expire_pending_offers() -> void:
	var pending := pending_offers()
	var changed := false
	for index in range(pending.size() - 1, -1, -1):
		if is_expired(pending[index]):
			var template_id: String = pending[index].get("templateId", "")
			_note_poach_lapsed(pending[index])
			pending.remove_at(index)
			BusinessQuest.note_starter_closed(template_id, false)
			BusinessQuest.note_recurring_closed(template_id)
			changed = true
	if changed:
		EventBus.mark_changed()


# business-spec.md "Offer and contract types": mixed requests are one-off
# only; a recurring template always stays single-type.
static func _valid_request(request: Dictionary, contract_type: String) -> bool:
	if request.has("types"):
		if contract_type != "oneOff":
			return false
		var types: Array = request["types"]
		if types.size() < 2:
			return false
		for line in types:
			if not (line is Dictionary and _valid_request_line(line)):
				return false
		return true
	return _valid_request_line(request)


static func _valid_request_line(line: Dictionary) -> bool:
	var kind: String = line.get("kind", "")
	var item_type: String = line.get("type", "")
	return (kind == "ore" and GameData.ORE_TYPES.has(item_type)) or (kind == "consumable" and GameData.CONSUMABLE_PRICES.has(item_type))


# Random one-offs/recurring roll a qty from offers.json randomQty when the
# template omits one; a mixed one-off's per-type qty band is 2-5 regardless
# of source (business-spec.md).
static func _fill_request_quantities(request: Dictionary, contract_type: String) -> void:
	if request.has("types"):
		for line in request["types"]:
			if not line.has("qty"):
				line["qty"] = Rng.randi_range(MIXED_TYPE_QTY_MIN, MIXED_TYPE_QTY_MAX)
		return
	if not request.has("qty"):
		var band: Dictionary = GameData.OFFER_RANDOM_QTY[contract_type]
		request["qty"] = Rng.randi_range(int(band["min"]), int(band["max"]))
