class_name Observation
extends RefCounted

# Observation (R§3.9d): an event's `observations` table, a card's `observe`
# reference, and the read that rolls once per listed ore. Results live under
# state.event.observations[obsId] = {rollCount, results: {ore: {roll, natural,
# bonus, needed, level, mods}}}; `level` is 0 for a miss, else the count of tiers reached
# (1 = the lowest hit, tiers.size() = the best). Never draws from the global Rng.


# The observation id in effect for the current card: the latest `observe` key at
# or before it (null clears), "" for none.
static func in_effect() -> String:
	var event_state: Variant = GameState.state["event"]
	if event_state == null or not Events.has_live_definition():
		return ""
	var cards: Array = Events.live_cards()
	var id := ""
	for i in range(mini(int(event_state["cardIndex"]) + 1, cards.size())):
		if cards[i].has("observe"):
			id = "" if cards[i]["observe"] == null else String(cards[i]["observe"])
	return id


# True when the observation in effect has not been read yet this run.
static func is_unread() -> bool:
	var id := in_effect()
	return id != "" and not _stored(id).has("results")


# Performs the read of the observation in effect (first call rolls, awards Sense
# XP and runs reached tiers' effects; later calls return the stored results).
# Returns display rows, or [] when nothing is in effect.
static func read() -> Array:
	var id := in_effect()
	if id == "":
		return []
	if not _stored(id).has("results") or is_armed():
		var buy_reveal := not reveal_toggle().is_empty() and bool(reveal_toggle()["on"])
		_roll_all(id)
		if buy_reveal:
			Events.apply_item_effect(String(GameData.OBSERVATION["wardRevealItem"]), { "kind": "revealWard" }, Events.ITEM_SOURCE_INVENTORY)
		GameState.state["event"].get("toggles", {}).erase(_reveal_key(id))
	return rows(id)


# ── ward line (R§3.9d "Ward line") ──

# What the read in effect says about the live raid's ward: {name, effect, text}
# once a read reached the def's `ward` block (ore at atLeast) or a reveal item
# was spent on it; {} otherwise, or with no ward / no `ward` block.
static func ward_line(id: String) -> Dictionary:
	var spec: Dictionary = _def(id).get("ward", {})
	var ward := Events.live_ward()
	var stored := _stored(id)
	if spec.is_empty() or ward.is_empty() or not stored.has("results"):
		return {}
	var level := int(stored["results"].get(String(spec.get("ore", "")), {}).get("level", 0))
	if not bool(stored.get("wardRevealed", false)) and level < int(spec.get("atLeast", 1)):
		return {}
	return {
		"name": String(ward["name"]),
		"effect": String(ward["effect"]),
		"text": String(GameData.OBSERVATION["wardLine"]) % [ward["name"], ward["effect"]],
	}


# The reveal item's toggle for the read in effect, for the screen: {item, name,
# on, held}, or {} when the read can't take one (no `ward` block, no live ward,
# nothing to roll, or the ward is already revealed).
static func reveal_toggle() -> Dictionary:
	var id := in_effect()
	if id == "" or _def(id).get("ward", {}).is_empty() or Events.live_ward().is_empty():
		return {}
	if not (is_unread() or is_armed()) or bool(_stored(id).get("wardRevealed", false)):
		return {}
	var item := String(GameData.OBSERVATION["wardRevealItem"])
	var held := Crafting.inventory_qty(item) > 0
	var stored: Array = GameState.state["event"].get("toggles", {}).get(_reveal_key(id), [])
	return { "item": item, "name": String(GameData.RECIPES.get(item, {}).get("name", item)), "on": held and stored.has(item), "held": held }


# Flips the reveal item on or off for the next read. Kept in
# state.event.toggles["obs|<id>"], so save and Rewind capture it; spends nothing.
static func toggle_reveal() -> Dictionary:
	var toggle := reveal_toggle()
	if toggle.is_empty():
		return { "ok": false, "reason": "Nothing to reveal here." }
	var event_state: Dictionary = GameState.state["event"]
	if not event_state.has("toggles"):
		event_state["toggles"] = {}
	var key := _reveal_key(in_effect())
	if toggle["on"]:
		event_state["toggles"][key] = []
	elif not toggle["held"]:
		return { "ok": false, "reason": "None on you." }
	else:
		event_state["toggles"][key] = [toggle["item"]]
	EventBus.mark_changed()
	return { "ok": true }


# The `revealWard` item effect: the read in effect shows its ward line whatever the roll.
static func mark_ward_revealed() -> void:
	var id := in_effect()
	if id != "" and GameState.state["event"].get("observations", {}).has(id):
		GameState.state["event"]["observations"][id]["wardRevealed"] = true


# After a Rewind carries the live reads over the snapshot: a reveal bought after
# the snapshot was refunded with the item, so it goes too.
static func drop_refunded_reveals(snapped: Dictionary) -> void:
	var observations: Dictionary = GameState.state["event"].get("observations", {})
	for id in observations:
		if not bool(snapped.get(id, {}).get("wardRevealed", false)):
			observations[id].erase("wardRevealed")


static func _reveal_key(id: String) -> String:
	return "obs|" + id


# True when the observation in effect was read and an event Rewind re-armed it.
static func is_armed() -> bool:
	var id := in_effect()
	return id != "" and bool(_stored(id).get("armed", false))


# ── Glimpse (R§1.4 Lenses, R§3.9d "Glimpse") ──

# Ores of the observation in effect a Glimpse can re-roll now: read, with a
# Lens of that ore loaded, while Lenses.glimpse_ready() and the event's
# Glimpse is unspent (state.event.glimpseUsed). In oreOrder.
static func glimpse_ores() -> Array:
	var out: Array = []
	var id := in_effect()
	if id == "":
		return out
	for ore in GameData.OBSERVATION["oreOrder"]:
		if _stored(id).get("results", {}).has(ore) and glimpse_block_reason(ore) == "":
			out.append(ore)
	return out


# Why the player can't Glimpse `ore` of the observation in effect, or "".
static func glimpse_block_reason(ore: String) -> String:
	if not Lenses.glimpse_ready():
		return Lenses.glimpse_text("reasonLocked") % Lenses.gate_level("glimpse")
	var event_state: Variant = GameState.state["event"]
	if event_state == null or bool(event_state.get("glimpseUsed", false)):
		return Lenses.glimpse_text("reasonUsed")
	if not Lenses.has(ore):
		return Lenses.glimpse_text("reasonNoLens")
	var id := in_effect()
	if id == "" or not _stored(id).get("results", {}).has(ore):
		return Lenses.glimpse_text("reasonUnread")
	return ""


# Spends the event's Glimpse re-rolling `ore` of the read in effect: the
# Rewind re-roll's rules for that one ore (better result kept, Sense XP, tier
# effects only for tiers newly reached); other ores and an armed flag stay.
# Returns { ok, rows } or { ok: false, reason }.
static func glimpse(ore: String) -> Dictionary:
	var reason := glimpse_block_reason(ore)
	if reason != "":
		return { "ok": false, "reason": reason }
	var id := in_effect()
	GameState.state["event"]["glimpseUsed"] = true
	_roll_all(id, ore)
	return { "ok": true, "rows": rows(id) }


# Re-arms every read observation of the live event for one more roll; returns
# their ids. Called by Events.rewind() after the observations are carried over.
static func rearm_read() -> Array:
	var rearmed: Array = []
	var event_state: Variant = GameState.state["event"]
	if event_state == null:
		return rearmed
	for id in event_state.get("observations", {}):
		var stored: Dictionary = event_state["observations"][id]
		if stored.has("results"):
			stored["armed"] = true
			rearmed.append(id)
	return rearmed


# Display rows in ore order for a read observation: {ore, roll, natural, bonus,
# needed, level, tiers, text, hit, mods}. natural is the d100 (high is good),
# bonus the Σmods in points, roll their total; needed is the landed tier's fixed
# threshold (or the easiest tier's on a miss).
static func rows(id: String) -> Array:
	var def := _def(id)
	var stored: Dictionary = _stored(id)
	var out: Array = []
	if def.is_empty() or not stored.has("results"):
		return out
	for ore in GameData.OBSERVATION["oreOrder"]:
		if not def["blocks"].has(ore) or not stored["results"].has(ore):
			continue
		var block: Dictionary = def["blocks"][ore]
		var result: Dictionary = stored["results"][ore]
		var tiers: Array = block["tiers"]
		var level := int(result["level"])
		out.append({
			"ore": ore,
			"roll": int(result["roll"]),
			"needed": int(result["needed"]),
			"level": level,
			"tiers": tiers.size(),
			"text": tier_text(tiers[tiers.size() - level]) if level > 0 else String(block["miss"]),
			"hit": level > 0,
			"natural": int(result["natural"]),
			"bonus": int(result["bonus"]),
			"mods": result["mods"],
		})
	return out


# A tier's shown text: the first of its `variants` whose `when` condition holds
# (R§3.9d), else the plain `text`.
static func tier_text(tier: Dictionary) -> String:
	for variant in tier.get("variants", []):
		if Events.condition_met(variant["when"]):
			return String(variant["text"])
	return String(tier["text"])


# The security of a faction vein as one string: guard count and guard kit. Add
# any future site security option here and stored site reads track it (R§3.9d).
static func security_signature(vein: Dictionary) -> String:
	var levels: Array = [] if vein.get("factionId", "") == "" else Muscle.faction_guards_at(vein)
	return "%d|%s|%s" % [Cultivating.vein_guard_count(vein), str(levels), JSON.stringify(vein.get("guardKit", {}), "", true)]


# The faction vein a live raid event targets (context site_id), or null.
static func _context_vein() -> Variant:
	var event_state: Variant = GameState.state.get("event")
	if event_state == null:
		return null
	var site_id := String(event_state.get("context", {}).get("site_id", ""))
	var site: Variant = Sites.find_site(site_id) if site_id != "" else null
	return site["factionVein"] if site != null else null


# The single invalidation entry point for per-site reads: the site's stored read,
# or {} when none. A read whose recorded security differs from the vein's current
# security is dropped here, so any security change clears it on next use.
static func site_memory(site_id: String) -> Dictionary:
	var by_site: Dictionary = GameState.state.get("siteObservations", {})
	if not by_site.has(site_id):
		return {}
	var site: Variant = Sites.find_site(site_id)
	if site == null or site["factionVein"] == null or by_site[site_id]["security"] != security_signature(site["factionVein"]):
		by_site.erase(site_id)
		return {}
	return by_site[site_id]


# Seeds a starting raid event's observations from its site's stored read and
# stamps the security the event began against. Called by Events.start_event.
static func restore_site_memory() -> void:
	var vein: Variant = _context_vein()
	if vein == null:
		return
	var event_state: Dictionary = GameState.state["event"]
	event_state["context"]["security"] = security_signature(vein)
	var memory := site_memory(String(event_state["context"]["site_id"]))
	if memory.is_empty() or not GameData.EVENTS[event_state["eventId"]].has("observations"):
		return
	var observations: Dictionary = memory["observations"].duplicate(true)
	for id in observations.keys():
		if not GameData.EVENTS[event_state["eventId"]]["observations"].has(id):
			observations.erase(id)
	event_state["observations"] = observations


# Keeps the live raid event's reads against its site, tagged with the security the
# event began against. Called as the event completes.
static func _store_site_memory() -> void:
	var vein: Variant = _context_vein()
	var event_state: Dictionary = GameState.state["event"]
	if vein == null or event_state.get("observations", {}).is_empty():
		return
	var observations: Dictionary = event_state["observations"].duplicate(true)
	for id in observations:
		observations[id].erase("armed")
	var by_site: Dictionary = GameState.state.get("siteObservations", {})
	by_site[event_state["context"]["site_id"]] = {
		"security": String(event_state["context"].get("security", security_signature(vein))),
		"observations": observations,
	}
	GameState.state["siteObservations"] = by_site


# Folds the live event's reads into state.observationMemory, keeping the best
# level per ore across runs. Called as the event completes.
static func record_memory() -> void:
	var event_state: Variant = GameState.state["event"]
	if event_state == null or event_state.get("observations", {}).is_empty():
		return
	_store_site_memory()
	var memory: Dictionary = GameState.state.get("observationMemory", {})
	var by_obs: Dictionary = memory.get(event_state["eventId"], {})
	for id in event_state["observations"]:
		var by_ore: Dictionary = by_obs.get(id, {})
		for ore in event_state["observations"][id].get("results", {}):
			var level := int(event_state["observations"][id]["results"][ore]["level"])
			by_ore[ore] = maxi(level, int(by_ore.get(ore, 0)))
		by_obs[id] = by_ore
	memory[event_state["eventId"]] = by_obs
	GameState.state["observationMemory"] = memory


# The `observed` condition: the stored tier level for the ore is at least atLeast.
# With `event` it reads persistent memory from completed runs; without, this run.
static func observed(cond: Dictionary) -> bool:
	if cond.has("event"):
		var level := int(GameState.state.get("observationMemory", {}).get(cond["event"], {}).get(cond.get("id", ""), {}).get(cond.get("ore", ""), 0))
		return level >= int(cond.get("atLeast", 1))
	if GameState.state["event"] == null:
		return false
	var result: Dictionary = _stored(String(cond.get("id", ""))).get("results", {}).get(cond.get("ore", ""), {})
	return int(result.get("level", 0)) >= int(cond.get("atLeast", 1))


# Ores whose read currently unlocks (`requires`) or boosts (check `mods`) a choice,
# in first-seen order: each `observed` condition on the choice that holds now.
static func option_ores(choice: Dictionary) -> Array:
	var out: Array = []
	var conditions: Array = []
	var requires: Variant = choice.get("requires")
	if requires is Dictionary and Events.condition_met(requires):
		conditions = _held_observed(requires)
	for mod in choice.get("check", {}).get("mods", []):
		if mod.has("observed") and Events.condition_met(mod):
			conditions.append(mod["observed"])
	for cond in conditions:
		var ore := String(cond.get("ore", ""))
		if ore != "" and not out.has(ore):
			out.append(ore)
	for ore in pick_ores(choice):
		if not out.has(ore):
			out.append(ore)
	return out


# The holding `observed` conditions in a requires tree: the root itself and any
# nested under `all` / `any` (each judged on its own); `not` branches never count.
static func _held_observed(requires: Variant) -> Array:
	var out: Array = []
	if not requires is Dictionary:
		return out
	if requires.has("observed") and Events.condition_met({ "observed": requires["observed"] }):
		out.append(requires["observed"])
	for key in ["all", "any"]:
		for sub in requires.get(key, []):
			out.append_array(_held_observed(sub))
	return out


# Why an option is available or boosted, one entry per observation-driven source:
# {kind: unlock|boost|pick, ore, ore_name, obs, chip_obs, level, tiers, at_least,
# tier_text, add}. `unlock` = a holding `observed` in requires (nested under
# all/any too), `boost` = a holding `observed` check mod (add = its delta), `pick`
# = a qualifying ore of a pick option.
static func explainers(choice: Dictionary) -> Array:
	var out: Array = []
	var requires: Variant = choice.get("requires")
	if requires is Dictionary and Events.condition_met(requires):
		for cond in _held_observed(requires):
			out.append(_explainer("unlock", cond, 0.0))
	for mod in choice.get("check", {}).get("mods", []):
		if mod.has("observed") and Events.condition_met(mod):
			out.append(_explainer("boost", mod["observed"], float(mod.get("add", 0.0))))
	for ore in pick_ores(choice):
		var pick: Dictionary = choice["pick"]
		out.append(_explainer("pick", { "id": pick["observation"], "ore": ore, "atLeast": pick_outcome(choice, ore).get("atLeast", 1) }, 0.0))
	return out


# One explainer's chip: observation · ore · pips (filled to the tier reached, out
# of the block's tier count).
static func chip_text(entry: Dictionary) -> String:
	var texts: Dictionary = GameData.OBSERVATION["explain"]
	var total := maxi(int(entry["tiers"]), int(entry["level"]))
	var pips := String(texts["pipFilled"]).repeat(int(entry["level"])) + String(texts["pipEmpty"]).repeat(total - int(entry["level"]))
	return texts["chip"] % [entry["chip_obs"], entry["ore_name"], pips]


# The chips under an option button: the authored `explain` override alone if the
# option has one, else one chip per distinct explainer; [] when no observation
# drives the option.
static func chips(choice: Dictionary) -> Array:
	var entries := explainers(choice)
	if entries.is_empty():
		return []
	if choice.has("explain"):
		return [String(choice["explain"])]
	var out: Array = []
	for entry in entries:
		var text := chip_text(entry)
		if not out.has(text):
			out.append(text)
	return out


# The ? modal's explainer lines: per entry, observation / ore / tier reached /
# what it saw / what it did.
static func explain_modal_lines(choice: Dictionary) -> Array:
	var texts: Dictionary = GameData.OBSERVATION["explain"]
	var out: Array = []
	for entry in explainers(choice):
		out.append(texts["observation"] % entry["obs"])
		out.append(texts["ore"] % entry["ore_name"])
		if entry["tiers"] > 0:
			out.append(texts["tier"] % [entry["level"], entry["tiers"]])
		if entry["tier_text"] != "":
			out.append(texts["saw"] % entry["tier_text"])
		match entry["kind"]:
			"unlock":
				out.append(texts["unlock"] % entry["at_least"])
			"boost":
				out.append(texts["boost"] % roundi(entry["add"] * 100.0))
			"pick":
				out.append(texts["pick"] % entry["at_least"])
	return out


# {obs, ore_name, at_least} for an unmet `observed` condition.
static func unmet_entry(cond: Dictionary) -> Dictionary:
	var e := _explainer("unlock", cond, 0.0)
	return { "obs": e["obs"], "ore_name": e["ore_name"], "at_least": e["at_least"] }


static func _explainer(kind: String, cond: Dictionary, add: float) -> Dictionary:
	var ore := String(cond.get("ore", ""))
	var id := String(cond.get("id", ""))
	var event_id := String(cond.get("event", ""))
	var live: Variant = GameState.state["event"]
	if event_id == "" and live != null:
		event_id = String(live["eventId"])
	var def: Dictionary = GameData.EVENTS.get(event_id, {}).get("observations", {}).get(id, {})
	var tiers: Array = def.get("blocks", {}).get(ore, {}).get("tiers", [])
	var level: int
	if cond.has("event"):
		level = int(GameState.state.get("observationMemory", {}).get(event_id, {}).get(id, {}).get(ore, 0))
	else:
		level = int(_stored(id).get("results", {}).get(ore, {}).get("level", 0))
	return {
		"kind": kind,
		"ore": ore,
		"ore_name": ore.capitalize(),
		"obs": String(def.get("name", GameData.OBSERVATION["explain"]["observationDefault"])),
		"chip_obs": String(def.get("name", GameData.OBSERVATION["explain"]["chipDefault"])),
		"level": level,
		"tiers": tiers.size(),
		"at_least": int(cond.get("atLeast", 1)),
		"tier_text": tier_text(tiers[tiers.size() - level]) if level > 0 and level <= tiers.size() else "",
		"add": add,
	}


# The outcome a pick option gives for an ore: the first entry (best atLeast first)
# whose atLeast the current-run level reaches, else {}.
static func pick_outcome(choice: Dictionary, ore: String) -> Dictionary:
	var pick: Dictionary = choice.get("pick", {})
	var entries: Variant = pick.get("ores", {}).get(ore, [])
	if entries is Dictionary:
		entries = [entries]
	var level := int(_stored(String(pick.get("observation", ""))).get("results", {}).get(ore, {}).get("level", 0))
	for entry: Dictionary in entries:
		if level >= int(entry.get("atLeast", 1)):
			return entry
	return {}


# Ores a pick option can be committed with now, in oreOrder.
static func pick_ores(choice: Dictionary) -> Array:
	var out: Array = []
	if not choice.has("pick"):
		return out
	for ore in GameData.OBSERVATION["oreOrder"]:
		if not pick_outcome(choice, ore).is_empty():
			out.append(ore)
	return out


static func _def(id: String) -> Dictionary:
	if not Events.has_live_definition():
		return {}
	var event_state: Dictionary = GameState.state["event"]
	return GameData.EVENTS[event_state["eventId"]].get("observations", {}).get(id, {})


static func _stored(id: String) -> Dictionary:
	var event_state: Variant = GameState.state["event"]
	if event_state == null:
		return {}
	return event_state.get("observations", {}).get(id, {})


# Σmods for one ore of an observation, as [{key, label, delta}] (zero deltas dropped):
# Sense, the observation's own mods, then the kit (loaded-Lens ore-roll bonus,
# Be A Lady, Fate Lens all-rolls bonus, Prophet's Breath), then raid-factor mods.
static func _mods(def: Dictionary, ore: String) -> Array:
	var out: Array = []
	var sense: float = float(GameData.OBSERVATION["sensePerLevel"]) * (int(GameState.state["player"]["senseSkill"]) - 1)
	_add_mod(out, "sense", GameData.OBSERVATION["senseLabel"], sense)
	_add_mod(out, "mind", GameData.MIND_PERKS["observationLabel"], Mind.observation_bonus())
	for mod in def.get("mods", []):
		_add_mod(out, "scene", mod.get("label", ""), Events._mod_delta(mod))
	_add_mod(out, "attunement", GameData.OBSERVATION["attunementLabel"], Dial.attunement_bonus(ore))
	_add_mod(out, "lady", GameData.EVENT_CHECKS["ladyLabel"], float(GameData.EVENT_CHECKS["ladyBonusPerLevel"]) * ActiveEffects.lady_level())
	_add_mod(out, "fateLens", Lenses.fate_label(), Lenses.fate_all_rolls_bonus())
	if ore == "time" and ActiveEffects.prophets_breath_active():
		_add_mod(out, "breath", GameData.OBSERVATION["breathLabel"], float(GameData.OBSERVATION["breathBonus"]))
	_add_mod(out, "happyAccident", GameData.ACTIVE_EFFECTS[ActiveEffects.HAPPY_ACCIDENT]["label"], ActiveEffects.happy_observation_bonus())
	out.append_array(raid_mods())
	return out


# Raid-factor mods when the live event is a vein raid (context site_id with a
# faction vein) or a stockpile raid (context faction_id); ordinary events get none.
static func raid_mods() -> Array:
	var context: Dictionary = Events._live_event_context()
	var event_state: Variant = GameState.state.get("event")
	if event_state != null and event_state["eventId"] in [Raiding.STOCKPILE_RAID_EVENT_ID, Raiding.STOCKPILE_RAID_STASH_EVENT_ID]:
		var faction_id: String = context.get("faction_id", "")
		return Raiding.stockpile_factor_mods(faction_id) if GameState.state["factions"].has(faction_id) else []
	var site_id: String = context.get("site_id", "")
	if site_id == "":
		return []
	var site: Variant = Sites.find_site(site_id)
	if site == null or site["factionVein"] == null:
		return []
	return Raiding.raid_factor_mods(site["factionVein"])


static func _add_mod(out: Array, key: String, label: String, delta: float) -> void:
	if delta != 0.0:
		out.append({ "key": key, "label": label, "delta": delta })


# A mod's explanation line (observation.modExplain by its key), "" if it has none.
static func mod_explanation(mod: Dictionary) -> String:
	return String(GameData.OBSERVATION["modExplain"].get(mod.get("key", ""), ""))


# Sum of a mods list's deltas.
static func mods_total(mods: Array) -> float:
	var total := 0.0
	for mod in mods:
		total += float(mod["delta"])
	return total


static func _roll_value(id: String, ore: String, roll_count: int) -> float:
	var event_state: Dictionary = GameState.state["event"]
	return Rng.stable_unit("%d|%s|%s|%s|%s|%d" % [int(GameState.state["world"]["rollSeed"]), event_state["eventId"], id, ore, Events.run_key(), roll_count])


# Rolls every ore of observation `id`, or with `only_ore` just that one (the
# rest keep their results, and an armed read stays armed).
static func _roll_all(id: String, only_ore: String = "") -> void:
	var def := _def(id)
	var event_state: Dictionary = GameState.state["event"]
	if not event_state.has("observations"):
		event_state["observations"] = {}
	var previous: Dictionary = event_state["observations"].get(id, {})
	var kept: Dictionary = previous.get("results", {})
	var roll_count := int(previous.get("rollCount", 0))
	var results: Dictionary = {}
	var xp := 0
	var tier_effects: Array = []
	for ore in GameData.OBSERVATION["oreOrder"]:
		if not def["blocks"].has(ore):
			continue
		if only_ore != "" and ore != only_ore:
			if kept.has(ore):
				results[ore] = kept[ore]
			continue
		var tiers: Array = def["blocks"][ore]["tiers"]
		var mods := _mods(def, ore)
		var total := mods_total(mods)
		var natural := clampi(ceili(snappedf(100.0 - _roll_value(id, ore, roll_count) * 100.0, 0.000001)), 1, 100)
		var bonus := roundi(total * 100.0)
		var roll := natural + bonus
		var level := 0
		for k in range(tiers.size()):
			if _tier_lands(tiers[k], natural, bonus):
				level = tiers.size() - k
				break
		var old_level := int(kept[ore]["level"]) if kept.has(ore) else 0
		# Effects run only for tiers newly reached (every reached tier on the first read).
		for k in range(tiers.size() - level, tiers.size() - old_level):
			tier_effects.append_array(tiers[k].get("effects", []))
		# A re-roll keeps the better result: higher level, then higher total.
		if not kept.has(ore) or level > old_level or (level == old_level and roll > int(kept[ore]["roll"])):
			results[ore] = {
				"roll": roll,
				"natural": natural,
				"bonus": bonus,
				"needed": _tier_needed(tiers[tiers.size() - maxi(level, 1)]),
				"level": level,
				"mods": mods,
			}
		else:
			results[ore] = kept[ore].duplicate()
		xp += int(GameData.OBSERVATION["xpPerBlock"]) + int(GameData.OBSERVATION["xpPerTier"]) * level
	ActiveEffects.spend_happy_observation()
	event_state["observations"][id] = { "rollCount": roll_count + 1, "results": results }
	if previous.get("wardRevealed", false):
		event_state["observations"][id]["wardRevealed"] = true
	if only_ore != "" and previous.get("armed", false):
		event_state["observations"][id]["armed"] = true
	Sense.award_xp(xp)
	Events.apply_effects(tier_effects)


# A tier's fixed d100 threshold: a total (d100 + bonus) at or above it lands.
static func _tier_needed(tier: Dictionary) -> int:
	return 101 - roundi(float(tier["base"]) * 100.0)


# Whether a tier lands for d100 `natural` plus `bonus` points. The tier's
# min/max (defaults eventChecks.defaultMin/defaultMax) bound the chance on the
# bare d100: a natural roll at or below 100 − max×100 always misses, one at or
# above 101 − min×100 always lands.
static func _tier_lands(tier: Dictionary, natural: int, bonus: int) -> bool:
	var lo: float = float(tier.get("min", GameData.EVENT_CHECKS["defaultMin"]))
	var hi: float = float(tier.get("max", GameData.EVENT_CHECKS["defaultMax"]))
	if natural <= 100 - roundi(hi * 100.0):
		return false
	if natural >= 101 - roundi(lo * 100.0):
		return true
	return natural + bonus >= _tier_needed(tier)
