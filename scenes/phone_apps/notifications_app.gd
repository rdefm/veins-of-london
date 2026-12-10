class_name NotificationsApp
extends PhoneApp


func card_chrome() -> bool:
	return true


func state_slices() -> Array:
	return ["notifications"]


func build(content: VBoxContainer) -> void:
	content.add_child(back_button())
	content.add_child(UI.heading("Notifications"))

	var notifications: Array = GameState.state["notifications"]
	if notifications.is_empty():
		content.add_child(UI.muted_label("Nothing yet."))
	else:
		for i in range(notifications.size() - 1, -1, -1):
			content.add_child(_build_notification_row(notifications[i]))


func _build_notification_row(notification: Dictionary) -> Control:
	var c := UI.card()
	c["content"].add_child(UI.label(notification["text"]))
	if notification.has("detail"):
		c["content"].add_child(UI.muted_label(notification["detail"]))
	c["content"].add_child(UI.muted_label(Calendar.format_day(int(notification["day"]))))
	if notification.has(Notify.META_MOVE_ID):
		c["content"].add_child(UI.button("Open Move Book", func(): PhoneNav.open_move_book(notification[Notify.META_MOVE_OWNER], notification[Notify.META_MOVE_ID])))

	var vein_id: Variant = notification.get("veinId")
	if vein_id != null and Raiding.is_defend_notification_pending(notification["id"]):
		c["content"].add_child(UI.button("Defend", func(): Raiding.prepare_defend(vein_id)))
	elif notification.get("homeRaid") == true and Home.is_pending_raid_notification(notification["id"]):
		c["content"].add_child(UI.button("Defend", func(): Home.prepare_defend()))
	elif GuardUpkeep.is_pending_shortfall_notification(notification):
		c["content"].add_child(UI.button("Choose guards", func(): PhoneNav.open_short_pay()))

	return c["panel"]
