# The proposal sheet: faction, ore filter chips, good dropdown, volume, price
# and length, with the acceptance meter and breakdown (R§3.10 "Proposals"). data:
# { factionId, kind, type, filter, qty, price, weeks }. All maths is Proposals'.
class_name ProposeContractModal
extends RefCounted

const PAPER := Color("#fbfaf6")
const MUTED := Color("#a9b5bd")
const CARD := Color("#1b2a38")
const LINE := Color("#354454")
const SIGNAL := Color("#e9353c")
const WIDTH := 330.0
# Meter span as multiples of the London quote.
const METER_LOW := 0.6
const METER_HIGH := 1.8

# PROSE-REVIEW: every string on the sheet.
const TITLE := "Propose a contract"
const FILTERS := { "all": "All", "time": "Time", "physics": "Physics", "life": "Life", "fate": "Fate", "emotion": "Emotion" }
const GROUP_ORE := "Ore"
const GROUP_ITEMS := "Items"
const ORE_NAME := "%s ore"
const WANTED_MARK := "%s · wanted"
const NEED_TEXT := "They want %d. Extra only counts as resale."
const NO_NEED_TEXT := "They don't need this. They'll only buy to sell on."
const VERDICTS := {
	"accept": { "text": "Will accept", "colour": Color("#4caf6a") },
	"touch": { "text": "Touch and go", "colour": Color("#e0a030") },
	"dear": { "text": "Too dear", "colour": Color("#d9453f") },
}
const SEND_TEXT := "Send proposal"
const QTY_TEXT := "Volume"
const WEEKLY_QTY_TEXT := "Volume per week"
const LENGTH_TEXT := "Length"
const ONE_OFF_TEXT := "One-off"
const WEEKS_TEXT := "%d weeks"
const PER_WEEK_ROW := "Per week"
const TERM_ROW := "Over %d weeks"
const PRICE_LOT_TEXT := "Price per %d"
const PRICE_EACH_TEXT := "Price each"
const MONEY_TEXT := "£%d"
const LONDON_TEXT := "London £%d"
const TOP_TEXT := "Top £%d"
const CEILING_TEXT := "Ceiling £%d"
const LADY_HINT := "▨ %s would stretch this by about £%d."
const BREATH_ON := "exact ceiling shown"
const INACTIVE := "not active"
const NEED_ROW := "Need"
const RESALE_ROW := "Resale margin"
const RELATION_ROW := "Relation"
const SALES_ROW := "Sales level %d"
const MOOD_ROW := "Their mood today"
const MOOD_VALUE := "±%d%%"
const TOTAL_ROW := "On delivery"
const RELATION_NOTE := "Filled %s: relation +%d. Short or missed: relation −%d."
const PERIOD_WEEK := "week"
const PERIOD_ORDER := "order"


static func build(container: VBoxContainer, data: Dictionary) -> void:
	var faction_id: String = data["factionId"]
	var kind: String = data["kind"]
	var good_type: String = data["type"]
	var qty: int = data["qty"]
	var price: int = data["price"]
	var weeks: int = data["weeks"]
	var terms := Proposals.terms(faction_id, kind, good_type, qty)

	var head := UI.hbox(8)
	head.add_child(UI.expand_fill(_heading(TITLE, 18)))
	head.add_child(_button("✕", func(): Modal.close(), false))
	container.add_child(head)

	container.add_child(_faction_picker(faction_id, kind, good_type))
	container.add_child(_filter_chips(data["filter"]))
	container.add_child(_good_picker(faction_id, kind, good_type, data["filter"]))
	var wanted: int = terms["wanted"]
	container.add_child(_text(NEED_TEXT % wanted if wanted > 0 else NO_NEED_TEXT, MUTED, 11))

	var qty_step := Proposals.qty_step(kind)
	container.add_child(_stepper("Qty", WEEKLY_QTY_TEXT if weeks > 1 else QTY_TEXT, str(qty),
		func(): Modal.set_data("qty", Proposals.clamp_qty(kind, qty - qty_step)),
		func(): Modal.set_data("qty", Proposals.clamp_qty(kind, qty + qty_step))))
	var lot := Market.price_lot(kind)
	var price_step := int(GameData.OFFER_PROPOSAL["priceStep"])
	container.add_child(_stepper("Price", PRICE_LOT_TEXT % lot if lot > 1 else PRICE_EACH_TEXT, MONEY_TEXT % price,
		func(): Modal.set_data("price", Proposals.clamp_price(price - price_step)),
		func(): Modal.set_data("price", Proposals.clamp_price(price + price_step))))
	container.add_child(_stepper("Length", LENGTH_TEXT, WEEKS_TEXT % weeks if weeks > 1 else ONE_OFF_TEXT,
		func(): Modal.set_data("weeks", Proposals.clamp_weeks(weeks - 1)),
		func(): Modal.set_data("weeks", Proposals.clamp_weeks(weeks + 1))))

	var quote: int = terms["quote"]
	var meter := PriceMeter.new()
	meter.name = "PriceMeter"
	meter.low = quote * METER_LOW
	meter.high = quote * METER_HIGH
	meter.sure = terms["sure"]
	meter.top = terms["top"]
	meter.stretch = quote * float(terms["ladyPotential"])
	meter.price = price
	container.add_child(meter)
	var verdict: Dictionary = VERDICTS[Proposals.verdict(terms, price)]
	var readout := UI.hbox(8)
	readout.add_child(_text(LONDON_TEXT % quote, MUTED, 11))
	var verdict_label := _text(verdict["text"], verdict["colour"], 15)
	verdict_label.name = "Verdict"
	verdict_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	readout.add_child(UI.expand_fill(verdict_label))
	var exact: bool = terms["exact"]
	var top_text := _text((CEILING_TEXT if exact else TOP_TEXT) % floori(float(terms["top"]) + Proposals.EPSILON), MUTED, 11)
	top_text.name = "Top"
	readout.add_child(top_text)
	container.add_child(readout)
	if meter.stretch > 0.0:
		var hint := _text(LADY_HINT % [_item_name(ActiveEffects.LADY), roundi(meter.stretch)], PriceMeter.GOLD, 11)
		hint.name = "LadyHint"
		container.add_child(hint)

	var breakdown := UI.vbox(2)
	breakdown.name = "Breakdown"
	breakdown.add_child(_row(NEED_ROW if wanted > 0 else RESALE_ROW, _percent(float(terms["base"]) - 1.0)))
	breakdown.add_child(_row(RELATION_ROW, _percent(terms["relation"])))
	breakdown.add_child(_row(SALES_ROW % int(terms["salesLevel"]), _percent(terms["sales"])))
	breakdown.add_child(_row(MOOD_ROW, _percent(terms["mood"]) if exact else MOOD_VALUE % roundi(float(terms["moodRange"]) * 100.0)))
	breakdown.add_child(_row(_item_name(ActiveEffects.LADY), _percent(terms["lady"]) if float(terms["lady"]) > 0.0 else INACTIVE))
	breakdown.add_child(_row(_item_name(ActiveEffects.PROPHETS_BREATH), BREATH_ON if exact else INACTIVE))
	breakdown.add_child(HSeparator.new())
	var pay := Market.line_total(kind, price, qty)
	breakdown.add_child(_row(PER_WEEK_ROW if weeks > 1 else TOTAL_ROW, MONEY_TEXT % pay))
	if weeks > 1:
		breakdown.add_child(_row(TERM_ROW % weeks, MONEY_TEXT % (pay * weeks)))
	container.add_child(breakdown)
	var note := _text(RELATION_NOTE % [PERIOD_WEEK if weeks > 1 else PERIOD_ORDER,
		Proposals.relation_gain(faction_id, kind, good_type, qty, pay),
		int(GameData.OFFER_RELATION["shortPenalty"])], MUTED, 11)
	note.name = "RelationNote"
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.custom_minimum_size.x = WIDTH
	container.add_child(note)

	var reason := Proposals.blocked_reason(faction_id, kind, good_type)
	var send := _button(SEND_TEXT if reason == "" else reason, func(): _send(data), true)
	send.name = "SendProposal"
	send.disabled = reason != ""
	send.custom_minimum_size.y = 42
	container.add_child(send)


# An accepted proposal closes the sheet; a refusal re-renders it, locked.
static func _send(data: Dictionary) -> void:
	var result := Proposals.send(data["factionId"], data["kind"], data["type"], data["qty"], data["price"], data["weeks"])
	if result.get("accepted", false):
		Modal.close()
		EventBus.proposal_accepted.emit(result["contract"]["id"])


static func _faction_picker(faction_id: String, kind: String, good_type: String) -> OptionButton:
	var picker := _picker("FactionPicker")
	var factions := Proposals.open_factions()
	if not factions.has(faction_id):
		factions.append(faction_id)
	for id in factions:
		picker.add_item(GameData.FACTIONS[id]["name"])
	picker.select(factions.find(faction_id))
	picker.item_selected.connect(func(index: int): Proposals.select(factions[index], kind, good_type))
	return picker


static func _filter_chips(current: String) -> HBoxContainer:
	var row := UI.hbox(4)
	row.name = "OreFilter"
	for ore_filter in FILTERS:
		var chip := _button(FILTERS[ore_filter], func(): Proposals.set_filter(ore_filter), ore_filter == current)
		chip.name = "Filter_%s" % ore_filter
		chip.add_theme_font_size_override("font_size", 10)
		chip.custom_minimum_size.x = 0.0
		row.add_child(UI.expand_fill(chip))
	return row


# Ore on top, items below, each limited to the filter's ore.
static func _good_picker(faction_id: String, kind: String, good_type: String, ore_filter: String) -> OptionButton:
	var picker := _picker("GoodPicker")
	var goods := Proposals.goods_for_filter(ore_filter)
	var group := ""
	for good in goods:
		if good["kind"] != group:
			group = good["kind"]
			picker.add_separator(GROUP_ORE if group == "ore" else GROUP_ITEMS)
		var name_text: String = ORE_NAME % GameData.ORE_TYPES[good["type"]]["name"] if group == "ore" else GameData.RECIPES[good["type"]]["name"]
		if Exchange.wanted_qty(faction_id, group, good["type"]) > 0:
			name_text = WANTED_MARK % name_text
		picker.add_item(name_text)
		picker.set_item_metadata(picker.item_count - 1, good)
		if group == kind and good["type"] == good_type:
			picker.select(picker.item_count - 1)
	picker.item_selected.connect(func(index: int):
		var good: Dictionary = picker.get_item_metadata(index)
		Proposals.select(faction_id, good["kind"], good["type"]))
	return picker


static func _picker(node_name: String) -> OptionButton:
	var picker := OptionButton.new()
	picker.name = node_name
	picker.fit_to_longest_item = false
	picker.custom_minimum_size = Vector2(WIDTH, 40)
	_skin(picker, false)
	return picker


static func _stepper(node_name: String, label: String, value: String, down: Callable, up: Callable) -> HBoxContainer:
	var row := UI.hbox(6)
	row.name = "%sStepper" % node_name
	row.add_child(UI.expand_fill(_text(label, PAPER, 13)))
	var minus := _button("−", down, false)
	minus.name = "Minus"
	row.add_child(minus)
	var shown := _text(value, PAPER, 15)
	shown.name = "Value"
	shown.custom_minimum_size.x = 72.0
	shown.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	row.add_child(shown)
	var plus := _button("+", up, false)
	plus.name = "Plus"
	row.add_child(plus)
	return row


static func _row(label: String, value: String) -> HBoxContainer:
	var row := UI.hbox(8)
	row.add_child(UI.expand_fill(_text(label, MUTED, 12)))
	row.add_child(_text(value, PAPER, 12))
	return row


static func _item_name(recipe_key: String) -> String:
	return GameData.RECIPES[recipe_key]["name"]


static func _percent(value: float) -> String:
	var points := roundi(value * 100.0)
	return "%s%d%%" % ["−" if points < 0 else "+", absi(points)]


static func _text(text: String, colour: Color, font_size: int) -> Label:
	var label := UI.label(text)
	label.add_theme_color_override("font_color", colour)
	label.add_theme_font_size_override("font_size", font_size)
	return label


static func _heading(text: String, font_size: int) -> Label:
	var heading := UI.heading(text, font_size)
	var serif := SystemFont.new()
	serif.font_names = PackedStringArray(["Georgia", "Times New Roman", "Noto Serif", "DejaVu Serif", "serif"])
	heading.add_theme_font_override("font", serif)
	heading.add_theme_color_override("font_color", PAPER)
	return heading


static func _button(text: String, callback: Callable, primary: bool) -> Button:
	var button := UI.button(text, callback)
	button.custom_minimum_size = Vector2(maxf(button.custom_minimum_size.x, 40.0), 36.0)
	_skin(button, primary)
	return button


static func _skin(button: Button, primary: bool) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = SIGNAL if primary else CARD
	style.border_color = SIGNAL if primary else LINE
	style.set_border_width_all(1)
	style.set_corner_radius_all(6)
	style.set_content_margin_all(6)
	for state in ["normal", "hover", "pressed", "disabled"]:
		button.add_theme_stylebox_override(state, style)
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		button.add_theme_color_override(state, PAPER)
	button.add_theme_color_override("font_disabled_color", MUTED)
