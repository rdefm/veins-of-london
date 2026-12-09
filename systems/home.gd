class_name Home
extends RefCounted

# Home tier/security/rooms/raid system per R§3.3. Static funcs only.
#
# Carried ore (player.orichalchum) is what a home raid risks losing; see
# combat.gd's home-raid-loss handling.


# HQ's own "alarm" security id (data/home.json) -- distinct from Cultivating.
# ALARM_UPGRADE_ID (per-vein, data/vein_alarm.json), which shares the string.
const ALARM_SECURITY_ID := "alarm"

const TENURE_RENTED := "rented"
const TENURE_OWNED := "owned"

# PROSE-REVIEW: drafted against CONTENT-GUIDE.md's tone (dry, administrative,
# one line).
const PENDING_RAID_WARNING := "Alarm's going off at HQ — someone's trying to get in. Get back there today to defend it."


static func get_home_raid_chance() -> float:
	return get_raid_chance_for_tier(GameState.state["home"]["tier"])


# Split out from get_home_raid_chance() so the Phone tab can preview a tier
# the player hasn't moved into yet.
static func get_raid_chance_for_tier(tier_id: String) -> float:
	var home: Dictionary = GameState.state["home"]
	var player: Dictionary = GameState.state["player"]
	var tier_data: Dictionary = GameData.HOME_TIERS[tier_id]
	var fx: Dictionary = Barometer.get_merged_effects()
	var raid_reduction := 0.0
	for security_id in home["security"]:
		raid_reduction += GameData.HOME_SECURITY[security_id]["raidReduction"]
	# Per-guard contribution scaled by level weight, uncapped and non-escalating.
	raid_reduction += float(GameData.MUSCLE["hqRaidReductionPerGuard"]) * Muscle.post_weight_sum(Muscle.POST_HOME)
	var total_stored: int = _sum_ore(player["orichalchum"])
	var chance: float = tier_data["raidBaseChance"] + fx.get("homeRaid", 0.0) - raid_reduction + total_stored * 0.001
	return max(0.002, chance)


# Called from time_system.gd's daily_tick. Resolves any still-pending
# alarm-defend raid before rolling a fresh attempt.
static func roll_daily_raid() -> void:
	var home: Dictionary = GameState.state["home"]
	var day: int = GameState.state["world"]["day"]

	_expire_pending_raid()

	if day - home["lastRaidDay"] < 3:
		return
	if not Rng.chance(get_home_raid_chance()):
		return

	home["lastRaidDay"] = day

	if home["security"].has(ALARM_SECURITY_ID):
		_queue_pending_raid()
	else:
		_apply_raid_loss()


# A war enemy's HQ raid (R§3.1 "HQ raid"): the home raid fought by its party
# (party { attackerId, squad }, held on home.hqRaiders until it resolves). It
# takes over an ordinary raid still pending; an HQ raid still pending lands
# undefended first. Win or lose, the attacker's intel
# on the player drops below holdings.
static func land_hq_raid(party: Dictionary) -> void:
	var home: Dictionary = GameState.state["home"]
	var faction_id := str(party["attackerId"])
	home["lastRaidDay"] = GameState.state["world"]["day"]
	if home.has("hqRaiders"):
		_expire_pending_raid()
	home["hqRaiders"] = party
	Intel.drop_below(faction_id, Shares.PLAYER, Intel.HOLDINGS)
	FactionAI.note_hostile_act(faction_id, Shares.PLAYER)
	FactionAI.log_activity(faction_id, GameData.HQ_RAID["log"], { "target": Shares.PLAYER, "move": FactionAI.MOVE_STOCKPILE_RAID })
	if home["security"].has(ALARM_SECURITY_ID):
		home["pendingRaidBy"] = faction_id
		_queue_pending_raid(hq_raid_text("warning", faction_id))
	else:
		_resolve_undefended(faction_id)
	EventBus.mark_changed()


# A data hqRaid line naming the faction.
static func hq_raid_text(line_id: String, faction_id: String) -> String:
	return String(GameData.HQ_RAID[line_id]).format({ "faction": GameData.FACTIONS[faction_id]["shortName"] })


# A raid nobody defends: the guards' repel roll, else the ore loss. A
# faction's party burns its attack kit and is named; repelled, it is injured.
static func _resolve_undefended(faction_id: String) -> void:
	if faction_id != "" and hq_raider_levels().is_empty():
		_settle_hq_raiders(false)
		return
	if faction_id != "":
		FactionSim.log_kit_burn(faction_id, "attack", "raid")
	if _guards_repel_pending_raid():
		if faction_id != "":
			Notify.push(hq_raid_text("repelled", faction_id), Notify.CATEGORY_SUCCESS)
			FactionAI.note_fight_lost(faction_id, Shares.PLAYER)
		_settle_hq_raiders(true)
		return
	if faction_id != "":
		Notify.push(hq_raid_text("got_in", faction_id), Notify.CATEGORY_DANGER)
	_lose_to(faction_id)
	_settle_hq_raiders(false)


# The landed HQ raid party's raider levels, [] when none.
static func hq_raider_levels() -> Array:
	return GameState.state["home"].get("hqRaiders", {}).get("squad", []).map(func(r: Dictionary) -> int: return int(r["level"]))


# Ends the landed HQ raid party (Muscle.faction_settle_raiders); a no-op with none.
static func _settle_hq_raiders(failed: bool, escaped: Array = []) -> void:
	var home: Dictionary = GameState.state["home"]
	if home.has("hqRaiders"):
		Muscle.faction_settle_raiders(home["hqRaiders"], failed, escaped)
		home.erase("hqRaiders")


# The faction whose squad the pending raid is, or "" for ordinary raiders.
static func pending_raid_by() -> String:
	return str(GameState.state["home"].get("pendingRaidBy", ""))


# A raid that got in; a faction's haul counts toward war weariness.
static func _lose_to(faction_id: String) -> void:
	var lost := _apply_raid_loss()
	if faction_id == "":
		return
	var value := 0.0
	for ore_type in lost:
		value += float(Market.line_total("ore", Market.quote("ore", ore_type), int(lost[ore_type])))
	FactionAI.note_loss(Shares.PLAYER, faction_id, value)


# Shared by the no-alarm immediate path and the alarm path's missed-window
# fallback (_expire_pending_raid() below).
static func _apply_raid_loss() -> Dictionary:
	var player: Dictionary = GameState.state["player"]
	var stored: Dictionary = player["orichalchum"]
	var total: int = _sum_ore(stored)
	if total <= 0:
		return {}

	var ratio: float = 0.25 if has_room("safeRoom") else 0.50
	ratio *= float(100 - Cultivating.raid_loss_cut_pct(GameState.state["home"])) / 100.0  # Deadweight
	var lost: Dictionary = {}
	for ore_type in stored.keys():
		var qty: int = stored[ore_type]
		var lose: int = int(floor(qty * ratio))
		if lose > 0:
			stored[ore_type] = qty - lose
			lost[ore_type] = lose

	var parts: Array[String] = []
	for ore_type in lost.keys():
		parts.append("%d %s" % [lost[ore_type], ore_type])
	var summary: String = ", ".join(parts) if not parts.is_empty() else "nothing"
	Notify.push("Home raided. Lost %s." % summary, Notify.CATEGORY_DANGER)
	EventBus.mark_changed()
	return lost


# The HQ ore readout's "Apply Deadweight" entry (ADR 0007): spends one
# Deadweight at `tier` and cuts HQ raid ore loss for its days.
static func apply_deadweight(tier: int) -> Dictionary:
	var home: Dictionary = GameState.state["home"]
	var result: Dictionary = Cultivating.spend_and_record_boost(home, Cultivating.DEADWEIGHT, tier)
	if not result["ok"]:
		return result
	var days: int = result["days"]
	# PROSE-REVIEW: Deadweight-on-HQ notification.
	Notify.push("Deadweight at HQ. %d day%s." % [days, "" if days == 1 else "s"], Notify.CATEGORY_SUCCESS)
	EventBus.mark_changed()
	return result


# With Alarm System installed, a raid queues a pending flag instead of
# resolving immediately; the player has until next daily_tick to Defend.
static func _queue_pending_raid(warning: String = PENDING_RAID_WARNING) -> void:
	var home: Dictionary = GameState.state["home"]
	home["pendingRaid"] = true
	var notification := Notify.push(warning, Notify.CATEGORY_WARNING, { "homeRaid": true })
	home["pendingRaidNotificationId"] = notification["id"]


# Before a missed-defend window applies raid loss, HQ's guards get a chance
# to repel it (rates shared with Raiding.guard_repel_chance()).
static func guard_repel_chance(repel_weight: float) -> float:
	return clampf(repel_weight * GameData.GUARD_REPEL_CHANCE_PER_GUARD, 0.0, GameData.GUARD_REPEL_CHANCE_CAP)


# On success, pushes a "held without you" notification distinct from a
# player-defended win (silent) and _apply_raid_loss()'s loss line. Active
# HQ guard kit raises the chance and loses one unit per active type on the
# roll, win or lose (guard-kit spec §HQ guard kit, §Not defending).
#
# PROSE-REVIEW: drafted against CONTENT-GUIDE.md's tone.
static func _guards_repel_pending_raid() -> bool:
	var responders := Muscle.claim_responders(Muscle.POST_HOME, Muscle.block_key())
	var guard_count: int = get_guard_count()
	if guard_count + responders.size() <= 0:
		return false
	var active := GuardKit.hq_active_units()
	var chance := GuardKit.repel_chance_with(guard_repel_chance(get_guard_weight_repel() + Muscle.responder_repel_weight(responders)), active)
	var used := GuardKit.spend_repel_units(GameState.state["home"].get("guardKit", {}), active)
	if not Rng.chance(chance):
		return false
	GuardKit.refill_hq(GuardKit.recipe_totals_of_list(used))
	Muscle.award_repel_xp(Muscle.POST_HOME, responders)
	var text := "Your guards caught them at HQ and saw them off before you got back. Nothing lost."
	if not used.is_empty():
		text += " They went through %s." % GuardKit.used_items_text(used)
	Notify.push(text, Notify.CATEGORY_SUCCESS)
	return true


# Resolves a still-pending raid unless the guard-repel roll above intercepts it.
static func _expire_pending_raid() -> void:
	var home: Dictionary = GameState.state["home"]
	if not home["pendingRaid"]:
		return
	var attacker := pending_raid_by()
	home["pendingRaid"] = false
	home["pendingRaidNotificationId"] = null
	home.erase("pendingRaidBy")
	_resolve_undefended(attacker)


# Scopes to HQ's currently-pending raid so a stale warning can't reactivate
# Defend once HQ is raided again.
static func is_pending_raid_notification(notification_id: String) -> bool:
	var home: Dictionary = GameState.state["home"]
	return home["pendingRaid"] and home["pendingRaidNotificationId"] == notification_id


static func has_pending_raid() -> bool:
	return GameState.state["home"]["pendingRaid"]


# Re-checks the pending flag in case the window closed between render and tap.
static func trigger_defend(ally_ids: Array = []) -> bool:
	var home: Dictionary = GameState.state["home"]
	if not home["pendingRaid"]:
		return false
	var attacker := pending_raid_by()
	home["pendingRaid"] = false
	home["pendingRaidNotificationId"] = null
	home.erase("pendingRaidBy")
	if attacker != "" and hq_raider_levels().is_empty():
		_settle_hq_raiders(false)
		return false
	Combat.start_home_alarm_defend_combat(ally_ids, attacker)
	return true


# The HQ Defend buttons' entry: parks the pending raid in preparation; it stays
# pending until Fight runs trigger_defend().
static func prepare_defend() -> bool:
	if not GameState.state["home"]["pendingRaid"]:
		return false
	CombatPrep.request(CombatPrep.KIND_HQ_DEFEND)
	return true


# Called by Combat's home_alarm_defend exit: a win costs nothing, anything
# else resolves exactly as an undefended raid. A war party's raiders are
# injured on a win, bar those who left by Wormhole (escaped_raiders).
static func resolve_defend_outcome(won: bool, attacker_id: String = "", raider_items_used: Dictionary = {}, escaped_raiders: Array = []) -> void:
	if attacker_id != "":
		FactionSim.settle_raider_kit(attacker_id, raider_items_used)
	_settle_hq_raiders(won, escaped_raiders)
	if won:
		if attacker_id != "":
			FactionAI.note_fight_lost(attacker_id, Shares.PLAYER)
		return
	if attacker_id != "":
		FactionAI.note_fight_lost(Shares.PLAYER, attacker_id)
	_lose_to(attacker_id)


# Owned-home utilities per ADR 0006: the tier's hardcoded ownedDailyCost.
static func utilities_for_tier(tier_id: String) -> int:
	return int(GameData.HOME_TIERS[tier_id]["ownedDailyCost"])


# Pre-barometer daily bill: the tier's rent if rented, its utilities if owned.
static func bill_base_for(tier_id: String, tenure: String) -> int:
	if tenure == TENURE_OWNED:
		return utilities_for_tier(tier_id)
	return int(GameData.HOME_TIERS[tier_id]["dailyCost"])


# A week's bill before barometer scaling: the per-day base × days per week.
static func weekly_bill_for(tier_id: String, tenure: String) -> int:
	return bill_base_for(tier_id, tenure) * Calendar.days_per_week()


static func weekly_bill_base() -> int:
	var home: Dictionary = GameState.state["home"]
	return weekly_bill_for(home["tier"], home["tenure"])


# The week's bill the next Monday rollover charges: weekly_bill_base() scaled
# by the barometer's dailyCost effect (ADR 0006 "Weekly ordering").
static func weekly_bill_due() -> int:
	var fx: Dictionary = Barometer.get_merged_effects()
	return GameState.round_epsilon(weekly_bill_base() * (1.0 + fx.get("dailyCost", 0.0)))


# The day whose rollover charges the next weekly bill: the next Monday after
# today (today's own Monday bill, if any, has already been charged).
static func next_bill_day() -> int:
	return Calendar.next_weekday_after(int(GameState.state["world"]["day"]), 0)


# Days left before each arrears consequence (ADR 0006 "Weekly ordering"),
# read from live state; both land on a Monday rollover. Empty when not in
# arrears. "interestInDays" is absent once interest has been charged;
# "downgradeInDays" is absent at the bedsit.
static func arrears_countdown() -> Dictionary:
	var home: Dictionary = GameState.state["home"]
	if home["arrears"] <= 0:
		return {}
	var bills: Dictionary = GameData.HOME_BILLS
	var weeks: int = home["arrearsWeeks"]
	var result := { "arrears": home["arrears"], "tier": home["tier"] }
	var interest_threshold := int(bills["interestThresholdWeeks"])
	# Interest applies at a Monday rollover that starts with arrearsWeeks ≥
	# threshold, so it has been charged once arrearsWeeks passes the threshold.
	if weeks <= interest_threshold:
		result["interestInDays"] = _days_to_monday_rollover(interest_threshold + 1 - weeks)
	# The downgrade fires at the Monday rollover that brings arrearsWeeks to its threshold.
	if get_prev_tier_id(home["tier"]) != "":
		result["downgradeInDays"] = _days_to_monday_rollover(maxi(1, int(bills["downgradeThresholdWeeks"]) - weeks))
	return result


# Days from today until the nth upcoming Monday rollover (n ≥ 1).
static func _days_to_monday_rollover(n: int) -> int:
	var day: int = GameState.state["world"]["day"]
	return Calendar.next_weekday_after(day, 0) - day + Calendar.days_per_week() * (n - 1)


# Returns the next tier up the ladder, "" at the top tier.
static func get_next_tier_id(tier_id: String) -> String:
	var order: Array = GameData.HOME_TIER_ORDER
	var index: int = order.find(tier_id)
	if index == -1 or index >= order.size() - 1:
		return ""
	return order[index + 1]


# Returns the next tier down the ladder, "" at the bedsit.
static func get_prev_tier_id(tier_id: String) -> String:
	var order: Array = GameData.HOME_TIER_ORDER
	var index: int = order.find(tier_id)
	if index <= 0:
		return ""
	return order[index - 1]


static func can_buy_tier(tier_id: String) -> bool:
	return not GameData.HOME_TIERS[tier_id]["rentOnly"]


static func buy_price(tier_id: String) -> int:
	return int(GameData.HOME_TIERS[tier_id]["buyPrice"])


# Trade-in (R§3.3 "Tier moves"): an owned home sells at its full buyPrice on
# any move; a rented one is worth nothing.
static func sale_credit() -> int:
	var home: Dictionary = GameState.state["home"]
	if home["tenure"] != TENURE_OWNED:
		return 0
	return buy_price(home["tier"])


# Cash a buy move to tier_id takes after the trade-in; negative when the
# player is paid the difference.
static func net_buy_cost(tier_id: String) -> int:
	return buy_price(tier_id) - sale_credit()


# Deposit a rented move to tier_id holds: bills.depositWeeks of its unscaled
# weekly rent (ADR 0006 "Move deposit").
static func deposit_for(tier_id: String) -> int:
	return int(GameData.HOME_BILLS["depositWeeks"]) * weekly_bill_for(tier_id, TENURE_RENTED)


# The savings goal set by the depositGoalTier flag: { tier, name, deposit,
# cash }; {} when unset, unknown, or the home is already that tier or better.
static func deposit_goal() -> Dictionary:
	var tier_id: String = GameState.state["flags"].get("depositGoalTier", "")
	var order: Array = GameData.HOME_TIER_ORDER
	var target: int = order.find(tier_id)
	if target == -1 or order.find(GameState.state["home"]["tier"]) >= target:
		return {}
	return {
		"tier": tier_id,
		"name": GameData.HOME_TIERS[tier_id]["name"],
		"deposit": deposit_for(tier_id),
		"cash": int(GameState.state["player"]["cash"]),
	}


static func deposit_goal_text(goal: Dictionary) -> String:
	return "Deposit: £%d / £%d" % [goal["cash"], goal["deposit"]]


# The rent goal gated by the rentGoal flag: { cash, bill, day } against the
# next weekly bill (weekly_bill_due() on next_bill_day()); {} when the flag is off.
static func rent_goal() -> Dictionary:
	if not GameState.state["flags"].get("rentGoal", false):
		return {}
	return {
		"cash": int(GameState.state["player"]["cash"]),
		"bill": weekly_bill_due(),
		"day": next_bill_day(),
	}


# The ToDo line, from the BizBrief rentGoal row's label (data/daily_brief.json).
static func rent_goal_text(goal: Dictionary) -> String:
	return String(GameData.DAILY_BRIEF["rows"]["rentGoal"]["label"]).format({ "cash": goal["cash"], "bill": goal["bill"] })


static func current_deposit() -> int:
	return int(GameState.state["home"].get("deposit", 0))


# Cash a rent move to tier_id takes up front: the new deposit less the sale
# credit and the held deposit, both credited first; negative when paid out.
static func net_rent_cost(tier_id: String) -> int:
	return deposit_for(tier_id) - sale_credit() - current_deposit()


# Returns the held deposit to cash, bank-logged; 0 when none is held.
static func _refund_deposit() -> int:
	var home: Dictionary = GameState.state["home"]
	var held: int = current_deposit()
	home["deposit"] = 0
	if held > 0:
		GameState.state["player"]["cash"] += held
		Bank.record(held, "Deposit returned")
	return held


# Shared tier move (ADR 0006 "Rooms move with HQ"): rooms carry over per
# room_carryover — dropped rooms lose their effects and staff, kept rooms
# above their tier's seat cap shed seats and the staff in them — and the
# half-price refund is credited. Security whose minTier is above the new tier
# is lost and the tenure is set. No other
# cash moves here — callers charge first. Returns { roomsLost, roomsKept,
# seatsLost, refund, securityLost }.
static func change_tier(new_tier_id: String, tenure: String) -> Dictionary:
	var home: Dictionary = GameState.state["home"]
	var plan: Dictionary = room_carryover(new_tier_id)
	var had_office := has_room(Muscle.SECURITY_OFFICE)
	for room_id in plan["dropped"]:
		_remove_room_effects(room_id)
	for room_id in plan["seatsLost"]:
		var seats: int = room_seats(room_id) - int(plan["seatsLost"][room_id])
		home["roomSeats"][room_id] = seats
		_unseat_over_cap(room_id, seats)
	home["rooms"] = plan["kept"].duplicate()
	var refund: int = plan["refund"]
	if refund > 0:
		GameState.state["player"]["cash"] += refund
		Bank.record(refund, "HQ room refund")

	_refund_deposit()

	var security_lost: Array = security_lost_moving_to(new_tier_id)
	for security_id in security_lost:
		home["security"].erase(security_id)

	home["tier"] = new_tier_id
	home["tenure"] = tenure
	if had_office and not has_room(Muscle.SECURITY_OFFICE):
		Muscle.on_room_lost()
	EventBus.mark_changed()
	return {
		"roomsLost": plan["dropped"], "roomsKept": plan["kept"], "seatsLost": plan["seatsLost"],
		"refund": refund, "securityLost": security_lost,
	}


# What a move to tier_id does to installed rooms (R§3.3 "Tier moves"): rooms
# whose minTier is above it drop; if more remain than its maxRooms, the most
# expensive (build cost plus bought seats) stay, earlier slot winning ties;
# kept rooms shed bought seats whose minTier is above it. Every dropped room
# or seat refunds half its price. Returns { kept: Array (slot order),
# dropped: Array, seatsLost: { roomId: int }, refund: int }.
static func room_carryover(tier_id: String) -> Dictionary:
	var rooms: Array = GameState.state["home"]["rooms"]
	var eligible: Array = []
	var dropped: Array = []
	for room_id in rooms:
		if _tier_below_min(tier_id, GameData.HOME_ROOMS[room_id]["minTier"]):
			dropped.append(room_id)
		else:
			eligible.append(room_id)

	var max_rooms: int = GameData.HOME_TIERS[tier_id]["maxRooms"]
	if eligible.size() > max_rooms:
		var ranked: Array = eligible.duplicate()
		ranked.sort_custom(func(a: String, b: String) -> bool:
			var pa := room_paid(a)
			var pb := room_paid(b)
			return pa > pb if pa != pb else rooms.find(a) < rooms.find(b))
		for room_id in ranked.slice(max_rooms):
			eligible.erase(room_id)
			dropped.append(room_id)

	var refund := 0
	for room_id in dropped:
		refund += GameState.round_epsilon(room_paid(room_id) * 0.5)
	var seats_lost := {}
	for room_id in eligible:
		var lost := 0
		var allowed := true
		for upgrade in _bought_seat_upgrades(room_id):
			allowed = allowed and not _tier_below_min(tier_id, upgrade["minTier"])
			if not allowed:
				lost += 1
				refund += GameState.round_epsilon(int(upgrade["cost"]) * 0.5)
		if lost > 0:
			seats_lost[room_id] = lost
	return { "kept": eligible, "dropped": dropped, "seatsLost": seats_lost, "refund": refund }


# What the player paid for room_id: build cost plus every bought seat upgrade.
static func room_paid(room_id: String) -> int:
	var paid: int = GameData.HOME_ROOMS[room_id]["cost"]
	for upgrade in _bought_seat_upgrades(room_id):
		paid += int(upgrade["cost"])
	return paid


# room_id's seatUpgrades entries already bought, in seat order.
static func _bought_seat_upgrades(room_id: String) -> Array:
	var bought: Array = []
	var seats := room_seats(room_id)
	for upgrade in GameData.HOME_ROOMS[room_id].get("seatUpgrades", []):
		if int(upgrade["seats"]) <= seats:
			bought.append(upgrade)
	return bought


# Unseats seated staff in room_id beyond `seats`, last listed first.
static func _unseat_over_cap(room_id: String, seats: int) -> void:
	var staff: Array = []
	for contact_id in Contacts.contacts_in_room(room_id):
		if not Contacts.holds_room_free_role(contact_id):
			staff.append(contact_id)
	while staff.size() > seats:
		Contacts.unassign_from_room(staff.pop_back())


# PROSE-REVIEW: tier-move room summary, drafted against CONTENT-GUIDE.md.
# " Left behind: Library, 1 Improved Lab seat. £3350 back at half price." or
# "" when the move kept every room and seat. Takes change_tier's result or a
# room_carryover plan (keys "roomsLost"/"dropped").
static func room_drop_text(result: Dictionary) -> String:
	var parts: Array[String] = []
	for room_id in result.get("roomsLost", result.get("dropped", [])):
		parts.append(GameData.HOME_ROOMS[room_id]["name"])
	for room_id in result["seatsLost"]:
		var n: int = result["seatsLost"][room_id]
		parts.append("%d %s seat%s" % [n, GameData.HOME_ROOMS[room_id]["name"], "" if n == 1 else "s"])
	if parts.is_empty():
		return ""
	return " Left behind: %s. £%d back at half price." % [", ".join(parts), result["refund"]]


# Installed security ids a move to
# tier_id would lose because their minTier is above it.
static func security_lost_moving_to(tier_id: String) -> Array:
	var lost: Array = []
	for security_id in GameState.state["home"]["security"]:
		if _tier_below_min(tier_id, GameData.HOME_SECURITY[security_id]["minTier"]):
			lost.append(security_id)
	return lost


static func _tier_below_min(tier_id: String, min_tier_id: String) -> bool:
	var order: Array = GameData.HOME_TIER_ORDER
	return order.find(tier_id) < order.find(min_tier_id)


# PROSE-REVIEW: tier-move notifications and refusal reasons below.
static func rent_up() -> Dictionary:
	var next_tier_id: String = get_next_tier_id(GameState.state["home"]["tier"])
	if next_tier_id == "":
		return { "ok": false, "reason": "Already at the top tier." }
	return rent_to(next_tier_id)


static func buy_up() -> Dictionary:
	var next_tier_id: String = get_next_tier_id(GameState.state["home"]["tier"])
	if next_tier_id == "":
		return { "ok": false, "reason": "Already at the top tier." }
	return buy_to(next_tier_id)


# Rents any other tier on the ladder, up or down, for a deposit; an owned home
# is sold and a held deposit returned first.
static func rent_to(tier_id: String) -> Dictionary:
	var refusal: Dictionary = _move_refusal(tier_id)
	if not refusal.is_empty():
		return refusal
	var deposit: int = deposit_for(tier_id)
	if GameState.state["player"]["cash"] < net_rent_cost(tier_id):
		return { "ok": false, "reason": "Not enough cash for the £%d deposit." % deposit }
	var moving_down: bool = _tier_below_min(tier_id, GameState.state["home"]["tier"])
	var sold_name: String = _sell_current_home()
	var moved: Dictionary = change_tier(tier_id, TENURE_RENTED)
	GameState.state["player"]["cash"] -= deposit
	GameState.state["home"]["deposit"] = deposit
	Bank.record(-deposit, "Deposit: %s" % GameData.HOME_TIERS[tier_id]["name"])
	var tier_name: String = GameData.HOME_TIERS[tier_id]["name"]
	var text: String = ("Moved down to a rented %s." if moving_down else "Signed the lease on the %s.") % tier_name
	if sold_name != "":
		text = ("Sold the %s and moved down to a rented %s." if moving_down else "Sold the %s and signed the lease on the %s.") % [sold_name, tier_name]
	Notify.push(text + room_drop_text(moved), Notify.CATEGORY_SUCCESS)
	SaveManager.autosave()
	return { "ok": true }


# Buys any other buyable tier on the ladder, up or down, at its buyPrice less
# the owned home's sale credit.
static func buy_to(tier_id: String) -> Dictionary:
	var refusal: Dictionary = _move_refusal(tier_id)
	if not refusal.is_empty():
		return refusal
	if not can_buy_tier(tier_id):
		return { "ok": false, "reason": "This place can't be bought." }
	return _buy_move(tier_id)


static func _move_refusal(tier_id: String) -> Dictionary:
	if not GameData.HOME_TIERS.has(tier_id):
		return { "ok": false, "reason": "No such place." }
	if tier_id == GameState.state["home"]["tier"]:
		return { "ok": false, "reason": "You already live here." }
	return {}


# Buys the currently rented tier outright; tier, rooms and staff are unchanged.
static func buy_out() -> Dictionary:
	var home: Dictionary = GameState.state["home"]
	var tier_id: String = home["tier"]
	if not can_buy_tier(tier_id):
		return { "ok": false, "reason": "This place can't be bought." }
	if home["tenure"] == TENURE_OWNED:
		return { "ok": false, "reason": "Already yours." }
	var price: int = buy_price(tier_id)
	var player: Dictionary = GameState.state["player"]
	if player["cash"] < price:
		return { "ok": false, "reason": "Not enough cash." }
	player["cash"] -= price
	Bank.record(-price, "HQ buy-out: %s" % GameData.HOME_TIERS[tier_id]["name"])
	home["tenure"] = TENURE_OWNED
	_refund_deposit()
	Notify.push("Bought out the %s. No more rent." % GameData.HOME_TIERS[tier_id]["name"], Notify.CATEGORY_SUCCESS)
	EventBus.mark_changed()
	SaveManager.autosave()  # R§6: autosave on purchase
	return { "ok": true }


# Voluntary one-tier move down, rented or bought (buying refused at the bedsit).
static func downgrade(tenure: String) -> Dictionary:
	var prev_tier_id: String = get_prev_tier_id(GameState.state["home"]["tier"])
	if prev_tier_id == "":
		return { "ok": false, "reason": "Nowhere lower to go." }
	return buy_to(prev_tier_id) if tenure == TENURE_OWNED else rent_to(prev_tier_id)


static func _buy_move(tier_id: String) -> Dictionary:
	var player: Dictionary = GameState.state["player"]
	var tier: Dictionary = GameData.HOME_TIERS[tier_id]
	var price: int = buy_price(tier_id)
	if player["cash"] < net_buy_cost(tier_id):
		return { "ok": false, "reason": "Not enough cash." }
	var sold_name: String = _sell_current_home()
	player["cash"] -= price
	Bank.record(-price, "HQ purchase: %s" % tier["name"])
	var moved: Dictionary = change_tier(tier_id, TENURE_OWNED)
	var text: String = "Bought the %s. The keys are yours." % tier["name"]
	if sold_name != "":
		text = "Sold the %s and bought the %s. The keys are yours." % [sold_name, tier["name"]]
	Notify.push(text + room_drop_text(moved), Notify.CATEGORY_SUCCESS)
	SaveManager.autosave()  # R§6: autosave on purchase
	return { "ok": true }


# Credits and bank-logs the owned home's sale ahead of a move; returns the
# sold tier's name, or "" when rented (nothing to sell).
static func _sell_current_home() -> String:
	var credit: int = sale_credit()
	if credit <= 0:
		return ""
	var tier_name: String = GameData.HOME_TIERS[GameState.state["home"]["tier"]]["name"]
	GameState.state["player"]["cash"] += credit
	Bank.record(credit, "HQ sale: %s" % tier_name)
	return tier_name


# One-off price of a security row, ×0.7 with securityContactUnlocked.
static func security_cost(security_id: String) -> int:
	var cost: int = GameData.HOME_SECURITY[security_id]["cost"]
	if GameState.state["flags"]["securityContactUnlocked"]:
		cost = GameState.round_epsilon(cost * 0.7)
	return cost


static func add_security(security_id: String) -> Dictionary:
	var home: Dictionary = GameState.state["home"]
	var player: Dictionary = GameState.state["player"]

	if home["security"].has(security_id):
		return { "ok": false, "reason": "Already installed." }

	var security_data: Dictionary = GameData.HOME_SECURITY[security_id]
	var order: Array = GameData.HOME_TIER_ORDER
	var current_index: int = order.find(home["tier"])
	var min_index: int = order.find(security_data["minTier"])
	if current_index < min_index:
		return { "ok": false, "reason": "Requires %s or better." % GameData.HOME_TIERS[security_data["minTier"]]["name"] }

	var cost: int = security_cost(security_id)
	if player["cash"] < cost:
		return { "ok": false, "reason": "Not enough cash." }
	player["cash"] -= cost
	Bank.record(-cost, "HQ security: %s" % security_data["name"])
	home["security"].append(security_id)
	Notify.push("Installed %s." % security_data["name"], Notify.CATEGORY_SUCCESS)

	EventBus.mark_changed()
	SaveManager.autosave()  # R§6: autosave on purchase
	return { "ok": true }


# Available guards posted at HQ.
static func get_guard_count() -> int:
	return Muscle.available_at(Muscle.POST_HOME).size()


# Σ repel weight of the available guards posted at HQ.
static func get_guard_weight_repel() -> float:
	return Muscle.post_repel_weight_sum(Muscle.POST_HOME)


# Fills the next empty selectable slot (home.rooms is in slot order, R§2).
static func add_room(room_id: String) -> Dictionary:
	return set_room_use(GameState.state["home"]["rooms"].size(), room_id)


# Selectable slot count for the current tier; the fixed bedroom is not a slot.
static func get_room_slot_count() -> int:
	return GameData.HOME_TIERS[GameState.state["home"]["tier"]]["maxRooms"]


# Room id occupying selectable slot `slot`, or "" when that slot is empty.
static func get_room_in_slot(slot: int) -> String:
	var rooms: Array = GameState.state["home"]["rooms"]
	return rooms[slot] if slot >= 0 and slot < rooms.size() else ""


# "" when set_room_use(slot, room_id) would succeed, else the reason it's
# blocked. Checked in full before set_room_use mutates anything (R§3.3).
static func room_use_block_reason(slot: int, room_id: String) -> String:
	var home: Dictionary = GameState.state["home"]
	var rooms: Array = home["rooms"]

	if home["rooms"].has(room_id):
		return "Already built."
	if slot < 0 or slot > rooms.size() or slot >= get_room_slot_count():
		return "No room slots free."

	var room_data: Dictionary = GameData.HOME_ROOMS[room_id]
	var order: Array = GameData.HOME_TIER_ORDER
	if order.find(home["tier"]) < order.find(room_data["minTier"]):
		return "Requires %s or better." % GameData.HOME_TIERS[room_data["minTier"]]["name"]

	if GameState.state["player"]["cash"] < room_data["cost"]:
		return "Not enough cash."
	return ""


# Buys room_id into selectable slot `slot` at full price. An occupied slot's
# previous use ends with no refund: its effects stop and any contact
# staffing it is unassigned (R§3.3).
static func set_room_use(slot: int, room_id: String) -> Dictionary:
	var reason := room_use_block_reason(slot, room_id)
	if reason != "":
		return { "ok": false, "reason": reason }

	var home: Dictionary = GameState.state["home"]
	var player: Dictionary = GameState.state["player"]
	var room_data: Dictionary = GameData.HOME_ROOMS[room_id]
	var cost: int = room_data["cost"]
	var old_id: String = get_room_in_slot(slot)

	player["cash"] -= cost
	Bank.record(-cost, "HQ room: %s" % room_data["name"])

	if old_id != "":
		_remove_room_effects(old_id)
		home["rooms"][slot] = room_id
	else:
		home["rooms"].append(room_id)

	if room_data["bonus"] == "body":
		var bonus_value: int = room_data["bonusValue"]
		player["hpMax"] += bonus_value
		player["hp"] = mini(player["hp"] + bonus_value, player["hpMax"])

	if old_id != "":
		Notify.push("Replaced %s with %s." % [GameData.HOME_ROOMS[old_id]["name"], room_data["name"]], Notify.CATEGORY_SUCCESS)
	else:
		Notify.push("Built %s." % room_data["name"], Notify.CATEGORY_SUCCESS)
	if room_id == Muscle.SECURITY_OFFICE:
		Muscle.on_room_bought()
	elif old_id == Muscle.SECURITY_OFFICE:
		Muscle.on_room_lost()
	BusinessQuest.maybe_trigger_partnership()  # Beat 4 needs a Workshop
	EventBus.mark_changed()
	SaveManager.autosave()  # R§6: autosave on purchase
	return { "ok": true }


# Reverses the one-time build effects of a room leaving its slot. Crafting
# and storage bonuses are read live from home.rooms, so they end on their own.
static func _remove_room_effects(room_id: String) -> void:
	var player: Dictionary = GameState.state["player"]
	var room_data: Dictionary = GameData.HOME_ROOMS[room_id]
	if room_data["bonus"] == "body":
		player["hpMax"] -= int(room_data["bonusValue"])
		player["hp"] = mini(player["hp"], player["hpMax"])
	_unseat_over_cap(room_id, free_staff_seats(room_id))
	for contact_id in Contacts.contacts_in_room(room_id):
		if Contacts.holds_room_free_role(contact_id):
			Contacts.unassign_from_room(contact_id)
	GameState.state["home"]["roomSeats"][room_id] = 1


# Staff seats room_id holds (hiring-spec §5).
static func room_seats(room_id: String) -> int:
	return int(GameState.state["home"]["roomSeats"].get(room_id, 1))


# Station-free staff seats a room's roles allow without it being built
# (hiring.json roles[*].freeSeats).
static func free_staff_seats(room_id: String) -> int:
	var total := 0
	for role_id in GameData.HIRING_ROLES:
		var role: Dictionary = GameData.HIRING_ROLES[role_id]
		if role.get("room") == room_id:
			total += int(role.get("freeSeats", 0))
	return total


# Seated staff room_id can hold: the station-free allowance plus, once
# built, its seats.
static func staff_capacity(room_id: String) -> int:
	return free_staff_seats(room_id) + (room_seats(room_id) if has_room(room_id) else 0)


# The room's next seatUpgrades entry ({ seats, cost, minTier }), or {} at max.
static func next_seat_upgrade(room_id: String) -> Dictionary:
	var target := room_seats(room_id) + 1
	for upgrade in GameData.HOME_ROOMS[room_id].get("seatUpgrades", []):
		if int(upgrade["seats"]) == target:
			return upgrade
	return {}


# "" when buy_seat_upgrade(room_id) would succeed, else the reason it's blocked.
static func seat_upgrade_block_reason(room_id: String) -> String:
	if not has_room(room_id):
		return "Not built."
	var upgrade := next_seat_upgrade(room_id)
	if upgrade.is_empty():
		return "No more seats."
	if _tier_below_min(GameState.state["home"]["tier"], upgrade["minTier"]):
		return "Requires %s or better." % GameData.HOME_TIERS[upgrade["minTier"]]["name"]
	if GameState.state["player"]["cash"] < int(upgrade["cost"]):
		return "Not enough cash."
	return ""


# Buys room_id's next seat from player cash.
static func buy_seat_upgrade(room_id: String) -> Dictionary:
	var reason := seat_upgrade_block_reason(room_id)
	if reason != "":
		return { "ok": false, "reason": reason }
	var upgrade := next_seat_upgrade(room_id)
	var cost: int = int(upgrade["cost"])
	var room_name: String = GameData.HOME_ROOMS[room_id]["name"]
	GameState.state["player"]["cash"] -= cost
	Bank.record(-cost, "HQ room seat: %s" % room_name)
	GameState.state["home"]["roomSeats"][room_id] = int(upgrade["seats"])
	# PROSE-REVIEW: drafted against CONTENT-GUIDE.md's tone.
	Notify.push("%s now seats %d." % [room_name, int(upgrade["seats"])], Notify.CATEGORY_SUCCESS)
	EventBus.mark_changed()
	SaveManager.autosave()  # R§6: autosave on purchase
	return { "ok": true }


static func get_workshop_bonus() -> float:
	var home: Dictionary = GameState.state["home"]
	var bonus := 0.0
	for room_id in home["rooms"]:
		var room_data: Dictionary = GameData.HOME_ROOMS[room_id]
		if room_data["bonus"] == "crafting":
			bonus += room_data["bonusValue"]
	return bonus


static func has_room(room_id: String) -> bool:
	return GameState.state["home"]["rooms"].has(room_id)


static func _sum_ore(ore_dict: Dictionary) -> int:
	var total := 0
	for qty in ore_dict.values():
		total += qty
	return total
