class_name Dial
extends RefCounted

# The Dial device mechanic (R§3.5): seeding, Movement crafting/seating,
# Complications (load/unload/cast), the charge pool, and Dial XP/leveling.
# Static funcs only, same discipline as sites.gd/crafting.gd.


# Dials are per-owner: owner_id "" is the player's (player.dial), a contact id is
# that contact's (contacts.<id>.dial). Stock and calc always come from the player.
static func dial_of(owner_id: String = "") -> Variant:
	if owner_id == "":
		return GameState.state["player"]["dial"]
	var contact: Variant = GameState.state["contacts"].get(owner_id)
	if contact is Dictionary:
		return contact.get("dial")
	return null


static func seed_success_chance() -> float:
	var player: Dictionary = GameState.state["player"]
	# Same shape as Crafting.craft_chance() (R§3.5), using DIAL_SEED_BASE_SUCCESS in place of a recipe's baseSuccess.
	var craft_term: float = min(0.95, GameData.DIAL_SEED_BASE_SUCCESS + (player["craftingSkill"] - 1) * 0.13 + Home.get_workshop_bonus())
	var cult_term: float = Cultivating.get_cult_chance(player["cultivatingSkill"])
	return clampf((craft_term + cult_term) / 2.0, 0.05, 0.95)


# Same shape as Sites.attempt_seed(): full cost spent regardless of outcome, one
# roll (R§3.5). Refused if player.dial is already non-null, the gift flag isn't
# set, or lens_ore isn't an ore type. Success loads a lens of lens_ore in slot 1,
# tier = crafting skill at seed (R§1.4 Lenses).
static func attempt_seed(lens_ore: String) -> Dictionary:
	var player: Dictionary = GameState.state["player"]
	if player["dial"] != null:
		return { "ok": false, "reason": "You already have a Dial." }
	if not GameState.state["flags"].get("dialGiftGranted", false):
		return { "ok": false, "reason": "You don't have the gift." }
	if not GameData.ORE_TYPES.has(lens_ore):
		return { "ok": false, "reason": "Choose a lens ore." }

	var cost: Dictionary = GameData.DIAL_SEED_COST
	var orichalchum: Dictionary = player["orichalchum"]
	for ore_type in cost:
		if orichalchum.get(ore_type, 0) < cost[ore_type]:
			return { "ok": false, "reason": "Not enough calc." }

	for ore_type in cost:
		orichalchum[ore_type] = orichalchum.get(ore_type, 0) - cost[ore_type]

	var success: bool = Rng.chance(seed_success_chance())
	if success:
		var dial: Dictionary = new_dial()
		dial["lenses"].append({ "ore": lens_ore, "tier": int(player["craftingSkill"]) })
		player["dial"] = dial
		Objectives.refresh_questline("dial")

	EventBus.mark_changed()
	return { "ok": true, "success": success }


# Used by combat.gd's round_rewind() and events.gd's rewind() as a fallback when
# no rewind consumable is available (R§3.9). Returns -1 if none loaded with charge.
static func find_loaded_rewind_complication_index() -> int:
	return find_loaded_complication_index("rewind")


# Index of the player's first loaded Complication of `recipe_key` while the Dial
# has charge to cast it; -1 if none.
static func find_loaded_complication_index(recipe_key: String) -> int:
	var dial: Variant = GameState.state["player"]["dial"]
	if dial == null or dial["currentCharge"] < 1:
		return -1
	var loaded: Array = dial["loadedComplications"]
	for i in range(loaded.size()):
		if loaded[i]["recipeKey"] == recipe_key:
			return i
	return -1


# Freshly seeded: no Movement, zero charge/regen; capacityMax is populated from
# level 1 regardless (R§3.5). Public: DebugStart.apply() seeds a bare Dial
# directly, bypassing attempt_seed()'s gate/cost/roll.
static func new_dial(day: int = -1) -> Dictionary:
	return {
		"level": 1,
		"xp": 0,
		"currentCharge": 0,
		"maxCharge": 0,
		"rechargeRate": 0,
		# Player-turn counter toward the tier-5 Recharge Movement's in-combat regen; reset on every (re)seat/unseat.
		"combatRegenTurnCounter": 0,
		# Guards daily_regen(); set to the seeding day so a Dial seeded today doesn't regen until tomorrow.
		"lastRegenDay": day if day >= 0 else GameState.state["world"]["day"],
		"capacityMax": capacity_max(1),
		"movement": null,
		"loadedComplications": [],
		# Loaded Lenses ({ ore, tier }), at most lens_slots(level), one per ore (R§1.4 Lenses).
		"lenses": [],
	}


# A contact's granted Dial from constants.json's grantDial spec ({level,
# movement: {archetype, tier}, lenses: [{ore, tier}], complications: [{recipe, tier}]}):
# level, seated Movement, loaded Lenses and Complications as specced, charge
# full. Pure -- touches no state, so the save migration can call it too.
static func build_granted_dial(spec: Dictionary, day: int) -> Dictionary:
	var dial: Dictionary = new_dial(day)
	dial["level"] = int(spec["level"])
	dial["capacityMax"] = capacity_max(dial["level"])
	var seated: Dictionary = spec["movement"]
	dial["movement"] = _new_movement(seated["archetype"], int(seated["tier"]))
	for lens in spec.get("lenses", []):
		dial["lenses"].append({ "ore": str(lens["ore"]), "tier": int(lens["tier"]) })
	_apply_level_charge_bonus(dial)
	dial["currentCharge"] = dial["maxCharge"]
	for entry in spec["complications"]:
		dial["loadedComplications"].append({ "recipeKey": entry["recipe"], "tier": int(entry["tier"]), "detent": dial["loadedComplications"].size() })
	return dial


# Gives a recruited contact their grantDial, if constants.json defines one and
# they don't already hold a Dial. Player stock is never touched.
static func grant_contact_dial(contact_id: String) -> void:
	var contacts: Dictionary = GameState.state["contacts"]
	var spec: Variant = GameData.CONTACTS_DEFAULTS.get(contact_id, {}).get("grantDial")
	if not (spec is Dictionary) or not contacts.has(contact_id) or contacts[contact_id].get("dial") != null:
		return
	contacts[contact_id]["dial"] = build_granted_dial(spec, GameState.state["world"]["day"])


# Movement crafting/seating (R§3.5). Movements carry no ore; ore focus comes
# only from loaded Lenses. Movements are a Dial-only
# craftable in their own data table (data/dial.json's "movements"), not
# GameData.RECIPES -- but follow the same contract: ingredients always spent, a
# chance formula gates success, tier set at craft time.


const MOVEMENT_ARCHETYPES: Array[String] = GameData.CANONICAL_MOVEMENT_ARCHETYPES


# Movement level n = the crafted Movement's tier; levels run 1..the length of
# the archetype's tier curves (R§1.4 "Movements").
static func movement_max_level(archetype: String) -> int:
	return GameData.DIAL_MOVEMENTS[archetype]["bonus"].size() - 1


# Highest level of archetype the player has ever crafted (0 = none).
static func movement_level_crafted(archetype: String) -> int:
	return int(GameState.state["player"]["movementLevelsCrafted"].get(archetype, 0))


# Why level can't be crafted yet ("" = open): L1 is always open, Ln needs
# L(n-1) crafted once (R§1.4).
static func movement_level_lock_reason(archetype: String, level: int) -> String:
	if not MOVEMENT_ARCHETYPES.has(archetype) or level < 1 or level > movement_max_level(archetype):
		return "No such Movement level."
	if level > movement_level_crafted(archetype) + 1:
		return "Craft L%d first." % (level - 1)
	return ""


static func movement_craft_chance(archetype: String, skill: int, level: int) -> float:
	var m: Dictionary = GameData.DIAL_MOVEMENTS[archetype]
	# Crafting.craft_chance() shape, keyed off the Movement's baseSuccess, with
	# skill measured against the level being crafted, plus the Fate Lens all-rolls bonus.
	return clampf(m["baseSuccess"] + (skill - level) * 0.13 + Home.get_workshop_bonus() + Lenses.fate_all_rolls_bonus(), 0.05, 0.95)


# Total calc a Movement attempt costs, same shape as Crafting.calc_cost();
# flat across levels.
static func movement_calc_cost(archetype: String, skill: int) -> int:
	var m: Dictionary = GameData.DIAL_MOVEMENTS[archetype]
	return maxi(1, GameState.round_epsilon(m["ingredientBase"] - (skill - 1) * 0.8))


# movement_calc_cost() split evenly across all five ores (R§3.5).
static func movement_calc_cost_per_ore(archetype: String, skill: int) -> int:
	return maxi(1, GameState.round_epsilon(float(movement_calc_cost(archetype, skill)) / float(GameData.ORE_TYPES.size())))


static func can_craft_movement(archetype: String, level: int) -> bool:
	if movement_level_lock_reason(archetype, level) != "":
		return false
	var cost: int = movement_calc_cost_per_ore(archetype, GameState.state["player"]["craftingSkill"])
	var orichalchum: Dictionary = GameState.state["player"]["orichalchum"]
	for ore_type in GameData.ORE_TYPES:
		if orichalchum.get(ore_type, 0) < cost:
			return false
	return true


# Ingredients (movement_calc_cost_per_ore() of every ore) spent regardless of
# outcome; success lands an L`level` Movement (tier = level) unseated in
# player.movementInventory and unlocks the next level (R§1.4).
static func attempt_craft_movement(archetype: String, level: int) -> Dictionary:
	if not MOVEMENT_ARCHETYPES.has(archetype):
		return { "ok": false, "reason": "Unknown Movement archetype." }
	var lock := movement_level_lock_reason(archetype, level)
	if lock != "":
		return { "ok": false, "reason": lock }
	if not can_craft_movement(archetype, level):
		return { "ok": false, "reason": "Not enough calc." }

	var player: Dictionary = GameState.state["player"]
	var skill: int = player["craftingSkill"]
	var cost: int = movement_calc_cost_per_ore(archetype, skill)
	var m: Dictionary = GameData.DIAL_MOVEMENTS[archetype]

	for ore_type in GameData.ORE_TYPES:
		player["orichalchum"][ore_type] = player["orichalchum"].get(ore_type, 0) - cost

	var success: bool = Rng.chance(movement_craft_chance(archetype, skill, level))
	if success:
		player["movementInventory"].append(_new_movement(archetype, level))
		player["movementLevelsCrafted"][archetype] = maxi(level, movement_level_crafted(archetype))
		Crafting.award_crafting_xp(m["xpReward"], true)
		EventBus.mark_changed()
		return { "ok": true, "success": true, "archetype": archetype, "tier": level }
	else:
		Crafting.award_crafting_xp(int(floor(float(m["xpReward"]) / 3.0)), true)
		EventBus.mark_changed()
		return { "ok": true, "success": false }


static func _new_movement(archetype: String, tier: int) -> Dictionary:
	return { "archetype": archetype, "tier": tier }


# Swaps in the Movement at inventory_index; whatever was seated returns to
# inventory intact. _activate_charge_pool() below resizes the charge pool from scratch -- a reseat never inherits the previous Movement's reserve.
static func seat_movement(inventory_index: int, owner_id: String = "") -> Dictionary:
	var player: Dictionary = GameState.state["player"]
	var dial_v: Variant = dial_of(owner_id)
	if dial_v == null:
		return { "ok": false, "reason": "No Dial." }
	var inventory: Array = player["movementInventory"]
	if inventory_index < 0 or inventory_index >= inventory.size():
		return { "ok": false, "reason": "No such Movement." }

	var incoming: Dictionary = inventory[inventory_index]
	var dial: Dictionary = dial_v
	var previous: Variant = dial["movement"]

	inventory.remove_at(inventory_index)
	if previous != null:
		inventory.append(previous)
	dial["movement"] = incoming
	_activate_charge_pool(dial)

	EventBus.mark_changed()
	return { "ok": true }


# Returns the seated Movement to inventory intact. _deactivate_charge_pool() below zeroes the charge pool back to the inert-Dial shape.
static func unseat_movement(owner_id: String = "") -> Dictionary:
	var player: Dictionary = GameState.state["player"]
	var dial_v: Variant = dial_of(owner_id)
	if dial_v == null:
		return { "ok": false, "reason": "No Dial." }
	var dial: Dictionary = dial_v
	if dial["movement"] == null:
		return { "ok": false, "reason": "No Movement seated." }

	player["movementInventory"].append(dial["movement"])
	dial["movement"] = null
	_deactivate_charge_pool(dial)

	EventBus.mark_changed()
	return { "ok": true }


# The ore-roll bonus (R§3.5): flat additive, applied when the player's Dial has
# a Lens of ore_type loaded; magnitude by that Lens's tier per data/dial.json's
# attunementBonusByTier. With none loaded, Peripheral sight gives lens.peripheralShare
# of the best owned Lens's tier value (Lenses.peripheral_tier). Callers (Lab.bench_bonus(),
# Sites.attempt_seed()) add this on top of their own chance formula.
# Cultivating.cultivate() instead multiplies its rolled gain by (1 + this
# bonus), since that action has no chance to shift (R§3.4). Never baked in,
# since NPC contacts roll those same formulas without a Dial.
static func attunement_bonus(ore_type: String) -> float:
	var curve: Array = GameData.DIAL_ATTUNEMENT_BONUS_BY_TIER
	var tier: int = Lenses.tier_for(ore_type)
	if tier > 0:
		return curve[clampi(tier, 0, curve.size() - 1)]
	var pocket: int = Lenses.peripheral_tier(ore_type)
	if pocket > 0:
		return float(curve[clampi(pocket, 0, curve.size() - 1)]) * float(GameData.DIAL_LENS["peripheralShare"])
	return 0.0


# Shared 0.95 ceiling for single-ore-type chance actions (Sites.attempt_seed()).
# Lab.bench_bonus() doesn't use this directly since a recipe can span multiple ore types.
static func apply_attunement(base_chance: float, ore_type: String) -> float:
	return min(0.95, base_chance + attunement_bonus(ore_type))


# Complications: load/unload and the Dial-level capacity budget (R§3.5). Loading
# moves a unit out of Crafting's tiered player.inventory into
# player.dial.loadedComplications unchanged in tier; unloading reverses it. Each
# loaded entry ({recipeKey, tier, detent, multi?}) costs exactly one slot regardless of recipe/tier; detent is a cosmetic display-order index only.


# Capacity is Dial-level only (data/dial.json's capacityByLevel), independent of the seated Movement (R§3.5).
static func capacity_max(level: int) -> int:
	var curve: Array = GameData.DIAL_CAPACITY_BY_LEVEL
	var idx: int = clampi(level, 0, curve.size() - 1)
	return curve[idx]


static func capacity_used(dial: Dictionary) -> int:
	return dial["loadedComplications"].size()


# Moves one unit of recipe_key at tier from the tiered inventory into
# loadedComplications; refused once it would exceed capacityMax (populated from
# capacity_max() at seed time, R§3.5). Works identically with no Movement seated.
static func load_complication(recipe_key: String, tier: int, owner_id: String = "", multi: bool = false) -> Dictionary:
	var player: Dictionary = GameState.state["player"]
	var dial_v: Variant = dial_of(owner_id)
	if dial_v == null:
		return { "ok": false, "reason": "No Dial." }
	if not GameData.RECIPES.has(recipe_key):
		return { "ok": false, "reason": "Unknown recipe." }

	var inventory_key := Crafting.inventory_key(recipe_key, multi)
	var buckets: Dictionary = player["inventory"].get(inventory_key, {})
	var tier_key := str(tier)
	if buckets.get(tier_key, 0) <= 0:
		return { "ok": false, "reason": "Nothing to load." }

	var dial: Dictionary = dial_v
	if capacity_used(dial) + 1 > dial["capacityMax"]:
		return { "ok": false, "reason": "Not enough capacity." }

	Crafting.inventory_remove_from_tier(inventory_key, tier, 1)
	var loaded: Array = dial["loadedComplications"]
	var entry := { "recipeKey": recipe_key, "tier": tier, "detent": loaded.size() }
	if multi:
		entry["multi"] = true
	loaded.append(entry)

	EventBus.mark_changed()
	return { "ok": true }


# Reverses load_complication() exactly, returning the unit to its original tier
# bucket. Indexes loadedComplications directly since two loaded units can share a recipeKey/tier.
static func unload_complication(index: int, owner_id: String = "") -> Dictionary:
	var dial_v: Variant = dial_of(owner_id)
	if dial_v == null:
		return { "ok": false, "reason": "No Dial." }
	var loaded: Array = dial_v["loadedComplications"]
	if index < 0 or index >= loaded.size():
		return { "ok": false, "reason": "No such Complication." }

	var entry: Dictionary = loaded[index]
	loaded.remove_at(index)
	Crafting.inventory_add(Crafting.inventory_key(entry["recipeKey"], entry.get("multi", false)), entry["tier"], 1)

	EventBus.mark_changed()
	return { "ok": true }


# Puts one unit of recipe_key at tier in loadedComplications[index], keeping
# that slot's detent; the replaced unit returns to its tier bucket.
static func swap_complication(index: int, recipe_key: String, tier: int, owner_id: String = "", multi: bool = false) -> Dictionary:
	var dial_v: Variant = dial_of(owner_id)
	if dial_v == null:
		return { "ok": false, "reason": "No Dial." }
	var loaded: Array = dial_v["loadedComplications"]
	if index < 0 or index >= loaded.size():
		return { "ok": false, "reason": "No such Complication." }
	if not GameData.RECIPES.has(recipe_key):
		return { "ok": false, "reason": "Unknown recipe." }
	var inventory_key := Crafting.inventory_key(recipe_key, multi)
	if GameState.state["player"]["inventory"].get(inventory_key, {}).get(str(tier), 0) <= 0:
		return { "ok": false, "reason": "Nothing to load." }

	var outgoing: Dictionary = loaded[index]
	Crafting.inventory_remove_from_tier(inventory_key, tier, 1)
	Crafting.inventory_add(Crafting.inventory_key(outgoing["recipeKey"], outgoing.get("multi", false)), outgoing["tier"], 1)
	var entry := { "recipeKey": recipe_key, "tier": tier, "detent": outgoing.get("detent", index) }
	if multi:
		entry["multi"] = true
	loaded[index] = entry

	EventBus.mark_changed()
	return { "ok": true }


# Lenses (R§1.4 Lenses): crafting, and load/unload into any owner's Dial.
# Owned Lenses live in player.lensInventory; loaded ones in dial.lenses. Same
# Movement-style craft contract: ingredients (calc of the lens ore) always
# spent, chance-gated, tier = crafting skill at craft time.


static func lens_slots(level: int) -> int:
	var curve: Array = GameData.DIAL_LENS["lensSlotsByLevel"]
	return int(curve[clampi(level, 0, curve.size() - 1)])


static func lens_craft_chance(skill: int) -> float:
	# Crafting.craft_chance() shape, keyed off the lens block's baseSuccess.
	return min(0.95, GameData.DIAL_LENS["baseSuccess"] + (skill - 1) * 0.13 + Home.get_workshop_bonus() + Lenses.fate_all_rolls_bonus())


# Same shape as movement_calc_cost(): calc of the lens ore.
static func lens_calc_cost(skill: int) -> int:
	return maxi(1, GameState.round_epsilon(GameData.DIAL_LENS["ingredientBase"] - (skill - 1) * 0.8))


static func attempt_craft_lens(ore: String) -> Dictionary:
	if not GameState.state["flags"].get("dialGiftGranted", false):
		return { "ok": false, "reason": "You don't have the gift." }
	if not GameData.ORE_TYPES.has(ore):
		return { "ok": false, "reason": "Unknown ore type." }
	var player: Dictionary = GameState.state["player"]
	var skill: int = player["craftingSkill"]
	var cost: int = lens_calc_cost(skill)
	var orichalchum: Dictionary = player["orichalchum"]
	if orichalchum.get(ore, 0) < cost:
		return { "ok": false, "reason": "Not enough calc." }

	orichalchum[ore] = orichalchum.get(ore, 0) - cost
	var xp_reward: int = int(GameData.DIAL_LENS["xpReward"])
	if Rng.chance(lens_craft_chance(skill)):
		player["lensInventory"].append({ "ore": ore, "tier": skill })
		Crafting.award_crafting_xp(xp_reward, true)
		EventBus.mark_changed()
		return { "ok": true, "success": true, "ore": ore, "tier": skill }
	Crafting.award_crafting_xp(int(floor(float(xp_reward) / 3.0)), true)
	EventBus.mark_changed()
	return { "ok": true, "success": false }


static func _loadout_locked() -> bool:
	return GameState.state["event"] != null or GameState.state["combat"]["active"]


# Whether player.lensInventory[inventory_index] may go onto owner_id's Dial,
# into a free slot (replacing_slot -1) or in place of dial.lenses[replacing_slot].
# Refused mid-event/fight, with slots full, or with that ore already loaded in
# another slot.
static func can_load_lens(inventory_index: int, owner_id: String = "", replacing_slot: int = -1) -> Dictionary:
	var dial_v: Variant = dial_of(owner_id)
	if dial_v == null:
		return { "ok": false, "reason": "No Dial." }
	if _loadout_locked():
		return { "ok": false, "reason": "Not now." }
	var inventory: Array = GameState.state["player"]["lensInventory"]
	if inventory_index < 0 or inventory_index >= inventory.size():
		return { "ok": false, "reason": "No such Lens." }
	var loaded: Array = dial_v.get("lenses", [])
	if replacing_slot >= loaded.size():
		return { "ok": false, "reason": "No such Lens." }
	if replacing_slot < 0 and loaded.size() >= lens_slots(dial_v["level"]):
		return { "ok": false, "reason": "No free lens slot." }
	var incoming: Dictionary = inventory[inventory_index]
	for i in range(loaded.size()):
		if i != replacing_slot and loaded[i]["ore"] == incoming["ore"]:
			return { "ok": false, "reason": "That ore already has a Lens." }
	return { "ok": true }


# Moves player.lensInventory[inventory_index] onto owner_id's Dial.
static func load_lens(inventory_index: int, owner_id: String = "") -> Dictionary:
	var check := can_load_lens(inventory_index, owner_id)
	if not check["ok"]:
		return check
	var dial: Dictionary = dial_of(owner_id)
	if not dial.has("lenses"):
		dial["lenses"] = []
	var inventory: Array = GameState.state["player"]["lensInventory"]
	var incoming: Dictionary = inventory[inventory_index]
	inventory.remove_at(inventory_index)
	dial["lenses"].append(incoming)
	EventBus.mark_changed()
	return { "ok": true }


# Puts player.lensInventory[inventory_index] in dial.lenses[slot]; the Lens it
# replaces returns to lensInventory intact.
static func swap_lens(slot: int, inventory_index: int, owner_id: String = "") -> Dictionary:
	var check := can_load_lens(inventory_index, owner_id, slot)
	if not check["ok"]:
		return check
	var loaded: Array = dial_of(owner_id)["lenses"]
	var inventory: Array = GameState.state["player"]["lensInventory"]
	var incoming: Dictionary = inventory[inventory_index]
	inventory.remove_at(inventory_index)
	inventory.append(loaded[slot])
	loaded[slot] = incoming
	EventBus.mark_changed()
	return { "ok": true }


# Returns dial.lenses[slot] to player.lensInventory intact.
static func unload_lens(slot: int, owner_id: String = "") -> Dictionary:
	var dial_v: Variant = dial_of(owner_id)
	if dial_v == null:
		return { "ok": false, "reason": "No Dial." }
	if _loadout_locked():
		return { "ok": false, "reason": "Not now." }
	var loaded: Array = dial_v.get("lenses", [])
	if slot < 0 or slot >= loaded.size():
		return { "ok": false, "reason": "No such Lens." }

	var lens: Dictionary = loaded[slot]
	loaded.remove_at(slot)
	GameState.state["player"]["lensInventory"].append(lens)
	EventBus.mark_changed()
	return { "ok": true }


# Charge pool lifecycle, winding, and daily regen (R§3.5). Charge only exists
# while a Movement is seated: seat_movement() activates the pool (sizes
# maxCharge/rechargeRate from the Movement's archetype/tier, zeroes
# currentCharge); unseat_movement() deactivates it back to the inert shape. Once
# seated, maxCharge/rechargeRate stay fixed until the next reseat. Each
# archetype's bonus/downside curve feeds one charge-economy stat: Recharge's
# bonus raises rechargeRate, downside lowers maxCharge; Capacitor's bonus raises
# maxCharge, downside lowers rechargeRate (floored at 0, guaranteed zero at tier
# 5). Impact/Spread have no charge bonus -- only their downside applies, to maxCharge.


static func _charge_stats_for(archetype: String, tier: int) -> Dictionary:
	var m: Dictionary = GameData.DIAL_MOVEMENTS[archetype]
	var t: int = clampi(tier, 0, m["bonus"].size() - 1)
	var bonus: float = m["bonus"][t]
	var downside: float = m["downside"][t]

	var max_charge: float = GameData.DIAL_BASE_MAX_CHARGE
	var recharge_rate: float = GameData.DIAL_BASE_RECHARGE_RATE
	match archetype:
		"recharge":
			recharge_rate += bonus
			max_charge -= downside
		"capacitor":
			max_charge += bonus
			recharge_rate -= downside
		_:
			max_charge -= downside

	recharge_rate = maxf(0.0, recharge_rate)
	if archetype == "capacitor" and t == 5:
		recharge_rate = 0.0  # Tier-5 Capacitor: guaranteed zero, not just a consequence of the downside curve.

	# maxCharge is an integer pip count; rechargeRate may be fractional.
	# currentCharge stays a float so fractional regen accumulates smoothly
	# instead of being truncated each tick.
	return { "maxCharge": maxi(1, GameState.round_epsilon(max_charge)), "rechargeRate": recharge_rate }


# Dial XP and leveling (R§3.5). maxCharge/rechargeRate stay Movement-sized as
# their base; leveling adds a bonus read from two level-indexed curves
# (data/dial.json's maxChargeBonusByLevel/rechargeRateBonusByLevel). maxCharge's
# curve grows every level; rechargeRate's is sparser. Both are 0 at level 1, so a fresh level-1 Dial matches its pre-leveling stats exactly.


static func max_charge_level_bonus(level: int) -> float:
	var curve: Array = GameData.DIAL_MAX_CHARGE_BONUS_BY_LEVEL
	var idx: int = clampi(level, 0, curve.size() - 1)
	return curve[idx]


static func recharge_rate_level_bonus(level: int) -> float:
	var curve: Array = GameData.DIAL_RECHARGE_RATE_BONUS_BY_LEVEL
	var idx: int = clampi(level, 0, curve.size() - 1)
	return curve[idx]


# Shared by _activate_charge_pool() (reseat) and cast_complication()'s level-up
# callback; recomputes maxCharge/rechargeRate from (seated Movement, dial.level).
# A null movement is a silent no-op -- unseated Dials stay inert regardless of level.
static func _apply_level_charge_bonus(dial: Dictionary) -> void:
	var movement: Variant = dial["movement"]
	if movement == null:
		return
	var stats: Dictionary = _charge_stats_for(movement["archetype"], movement["tier"])
	var level: int = dial["level"]
	dial["maxCharge"] = maxi(1, GameState.round_epsilon(float(stats["maxCharge"]) + max_charge_level_bonus(level)))
	var recharge_rate: float = stats["rechargeRate"] + recharge_rate_level_bonus(level)
	# Re-asserted here (not inherited from _charge_stats_for()) so leveling's rechargeRate bonus can't undo tier-5 Capacitor's zero-regen trait.
	if movement["archetype"] == "capacitor" and movement["tier"] >= 5:
		recharge_rate = 0.0
	dial["rechargeRate"] = recharge_rate


static func _activate_charge_pool(dial: Dictionary) -> void:
	_apply_level_charge_bonus(dial)
	dial["currentCharge"] = 0
	dial["combatRegenTurnCounter"] = 0


static func _deactivate_charge_pool(dial: Dictionary) -> void:
	dial["maxCharge"] = 0
	dial["rechargeRate"] = 0
	dial["currentCharge"] = 0
	dial["combatRegenTurnCounter"] = 0


# Keyed only by (archetype, tier), never dial.level -- leveling never makes winding worse.
static func winding_cost_per_charge(archetype: String, tier: int) -> int:
	var m: Dictionary = GameData.DIAL_MOVEMENTS[archetype]
	var t: int = clampi(tier, 0, m["windingCostPerCharge"].size() - 1)
	return m["windingCostPerCharge"][t]


# Instant, calc-only -- doesn't spend a time block. Pays calc of `ore`, which
# must be a Lens loaded on that Dial (R§3.5). amount clamps to headroom under
# maxCharge so calc is never spent on charge that would be discarded at the cap.
static func wind(amount: int = 1, owner_id: String = "", ore: String = "") -> Dictionary:
	var player: Dictionary = GameState.state["player"]
	var dial_v: Variant = dial_of(owner_id)
	if dial_v == null:
		return { "ok": false, "reason": "No Dial." }
	var dial: Dictionary = dial_v
	if dial["movement"] == null:
		return { "ok": false, "reason": "No Movement seated." }
	if Lenses.loaded(owner_id).is_empty():
		return { "ok": false, "reason": "No Lens loaded." }
	if not Lenses.has(ore, owner_id):
		return { "ok": false, "reason": "No Lens of that ore loaded." }
	if amount <= 0:
		return { "ok": false, "reason": "Nothing to wind." }
	if dial["currentCharge"] >= dial["maxCharge"]:
		return { "ok": false, "reason": "Charge is already full." }

	var headroom: int = int(ceil(dial["maxCharge"] - dial["currentCharge"]))
	var actual_amount: int = mini(amount, headroom)

	var movement: Dictionary = dial["movement"]
	var cost_per_charge: int = winding_cost_per_charge(movement["archetype"], movement["tier"])
	var total_cost: int = cost_per_charge * actual_amount
	var orichalchum: Dictionary = player["orichalchum"]
	if orichalchum.get(ore, 0) < total_cost:
		return { "ok": false, "reason": "Not enough calc." }

	orichalchum[ore] -= total_cost
	dial["currentCharge"] = minf(dial["maxCharge"], dial["currentCharge"] + actual_amount)

	EventBus.mark_changed()
	return { "ok": true, "chargeAdded": actual_amount, "calcSpent": total_cost }


# Called once per day from time_system.gd's daily_tick; lastRegenDay guards
# against ticking twice in one day. Trailing emit is unconditional even on a no-op. Null dial is a silent no-op.
static func daily_regen() -> void:
	var day: int = GameState.state["world"]["day"]
	var owners: Array = [""]
	owners.append_array(GameState.state["contacts"].keys())
	for owner_id in owners:
		var dial: Variant = dial_of(owner_id)
		if dial != null and dial["lastRegenDay"] < day:
			dial["currentCharge"] = minf(dial["maxCharge"], dial["currentCharge"] + dial["rechargeRate"])
			dial["lastRegenDay"] = day
	EventBus.mark_changed()


# Casting a loaded Complication (R§3.5). Spends one charge from the pool rather
# than the loaded unit itself -- loaded units already left player.inventory at
# load time. Base power is Crafting.effect_power() at the tier the unit was
# *loaded* at, not the player's current skill, so a cast doesn't drift as skill
# improves. Amplification reuses each archetype's "bonus" curve: Impact
# multiplies power, Spread grants extra full-power targets; Recharge/Capacitor
# apply none (that curve is already claimed by the charge economy).
# Directly-thrown consumables (combat.gd's use_*()) never call this and never amplify.
static func cast_complication(index: int, owner_id: String = "") -> Dictionary:
	var dial_v: Variant = dial_of(owner_id)
	if dial_v == null:
		return { "ok": false, "reason": "No Dial." }
	var dial: Dictionary = dial_v
	var loaded: Array = dial["loadedComplications"]
	if index < 0 or index >= loaded.size():
		return { "ok": false, "reason": "No such Complication." }
	if dial["currentCharge"] < 1:
		return { "ok": false, "reason": "Not enough charge." }

	var entry: Dictionary = loaded[index]
	var recipe_key: String = entry["recipeKey"]
	var amplified := cast_magnitude(dial, entry)

	dial["currentCharge"] -= 1

	# cast_xp() per cast (Progression.award_xp()). Leveling up grows capacityMax
	# unconditionally and, if a Movement is seated, re-derives maxCharge/rechargeRate via _apply_level_charge_bonus().
	var on_level_up := func():
		dial["capacityMax"] = capacity_max(dial["level"])
		_apply_level_charge_bonus(dial)
		var who: String = "Your" if owner_id == "" else "%s's" % Contacts.display_name(owner_id)
		Notify.push("%s Dial has levelled up — now level %d." % [who, dial["level"]], Notify.CATEGORY_SUCCESS)
	var xp_gain := cast_xp(owner_id)
	Progression.award_xp(dial, "xp", "level", GameData.DIAL_XP_LEVELS, xp_gain, on_level_up)
	if owner_id == "":
		Progression.award_bucket_share("soul", xp_gain)

	EventBus.mark_changed()
	return { "ok": true, "recipeKey": recipe_key, "power": amplified["power"], "targets": amplified["targets"], "turnPower": amplified["turnPower"], "turnBonus": amplified["turnBonus"], "tier": int(entry["tier"]), "magnitudeMult": amplified["magnitudeMult"], "multi": bool(entry.get("multi", false)) }


# Dial XP one cast awards: data/dial.json castXp, x Soul.dial_xp_mult() on the
# player's Dial only (contact Dials take the flat value, R§3.7a).
static func cast_xp(owner_id: String = "") -> int:
	if owner_id == "":
		return GameState.round_epsilon(GameData.DIAL_CAST_XP * Soul.dial_xp_mult())
	return GameData.DIAL_CAST_XP


# Read-only projection of `dial`'s progression for the overview, all from data:
# { level, xp, maxLevel, isMax, levelXp (xpLevels[level]), nextXp (xpLevels[level+1],
#   -1 at max), xpPerCast, next } where next is {} at max, else the next level's
# { capacity, lensSlots, castMult, castMultDelta, blackHoleFreeze } -- capacity /
# lensSlots / blackHoleFreeze as deltas over the current level, castMult the new multiplier.
static func level_progress(dial: Dictionary, owner_id: String = "") -> Dictionary:
	var levels: Array = GameData.DIAL_XP_LEVELS
	var max_level: int = levels.size() - 1
	var level: int = clampi(int(dial["level"]), 0, max_level)
	var is_max: bool = level >= max_level
	var out := {
		"level": level,
		"xp": int(dial["xp"]),
		"maxLevel": max_level,
		"isMax": is_max,
		"levelXp": int(levels[level]),
		"nextXp": -1 if is_max else int(levels[level + 1]),
		"xpPerCast": cast_xp(owner_id),
		"next": {},
	}
	if not is_max:
		var n: int = level + 1
		out["next"] = {
			"capacity": capacity_max(n) - capacity_max(level),
			"lensSlots": lens_slots(n) - lens_slots(level),
			"castMult": cast_level_multiplier(n),
			"castMultDelta": cast_level_multiplier(n) - cast_level_multiplier(level),
			"blackHoleFreeze": cast_black_hole_freeze_bonus(n) - cast_black_hole_freeze_bonus(level),
		}
	return out


# What casting `dial`'s loaded `entry` would amount to now, spending nothing:
# _amplify_cast()'s { power, targets, turnPower, turnBonus, magnitudeMult }.
static func cast_magnitude(dial: Dictionary, entry: Dictionary) -> Dictionary:
	var base_power = Crafting.effect_power(entry["recipeKey"], entry["tier"])
	return _amplify_cast(base_power, dial["movement"], int(dial["level"]), entry["recipeKey"])


# Pure function of (base_power, movement), split out of cast_complication() for isolated testing.
static func _amplify_cast(base_power: Variant, movement: Variant, level: int = 0, recipe_key: String = "") -> Dictionary:
	var impact_mult: float = 1.0
	var targets: int = 1
	if movement != null:
		var m: Dictionary = GameData.DIAL_MOVEMENTS[movement["archetype"]]
		var t: int = clampi(movement["tier"], 0, m["bonus"].size() - 1)
		match movement["archetype"]:
			"impact":
				# Multiplicative boost to base power (tier 5's 1.2 bonus more than doubles it).
				impact_mult = 1.0 + m["bonus"][t]
			"spread":
				# Every target gets the untouched base_power (no dilution); bonus is an integer extra-target count.
				targets = 1 + int(m["bonus"][t])
			# Recharge/Capacitor's "bonus" array is the charge economy, not effect magnitude -- casting is identical to no Movement seated.

	# One rounding over Impact x level multiplier (R§3.5). turnPower is the Impact-only
	# power that timed effects derive their base turns from -- the level multiplier never touches turns.
	var magnitude: int = GameState.round_epsilon(float(base_power) * impact_mult * cast_level_multiplier(level))
	var turn_power: int = GameState.round_epsilon(float(base_power) * impact_mult)
	var power: int = magnitude
	var turn_bonus: int = 0
	match recipe_key:
		"timePearl", "prophetsBreath", "panic", "pansRapture":
			power = turn_power
			turn_bonus = maxi(level, 0)
		"blackHole":
			turn_bonus = cast_black_hole_freeze_bonus(level)
	return { "power": power, "targets": targets, "turnPower": turn_power, "turnBonus": turn_bonus, "magnitudeMult": impact_mult * cast_level_multiplier(level) }


# 1 + 0.25 x level (data/dial.json castMagnitudePerLevel). Level 0 (no Dial) is 1.0.
static func cast_level_multiplier(level: int) -> float:
	return 1.0 + GameData.DIAL_CAST_MAGNITUDE_PER_LEVEL * maxi(level, 0)


static func cast_black_hole_freeze_bonus(level: int) -> int:
	var curve: Array = GameData.DIAL_CAST_BLACK_HOLE_FREEZE_BONUS_BY_LEVEL
	return int(curve[clampi(level, 0, curve.size() - 1)])


# Extra turns a Dial of `level` adds to a timed Complication's cast (once per cast,
# after Spread); 0 for recipes without a turn effect. Read by the UI readout.
static func cast_turn_bonus(recipe_key: String, level: int) -> int:
	match recipe_key:
		"timePearl", "prophetsBreath", "panic", "pansRapture":
			return maxi(level, 0)
		"blackHole":
			return cast_black_hole_freeze_bonus(level)
	return 0


# Tier-5 Recharge Movement's in-combat regen (R§3.5) -- the only archetype that
# regenerates charge mid-combat rather than only via daily_regen()/winding.
# Called once per resolved combat action from combat.gd's _settle_round_dials(). No-op unless a tier-5+ Recharge Movement is seated.
static func combat_turn_tick(owner_id: String = "") -> void:
	var dial_v: Variant = dial_of(owner_id)
	if dial_v == null:
		return
	var dial: Dictionary = dial_v
	var movement: Variant = dial["movement"]
	if movement == null or movement["archetype"] != "recharge" or movement["tier"] < 5:
		return

	dial["combatRegenTurnCounter"] = dial.get("combatRegenTurnCounter", 0) + 1
	if dial["combatRegenTurnCounter"] >= GameData.DIAL_RECHARGE_COMBAT_REGEN_TURNS:
		dial["combatRegenTurnCounter"] = 0
		dial["currentCharge"] = minf(dial["maxCharge"], dial["currentCharge"] + GameData.DIAL_RECHARGE_COMBAT_REGEN_AMOUNT)

	EventBus.mark_changed()
