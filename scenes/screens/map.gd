class_name MapScreen
extends Control

const TimeTransition := preload("res://scenes/components/time_transition.gd")
const SHEET_HEIGHT := 480.0
const MENU_BUTTON_MARGIN := 8.0
const BUBBLE_MODE_DISTRICT := "district"
const BUBBLE_MODE_STATION := "station"

var _content: VBoxContainer
var _district_scroll: ScrollContainer
var _diagram_layer: Control
var _map_controls: MapControls
var _sheet_layer: Control
var _map_canvas: MapCanvas
var _map_legend: MapLegend
var _map_zoom_buttons: MapZoomButtons
var _bubble: MapBubble
var _vein_bubble: VeinBubble
var _diagram_paper: ColorRect
var _menu_button: Button
var _bubble_district_id: String = ""
var _bubble_mode: String = ""
var _bubble_stop: Dictionary = {}

func _ready() -> void:
	UI.anchor_full_rect(self)

	_diagram_layer = _build_diagram_layer()
	add_child(_diagram_layer)
	add_child(_map_controls)
	_content = UI.screen_body(self)
	_district_scroll = _content.get_parent().get_parent() as ScrollContainer

	_sheet_layer = Control.new()
	UI.anchor_full_rect(_sheet_layer)
	_sheet_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_sheet_layer)
	_bubble = MapBubble.new()
	_bubble.option_selected.connect(_on_bubble_option_selected)
	add_child(_bubble)
	_vein_bubble = VeinBubble.new()
	_vein_bubble.action_selected.connect(_on_vein_bubble_action_selected)
	_vein_bubble.info_selected.connect(_on_vein_bubble_info_selected)
	add_child(_vein_bubble)

	EventBus.state_changed.connect(_refresh)
	_refresh()

func _refresh() -> void:
	if is_queued_for_deletion():
		return
	for child in _content.get_children():
		child.queue_free()
	for child in _sheet_layer.get_children():
		child.queue_free()

	var nav: Dictionary = GameState.state["mapNav"]
	var selected_district = nav.get("selectedDistrict")
	var selected_site_id = nav.get("selectedSiteId")
	var selected_vein_id = nav.get("selectedVeinId")

	_diagram_layer.visible = selected_district == null
	_district_scroll.visible = selected_district != null

	if selected_district != null:
		_build_district_panel(selected_district)

	if selected_vein_id != null:
		var vein = Cultivating.find_vein(selected_vein_id)
		if vein != null:
			_sheet_layer.add_child(VeinDetailPanel.build(vein))
	elif selected_site_id != null:
		_build_site_sheet(selected_site_id)

	_style_diagram_chrome()

# The diagram fills everything between the top board and the nav dock; the
# menu button floats over it like the legend and zoom pill (M1.5 §Map palette
# chrome tokens, both modes).
func _build_diagram_layer() -> Control:
	var layer := Control.new()
	UI.anchor_below_bars(layer)

	_diagram_paper = ColorRect.new()
	UI.anchor_full_rect(_diagram_paper)
	_diagram_paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_diagram_paper)

	_map_canvas = MapCanvas.new()
	_map_canvas.district_tapped.connect(_on_district_tapped)
	_map_canvas.station_tapped.connect(_on_station_tapped)

	_map_controls = MapControls.new()
	_map_controls.map_canvas = _map_canvas

	var scroll := TouchScrollContainer.new()
	UI.anchor_full_rect(scroll)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	scroll.add_child(_map_canvas)
	layer.add_child(scroll)

	_map_legend = MapLegend.new()
	layer.add_child(_map_legend)
	_map_zoom_buttons = MapZoomButtons.new()
	_map_zoom_buttons.map_canvas = _map_canvas
	layer.add_child(_map_zoom_buttons)

	_menu_button = UI.icon_button(Icons.draw_hamburger, func(): _map_controls.toggle())
	_menu_button.tooltip_text = "Map options"
	_menu_button.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_menu_button.offset_left = -UI.ICON_BUTTON_SIZE - MENU_BUTTON_MARGIN
	_menu_button.offset_right = -MENU_BUTTON_MARGIN
	_menu_button.offset_top = MENU_BUTTON_MARGIN
	_menu_button.offset_bottom = MENU_BUTTON_MARGIN + UI.ICON_BUTTON_SIZE
	layer.add_child(_menu_button)

	return layer


# Re-read from MapPalette on every refresh so a dark-mode toggle restyles the
# paper and menu button in place.
func _style_diagram_chrome() -> void:
	_diagram_paper.color = MapPalette.colour("paper")
	var glyph: Control = _menu_button.get_child(0)
	glyph.set("colour_override", MapPalette.colour("chromeInk"))
	glyph.queue_redraw()
	for state in ["normal", "hover", "pressed", "focus"]:
		_menu_button.add_theme_stylebox_override(state, _menu_button_style(state))


func _menu_button_style(state: String) -> StyleBoxFlat:
	var ink := MapPalette.colour("chromeInk")
	var fill := MapPalette.colour("chromePaper")
	match state:
		"hover", "focus":
			fill = fill.lerp(ink, 0.06)
		"pressed":
			fill = fill.lerp(ink, 0.12)
	var style := UI.bordered_panel_style(fill, MapPalette.colour("chromeBorder"), MapZoomButtons.PILL_RADIUS, 0, 0)
	style.shadow_color = Color(MapPalette.colour("shadow"), 0.13)
	style.shadow_size = 8
	style.shadow_offset = Vector2(0.0, 3.0)
	return style


func _on_district_tapped(district_id: String, canvas_anchor: Vector2) -> void:
	_vein_bubble.close()
	_bubble_mode = BUBBLE_MODE_DISTRICT
	_bubble_district_id = district_id
	var anchor: Vector2 = _map_canvas.global_position + canvas_anchor - _bubble.global_position
	_bubble.top_inset = _bubble_top_inset(_bubble)
	_bubble.open(anchor, _build_district_bubble_options(district_id), Vector2.ZERO, true)
# Part of `bubble`'s rect covered by the top bar, in its own coordinates.
func _bubble_top_inset(bubble: Control) -> float:
	return maxf(0.0, UI.top_bar_clearance() - bubble.global_position.y)
func _build_district_bubble_options(district_id: String) -> Array:
	var result: Array = []
	for opt in DistrictBubble.district_options(district_id):
		result.append({
			"id": opt["id"],
			"label": _district_bubble_option_label(opt["id"], not opt["disabled"]),
			"icon": _district_bubble_option_icon(opt["id"]),
			"disabled": opt["disabled"],
			"reason": opt["reason"],
		})
	return result
func _district_bubble_option_label(option_id: String, available: bool = true) -> String:
	match option_id:
		DistrictBubble.PROSPECT_ID:
			return UI.format_block_cost_label("Prospect", 1, available)
		DistrictBubble.LIST_ID:
			return "List view"
		_:
			return "View Veins"
func _district_bubble_option_icon(option_id: String) -> Callable:
	match option_id:
		DistrictBubble.PROSPECT_ID:
			return Icons.draw_prospect
		DistrictBubble.LIST_ID:
			return Icons.draw_hamburger
		_:
			return Icons.draw_search
func _on_bubble_option_selected(option_id: String) -> void:
	if _bubble_mode == BUBBLE_MODE_STATION:
		_on_station_bubble_option_selected(option_id)
		return

	var result := DistrictBubble.apply_option(option_id, _bubble_district_id)
	if option_id == DistrictBubble.PROSPECT_ID:
		_map_canvas.play_prospect_result(_bubble_district_id, result["ok"])
func _on_station_tapped(stop: Dictionary, canvas_anchor: Vector2) -> void:
	if stop["kind"] == "vein" and stop.get("owner") == "player":
		_bubble.close()
		_bubble_stop = stop
		var vein_anchor: Vector2 = _map_canvas.global_position + canvas_anchor - _vein_bubble.global_position
		_vein_bubble.top_inset = _bubble_top_inset(_vein_bubble)
		_vein_bubble.open(vein_anchor, stop)
		return

	_vein_bubble.close()
	_bubble_mode = BUBBLE_MODE_STATION
	_bubble_stop = stop
	var anchor: Vector2 = _map_canvas.global_position + canvas_anchor - _bubble.global_position
	_bubble.top_inset = _bubble_top_inset(_bubble)
	_bubble.open(anchor, _build_station_bubble_options(stop))
func _on_vein_bubble_action_selected(option_id: String) -> void:
	var result := StationBubble.apply_option(option_id, _bubble_stop)
	# A successful cultivate plays the canvas's own ring tween instead of the pulse.
	if option_id == StationBubble.CULTIVATE_ID and result["ok"]:
		_focus_ring_animation(_bubble_stop["vein"]["id"])
		return
	_map_canvas.play_action_result(_bubble_stop["position"], result["ok"])
# Dims and input-blocks the screen until the vein's ring tween finishes.
func _focus_ring_animation(vein_id: String) -> void:
	if not _map_canvas.is_ring_animating(vein_id):
		return
	var blocker := ColorRect.new()
	blocker.color = Color(MapPalette.colour("scrim"), 0.35)
	UI.anchor_full_rect(blocker)
	blocker.mouse_filter = Control.MOUSE_FILTER_STOP
	blocker.add_to_group(TimeTransition.HOLD_GROUP)
	add_child(blocker)
	_map_canvas.ring_animation_finished.connect(func(finished_id: String):
		if finished_id == vein_id:
			blocker.queue_free(), CONNECT_ONE_SHOT)
func _cultivate_from_panel(vein_id: String) -> void:
	var result: Dictionary = Cultivating.cultivate(vein_id)
	if result.get("ok", false):
		_focus_ring_animation(vein_id)
func _on_vein_bubble_info_selected() -> void:
	MapNav.select_vein_detail(_bubble_stop["vein"]["id"])
func _build_station_bubble_options(stop: Dictionary) -> Array:
	var result: Array = []
	for opt in StationBubble.station_options(stop):
		result.append({
			"id": opt["id"],
			"label": _station_option_label(opt["id"], stop, not opt["disabled"]),
			"disabled": opt["disabled"],
			"reason": opt["reason"],
		})
	return result
func _station_option_label(option_id: String, stop: Dictionary, available: bool = true) -> String:
	match option_id:
		StationBubble.CULTIVATE_ID:
			var vein: Dictionary = stop["vein"]
			if vein["growth"] >= Cultivating.ceiling(vein):
				return "Vein at ceiling"
			return UI.format_block_cost_label("Cultivate", 1, available)
		StationBubble.PRUNE_LIGHT_ID:
			return _prune_option_label("Prune (light)", stop["vein"], GameData.VEIN_GROWTH["pruneLightDepth"])
		StationBubble.PRUNE_HARD_ID:
			return _prune_option_label("Prune (hard)", stop["vein"], GameData.VEIN_GROWTH["pruneHardDepth"])
		StationBubble.MANAGE_ID:
			return _manage_option_label(stop)
		_:
			return ""

func _prune_option_label(action_label: String, vein: Dictionary, depth: int) -> String:
	var projected: String = Cultivating.player_prune_yield_text(vein, depth)
	return "%s · %s ore" % [UI.format_block_cost_label(action_label, 1, not Cultivating.prune_gate(vein, depth, vein["district"])["disabled"]), projected]
func _manage_option_label(stop: Dictionary) -> String:
	if stop["kind"] != "vein" or stop.get("owner") != "player":
		return "Manage"
	var vein: Dictionary = stop["vein"]
	var band: Dictionary = Cultivating.growth_band(vein)
	if band["id"] == "collapsed":
		return "Manage — %s, may vanish any day" % band["label"]
	return "Manage — %s, %s" % [band["label"], Cultivating.days_to_wall_text(vein)]
func _on_station_bubble_option_selected(option_id: String) -> void:
	var result := StationBubble.apply_option(option_id, _bubble_stop)
	if option_id != StationBubble.MANAGE_ID:
		_map_canvas.play_action_result(_bubble_stop["position"], result["ok"])

func _build_district_panel(district_id: String) -> void:
	var district: Dictionary = GameData.DISTRICTS[district_id]

	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_PASS  # drags must reach the scroller
	panel.add_theme_stylebox_override("panel", MapCardStyle.card_panel(18, 0.12))
	_content.add_child(panel)
	var body := UI.vbox(10)
	panel.add_child(body)

	var back := MapCardStyle.style_button(UI.button("‹ Back to districts", func(): MapNav.back_to_list()))
	back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	body.add_child(back)
	body.add_child(MapCardStyle.label(district["name"], 20, MapCardStyle.ink()))
	body.add_child(MapCardStyle.label(district["blurb"], 14, MapCardStyle.ink()))

	var indicators := Districts.derived_indicators(district_id)
	if not indicators.is_empty():
		body.add_child(MapCardStyle.label(" · ".join(indicators), 12, MapCardStyle.dim()))

	body.add_child(_build_district_actions(district_id))
	_add_turf_section(body, district_id)
	_add_perks_section(body, district_id)

	body.add_child(MapCardStyle.label("Sites", 15, MapCardStyle.ink()))
	var sites := Sites.sites_in_district(district_id)
	if sites.is_empty():
		body.add_child(MapCardStyle.label("No sites discovered yet. Prospect to find one.", 12, MapCardStyle.dim()))
	else:
		for site in sites:
			body.add_child(_build_site_row(site))

# PROSE-REVIEW: Turf section UI strings.
func _add_turf_section(body: VBoxContainer, district_id: String) -> void:
	var turf := TurfPanel.build(district_id)
	var sections: Dictionary = turf["sections"]
	if sections["contenders"].is_empty():
		return
	var heading := "Turf"
	if turf["status_label"] != "":
		heading += " — %s" % turf["status_label"]
	body.add_child(MapCardStyle.label(heading, 15, MapCardStyle.ink()))
	body.add_child(_turf_share_bar(sections["contenders"]))
	var shares := []
	for row in sections["contenders"]:
		shares.append("%s %d%% (%d)" % [row["name"], row["share_pct"], row["veins"]])
	body.add_child(_wrapped_dim(" · ".join(shares)))
	for section in TurfPanel.SECTIONS:
		if section in ["contenders", "benefits"]:
			continue  # contenders drawn as the bar above; benefits as Perks cards below
		for row in sections[section]:
			var text := _turf_row_text(section, row)
			body.add_child(_dim_label(text))

# Stacked 8px bar, one segment per contender sized by share, in faction/player colours.
func _turf_share_bar(contenders: Array) -> HBoxContainer:
	var bar := UI.hbox(0)
	bar.custom_minimum_size = Vector2(0, 8)
	for i in contenders.size():
		var row: Dictionary = contenders[i]
		if int(row["share_pct"]) <= 0:
			continue
		var colour := MapPalette.colour("player") if row["contender"] == Turf.PLAYER else MapPalette.faction_colour(row["contender"])
		var seg_style := MapCardStyle.skin(colour, 0, false)
		if i == 0:
			seg_style.corner_radius_top_left = 4
			seg_style.corner_radius_bottom_left = 4
		if i == contenders.size() - 1:
			seg_style.corner_radius_top_right = 4
			seg_style.corner_radius_bottom_right = 4
		var seg := Panel.new()
		seg.mouse_filter = Control.MOUSE_FILTER_PASS
		seg.add_theme_stylebox_override("panel", seg_style)
		seg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		seg.size_flags_stretch_ratio = float(row["share_pct"])
		bar.add_child(seg)
	return bar

# PROSE-REVIEW: Perks section UI strings.
const _PERK_STATUS_TEXT := { "active": "Active", "half": "Half strength", "idle": "Idle here", "locked": "Locked" }
const _PRESENCE_PILL := { Turf.TIER_CONTROL: "active", Turf.TIER_FOOTHOLD: "half" }

# All factions' perks: turf perks per faction card (with presence), then global perks.
func _add_perks_section(body: VBoxContainer, district_id: String) -> void:
	var groups := TurfPanel.perk_groups(district_id)
	body.add_child(_group_heading("Perks here"))
	body.add_child(_wrapped_dim("Only work where that faction holds ground. Foothold = half strength."))
	if groups["here"].is_empty():
		body.add_child(_wrapped_dim("No faction holds ground here yet."))
	for card in groups["here"]:
		body.add_child(_faction_perk_card(card))
	body.add_child(_group_heading("Everywhere"))
	body.add_child(_wrapped_dim("Not tied to this district. Same in every district."))
	var rows := UI.vbox(0)
	body.add_child(rows)
	for perk_row in groups["everywhere"]:
		_add_everywhere_row(rows, perk_row)
	if groups["locked_hidden"] > 0:
		var more := UI.vbox(0)
		more.visible = false
		for perk_row in groups["everywhere_hidden"]:
			_add_everywhere_row(more, perk_row)
		var toggle := MapCardStyle.style_button(UI.button("+ %d more locked" % groups["locked_hidden"], func(): pass))
		toggle.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		toggle.pressed.connect(func():
			more.visible = true
			toggle.visible = false)
		body.add_child(more)
		body.add_child(toggle)
	body.add_child(_dim_label("Full ladder: Phone › Factions."))

func _group_heading(text: String) -> Label:
	return MapCardStyle.label(text.to_upper(), 12, MapCardStyle.gold())

func _wrapped_dim(text: String) -> Label:
	var l := _dim_label(text)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l

# Bordered card per faction: name + presence pill, then its turf perks.
func _faction_perk_card(card: Dictionary) -> PanelContainer:
	var style := MapCardStyle.skin(Color(0, 0, 0, 0), 10)
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.content_margin_top = 10
	style.content_margin_bottom = 10
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_PASS
	panel.add_theme_stylebox_override("panel", style)
	if card["presence"] == Turf.TIER_NONE:
		panel.modulate.a = 0.82
	var col := UI.vbox(8)
	panel.add_child(col)
	var head := UI.hbox(8)
	var fname := MapCardStyle.label(card["name"], 14, MapCardStyle.ink())
	fname.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(fname)
	head.add_child(MapCardStyle.pill(card["presence_label"], _PRESENCE_PILL.get(card["presence"], "plain")))
	col.add_child(head)
	for perk_row in card["perks"]:
		col.add_child(_perk_line(perk_row, false))
	return panel

func _add_everywhere_row(rows: VBoxContainer, perk_row: Dictionary) -> void:
	if rows.get_child_count() > 0:
		var rule := ColorRect.new()
		rule.color = MapCardStyle.line()
		rule.custom_minimum_size = Vector2(0, 1)
		rule.mouse_filter = Control.MOUSE_FILTER_PASS
		rows.add_child(rule)
	var line := _perk_line(perk_row, true)
	var pad := MarginContainer.new()
	pad.add_theme_constant_override("margin_top", 7)
	pad.add_theme_constant_override("margin_bottom", 7)
	pad.add_child(line)
	rows.add_child(pad)

# Perk name over its description / unlock requirement, status pill on the right.
func _perk_line(row: Dictionary, with_faction: bool) -> HBoxContainer:
	var name_text: String = row["label"]
	if with_faction:
		name_text = "%s · %s" % [row["faction_name"], name_text]
	var detail: String = row["note"] if row["note"] != "" else row["description"]
	var line := UI.hbox(10)
	var text_col := UI.vbox(1)
	text_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var name_label := MapCardStyle.label(name_text, 14, MapCardStyle.ink() if row["unlocked"] else MapCardStyle.dim())
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text_col.add_child(name_label)
	text_col.add_child(_wrapped_dim(detail))
	line.add_child(text_col)
	line.add_child(MapCardStyle.pill(_PERK_STATUS_TEXT[row["status"]], row["status"]))
	return line

func _turf_row_text(section: String, row: Dictionary) -> String:
	match section:
		"flip":
			if row["kind"] == "spare":
				return "Lead to spare: %d vein(s)" % row["veins"]
			return "Veins to take control: %d" % row["veins"]
		"modifiers":
			return "%s %+d%% (%s)" % [row["label"], int(round(float(row["value"]) * 100.0)), row["source_name"]]
		"harassment":
			var text := "%s (%s)" % [row["label"], row["source_name"]]
			if int(row["escalation"]) > 0:
				text += " · worsening x%d" % int(row["escalation"])
			return text
		"grudges":
			return "Score to settle with %s · %d day(s) to answer" % [row["source_name"], int(row["daysLeft"])]
		_:
			return ""

func _map_card() -> Dictionary:
	var c := UI.card()
	(c["panel"] as PanelContainer).add_theme_stylebox_override("panel", MapCardStyle.inset_panel())
	return c

func _dim_label(text: String) -> Label:
	return MapCardStyle.label(text, 12, MapCardStyle.dim())

func _build_district_actions(district_id: String) -> Control:
	var district: Dictionary = GameData.DISTRICTS[district_id]
	var row := UI.hflow()

	var site_cap: int = district.get("siteCap", 0)
	if site_cap <= 0:
		row.add_child(UI.expand_fill(_dim_label("No prospecting here")))
	elif not GameState.state["flags"]["cultivationTutorialSeen"]:
		row.add_child(UI.expand_fill(_dim_label("Prospecting — see Archie first")))
	else:
		var prospect_button := UI.button(UI.format_block_cost_label("Prospect", 1, Travel.can_afford(district_id, 1)) + (" " + ActiveEffects.LADY_TAG if ActiveEffects.lady_active() else ""), func(): Sites.prospect(district_id))
		prospect_button.disabled = not Travel.can_afford(district_id, 1)
		row.add_child(MapCardStyle.style_button(prospect_button))

	if GameState.state["world"]["currentDistrict"] == district_id:
		row.add_child(UI.expand_fill(_dim_label("Travel (already here)")))
	else:
		row.add_child(MapCardStyle.style_button(UI.button("Travel", func(): Travel.travel_to(district_id))))
		if Crafting.inventory_qty("wormhole") > 0:
			var wormhole := MapCardStyle.style_button(UI.symbol_button([ItemIcons.part("wormhole"), " Wormhole"], func(): Travel.travel_via_wormhole(district_id)))
			MapCardStyle.tint_symbols(wormhole, MapCardStyle.action())
			row.add_child(wormhole)

	return row

func _build_site_row(site: Dictionary) -> Control:
	var ore: Dictionary = GameData.ORE_TYPES[site["oreType"]]
	var site_id: String = site["id"]

	var c := _map_card()
	c["content"].add_child(MapCardStyle.tint_symbols(UI.symbol_row(["%s — " % String(site["tier"]).capitalize(), { "symbol": ore["symbol"], "fallback": SymbolGlyph.ore_fallback(site["oreType"]) }, " %s" % ore["name"]], { "heading_size": 14 }), MapCardStyle.ink()))
	c["content"].add_child(_dim_label(_site_claim_state_text(site)))

	var actions := UI.hflow()
	actions.add_child(MapCardStyle.style_button(UI.button("View", func(): MapNav.select_site(site_id))))
	if site["factionVein"] != null and GameState.state["flags"].get("veinSaleUnlocked", false):
		actions.add_child(_build_buy_vein_button(site["factionVein"]))
	c["content"].add_child(actions)
	return c["panel"]
func _build_buy_vein_button(faction_vein: Dictionary) -> Button:
	var vein_id: String = faction_vein["id"]
	var faction_id: String = faction_vein["factionId"]
	var price: int = VeinTrade.quote(faction_vein, faction_id)
	var button := UI.button("Buy — £%d" % price, func(): VeinTrade.buy_from_faction(vein_id, faction_id))
	button.disabled = GameState.state["player"]["cash"] < price
	return MapCardStyle.style_button(button)

func _site_claim_state_text(site: Dictionary) -> String:
	if site["claimed"]:
		return "Yours"
	if site["factionVein"] != null:
		return "Claimed by %s" % GameData.FACTIONS[site["factionVein"]["factionId"]]["shortName"]
	return "Unclaimed"

func _build_site_sheet(site_id: String) -> void:
	var site = Sites.find_site(site_id)
	if site == null:
		return

	var dim := ColorRect.new()
	dim.color = Color(MapPalette.colour("scrim"), 0.5)
	UI.anchor_full_rect(dim)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	dim.gui_input.connect(_on_sheet_dim_gui_input)
	_sheet_layer.add_child(dim)

	var card := PanelContainer.new()
	UI.anchor_bottom_wide(card)
	card.offset_top = -SHEET_HEIGHT
	card.offset_bottom = 0
	var sheet_style := MapCardStyle.card_panel(18, 0.18)
	sheet_style.corner_radius_bottom_left = 0
	sheet_style.corner_radius_bottom_right = 0
	card.add_theme_stylebox_override("panel", sheet_style)
	_sheet_layer.add_child(card)

	var scroll := UI.scroll_container()
	card.add_child(scroll)
	var content := UI.vbox(8)
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(content)

	var ore: Dictionary = GameData.ORE_TYPES[site["oreType"]]
	content.add_child(MapCardStyle.tint_symbols(UI.symbol_row(["%s — " % String(site["tier"]).capitalize(), { "symbol": ore["symbol"], "fallback": SymbolGlyph.ore_fallback(site["oreType"]) }, " %s" % ore["name"]], { "heading_size": 20 }), MapCardStyle.ink()))
	content.add_child(_dim_label(_site_claim_state_text(site)))

	var bonuses: Array = site["bonuses"]
	if not bonuses.is_empty():
		content.add_child(_dim_label("Bonuses: %s" % ", ".join(bonuses)))
	if site["hasNaturalVein"] and not site["claimed"]:
		content.add_child(_dim_label("A natural vein runs here — claiming grants a free bonus vein."))

	if site["factionVein"] != null:
		_build_faction_vein_content(content, site["factionVein"], site_id)
	elif site["claimed"]:
		_build_claimed_site_content(content, site)
	elif site["tier"] == "barren":
		content.add_child(_dim_label("Barren — nothing to seed here."))
	else:
		content.add_child(_build_seed_row(site))

	content.add_child(MapCardStyle.style_button(UI.button("Close", func(): MapNav.close_site_sheet())))

func _on_sheet_dim_gui_input(event: InputEvent) -> void:
	if (event is InputEventMouseButton or event is InputEventScreenTouch) and event.pressed:
		MapNav.close_site_sheet()
func _build_faction_vein_content(content: VBoxContainer, vein: Dictionary, site_id: String) -> void:
	var faction: Dictionary = GameData.FACTIONS[vein["factionId"]]
	var ore: Dictionary = GameData.ORE_TYPES[vein["oreType"]]
	var district: String = vein["district"]

	var band: Dictionary = Cultivating.growth_band(vein)

	var c := _map_card()
	c["content"].add_child(MapCardStyle.label(faction["name"], 14, MapPalette.faction_colour(faction["id"])))
	c["content"].add_child(MapCardStyle.tint_symbols(UI.symbol_row([{ "symbol": ore["symbol"], "fallback": SymbolGlyph.ore_fallback(vein["oreType"]) }, " %s — %s" % [ore["name"], band["label"]]]), MapCardStyle.dim()))
	if Raiding.is_weakened(vein):
		var line := String(GameData.RAID_SECURITY["weakened"]["mapLine"]).format({ "date": Calendar.format_day(Raiding.weakened_until(vein)) })
		c["content"].add_child(MapCardStyle.label(line, 12, MapPalette.colour("danger")))
	for row in Intel.vein_security_read(vein):
		c["content"].add_child(MapCardStyle.label("%s: %s" % [row["label"], row["text"]], 12, MapCardStyle.dim()))

	var actions := UI.hflow()

	var raid_button := UI.button(UI.format_block_cost_label("Raid", 1, Travel.can_afford(district, 1)), func():
		Raiding.prepare_raid(vein)
	)
	raid_button.disabled = not Travel.can_afford(district, 1) or Collective.is_quest_locked_vein(vein["id"])
	actions.add_child(MapCardStyle.style_button(raid_button))
	var scout_button := UI.button(UI.format_block_cost_label(String(GameData.INTEL["scout"]["action"]), 1, Travel.can_afford(district, 1)), func():
		Intel.scout(vein)
	)
	scout_button.disabled = not Travel.can_afford(district, 1)
	actions.add_child(MapCardStyle.style_button(scout_button))
	if GameState.state["flags"].get("veinSaleUnlocked", false):
		actions.add_child(_build_buy_vein_button(vein))

	c["content"].add_child(actions)

	content.add_child(c["panel"])

func _build_claimed_site_content(content: VBoxContainer, site: Dictionary) -> void:
	var veins := _veins_for_site(site["id"])
	if veins.is_empty():
		# collective-act2 spec §11.3 item 4: a ruined site says nothing about why.
		content.add_child(_dim_label("Nothing to do here." if site.get("ruinedByFirm", false) else "This site's vein has collapsed. Nothing to do here."))
		return
	for vein in veins:
		content.add_child(_build_vein_action_card(vein))

func _veins_for_site(site_id: String) -> Array:
	var result: Array = []
	for vein in GameState.state["player"]["veins"]:
		if vein.get("siteId") == site_id:
			result.append(vein)
	return result

func _build_seed_row(site: Dictionary) -> Control:
	var player: Dictionary = GameState.state["player"]
	var ore_type: String = site["oreType"]
	var district: String = site["district"]
	var site_id: String = site["id"]

	var cost := { "label": "Seed", "resource": ore_type, "amount": GameData.SEED_ORE_COST }
	var label_text := UI.format_block_cost_label(UI.format_cost_label(cost, player["orichalchum"]), 1, player["orichalchum"].get(ore_type, 0) >= GameData.SEED_ORE_COST and Travel.can_afford(district, 1))

	var have: int = player["orichalchum"].get(ore_type, 0)
	if ActiveEffects.lady_active():
		label_text += " " + ActiveEffects.LADY_TAG
	var b := UI.button(label_text, func(): Sites.attempt_seed(site_id))
	b.disabled = have < GameData.SEED_ORE_COST or not Travel.can_afford(district, 1)
	return MapCardStyle.style_button(b)

func _build_vein_action_card(vein: Dictionary) -> Control:
	var c := _map_card()
	var ore: Dictionary = GameData.ORE_TYPES[vein["oreType"]]
	var band: Dictionary = Cultivating.growth_band(vein)
	var district: String = vein["district"]
	var vein_id: String = vein["id"]
	var vein_ceiling: int = Cultivating.ceiling(vein)
	var at_ceiling: bool = vein["growth"] >= vein_ceiling
	var collapsed: bool = band["id"] == "collapsed"

	c["content"].add_child(MapCardStyle.tint_symbols(UI.symbol_row([{ "symbol": ore["symbol"], "fallback": SymbolGlyph.ore_fallback(vein["oreType"]) }, " %s — %s" % [ore["name"], band["label"]]], { "heading_size": 14 }), MapCardStyle.ink()))
	c["content"].add_child(_dim_label(vein["location"]))
	c["content"].add_child(_security_line(vein, MapCardStyle.ink()))
	if Raiding.has_pending_defend(vein_id):
		c["content"].add_child(MapCardStyle.label("Under raid — defend now or lose it at the next tick.", 12, MapPalette.colour("danger")))
		var defend := UI.button("Defend", func(): Raiding.prepare_defend(vein_id))
		UI.style_action_button(defend, MapPalette.colour("danger"))
		c["content"].add_child(defend)

	c["content"].add_child(_dim_label("Growth: %d/%d" % [vein["growth"], vein_ceiling]))
	c["content"].add_child(MapCardStyle.style_bar(UI.bar(vein["growth"], vein_ceiling)))
	if collapsed:
		c["content"].add_child(MapCardStyle.label(Cultivating.COLLAPSED_VEIN_WARNING, 12, MapPalette.colour("danger")))
	else:
		c["content"].add_child(_dim_label(Cultivating.days_to_wall_text(vein)))
	if Lenses.life_drift_sight():
		c["content"].add_child(_dim_label(Cultivating.drift_forecast_text(vein)))
	var actions := UI.hflow()

	var cultivate_label := "Vein at ceiling" if at_ceiling else UI.format_block_cost_label("Cultivate", 1, Travel.can_afford(district, 1))
	var cultivate_button := UI.button(cultivate_label, func(): _cultivate_from_panel(vein_id))
	cultivate_button.disabled = at_ceiling or not Travel.can_afford(district, 1) or not Harassment.vein_gate(vein_id, true)["ok"]
	actions.add_child(MapCardStyle.style_button(cultivate_button))

	actions.add_child(_build_prune_button("Prune (light)", vein, GameData.VEIN_GROWTH["pruneLightDepth"], district))
	actions.add_child(_build_prune_button("Prune (hard)", vein, GameData.VEIN_GROWTH["pruneHardDepth"], district))

	c["content"].add_child(actions)
	var security_row: Variant = _build_security_row(vein)
	if security_row != null:
		c["content"].add_child(security_row)
	c["content"].add_child(_build_alarm_row(vein))
	var vein_station_row: Variant = _build_vein_station_row(vein)
	if vein_station_row != null:
		c["content"].add_child(vein_station_row)

	return c["panel"]
func _build_prune_button(action_label: String, vein: Dictionary, depth: int, district: String) -> Control:
	var vein_id: String = vein["id"]
	var label_text := _prune_option_label(action_label, vein, depth)
	var gate: Dictionary = Cultivating.prune_gate(vein, depth, district)
	return MapCardStyle.action_button(label_text, func(): Cultivating.prune(vein_id, depth), gate["disabled"], gate["reason"])
func _security_line(vein: Dictionary, colour: Color) -> Control:
	var row := UI.hbox(5)
	var glyph := UI.icon_glyph_control(Icons.draw_padlock, 0.8, colour)
	glyph.custom_minimum_size = Vector2(18, 18)
	row.add_child(glyph)
	row.add_child(MapCardStyle.label(Cultivating.security_label(vein), 12, colour))
	var guard_cost: String = GuardUpkeep.weekly_cost_text(Cultivating.vein_guard_count(vein))
	if guard_cost != "":
		row.add_child(MapCardStyle.label("· %s" % guard_cost, 12, colour))
	return row
func _build_vein_station_row(_vein: Dictionary) -> Variant:
	if not GameState.state["home"]["rooms"].has("veinStation"):
		return null
	return _dim_label("Vein Station assignment: see BizBrief → Manage → Procurement.")
func _build_security_row(vein: Dictionary) -> Variant:
	var upgrade: Dictionary = Cultivating.next_security_upgrade(vein)
	if upgrade.is_empty():
		return null
	var player: Dictionary = GameState.state["player"]
	var vein_id: String = vein["id"]

	var label: String = "Upgrade to %s" % upgrade["label"]
	var cost := { "label": label, "resource": "cash", "amount": upgrade["cost"] }
	var text: String = UI.format_cost_label(cost, { "cash": player["cash"] })

	var b := UI.button(text, func(): Cultivating.upgrade_vein_security(vein_id))
	b.disabled = player["cash"] < upgrade["cost"]
	return MapCardStyle.style_button(b)
func _build_alarm_row(vein: Dictionary) -> Control:
	var alarm_data: Dictionary = GameData.VEIN_ALARM[Cultivating.ALARM_UPGRADE_ID]
	if vein["alarmUpgrades"].has(Cultivating.ALARM_UPGRADE_ID):
		return _dim_label("%s: installed" % alarm_data["label"])

	var player: Dictionary = GameState.state["player"]
	var cost := { "label": "Install %s" % alarm_data["label"], "resource": "cash", "amount": alarm_data["cost"] }
	var vein_id: String = vein["id"]

	var b := UI.button(UI.format_cost_label(cost, { "cash": player["cash"] }), func(): Cultivating.add_alarm(vein_id))
	b.disabled = player["cash"] < alarm_data["cost"]
	return MapCardStyle.style_button(b)
