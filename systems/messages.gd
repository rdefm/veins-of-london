class_name Messages
extends RefCounted

# Messages app's data layer. Two state trees:
#   state.messages[contactId] = [ { from: "them"|"player", text, day, read } ]
#   state.pendingMessages = [ { id, contactId, kind, payload, text } ]
#
# pendingMessages is the generic runtime-delivery road (spec §5.3): `kind` IS
# the event id start_event() is called with; resolve_pending() removes an
# entry once its action-bar button starts that event.

const CAP := 50


static func append(contact_id: String, from: String, text: String) -> void:
	var messages: Dictionary = GameState.state["messages"]
	if not messages.has(contact_id):
		messages[contact_id] = []
	var thread: Array = messages[contact_id]
	thread.append({
		"from": from,
		"text": text,
		"day": GameState.state["world"]["day"],
		# a message the player sent is trivially already "read" -- only
		# incoming ("them") messages ever carry the unread dot.
		"read": from == "player",
	})
	var nav: Dictionary = GameState.state["phoneNav"]
	while thread.size() > CAP:
		thread.remove_at(0)
		# The open thread's reveal point indexes this array, so it shifts too.
		if nav["selectedContactId"] == contact_id and nav.get("revealFromIndex") != null:
			nav["revealFromIndex"] = maxi(int(nav["revealFromIndex"]) - 1, 0)
	EventBus.mark_changed()


static func mark_read(contact_id: String) -> void:
	for msg in GameState.state["messages"].get(contact_id, []):
		msg["read"] = true
	EventBus.mark_changed()


# The Messages index row's clear: the thread read and the contact's
# notifications seen, so their queued ticker lines drop.
static func clear(contact_id: String) -> void:
	for msg in GameState.state["messages"].get(contact_id, []):
		msg["read"] = true
	Notify.dismiss_contact(contact_id)


static func can_clear(contact_id: String) -> bool:
	return has_unread(contact_id) or Notify.has_unseen_for_contact(contact_id)


static func has_unread(contact_id: String) -> bool:
	for msg in GameState.state["messages"].get(contact_id, []):
		if not msg["read"]:
			return true
	return false


# PhoneNav.select_conversation() needs the actual count, not just
# has_unread()'s bool, to work out how much of the thread predates this open.
static func unread_count(contact_id: String) -> int:
	var count := 0
	for msg in GameState.state["messages"].get(contact_id, []):
		if not msg["read"]:
			count += 1
	return count


static func has_any_unread() -> bool:
	for contact_id in GameState.state["messages"].keys():
		if has_unread(contact_id):
			return true
	return false


static func total_unread_count() -> int:
	var count := 0
	for contact_id in GameState.state["messages"].keys():
		count += unread_count(contact_id)
	return count


static func conversation_ids() -> Array[String]:
	var ids: Array[String] = []
	for contact_id in GameState.state["messages"].keys():
		ids.append(contact_id)
	return ids


static func latest_preview(contact_id: String) -> String:
	var thread: Array = GameState.state["messages"].get(contact_id, [])
	if thread.is_empty():
		return ""
	return str(thread[-1].get("text", ""))


# How long the thread's typing bubble shows before an incoming message lands:
# linear in text length from minSeconds up to maxSeconds at charsForMax
# characters, capped there (phone_home.json `typing`).
static func typing_seconds(text: String) -> float:
	var cfg: Dictionary = GameData.PHONE_HOME["typing"]
	var t := clampf(float(text.length()) / float(cfg["charsForMax"]), 0.0, 1.0)
	return lerpf(float(cfg["minSeconds"]), float(cfg["maxSeconds"]), t)


# Whether the bubble at `index`, revealed in a pass starting at `start_index`,
# gets a typing bubble first: only an incoming message following a player
# message sent earlier in the same pass (ui-vision.md §10 Messages row).
# Messages already waiting when the thread opens render at once.
static func shows_typing(thread: Array, start_index: int, index: int) -> bool:
	if thread[index]["from"] == "player":
		return false
	for j in range(start_index, index):
		if thread[j]["from"] == "player":
			return true
	return false


static func queue_pending(contact_id: String, kind: String, text: String, payload: Dictionary = {}) -> void:
	append(contact_id, "them", text)
	var id := str(Time.get_ticks_usec()) + str(Rng.randi_range(1000, 999999))
	GameState.state["pendingMessages"].append({
		"id": id, "contactId": contact_id, "kind": kind, "payload": payload, "text": text,
	})
	EventBus.mark_changed()


static func pending_for(contact_id: String) -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	for entry in GameState.state["pendingMessages"]:
		if entry["contactId"] == contact_id:
			entries.append(entry)
	return entries


static func resolve_pending(id: String) -> void:
	var pending: Array = GameState.state["pendingMessages"]
	for i in range(pending.size()):
		if pending[i]["id"] == id:
			pending.remove_at(i)
			EventBus.mark_changed()
			return
