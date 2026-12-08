class_name RaidAlarms
extends RefCounted

# Read-only projection of actionable pending-defence state. The pending raid
# records remain the sole source of truth; this module gives Phone, TopBar and
# BizBrief one stable presentation/navigation contract without duplicating
# resolution state.


static func summary_rows() -> Array[Dictionary]:
	var rows := _base_rows()
	var plan := Muscle.responder_plan()
	for row in rows:
		var place: String = Muscle.POST_HOME if row["kind"] == "home" else row["veinId"]
		row["responders"] = _responder_line(plan.get(place, []).size())
	return rows


static func _responder_line(n: int) -> String:
	return "Reserve: %d responding" % n if n > 0 else "Reserve: none free"


static func _base_rows() -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	if Home.has_pending_raid():
		var notification_id: Variant = GameState.state["home"].get("pendingRaidNotificationId")
		var attacker_id := Home.pending_raid_by()
		rows.append({
			"id": "home:%s" % str(notification_id),
			"kind": "home",
			"title": "HQ" if attacker_id == "" else Home.hq_raid_text("alarmTitle", attacker_id),
			"district": "Home",
			"deadline": _deadline_label(),
			"consequence": "If undefended: carried calc may be stolen.",
		})

	for outcome in GameState.state["world"].get("pendingDefendRaids", []):
		var vein: Variant = Cultivating.find_vein(outcome.get("veinId", ""))
		if vein == null:
			continue
		var outcome_type: String = outcome.get("outcomeType", "claim")
		var consequence := "If undefended: the vein is taken."
		if outcome_type == "loot":
			var depth: int = GameData.VEIN_GROWTH["pruneHardDepth"]
			consequence = "If undefended: the vein is stripped of %s calc; growth −%d." % [Cultivating.prune_yield_range_text(vein, depth), vein["growth"] - Cultivating.prune_resulting_growth(vein, depth)]
		var notification_id: String = str(outcome.get("notificationId", ""))
		var situation_id := notification_id if not notification_id.is_empty() else "%s:%s" % [outcome.get("siteId", ""), outcome.get("veinId", "")]
		rows.append({
			"id": "vein:%s" % situation_id,
			"kind": "vein",
			"veinId": vein["id"],
			"title": "%s vein · %s" % [GameData.ORE_TYPES[vein["oreType"]]["name"], vein["location"]],
			"district": GameData.DISTRICTS[vein["district"]]["name"],
			"deadline": _deadline_label(),
			"consequence": consequence,
			"bigRaid": outcome.get("bigRaid", false),
			"ambushWarning": outcome.get("ambush", false) and ActiveEffects.prophets_breath_active(),
		})
	return rows


static func count() -> int:
	return summary_rows().size()


static func has_unresolved() -> bool:
	return count() > 0


static func defend(situation_id: String) -> bool:
	for row in summary_rows():
		if row["id"] != situation_id:
			continue
		if row["kind"] == "home":
			return Home.prepare_defend()
		return Raiding.prepare_defend(row["veinId"])
	return false


# Confirmation invokes this operation, not a captured outcome dict -- it
# re-derives the live row, so a stale/duplicate response can't resolve a
# different raid or apply a second consequence.
static func leave_undefended(situation_id: String) -> bool:
	for row in summary_rows():
		if row["id"] != situation_id or row["kind"] != "vein":
			continue
		var notification_id := situation_id.trim_prefix("vein:")
		return Raiding.leave_undefended(row["veinId"], notification_id)
	return false


static func open() -> void:
	PhoneNav.open_app("alarms")


static func _deadline_label() -> String:
	return "By end of %s" % Calendar.format_day(GameState.state["world"]["day"])
