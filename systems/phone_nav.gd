class_name PhoneNav
extends RefCounted

# Drill-down state for the Phone tab (M1-LONDON §D4/D4.5): a home launcher
# with "apps" (messages/todo/factions/ticker), plus the Ticker's own
# drill-down into a single axis's detail view. state.phoneNav (R§2) is
# navigated only through here, same as Nav.go_to/MapNav.

const APPS: Array[String] = ["alarms", "bizbrief", "dialer", "messages", "todo", "factions", "ticker", "profile", "saveload", "settings", "notifications", "bank", "property", "lodedinnit"]

const BIZBRIEF_SHORT_PAY_VIEW := "shortPay"
# SecurityScreen's Costs tab id (SecurityScreen.TAB_COSTS).
const SECURITY_COSTS_TAB := "costs"


static func open_app(app_id: String) -> void:
	GameState.state["phoneNav"]["app"] = app_id
	GameState.state["phoneNav"]["selectedAxis"] = null
	GameState.state["phoneNav"]["selectedContactId"] = null
	GameState.state["phoneNav"]["selectedFaction"] = null
	GameState.state["phoneNav"]["confirmingNewGame"] = false
	GameState.state["phoneNav"]["bizbriefView"] = null
	EventBus.mark_changed()


static func go_home() -> void:
	GameState.state["phoneNav"]["app"] = "home"
	GameState.state["phoneNav"]["selectedAxis"] = null
	GameState.state["phoneNav"]["selectedContactId"] = null
	GameState.state["phoneNav"]["selectedFaction"] = null
	GameState.state["phoneNav"]["confirmingNewGame"] = false
	GameState.state["phoneNav"]["bizbriefView"] = null
	EventBus.mark_changed()


# Shared "route to phone home" idiom: navigate to the phone screen AND
# land on its home view, regardless of whatever app was last open.
# nav_bar.gd's own Phone-tab button skips this — it avoids the go_to()
# re-navigation/flicker when already on the phone screen.
static func route_home() -> void:
	Nav.go_to("phone")
	go_home()


static func select_axis(section: String) -> void:
	GameState.state["phoneNav"]["app"] = "ticker"
	GameState.state["phoneNav"]["selectedAxis"] = section
	EventBus.mark_changed()


# Opens one faction's Register dossier ("" = back to the directory).
static func select_faction(faction_id: String) -> void:
	GameState.state["phoneNav"]["app"] = "factions"
	GameState.state["phoneNav"]["selectedFaction"] = null if faction_id == "" else faction_id
	EventBus.mark_changed()


static func back_to_ticker() -> void:
	GameState.state["phoneNav"]["selectedAxis"] = null
	EventBus.mark_changed()


# Drills into a single conversation, same "selectedX drives a sub-view"
# pattern as select_axis()/back_to_ticker() above; Messages.mark_read()
# handles the state.messages mutation here rather than the screen. This is
# the only way a conversation is ever opened, so the staged-reveal
# presentation's "how many were already read" count is captured into
# state.phoneNav here, before mark_read() erases the read/unread distinction.
static func select_conversation(contact_id: String) -> void:
	var thread: Array = GameState.state["messages"].get(contact_id, [])
	GameState.state["phoneNav"]["app"] = "messages"
	GameState.state["phoneNav"]["selectedContactId"] = contact_id
	GameState.state["phoneNav"]["revealFromIndex"] = maxi(thread.size() - Messages.unread_count(contact_id), 0)
	Messages.clear(contact_id)
	EventBus.mark_changed()


# Where the open thread's staged reveal starts: messages before it were
# already shown. Unset (no select_conversation) means all shown.
static func reveal_from(contact_id: String) -> int:
	var thread: Array = GameState.state["messages"].get(contact_id, [])
	var seen: Variant = GameState.state["phoneNav"].get("revealFromIndex")
	return thread.size() if seen == null else clampi(int(seen), 0, thread.size())


# The open thread's messages as of now count as shown: revealFromIndex moves
# to the thread's end and the thread reads as read, so no later build,
# reload or inbox reopen replays them. No state_changed, since the Messages
# app calls it while building, as it starts revealing the new messages.
static func mark_thread_seen(contact_id: String) -> void:
	var thread: Array = GameState.state["messages"].get(contact_id, [])
	GameState.state["phoneNav"]["revealFromIndex"] = thread.size()
	for msg in thread:
		msg["read"] = true


# Pulls the open thread's reveal point back inside its thread, for a kept
# phoneNav over a restored, shorter thread (Rewind): every message still
# there was shown, and the next one to arrive reveals in stages.
static func clamp_reveal_point() -> void:
	var nav: Dictionary = GameState.state["phoneNav"]
	if nav["selectedContactId"] == null or nav.get("revealFromIndex") == null:
		return
	var thread: Array = GameState.state["messages"].get(nav["selectedContactId"], [])
	nav["revealFromIndex"] = mini(int(nav["revealFromIndex"]), thread.size())


static func back_to_messages() -> void:
	GameState.state["phoneNav"]["app"] = "messages"
	GameState.state["phoneNav"]["selectedContactId"] = null
	EventBus.mark_changed()


# BizBrief's short-pay sub-view (spec §Short-pay flow), from the Today
# card row or the shortfall notification.
static func open_short_pay() -> void:
	Nav.go_to("phone")
	open_app("bizbrief")
	GameState.state["phoneNav"]["bizbriefView"] = BIZBRIEF_SHORT_PAY_VIEW
	EventBus.mark_changed()


# The Security screen's Costs tab, from BizBrief's guard rows and the
# vein/HQ security rows; open with or without the pot or the Security Office.
static func open_guard_costs() -> void:
	GameState.state["phoneNav"]["securityTab"] = SECURITY_COSTS_TAB
	Nav.go_to("security")


# The Security tab a deep link asked for (`fallback` if none), cleared as it
# is read; no state_changed, since it is called while the screen is building.
static func take_security_tab(fallback: String) -> String:
	var tab: Variant = GameState.state["phoneNav"].get("securityTab")
	GameState.state["phoneNav"]["securityTab"] = null
	return fallback if tab == null else str(tab)


# Profile's Move Book on `owner` ("" = the player) with `move_id` expanded.
static func open_move_book(owner: String, move_id: String) -> void:
	Nav.go_to("phone")
	open_app("profile")
	GameState.state["phoneNav"]["moveBookTarget"] = { "owner": owner, "move": move_id }
	EventBus.mark_changed()


# Profile's full-screen Dial menu for `owner` ("" = the player), hosted on hq_dial.
static func open_dial(owner: String) -> void:
	GameState.state["phoneNav"]["dialOwner"] = owner
	Nav.go_to("hq_dial")


# The owner whose Dial Profile opened, or null when hq_dial is HQ's own.
static func dial_owner() -> Variant:
	return GameState.state["phoneNav"].get("dialOwner")


# Back from the Dial menu to Profile (and its Preparation focus, if editing a loadout).
static func close_dial() -> void:
	GameState.state["phoneNav"]["dialOwner"] = null
	Nav.go_to("phone")


# The pending { owner, move } target (null if none), cleared as it is read; no
# state_changed, since it is called while the Profile app is mid-build.
static func take_move_book_target() -> Variant:
	var target: Variant = GameState.state["phoneNav"].get("moveBookTarget")
	GameState.state["phoneNav"]["moveBookTarget"] = null
	return target


static func close_bizbrief_view() -> void:
	GameState.state["phoneNav"]["bizbriefView"] = null
	EventBus.mark_changed()


# Save/Load app's New Game confirm gate — no destructive action in that app
# commits on a single tap. Arming swaps the New Game button for a
# Confirm/Cancel pair; reset only happens once Confirm is tapped
# (scenes/phone_apps/saveload_app.gd's _on_confirm_new_game_pressed).
static func arm_new_game_confirm() -> void:
	GameState.state["phoneNav"]["confirmingNewGame"] = true
	EventBus.mark_changed()


static func cancel_new_game_confirm() -> void:
	GameState.state["phoneNav"]["confirmingNewGame"] = false
	EventBus.mark_changed()
