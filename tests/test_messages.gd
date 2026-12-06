extends "res://tests/test_base.gd"

# collective1-03: unit seams for systems/messages.gd (spec §12.2's
# "pendingMessages / messages" row — append, unread, mark-read, 50-message
# cap eviction), plus the push_message/unlock_contact effect ops
# (Events._apply_one()). 84-contacts-retire-messages-tile: the conversation-
# list ordering/exclusion rule this used to cover (conversation_contact_ids())
# went with that view -- Contacts renders each contact's own card directly
# now, gated on its own unlocked flag, not a shared sorted list.

# Contacts default to only archie/james (data/constants.json) -- ticket 07
# adds the real new-shape roster. A synthetic contact injected straight
# into GameState.state["contacts"] (not GameData.CONTACTS_DEFAULTS) keeps
# these tests independent of that ticket, same reasoning test_events.gd's
# _install_choice_event() documents for synthetic events.
func _add_test_contact(contact_id: String, unlocked: bool = true) -> void:
	GameState.state["contacts"][contact_id] = { "unlocked": unlocked, "relation": 0 }


func run() -> void:
	run_case("append_marks_an_incoming_message_unread_and_a_player_message_read", func():
		GameState.reset()
		_add_test_contact("des")

		Messages.append("des", "them", "Hello.")
		Messages.append("des", "player", "Hi.")

		var thread: Array = GameState.state["messages"]["des"]
		assert_eq(thread.size(), 2, "both messages recorded")
		assert_eq(thread[0]["read"], false, "an incoming message starts unread")
		assert_eq(thread[1]["read"], true, "a player message is already read")
		assert_eq(thread[0]["day"], GameState.state["world"]["day"], "message stamped with the current day")
	)

	run_case("has_unread_and_has_any_unread_reflect_read_state", func():
		GameState.reset()
		_add_test_contact("des")
		_add_test_contact("nadia")

		assert_true(not Messages.has_unread("des"), "no messages yet -- not unread")
		assert_true(not Messages.has_any_unread(), "nothing unread anywhere yet")

		Messages.append("des", "them", "Hello.")
		assert_true(Messages.has_unread("des"), "an incoming message is unread")
		assert_true(Messages.has_any_unread(), "unread in at least one conversation")
		assert_true(not Messages.has_unread("nadia"), "unread is per-conversation")
	)

	run_case("mark_read_clears_unread_across_the_whole_conversation", func():
		GameState.reset()
		_add_test_contact("des")

		Messages.append("des", "them", "One.")
		Messages.append("des", "them", "Two.")
		Messages.mark_read("des")

		assert_true(not Messages.has_unread("des"), "mark_read clears every message in the thread")
	)

	run_case("clear_marks_the_thread_read_and_only_that_contacts_notifications_seen", func():
		GameState.reset()
		_add_test_contact("des")
		Messages.append("des", "them", "One.")
		Messages.append("owen", "them", "Two.")
		var des_note := Notify.push("Des texted.", Notify.CATEGORY_INFO, { Notify.META_CONTACT_ID: "des" })
		var owen_note := Notify.push("Owen texted.", Notify.CATEGORY_INFO, { Notify.META_CONTACT_ID: "owen" })
		var plain_note := Notify.push("Something else.")
		assert_true(Messages.can_clear("des"), "sanity: unread thread is clearable")

		Messages.clear("des")

		assert_true(not Messages.has_unread("des"), "thread read")
		assert_eq(des_note["seen"], true, "the contact's notification is seen")
		assert_eq(owen_note["seen"], false, "another contact's notification is untouched")
		assert_eq(plain_note["seen"], false, "an untagged notification is untouched")
		assert_true(Messages.has_unread("owen"), "another contact's thread is untouched")
		assert_true(not Messages.can_clear("des"), "nothing left to clear")
	)

	run_case("can_clear_is_true_for_an_unseen_contact_notification_on_a_read_thread", func():
		GameState.reset()
		Messages.append("owen", "them", "Hi.")
		Messages.mark_read("owen")
		assert_true(not Messages.can_clear("owen"), "read thread, no notification: nothing to clear")
		Notify.push("Owen texted.", Notify.CATEGORY_INFO, { Notify.META_CONTACT_ID: "owen" })
		assert_true(Messages.can_clear("owen"), "an unseen tagged notification is clearable")
	)

	run_case("append_evicts_from_the_front_once_the_50_message_cap_is_exceeded", func():
		GameState.reset()
		_add_test_contact("des")

		for i in range(55):
			Messages.append("des", "them", "Message %d" % i)

		var thread: Array = GameState.state["messages"]["des"]
		assert_eq(thread.size(), Messages.CAP, "capped at 50")
		assert_eq(thread[0]["text"], "Message 5", "the oldest 5 were evicted from the front")
		assert_eq(thread[thread.size() - 1]["text"], "Message 54", "the newest message survives")
	)

	run_case("queue_pending_appends_an_unread_message_and_a_pendingMessages_entry", func():
		GameState.reset()
		_add_test_contact("des")

		Messages.queue_pending("des", "col_a1_des_report", "Got something for you.", { "site_id": "s1" })

		var thread: Array = GameState.state["messages"]["des"]
		assert_eq(thread.size(), 1, "the text lands in the conversation")
		assert_eq(thread[0]["read"], false, "and is unread")
		assert_eq(GameState.state["pendingMessages"].size(), 1, "one pending entry queued")

		var entry: Dictionary = GameState.state["pendingMessages"][0]
		assert_eq(entry["contactId"], "des")
		assert_eq(entry["kind"], "col_a1_des_report")
		assert_eq(entry["payload"], { "site_id": "s1" })
		assert_eq(entry["text"], "Got something for you.", "the entry carries its own text, so a UI can render it without hunting the message thread")
	)

	run_case("pending_for_filters_to_the_given_contact", func():
		GameState.reset()
		_add_test_contact("des")
		_add_test_contact("nadia")

		Messages.queue_pending("des", "event_a", "A.")
		Messages.queue_pending("nadia", "event_b", "B.")

		var des_pending := Messages.pending_for("des")
		assert_eq(des_pending.size(), 1, "only des's entry")
		assert_eq(des_pending[0]["kind"], "event_a")
	)

	run_case("resolve_pending_removes_only_the_matching_entry", func():
		GameState.reset()
		_add_test_contact("des")

		Messages.queue_pending("des", "event_a", "A.")
		Messages.queue_pending("des", "event_b", "B.")
		var id_to_remove: String = GameState.state["pendingMessages"][0]["id"]

		Messages.resolve_pending(id_to_remove)

		assert_eq(GameState.state["pendingMessages"].size(), 1, "one entry removed")
		assert_eq(GameState.state["pendingMessages"][0]["kind"], "event_b", "the other entry survives")
	)

	run_case("push_message_op_appends_an_unread_text_via_Events_apply_effects", func():
		GameState.reset()
		_add_test_contact("des")

		Events.apply_effects([{ "op": "push_message", "contact": "des", "text": "The site's clean." }])

		var thread: Array = GameState.state["messages"]["des"]
		assert_eq(thread.size(), 1, "message appended")
		assert_eq(thread[0]["text"], "The site's clean.")
		assert_eq(thread[0]["from"], "them")
		assert_eq(thread[0]["read"], false, "marked unread")
	)

	run_case("unlock_contact_op_sets_contacts_id_unlocked_via_Events_apply_effects", func():
		GameState.reset()
		_add_test_contact("des", false)
		assert_eq(GameState.state["contacts"]["des"]["unlocked"], false, "sanity: starts locked")

		Events.apply_effects([{ "op": "unlock_contact", "contact": "des" }])

		assert_eq(GameState.state["contacts"]["des"]["unlocked"], true)
	)

	run_case("typing_seconds_scales_with_length_within_the_data_bounds", func():
		var cfg: Dictionary = GameData.PHONE_HOME["typing"]
		var lo: float = cfg["minSeconds"]
		var hi: float = cfg["maxSeconds"]
		var full: int = cfg["charsForMax"]

		assert_almost_eq(Messages.typing_seconds(""), lo, 0.001, "empty text waits the minimum")
		assert_almost_eq(Messages.typing_seconds("x".repeat(full)), hi, 0.001, "charsForMax waits the maximum")
		assert_almost_eq(Messages.typing_seconds("x".repeat(full * 3)), hi, 0.001, "longer text is capped at the maximum")
		var mid := Messages.typing_seconds("x".repeat(full / 2))
		assert_true(mid > lo and mid < hi, "a mid-length text falls between the bounds")
	)

	run_case("shows_typing_only_for_replies_to_a_player_message_in_the_same_pass", func():
		var thread := [
			{ "from": "them", "text": "old" },
			{ "from": "them", "text": "waiting 1" },
			{ "from": "them", "text": "waiting 2" },
			{ "from": "player", "text": "reply" },
			{ "from": "them", "text": "answer" },
			{ "from": "them", "text": "follow-up" },
		]
		assert_true(not Messages.shows_typing(thread, 1, 1), "a waiting message on open renders instantly")
		assert_true(not Messages.shows_typing(thread, 1, 2), "later waiting messages render instantly too")
		assert_true(not Messages.shows_typing(thread, 3, 3), "the player's own message never types")
		assert_true(Messages.shows_typing(thread, 3, 4), "a reply to the player's message types")
		assert_true(Messages.shows_typing(thread, 3, 5), "a second reply in the same pass types too")
		assert_true(not Messages.shows_typing(thread, 4, 4), "a reply whose player message was already shown renders instantly")
	)
