class_name CombatPrep
extends RefCounted

# Pending pre-fight preparation (R§3.7 "Preparation"). Every combat entry path
# parks here as state.combatPrep before its costs, rolls or first turn:
#   { kind, args, forced, returnScreen, loadoutEdit? }
# Fight (commit) replays the path's existing entry; Cancel (planned only)
# clears it and spends nothing. Forced/scripted encounters have no Cancel.

const SCREEN := "combat_prep"

const KIND_VEIN_RAID := "vein_raid"
const KIND_STOCKPILE_RAID := "stockpile_raid"
const KIND_VEIN_DEFEND := "vein_defend"
const KIND_HQ_DEFEND := "hq_defend"
const KIND_DEBUG := "debug"
const KIND_MUGGING := "mugging"
const KIND_ARCHIE_DEAL_MUGGING := "archie_deal_mugging"
const KIND_STREET_MUGGING := "street_mugging"
const KIND_FACTION_AMBUSH := "faction_ambush"
# A planned ambush seen coming (R§3.1d): Fight takes it on, avoid_ambush() goes
# round it. args: the faction_ambush args plus { veinId, attackerId }.
const KIND_FORESEEN_AMBUSH := "foreseen_ambush"
const KIND_HOME_RAID := "home_raid"
const KIND_SPAR := "spar"
# An event's start_fight op; args: { groups, winCard, loseCard, allyIds, situational, kit }.
const KIND_EVENT_FIGHT := "event_fight"

const FORCED_KINDS: Array[String] = [KIND_MUGGING, KIND_ARCHIE_DEAL_MUGGING, KIND_STREET_MUGGING, KIND_FACTION_AMBUSH, KIND_HOME_RAID, KIND_EVENT_FIGHT]


static func is_pending() -> bool:
	return GameState.state.get("combatPrep") != null


static func pending() -> Dictionary:
	var prep: Variant = GameState.state.get("combatPrep")
	return prep if prep is Dictionary else {}


static func is_forced(kind: String) -> bool:
	return FORCED_KINDS.has(kind)


# Parks the encounter in preparation and takes the screen over. Writes state
# only: nothing is spent and nothing rolls until commit().
static func request(kind: String, args: Dictionary = {}) -> void:
	var return_screen: String = GameState.state.get("currentScreen", "map")
	if return_screen == SCREEN:
		return_screen = str(pending().get("returnScreen", "map"))
	var prep_args := args.duplicate(true)
	if kind == KIND_VEIN_DEFEND or kind == KIND_HQ_DEFEND:
		# Defences open with every eligible recruit chosen, in contact order.
		prep_args["allyIds"] = recruit_pool(kind)
	GameState.state["combatPrep"] = {
		"kind": kind, "args": prep_args, "forced": is_forced(kind),
		"returnScreen": return_screen,
	}
	GameState.state["currentScreen"] = SCREEN
	EventBus.screen_changed.emit(SCREEN)
	EventBus.mark_changed()
	MapEvents.abandon_playback()


# Every combat.locationKey the prep's fight could open with (Combat.location_key_for
# over the args the entry paths pass it): the current district, home, the
# vein's district when args name one, a debug override, and "" (no location
# plate). A pure read, for the screen's art prefetch.
static func likely_location_keys(prep: Dictionary) -> Array:
	var args: Dictionary = prep.get("args", {})
	var keys: Array = ["", Combat.location_key_for(Combat.CONTEXT_MUGGING, null), Combat.location_key_for(Combat.CONTEXT_HOME_RAID, null)]
	if args.has("veinId"):
		keys.append(Combat.location_key_for(Combat.CONTEXT_RAID, args["veinId"]))
	if args.has("locationKey"):
		keys.append(str(args["locationKey"]))
	var distinct: Array = []
	for key in keys:
		if not distinct.has(key):
			distinct.append(key)
	return distinct


# Planned encounter only. Returns false for a forced prep or when none is pending.
static func cancel() -> bool:
	var prep := pending()
	if prep.is_empty() or prep["forced"]:
		return false
	_clear_and_leave(str(prep["returnScreen"]))
	return true


# Swaps a foreseen ambush for the defence it was guarding. The raid keeps its
# mark, so cancelling that defence offers the choice again.
static func avoid_ambush() -> bool:
	var prep := pending()
	if str(prep.get("kind", "")) != KIND_FORESEEN_AMBUSH:
		return false
	request(KIND_VEIN_DEFEND, { "veinId": prep["args"]["veinId"], "attackerId": prep["args"]["attackerId"] })
	return true


# Fight: clears the prep, then runs the encounter's own entry. { ok, reason? };
# a refused entry (e.g. no blocks left) leaves the prep screen for the caller's
# previous screen.
static func commit() -> Dictionary:
	var prep := pending()
	if prep.is_empty():
		return { "ok": false, "reason": "Nothing to prepare." }
	GameState.state["combatPrep"] = null
	var result := _dispatch(str(prep["kind"]), prep["args"])
	if not result.get("ok", false):
		_leave(str(prep["returnScreen"]))
	return result


static func _dispatch(kind: String, args: Dictionary) -> Dictionary:
	match kind:
		KIND_VEIN_RAID:
			var vein: Variant = Sites.find_faction_vein(str(args["veinId"]))
			if vein == null:
				return { "ok": false, "reason": "That vein is gone." }
			return Raiding.begin_raid(vein, chosen_recruits(kind, args), bool(args.get("muscle", false)), chosen_guards(kind, args))
		KIND_STOCKPILE_RAID:
			return Raiding.begin_stockpile_raid(str(args["factionId"]), chosen_recruits(kind, args), bool(args.get("muscle", false)), chosen_guards(kind, args))
		KIND_VEIN_DEFEND:
			return { "ok": Raiding.trigger_defend(str(args["veinId"]), chosen_recruits(kind, args)) }
		KIND_HQ_DEFEND:
			return { "ok": Home.trigger_defend(chosen_recruits(kind, args)) }
		KIND_MUGGING:
			Combat.start_mugging(bool(args.get("veinIncluded", false)))
		KIND_ARCHIE_DEAL_MUGGING:
			Combat.start_archie_deal_mugging()
		KIND_STREET_MUGGING:
			Combat.start_street_mugging()
		KIND_FACTION_AMBUSH, KIND_FORESEEN_AMBUSH:
			Combat.start_faction_ambush(str(args["factionId"]), str(args.get("district", "")), args.get("raid", {}))
		KIND_HOME_RAID:
			Combat.start_home_raid_combat(args)
		KIND_EVENT_FIGHT:
			Combat.start_event_fight(args["groups"], int(args["winCard"]), int(args["loseCard"]), args.get("allyIds", []), args.get("situational", []), args.get("kit", {}))
		KIND_DEBUG:
			Combat.start_debug_combat(args)
		KIND_SPAR:
			return Sparring.spar(str(args["partnerId"]), args.get("rack", {}))
		_:
			return { "ok": false, "reason": "Unknown encounter." }
	return { "ok": true }


static func _clear_and_leave(return_screen: String) -> void:
	GameState.state["combatPrep"] = null
	_leave(return_screen)


static func _leave(return_screen: String) -> void:
	GameState.state["currentScreen"] = return_screen
	EventBus.screen_changed.emit(return_screen)
	EventBus.mark_changed()


# ── who is in the fight ──────────────────────────────────────────────────

# [{ name, role: you|ally|foe, units: [{ recipe, tier }], note }] for the prep
# screen. Partner helpers are rolled when the fight starts, so they aren't listed.
static func participants(prep: Dictionary) -> Array:
	var kind := str(prep.get("kind", ""))
	var args: Dictionary = prep.get("args", {})
	var rows: Array = [{ "name": "You", "role": "you", "units": _player_units(prep), "note": "" }]
	for contact_id in _ally_contact_ids(kind, args):
		rows.append({ "name": Contacts.display_name(contact_id), "role": "ally", "units": _contact_units(contact_id), "note": "" })
	if bool(args.get("muscle", false)) and Perks.muscle_available():
		rows.append({ "name": Perks.muscle_ally()["name"], "role": "ally", "units": [], "note": "" })
	if kind == KIND_DEBUG:
		for ally in args.get("allies", []):
			rows.append({ "name": str(GameData.COMBAT_ROUNDS["allyBase"]["name"]), "role": "ally", "units": ally.get("slots", []), "note": "L%d" % int(ally.get("level", 1)) })
	for guard_id in chosen_guards(kind, args):
		var g := Muscle.guard(str(guard_id))
		rows.append({ "name": Muscle.short_name(g), "role": "ally", "units": [], "note": "L%d" % int(g["level"]) })
	var guards := _ally_guard_count(kind, args)
	if guards > 0:
		rows.append({ "name": "Guards" if guards > 1 else "Guard", "role": "ally", "units": [], "note": "×%d" % guards })
	rows.append({ "name": foe_label(prep), "role": "foe", "units": [], "note": "" })
	return rows


# The player's units for the sheet: their slots, rack picks in place of own
# units (marked `rack`) for a spar.
static func _player_units(prep: Dictionary) -> Array:
	if str(prep.get("kind", "")) != KIND_SPAR:
		return Loadout.equipped_units().duplicate(true)
	var rack := Sparring.clean_rack(prep["args"].get("rack", {}))
	var units: Array = []
	for i in range(Loadout.slot_count()):
		if rack.has(i):
			units.append({ "recipe": rack[i], "tier": 1, "rack": true })
		elif Loadout.slot(i) is Dictionary:
			units.append(Loadout.slot(i).duplicate(true))
	return units


# Spar prep: puts practice-rack item `recipe_key` in slot `index`; "" clears
# the pick, back to the player's own unit.
static func set_rack_slot(index: int, recipe_key: String) -> bool:
	var prep := pending()
	if prep.is_empty() or str(prep["kind"]) != KIND_SPAR or index < 0 or index >= Loadout.slot_count():
		return false
	if recipe_key != "" and not Sparring.rack_items().has(recipe_key):
		return false
	var rack: Dictionary = Sparring.clean_rack(prep["args"].get("rack", {}))
	if recipe_key == "":
		rack.erase(index)
	else:
		rack[index] = recipe_key
	prep["args"]["rack"] = rack
	EventBus.mark_changed()
	return true


static func _ally_contact_ids(kind: String, args: Dictionary) -> Array:
	match kind:
		KIND_MUGGING, KIND_ARCHIE_DEAL_MUGGING:
			return ["archie"]
		KIND_DEBUG, KIND_EVENT_FIGHT:
			return args.get("allyIds", []).filter(Contacts.can_join_combat)
	return chosen_recruits(kind, args)


# ── recruit selection (R§3.7a "Preparation") ─────────────────────────────

# Planned raids and defences let the player pick and order recruits; muggings,
# scripted fights and the debug setup keep their own roster.
static func has_recruit_choice(kind: String) -> bool:
	return kind == KIND_VEIN_RAID or kind == KIND_STOCKPILE_RAID or kind == KIND_VEIN_DEFEND or kind == KIND_HQ_DEFEND


static func _recruit_eligible(kind: String, contact_id: String) -> bool:
	if kind == KIND_VEIN_RAID or kind == KIND_STOCKPILE_RAID:
		return Contacts.can_assist_raid(contact_id)
	return Contacts.can_join_combat(contact_id)


# Every recruit this encounter could take right now, in contact order.
static func recruit_pool(kind: String) -> Array:
	var ids: Array = []
	if not has_recruit_choice(kind):
		return ids
	for contact_id in GameState.state["contacts"].keys():
		if _recruit_eligible(kind, contact_id):
			ids.append(contact_id)
	return ids


# The chosen recruits still eligible, in chosen order; what the fight receives.
static func chosen_recruits(kind: String, args: Dictionary) -> Array:
	var ids: Array = []
	if not has_recruit_choice(kind):
		return ids
	for contact_id in args.get("allyIds", []):
		if _recruit_eligible(kind, contact_id) and not ids.has(contact_id):
			ids.append(contact_id)
	return ids


# Chosen recruits first (in order), then eligible ones left behind.
static func recruit_options(prep: Dictionary) -> Array:
	var kind := str(prep.get("kind", ""))
	var options: Array = chosen_recruits(kind, prep.get("args", {}))
	for contact_id in recruit_pool(kind):
		if not options.has(contact_id):
			options.append(contact_id)
	return options


# Planned raids only: hire (or release) Firm muscle for this raid.
static func toggle_muscle() -> bool:
	var prep := pending()
	var kind := str(prep.get("kind", ""))
	if prep.is_empty() or not (kind == KIND_VEIN_RAID or kind == KIND_STOCKPILE_RAID) or not Perks.muscle_available():
		return false
	prep["args"]["muscle"] = not bool(prep["args"].get("muscle", false))
	EventBus.mark_changed()
	return true


static func toggle_recruit(contact_id: String) -> bool:
	var prep := pending()
	var kind := str(prep.get("kind", ""))
	if prep.is_empty() or not _recruit_eligible(kind, contact_id) or not has_recruit_choice(kind):
		return false
	var ids := chosen_recruits(kind, prep["args"])
	if ids.has(contact_id):
		ids.erase(contact_id)
	elif ally_slots_left(prep) <= 0:
		return false
	else:
		ids.append(contact_id)
	prep["args"]["allyIds"] = ids
	EventBus.mark_changed()
	return true


# ── guard selection (raids only) ─────────────────────────────────────────

static func has_guard_choice(kind: String) -> bool:
	return kind == KIND_VEIN_RAID or kind == KIND_STOCKPILE_RAID


# Every guard that could come, from any post: not injured, not training.
static func guard_pool(kind: String) -> Array:
	if not has_guard_choice(kind):
		return []
	return Muscle.guards().filter(func(g): return Muscle.is_available(str(g["id"]))).map(func(g): return str(g["id"]))


# The chosen guards still available, in chosen order, capped by what the
# recruits leave of Combat.SQUAD_MAX.
static func chosen_guards(kind: String, args: Dictionary) -> Array:
	var ids: Array = []
	if not has_guard_choice(kind):
		return ids
	var room: int = Combat.SQUAD_MAX - chosen_recruits(kind, args).size()
	for id in args.get("guardIds", []):
		if ids.size() >= room:
			break
		if Muscle.is_available(str(id)) and not ids.has(id):
			ids.append(id)
	return ids


# Friendly places left for recruits and guards combined (existing limit of 3).
static func ally_slots_left(prep: Dictionary) -> int:
	var kind := str(prep.get("kind", ""))
	var args: Dictionary = prep.get("args", {})
	return Combat.SQUAD_MAX - chosen_recruits(kind, args).size() - chosen_guards(kind, args).size()


static func toggle_guard(guard_id: String) -> bool:
	var prep := pending()
	var kind := str(prep.get("kind", ""))
	if prep.is_empty() or not guard_pool(kind).has(guard_id):
		return false
	var ids := chosen_guards(kind, prep["args"])
	if ids.has(guard_id):
		ids.erase(guard_id)
	elif ally_slots_left(prep) <= 0:
		return false
	else:
		ids.append(guard_id)
	prep["args"]["guardIds"] = ids
	EventBus.mark_changed()
	return true


# Moves a chosen recruit one place earlier (-1) or later (+1) in the order.
static func move_recruit(contact_id: String, step: int) -> bool:
	var prep := pending()
	if prep.is_empty():
		return false
	var ids := chosen_recruits(str(prep["kind"]), prep["args"])
	var from := ids.find(contact_id)
	var to := from + step
	if from == -1 or to < 0 or to >= ids.size():
		return false
	ids.remove_at(from)
	ids.insert(to, contact_id)
	prep["args"]["allyIds"] = ids
	EventBus.mark_changed()
	return true


# ── loadout warning and Change loadout (R§3.7 "Preparation") ─────────────

# Owner ids ("" = player) of participants whose personal loadout is editable.
static func loadout_owner_ids(prep: Dictionary) -> Array:
	var ids: Array = [""]
	for contact_id in _ally_contact_ids(str(prep.get("kind", "")), prep.get("args", {})):
		if GameState.state["contacts"].get(contact_id, {}).has("loadout"):
			ids.append(contact_id)
	return ids


# Names of participants with an empty slot while eligible unequipped stock exists.
static func loadout_warning_names(prep: Dictionary) -> Array:
	var names: Array = []
	for owner_id in loadout_owner_ids(prep):
		if Loadout.equippable_stock(owner_id).is_empty():
			continue
		for i in range(Loadout.slot_count()):
			if Loadout.slot(i, owner_id) == null:
				names.append("You" if owner_id == "" else Contacts.display_name(owner_id))
				break
	return names


static func is_editing_loadout() -> bool:
	return bool(pending().get("loadoutEdit", false))


# Opens Profile focused on the participants. The prep stays pending, uncommitted.
static func change_loadout() -> bool:
	var prep := pending()
	if prep.is_empty():
		return false
	prep["loadoutEdit"] = true
	Nav.go_to("phone")
	PhoneNav.open_app("profile")
	return true


# Back from Profile to the same pending encounter.
static func finish_loadout_edit() -> void:
	var prep := pending()
	if not prep.is_empty():
		prep.erase("loadoutEdit")
	PhoneNav.go_home()
	Nav.go_to(SCREEN)


static func _ally_guard_count(kind: String, args: Dictionary) -> int:
	match kind:
		KIND_HQ_DEFEND:
			return Home.get_guard_count()
		KIND_VEIN_DEFEND:
			var vein: Variant = Cultivating.find_vein(str(args.get("veinId", "")))
			return 0 if vein == null else Cultivating.vein_guard_count(vein)
	return 0


static func _contact_units(contact_id: String) -> Array:
	var units: Array = []
	if not GameState.state["contacts"].get(contact_id, {}).has("loadout"):
		return units
	for i in range(Loadout.slot_count()):
		var entry: Variant = Loadout.slot(i, contact_id)
		if entry is Dictionary:
			units.append(entry.duplicate(true))
	return units


# PROSE-REVIEW: opposition labels on the prep screen.
static func foe_label(prep: Dictionary) -> String:
	var args: Dictionary = prep.get("args", {})
	match str(prep.get("kind", "")):
		KIND_VEIN_RAID:
			var vein: Variant = Sites.find_faction_vein(str(args.get("veinId", "")))
			return "Vein guards" if vein == null else "%s guards" % GameData.FACTIONS[vein["factionId"]]["shortName"]
		KIND_STOCKPILE_RAID:
			return "%s stockpile guards" % GameData.FACTIONS[str(args["factionId"])]["shortName"]
		KIND_VEIN_DEFEND:
			var attacker := str(args.get("attackerId", ""))
			return "Raiders" if attacker == "" else "%s raiders" % GameData.FACTIONS[attacker]["shortName"]
		KIND_HQ_DEFEND:
			var attacker_id := Home.pending_raid_by()
			return "Raider" if attacker_id == "" else "%s raiders" % GameData.FACTIONS[attacker_id]["shortName"]
		KIND_HOME_RAID:
			return "Raider"
		KIND_FACTION_AMBUSH, KIND_FORESEEN_AMBUSH:
			return "%s squad" % GameData.FACTIONS[str(args["factionId"])]["shortName"]
		KIND_DEBUG:
			return "Raid guards"
		KIND_EVENT_FIGHT:
			return _event_fight_label(args.get("groups", []))
		KIND_SPAR:
			return str(Sparring.partner(str(args.get("partnerId", ""))).get("name", "Sparring partner"))
	return "Muggers"


# "Name ×N" per group, joined; a squad group is named for its faction.
static func _event_fight_label(groups: Array) -> String:
	var parts: Array = []
	for group in groups:
		var name: String = "%s squad" % GameData.FACTIONS[str(group["squad"])]["shortName"] if group.has("squad") else str(GameData.ENEMY_RAID_GUARDS[str(group["template"])]["name"])
		parts.append(name if int(group["count"]) <= 1 else "%s ×%d" % [name, int(group["count"])])
	return ", ".join(parts)


static func title(prep: Dictionary) -> String:
	match str(prep.get("kind", "")):
		KIND_VEIN_RAID, KIND_STOCKPILE_RAID:
			return "Raid"
		KIND_VEIN_DEFEND, KIND_HQ_DEFEND, KIND_FORESEEN_AMBUSH:
			return "Defend"
		KIND_DEBUG:
			return "Debug fight"
		KIND_SPAR:
			return "Spar"
	return "Trouble"
