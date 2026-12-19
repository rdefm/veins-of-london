class_name Proposals
extends RefCounted

# Player-proposed contracts, one-off or weekly: price ceiling, daily faction
# mood, refusal lock and signing (R§3.10 "Proposals"). Tunables: offers.json proposal.

const VERDICT_ACCEPT := "accept"
const VERDICT_TOUCH := "touch"
const VERDICT_DEAR := "dear"
const MODAL := "propose_contract"
const FILTER_ALL := "all"
const EPSILON := 0.000001
# PROSE-REVIEW: the reasons a proposal is unavailable.
const REASON_UNMET := "You haven't met them."
const REASON_NO_SALES := "Nobody's working Sales."
const REASON_HOSTILE := "Hostile. Not taking proposals."
const REASON_DUPLICATE := "Already supplying them this."
const REASON_REFUSED := "Refused. Try again tomorrow."


static func _cfg() -> Dictionary:
	return GameData.OFFER_PROPOSAL


static func _today() -> int:
	return int(GameState.state["world"]["day"])


# Every good that can be offered: ore in canonical order, then recipe items.
static func all_goods() -> Array:
	var goods: Array = []
	for ore_type in GameData.CANONICAL_ORE_TYPES:
		goods.append({ "kind": "ore", "type": ore_type })
	for recipe_key in GameData.RECIPES:
		if GameData.CONSUMABLE_PRICES.has(recipe_key):
			goods.append({ "kind": "consumable", "type": recipe_key })
	return goods


# The goods under an ore filter chip; a multi-ore item sits under each ore.
static func goods_for_filter(ore_filter: String) -> Array:
	return all_goods().filter(func(good: Dictionary) -> bool:
		return ore_filter == FILTER_ALL or Contracts.request_ore_types(good).has(ore_filter))


# Met, non-Hostile factions in data order.
static func open_factions() -> Array:
	var result: Array = []
	for faction_id in GameData.FACTIONS:
		if Exchange.has_met(faction_id) and FactionAI.player_stance(faction_id) != FactionAI.HOSTILE:
			result.append(faction_id)
	return result


static func qty_step(kind: String) -> int:
	return int(_cfg()["oreStep"]) if kind == "ore" else 1


static func clamp_qty(kind: String, qty: int) -> int:
	var step := qty_step(kind)
	var snapped_qty := roundi(float(qty) / step) * step
	return clampi(snapped_qty, maxi(step, int(_cfg()["qtyMin"])), int(_cfg()["qtyMax"]))


# 1 is a one-off; more is that many weekly periods.
static func clamp_weeks(weeks: int) -> int:
	return clampi(weeks, 1, int(_cfg()["weeksMax"]))


static func clamp_price(price: int) -> int:
	return maxi(int(_cfg()["priceStep"]), price)


# The sheet's starting volume (their want, else a small default) and price.
static func default_pitch(faction_id: String, kind: String, good_type: String) -> Dictionary:
	var wanted := Exchange.wanted_qty(faction_id, kind, good_type)
	var qty: int = wanted if wanted > 0 else int(_cfg()["defaultQty"][kind])
	var step := int(_cfg()["priceStep"])
	var price := roundi(Market.quote(kind, good_type) * float(_cfg()["openingMult"]) / step) * step
	return { "qty": clamp_qty(kind, qty), "price": clamp_price(price), "weeks": clamp_weeks(int(_cfg()["defaultWeeks"])) }


# Today's mood toward the player, within ±moodRange: stable for a game seed,
# faction and day, so reopening, loading or Rewind never rerolls it.
static func mood(faction_id: String) -> float:
	var key := "%d|mood|%s|%d" % [int(GameState.state["world"]["rollSeed"]), faction_id, _today()]
	return (Rng.stable_unit(key) * 2.0 - 1.0) * float(_cfg()["moodRange"])


# The ceiling and its parts for qty units: { quote, wanted, base, relation,
# salesLevel, sales, mood, moodRange, lady, ladyPotential, exact, sure, top,
# ceiling }. sure/top/ceiling are £ per Market.price_lot(kind) units; ceiling
# includes today's mood. lady is the running Be a Lady's share, ladyPotential
# what one would add while none runs. While Prophet's Breath runs (exact), sure
# and top are the ceiling itself.
static func terms(faction_id: String, kind: String, good_type: String, qty: int) -> Dictionary:
	var cfg := _cfg()
	var london := Market.quote(kind, good_type)
	var wanted := Exchange.wanted_qty(faction_id, kind, good_type)
	var share := clampf(float(wanted) / float(maxi(qty, 1)), 0.0, 1.0)
	var base := lerpf(float(cfg["resaleMult"]), float(cfg["wantedMult"]), share)
	var cap := float(cfg["relationCap"])
	var relation := clampf(float(GameState.state["factions"][faction_id]["relation"]) / float(cfg["relationDivisor"]), -cap, cap)
	var level := Offers.sales_skill()
	var sales := float(cfg["salesPerLevel"]) * float(maxi(level - 1, 0))
	var spread := float(cfg["moodRange"])
	var today_mood := mood(faction_id)
	var per_level := float(cfg["ladyPerLevel"])
	var lady := per_level * float(ActiveEffects.lady_level())
	var potential := 0.0 if ActiveEffects.lady_active() else per_level * float(lady_preview_level())
	var mult := base + relation + sales + lady
	var ceiling := london * (mult + today_mood)
	var exact := ActiveEffects.prophets_breath_active()
	return {
		"quote": london, "wanted": wanted, "base": base, "relation": relation,
		"salesLevel": level, "sales": sales, "mood": today_mood, "moodRange": spread,
		"lady": lady, "ladyPotential": potential, "exact": exact,
		"sure": ceiling if exact else london * (mult - spread),
		"top": ceiling if exact else london * (mult + spread),
		"ceiling": ceiling,
	}


# The Be a Lady level to preview: the best unit held (shared or stash), else
# the tier the player's crafting turns out, else 1.
static func lady_preview_level() -> int:
	for tier in range(GameData.ACTIVE_EFFECTS["durationByLevel"].size() - 1, 0, -1):
		if Stash.player_item_tier_qty(ActiveEffects.LADY, tier) > 0:
			return tier
	return Lab.item_tier(ActiveEffects.LADY)


# What the player can tell without knowing today's mood.
static func verdict(proposal_terms: Dictionary, price: int) -> String:
	if price <= float(proposal_terms["sure"]) + EPSILON:
		return VERDICT_ACCEPT
	if price <= float(proposal_terms["top"]) + EPSILON:
		return VERDICT_TOUCH
	return VERDICT_DEAR


static func _refusal_key(faction_id: String, kind: String, good_type: String) -> String:
	return "%s|%s:%s" % [faction_id, kind, good_type]


# A renewal is only offered while the faction still wants the good and is not
# Hostile (R§3.10 "Renewal offer").
static func would_renew(faction_id: String, kind: String, good_type: String) -> bool:
	return Exchange.wanted_qty(faction_id, kind, good_type) > 0 and FactionAI.player_stance(faction_id) != FactionAI.HOSTILE


# Today's ceiling for the whole volume, in whole £ per lot.
static func ceiling_payment(faction_id: String, kind: String, good_type: String, qty: int) -> int:
	var price := floori(float(terms(faction_id, kind, good_type, qty)["ceiling"]) + EPSILON)
	return Market.line_total(kind, price, qty)


# A live contract of any source for this faction and good.
static func has_live_contract(faction_id: String, kind: String, good_type: String) -> bool:
	for contract in Contracts.active_contracts():
		if contract.get("counterparty", "") != faction_id:
			continue
		for line in Contracts.request_lines(contract["request"]):
			if line["kind"] == kind and line["type"] == good_type:
				return true
	return false


# Why this faction and good can't be proposed right now; "" when it can.
static func blocked_reason(faction_id: String, kind: String, good_type: String) -> String:
	if not Exchange.has_met(faction_id):
		return REASON_UNMET
	if not Contracts.has_staffed_sales():
		return REASON_NO_SALES
	if FactionAI.player_stance(faction_id) == FactionAI.HOSTILE:
		return REASON_HOSTILE
	if has_live_contract(faction_id, kind, good_type):
		return REASON_DUPLICATE
	var refused: Dictionary = GameState.state["sales"]["proposalRefused"]
	if int(refused.get(_refusal_key(faction_id, kind, good_type), -1)) == _today():
		return REASON_REFUSED
	return ""


# Opens the proposal sheet; an empty faction or good takes the first available.
static func open_sheet(faction_id: String = "", kind: String = "ore", good_type: String = "") -> void:
	var factions := open_factions()
	if factions.is_empty():
		return
	Modal.open(MODAL, _sheet_data(
		faction_id if faction_id != "" else String(factions[0]), kind,
		good_type if good_type != "" else String(GameData.CANONICAL_ORE_TYPES[0]), FILTER_ALL))


# Changes the open sheet's faction or good, resetting volume and price.
static func select(faction_id: String, kind: String, good_type: String) -> void:
	var data: Dictionary = GameState.state["modal"]["data"]
	var weeks: int = data["weeks"]
	data.merge(_sheet_data(faction_id, kind, good_type, data["filter"]), true)
	data["weeks"] = weeks
	EventBus.mark_changed()


# Sets the ore filter, moving to its first good when the current one drops out.
static func set_filter(ore_filter: String) -> void:
	var data: Dictionary = GameState.state["modal"]["data"]
	data["filter"] = ore_filter
	var goods := goods_for_filter(ore_filter)
	if goods.has({ "kind": data["kind"], "type": data["type"] }):
		EventBus.mark_changed()
		return
	select(data["factionId"], goods[0]["kind"], goods[0]["type"])


static func _sheet_data(faction_id: String, kind: String, good_type: String, ore_filter: String) -> Dictionary:
	var data := { "factionId": faction_id, "kind": kind, "type": good_type, "filter": ore_filter }
	data.merge(default_pitch(faction_id, kind, good_type))
	return data


# Relation each filled period of a player proposal earns, from its pay per
# period against today's London quote and want (R§3.10 "Contract relation").
static func relation_gain(faction_id: String, kind: String, good_type: String, qty: int, payment: int) -> int:
	var cfg: Dictionary = GameData.OFFER_RELATION
	if Exchange.wanted_qty(faction_id, kind, good_type) <= 0:
		return int(cfg["unwantedGain"])
	var cheap := floori(Market.quote(kind, good_type) * float(cfg["cheapMult"]) + EPSILON)
	if payment <= Market.line_total(kind, cheap, qty):
		return int(cfg["ownCheapGain"])
	return int(cfg["ownGain"])


# Puts the proposal to the faction. At or under the ceiling it signs at once;
# over it, that faction and good are shut until tomorrow.
static func send(faction_id: String, kind: String, good_type: String, qty: int, price: int, weeks: int = 1) -> Dictionary:
	var reason := blocked_reason(faction_id, kind, good_type)
	if reason != "":
		return { "ok": false, "reason": reason }
	var amount := clamp_qty(kind, qty)
	if price > float(terms(faction_id, kind, good_type, amount)["ceiling"]) + EPSILON:
		GameState.state["sales"]["proposalRefused"][_refusal_key(faction_id, kind, good_type)] = _today()
		EventBus.mark_changed()
		return { "ok": true, "accepted": false }
	var request := { "kind": kind, "type": good_type, "qty": amount }
	var result := Offers.sign_proposal_contract(faction_id, request, Market.line_total(kind, price, amount), clamp_weeks(weeks))
	if not result["ok"]:
		return result
	return { "ok": true, "accepted": true, "contract": result["contract"] }
