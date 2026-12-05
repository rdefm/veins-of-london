class_name MovementCraftModal
extends RefCounted
## One Movement archetype's level recipes (R§1.4 "Movements"): a row per
## level L1..max with its chance and Craft button; a locked level shows why.


static func build(container: VBoxContainer, data: Dictionary) -> void:
	var archetype: String = data.get("archetype", "")
	var m: Dictionary = GameData.DIAL_MOVEMENTS[archetype]
	var player: Dictionary = GameState.state["player"]
	var skill: int = player["craftingSkill"]
	var cost: int = Dial.movement_calc_cost_per_ore(archetype, skill)

	container.add_child(UI.symbol_row([{ "symbol": m["symbol"], "fallback": SymbolGlyph.generic_fallback() }, m["name"]], { "heading_size": 20 }))
	container.add_child(UI.muted_label(m.get("description", "")))
	var cost_parts: Array = ["Costs"]
	for ore_type in GameData.ORE_TYPES.keys():
		cost_parts.append(" %d " % cost)
		cost_parts.append({ "symbol": GameData.ORE_TYPES[ore_type]["symbol"], "fallback": SymbolGlyph.ore_fallback(ore_type) })
	container.add_child(UI.symbol_row(cost_parts))
	for level in range(1, Dial.movement_max_level(archetype) + 1):
		container.add_child(_level_row(archetype, skill, level))
	container.add_child(MapCardStyle.footer([MapCardStyle.text_button("Cancel", func(): Modal.close())]))


static func _level_row(archetype: String, skill: int, level: int) -> Control:
	var row := UI.vbox(2)
	var chance_pct: int = int(round(Dial.movement_craft_chance(archetype, skill, level) * 100))
	var lock := Dial.movement_level_lock_reason(archetype, level)
	var captured_archetype: String = archetype
	var captured_level: int = level
	var button := MapCardStyle.text_button("Craft L%d — chance %d%%" % [level, chance_pct], func(): _on_craft_pressed(captured_archetype, captured_level), not Dial.can_craft_movement(archetype, level))
	button.name = "CraftMovement_L%d" % level
	row.add_child(button)
	if lock != "":
		row.add_child(UI.muted_label("Locked: %s" % lock))
	return row


static func _on_craft_pressed(archetype: String, level: int) -> void:
	var result := Dial.attempt_craft_movement(archetype, level)
	Modal.close()
	if not result["ok"]:
		Notify.push(result["reason"], Notify.CATEGORY_WARNING)
	elif result["success"]:
		var m: Dictionary = GameData.DIAL_MOVEMENTS[archetype]
		Notify.push("Movement crafted: %s (L%d)." % [m["name"], result["tier"]], Notify.CATEGORY_SUCCESS)
	else:
		Notify.push("Movement-crafting failed — calc spent, no Movement gained.", Notify.CATEGORY_DANGER)
