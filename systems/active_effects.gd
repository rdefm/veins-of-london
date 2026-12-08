class_name ActiveEffects
extends RefCounted

# Timed out-of-combat item effects: state.player.activeEffects is a list of
# { item, level, expiresAtBlock } (R§2). expiresAtBlock is an absolute block
# index (day × blocks-per-day + timeBlock); an effect holds while the current
# absolute block is below it. Durations by item level and the usable item
# list live in data/constants.json activeEffects.

const LADY := "beALady"
const PROPHETS_BREATH := "prophetsBreath"
const NAVVYS_DRAUGHT := "navvysDraught"
const HAPPY_ACCIDENT := "happyAccident"
const SECOND_IMPRESSION := "secondImpression"
# PROSE-REVIEW: preview tag on a max-rolled cultivate/harvest figure.
const LADY_TAG := "(Lady)"


static func absolute_block() -> int:
	var world: Dictionary = GameState.state["world"]
	return int(world["day"]) * TimeSystem.BLOCKS_PER_DAY + int(world["timeBlock"])


static func duration_for_level(level: int) -> int:
	var table: Array = GameData.ACTIVE_EFFECTS["durationByLevel"]
	return int(table[clampi(level, 1, table.size() - 1)])


static func usable_items() -> Array:
	return GameData.ACTIVE_EFFECTS["items"]


static func effects() -> Array:
	return GameState.state["player"]["activeEffects"]


static func find(item: String) -> Variant:
	for effect in effects():
		if effect["item"] == item and int(effect["expiresAtBlock"]) > absolute_block():
			return effect
	return null


static func is_active(item: String) -> bool:
	return find(item) != null


# One-line "what it does" for an effect item, from recipes.json effectText.
static func effect_text(item: String) -> String:
	return str(GameData.RECIPES.get(item, {}).get("effectText", ""))


static func blocks_left(effect: Dictionary) -> int:
	return maxi(0, int(effect["expiresAtBlock"]) - absolute_block())


static func lady_active() -> bool:
	return is_active(LADY)


# The running Be a Lady's level (its unit's tier), 0 when none runs.
static func lady_level() -> int:
	var effect = find(LADY)
	return int(effect["level"]) if effect != null else 0


static func prophets_breath_active() -> bool:
	return is_active(PROPHETS_BREATH)


# The max and current HP a running Navvy's Draught adds to the next fight
# (its recipe effectPower at the unit's level), 0 when none runs.
static func navvy_bonus() -> int:
	var effect = find(NAVVYS_DRAUGHT)
	if effect == null:
		return 0
	var powers: Array = GameData.RECIPES[NAVVYS_DRAUGHT]["effectPower"]
	return int(powers[clampi(int(effect["level"]), 1, powers.size() - 1)])


# Happy Accident's mod on the next prospecting read: level × observationPerLevel
# until one read spends it (the effect keeps running for crafts), else 0.
static func happy_observation_bonus() -> float:
	var effect = find(HAPPY_ACCIDENT)
	if effect == null or effect.get("observationSpent", false):
		return 0.0
	return float(effect["level"]) * float(GameData.ACTIVE_EFFECTS[HAPPY_ACCIDENT]["observationPerLevel"])


static func spend_happy_observation() -> void:
	var effect = find(HAPPY_ACCIDENT)
	if effect != null:
		effect["observationSpent"] = true


# Happy Accident's craft bonus while it runs: level × benchPerLevel, else 0.
static func happy_bench_bonus() -> float:
	var effect = find(HAPPY_ACCIDENT)
	if effect == null:
		return 0.0
	return float(effect["level"]) * float(GameData.ACTIVE_EFFECTS[HAPPY_ACCIDENT]["benchPerLevel"])


# Second Impression's boost on a relation gain: gain × (1 + pct/100), rounded
# to the nearest integer; losses and zero pass through, as does any gain
# while the effect is off. pct = the running unit's recipe effectPower.
static func boosted_relation_gain(amount: int) -> int:
	if amount <= 0:
		return amount
	var effect = find(SECOND_IMPRESSION)
	if effect == null:
		return amount
	var powers: Array = GameData.RECIPES[SECOND_IMPRESSION]["effectPower"]
	var pct: int = int(powers[clampi(int(effect["level"]), 1, powers.size() - 1)])
	return roundi(float(amount) * (100 + pct) / 100.0)


# Ends a running effect early (a fight spends Navvy's Draught).
static func end(item: String) -> void:
	var list: Array = effects()
	for i in range(list.size() - 1, -1, -1):
		if list[i]["item"] == item:
			list.remove_at(i)


# Consumes one unit (lowest level first) and starts the effect, or refreshes
# it to that unit's level and full duration if already running.
static func use(item: String, tier: int = 0) -> Dictionary:
	if not usable_items().has(item):
		return { "ok": false, "reason": "Can't use that here." }
	if Stash.player_item_qty(item) <= 0:
		return { "ok": false, "reason": "None left." }
	var taken: Array = Stash.player_item_take_one(item, tier)
	return apply(item, int(taken[0]["tier"]) if not taken.is_empty() else 1)


# Starts (or refreshes) `item`'s effect at `level`, drawing no stock.
static func apply(item: String, level: int) -> Dictionary:
	var blocks: int = duration_for_level(level)
	var day_table: Array = GameData.ACTIVE_EFFECTS.get(item, {}).get("daysByLevel", [])
	if not day_table.is_empty():
		blocks = int(day_table[clampi(level, 1, day_table.size() - 1)]) * TimeSystem.BLOCKS_PER_DAY
	var expires: int = absolute_block() + blocks
	var list: Array = effects()
	for i in range(list.size() - 1, -1, -1):
		if list[i]["item"] == item:
			list.remove_at(i)
	list.append({ "item": item, "level": level, "expiresAtBlock": expires })
	if item == PROPHETS_BREATH:
		RaidForecast.send_warnings()
	var name: String = GameData.RECIPES[item]["name"]
	# PROSE-REVIEW: active-effect start notification.
	Notify.push("%s taken. %d block%s." % [name, blocks, "" if blocks == 1 else "s"], Notify.CATEGORY_SUCCESS)
	EventBus.mark_changed()
	return { "ok": true, "level": level, "expiresAtBlock": expires }


# Drops every effect whose expiry block has been reached. TimeSystem calls
# this whenever the clock moves.
static func expire() -> void:
	var now := absolute_block()
	var list: Array = effects()
	for i in range(list.size() - 1, -1, -1):
		if int(list[i]["expiresAtBlock"]) <= now:
			list.remove_at(i)
