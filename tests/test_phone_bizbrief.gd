extends "res://tests/test_base.gd"

const MorningAccountsSystem := preload("res://systems/morning_accounts.gd")
const NodeQuery := preload("res://tests/support/node_query.gd")
const Fixtures := preload("res://tests/support/fixtures.gd")

static func _button_with_text(root: Node, text: String) -> Button:
	for candidate in root.find_children("", "Button", true, false):
		if (candidate as Button).text == text:
			return candidate as Button
	return null


static func _label_with_text(root: Node, text: String) -> Label:
	for candidate in root.find_children("", "Label", true, false):
		if (candidate as Label).text == text:
			return candidate as Label
	return null


# Opens a Brief detail page (morning/money) from its row below Today.
static func _open_brief_page(root: Node, page: String) -> void:
	(root.find_child("BriefRowButton_%s" % page, true, false) as Button).pressed.emit()
	EventBus.flush_now()


static func _row_texts(root: Node, page: String) -> Array:
	return NodeQuery.label_texts(root.find_child("BriefRow_%s" % page, true, false))


static func _expand_routine(root: Node) -> void:
	_button_with_text(root.find_child("TodayRow_routine", true, false), GameData.DAILY_BRIEF["routineExpandLabel"]).pressed.emit()
	EventBus.flush_now()


# Manage tab, then one workstream page (sales/production/procurement).
static func _open_manage_page(root: Node, page: String) -> void:
	_button_with_text(root, "Manage").pressed.emit()
	EventBus.flush_now()
	(root.find_child("ManageRowButton_%s" % page, true, false) as Button).pressed.emit()
	EventBus.flush_now()


static func _open_sales_tab(root: Node, tab_id: String) -> void:
	(root.find_child("SalesTab_%s" % tab_id, true, false) as Button).pressed.emit()
	EventBus.flush_now()


# A phone on the Production page with James crafting; Archie on Sales when staffed.
static func _production_phone(staffed: bool) -> Control:
	GameState.reset()
	GameState.state["home"]["rooms"].append("lab")
	GameState.state["contacts"]["james"]["recruited"] = true
	GameState.state["flags"]["bizJamesProductionRole"] = true
	if staffed:
		GameState.state["contacts"]["archie"]["recruited"] = true
		Contacts.assign_to_room("archie", "ops")
		EventBus.flush_now()
	GameState.state["phoneNav"]["app"] = "bizbrief"
	var phone := PhoneScreen.new()
	phone._ready()
	_open_manage_page(phone, "production")
	return phone


# The live bar for a recipe, given a width so its pixel maths works unlaid-out.
static func _stock_bar(root: Node, recipe_key: String) -> StockBar:
	var bar := root.find_child("StockBar_%s" % recipe_key, true, false) as StockBar
	bar.size = Vector2(300.0, StockBar.BAR_HEIGHT)
	return bar


static func _drag_cutoff(bar: StockBar, value: int) -> void:
	bar._press(bar._value_x(bar.cutoff) + 2.0)
	bar._drag_to(bar._value_x(value) + 2.0)


static func _release(bar: StockBar) -> void:
	bar._release()


# Staff roster → one recruit's detail.
static func _open_staff_person(root: Node, contact_id: String) -> void:
	(root.find_child("StaffRowButton_%s" % contact_id, true, false) as Button).pressed.emit()
	EventBus.flush_now()


static func _today_rows(today: Node) -> Array:
	return today.find_children("TodayRow_*", "", true, false)


static func _assign_button(root: Node) -> Button:
	for candidate in root.find_children("", "Button", true, false):
		if (candidate as Button).text.begins_with("Assign "):
			return candidate as Button
	return null


# The bizbrief's own vein: no site link, and a real street for the location line.
static func _brief_vein() -> Dictionary:
	return Fixtures.player_vein_with({ "location": "Vallance Rd, by the bus stop", "siteId": null })


# Every label and button on the BizBrief page stays inside the Brief's type scale.
func _assert_type_scale(root: Node, where: String) -> void:
	var page := root.find_child("BizBriefPage", true, false)
	for label: Label in page.find_children("", "Label", true, false):
		assert_true(label.get_theme_font_size("font_size") <= BizBriefApp.TYPE_TITLE, "%s label: %s" % [where, label.text])
	for button: Button in page.find_children("", "Button", true, false):
		if button.text != "":
			assert_eq(button.get_theme_font_size("font_size"), BizBriefApp.TYPE_LABEL, "%s button: %s" % [where, button.text])


func run() -> void:
	calendar_start_weekday = 0  # fixtures count days from a Monday day 1
	run_case("bizbrief_chrome_keeps_device_and_live_header", func():
		GameState.reset()
		GameState.state["world"]["day"] = 24
		GameState.state["world"]["timeBlock"] = 1
		GameState.state["phoneNav"]["app"] = "bizbrief"
		var phone := PhoneScreen.new()
		phone._ready()
		assert_true(phone.find_child("DeviceFrame", true, false) != null)
		assert_true(phone.find_child("DeviceStatusBar", true, false) != null)
		assert_true(phone.find_child("BizBriefIcon", true, false) is TextureRect)
		assert_eq((phone.find_child("BizBriefDayBlock", true, false) as Label).text, "DAY 24 · AFTERNOON")
		assert_true(_label_with_text(phone, "BizBrief") != null)
		_button_with_text(phone, "‹ Phone").pressed.emit()
		EventBus.flush_now()
		assert_eq(GameState.state["phoneNav"]["app"], "home")
		phone.free()
	)

	run_case("bizbrief_tabs_keep_gates_selection_and_view_state", func():
		GameState.reset()
		GameState.state["phoneNav"]["app"] = "bizbrief"
		var phone := PhoneScreen.new()
		phone._ready()
		assert_true(_button_with_text(phone, "Staff") == null)
		assert_true(_button_with_text(phone, "Stats") == null)
		var brief := _button_with_text(phone, "Brief")
		assert_true(brief.disabled)
		assert_eq((brief.get_theme_stylebox("disabled") as StyleBoxFlat).border_width_bottom, 3)
		_button_with_text(phone, "Manage").pressed.emit()
		EventBus.flush_now()
		assert_true(_button_with_text(phone, "Manage").disabled)
		assert_true(phone.find_child("ManageRow_sales", true, false) != null)
		GameState.state["flags"]["bizStaffTabOpen"] = true
		Business.activate()
		EventBus.flush_now()
		phone._refresh()
		assert_true(_button_with_text(phone, "Manage").disabled)
		assert_true(_button_with_text(phone, "Staff") != null)
		assert_true(_button_with_text(phone, "Stats") != null)
		_button_with_text(phone, "Staff").pressed.emit()
		EventBus.flush_now()
		assert_true(_button_with_text(phone, "Staff").disabled)
		assert_true(NodeQuery.label_texts(phone).has("Staff"))
		_button_with_text(phone, "Stats").pressed.emit()
		EventBus.flush_now()
		assert_true(_button_with_text(phone, "Stats").disabled)
		assert_true(NodeQuery.label_texts(phone).has("Expenses by kind"))
		GameState.state["business"]["potActive"] = false
		GameState.state["flags"]["bizStaffTabOpen"] = false
		phone._refresh()
		assert_true(_button_with_text(phone, "Brief").disabled, "closed selected tab falls back to Brief")
		assert_true(_button_with_text(phone, "Staff") == null)
		assert_true(_button_with_text(phone, "Stats") == null)
		phone.free()
	)

	run_case("bizbrief_tile_opens_the_standalone_app", func():
		GameState.reset()
		var phone := PhoneScreen.new()
		phone._ready()
		var tile: AppTile = null
		for candidate in phone.find_children("", "AppTile", true, false):
			if (candidate as AppTile)._app_id == "bizbrief":
				tile = candidate
		assert_true(tile != null)
		var event := InputEventScreenTouch.new()
		event.pressed = true
		tile._on_gui_input(event)
		assert_eq(GameState.state["phoneNav"]["app"], "bizbrief")
		phone.free()
	)

	run_case("brief_renders_today_first_then_a_yesterday_summary_opening_the_morning_report", func():
		GameState.reset()
		GameState.state["morningAccounts"]["latest"] = {
			"day": 3, "openingBalance": 200, "closingBalance": 145,
			"income": 20, "expenses": 75, "oreMovement": { "time": -2 },
			"production": { "ore": {}, "items": { "timePearl": 1 } },
			"sales": {}, "losses": { "ore": { "time": 2 }, "veins": 0 },
			"exceptions": [],
		}
		Messages.append("archie", "them", "Call me.")
		EventBus.flush_now()
		GameState.state["phoneNav"]["app"] = "bizbrief"
		var phone := PhoneScreen.new()
		phone._ready()
		var page: Node = phone.find_child("BizBriefPage", true, false)
		assert_eq(page.get_child(0).name, &"BizBriefToday", "the Today card leads the Brief")
		var texts := NodeQuery.label_texts(phone)
		assert_true(texts.has("Today"))
		assert_true(not NodeQuery.button_texts(phone).any(func(t: String): return t.find("unread") != -1), "unread messages are not Today rows")
		assert_true(texts.has("Yesterday"))
		for expected in ["Morning report", "Reynard's £145 · −£55 overnight", "Operations"]:
			assert_true(_row_texts(phone, "morning").has(expected), "Yesterday row missing %s" % expected)
		assert_true(phone.find_children("BizBriefSection_*", "", true, false).is_empty(), "no expandable account sections")
		for detail in ["Opening £200 · Closing £145", "Income +£20 · Expenses −£75"]:
			assert_true(not texts.has(detail), "Brief does not repeat %s" % detail)
		_open_brief_page(phone, "morning")
		texts = NodeQuery.label_texts(phone)
		assert_true(phone.find_child("BizBriefToday", true, false) == null, "the report replaces Today")
		for expected in ["/ Morning report", "Reynard's", "£145", "Operations", "Opening £200 · Closing £145", "Income +£20 · Expenses −£75"]:
			assert_true(texts.has(expected), "missing %s" % expected)
		assert_eq(texts.count("Opening £200 · Closing £145"), 1, "each figure once")
		assert_true(not _button_with_text(phone, "Brief").disabled, "Brief tab returns from the page")
		(phone.find_child("BriefBack", true, false) as Button).pressed.emit()
		EventBus.flush_now()
		assert_true(phone.find_child("BizBriefToday", true, false) != null, "back returns to Today")
		phone.free()
	)

	run_case("today_surfaces_a_live_development_eligible_vein_and_its_action_opens_the_vein", func():
		GameState.reset()
		Fixtures.seed_vein("eligible", 95)
		GameState.state["phoneNav"]["app"] = "bizbrief"
		var phone := PhoneScreen.new()
		phone._ready()
		assert_true(phone.find_child("TodayRow_development_eligible", true, false) == null, "routine rows start behind the summary")
		_expand_routine(phone)
		var texts := NodeQuery.label_texts(phone)
		assert_true(texts.any(func(t: String): return t.find("ready to develop") != -1), "development-eligible vein is a Today row")
		assert_true(texts.any(func(t: String): return t.find("higher raid risk") != -1), "with its raid risk")
		var row: Node = phone.find_child("TodayRow_development_eligible", true, false)
		assert_true(row != null, "row keyed by vein")
		_button_with_text(row, "Tend vein").pressed.emit()
		EventBus.flush_now()
		assert_eq(GameState.state["currentScreen"], "map")
		assert_eq(GameState.state["mapNav"]["selectedSiteId"], "site_eligible")
		assert_eq(GameState.state["morningAccounts"]["briefTicks"], ["development:eligible"], "the tap records the tick")
		phone.free()
	)

	run_case("today_opportunity_actions_open_the_offer_trade_sheet_and_favour_thread", func():
		GameState.reset()
		for id in GameState.state["objectives"]:
			GameState.state["objectives"][id]["active"] = false
		var offer: Dictionary = Offers.create_offer({ "id": "t_today_offer", "source": "scripted", "contractType": "oneOff", "request": { "kind": "ore", "type": "life", "qty": 10 } })["offer"]
		offer["expiresDay"] = int(GameState.state["world"]["day"]) + 1
		GameState.state["flags"]["canSellConsumables"] = true
		GameState.state["barometer"]["social"] = "festival"
		Crafting.inventory_add("blast", 1, 2)
		EventBus.flush_now()
		var faction_id: String = GameData.FACTIONS.keys()[0]
		var contact_id := KeyMembers.speaker_for(faction_id)
		EventBus.flush_now()
		Messages.queue_pending(contact_id, Diplomacy.FAVOUR_KIND, "A favour.", { "factionId": faction_id, "favourId": "f1", "expiresDay": 99 })
		EventBus.flush_now()
		GameState.state["phoneNav"]["app"] = "bizbrief"
		var phone := PhoneScreen.new()
		phone._ready()
		var offer_node := "OfferCard_%s" % String(offer["id"]).validate_node_name()
		assert_true(phone.find_child(offer_node, true, false) == null, "Brief tab: no offer cards yet")
		_button_with_text(phone.find_child("TodayRow_offer_%s" % String(offer["id"]).validate_node_name(), true, false), "View offer").pressed.emit()
		EventBus.flush_now()
		assert_true(phone.find_child(offer_node, true, false) != null, "View offer opens Sales on the offer card")
		assert_true(phone.find_child("ManageSubnav", true, false) != null, "on the Sales page")
		_button_with_text(phone, "‹ Manage").pressed.emit()
		EventBus.flush_now()
		assert_true(phone.find_child("ManageRow_sales", true, false) != null, "back returns to the Manage index")
		assert_true(_button_with_text(phone, "Manage").disabled)
		phone.free()

		GameState.state["phoneNav"]["app"] = "bizbrief"
		phone = PhoneScreen.new()
		phone._ready()
		_button_with_text(phone.find_child("TodayRow_demand_blast", true, false), "Sell").pressed.emit()
		EventBus.flush_now()
		assert_eq(GameState.state["modal"]["type"], "sell_menu", "Sell opens the Trade sheet")
		GameState.state["modal"] = null
		var favour_row: Node = phone.find_child("TodayRow_favour_%s" % String(GameState.state["pendingMessages"][0]["id"]).validate_node_name(), true, false)
		_button_with_text(favour_row, "Read message").pressed.emit()
		EventBus.flush_now()
		assert_eq([GameState.state["phoneNav"]["app"], GameState.state["phoneNav"]["selectedContactId"]], ["messages", contact_id], "favour opens the key member's thread")
		phone.free()
	)

	run_case("before_first_account_and_pot_both_pages_show_empty_states", func():
		GameState.reset()
		GameState.state["phoneNav"]["app"] = "bizbrief"
		var phone := PhoneScreen.new()
		phone._ready()
		assert_true(_row_texts(phone, "morning").has(BizBriefApp.MORNING_REPORT_EMPTY_TEXT))
		assert_true(_row_texts(phone, "money").has(BizBriefApp.POT_CLOSED_TEXT))
		_open_brief_page(phone, "morning")
		var texts := NodeQuery.label_texts(phone)
		assert_true(texts.has(BizBriefApp.MORNING_REPORT_EMPTY_TEXT))
		assert_true(not texts.any(func(t: String): return t.begins_with("Opening £")), "no sample account")
		_button_with_text(phone, "Brief").pressed.emit()
		EventBus.flush_now()
		_open_brief_page(phone, "money")
		texts = NodeQuery.label_texts(phone)
		assert_true(texts.has("/ Business money"))
		assert_true(texts.has(BizBriefApp.POT_CLOSED_TEXT))
		assert_true(_button_with_text(phone, "Donate") == null, "no transfers before the pot opens")
		phone.free()
	)

	run_case("business_money_shows_pot_and_float_apart_and_moves_funds", func():
		GameState.reset()
		GameState.state["player"]["cash"] = 300
		Business.activate()
		EventBus.flush_now()
		GameState.state["business"]["pot"] = 120
		GameState.state["phoneNav"]["app"] = "bizbrief"
		var phone := PhoneScreen.new()
		phone._ready()
		assert_true(_row_texts(phone, "money").has("Pot £120 · float £0"))
		_open_brief_page(phone, "money")
		var pot: Node = phone.find_child("BizBriefPot", true, false)
		var float_card: Node = phone.find_child("BizBriefFloat", true, false)
		assert_true(NodeQuery.label_texts(pot).has("£120"))
		assert_true(NodeQuery.label_texts(pot).any(func(t: String): return t.begins_with("Contract payments land here.")), "pot role")
		assert_true(NodeQuery.label_texts(float_card).has("£0"))
		assert_true(NodeQuery.label_texts(float_card).has("The float pays bills the pot can't. Payday never splits it."), "float role")
		assert_true(NodeQuery.label_texts(float_card).has("Cash in hand £300"))
		assert_true(_button_with_text(phone, "Withdraw").disabled, "empty float: nothing to withdraw")
		_button_with_text(phone, "Donate").pressed.emit()
		EventBus.flush_now()
		assert_eq(GameState.state["business"]["float"], 1)
		assert_eq(GameState.state["player"]["cash"], 299)
		assert_eq(GameState.state["business"]["pot"], 120, "the pot is untouched")
		EventBus.flush_now()
		assert_true(NodeQuery.label_texts(phone.find_child("BizBriefFloat", true, false)).has("£1"), "page stays open on refresh")
		_button_with_text(phone, "Withdraw").pressed.emit()
		EventBus.flush_now()
		assert_eq(GameState.state["business"]["float"], 0)
		assert_eq(GameState.state["player"]["cash"], 300)
		phone.free()
	)

	run_case("short_pay_checklist_totals_and_confirmation", func():
		GameState.reset()
		Fixtures.seed_vein("shortpay", 50)
		seat_guards("shortpay", 1)
		Muscle.guards()[0]["traits"] = []
		GameState.state["world"]["day"] = Calendar.monday_on_or_after(8)
		GameState.state["player"]["cash"] = 0
		GuardUpkeep.pay_monday_bill()
		var gid: String = Muscle.guards()[0]["id"]
		EventBus.flush_now()
		PhoneNav.open_short_pay()
		EventBus.flush_now()
		var phone := PhoneScreen.new()
		phone._ready()
		assert_true(phone.find_child("BizBriefShortPay", true, false) != null)
		assert_true(NodeQuery.label_texts(phone).has("Short Pay"))
		assert_true(phone.find_child("KeepGuard_%s" % gid, true, false) != null, "a checklist row per guard")
		assert_true(NodeQuery.label_texts(phone).has("Keeping £500 of £0 you can pay"))
		assert_true(_button_with_text(phone, "Confirm").disabled)
		_button_with_text(phone, "‹ BizBrief").pressed.emit()
		EventBus.flush_now()
		assert_eq(GameState.state["phoneNav"]["bizbriefView"], null)
		PhoneNav.open_short_pay()
		EventBus.flush_now()
		(phone.find_child("KeepGuard_%s" % gid, true, false) as Button).pressed.emit()
		EventBus.flush_now()
		assert_true(NodeQuery.label_texts(phone).has("Keeping £0 of £0 you can pay"))
		_button_with_text(phone, "Confirm").pressed.emit()
		EventBus.flush_now()
		assert_eq(GuardUpkeep.pending_shortfall(), null)
		assert_eq(Muscle.former().size(), 1, "the unticked guard walked")
		assert_eq(GameState.state["phoneNav"]["bizbriefView"], null)
		phone.free()
	)

	run_case("today_never_lists_a_vein_already_at_its_level_cap", func():
		GameState.reset()
		var capped := Fixtures.seed_vein("capped", 95)
		capped["level"] = 3  # fair cap 3: already maxed
		GameState.state["phoneNav"]["app"] = "bizbrief"
		var phone := PhoneScreen.new()
		phone._ready()
		assert_true(phone.find_child("TodayRow_routine", true, false) == null, "no routine summary without routine rows")
		var texts := NodeQuery.label_texts(phone)
		assert_true(not texts.any(func(t: String): return t.find("ready to develop") != -1), "a capped vein is never shown as development-eligible")
		phone.free()
	)

	run_case("brief_renders_arrears_exceptions_and_countdown", func():
		GameState.reset()
		GameState.state["morningAccounts"]["latest"] = {
			"day": 5, "openingBalance": 0, "closingBalance": 0,
			"income": 0, "expenses": 0, "oreMovement": {},
			"production": { "ore": {}, "items": {} },
			"sales": {}, "losses": { "ore": {}, "veins": 0 },
			"exceptions": [
				{ "kind": "arrearsInterest", "amount": 20 },
				{ "kind": "arrearsShortfall", "amount": 80, "arrears": 500 },
				{ "kind": "forcedDowngrade", "fromTier": "flat", "toTier": "bedsit", "roomsLost": 0, "arrearsCleared": false, "arrears": 500 },
				{ "kind": "arrearsCountdown", "arrears": 500, "tier": "bedsit", "interestInDays": 6 },
			],
		}
		GameState.state["phoneNav"]["app"] = "bizbrief"
		var phone := PhoneScreen.new()
		phone._ready()
		assert_true(_row_texts(phone, "morning").has("Operations · 4 exceptions"), "Yesterday counts the exceptions")
		_open_brief_page(phone, "morning")
		var texts := NodeQuery.label_texts(phone)
		for expected in [
			"Exception: £20 interest on the arrears.",
			"Exception: £80 short on the bills. Owed £500.",
			"Exception: lost the Flat for unpaid bills. Renting the Bedsit now. Still owed £500.",
			"Interest starts in 6 days.",
		]:
			assert_true(texts.has(expected), "missing %s" % expected)
		phone.free()
	)

	run_case("brief_renders_the_payday_statement_and_the_wage_prompt", func():
		GameState.reset()
		GameState.state["world"]["day"] = 2
		Business.activate()
		EventBus.flush_now()
		for i in 6:
			TimeSystem.do_rest()
			EventBus.flush_now()
		GameState.state["morningAccounts"]["latest"]["payday"] = {
			"payday": "payday-1", "day": 7, "receipts": 750,
			"expenses": [{ "kind": "wage", "contactId": "owen", "amount": 250 }, { "kind": "calc", "source": "The Firm", "amount": 30 }],
			"shares": { "player": 158, "archie": 156, "james": 156 },
		}
		GameState.state["player"]["cash"] = 1000
		GameState.state["phoneNav"]["app"] = "bizbrief"
		var phone := PhoneScreen.new()
		phone._ready()
		var texts := NodeQuery.label_texts(phone)
		assert_true(texts.has("Owen is owed £214 and has stopped working. Top up the float by £214?"), "the wage decision stays on the Brief")
		assert_true(not texts.has("Receipts £750"), "payday lives in the Morning report")
		assert_true(String(_row_texts(phone, "morning")[2]).begins_with("Payday · Operations"))
		_open_brief_page(phone, "morning")
		texts = NodeQuery.label_texts(phone)
		for expected in [
			"Payday", "Receipts £750", "Wages, Owen −£250", "Calc, The Firm −£30",
			"Shares: You £158 · Archie £156 · James £156",
			"Exception: the pot couldn't cover Owen's wages. Owed £214.",
		]:
			assert_true(texts.has(expected), "missing %s" % expected)
		_button_with_text(phone, "‹ Brief").pressed.emit()
		EventBus.flush_now()
		_button_with_text(phone, "Yes").pressed.emit()
		EventBus.flush_now()
		assert_eq(Business.owed("owen"), 0, "Yes tops up the float and pays from it")
		assert_eq(GameState.state["player"]["cash"], 786)
		assert_eq(GameState.state["business"]["float"], 0)
		phone.free()
	)

	run_case("brief_no_leaves_owen_unpaid_and_drops_the_prompt", func():
		GameState.reset()
		GameState.state["world"]["day"] = 2
		Business.activate()
		EventBus.flush_now()
		for i in 6:
			TimeSystem.do_rest()
			EventBus.flush_now()
		GameState.state["phoneNav"]["app"] = "bizbrief"
		var phone := PhoneScreen.new()
		phone._ready()
		_button_with_text(phone, "No").pressed.emit()
		EventBus.flush_now()
		assert_true(Business.is_unpaid("owen"))
		assert_eq(Business.pending_wage_prompts(), [])
		phone.free()
	)

	run_case("quiet_lead_sections_show_empty_states", func():
		GameState.reset()
		for id in GameState.state["objectives"]:
			GameState.state["objectives"][id]["active"] = false
		MorningAccountsSystem.finish_rollover(MorningAccountsSystem.begin_rollover())
		EventBus.flush_now()
		GameState.state["phoneNav"]["app"] = "bizbrief"
		var phone := PhoneScreen.new()
		phone._ready()
		assert_true(NodeQuery.label_texts(phone).has(DailyBrief.empty_text()))
		assert_true(_row_texts(phone, "morning").has("No payday or operations."))
		_open_brief_page(phone, "morning")
		var texts := NodeQuery.label_texts(phone)
		assert_true(texts.has("Reynard's"))
		assert_true(texts.has("No overnight operations to report."))
		phone.free()
	)

	run_case("today_contract_route_lands_on_the_contract_with_details_open", func():
		GameState.reset()
		for id in GameState.state["objectives"]:
			GameState.state["objectives"][id]["active"] = false
		var created: Dictionary = Offers.create_offer({ "id": "t_today_contract", "source": "random", "contractType": "oneOff", "request": { "kind": "ore", "type": "physics", "qty": 5 } })
		EventBus.flush_now()
		var contract: Dictionary = Offers.accept_offer(created["offer"]["id"])["contract"]
		GameState.state["phoneNav"]["app"] = "bizbrief"
		var phone := PhoneScreen.new()
		phone._ready()
		var row: Node = phone.find_child("TodayRow_%s" % ("contract:%s" % contract["id"]).validate_node_name(), true, false)
		_button_with_text(row, "Check order").pressed.emit()
		EventBus.flush_now()
		var card: Node = phone.find_child("ContractCard_%s" % String(contract["id"]).validate_node_name(), true, false)
		assert_true(card != null, "Check order opens Sales on the contract card")
		assert_true(_button_with_text(card, "Details ▾") != null, "with its details open")
		assert_true(_button_with_text(card, "Cancel contract") != null)
		phone.free()
	)

	run_case("manage_index_shows_one_status_per_workstream", func():
		GameState.reset()
		GameState.state["phoneNav"]["app"] = "bizbrief"
		var phone := PhoneScreen.new()
		phone._ready()
		assert_true(phone.find_child("BizBriefHeader", true, false).get_combined_minimum_size().y <= 56, "compact one-row header")
		var manage := _button_with_text(phone, "Manage")
		assert_true(manage != null, "BizBrief exposes Manage beside Brief")
		manage.pressed.emit()
		EventBus.flush_now()
		var texts := NodeQuery.label_texts(phone)
		for expected in ["Sales", "No offers or orders yet.", "Production", "Needs the Improved Lab.", "Procurement", "Needs the Vein Cultivation Station."]:
			assert_true(texts.has(expected), "missing %s" % expected)
		assert_true(phone.find_children("OfferCard_*", "", true, false).is_empty(), "index carries no offer cards")
		assert_true(not texts.has("Yesterday"), "Manage does not duplicate the Brief tab")
		(phone.find_child("ManageRowButton_sales", true, false) as Button).pressed.emit()
		EventBus.flush_now()
		texts = NodeQuery.label_texts(phone)
		assert_eq(texts.count("No offers or orders yet."), 1, "one empty Sales state")
		for repeated in ["No pending offers.", "No accepted contracts.", "Offered · 0", "Accepted · 0"]:
			assert_true(not texts.has(repeated), "no repeated empty line %s" % repeated)
		assert_true(not _button_with_text(phone, "Manage").disabled, "Manage tab returns to the index from a page")
		_button_with_text(phone, "Manage").pressed.emit()
		EventBus.flush_now()
		assert_true(phone.find_child("ManageRow_production", true, false) != null)
		Offers.create_scripted_offer("scripted_life_order")
		EventBus.flush_now()
		phone._refresh()
		assert_true(NodeQuery.label_texts(phone).has("1 offer waiting"), "Sales status follows live offers")
		var brief := _button_with_text(phone, "Brief")
		assert_true(brief != null, "Manage keeps the Brief tab available")
		brief.pressed.emit()
		EventBus.flush_now()
		assert_true(NodeQuery.label_texts(phone).has("Yesterday"), "Brief keeps its Yesterday summary")
		phone.free()
	)

	# 30-production-contract-coverage-toggle
	run_case("manage_sales_offer_actions_use_live_terms_and_pipeline_counts", func():
		GameState.reset()
		var offer: Dictionary = Offers.create_scripted_offer("scripted_life_order")["offer"]
		var payment: int = offer["quote"]["payment"]
		GameState.state["phoneNav"]["app"] = "bizbrief"
		var phone := PhoneScreen.new()
		phone._ready()
		_open_manage_page(phone, "sales")
		var texts := NodeQuery.label_texts(phone)
		assert_true(texts.has("1 offer waiting. %s" % BizBriefApp.SALES_STATUS_TEXT[false]))
		assert_true(_button_with_text(phone, "Accept") == null, "no offer actions on My contracts")
		assert_true(_button_with_text(phone, "Decline") == null)
		_open_sales_tab(phone, "exchange")
		texts = NodeQuery.label_texts(phone)
		assert_true(texts.has(BizBriefApp.EXCHANGE_OFFERS_HEADING))
		assert_true(texts.has("expires %s · £%d per delivery" % [Calendar.format_day(int(offer["expiresDay"])), payment]))
		_button_with_text(phone, "Accept").pressed.emit()
		EventBus.flush_now()
		assert_eq(Contracts.active_contracts().size(), 1)
		assert_true(NodeQuery.label_texts(phone).has(BizBriefApp.EXCHANGE_EMPTY_TEXT), "Exchange stays selected across the re-render")
		_open_sales_tab(phone, "mine")
		assert_true(NodeQuery.label_texts(phone).has("1 active. %s" % BizBriefApp.SALES_STATUS_TEXT[false]))
		assert_true(NodeQuery.label_texts(phone).has(BizBriefApp.SALES_ACTIVE_HEADING))
		assert_true(_button_with_text(phone, "Details →") != null)
		_button_with_text(phone, "Details →").pressed.emit()
		EventBus.flush_now()
		assert_true(NodeQuery.label_texts(phone).has("£%d per delivery" % payment))
		_button_with_text(phone, "Buy missing calc: off").pressed.emit()
		EventBus.flush_now()
		assert_true(bool(Contracts.active_contracts()[0].get("buyCalc", false)))
		phone.free()
	)

	run_case("sales_filters_narrow_both_sub_tabs_and_stay_out_of_state", func():
		GameState.reset()
		GameState.state["contacts"][KeyMembers.members("collective")[0]["contactId"]]["unlocked"] = true
		var first: Dictionary = Offers.accept_offer(Offers.create_scripted_offer("scripted_life_order")["offer"]["id"])["contract"]
		var hidden: Dictionary = Offers.accept_offer(Offers.create_scripted_offer("scripted_life_order")["offer"]["id"])["contract"]
		var last: Dictionary = Offers.accept_offer(Offers.create_scripted_offer("scripted_life_order")["offer"]["id"])["contract"]
		hidden["counterparty"] = "firm"
		var offer: Dictionary = Offers.create_scripted_offer("scripted_life_order")["offer"]
		GameState.state["phoneNav"]["app"] = "bizbrief"
		var phone := PhoneScreen.new()
		phone._ready()
		_open_manage_page(phone, "sales")
		var factions := phone.find_child("SalesFactionFilter", true, false) as OptionButton
		assert_eq(factions.item_count, 2, "All plus the one met faction")
		assert_eq((phone.find_child("SalesOreFilter", true, false) as OptionButton).item_count, GameData.CANONICAL_ORE_TYPES.size() + 1)
		var before := JSON.stringify(GameState.state)
		factions.item_selected.emit(1)
		EventBus.flush_now()
		assert_eq(JSON.stringify(GameState.state), before, "view state only")
		var cards: Array = phone.find_children("", "ContractCard", true, false)
		assert_eq(cards.size(), 2)
		(cards[1].find_child("MoveUp", true, false) as Button).pressed.emit()
		EventBus.flush_now()
		assert_eq(Contracts.active_contracts()[0]["id"], last["id"], "arrow steps over the hidden contract")
		assert_eq(Contracts.active_contracts()[1]["id"], first["id"])
		_open_sales_tab(phone, "exchange")
		assert_eq((phone.find_child("SalesFactionFilter", true, false) as OptionButton).selected, 1, "kept across sub-tabs")
		(phone.find_child("SalesOreFilter", true, false) as OptionButton).item_selected.emit(GameData.CANONICAL_ORE_TYPES.find("physics") + 1)
		EventBus.flush_now()
		assert_true(phone.find_child("OfferCard_%s" % String(offer["id"]).validate_node_name(), true, false) == null)
		assert_true(NodeQuery.label_texts(phone).has(BizBriefApp.SALES_NO_MATCH_TEXT))
		(phone.find_child("SalesOreFilter", true, false) as OptionButton).item_selected.emit(0)
		EventBus.flush_now()
		(phone.find_child("SalesFactionFilter", true, false) as OptionButton).item_selected.emit(0)
		EventBus.flush_now()
		assert_true(phone.find_child("OfferCard_%s" % String(offer["id"]).validate_node_name(), true, false) != null)
		phone.free()
	)

	run_case("exchange_who_wants_what_cards", func():
		GameState.reset()
		GameState.state["contacts"][KeyMembers.members("collective")[0]["contactId"]]["unlocked"] = true
		GameState.state["factionStances"]["player"]["collective"]["stance"] = "neutral"
		GameState.state["contacts"][KeyMembers.members("firm")[0]["contactId"]]["unlocked"] = true
		GameState.state["factionStances"]["player"]["firm"]["stance"] = FactionAI.HOSTILE
		GameState.state["phoneNav"]["app"] = "bizbrief"
		var phone := PhoneScreen.new()
		phone._ready()
		_open_manage_page(phone, "sales")
		_open_sales_tab(phone, "exchange")
		var open_card: Node = phone.find_child("WantsCard_collective", true, false)
		var want: Dictionary = Exchange.wanted_goods("collective")[0]
		assert_true(NodeQuery.label_texts(open_card).has(BizBriefApp.EXCHANGE_WANTED_TEXT % int(want["qty"])))
		var hostile_texts: Array = NodeQuery.label_texts(phone.find_child("WantsCard_firm", true, false))
		assert_true(hostile_texts.has(BizBriefApp.EXCHANGE_HOSTILE_TEXT))
		assert_eq(hostile_texts.size(), 3, "name, tag, refusal: no goods")
		phone.free()
	)

	run_case("manage_sales_poach_decline_priority_history_and_cancel", func():
		GameState.reset()
		var declined: Dictionary = Offers.create_scripted_offer("scripted_life_order")["offer"]
		GameState.state["phoneNav"]["app"] = "bizbrief"
		var phone := PhoneScreen.new()
		phone._ready()
		_open_manage_page(phone, "sales")
		_open_sales_tab(phone, "exchange")
		_button_with_text(phone, "Decline").pressed.emit()
		EventBus.flush_now()
		assert_true(Offers.pending_offers().is_empty())
		var first: Dictionary = Offers.accept_offer(Offers.create_scripted_offer("scripted_life_order")["offer"]["id"])["contract"]
		EventBus.flush_now()
		var second: Dictionary = Offers.accept_offer(Offers.create_scripted_offer("scripted_life_order")["offer"]["id"])["contract"]
		EventBus.flush_now()
		_open_sales_tab(phone, "mine")
		var cards: Array = phone.find_children("", "ContractCard", true, false)
		assert_eq(cards.size(), 2)
		assert_true((cards[0].find_child("MoveUp", true, false) as Button).disabled, "first cannot move up")
		assert_true((cards[1].find_child("MoveDown", true, false) as Button).disabled, "last cannot move down")
		assert_true(not (cards[0].find_child("MoveDown", true, false) as Button).disabled)
		assert_true(not (cards[1].find_child("MoveUp", true, false) as Button).disabled)
		for card in cards:
			var buyer := card.find_child("ContractBuyer", true, false) as Label
			assert_eq(buyer.text, GameData.FACTIONS["collective"]["name"], "buyer named while collapsed")
			assert_eq(card.mouse_filter, Control.MOUSE_FILTER_PASS, "a swipe over a card scrolls")
			assert_eq(card.mouse_default_cursor_shape, Control.CURSOR_ARROW)
		(cards[1].find_child("MoveUp", true, false) as Button).pressed.emit()
		EventBus.flush_now()
		assert_eq(Contracts.active_contracts()[0]["id"], second["id"])
		cards = phone.find_children("", "ContractCard", true, false)
		(cards[0].find_child("MoveDown", true, false) as Button).pressed.emit()
		EventBus.flush_now()
		assert_eq(Contracts.active_contracts()[0]["id"], first["id"])
		_button_with_text(phone, "Details →").pressed.emit()
		EventBus.flush_now()
		_button_with_text(phone, "Cancel contract").pressed.emit()
		EventBus.flush_now()
		var layer := ModalLayer.new()
		layer._ready()
		assert_true((layer._card.get_theme_stylebox("panel") as StyleBoxFlat).bg_color.is_equal_approx(Color("#172431")))
		_button_with_text(layer, "Keep").pressed.emit()
		EventBus.flush_now()
		assert_eq(Contracts.active_contracts().size(), 2)
		_button_with_text(phone, "Cancel contract").pressed.emit()
		EventBus.flush_now()
		_button_with_text(layer, "Confirm").pressed.emit()
		EventBus.flush_now()
		assert_eq(Contracts.active_contracts().size(), 1)
		_button_with_text(phone, "History →").pressed.emit()
		EventBus.flush_now()
		assert_true(NodeQuery.label_texts(phone).any(func(t: String): return t.contains("cancelled")))
		layer.free()
		phone.free()
	)

	run_case("manage_sales_poached_renewal_matches_the_rival_quote", func():
		GameState.reset()
		var offer: Dictionary = Offers.create_scripted_offer("scripted_life_order")["offer"]
		offer["source"] = "renewal"
		offer["poach"] = { "factionId": "firm", "payment": 12 }
		GameState.state["phoneNav"]["app"] = "bizbrief"
		var phone := PhoneScreen.new()
		phone._ready()
		_open_manage_page(phone, "sales")
		_open_sales_tab(phone, "exchange")
		assert_true(NodeQuery.label_texts(phone).has("Renewal. Same order, today's price."))
		assert_true(_button_with_text(phone, "Accept") == null)
		_button_with_text(phone, "Match £12").pressed.emit()
		EventBus.flush_now()
		assert_eq(Contracts.active_contracts()[0]["signedQuote"]["payment"], 12)
		phone.free()
	)

	run_case("production_shows_a_room_gate_message_when_lab_not_installed", func():
		GameState.reset()
		GameState.state["phoneNav"]["app"] = "bizbrief"
		var phone := PhoneScreen.new()
		phone._ready()
		_open_manage_page(phone, "production")

		assert_true(NodeQuery.label_texts(phone).has("Requires the Improved Lab."))
		phone.free()
	)

	run_case("production_with_no_crafters_lists_nothing", func():
		GameState.reset()
		GameState.state["home"]["rooms"].append("lab")
		GameState.state["phoneNav"]["app"] = "bizbrief"
		var phone := PhoneScreen.new()
		phone._ready()
		_open_manage_page(phone, "production")

		assert_true(NodeQuery.label_texts(phone).has("Nothing your crafters can make yet."))
		assert_eq(phone.find_children("StockBar_*", "Control", true, false).size(), 0)
		phone.free()
	)

	run_case("production_lists_james_speciality_recipes_and_adjusts_target_and_toggle", func():
		GameState.reset()
		ProductionSettings.set_master_field("coverContracts", false)
		GameState.state["home"]["rooms"].append("lab")
		GameState.state["contacts"]["james"]["recruited"] = true
		GameState.state["flags"]["bizJamesProductionRole"] = true
		var created: Dictionary = Offers.create_offer({ "id": "manage_need", "source": "random", "contractType": "oneOff", "request": { "kind": "consumable", "type": "timePearl", "qty": 3 } })
		EventBus.flush_now()
		Offers.accept_offer(created["offer"]["id"])
		EventBus.flush_now()
		GameState.state["phoneNav"]["app"] = "bizbrief"
		var phone := PhoneScreen.new()
		phone._ready()
		_open_manage_page(phone, "production")

		var texts := NodeQuery.label_texts(phone)
		for name in ["Time Pearl", "Enhancement Powder", "Rewind", "Healing Salve", "Healing Burst"]:
			assert_true(texts.has(name), "%s within time+life is listed" % name)
		assert_true(not texts.has("Blast"), "physics recipe stays off James's list")
		assert_true(not texts.has("Wormhole"), "time+physics recipe stays off James's list")
		var texts_now := NodeQuery.label_texts(phone)
		for old_text in ["Sell above: 50 · contract need: 3 · contracts not covered", "Make to: 0"]:
			assert_true(not texts_now.has(old_text), "old wording gone: %s" % old_text)
		for text in texts_now:
			assert_true(not text.contains("crafting to") and not text.begins_with("Production:"), "no legacy wording: %s" % text)
		var bar := _stock_bar(phone, "timePearl")
		var hold_chip := phone.find_child("ContractsHold_timePearl", true, false) as Label
		assert_true(hold_chip != null and not hold_chip.visible, "floor 3 under cutoff 50: no Contracts hold chip")

		assert_eq(phone.find_children("StockBar_*", "Control", true, false).size(), Rooms.producible_recipes("james").size(), "one bar per listed recipe")
		assert_eq([bar.make_to, bar.cutoff, bar.max_value], [0, GameData.PRODUCTION_TARGET_MAX, GameData.PRODUCTION_TARGET_MAX], "Make-to tick at 0, cutoff at the data cap")
		assert_true(not bar.make_to_editable, "recipe card Make-to tick is read-only")
		assert_true(bar.cutoff_locked, "no one on Sales: cutoff locked")
		(phone.find_child("ProductionMore_timePearl", true, false) as Button).pressed.emit()
		EventBus.flush_now()
		assert_eq(Rooms.lab_target("timePearl"), 1, "Production control raises the craft target")
		Rooms.set_lab_threshold("timePearl", 5)
		EventBus.flush_now()

		var cover := phone.find_child("CoverSwitch_timePearl", true, false) as Button
		assert_true(cover != null)
		cover.pressed.emit()
		EventBus.flush_now()
		assert_true(Rooms.lab_covers_contracts("timePearl"))
		assert_true(NodeQuery.label_texts(phone).has("Make to 5"), "card header shows Make to")
		phone.free()
	)

	run_case("master_bar_edits_master_and_only_following_recipes_move", func():
		var phone := _production_phone(true)
		ProductionSettings.set_field("rewind", "sellAbove", 2)
		EventBus.flush_now()
		var bar := phone.find_child("MasterBar", true, false) as StockBar
		bar.size = Vector2(300.0, StockBar.BAR_HEIGHT)
		assert_true(bar.make_to_editable and bar.stock < 0, "two draggable markers, no stock fill")
		bar._press(bar._value_x(bar.make_to) - 2.0)
		bar._drag_to(bar._value_x(7) - 2.0)
		assert_eq(ProductionSettings.master()["production"], 0, "nothing commits mid-drag")
		assert_eq((phone.find_child("MasterLegendMake", true, false) as Label).text, "Make to 7", "legend follows the drag")
		bar._release()
		EventBus.flush_now()
		assert_eq(ProductionSettings.master()["production"], 7)
		assert_eq(Rooms.lab_target("timePearl"), 7, "following recipe moves")
		assert_eq(Rooms.lab_target("rewind"), 0, "overridden recipe untouched")

		bar = phone.find_child("MasterBar", true, false) as StockBar
		bar.size = Vector2(300.0, StockBar.BAR_HEIGHT)
		bar._press(bar._value_x(bar.cutoff) + 2.0)
		bar._drag_to(bar._value_x(10) + 2.0)
		assert_eq((phone.find_child("MasterLegendSell", true, false) as Label).text, "Sell above >10")
		bar._release()
		EventBus.flush_now()
		assert_eq(ProductionSettings.master()["sellAbove"], 10)
		assert_eq(ProductionSettings.master()["production"], 7, "Make to unmoved by Sell above")
		assert_eq(AutoSell.rule("rewind")["sellAbove"], 2, "override keeps its own Sell above")

		(phone.find_child("MasterMood_aggressive", true, false) as Button).pressed.emit()
		EventBus.flush_now()
		assert_eq(AutoSell.rule("timePearl")["mood"], "aggressive")
		assert_eq(AutoSell.rule("rewind")["mood"], "balanced", "override keeps its mood")
		var covering: bool = ProductionSettings.master()["coverContracts"]
		(phone.find_child("MasterCover", true, false) as Button).pressed.emit()
		EventBus.flush_now()
		assert_eq(ProductionSettings.master()["coverContracts"], not covering)
		assert_true(phone.find_child("CoverAllToggle", true, false) == null, "cover-all button is gone")
		phone.free()
	)

	run_case("master_summary_projects_following_recipes_only", func():
		var phone := _production_phone(true)
		Crafting.inventory_add("timePearl", 1, 30)
		ProductionSettings.set_master_sell_above(10)
		EventBus.flush_now()
		var projected := AutoSell.master_projection()
		assert_true(int(projected["qty"]) > 0, "stock above the cutoff would sell")
		ProductionSettings.set_field("timePearl", "sellAbove", GameData.PRODUCTION_TARGET_MAX)
		assert_eq(AutoSell.master_projection()["qty"], 0, "overridden recipe leaves the total")
		EventBus.flush_now()
		assert_true(phone.find_child("MasterSummary", true, false) != null)
		phone.free()
	)

	run_case("defaults_panel_collapses_with_summary_and_survives_refresh", func():
		var phone := _production_phone(true)
		assert_true(phone.find_child("DefaultsTag", true, false) != null, "tag")
		var body := phone.find_child("DefaultsBody", true, false) as Control
		var line := phone.find_child("DefaultsCollapsedSummary", true, false) as Label
		assert_true(body.visible and not line.visible, "starts open")
		(phone.find_child("DefaultsToggle", true, false) as Button).pressed.emit()
		assert_true(not body.visible and line.visible, "header collapses")
		var master := ProductionSettings.master()
		var following := Rooms.production_recipes().size()
		var top: int = GameData.PRODUCTION_TARGET_MAX
		assert_eq(BizBriefApp._defaults_collapsed_text(following, master, top),
			"%d follow · Make %d · Sell %s" % [following, master["production"], BizBriefApp.SELL_NONE_TEXT if int(master["sellAbove"]) >= top else ">%d" % master["sellAbove"]])
		assert_eq(line.text, BizBriefApp._defaults_collapsed_text(following, master, top))
		EventBus.mark_changed()
		EventBus.flush_now()
		assert_true(not (phone.find_child("DefaultsBody", true, false) as Control).visible, "collapse survives refresh")
		phone.free()
	)

	run_case("recipe_cards_collapse_by_default_expand_and_survive_refresh", func():
		var phone := _production_phone(true)
		var body := phone.find_child("RecipeBody_timePearl", true, false) as Control
		assert_true(not body.visible, "collapsed by default")
		for part in ["IconTile_timePearl", "HealthPip_timePearl", "StatusChip_timePearl", "MiniBar_timePearl"]:
			assert_true(phone.find_child(part, true, false) != null, part)
		assert_true(NodeQuery.label_texts(phone).has("0 in stock"))
		(phone.find_child("RecipeToggle_timePearl", true, false) as Button).pressed.emit()
		assert_true(body.visible, "tap expands")
		EventBus.mark_changed()
		EventBus.flush_now()
		body = phone.find_child("RecipeBody_timePearl", true, false) as Control
		assert_true(body.visible, "open state survives refresh")
		assert_true(not (phone.find_child("RecipeBody_rewind", true, false) as Control).visible, "others stay collapsed")
		(phone.find_child("RecipeToggle_timePearl", true, false) as Button).pressed.emit()
		assert_true(not body.visible, "tap collapses")
		phone.free()
	)

	run_case("recipe_card_pip_follows_stock_against_make_to", func():
		var phone := _production_phone(true)
		var pip_colour := func() -> Color:
			return ((phone.find_child("HealthPip_timePearl", true, false) as Panel).get_theme_stylebox("panel") as StyleBoxFlat).bg_color
		assert_eq(pip_colour.call(), BizBriefApp.HEALTH_RED, "0 stock is red")
		Crafting.inventory_add("timePearl", 1, 3)
		EventBus.mark_changed()
		EventBus.flush_now()
		assert_eq(pip_colour.call(), BizBriefApp.HEALTH_GREEN, "stock at or above Make to is green")
		Rooms.set_lab_threshold("timePearl", 5)
		EventBus.flush_now()
		assert_eq(pip_colour.call(), BizBriefApp.HEALTH_AMBER, "stock below Make to is amber")
		phone.free()
	)

	run_case("recipe_card_customise_creates_override_and_reset_removes_it", func():
		var phone := _production_phone(true)
		assert_true(phone.find_child("IconPlaceholder_timePearl", true, false) != null or phone.find_child("Icon_timePearl", true, false) != null, "icon or placeholder shown")
		assert_true(not ProductionSettings.has_override("timePearl"))
		(phone.find_child("OverrideLink_timePearl", true, false) as Button).pressed.emit()
		EventBus.flush_now()
		assert_true(ProductionSettings.has_override("timePearl"), "Customise overrides")
		var link := phone.find_child("OverrideLink_timePearl", true, false) as Button
		assert_eq(link.text, "Reset to defaults")
		Rooms.set_lab_threshold("timePearl", 4)
		EventBus.flush_now()
		assert_eq(ProductionSettings.master()["production"], 0, "master untouched")
		link = phone.find_child("OverrideLink_timePearl", true, false) as Button
		link.pressed.emit()
		EventBus.flush_now()
		assert_true(not ProductionSettings.has_override("timePearl"), "Reset removes the override")
		assert_eq(Rooms.lab_target("timePearl"), 0)
		assert_eq((phone.find_child("OverrideLink_timePearl", true, false) as Button).text, "Customise")
		phone.free()
	)

	run_case("ore_strip_filters_recipes_inside_their_groups", func():
		var phone := _production_phone(true)
		var all_keys := Rooms.production_recipes()
		assert_true(all_keys.size() > 1, "fixture lists several recipes")
		ProductionSettings.set_field("timePearl", "production", 2)
		EventBus.flush_now()
		var strip := phone.find_child("OreStrip", true, false) as ScrollContainer
		assert_true(strip != null and phone.find_child("OreChip_all", true, false) != null, "strip with an All chip")
		assert_eq(strip.get_child(0).get_child_count(), GameData.ORE_TYPES.size() + 1, "All plus one chip per ore")
		assert_true(phone.find_child("FilterFollow_all", true, false) == null, "follow filter row is gone")
		assert_true(strip.get_combined_minimum_size().x < 100.0, "strip scrolls inside itself, never widens the page")
		(phone.find_child("OreChip_physics", true, false) as Button).pressed.emit()
		EventBus.flush_now()
		for recipe_key in all_keys:
			var shown := phone.find_child("ProductionRecipe_%s" % recipe_key, true, false) != null
			assert_eq(shown, GameData.RECIPES[recipe_key].get("ingredients", {}).has("physics"), "ore filter: %s" % recipe_key)
		var custom_group := phone.find_child("RecipeGroup_Custom", true, false)
		var time_pearl_has_physics: bool = GameData.RECIPES["timePearl"].get("ingredients", {}).has("physics")
		assert_eq(custom_group != null, time_pearl_has_physics, "Custom group header follows its filtered members")
		(phone.find_child("OreChip_all", true, false) as Button).pressed.emit()
		EventBus.flush_now()
		for recipe_key in all_keys:
			assert_true(phone.find_child("ProductionRecipe_%s" % recipe_key, true, false) != null, "All shows %s" % recipe_key)
		# An ore no listed recipe uses empties the list.
		var unused := ""
		for ore_type in GameData.ORE_TYPES:
			var used := false
			for recipe_key in all_keys:
				used = used or GameData.RECIPES[recipe_key].get("ingredients", {}).has(ore_type)
			if not used:
				unused = ore_type
		if unused != "":
			(phone.find_child("OreChip_%s" % unused, true, false) as Button).pressed.emit()
			EventBus.flush_now()
			assert_true(phone.find_child("ProductionFilterEmpty", true, false) != null, "empty state shown")
		phone.free()
	)

	run_case("master_sell_above_and_mood_lock_until_sales_is_staffed", func():
		var phone := _production_phone(false)
		var master_bar := phone.find_child("MasterBar", true, false) as StockBar
		assert_true(master_bar.cutoff_locked, "Sell above locked")
		assert_true((phone.find_child("MasterMood_balanced", true, false) as Button).disabled)
		AutoSell.set_master_sell_above(10)
		AutoSell.set_master_mood("cautious")
		assert_eq(ProductionSettings.master()["sellAbove"], GameData.PRODUCTION_TARGET_MAX)
		assert_eq(ProductionSettings.master()["mood"], "balanced")
		assert_true(master_bar.make_to_editable, "Make to stays open")
		assert_true(NodeQuery.label_texts(phone).has("No one on Sales"))
		phone.free()
	)

	run_case("master_controller_hidden_without_the_improved_lab", func():
		GameState.reset()
		GameState.state["phoneNav"]["app"] = "bizbrief"
		var phone := PhoneScreen.new()
		phone._ready()
		_open_manage_page(phone, "production")
		assert_true(phone.find_child("MasterController", true, false) == null)
		phone.free()
	)

	run_case("production_locks_cutoff_and_mood_with_a_reason_until_sales_is_staffed", func():
		var phone := _production_phone(false)
		var bar := _stock_bar(phone, "timePearl")

		assert_true(bar.cutoff_locked)
		assert_true((phone.find_child("AutoSellMood_timePearl_balanced", true, false) as Button).disabled)
		var texts := NodeQuery.label_texts(phone)
		assert_true(texts.has(BizBriefApp.AUTO_SELL_LOCKED_TEXT))
		assert_true(texts.has("No one on Sales"))
		assert_true(texts.has("Time Pearl"))

		_drag_cutoff(bar, 5)
		_release(bar)
		assert_eq(AutoSell.rule("timePearl")["mood"], "balanced", "mood untouched")
		assert_eq(AutoSell.rule("timePearl")["sellAbove"], GameData.PRODUCTION_TARGET_MAX, "cutoff untouched")
		phone.free()
	)

	run_case("production_mood_and_cutoff_drive_the_live_line_from_the_projection", func():
		var phone := _production_phone(true)
		Crafting.inventory_add("timePearl", 1, 30)
		EventBus.flush_now()
		ProductionSettings.set_field("timePearl", "sellAbove", GameData.PRODUCTION_TARGET_MAX); ProductionSettings.set_field("timePearl", "mood", "balanced")
		EventBus.state_changed.emit()
		assert_true(NodeQuery.label_texts(phone).has("30 in stock"), "stock sits on the item's row")
		assert_true(NodeQuery.label_texts(phone).has("Not selling"))
		assert_true(NodeQuery.label_texts(phone).has(BizBriefApp.AUTO_SELL_HEADING))
		assert_eq(BizBriefApp.AUTO_SELL_MOODS.keys(), ["aggressive", "balanced", "cautious"], "button order")

		ProductionSettings.set_field("timePearl", "sellAbove", 10)
		(phone.find_child("AutoSellMood_timePearl_aggressive", true, false) as Button).pressed.emit()
		EventBus.flush_now()
		assert_eq(AutoSell.rule("timePearl")["mood"], "aggressive")
		EventBus.flush_now()
		assert_true(NodeQuery.label_texts(phone).has(BizBriefApp.AUTO_SELL_MOODS["aggressive"]["meaning"]))
		var projected := AutoSell.projection("timePearl")
		EventBus.flush_now()
		assert_true(int(projected["qty"]) > 0, "fixture: London takes some")
		var line := (phone.find_child("AutoSellLine_timePearl", true, false) as Label)
		assert_eq(line.text, "Today: would sell %d, about £%d" % [projected["qty"], projected["income"]])
		assert_eq(BizBriefApp._auto_sell_text({ "qty": 8, "offMarketQty": 2, "income": 500, "reason": "" }), "Today: would sell 8, +2 placed privately, about £500")

		var bar := _stock_bar(phone, "timePearl")
		bar._press(bar._value_x(10) + 2.0)
		bar._drag_to(bar._value_x(40) + 2.0)
		EventBus.flush_now()
		line = phone.find_child("AutoSellLine_timePearl", true, false) as Label
		assert_eq(line.text, "Under your cutoff", "the line previews the dragged cutoff")
		assert_eq(AutoSell.rule("timePearl")["sellAbove"], 10, "nothing commits mid-drag")
		_release(bar)
		assert_eq(AutoSell.rule("timePearl")["sellAbove"], 40)
		phone.free()
	)

	run_case("production_shows_contract_floor_above_the_cutoff", func():
		var phone := _production_phone(true)
		Crafting.inventory_add("timePearl", 1, 12)
		EventBus.flush_now()
		var created: Dictionary = Offers.create_offer({ "id": "floor_need", "source": "random", "contractType": "oneOff", "request": { "kind": "consumable", "type": "timePearl", "qty": 15 } })
		EventBus.flush_now()
		Offers.accept_offer(created["offer"]["id"])
		EventBus.flush_now()
		Rooms.set_lab_cover_contracts("timePearl", true)
		EventBus.flush_now()
		Rooms.set_lab_threshold("timePearl", 3)
		EventBus.flush_now()
		ProductionSettings.set_field("timePearl", "sellAbove", 5); ProductionSettings.set_field("timePearl", "mood", "aggressive")
		EventBus.state_changed.emit()

		var bar := _stock_bar(phone, "timePearl")
		assert_eq(bar.held_floor, 15, "contract need beats the cutoff")
		assert_eq(bar.cutoff, 5)
		var texts := NodeQuery.label_texts(phone)
		assert_true(texts.has("Contracts hold 15"))
		assert_true(texts.has("Held for contracts"), "stock over the cutoff but inside the floor isn't sellable")

		var hold := Label.new()
		BizBriefApp._show_contract_hold(hold, "timePearl", 20)
		EventBus.flush_now()
		assert_true(not hold.visible, "a cutoff over the floor hides the line")
		hold.free()
		phone.free()
	)

	run_case("production_status_and_today_ore_short_route_land_on_the_recipe", func():
		GameState.reset()
		ProductionSettings.set_master_field("coverContracts", false)
		for id in GameState.state["objectives"]:
			GameState.state["objectives"][id]["active"] = false
		GameState.state["home"]["rooms"].append("lab")
		GameState.state["contacts"]["james"]["recruited"] = true
		GameState.state["flags"]["bizJamesProductionRole"] = true
		assert_true(Contacts.set_role("james", "production")["ok"])
		GameState.state["player"]["orichalchum"] = { "time": 0, "life": 0 }
		ProductionSettings.set_field("timePearl", "production", 3)
		var created: Dictionary = Offers.create_offer({ "id": "status_need", "source": "random", "contractType": "oneOff", "request": { "kind": "consumable", "type": "rewind", "qty": 2 } })
		EventBus.flush_now()
		Offers.accept_offer(created["offer"]["id"])
		EventBus.flush_now()
		GameState.state["phoneNav"]["app"] = "bizbrief"
		var phone := PhoneScreen.new()
		phone._ready()
		_button_with_text(phone, "Manage").pressed.emit()
		EventBus.flush_now()
		var total: int = Rooms.production_recipes().size()
		EventBus.flush_now()
		assert_true(NodeQuery.label_texts(phone).has("1 of %d recipes targeted · 2 contract need not covered" % total), "Manage status counts targets and uncovered need")
		_button_with_text(phone, "Brief").pressed.emit()
		EventBus.flush_now()
		_expand_routine(phone)
		var today_row: Node = phone.find_child("TodayRow_oreShort_timePearl", true, false)
		assert_true(today_row != null, "ore-short Today row present")
		_button_with_text(today_row, "Fix production").pressed.emit()
		EventBus.flush_now()
		assert_true(phone.find_child("ProductionRecipe_timePearl", true, false) != null, "Fix production opens the Production page")
		assert_true(NodeQuery.label_texts(phone).has("/ Production"))
		var body: Node = phone.find_child("RecipeBody_timePearl", true, false)
		assert_true(body != null and body.visible, "deep link opens the card expanded")
		phone.free()
	)

	run_case("production_groups_put_ore_short_recipes_under_needs_attention_once", func():
		GameState.reset()
		ProductionSettings.set_master_field("coverContracts", false)
		GameState.state["home"]["rooms"].append("lab")
		GameState.state["contacts"]["james"]["recruited"] = true
		GameState.state["flags"]["bizJamesProductionRole"] = true
		assert_true(Contacts.set_role("james", "production")["ok"])
		GameState.state["player"]["orichalchum"] = { "time": 0, "life": 0 }
		ProductionSettings.set_field("timePearl", "production", 3)
		assert_true(Rooms.ore_short_types("timePearl").size() > 0, "timePearl short of ore")
		GameState.state["phoneNav"]["app"] = "bizbrief"
		var phone := PhoneScreen.new()
		phone._ready()
		_open_manage_page(phone, "production")
		assert_true(phone.find_child("RecipeGroup_Needsattention", true, false) != null, "Needs attention header shown")
		assert_true(phone.find_child("RecipeGroup_Custom", true, false) == null, "short + overridden recipe is not also under Custom")
		var chip: Node = phone.find_child("StatusChip_timePearl", true, false)
		assert_true(chip != null and NodeQuery.label_texts(chip).any(func(t: String) -> bool: return t.begins_with("Out of ")), "chip names short ore")
		phone.free()
	)

	run_case("production_log_rows_are_collapsed_and_expand_on_tap", func():
		GameState.reset()
		GameState.state["home"]["rooms"].append("lab")
		GameState.state["flags"]["craftingUnlocked"] = true
		GameState.state["productionLog"] = [
			{ "day": 2, "blocks": [{ "block": 0, "entries": [{ "contactId": "james", "made": { "timePearl": { "3": 7 } }, "failed": { "timePearl": 2 }, "oreShort": { "recipeKey": "timePearl", "ore": ["time"] } }] }] },
			{ "day": 3, "blocks": [] },
		]
		GameState.state["phoneNav"]["app"] = "bizbrief"
		var phone := PhoneScreen.new()
		phone._ready()
		_open_manage_page(phone, "production")
		assert_true(_button_with_text(phone, "Log →") != null)
		assert_true(_button_with_text(phone, "TUE 2 APR · 7 made · 2 failed ▸") == null)
		_button_with_text(phone, "Log →").pressed.emit()
		EventBus.flush_now()
		assert_true(_button_with_text(phone, "Log ▾") != null)

		var row := _button_with_text(phone, "TUE 2 APR · 7 made · 2 failed ▸")
		assert_true(row != null, "day row shows a collapsed summary")
		assert_true(_button_with_text(phone, "WED 3 APR · 0 made · 0 failed ▸") != null)
		var entry_label := _label_with_text(phone, "James made 7 Time Pearl (tier 3)")
		assert_true(entry_label != null and not entry_label.get_parent().visible, "collapsed hides entries")
		var before: Dictionary = GameState.deep_copy(GameState.state)
		EventBus.flush_now()
		row.pressed.emit()
		EventBus.flush_now()
		assert_eq(GameState.state, before, "expanding only changes view state")
		assert_true(entry_label.get_parent().visible, "tap expands the day")

		var texts := NodeQuery.label_texts(phone)
		assert_true(texts.has("Morning"), "block heading")
		assert_true(texts.has("James failed 2 Time Pearl"))
		assert_true(texts.has("James stopped: not enough Time Orichalchum for Time Pearl"), "ore-short note")
		row.pressed.emit()
		EventBus.flush_now()
		assert_true(not entry_label.get_parent().visible, "tap again collapses")
		_button_with_text(phone, "Log ▾").pressed.emit()
		EventBus.flush_now()
		assert_true(_button_with_text(phone, "TUE 2 APR · 7 made · 2 failed ▸") == null)
		phone.free()
	)

	# 27-procurement-in-manage
	run_case("procurement_shows_a_room_gate_message_when_vein_station_not_installed", func():
		GameState.reset()
		GameState.state["phoneNav"]["app"] = "bizbrief"
		GameState.state["player"]["veins"] = [_brief_vein()]
		var phone := PhoneScreen.new()
		phone._ready()
		_open_manage_page(phone, "procurement")

		assert_true(NodeQuery.label_texts(phone).has("Requires the Vein Cultivation Station room."))
		assert_true(_assign_button(phone) == null, "no assign control before the room exists")
		phone.free()
	)

	run_case("procurement_lists_each_cultivator_and_assigns_a_vein_on_tap", func():
		GameState.reset()
		GameState.state["home"]["rooms"].append("veinStation")
		GameState.state["player"]["veins"] = [_brief_vein()]
		GameState.state["contacts"]["archie"]["recruited"] = true
		Contacts.assign_to_room("archie", "veinStation")
		EventBus.flush_now()
		GameState.state["phoneNav"]["app"] = "bizbrief"
		var phone := PhoneScreen.new()
		phone._ready()
		_open_manage_page(phone, "procurement")

		assert_true(NodeQuery.label_texts(phone).has("Archie"), "cultivator section heading")
		assert_true(NodeQuery.label_texts(phone).has("No veins assigned."))
		assert_true(phone.find_child("VeinChoice_v1", true, false) == null, "list page does not repeat unassigned veins")
		_button_with_text(phone, "Assign vein").pressed.emit()
		EventBus.flush_now()

		assert_true(phone.find_child("VeinChooser", true, false) != null, "chooser opens")
		assert_true(NodeQuery.label_texts(phone).has("Assign vein · Archie"))
		var choice := phone.find_child("VeinChoice_v1", true, false).get_child(0) as Button
		assert_true(choice.text.contains("Time Orichalchum"), "choice identifies the ore/district")
		choice.pressed.emit()
		EventBus.flush_now()

		assert_eq(Rooms.cultivator_veins("archie"), ["v1"])
		assert_true(phone.find_child("VeinChooser", true, false) == null, "picking closes the chooser")
		assert_true(NodeQuery.label_texts(phone).has("Target: 70"), "assigned vein shows on the list")
		assert_true(_button_with_text(phone, "Assign vein") == null, "no Assign vein once every vein is theirs")
		phone.free()
	)

	run_case("procurement_chooser_cancel_returns_to_the_list", func():
		GameState.reset()
		GameState.state["home"]["rooms"].append("veinStation")
		GameState.state["player"]["veins"] = [_brief_vein()]
		GameState.state["contacts"]["archie"]["recruited"] = true
		Contacts.assign_to_room("archie", "veinStation")
		EventBus.flush_now()
		GameState.state["phoneNav"]["app"] = "bizbrief"
		var phone := PhoneScreen.new()
		phone._ready()
		_open_manage_page(phone, "procurement")
		_button_with_text(phone, "Assign vein").pressed.emit()
		EventBus.flush_now()
		_button_with_text(phone, "Cancel").pressed.emit()
		EventBus.flush_now()

		assert_true(phone.find_child("VeinChooser", true, false) == null)
		assert_true(NodeQuery.label_texts(phone).has("No veins assigned."))
		assert_eq(Rooms.cultivator_veins("archie"), [])
		phone.free()
	)

	run_case("procurement_chooser_moves_a_vein_held_by_another_cultivator", func():
		GameState.reset()
		GameState.state["home"]["rooms"].append("veinStation")
		GameState.state["player"]["veins"] = [_brief_vein()]
		GameState.state["contacts"]["archie"]["recruited"] = true
		Contacts.assign_to_room("archie", "veinStation")
		EventBus.flush_now()
		GameState.state["contacts"]["owen"]["recruited"] = true
		GameState.state["flags"]["bizOwenCultivationRole"] = true
		Contacts.set_role("owen", "cultivation")
		EventBus.flush_now()
		Rooms.assign_vein("archie", "v1")
		EventBus.flush_now()
		Rooms.set_vein_station_target("v1", 85)
		EventBus.flush_now()
		GameState.state["phoneNav"]["app"] = "bizbrief"
		var phone := PhoneScreen.new()
		phone._ready()
		_open_manage_page(phone, "procurement")

		assert_true(phone.find_child("Cultivator_archie", true, false).find_children("", "Button", true, false).all(func(b: Button) -> bool: return b.text != "Assign vein"), "Archie holds every vein")
		_button_with_text(phone.find_child("Cultivator_owen", true, false), "Assign vein").pressed.emit()
		EventBus.flush_now()
		assert_true(NodeQuery.label_texts(phone).has("Cultivated by Archie · target 85"), "chooser names the current holder")
		(phone.find_child("VeinChoice_v1", true, false).get_child(0) as Button).pressed.emit()
		EventBus.flush_now()

		assert_eq(Rooms.cultivator_veins("archie"), [])
		assert_eq(Rooms.cultivator_veins("owen"), ["v1"])
		assert_eq(Rooms.vein_station_target("v1"), 85, "move keeps the target")
		phone.free()
	)

	run_case("procurement_empty_states_are_distinct", func():
		GameState.reset()
		GameState.state["home"]["rooms"].append("veinStation")
		GameState.state["player"]["veins"] = [_brief_vein()]
		GameState.state["phoneNav"]["app"] = "bizbrief"
		var phone := PhoneScreen.new()
		phone._ready()
		_open_manage_page(phone, "procurement")
		assert_true(NodeQuery.label_texts(phone).has("No cultivators yet."))
		phone.free()

		GameState.state["player"]["veins"] = []
		GameState.state["contacts"]["archie"]["recruited"] = true
		Contacts.assign_to_room("archie", "veinStation")
		EventBus.flush_now()
		phone = PhoneScreen.new()
		phone._ready()
		_open_manage_page(phone, "procurement")
		assert_true(NodeQuery.label_texts(phone).has("No veins yet."))
		assert_true(_assign_button(phone) == null, "nothing to assign")
		phone.free()
	)

	run_case("procurement_shows_a_room_free_cultivator_without_the_station_room", func():
		GameState.reset()
		GameState.state["player"]["veins"] = [_brief_vein()]
		GameState.state["contacts"]["owen"]["recruited"] = true
		GameState.state["flags"]["bizOwenCultivationRole"] = true
		Contacts.set_role("owen", "cultivation")
		EventBus.flush_now()
		GameState.state["phoneNav"]["app"] = "bizbrief"
		var phone := PhoneScreen.new()
		phone._ready()
		_open_manage_page(phone, "procurement")

		assert_true(NodeQuery.label_texts(phone).has("Owen"))
		assert_true(_assign_button(phone) != null)
		phone.free()
	)

	run_case("procurement_target_controls_adjust_and_unassign_an_assigned_vein", func():
		GameState.reset()
		GameState.state["home"]["rooms"].append("veinStation")
		GameState.state["player"]["veins"] = [_brief_vein()]
		GameState.state["contacts"]["archie"]["recruited"] = true
		Contacts.assign_to_room("archie", "veinStation")
		EventBus.flush_now()
		Rooms.assign_vein("archie", "v1")
		EventBus.flush_now()
		GameState.state["phoneNav"]["app"] = "bizbrief"
		var phone := PhoneScreen.new()
		phone._ready()
		_open_manage_page(phone, "procurement")

		assert_true(NodeQuery.label_texts(phone).has("Target: 70"))

		_button_with_text(phone, "+5").pressed.emit()
		EventBus.flush_now()
		assert_eq(GameState.state["veinStationTargets"]["v1"], 75)

		_button_with_text(phone, "-5").pressed.emit()
		EventBus.flush_now()
		assert_eq(GameState.state["veinStationTargets"]["v1"], 70)

		_button_with_text(phone, "Unassign").pressed.emit()
		EventBus.flush_now()
		assert_eq(Rooms.cultivator_veins("archie"), [])
		phone.free()
	)

	run_case("staff_tab_hidden_until_beat_3_flag", func():
		GameState.reset()
		GameState.state["phoneNav"]["app"] = "bizbrief"
		var phone := PhoneScreen.new()
		phone._ready()
		assert_true(_button_with_text(phone, "Staff") == null)
		phone.free()

		GameState.state["flags"]["bizStaffTabOpen"] = true
		phone = PhoneScreen.new()
		phone._ready()
		assert_true(_button_with_text(phone, "Staff") != null)
		phone.free()
	)

	run_case("stats_tab_appears_with_the_business_pot_and_toggles_ore_source", func():
		GameState.reset()
		GameState.state["phoneNav"]["app"] = "bizbrief"
		var phone := PhoneScreen.new()
		phone._ready()
		assert_true(_button_with_text(phone, "Stats") == null)
		phone.free()

		Business.activate()
		EventBus.flush_now()
		GameState.state["world"]["day"] = 13
		GameState.state["businessStats"]["days"] = [
			{ "day": 3, "revenue": 400, "expenses": 90, "expensesStaff": 20, "expensesGuard": 50, "expensesCalc": 20, "oreCultivator": 8, "orePlayer": 2, "items": 3 },
			{ "day": 11, "revenue": 150, "expenses": 60, "expensesStaff": 30, "expensesGuard": 0, "expensesCalc": 30, "oreCultivator": 4, "orePlayer": 7, "items": 2 },
		]
		phone = PhoneScreen.new()
		phone._ready()
		_button_with_text(phone, "Stats").pressed.emit()
		EventBus.flush_now()
		var charts := phone.find_children("*", "LineChart", true, false)
		assert_eq(charts.size(), 3, "daily trend, ore yield, item production")
		assert_eq((charts[0] as LineChart)._values, BusinessStats.series("revenue"))
		assert_eq((charts[0] as LineChart)._extra_series[0]["values"], BusinessStats.series("expenses"))
		assert_eq((charts[0] as LineChart)._colour, BizBriefApp.SIGNAL)
		assert_eq((charts[0] as LineChart)._values[1], 0, "missing completed day is zero filled")
		var texts := NodeQuery.label_texts(phone)
		for expected in ["£550", "£150", "£50", "5", "● REVENUE", "● EXPENSES", "STAFF WAGES", "CALC BOUGHT", "Revenue vs expenses", "Expenses by kind", "Ore collected", "Items made", "TOTALS · LAST 10 DAYS", "TOTAL · LAST 10 DAYS", "LAST 10 DAYS"]:
			assert_true(texts.has(expected), "missing stats value %s" % expected)
		var window_line := "Completed days only · %s – %s. Today joins once it ends." % [Calendar.format_day(3), Calendar.format_day(12)]
		assert_true(texts.has(window_line), "header names the completed-day span")
		assert_true(_button_with_text(phone, "GUARD WAGES ↗") != null, "guard expense opens Guard Costs")
		assert_true(_button_with_text(phone, "Cultivators").disabled)
		assert_eq((charts[1] as LineChart)._values, BusinessStats.series("oreCultivator"))
		assert_eq((_button_with_text(phone, "Cultivators").get_theme_stylebox("disabled") as StyleBoxFlat).border_color, BizBriefApp.SIGNAL)
		_button_with_text(phone, "You").pressed.emit()
		EventBus.flush_now()
		assert_true(_button_with_text(phone, "You").disabled)
		assert_true(not _button_with_text(phone, "Cultivators").disabled)
		charts = phone.find_children("*", "LineChart", true, false)
		assert_eq((charts[1] as LineChart)._values, BusinessStats.series("orePlayer"))
		assert_eq((charts[2] as LineChart)._values, BusinessStats.series("items"))
		assert_eq((_button_with_text(phone, "You").get_theme_stylebox("disabled") as StyleBoxFlat).border_color, BizBriefApp.SIGNAL)
		phone.free()
	)

	run_case("stats_labels_short_and_empty_history_without_today", func():
		GameState.reset()
		Business.activate()
		EventBus.flush_now()
		GameState.state["phoneNav"]["app"] = "bizbrief"
		GameState.state["businessStats"]["today"]["revenue"] = 999
		var phone := PhoneScreen.new()
		phone._ready()
		_button_with_text(phone, "Stats").pressed.emit()
		EventBus.flush_now()
		var texts := NodeQuery.label_texts(phone)
		assert_eq(phone.find_children("*", "LineChart", true, false).size(), 0, "no chart before a completed day")
		assert_true(texts.has("No full day on the books yet. Figures start once today ends."))
		assert_true(texts.has("No completed days to chart yet."))
		assert_true(not texts.has("£999"), "today's tally is not shown as history")
		assert_true(_button_with_text(phone, "GUARD WAGES ↗") != null, "Guard Costs route survives empty history")
		phone.free()

		GameState.state["world"]["day"] = 3
		GameState.state["businessStats"]["days"] = [{ "day": 2, "revenue": 70, "expenses": 10, "expensesStaff": 10, "expensesGuard": 0, "expensesCalc": 0, "oreCultivator": 1, "orePlayer": 0, "items": 1 }]
		phone = PhoneScreen.new()
		phone._ready()
		_button_with_text(phone, "Stats").pressed.emit()
		EventBus.flush_now()
		texts = NodeQuery.label_texts(phone)
		assert_eq(phone.find_children("*", "LineChart", true, false).size(), 3)
		assert_true(texts.has("TOTALS · LAST 2 DAYS"), "short window names its real length")
		assert_true(texts.has("£70"))
		assert_true(not texts.has("£999"))
		phone.free()
	)

	run_case("guard_wages_legend_opens_the_security_costs_tab", func():
		GameState.reset()
		Business.activate()
		EventBus.flush_now()
		GameState.state["phoneNav"]["app"] = "bizbrief"
		var phone := PhoneScreen.new()
		phone._ready()
		_button_with_text(phone, "Stats").pressed.emit()
		EventBus.flush_now()
		_button_with_text(phone, "GUARD WAGES ↗").pressed.emit()
		assert_eq(GameState.state["currentScreen"], "security")
		assert_eq(PhoneNav.take_security_tab("posts"), "costs")
		phone.free()
	)

	run_case("security_costs_tab_shows_bill_week_spend_chart_and_expandable_places", func():
		GameState.reset()
		Fixtures.seed_vein("v1", 50)
		seat_guards("v1", 1)
		Muscle.guards()[0]["traits"] = []
		GameState.state["world"]["day"] = Calendar.monday_on_or_after(8)
		GuardUpkeep.record_payment("v1", 500)
		PhoneNav.open_guard_costs()
		var screen := SecurityScreen.new()
		screen._ready()
		var texts := NodeQuery.label_texts(screen)
		assert_true(texts.has("£500"), "next bill")
		assert_true(texts.has("This week: wages £500 · training £0"))
		assert_eq(screen.find_children("*", "LineChart", true, false).size(), 1)
		var gid: String = Muscle.guards()[0]["id"]
		assert_true(screen.find_child("CostsGuard_%s" % gid, true, false) == null, "guards hide until a row opens")
		(screen.find_child("CostsRow_v1", true, false) as Button).pressed.emit()
		assert_true(screen.find_child("CostsGuard_%s" % gid, true, false) != null, "the row expands to its guards")
		assert_true(screen.find_child("CostsRow_training", true, false) != null, "a training line")
		screen.free()
	)

	run_case("security_costs_tab_links_a_pending_shortfall_to_short_pay", func():
		GameState.reset()
		Fixtures.seed_vein("v1", 50)
		seat_guards("v1", 1)
		Muscle.guards()[0]["traits"] = []
		GameState.state["world"]["day"] = Calendar.monday_on_or_after(8)
		GameState.state["player"]["cash"] = 0
		GuardUpkeep.pay_monday_bill()
		PhoneNav.open_guard_costs()
		var screen := SecurityScreen.new()
		screen._ready()
		var deadline := Calendar.format_day(int(GuardUpkeep.pending_shortfall()["deadline"]))
		assert_true(NodeQuery.label_texts(screen).has("Unpaid this week: £500 · reserve £0 · decide by %s" % deadline))
		NodeQuery.find_button(screen, "Choose who stays ›").pressed.emit()
		assert_eq(GameState.state["phoneNav"]["bizbriefView"], PhoneNav.BIZBRIEF_SHORT_PAY_VIEW)
		screen.free()
	)

	run_case("staff_roster_shows_one_status_row_per_recruit", func():
		GameState.reset()
		GameState.state["flags"]["bizStaffTabOpen"] = true
		GameState.state["flags"]["bizOwenCultivationRole"] = true
		GameState.state["contacts"]["archie"]["recruited"] = true
		GameState.state["contacts"]["owen"]["recruited"] = true
		Contacts.set_role("owen", "cultivation")
		EventBus.flush_now()
		Business.activate()
		EventBus.flush_now()
		GameState.state["business"]["wages"]["owen"]["unpaid"] = true
		GameState.state["business"]["wages"]["owen"]["owed"] = 120
		GameState.state["phoneNav"]["app"] = "bizbrief"
		var phone := PhoneScreen.new()
		phone._ready()
		_button_with_text(phone, "Staff").pressed.emit()
		EventBus.flush_now()

		var texts := NodeQuery.label_texts(phone)
		for expected in ["ROSTER / 02 RECRUITED", "PAYROLL EXPOSURE", "£120 owed"]:
			assert_true(texts.has(expected), "missing %s" % expected)
		var owen_texts := NodeQuery.label_texts(phone.find_child("StaffRow_owen", true, false))
		for expected in ["Owen", "Cultivation", "Unpaid · owed £120", "DUE"]:
			assert_true(owen_texts.has(expected), "Owen row missing %s" % expected)
		var archie_texts := NodeQuery.label_texts(phone.find_child("StaffRow_archie", true, false))
		for expected in ["Archie", "No role", "Idle"]:
			assert_true(archie_texts.has(expected), "Archie row missing %s" % expected)
		assert_true(not archie_texts.has("DUE"))
		assert_true(phone.find_child("StaffRow_james", true, false) == null, "unrecruited James not listed")
		assert_true(not texts.has("CULTIVATING"), "skills stay in the person detail")
		assert_true(_button_with_text(phone, "Top up £120 and pay") == null, "pay action stays in the person detail")
		phone.free()
	)

	run_case("staff_person_detail_shows_role_skills_pay_and_returns_to_roster", func():
		GameState.reset()
		GameState.state["flags"]["bizStaffTabOpen"] = true
		GameState.state["flags"]["bizOwenCultivationRole"] = true
		GameState.state["contacts"]["archie"]["recruited"] = true
		GameState.state["contacts"]["owen"]["recruited"] = true
		GameState.state["contacts"]["owen"]["cultivatingSkill"] = 2
		GameState.state["contacts"]["owen"]["cultivatingXP"] = 40
		Contacts.set_role("owen", "cultivation")
		EventBus.flush_now()
		Business.activate()
		EventBus.flush_now()
		GameState.state["phoneNav"]["app"] = "bizbrief"
		var phone := PhoneScreen.new()
		phone._ready()
		_button_with_text(phone, "Staff").pressed.emit()
		EventBus.flush_now()
		_open_staff_person(phone, "owen")

		var texts := NodeQuery.label_texts(phone)
		for expected in ["/ Owen", "Cultivation · £%d a week" % int(GameData.BUSINESS_WEEKLY_WAGES["owen"]), "Working", "CULTIVATING", "LV 2 / 40 XP · cap 3", "Assignments", "0 veins assigned"]:
			assert_true(texts.has(expected), "missing %s" % expected)
		assert_true(phone.find_child("StaffRow_archie", true, false) == null, "detail replaces the roster")
		assert_true(not _button_with_text(phone, "Staff").disabled, "Staff tab returns to the roster")
		_button_with_text(phone, "‹ Staff").pressed.emit()
		EventBus.flush_now()
		assert_true(phone.find_child("StaffRow_archie", true, false) != null)
		_open_staff_person(phone, "archie")
		assert_true(NodeQuery.label_texts(phone).has("No role · ⅓ share"))
		assert_true(not NodeQuery.label_texts(phone).has("Assignments"), "no vein work, no Assignments link")
		_button_with_text(phone, "Staff").pressed.emit()
		EventBus.flush_now()
		assert_true(phone.find_child("StaffRow_owen", true, false) != null)
		phone.free()
	)

	run_case("staff_detail_pay_disables_when_cash_short", func():
		GameState.reset()
		GameState.state["flags"]["bizStaffTabOpen"] = true
		GameState.state["contacts"]["owen"]["recruited"] = true
		GameState.state["contacts"]["james"]["recruited"] = true
		Business.activate()
		EventBus.flush_now()
		GameState.state["business"]["wages"]["owen"]["unpaid"] = true
		GameState.state["business"]["wages"]["owen"]["owed"] = 120
		GameState.state["business"]["wages"]["james"] = {
			"weekly": 80, "owed": 40, "unpaid": true, "promptPending": false,
			"hiredDay": 1, "daysWorked": 0,
		}
		GameState.state["player"]["cash"] = 50
		GameState.state["phoneNav"]["app"] = "bizbrief"
		var phone := PhoneScreen.new()
		phone._ready()
		_button_with_text(phone, "Staff").pressed.emit()
		EventBus.flush_now()
		assert_true(NodeQuery.label_texts(phone).has("£160 owed"))
		_open_staff_person(phone, "owen")
		assert_true(_button_with_text(phone, "Top up £120 and pay").disabled)
		_button_with_text(phone, "‹ Staff").pressed.emit()
		EventBus.flush_now()
		_open_staff_person(phone, "james")
		assert_true(NodeQuery.label_texts(phone).has("Unpaid · owed £40"))
		assert_true(not _button_with_text(phone, "Top up £40 and pay").disabled)
		phone.free()
	)

	run_case("staff_detail_shows_no_pay_for_a_room_hire_without_a_business_wage", func():
		GameState.reset()
		GameState.state["flags"]["bizStaffTabOpen"] = true
		GameState.state["contacts"]["des"]["recruited"] = true
		Contacts.assign_to_room("des", "lab")
		EventBus.flush_now()
		GameState.state["phoneNav"]["app"] = "bizbrief"
		var phone := PhoneScreen.new()
		phone._ready()
		_button_with_text(phone, "Staff").pressed.emit()
		EventBus.flush_now()
		_open_staff_person(phone, "des")
		assert_true(NodeQuery.label_texts(phone).has("Production · No pay"), "only a business wage entry carries pay terms")
		for button in phone.find_children("", "Button", true, false):
			assert_true(not (button as Button).text.begins_with("Top up"), "no business wage, no pay action")
		phone.free()
	)

	run_case("staff_role_picker_offers_only_available_roles_and_sets_role", func():
		GameState.reset()
		GameState.state["flags"]["bizStaffTabOpen"] = true
		GameState.state["flags"]["bizOwenCultivationRole"] = true
		GameState.state["contacts"]["owen"]["recruited"] = true
		GameState.state["phoneNav"]["app"] = "bizbrief"
		var phone := PhoneScreen.new()
		phone._ready()
		_button_with_text(phone, "Staff").pressed.emit()
		EventBus.flush_now()
		_open_staff_person(phone, "owen")

		assert_true(_button_with_text(phone, "Production") == null, "production not yet available")
		_button_with_text(phone, "Cultivation").pressed.emit()
		EventBus.flush_now()
		assert_eq(Contacts.role_of("owen"), "cultivation")
		assert_true(NodeQuery.label_texts(phone).has("/ Owen"), "role change keeps the detail open")

		_button_with_text(phone, "Clear role").pressed.emit()
		EventBus.flush_now()
		assert_eq(Contacts.role_of("owen"), null)
		phone.free()
	)

	run_case("staff_pay_now_shows_only_while_owed_and_tops_up_the_float", func():
		GameState.reset()
		GameState.state["flags"]["bizStaffTabOpen"] = true
		GameState.state["contacts"]["owen"]["recruited"] = true
		Business.activate()
		EventBus.flush_now()
		GameState.state["phoneNav"]["app"] = "bizbrief"
		var phone := PhoneScreen.new()
		phone._ready()
		_button_with_text(phone, "Staff").pressed.emit()
		EventBus.flush_now()
		_open_staff_person(phone, "owen")
		assert_true(_button_with_text(phone, "Top up £120 and pay") == null)
		phone.free()

		GameState.state["business"]["wages"]["owen"]["unpaid"] = true
		GameState.state["business"]["wages"]["owen"]["owed"] = 120
		GameState.state["player"]["cash"] = 500
		phone = PhoneScreen.new()
		phone._ready()
		_button_with_text(phone, "Staff").pressed.emit()
		EventBus.flush_now()
		_open_staff_person(phone, "owen")
		_button_with_text(phone, "Top up £120 and pay").pressed.emit()
		EventBus.flush_now()
		assert_eq(GameState.state["player"]["cash"], 380)
		assert_eq(GameState.state["business"]["float"], 0, "the top-up is spent on the wage")
		assert_true(not Business.is_unpaid("owen"))
		EventBus.flush_now()
		assert_true(_button_with_text(phone, "Top up £120 and pay") == null, "button gone once paid")
		phone.free()
	)

	run_case("staff_assignments_link_lands_on_the_cultivators_procurement_controls", func():
		GameState.reset()
		GameState.state["flags"]["bizStaffTabOpen"] = true
		GameState.state["flags"]["bizOwenCultivationRole"] = true
		GameState.state["home"]["rooms"].append("veinStation")
		GameState.state["player"]["veins"] = [_brief_vein()]
		GameState.state["contacts"]["owen"]["recruited"] = true
		Contacts.set_role("owen", "cultivation")
		EventBus.flush_now()
		Rooms.assign_vein("owen", "v1")
		EventBus.flush_now()
		GameState.state["phoneNav"]["app"] = "bizbrief"
		var phone := PhoneScreen.new()
		phone._ready()
		_button_with_text(phone, "Staff").pressed.emit()
		EventBus.flush_now()
		_open_staff_person(phone, "owen")
		assert_true(NodeQuery.label_texts(phone).has("1 vein assigned"))
		(phone.find_child("StaffAssignmentsLink", true, false) as Button).pressed.emit()
		EventBus.flush_now()
		assert_true(NodeQuery.label_texts(phone).has("/ Procurement"), "opens the Procurement page")
		var section := phone.find_child("Cultivator_owen", true, false)
		assert_true(section != null, "Owen's procurement controls are on the page")
		assert_true(_button_with_text(section, "Unassign") != null)
		phone.free()
	)

	run_case("staff_pending_poach_decision_lives_on_the_persons_detail", func():
		GameState.reset()
		GameState.state["world"]["day"] = 9
		Business.activate()
		EventBus.flush_now()
		GameState.state["flags"]["bizStaffTabOpen"] = true
		GameState.state["flags"]["bizA1JamesJoined"] = true
		GameState.state["home"]["rooms"] = ["veinStation", "lab"]
		GameState.state["business"]["float"] = 5000
		Hiring.hire("priya")
		EventBus.flush_now()
		var faction_id: String = GameState.state["factions"].keys()[0]
		GameState.state["hiring"]["poach"]["priya"] = { "attempts": 1, "pending": { "factionId": faction_id, "offer": 999, "expiresDay": 11 } }
		GameState.state["phoneNav"]["app"] = "bizbrief"
		var phone := PhoneScreen.new()
		phone._ready()
		_button_with_text(phone, "Staff").pressed.emit()
		EventBus.flush_now()
		assert_true(NodeQuery.label_texts(phone.find_child("StaffRow_priya", true, false)).has("OFFER"))
		assert_true(phone.find_child("PoachMatch", true, false) == null, "decision is on the detail, not the roster")
		_open_staff_person(phone, "priya")
		assert_true(phone.find_child("BizBriefPoach_priya", true, false) != null)
		(phone.find_child("PoachMatch", true, false) as Button).pressed.emit()
		EventBus.flush_now()
		assert_eq(GameState.state["business"]["wages"]["priya"]["weekly"], 999)
		assert_true(Hiring.pending_poach("priya").is_empty())
		EventBus.flush_now()
		assert_true(phone.find_child("PoachMatch", true, false) == null, "resolved decision leaves the detail")
		phone.free()
	)

	run_case("today_wage_row_opens_the_persons_wage_decision_and_clears_when_paid", func():
		GameState.reset()
		Business.activate()
		EventBus.flush_now()
		GameState.state["flags"]["bizStaffTabOpen"] = true
		GameState.state["contacts"]["owen"]["recruited"] = true
		var wage: Dictionary = GameState.state["business"]["wages"]["owen"]
		wage["owed"] = 214
		wage["unpaid"] = true
		wage["promptPending"] = true
		GameState.state["player"]["cash"] = 100
		GameState.state["phoneNav"]["app"] = "bizbrief"
		var phone := PhoneScreen.new()
		phone._ready()
		assert_true(phone.find_child("BizBriefWagePrompt_owen", true, false) == null, "no duplicate card below Today")
		var today: Node = phone.find_child("BizBriefToday", true, false)
		assert_true(today.find_child("TodayRow_wages_owen", true, false) != null, "the decision sits in Today")
		_button_with_text(phone.find_child("TodayRow_wages_owen", true, false), "Answer").pressed.emit()
		EventBus.flush_now()
		var prompt: Node = phone.find_child("BizBriefWagePrompt_owen", true, false)
		assert_true(prompt != null, "the row opens Owen's detail with the decision")
		assert_true(NodeQuery.label_texts(phone).has("/ Owen"))
		assert_true(_button_with_text(prompt, "Yes").disabled, "Yes keeps its cash check")
		assert_true(NodeQuery.label_texts(prompt).has("Not enough cash."))
		_button_with_text(prompt, "No").pressed.emit()
		EventBus.flush_now()
		assert_true(phone.find_child("BizBriefWagePrompt_owen", true, false) == null, "No resolves the prompt")
		assert_eq(DailyBrief.items().filter(func(r): return r["kind"] == "wages").size(), 1, "still owed: one row remains")
		GameState.state["player"]["cash"] = 1000
		phone._refresh()
		_button_with_text(phone, "Top up £214 and pay").pressed.emit()
		EventBus.flush_now()
		assert_eq(Business.owed("owen"), 0)
		_button_with_text(phone, "Brief").pressed.emit()
		EventBus.flush_now()
		assert_true(phone.find_child("TodayRow_wages_owen", true, false) == null, "paid wages leave Today")
		phone.free()
	)

	run_case("today_poach_row_opens_the_persons_match_or_let_go_decision", func():
		for answer in ["PoachMatch", "PoachLetGo"]:
			GameState.reset()
			GameState.state["world"]["day"] = 9
			Business.activate()
			EventBus.flush_now()
			GameState.state["flags"]["bizStaffTabOpen"] = true
			GameState.state["home"]["rooms"] = ["veinStation", "lab"]
			GameState.state["business"]["float"] = 5000
			Hiring.hire("priya")
			EventBus.flush_now()
			var faction_id: String = GameState.state["factions"].keys()[0]
			GameState.state["hiring"]["poach"]["priya"] = { "attempts": 1, "pending": { "factionId": faction_id, "offer": 999, "expiresDay": 11 } }
			var badge := DailyBrief.badge_count()
			EventBus.flush_now()
			GameState.state["phoneNav"]["app"] = "bizbrief"
			var phone := PhoneScreen.new()
			phone._ready()
			assert_true(phone.find_child("BizBriefPoach_priya", true, false) == null, "no duplicate card below Today")
			var row: Node = phone.find_child("BizBriefToday", true, false).find_child("TodayRow_poach_priya", true, false)
			assert_true(row != null, "the offer sits in Today")
			assert_true(phone.find_child("TodayTier_urgent", true, false) != null)
			_button_with_text(row, GameData.DAILY_BRIEF["rows"]["poach"]["actionLabel"]).pressed.emit()
			EventBus.flush_now()
			assert_true(phone.find_child("BizBriefPoach_priya", true, false) != null, "the row opens Priya's decision")
			(phone.find_child(answer, true, false) as Button).pressed.emit()
			EventBus.flush_now()
			assert_true(Hiring.pending_poach("priya").is_empty(), "%s resolves the offer" % answer)
			assert_eq(DailyBrief.badge_count(), badge - 1, "badge follows Urgent + Story")
			_button_with_text(phone, "Brief").pressed.emit()
			EventBus.flush_now()
			assert_true(phone.find_child("TodayRow_poach_priya", true, false) == null, "resolved offer leaves Today")
			phone.free()
	)

	run_case("with_staff_locked_today_decision_rows_land_on_their_brief_cards", func():
		GameState.reset()
		Business.activate()
		EventBus.flush_now()
		GameState.state["flags"]["bizStaffTabOpen"] = false
		var wage: Dictionary = GameState.state["business"]["wages"]["owen"]
		wage["owed"] = 214
		wage["unpaid"] = true
		wage["promptPending"] = true
		GameState.state["phoneNav"]["app"] = "bizbrief"
		var phone := PhoneScreen.new()
		phone._ready()
		var prompt: Node = phone.find_child("BizBriefWagePrompt_owen", true, false)
		assert_true(prompt != null, "locked Staff keeps the decision reachable on Brief")
		_button_with_text(phone.find_child("TodayRow_wages_owen", true, false), "Answer").pressed.emit()
		EventBus.flush_now()
		assert_true(_button_with_text(phone, "Brief").disabled, "stays on Brief")
		assert_true(_button_with_text(phone, "Staff") == null, "Staff stays locked")
		assert_true(phone.find_child("BizBriefWagePrompt_owen", true, false) != null)
		phone.free()
	)

	run_case("brief_shows_player_shares_with_week_on_week_moves", func():
		GameState.reset()
		GameState.state["world"]["day"] = 1
		Shares.record_ore("player", "time", 1)
		EventBus.flush_now()
		Shares.record_ore("guild", "time", 1)
		EventBus.flush_now()
		GameState.state["world"]["day"] = 8
		Shares.record_ore("player", "time", 1)
		EventBus.flush_now()
		Shares.record_ore("guild", "time", 3)
		EventBus.flush_now()
		Shares.record_craft("player", { "life": 2 })
		EventBus.flush_now()
		GameState.state["phoneNav"]["app"] = "bizbrief"
		var phone := PhoneScreen.new()
		phone._ready()
		assert_true(not NodeQuery.label_texts(phone).has("Your share of London"), "shares live on Market position, not Brief")
		_open_brief_page(phone, "market")
		var texts := NodeQuery.label_texts(phone)
		for expected in ["Your share of London", "Last %d days · ▲▼ vs the %d before" % [GameData.SHARES_WINDOW_DAYS, GameData.SHARES_WINDOW_DAYS], "Ore 25% ▼", "Crafting 100% ▲", "Crafting 0%"]:
			assert_true(texts.has(expected), "missing %s" % expected)
		assert_eq(_label_with_text(phone, "Ore 25% ▼").get_theme_color("font_color"), PriceMove.colour(-1, Color.WHITE))
		phone.free()
	)

	run_case("brief_shows_supplier_share_per_faction_delivered_to", func():
		GameState.reset()
		Shares.record_delivery("guild", 3)
		EventBus.flush_now()
		Shares.record_delivery("collective", 1)
		EventBus.flush_now()
		Shares.record_london_buy("guild", 9)
		EventBus.flush_now()
		GameState.state["phoneNav"]["app"] = "bizbrief"
		var phone := PhoneScreen.new()
		phone._ready()
		_open_brief_page(phone, "market")
		var texts := NodeQuery.label_texts(phone)
		assert_true(texts.has(GameData.FACTIONS["guild"]["shortName"]), "delivered-to faction listed")
		assert_true(texts.has("75% of your deliveries · 25% of their intake"), "guild reads A and B")
		assert_true(texts.has("25% of your deliveries · 100% of their intake"), "collective reads A and B")
		assert_true(not texts.has(GameData.FACTIONS["firm"]["shortName"]), "undelivered faction omitted")
		phone.free()
	)

	run_case("market_position_quiet_groups_are_single_lines_not_empty_cards", func():
		GameState.reset()
		GameState.state["phoneNav"]["app"] = "bizbrief"
		var phone := PhoneScreen.new()
		phone._ready()
		assert_true(_row_texts(phone, "market").has("No rival moves · not at war"))
		_open_brief_page(phone, "market")
		var texts := NodeQuery.label_texts(phone)
		for expected in ["/ Market position", "Moves against you", "War", "Your share of London", "Supplier share",
				"Nobody has moved against you.", "Not at war · weariness 0 / 100",
				"No contract deliveries in the last %d days." % GameData.SHARES_WINDOW_DAYS]:
			assert_true(texts.has(expected), "missing %s" % expected)
		for card in ["MarketMoves", "MarketWar", "MarketSupplierShare"]:
			assert_true(phone.find_child(card, true, false) == null, "quiet %s has no card" % card)
		assert_true(phone.find_child("MarketLondonShare", true, false) != null, "London share always reads")
		phone.free()
	)

	run_case("market_position_lists_moves_and_wars_and_back_returns_to_brief", func():
		for pot_active in [false, true]:
			GameState.reset()
			GameState.state["world"]["day"] = 20
			if pot_active:
				Business.activate()
				EventBus.flush_now()
			FactionAI.log_activity("guild", "Undercut your buyers.", { "target": Shares.PLAYER })
			EventBus.flush_now()
			GameState.state["factionWar"]["wars"] = [{ "parties": [Shares.PLAYER, "conclave"], "startDay": 12, "lastHostileDay": 19, "weariness": { Shares.PLAYER: 0.0, "conclave": 0.0 } }]
			GameState.state["factionWar"]["weariness"][Shares.PLAYER] = 40.0
			GameState.state["phoneNav"]["app"] = "bizbrief"
			var phone := PhoneScreen.new()
			phone._ready()
			assert_true(_row_texts(phone, "market").has("1 move against you · At war with %s" % GameData.FACTIONS["conclave"]["shortName"]), "row status (pot %s)" % pot_active)
			assert_true(phone.find_child("MarketMoves", true, false) == null, "moves not on Brief")
			_open_brief_page(phone, "market")
			assert_true(phone.find_child("BizBriefToday", true, false) == null, "the page replaces Today")
			var moves := NodeQuery.label_texts(phone.find_child("MarketMoves", true, false))
			assert_true(moves.has("%s · %s: Undercut your buyers." % [Calendar.format_day(20), GameData.FACTIONS["guild"]["shortName"]]))
			var war := NodeQuery.label_texts(phone.find_child("MarketWar", true, false))
			for expected in ["40 / 100", "At war with %s · since %s" % [GameData.FACTIONS["conclave"]["shortName"], Calendar.format_day(12)], "Last clash %s" % Calendar.format_day(19)]:
				assert_true(war.has(expected), "missing %s" % expected)
			(phone.find_child("BriefBack", true, false) as Button).pressed.emit()
			EventBus.flush_now()
			assert_true(phone.find_child("BizBriefToday", true, false) != null, "back returns to Brief (pot %s)" % pot_active)
			phone.free()
	)

	run_case("today_caps_rows_with_more_toggle_and_routine_summary_expands", func():
		GameState.reset()
		for id in GameState.state["objectives"]:
			GameState.state["objectives"][id]["active"] = false
		var raids: Array = []
		for i in 7:
			Fixtures.seed_vein("raided%d" % i, 50)
			raids.append({ "veinId": "raided%d" % i, "siteId": "site_raided%d" % i, "outcomeType": "claim", "notificationId": "n%d" % i })
		GameState.state["world"]["pendingDefendRaids"] = raids
		Fixtures.seed_vein("eligible", 95)
		GameState.state["phoneNav"]["app"] = "bizbrief"
		var phone := PhoneScreen.new()
		phone._ready()
		var today: Node = phone.find_child("BizBriefToday", true, false)
		var cap: int = GameData.DAILY_BRIEF["rowCap"]
		assert_eq(_today_rows(today).size(), cap, "capped")
		assert_true(today.find_child("TodayRow_routine", true, false) == null, "the summary sits past the cap")
		_button_with_text(today, String(GameData.DAILY_BRIEF["moreLabel"]).format({ "n": 8 - cap })).pressed.emit()
		EventBus.flush_now()
		today = phone.find_child("BizBriefToday", true, false)
		assert_eq(_today_rows(today).size(), 8, "+N more shows the rest")
		_expand_routine(phone)
		assert_true(phone.find_child("TodayRow_development_eligible", true, false) != null, "the summary expands to its rows")
		assert_true(_button_with_text(phone.find_child("TodayRow_routine", true, false), GameData.DAILY_BRIEF["routineCollapseLabel"]) != null)
		phone.free()
	)

	run_case("today_demand_summary_expands_to_one_sell_route_per_good", func():
		GameState.reset()
		for id in GameState.state["objectives"]:
			GameState.state["objectives"][id]["active"] = false
		GameState.state["flags"]["canSellConsumables"] = true
		GameState.state["barometer"]["social"] = "festival"
		Crafting.inventory_add("blast", 1, 3)
		EventBus.flush_now()
		Crafting.inventory_add("shield", 1, 2)
		EventBus.flush_now()
		GameState.state["phoneNav"]["app"] = "bizbrief"
		var phone := PhoneScreen.new()
		phone._ready()
		assert_true(phone.find_child("TodayRow_demand_blast", true, false) == null, "goods sit behind the summary")
		var heading := phone.find_child("TodayTier_opportunity", true, false).get_child(0) as Label
		assert_true(heading.text.ends_with("· 1"), "the summary is one visible row")
		_button_with_text(phone.find_child("TodayRow_demand", true, false), GameData.DAILY_BRIEF["demandExpandLabel"]).pressed.emit()
		EventBus.flush_now()
		for recipe_key in ["blast", "shield"]:
			var row: Node = phone.find_child("TodayRow_demand_%s" % recipe_key, true, false)
			assert_true(row != null, "%s listed" % recipe_key)
			var texts := NodeQuery.label_texts(row)
			assert_true(texts.any(func(t: String): return t.find(GameData.RECIPES[recipe_key]["name"]) != -1), "names the good")
			assert_true(texts.any(func(t: String): return t.find(str(Crafting.inventory_qty(recipe_key))) != -1), "names held quantity")
		_button_with_text(phone.find_child("TodayRow_demand_shield", true, false), "Sell").pressed.emit()
		EventBus.flush_now()
		assert_eq(GameState.state["modal"]["type"], "sell_menu", "Sell opens the Trade sheet")
		assert_true(GameState.state["morningAccounts"]["briefTicks"].has("demand:shield"), "ticks that good")
		GameState.state["modal"] = null
		phone.free()
	)

	run_case("a_ticked_row_shows_done_and_fades_in_unless_reduced_motion", func():
		for reduced in [false, true]:
			GameState.reset()
			GameState.state["meta"]["reducedMotion"] = reduced
			GameState.state["home"]["pendingRaid"] = true
			DailyBrief.mark_acted("alarm:home")
			EventBus.flush_now()
			GameState.state["phoneNav"]["app"] = "bizbrief"
			var phone := PhoneScreen.new()
			phone._ready()
			var row: Control = phone.find_child("TodayRow_alarm_home", true, false)
			var done_label: String = "%s %s" % [GameData.DAILY_BRIEF["doneMark"], DailyBrief.items()[0]["label"]]
			assert_true(NodeQuery.label_texts(row).has(done_label), "the row carries the done mark")
			assert_eq(row.modulate.a, 1.0 if reduced else 0.0, "reduced motion shows the tick at once" if reduced else "a new tick fades in")
			phone.free()
	)

	run_case("routine_expansion_fades_in_unless_reduced_motion", func():
		for reduced in [false, true]:
			GameState.reset()
			GameState.state["meta"]["reducedMotion"] = reduced
			Fixtures.seed_vein("eligible", 95)
			GameState.state["phoneNav"]["app"] = "bizbrief"
			var phone := PhoneScreen.new()
			phone._ready()
			_expand_routine(phone)
			var row: Control = phone.find_child("TodayRow_development_eligible", true, false)
			assert_eq(row.modulate.a, 1.0 if reduced else 0.0, "expanded rows appear at once" if reduced else "expanded rows fade in")
			phone.free()
	)

	run_case("today_shows_the_empty_state_when_nothing_is_pressing", func():
		GameState.reset()
		for id in GameState.state["objectives"]:
			GameState.state["objectives"][id]["active"] = false
		GameState.state["phoneNav"]["app"] = "bizbrief"
		var phone := PhoneScreen.new()
		phone._ready()
		var today: Node = phone.find_child("BizBriefToday", true, false)
		assert_true(NodeQuery.label_texts(today).has(GameData.DAILY_BRIEF["emptyState"]))
		assert_eq(_today_rows(today).size(), 0)
		assert_eq(today.find_children("TodayTier_*", "", true, false).size(), 0, "no tier headings on a quiet day")
		phone.free()
	)

	run_case("today_groups_rows_under_tier_headings_in_fixed_order", func():
		GameState.reset()
		GameState.state["home"]["pendingRaid"] = true
		Fixtures.seed_vein("eligible", 95)
		var offer: Dictionary = Offers.create_offer({ "id": "t_tier_offer", "source": "scripted", "contractType": "oneOff", "request": { "kind": "ore", "type": "life", "qty": 10 } })["offer"]
		offer["expiresDay"] = int(GameState.state["world"]["day"]) + 1
		PhoneNav.open_app("bizbrief")
		EventBus.flush_now()
		var phone := PhoneScreen.new()
		phone._ready()
		var today: Node = phone.find_child("BizBriefToday", true, false)
		var order: Array = []
		for node in today.find_children("Today*_*", "", true, false):
			if String(node.name).begins_with("TodayTier_") or String(node.name).begins_with("TodayRow_"):
				order.append(String(node.name))
		var tiers := order.filter(func(n: String) -> bool: return n.begins_with("TodayTier_"))
		assert_eq(tiers, ["TodayTier_urgent", "TodayTier_story", "TodayTier_opportunity", "TodayTier_routine"], "fixed tier order")
		assert_eq(order.find("TodayRow_alarm_home"), order.find("TodayTier_urgent") + 1, "the alarm sits under Urgent")
		assert_true(order.find("TodayRow_offer_%s" % String(offer["id"]).validate_node_name()) > order.find("TodayTier_opportunity"), "the offer sits under Opportunity")
		assert_eq(order.find("TodayRow_routine"), order.find("TodayTier_routine") + 1, "the summary sits under Routine")
		var counts: Dictionary = DailyBrief.summary()["counts"]
		var urgent_label := today.find_child("TodayTier_urgent", true, false).get_child(0) as Label
		assert_eq(urgent_label.text, "%s · %d" % [String(GameData.DAILY_BRIEF["tierLabels"]["urgent"]).to_upper(), counts["urgent"]])
		assert_eq(urgent_label.get_theme_color("font_color"), BizBriefApp.SIGNAL, "Urgent heading in signal red")
		var story_label := today.find_child("TodayTier_story", true, false).get_child(0) as Label
		assert_eq(story_label.get_theme_color("font_color"), BizBriefApp.MUTED, "other headings muted")
		var row: Control = today.find_child("TodayRow_alarm_home", true, false)
		assert_eq(row.find_children("", "Button", true, false).size(), 1, "one route per row")
		assert_true(row.get_combined_minimum_size().y >= 44, "row touch target")
		phone.free()
	)

	run_case("today_offer_and_contract_routes_highlight_the_named_item", func():
		GameState.reset()
		for id in GameState.state["objectives"]:
			GameState.state["objectives"][id]["active"] = false
		var other: Dictionary = Offers.create_offer({ "id": "t_other_offer", "source": "scripted", "contractType": "oneOff", "request": { "kind": "ore", "type": "time", "qty": 5 } })["offer"]
		other["expiresDay"] = int(GameState.state["world"]["day"]) + 5
		var offer: Dictionary = Offers.create_offer({ "id": "t_named_offer", "source": "scripted", "contractType": "oneOff", "request": { "kind": "ore", "type": "life", "qty": 10 } })["offer"]
		offer["expiresDay"] = int(GameState.state["world"]["day"]) + 1
		GameState.state["phoneNav"]["app"] = "bizbrief"
		var phone := PhoneScreen.new()
		phone._ready()
		_button_with_text(phone.find_child("TodayRow_offer_%s" % String(offer["id"]).validate_node_name(), true, false), "View offer").pressed.emit()
		var named := phone.find_child("OfferCard_%s" % String(offer["id"]).validate_node_name(), true, false) as PanelContainer
		var unnamed := phone.find_child("OfferCard_%s" % String(other["id"]).validate_node_name(), true, false) as PanelContainer
		assert_eq((named.get_theme_stylebox("panel") as StyleBoxFlat).border_color, BizBriefApp.SIGNAL, "the named offer is marked")
		assert_eq((unnamed.get_theme_stylebox("panel") as StyleBoxFlat).border_color, BizBriefApp.LINE, "other offers are not")
		phone.free()

		var contract: Dictionary = Offers.accept_offer(other["id"])["contract"]
		GameState.state["phoneNav"]["app"] = "bizbrief"
		phone = PhoneScreen.new()
		phone._ready()
		_open_manage_page(phone, "sales")
		_open_sales_tab(phone, "exchange")
		_button_with_text(phone, "Brief").pressed.emit()
		EventBus.flush_now()
		_button_with_text(phone.find_child("TodayRow_%s" % ("contract:%s" % contract["id"]).validate_node_name(), true, false), "Check order").pressed.emit()
		var card := phone.find_child("ContractCard_%s" % String(contract["id"]).validate_node_name(), true, false) as PanelContainer
		assert_eq((card.get_theme_stylebox("panel") as StyleBoxFlat).border_color, BizBriefApp.SIGNAL, "the named contract is marked")
		phone.free()
	)

	run_case("manage_text_fits_the_brief_type_scale", func():
		GameState.reset()
		var created: Dictionary = Offers.create_offer({ "id": "t_scale_a", "source": "random", "contractType": "oneOff", "request": { "kind": "ore", "type": "physics", "qty": 5 } })
		Offers.create_offer({ "id": "t_scale_b", "source": "random", "contractType": "oneOff", "request": { "kind": "ore", "type": "life", "qty": 5 } })
		Offers.accept_offer(created["offer"]["id"])
		EventBus.flush_now()
		GameState.state["phoneNav"]["app"] = "bizbrief"
		var phone := PhoneScreen.new()
		phone._ready()
		_button_with_text(phone, "Manage").pressed.emit()
		EventBus.flush_now()
		_assert_type_scale(phone, "index")
		_open_manage_page(phone, "sales")
		_assert_type_scale(phone, "contracts")
		_open_sales_tab(phone, "exchange")
		_assert_type_scale(phone, "exchange")
		for page in ["production", "procurement"]:
			_button_with_text(phone, "‹ Manage").pressed.emit()
			EventBus.flush_now()
			_open_manage_page(phone, page)
			_assert_type_scale(phone, page)
		phone.free()
	)
