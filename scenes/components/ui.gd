class_name UI
extends RefCounted



static func anchor_full_rect(control: Control) -> void:
	control.set_anchors_preset(Control.PRESET_FULL_RECT)
	control.offset_left = 0
	control.offset_top = 0
	control.offset_right = 0
	control.offset_bottom = 0


static func anchor_top_wide(control: Control) -> void:
	control.set_anchors_preset(Control.PRESET_TOP_WIDE)
	control.offset_left = 0
	control.offset_right = 0
	control.offset_top = 0
	control.offset_bottom = 0


static func anchor_bottom_wide(control: Control) -> void:
	control.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	control.offset_left = 0
	control.offset_right = 0


static func anchor_below_bars(control: Control) -> void:
	anchor_full_rect(control)
	control.offset_top = top_bar_clearance()
	control.offset_bottom = -NavBar.BAR_HEIGHT


static func anchor_center(control: Control) -> void:
	control.set_anchors_preset(Control.PRESET_CENTER)
	control.offset_left = 0
	control.offset_top = 0
	control.offset_right = 0
	control.offset_bottom = 0
	control.grow_horizontal = Control.GROW_DIRECTION_BOTH
	control.grow_vertical = Control.GROW_DIRECTION_BOTH


static func vbox(sep: int = 8) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", sep)
	return box


static func hbox(sep: int = 8) -> HBoxContainer:
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", sep)
	return box


static func hflow(sep: int = 8) -> HFlowContainer:
	var box := HFlowContainer.new()
	box.add_theme_constant_override("h_separation", sep)
	box.add_theme_constant_override("v_separation", sep)
	return box


static func card() -> Dictionary:
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_PASS
	var content := vbox(6)
	panel.add_child(content)
	return { "panel": panel, "content": content }


static func collapsible_section(title: String, expanded: bool, on_toggle: Callable = Callable()) -> Dictionary:
	var section := vbox(6)

	var content := vbox(6)
	content.visible = expanded

	var header := Button.new()
	header.clip_text = true
	header.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	header.alignment = HORIZONTAL_ALIGNMENT_LEFT
	header.text = _accordion_header_text(title, expanded)
	header.pressed.connect(func():
		content.visible = not content.visible
		header.text = _accordion_header_text(title, content.visible)
		if on_toggle.is_valid():
			on_toggle.call(content.visible)
	)

	section.add_child(header)
	section.add_child(content)

	return { "panel": section, "content": content, "header": header }


static func _accordion_header_text(title: String, expanded: bool) -> String:
	return "%s %s" % [title, "▾" if expanded else "▸"]


static func heading(text: String, size: int = 20) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	return label


const MAX_LABEL_TEXT_WIDTH := 220.0


# A quoted price with its lot (R§3.13): "£75/10" for ore, "£120" for an item.
static func price_text(kind: String, price: int) -> String:
	var lot := Market.price_lot(kind)
	return "£%d" % price if lot <= 1 else "£%d/%d" % [price, lot]


static func label(text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var font: Font = _THEME.get_font("font", "Label")
	if font == null:
		font = ThemeDB.fallback_font
	var text_width: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, _THEME.default_font_size).x
	l.custom_minimum_size.x = minf(text_width, MAX_LABEL_TEXT_WIDTH)
	return l


static func muted_label(text: String) -> Label:
	var l := label(text)
	l.add_theme_color_override("font_color", Color(0.541176, 0.541176, 0.541176, 1))
	return l


static func expand_fill(control: Control) -> Control:
	control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return control


static func tinted_label(text: String, colour: Color) -> Label:
	var l := label(text)
	l.add_theme_color_override("font_color", colour)
	return l


const MAX_BUTTON_TEXT_WIDTH := 220.0

const _THEME: Theme = preload("res://theme/main_theme.tres")


const SYMBOL_GLYPH_SIZE := 16.0
const _MUTED_COLOUR := Color(0.541176, 0.541176, 0.541176, 1)

static func symbol_row(parts: Array, opts: Dictionary = {}) -> Control:
	var heading_size: int = opts.get("heading_size", 0)
	var muted: bool = opts.get("muted", false)
	var colour: Color = opts.get("color", _MUTED_COLOUR if muted else _THEME.get_color("font_color", "Label"))
	var row := hbox(opts.get("sep", 4))
	for part in parts:
		row.add_child(_symbol_part(part, heading_size, colour))
	return row


static func _symbol_part(part: Variant, heading_size: int, colour: Color) -> Control:
	if part is Dictionary:
		var glyph := SymbolGlyph.new()
		glyph.symbol = part.get("symbol", "")
		glyph.draw_fallback = part.get("fallback", Callable())
		glyph.icon = part.get("icon", null)
		var glyph_size: float = SYMBOL_GLYPH_SIZE if heading_size <= 0 else float(heading_size) * 1.1
		if glyph.icon != null:
			glyph_size = maxf(glyph_size, ItemIcons.ICON_SIZE)
		glyph.custom_minimum_size = Vector2(glyph_size, glyph_size)
		glyph.font_size = heading_size if heading_size > 0 else 11
		glyph.glyph_radius = glyph_size * 0.34
		glyph.color = colour
		return glyph

	var text := String(part)
	if heading_size > 0:
		var h := heading(text, heading_size)
		h.add_theme_color_override("font_color", colour)
		return h
	var l := label(text)
	l.add_theme_color_override("font_color", colour)
	return l


static func symbol_button(parts: Array, callback: Callable) -> Button:
	var b := TapButton.new()
	b.pressed.connect(callback)
	b.clip_text = true
	b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS

	var inner := hbox(4)
	anchor_full_rect(inner)
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var font_colour: Color = _THEME.get_color("font_color", "Button")
	for part in parts:
		var child := _symbol_part(part, 0, font_colour)
		child.mouse_filter = Control.MOUSE_FILTER_IGNORE
		child.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		if child is Label:
			child.autowrap_mode = TextServer.AUTOWRAP_OFF
			child.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			child.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		inner.add_child(child)
	b.add_child(inner)

	var style := _THEME.get_stylebox("normal", "Button")
	var font: Font = _THEME.get_font("font", "Button")
	if font == null:
		font = ThemeDB.fallback_font
	var content_width := float(4 * maxi(parts.size() - 1, 0))
	for part in parts:
		if part is Dictionary:
			content_width += SYMBOL_GLYPH_SIZE
		else:
			content_width += font.get_string_size(String(part), HORIZONTAL_ALIGNMENT_LEFT, -1, _THEME.default_font_size).x
	b.custom_minimum_size.x = minf(content_width + style.get_minimum_size().x, MAX_BUTTON_TEXT_WIDTH)

	return b


static func option_button(items: Array) -> OptionButton:
	var o := OptionButton.new()
	for item in items:
		o.add_item(item)
	return o


static func button(text: String, callback: Callable) -> Button:
	var b := TapButton.new()
	b.text = text
	b.clip_text = true
	b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	b.pressed.connect(callback)
	b.custom_minimum_size.x = text_button_width(text, _THEME.get_stylebox("normal", "Button"))
	return b


# Minimum width a clip_text button needs to show `text` whole inside `style`'s
# padding, capped at MAX_BUTTON_TEXT_WIDTH.
static func text_button_width(text: String, style: StyleBox, font_size: int = _THEME.default_font_size) -> float:
	var font: Font = _THEME.get_font("font", "Button")
	if font == null:
		font = ThemeDB.fallback_font
	var text_width: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	return minf(text_width + style.get_minimum_size().x, MAX_BUTTON_TEXT_WIDTH)


const SEGMENT_HEIGHT := 40.0
const SWITCH_ROW_HEIGHT := 44.0
const SWITCH_TRACK_SIZE := Vector2(44, 24)
const SWITCH_KNOB_SIZE := 18.0
const SEGMENT_LOCKED_ALPHA := 0.5
const _SEG_RULE := Color("#e9353c")
const _SEG_FILL := Color("#172431")
const _SEG_TEXT := Color("#fbfaf6")
const _SEG_MUTED := Color("#a9b5bd")
const _SWITCH_OFF := Color("#354454")


# Equal-width options; the selected one gets a bottom red rule. Each option is
# {"key", "label", "name"}; on_select receives the key. Disabled dims the row.
static func segmented_control(options: Array, selected_key: String, on_select: Callable, disabled: bool = false) -> HBoxContainer:
	var row := hbox(0)
	row.clip_contents = true
	row.modulate.a = SEGMENT_LOCKED_ALPHA if disabled else 1.0
	for opt in options:
		var key: String = opt["key"]
		var b := button(opt["label"], func(): on_select.call(key))
		b.name = opt.get("name", "Segment_%s" % key)
		b.custom_minimum_size = Vector2(0, SEGMENT_HEIGHT)
		b.disabled = disabled
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var is_sel: bool = key == selected_key
		var box := StyleBoxFlat.new()
		box.bg_color = _SEG_FILL if is_sel else Color(0, 0, 0, 0)
		box.border_color = _SEG_RULE
		box.border_width_bottom = 3 if is_sel else 0
		box.set_content_margin_all(6)
		for state in ["normal", "hover", "pressed", "disabled"]:
			b.add_theme_stylebox_override(state, box)
		for state in ["font_color", "font_hover_color", "font_pressed_color", "font_disabled_color"]:
			b.add_theme_color_override(state, _SEG_TEXT if is_sel else _SEG_MUTED)
		row.add_child(b)
	return row


# Label + track/knob switch; whole row is the 44px tap target. on_toggle gets the new value.
static func switch_row(text: String, value: bool, on_toggle: Callable, disabled: bool = false) -> Control:
	var b := TapButton.new()
	b.flat = true
	b.toggle_mode = false
	b.custom_minimum_size = Vector2(0, SWITCH_ROW_HEIGHT)
	b.disabled = disabled
	b.pressed.connect(func(): on_toggle.call(not value))
	var row := hbox(8)
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := label(text)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.clip_text = true
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(l)
	var track := PanelContainer.new()
	track.custom_minimum_size = SWITCH_TRACK_SIZE
	track.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ts := StyleBoxFlat.new()
	ts.bg_color = _SEG_RULE if value else _SWITCH_OFF
	ts.set_corner_radius_all(12)
	track.add_theme_stylebox_override("panel", ts)
	var knob := Panel.new()
	knob.custom_minimum_size = Vector2(SWITCH_KNOB_SIZE, SWITCH_KNOB_SIZE)
	knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ks := StyleBoxFlat.new()
	ks.bg_color = _SEG_TEXT
	ks.set_corner_radius_all(9)
	knob.add_theme_stylebox_override("panel", ks)
	var knob_holder := HBoxContainer.new()
	knob_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	knob_holder.alignment = BoxContainer.ALIGNMENT_END if value else BoxContainer.ALIGNMENT_BEGIN
	knob_holder.add_child(knob)
	track.add_child(knob_holder)
	row.add_child(track)
	b.add_child(row)
	b.modulate.a = SEGMENT_LOCKED_ALPHA if disabled else 1.0
	return b


static func action_button(text: String, callback: Callable, disabled: bool = false, reason: String = "") -> Control:
	var row := vbox(2)
	var b := button(text, callback)
	b.disabled = disabled
	row.add_child(b)
	if disabled and reason != "":
		row.add_child(muted_label(reason))
	return row


const ICON_BUTTON_SIZE := 40.0
const ICON_GLYPH_SCALE := 1.4

static func icon_button(draw_icon: Callable, callback: Callable, colour_override: Variant = null) -> Button:
	var b := TapButton.new()
	b.custom_minimum_size = Vector2(ICON_BUTTON_SIZE, ICON_BUTTON_SIZE)
	b.pressed.connect(callback)

	var glyph := icon_glyph_control(draw_icon, ICON_GLYPH_SCALE, colour_override)
	anchor_full_rect(glyph)
	b.add_child(glyph)

	return b


static func icon_glyph_control(draw_icon: Callable, glyph_scale: float = ICON_GLYPH_SCALE, colour_override: Variant = null) -> Control:
	var glyph := _IconGlyph.new()
	glyph.draw_icon = draw_icon
	glyph.glyph_scale = glyph_scale
	glyph.colour_override = colour_override
	glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return glyph


class _IconGlyph extends Control:
	var draw_icon: Callable
	var glyph_scale: float = ICON_GLYPH_SCALE
	var colour_override: Variant = null

	func _draw() -> void:
		if draw_icon.is_valid():
			var colour: Color = colour_override if colour_override != null else get_theme_color("font_color", "Button")
			draw_icon.call(self, size / 2.0, colour, glyph_scale)


static func back_button(target_screen: String) -> Button:
	return button("‹ Back", func(): Nav.go_to(target_screen))


static func back_to_home_button() -> Button:
	return button("‹ Back", func(): PhoneNav.route_home())


const BUBBLE_WIDTH := 260.0

static func message_bubble(text: String, from_player: bool) -> Control:
	var row := hbox()
	if from_player:
		row.alignment = BoxContainer.ALIGNMENT_END
	var bubble := card()
	var text_label := label(text)
	text_label.custom_minimum_size.x = BUBBLE_WIDTH
	bubble["content"].add_child(text_label)
	row.add_child(bubble["panel"])
	return row


static func checklist_row(text: String, done: bool) -> Control:
	var row := hbox(6)
	var check_label := label("☑" if done else "☐")
	row.add_child(check_label)
	var text_label := label(text)
	text_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if done:
		text_label.add_theme_color_override("font_color", Color(0.541176, 0.541176, 0.541176, 1))
	row.add_child(text_label)
	return row


static func bar(value: float, max_value: float) -> ProgressBar:
	var b := ProgressBar.new()
	b.min_value = 0
	b.max_value = max(max_value, 0.0001)
	b.value = value
	b.show_percentage = false
	b.custom_minimum_size = Vector2(0, 8)
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	return b


static func format_cost_label(cost: Dictionary, holdings: Dictionary) -> String:
	var resource: String = cost.get("resource", "")
	var amount: int = cost.get("amount", 0)
	var have: int = holdings.get(resource, 0)

	var amount_text: String
	if resource == "cash":
		amount_text = "£%d (have £%d)" % [amount, have]
	else:
		amount_text = "%d %s (have %d)" % [amount, resource, have]

	var label: String = cost.get("label", "")
	if label == "":
		return amount_text
	return "%s — %s" % [label, amount_text]


static func block_cost_suffix(action_blocks: int = 1) -> String:
	if action_blocks <= 0:
		return ""
	if GameState.state["world"]["timeBlock"] == GameData.TIME_BLOCKS.size() - 1 and not TimeSystem.is_time_exhausted():
		return GameData.DAY_CLOCK["finalBlock"]
	return GameData.DAY_CLOCK["blockSingular" if action_blocks == 1 else "blockPlural"] % action_blocks


static func format_block_cost_label(action_label: String, action_blocks: int = 1, available: bool = true) -> String:
	if not available or action_blocks <= 0 or TimeSystem.is_time_exhausted():
		return action_label
	return "%s — %s" % [action_label, block_cost_suffix(action_blocks)]


static func safe_area_insets() -> Dictionary:
	var zero := { "top": 0.0, "bottom": 0.0, "left": 0.0, "right": 0.0 }

	var window_size := DisplayServer.window_get_size()
	if window_size.x <= 0 or window_size.y <= 0:
		return zero

	var loop := Engine.get_main_loop()
	if loop == null or not (loop is SceneTree):
		return zero
	var canvas_size: Vector2 = (loop as SceneTree).root.get_visible_rect().size

	var scale_x: float = canvas_size.x / float(window_size.x)
	var scale_y: float = canvas_size.y / float(window_size.y)

	var safe_area := DisplayServer.get_display_safe_area()
	return {
		"top": safe_area.position.y * scale_y,
		"bottom": (window_size.y - safe_area.position.y - safe_area.size.y) * scale_y,
		"left": safe_area.position.x * scale_x,
		"right": (window_size.x - safe_area.position.x - safe_area.size.x) * scale_x,
	}


static func safe_area_bottom_inset() -> float:
	return safe_area_insets()["bottom"]


static func safe_area_top_inset() -> float:
	return safe_area_insets()["top"]


static func top_bar_clearance() -> float:
	return TopBar.BAR_HEIGHT + safe_area_top_inset()


static func nav_bar_clearance() -> float:
	return maxf(NavBar.BAR_HEIGHT, safe_area_bottom_inset())


static func safe_area_debug_text() -> String:
	var window_size := DisplayServer.window_get_size()
	if window_size.x <= 0 or window_size.y <= 0:
		return "window 0x0 (no window open -- headless/desktop-without-window)"

	var loop := Engine.get_main_loop()
	var canvas_size := Vector2.ZERO
	if loop != null and loop is SceneTree:
		canvas_size = (loop as SceneTree).root.get_visible_rect().size

	var safe_area := DisplayServer.get_display_safe_area()
	var insets := safe_area_insets()

	return "window %dx%d\ncanvas %.0fx%.0f\nraw safe-area pos (%d,%d) size %dx%d\ninsets top=%.1f bottom=%.1f left=%.1f right=%.1f" % [
		window_size.x, window_size.y,
		canvas_size.x, canvas_size.y,
		safe_area.position.x, safe_area.position.y, safe_area.size.x, safe_area.size.y,
		insets["top"], insets["bottom"], insets["left"], insets["right"],
	]


static func scroll_container() -> ScrollContainer:
	var sc := TouchScrollContainer.new()
	anchor_full_rect(sc)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	return sc


static func screen_body(root: Control, momentum: bool = false) -> VBoxContainer:
	var sc := scroll_container()
	(sc as TouchScrollContainer).momentum = momentum
	anchor_below_bars(sc)
	root.add_child(sc)

	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_top", 16)  # breathing room only -- the scroll viewport itself (above) now clears the top bar
	margin.add_theme_constant_override("margin_bottom", 16)  # ditto, for the nav bar
	sc.add_child(margin)

	var content := vbox(12)
	margin.add_child(content)
	return content


# ui_action_red accent styling (docs/ui-vision.md §5): the one accent for
# actionable buttons/cards, muted grey when the action is unavailable.
const ACTION_COLOUR_FALLBACK := Color(0.784314, 0.062745, 0.180392, 1)
const ACTION_DISABLED_COLOUR := _MUTED_COLOUR
# Dims a custom-drawn control (the Dial) that has no disabled accent of its own.
const ACTION_DISABLED_MODULATE := Color(1, 1, 1, 0.4)
const ACTION_CARD_FILL := Color(0.980392, 0.972549, 0.952941, 1)

static func action_colour() -> Color:
	return GameData.PALETTE.get("ui_action_red", ACTION_COLOUR_FALLBACK)


static func bordered_panel_style(fill: Color, border_color: Color, corner_radius: int, margin_h: int, margin_v: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.set_border_width_all(1)
	style.border_color = border_color
	style.set_corner_radius_all(corner_radius)
	style.content_margin_left = margin_h
	style.content_margin_top = margin_v
	style.content_margin_right = margin_h
	style.content_margin_bottom = margin_v
	return style


# Flat command rows (docs/combat-animation-vision.md §2.5, combat-refining
# amendment): equal-height icon+label rows on the command surface,
# separated by 1px rules, no per-row panel/border. Height is thumb-sized.
const COMMAND_ROW_HEIGHT := 48.0
const COMMAND_ROW_ICON_SIZE := 32.0
const COMMAND_ROW_FONT_SIZE := 18
const COMMAND_ROW_MARGIN_H := 10.0
const COMMAND_ROW_RULE_COLOUR := Color(0.541176, 0.541176, 0.541176, 0.35)
const COMMAND_ROW_HOVER_ALPHA := 0.08
const COMMAND_ROW_PRESSED_ALPHA := 0.18
const COMMAND_ROW_FOCUS_BORDER := 2

static func command_row_style(accent: Color, fill_alpha: float, focus_border: int = 0) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(accent.r, accent.g, accent.b, fill_alpha)
	style.draw_center = fill_alpha > 0.0
	if focus_border > 0:
		style.set_border_width_all(focus_border)
		style.border_color = accent
	style.content_margin_left = COMMAND_ROW_MARGIN_H
	style.content_margin_right = COMMAND_ROW_MARGIN_H
	return style


static func style_command_row(b: Button, accent: Color) -> void:
	b.add_theme_stylebox_override("normal", command_row_style(accent, 0.0))
	b.add_theme_stylebox_override("hover", command_row_style(accent, COMMAND_ROW_HOVER_ALPHA))
	b.add_theme_stylebox_override("pressed", command_row_style(accent, COMMAND_ROW_PRESSED_ALPHA))
	b.add_theme_stylebox_override("hover_pressed", command_row_style(accent, COMMAND_ROW_PRESSED_ALPHA))
	b.add_theme_stylebox_override("focus", command_row_style(accent, 0.0, COMMAND_ROW_FOCUS_BORDER))
	b.add_theme_stylebox_override("disabled", command_row_style(accent, 0.0))
	b.add_theme_color_override("font_color", accent)
	b.add_theme_color_override("font_hover_color", accent)
	b.add_theme_color_override("font_pressed_color", accent)
	b.add_theme_color_override("font_disabled_color", accent)


static func command_row_rule() -> HSeparator:
	var rule := HSeparator.new()
	var line := StyleBoxLine.new()
	line.color = COMMAND_ROW_RULE_COLOUR
	line.thickness = 1
	rule.add_theme_stylebox_override("separator", line)
	rule.add_theme_constant_override("separation", 1)
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rule


static func action_button_style(accent: Color, alpha: float, border_alpha: float = 0.0, margin_h: float = 8.0, margin_v: float = 6.0) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(accent.r, accent.g, accent.b, alpha)
	style.set_corner_radius_all(8)
	if border_alpha > 0.0:
		style.set_border_width_all(1.5)
		style.border_color = Color(accent.r, accent.g, accent.b, border_alpha)
	style.content_margin_left = margin_h
	style.content_margin_top = margin_v
	style.content_margin_right = margin_h
	style.content_margin_bottom = margin_v
	return style


static func style_action_button(b: Button, accent: Color) -> void:
	b.add_theme_stylebox_override("normal", action_button_style(accent, 0.0))
	b.add_theme_stylebox_override("hover", action_button_style(accent, 0.14))
	b.add_theme_stylebox_override("pressed", action_button_style(accent, 0.22))
	b.add_theme_stylebox_override("disabled", action_button_style(accent, 0.0))
	b.add_theme_color_override("font_color", accent)
	b.add_theme_color_override("font_hover_color", accent)
	b.add_theme_color_override("font_pressed_color", accent)
	b.add_theme_color_override("font_disabled_color", accent)
