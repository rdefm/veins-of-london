class_name MapCardStyle
extends RefCounted

# Shared paper-card look: the vein-popover family (cream rounded card, soft
# shadow, muted grey labels, dark ink, round icon buttons / quiet text
# buttons) over the Map palette's card tokens (MapPalette,
# data/map_palette.json). Every caller follows the Map dark toggle;
# CardTheme writes the same look into the shared theme as its defaults.

static func paper() -> Color:
	return MapPalette.colour("cardPaper")


static func ink() -> Color:
	return MapPalette.colour("cardInk")


static func dim() -> Color:
	return MapPalette.colour("cardDim")


# Theme-grey reason/hint text (UI.muted_label's colour in light).
static func muted() -> Color:
	return MapPalette.colour("cardMuted")


# Map-card action accent: ui_action_red in light, a lighter dark-only variant
# that keeps >=4.5:1 on dark cardPaper.
static func action() -> Color:
	return MapPalette.colour("cardAction")


static func line() -> Color:
	return MapPalette.colour("cardLine")


static func gold() -> Color:
	return MapPalette.colour("cardGold")


static func sage() -> Color:
	return MapPalette.colour("cardSage")


# A Lab band on its gauge track: reads against both cardLine and cardPaper.
static func band() -> Color:
	return MapPalette.colour("cardBand")


static func skin(fill: Color, radius: int, border: bool = true) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.set_corner_radius_all(radius)
	style.set_border_width_all(1 if border else 0)
	style.border_color = line()
	return style


# Full popup/card panel: paper fill, rounded border and a soft drop shadow.
static func card_panel(radius: int = 18, shadow_alpha: float = 0.16) -> StyleBoxFlat:
	var style := skin(paper(), radius)
	style.content_margin_left = 16
	style.content_margin_right = 16
	style.content_margin_top = 14
	style.content_margin_bottom = 14
	style.shadow_color = Color(MapPalette.colour("shadow"), shadow_alpha)
	style.shadow_size = 18
	style.shadow_offset = Vector2(0, 10)
	return style


# Round action-icon button states shared by the map bubbles' Harvest/
# Cultivate-style circular actions.
static func action_circle_style(state: String) -> StyleBoxFlat:
	var fill := sage()
	match state:
		"hover":
			fill = fill.lightened(0.15)
		"pressed":
			fill = line()
		"disabled":
			fill = paper()
	return skin(fill, 22)


# Nested section card inside a card_panel (site rows, vein/faction cards).
static func inset_panel() -> StyleBoxFlat:
	var style := skin(Color(sage(), 0.45), 12)
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 10
	style.content_margin_bottom = 10
	return style


# Label carrying a CardTheme.LABEL_ROLES variation (size + colour from the theme).
static func role_label(text: String, role: String) -> Label:
	var l := UI.label(text)
	l.theme_type_variation = role
	return l


# role_label with a data colour (band, ore) over the role's size.
static func role_label_tinted(text: String, role: String, colour: Color) -> Label:
	var l := role_label(text, role)
	l.add_theme_color_override("font_color", colour)
	return l


# Card panel + content vbox using the CompactCardPanel role (r12, shadow .08).
static func compact_card(sep: int = 8) -> Dictionary:
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_PASS
	panel.theme_type_variation = "CompactCardPanel"
	var content := UI.vbox(sep)
	panel.add_child(content)
	return { "panel": panel, "content": content }


# Text button left to the theme's Button (ActionButton role) styling.
static func role_button(text: String, callback: Callable, disabled: bool = false) -> Button:
	var b := UI.button(text, callback)
	b.disabled = disabled
	return b


static func label(text: String, size: int, colour: Color) -> Label:
	var l := UI.label(text)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", colour)
	return l


# Map-card text button: action accent when live, dim() when disabled. Call after
# `disabled` is set.
static func style_button(b: Button) -> Button:
	UI.style_action_button(b, dim() if b.disabled else action())
	return b


# Recolours a UI.symbol_row / symbol_button's labels and glyphs to `colour`.
static func tint_symbols(root: Control, colour: Color) -> Control:
	for child in root.get_children():
		if child is Label:
			child.add_theme_color_override("font_color", colour)
		elif child is SymbolGlyph:
			child.color = colour
		elif child is Container:
			tint_symbols(child, colour)
	return root


static func style_bar(bar: ProgressBar) -> ProgressBar:
	bar.add_theme_stylebox_override("background", skin(sage(), 4, false))
	bar.add_theme_stylebox_override("fill", skin(gold(), 4, false))
	return bar


# Map-card version of UI.action_button: styled button plus a dim() reason line
# when disabled.
static func action_button(text: String, callback: Callable, disabled: bool = false, reason: String = "") -> Control:
	var row := UI.vbox(2)
	var b := UI.button(text, callback)
	b.disabled = disabled
	row.add_child(style_button(b))
	if disabled and reason != "":
		row.add_child(label(reason, 12, dim()))
	return row


# Card-family PanelContainer + content column, the styled counterpart of
# UI.card(). `shadow_alpha` 0 drops the shadow for a card nested in a card.
static func card(radius: int = 14, shadow_alpha: float = 0.08, sep: int = 8) -> Dictionary:
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_PASS
	var style := card_panel(radius, shadow_alpha)
	if shadow_alpha <= 0.0:
		style.shadow_size = 0
	panel.add_theme_stylebox_override("panel", style)
	var content := UI.vbox(sep)
	panel.add_child(content)
	return { "panel": panel, "content": content }


# Small rounded status pill. kind: "active" (guarded fill), "half" (gold
# fill), "idle" (gold outline), "plain" (no fill, dim text), else locked (sage fill).
static func pill(text: String, kind: String) -> PanelContainer:
	var fill := sage()
	var edge := line()
	var text_colour := dim()
	match kind:
		"active":
			fill = MapPalette.colour("guarded")
			edge = fill
			text_colour = paper()
		"half":
			fill = gold()
			edge = fill
			text_colour = paper()
		"idle":
			fill = Color(0, 0, 0, 0)
			edge = gold()
			text_colour = gold()
		"plain":
			fill = Color(0, 0, 0, 0)
	var style := skin(fill, 999)
	style.border_color = edge
	style.content_margin_left = 9
	style.content_margin_right = 9
	style.content_margin_top = 2
	style.content_margin_bottom = 2
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_PASS
	panel.add_theme_stylebox_override("panel", style)
	panel.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	panel.size_flags_horizontal = Control.SIZE_SHRINK_END
	var l := label(text, 11, text_colour)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.custom_minimum_size.x = minf(l.custom_minimum_size.x, PILL_MAX_TEXT_WIDTH)
	panel.add_child(l)
	return panel


# Muted grey section label (a card's small group header or hint line).
static func section_label(text: String, size: int = 12) -> Label:
	return label(text, size, dim())


# Quiet text button: action-accent text, no fill until hovered.
static func text_button(text: String, callback: Callable, disabled: bool = false) -> Button:
	var b := UI.button(text, callback)
	b.disabled = disabled
	return style_button(b)


# text_button counterpart of UI.symbol_button: glyphs tinted with the text.
static func symbol_text_button(parts: Array, callback: Callable, disabled: bool = false) -> Button:
	var b := UI.symbol_button(parts, callback)
	b.disabled = disabled
	style_button(b)
	tint_symbols(b, dim() if disabled else action())
	return b


# Right-aligned row of quiet text buttons: a card's dismiss/confirm footer.
static func footer(buttons: Array) -> HBoxContainer:
	var row := UI.hbox(4)
	row.alignment = BoxContainer.ALIGNMENT_END
	for b in buttons:
		row.add_child(b)
	return row


# Card-family PanelContainer look for an existing panel (a UI.card() or a
# screen-owned PanelContainer).
static func style_panel(panel: PanelContainer, radius: int = 14, shadow_alpha: float = 0.08) -> PanelContainer:
	var style := card_panel(radius, shadow_alpha)
	if shadow_alpha <= 0.0:
		style.shadow_size = 0
	panel.add_theme_stylebox_override("panel", style)
	return panel


const ROW_HEIGHT := 40.0
# Status pills ellipsize their text past this width so they stay inside a card.
const PILL_MAX_TEXT_WIDTH := 96.0

static func _row_style(fill: Color) -> StyleBoxFlat:
	var style := skin(fill, 10, false)
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 6
	style.content_margin_bottom = 6
	return style


# Full-width list row in ink text; `selected` shows a sage fill and disables
# the row (re-picking the current choice is a no-op).
static func option_row(text: String, callback: Callable, selected: bool = false) -> Button:
	var b := UI.button(text, callback)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.clip_text = true
	b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	b.custom_minimum_size.y = ROW_HEIGHT
	b.disabled = selected
	b.add_theme_stylebox_override("normal", _row_style(Color.TRANSPARENT))
	b.add_theme_stylebox_override("hover", _row_style(Color(sage(), 0.6)))
	b.add_theme_stylebox_override("pressed", _row_style(sage()))
	b.add_theme_stylebox_override("disabled", _row_style(sage()))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	for key in ["font_color", "font_hover_color", "font_pressed_color", "font_disabled_color", "font_focus_color"]:
		b.add_theme_color_override(key, ink())
	return b


# Full-width list row built on UI.symbol_button: ink glyphs and text, sage
# hover; `disabled` greys it to dim() on a clear fill.
static func symbol_option_row(parts: Array, callback: Callable, disabled: bool = false) -> Button:
	var b := UI.symbol_button(parts, callback)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size.y = ROW_HEIGHT
	b.disabled = disabled
	b.add_theme_stylebox_override("normal", _row_style(Color.TRANSPARENT))
	b.add_theme_stylebox_override("hover", _row_style(Color(sage(), 0.6)))
	b.add_theme_stylebox_override("pressed", _row_style(sage()))
	b.add_theme_stylebox_override("disabled", _row_style(Color.TRANSPARENT))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	tint_symbols(b, dim() if disabled else ink())
	return b


# Round -/+ quantity stepper: `adjust` is called with -1 / +1.
static func stepper(caption: String, qty: int, adjust: Callable) -> HBoxContainer:
	var row := UI.hbox(6)
	if caption != "":
		row.add_child(section_label(caption))
	row.add_child(round_button("-", func(): adjust.call(-1)))
	var qty_label := label(str(qty), 14, ink())
	qty_label.custom_minimum_size.x = 20
	qty_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	row.add_child(qty_label)
	row.add_child(round_button("+", func(): adjust.call(1)))
	return row


# Drag-to-pick quantity from min_qty..max_qty (disabled when max_qty is
# below max(min_qty, 1)). min_qty 0 gives a "not chosen" position.
# `on_change(qty)` fires live while dragging, for labels the screen updates
# in place; `on_commit(qty)` fires once on release, where the screen hands
# the pick to its system -- committing mid-drag would rebuild the modal
# out from under the finger.
static func quantity_slider(caption: String, qty: int, max_qty: int, on_change: Callable, on_commit: Callable, min_qty: int = 1) -> HBoxContainer:
	var row := UI.hbox(8)
	if caption != "":
		row.add_child(section_label(caption))
	var top := maxi(maxi(min_qty, 1), max_qty)
	var slider := HSlider.new()
	slider.min_value = min_qty
	slider.max_value = top
	slider.step = 1
	slider.value = clampi(qty, min_qty, top)
	slider.editable = max_qty >= maxi(min_qty, 1)
	slider.custom_minimum_size.y = ROUND_BUTTON_SIZE
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var track := skin(line(), 3, false)
	track.content_margin_top = 3
	track.content_margin_bottom = 3
	slider.add_theme_stylebox_override("slider", track)
	var filled := skin(sage(), 3, false)
	slider.add_theme_stylebox_override("grabber_area", filled)
	slider.add_theme_stylebox_override("grabber_area_highlight", filled)
	slider.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	row.add_child(slider)
	var qty_label := label(str(int(slider.value)), 14, ink() if slider.editable else dim())
	qty_label.custom_minimum_size.x = 24
	qty_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(qty_label)
	slider.value_changed.connect(func(value: float):
		qty_label.text = str(int(value))
		on_change.call(int(value)))
	slider.drag_ended.connect(func(_changed: bool): on_commit.call(int(slider.value)))
	return row


# Paper pill with ink text: a text button that floats over art (pixel
# dioramas, the combat stage) where a clear-fill text_button would vanish.
static func chip_button(text: String, callback: Callable, disabled: bool = false) -> Button:
	var b := UI.button(text, callback)
	b.disabled = disabled
	b.custom_minimum_size.x = UI.text_button_width(text, _chip_style(paper()))
	return style_chip(b)


# Chip look for an existing button (a UI.symbol_button tile included). Call
# after `disabled` is set.
static func style_chip(b: Button) -> Button:
	b.custom_minimum_size.y = maxf(b.custom_minimum_size.y, ROUND_BUTTON_SIZE)
	b.add_theme_stylebox_override("normal", _chip_style(paper()))
	b.add_theme_stylebox_override("hover", _chip_style(sage()))
	b.add_theme_stylebox_override("pressed", _chip_style(line()))
	b.add_theme_stylebox_override("disabled", _chip_style(paper()))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	for key in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(key, ink())
	b.add_theme_color_override("font_disabled_color", dim())
	tint_symbols(b, dim() if b.disabled else ink())
	return b


static func _chip_style(fill: Color) -> StyleBoxFlat:
	var style := skin(fill, int(ROUND_BUTTON_SIZE / 2))
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 4
	style.content_margin_bottom = 4
	return style


const ROUND_BUTTON_SIZE := 32.0

# Small round sage button with a short ink label ("+", "-"), the text-glyph
# counterpart of the bubbles' circular icon actions.
static func round_button(text: String, callback: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.pressed.connect(callback)
	b.custom_minimum_size = Vector2(ROUND_BUTTON_SIZE, ROUND_BUTTON_SIZE)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for state in ["normal", "hover", "pressed", "disabled"]:
		var style := action_circle_style(state)
		style.set_corner_radius_all(int(ROUND_BUTTON_SIZE / 2))
		b.add_theme_stylebox_override(state, style)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	for key in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(key, ink())
	b.add_theme_color_override("font_disabled_color", dim())
	return b


# Card-family CheckButton: ink label on a transparent row.
static func style_check_button(b: CheckButton) -> CheckButton:
	var empty := _row_style(Color.TRANSPARENT)
	for state in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
		b.add_theme_stylebox_override(state, empty)
	for key in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(key, ink())
	return b
