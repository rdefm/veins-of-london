# "gift_picker" modal: data.factionId. Register-palette list of the faction's
# reachable key members (RelationLevers.gift_rows); Choose opens the gift sheet
# with that member preselected. Reads state only.
class_name GiftPickerModal
extends RefCounted


static func panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = FactionsApp._graphite()
	style.border_color = FactionsApp._line()
	style.set_border_width_all(1)
	style.set_corner_radius_all(12)
	style.set_content_margin_all(16)
	return style


static func build(container: VBoxContainer, data: Dictionary) -> void:
	var faction_id: String = data.get("factionId", "")
	var copy: Dictionary = GameData.FACTION_PRESSURE["levers"]["giftPicker"]
	container.add_child(FactionsApp._text(String(copy["title"]).to_upper(), 11, FactionsApp._oxide()))
	var rows := UI.vbox(0)
	for row in RelationLevers.gift_rows(faction_id):
		rows.add_child(_member_row(faction_id, row, copy))
	container.add_child(rows)
	var close := UI.button(copy["close"], func(): Modal.close())
	FactionsApp._style_action(close, false)
	close.alignment = HORIZONTAL_ALIGNMENT_CENTER
	container.add_child(close)


static func _member_row(faction_id: String, row: Dictionary, copy: Dictionary) -> Control:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", FactionsApp._flat_style(true, false, 0.0, 0, 8))
	var line := UI.hbox(8)
	var words := UI.vbox(3)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var ink := FactionsApp._ink() if row["ok"] else FactionsApp._muted()
	words.add_child(FactionsApp._wrap("%s · %s" % [row["name"], row["seat"]], 13, ink))
	var likes: String = copy["unknown"] if row["likes"] == "" else String(copy["likes"]).format({ "items": row["likes"] })
	words.add_child(FactionsApp._wrap(likes, 11, FactionsApp._muted()))
	if not row["ok"]:
		words.add_child(FactionsApp._wrap(row["reason"], 11, FactionsApp._muted()))
	line.add_child(words)
	var chip := UI.button(copy["choose"], func(): Modal.open("gift", { "factionId": faction_id, "contactId": row["contactId"] }))
	chip.disabled = not row["ok"]
	FactionsApp._style_action(chip, false)
	chip.add_theme_font_size_override("font_size", 12)
	chip.alignment = HORIZONTAL_ALIGNMENT_CENTER
	chip.custom_minimum_size = Vector2(0, 36)
	chip.size_flags_horizontal = Control.SIZE_SHRINK_END
	chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(chip)
	panel.add_child(line)
	return panel
