class_name KeyMembers
extends RefCounted

# Faction key members (data/factions.json keyMembers/speaker, R§3.10 "Key
# members"): the named contacts every faction move, warning, offer and gift
# goes through. Static funcs only.

const UNLOCK_FIRST_MESSAGE := "firstMessage"
const UNLOCK_QUEST := "quest"
const SEAT_SPEAKER := "speaker"
const SEAT_LIEUTENANT := "lieutenant"


static func members(faction_id: String) -> Array:
	return GameData.FACTIONS.get(faction_id, {}).get("keyMembers", [])


static func member(contact_id: String) -> Dictionary:
	for faction_id in GameData.FACTIONS.keys():
		for m in members(faction_id):
			if m["contactId"] == contact_id:
				return m
	return {}


static func faction_of(contact_id: String) -> String:
	for faction_id in GameData.FACTIONS.keys():
		for m in members(faction_id):
			if m["contactId"] == contact_id:
				return faction_id
	return ""


# The faction's initial leader (data `speaker`), or "".
static func default_leader(faction_id: String) -> String:
	return str(GameData.FACTIONS.get(faction_id, {}).get("speaker", ""))


# Key members who can lead (seat speaker or lieutenant), in data order.
static func contenders(faction_id: String) -> Array:
	return members(faction_id).filter(func(m): return m.get("seat", "") in [SEAT_SPEAKER, SEAT_LIEUTENANT])


# Hidden standing (0-100) of each contender, keyed by contact id.
static func starting_standing(faction_id: String) -> Dictionary:
	var standing := {}
	for m in contenders(faction_id):
		standing[m["contactId"]] = int(m.get("startStanding", 50))
	return standing


# The contender currently leading faction_id (state.factions[id].leader).
static func leader_of(faction_id: String) -> String:
	var faction: Dictionary = GameState.state["factions"].get(faction_id, {})
	return str(faction.get("leader", default_leader(faction_id)))


# The contact id of the key member who speaks for faction_id (its leader), or "".
static func speaker_for(faction_id: String) -> String:
	return leader_of(faction_id)


# A "quest" member speaks only once their questline has unlocked them; a
# "firstMessage" member unlocks on their first message.
static func can_speak(faction_id: String) -> bool:
	var contact_id := speaker_for(faction_id)
	var contact: Dictionary = GameState.state["contacts"].get(contact_id, {})
	if contact.is_empty():
		return false
	if contact["unlocked"]:
		return true
	return member(contact_id).get("unlock", UNLOCK_FIRST_MESSAGE) == UNLOCK_FIRST_MESSAGE


# Met, or a member whose first message is what introduces them.
static func reachable(contact_id: String) -> bool:
	var contact: Dictionary = GameState.state["contacts"].get(contact_id, {})
	return not contact.is_empty() and (contact["unlocked"] \
		or member(contact_id).get("unlock", UNLOCK_FIRST_MESSAGE) == UNLOCK_FIRST_MESSAGE)


# Unlocks a locked key member and sends their intro line, if any. No-op once
# unlocked.
static func introduce(contact_id: String) -> void:
	var contact: Dictionary = GameState.state["contacts"].get(contact_id, {})
	if contact.is_empty() or contact["unlocked"]:
		return
	contact["unlocked"] = true
	var intro: String = member(contact_id).get("intro", "")
	if intro != "":
		Messages.append(contact_id, "them", intro)
	EventBus.mark_changed()


# Sends text from faction_id's speaker, introducing them first if needed.
# A non-empty kind queues it as an actionable pending message (Messages.
# queue_pending). Returns false, sending nothing, when the speaker can't speak.
static func send(faction_id: String, text: String, kind: String = "", payload: Dictionary = {}) -> bool:
	if not can_speak(faction_id):
		return false
	var contact_id := speaker_for(faction_id)
	introduce(contact_id)
	if kind == "":
		Messages.append(contact_id, "them", text)
	else:
		Messages.queue_pending(contact_id, kind, text, payload)
	return true


# ── Standing and succession (R§3.10 "Key members") ──────────────────────
# Each contender's hidden standing moves by data weights (faction_incidents.json
# `succession.weights`); a challenger who stays `margin` above the leader for
# `days` daily ticks takes over. state.factions[id].succession =
# { challenger, days, day, from, to } (day/from/to = the last change; day −1 = none).

const ACT_HOSTILE := "hostileAct"
const ACT_PEACE := "peaceDeal"
const OUTLOOK_HAWK := "hawk"
const OUTLOOK_DOVE := "dove"


static func new_succession() -> Dictionary:
	return { "challenger": "", "days": 0, "day": -1, "from": "", "to": "" }


static func _scfg() -> Dictionary:
	return GameData.FACTION_INCIDENTS["succession"]


static func _weight(key: String) -> int:
	return int(_scfg()["weights"][key])


static func standing_of(contact_id: String) -> int:
	return int(GameState.state["factions"].get(faction_of(contact_id), {}).get("standing", {}).get(contact_id, 0))


# Moves a contender's standing, clamped 0–100. No-op for non-contenders.
static func adjust_standing(contact_id: String, delta: int) -> void:
	var standing: Dictionary = GameState.state["factions"].get(faction_of(contact_id), {}).get("standing", {})
	if standing.has(contact_id) and delta != 0:
		standing[contact_id] = clampi(int(standing[contact_id]) + delta, 0, 100)


# A favour asked by contact_id was kept or failed.
static func note_favour(contact_id: String, kept: bool) -> void:
	adjust_standing(contact_id, _weight("favourKept" if kept else "favourFailed"))


# An objective of `questline` completed: its contender (`want`) gains.
static func note_quest_step(questline: String) -> void:
	for faction_id in GameData.FACTIONS.keys():
		for m in contenders(faction_id):
			if m.get("want", "") == questline:
				adjust_standing(m["contactId"], _weight("questStep"))


# A player act toward faction_id (ACT_HOSTILE helps its hawks, ACT_PEACE its
# doves); the opposite outlook loses the same.
static func note_player_act(faction_id: String, act: String) -> void:
	if act == ACT_HOSTILE:
		GameState.state["factions"][faction_id]["gratitude"] = {}
	var favoured := OUTLOOK_HAWK if act == ACT_HOSTILE else OUTLOOK_DOVE
	for m in contenders(faction_id):
		var outlook: String = m.get("outlook", "")
		if outlook == favoured:
			adjust_standing(m["contactId"], _weight(act))
		elif outlook != "":
			adjust_standing(m["contactId"], -_weight(act))


# faction_id lost a war: its leader's standing drops.
static func note_war_loss(faction_id: String) -> void:
	adjust_standing(leader_of(faction_id), _weight("warLoss"))


# Daily step: advances each faction's challenge and installs a challenger whose
# lead has held long enough.
static func daily_tick() -> void:
	for faction_id in GameState.state["factions"].keys():
		_update_challenge(faction_id)
		_decay_gratitude(faction_id)


static func _decay_gratitude(faction_id: String) -> void:
	var gratitude: Dictionary = GameState.state["factions"][faction_id]["gratitude"]
	for contact_id in gratitude.keys():
		var left := float(gratitude[contact_id]) - float(_pcfg()["gratitudeDecay"])
		if left > 0.0:
			gratitude[contact_id] = left
		else:
			gratitude.erase(contact_id)


# ── Backing a challenger (R§3.10 "Key members") ────────────────────────
# The player funds a met, non-leading contender's campaign. One cooldown per
# faction: state.factions[id].backedDay, absent until first backed.

static func _bcfg() -> Dictionary:
	return _scfg()["backing"]


# A met contender who isn't leading.
static func backable(contact_id: String) -> bool:
	var faction_id := faction_of(contact_id)
	return faction_id != "" and contact_id != leader_of(faction_id) and _met(contact_id) \
		and contenders(faction_id).any(func(m): return m["contactId"] == contact_id)


# { ok, reason }; reason is player-facing, "" when the member isn't backable.
static func can_back(contact_id: String) -> Dictionary:
	if not backable(contact_id):
		return { "ok": false, "reason": "" }
	var cfg := _bcfg()
	var last := int(GameState.state["factions"][faction_of(contact_id)].get("backedDay", -1))
	var ready := last + int(cfg["cooldownDays"])
	if last >= 0 and int(GameState.state["world"]["day"]) < ready:
		return { "ok": false, "reason": String(cfg["cooldown"]).format({ "date": Calendar.format_day(ready) }) }
	if int(GameState.state["player"]["cash"]) < int(cfg["cost"]):
		return { "ok": false, "reason": str(cfg["noCash"]) }
	return { "ok": true, "reason": "" }


# Pays the cost and raises the contender's standing. The faction's relation
# with the player is untouched.
static func back_challenger(contact_id: String) -> Dictionary:
	var check := can_back(contact_id)
	if not check["ok"]:
		return check
	var cfg := _bcfg()
	Bank.debit(int(cfg["cost"]), String(cfg["bankLabel"]).format({ "name": Contacts.display_name(contact_id) }))
	adjust_standing(contact_id, int(cfg["standingGain"]))
	GameState.state["factions"][faction_of(contact_id)]["backedDay"] = int(GameState.state["world"]["day"])
	EventBus.mark_changed()
	return check


# The non-leader contender with the highest standing (data order on ties), or "".
static func _top_rival(faction_id: String) -> String:
	var leader := leader_of(faction_id)
	var rival := ""
	for m in contenders(faction_id):
		var id: String = m["contactId"]
		if id != leader and (rival == "" or standing_of(id) > standing_of(rival)):
			rival = id
	return rival


# Read-only view of the succession race: { leader, standings: [{ contactId,
# standing }] in data order, rival (top non-leader, or ""), gap (rival minus
# leader standing, negative while the leader is ahead), margin, daysHeld,
# daysNeeded }. daysHeld counts only while this rival still holds the margin.
static func race_summary(faction_id: String) -> Dictionary:
	var leader := leader_of(faction_id)
	var rival := _top_rival(faction_id)
	var margin := int(_scfg()["margin"])
	var gap := standing_of(rival) - standing_of(leader) if rival != "" else 0
	var succession: Dictionary = GameState.state["factions"][faction_id]["succession"]
	var counting: bool = rival != "" and gap >= margin and succession["challenger"] == rival
	return {
		"leader": leader,
		"standings": contenders(faction_id).map(func(m): return { "contactId": m["contactId"], "standing": standing_of(m["contactId"]) }),
		"rival": rival,
		"gap": gap,
		"margin": margin,
		"daysHeld": int(succession["days"]) if counting else 0,
		"daysNeeded": int(_scfg()["days"]),
	}


static func _update_challenge(faction_id: String) -> void:
	var faction: Dictionary = GameState.state["factions"][faction_id]
	var leader := leader_of(faction_id)
	var succession: Dictionary = faction["succession"]
	var standing: Dictionary = faction["standing"]
	var challenger := _top_rival(faction_id)
	if challenger == "" or int(standing[challenger]) - int(standing.get(leader, 0)) < int(_scfg()["margin"]):
		succession["challenger"] = ""
		succession["days"] = 0
		return
	if succession["challenger"] == challenger:
		succession["days"] = int(succession["days"]) + 1
	else:
		succession["challenger"] = challenger
		succession["days"] = 1
	if int(succession["days"]) >= int(_scfg()["days"]):
		faction["leader"] = challenger
		faction["succession"] = { "challenger": "", "days": 0, "day": int(GameState.state["world"]["day"]), "from": leader, "to": challenger }


# FactionAI's multiplier on a faction's aggressionPersonality: the leader's
# aggressionMult relative to the initial leader's (an unchanged faction is ×1),
# times the leader's gratitude tempering.
static func aggression_scale(faction_id: String) -> float:
	var base := float(member(default_leader(faction_id)).get("aggressionMult", 1.0))
	var current := float(member(leader_of(faction_id)).get("aggressionMult", base))
	return (current / base if base > 0.0 else 1.0) * gratitude_scale(faction_id)


# state.factions[id].gratitude = { contactId: handovers still remembered }.
# The leader's gratitudeMult per remembered handover, floored at gratitudeFloor.
static func gratitude_scale(faction_id: String) -> float:
	var owed := float(GameState.state["factions"][faction_id]["gratitude"].get(leader_of(faction_id), 0.0))
	return maxf(pow(float(_pcfg()["gratitudeMult"]), owed), float(_pcfg()["gratitudeFloor"]))


# How far the leader's relationBaseline sits from the initial leader's.
static func baseline_shift(faction_id: String) -> int:
	var base := int(member(default_leader(faction_id)).get("relationBaseline", 0))
	return int(member(leader_of(faction_id)).get("relationBaseline", base)) - base


# ── Inside man (R§3.10 "Key members") ───────────────────────────────────
# warns of its planned moves, opens a back channel for truce talks and
# leaks intel on its own faction to the player.
# warns of its planned moves, opens a back channel for truce talks and
# discounts its shop; a neglected member may leak the player's affairs to a rival.

static func _pcfg() -> Dictionary:
	return GameData.FACTION_INCIDENTS["personal"]


static func personal_relation(contact_id: String) -> int:
	return int(GameState.state["contacts"].get(contact_id, {}).get("relation", 0))


static func _met(contact_id: String) -> bool:
	return bool(GameState.state["contacts"].get(contact_id, {}).get("unlocked", false))


# The closest unlocked member of faction_id at personal relation ≥ insideManAt
# while the faction's player relation is below its warning line, or "".
static func inside_man(faction_id: String) -> String:
	if not GameState.state["factions"].has(faction_id):
		return ""
	if int(GameState.state["factions"][faction_id]["relation"]) >= FactionAI.warning_line(faction_id):
		return ""
	var best := ""
	for m in members(faction_id):
		var id: String = m["contactId"]
		if _met(id) and personal_relation(id) >= int(_pcfg()["insideManAt"]):
			if best == "" or personal_relation(id) > personal_relation(best):
				best = id
	return best


static func _warned_recently(contact_id: String, key: String) -> bool:
	var warned: Dictionary = GameState.state["partners"]["warned"]
	var last := int(warned.get(contact_id, {}).get(key, -1))
	return last >= 0 and int(GameState.state["world"]["day"]) - last < int(_pcfg()["repeatDays"])


static func _mark_warned(contact_id: String, key: String) -> void:
	var warned: Dictionary = GameState.state["partners"]["warned"]
	if not warned.has(contact_id):
		warned[contact_id] = {}
	warned[contact_id][key] = int(GameState.state["world"]["day"])


# Each faction's inside man warns of the soonest move it plans against the
# player within horizonDays, and mentions the back channel while at war.
static func inside_man_tick() -> void:
	var cfg: Dictionary = _pcfg()
	var plans := FactionAI.planned_moves(int(cfg["horizonDays"])).filter(func(p: Dictionary) -> bool:
		return p["targetId"] == Shares.PLAYER and p["move"] != FactionAI.PLAN_WARNING)
	for faction_id in GameData.FACTIONS.keys():
		var contact_id := inside_man(faction_id)
		if contact_id == "":
			continue
		for plan in plans:
			if plan["factionId"] != faction_id or _warned_recently(contact_id, "warn"):
				continue
			Messages.append(contact_id, "them", cfg["lines"][faction_id]["warn"] % [NetworkHandler.move_label(plan), NetworkHandler.when_text(int(plan["day"]))])
			_mark_warned(contact_id, "warn")
		if FactionAI.at_war(Shares.PLAYER, faction_id) and not _warned_recently(contact_id, "truce"):
			Messages.append(contact_id, "them", cfg["lines"][faction_id]["truce"])
			_mark_warned(contact_id, "truce")
		if Rng.chance(float(cfg["leakChance"])):
			Intel.raise(Shares.PLAYER, faction_id, int(cfg["leakAmount"]))
			Messages.append(contact_id, "them", cfg["leakLine"])


# ── Secret offers (R§3.10 "Key members") ────────────────────────────────
# A contender close to the player who trails their faction's leader may
# secretly hand over a prize, better as they get closer: a tip revealing the
# faction's stockpile, a share of its ore and items, one of its veins, or (hawks)
# word that a named vein is thinly watched. They stay in their faction; accepting shifts standing toward the offerer.
# A quest offer (data `questOffers`) is a job instead: the prize and shifts come
# only when its event is played through.

const PRIZE_VEIN := "vein"
const PRIZE_GOODS := "goods"
const PRIZE_TIP := "tip"
const PRIZE_VEIN_INTEL := "veinIntel"


# Offerer is a met, non-leading contender, standing below the leader's, with a
# prize they are close enough to the player to hand over.
static func can_offer(contact_id: String) -> bool:
	var m := member(contact_id)
	if m.is_empty() or not m.get("seat", "") in [SEAT_SPEAKER, SEAT_LIEUTENANT] or not _met(contact_id):
		return false
	var faction_id := faction_of(contact_id)
	var leader := leader_of(faction_id)
	if leader == contact_id:
		return false
	if standing_of(contact_id) >= standing_of(leader):
		return false
	if active_job(contact_id) != "":
		return false
	return job_offer(contact_id) != "" or offer_prize(contact_id) != ""


# The prize this member would hand over: the best of their `offerPrizes`
# (listed worst first) that their personal relation has unlocked (`offerTiers`)
# and the faction can currently supply, "" when none.
static func offer_prize(contact_id: String) -> String:
	var faction_id := faction_of(contact_id)
	var relation := personal_relation(contact_id)
	var kinds: Array = member(contact_id).get("offerPrizes", [])
	for i in range(kinds.size() - 1, -1, -1):
		if relation >= int(_pcfg()["offerTiers"][kinds[i]]) and _prize_available(faction_id, kinds[i]):
			return kinds[i]
	return ""


# The offer card's event context: { offerer, pitch, stakes, job }. pitch and
# stakes are "" when the member cannot offer; job is true for a quest offer.
static func offer_context(contact_id: String) -> Dictionary:
	var out := { "offerer": Contacts.display_name(contact_id), "pitch": "", "stakes": "", "job": false }
	if not can_offer(contact_id):
		return out
	var lines: Dictionary = GameData.FACTION_INCIDENTS["offerLines"][contact_id]
	var job := job_offer(contact_id)
	var prize := offer_prize(contact_id)
	var names := { "leader": Contacts.display_name(leader_of(faction_of(contact_id))), "vein": "" }
	if job == "" and prize == PRIZE_VEIN_INTEL:
		var vein: Dictionary = Raiding.weaken_target(faction_of(contact_id))
		names["vein"] = "%s, %s" % [vein["location"], GameData.DISTRICTS[vein["district"]]["name"]]
	out["job"] = job != ""
	out["pitch"] = String(_quests()[job]["pitch"] if job != "" else lines[prize]).format(names)
	out["stakes"] = String(lines["stakes"]).format(names)
	return out


static func _prize_available(faction_id: String, kind: String) -> bool:
	match kind:
		PRIZE_VEIN:
			return not Sites.sites_with_faction_vein(faction_id).is_empty()
		PRIZE_GOODS:
			return _goods_qty(faction_id) > 0
		PRIZE_TIP:
			return Raiding.stockpile_district(faction_id) != "" and not Raiding.can_raid_stockpile(faction_id)
		PRIZE_VEIN_INTEL:
			return not Raiding.weaken_target(faction_id).is_empty()
	return false


# Units the goods prize would move (floor(offerGoodsShare × held) per line).
static func _goods_qty(faction_id: String) -> int:
	var share := float(_pcfg()["offerGoodsShare"])
	var holdings: Dictionary = GameState.state["factions"][faction_id]["holdings"]
	var total := 0
	for ore_type in holdings["ore"].keys():
		total += floori(float(FactionSim.ore_held(faction_id, ore_type)) * share)
	for recipe_key in holdings["items"].keys():
		total += floori(float(FactionSim.item_held(faction_id, recipe_key)) * share)
	return total


# Takes the member's offer: a quest offer starts its job, any other hands over
# the prize now. False when they can't offer.
static func accept_offer(contact_id: String) -> bool:
	if not can_offer(contact_id):
		return false
	var job := job_offer(contact_id)
	if job != "":
		_start_job(job)
	else:
		_give_prize(contact_id, offer_prize(contact_id))
		_reward_help(contact_id)
	EventBus.mark_changed()
	return true


static func _give_prize(contact_id: String, prize: String) -> void:
	var faction_id := faction_of(contact_id)
	match prize:
		PRIZE_VEIN:
			var site: Dictionary = Sites.sites_with_faction_vein(faction_id)[0]
			VeinTrade.transfer_from_faction(site["factionVein"]["id"], faction_id)
		PRIZE_GOODS:
			Raiding.transfer_holdings_share_to_player(faction_id, float(_pcfg()["offerGoodsShare"]))
		PRIZE_VEIN_INTEL:
			Raiding.weaken_vein(Raiding.weaken_target(faction_id))
		PRIZE_TIP:
			Intel.raise(Shares.PLAYER, faction_id, maxi(0, Intel.level_at(Intel.STOCKPILE_LOCATION) - Intel.meter(Shares.PLAYER, faction_id)))


# The player helped contact_id: their personal relation and standing rise, the
# leader's standing falls, and the gratitude is remembered.
static func _reward_help(contact_id: String) -> void:
	var faction_id := faction_of(contact_id)
	var cfg := _pcfg()
	Contacts.award_relation(contact_id, int(cfg["offerPersonalGain"]))
	adjust_standing(contact_id, int(cfg["offerStandingGain"]))
	if leader_of(faction_id) != contact_id:
		adjust_standing(leader_of(faction_id), -int(cfg["offerLeaderLoss"]))
	var gratitude: Dictionary = GameState.state["factions"][faction_id]["gratitude"]
	gratitude[contact_id] = float(gratitude.get(contact_id, 0.0)) + 1.0


# ── Quest offers (R§3.10 "Key members") ────────────────────────────────
# data `questOffers` = { id: { offerer, objective, eventId, reward, foundOut,
# pitch, message, done, foundOutLine } }. The objective's activateFlag marks the
# job taken and its completeFlag marks it done.

static func _quests() -> Dictionary:
	return GameData.FACTION_INCIDENTS["questOffers"]


static func _job_flag(job_id: String, which: String) -> String:
	return str(GameData.OBJECTIVES[_quests()[job_id]["objective"]][which])


static func _job_taken(job_id: String) -> bool:
	return bool(GameState.state["flags"].get(_job_flag(job_id, "activateFlag"), false))


static func _job_done(job_id: String) -> bool:
	return bool(GameState.state["flags"].get(_job_flag(job_id, "completeFlag"), false))


# The first job contact_id has yet to give whose reward tier is unlocked and
# whose reward the faction can currently supply, or "".
static func job_offer(contact_id: String) -> String:
	var faction_id := faction_of(contact_id)
	for job_id in _quests():
		var job: Dictionary = _quests()[job_id]
		if job["offerer"] == contact_id and not _job_taken(job_id) \
				and personal_relation(contact_id) >= int(_pcfg()["offerTiers"][job["reward"]]) \
				and _prize_available(faction_id, job["reward"]):
			return job_id
	return ""


# The job taken from contact_id and not yet done, or "".
static func active_job(contact_id: String) -> String:
	for job_id in _quests():
		if _quests()[job_id]["offerer"] == contact_id and _job_taken(job_id) and not _job_done(job_id):
			return job_id
	return ""


static func _start_job(job_id: String) -> void:
	var job: Dictionary = _quests()[job_id]
	GameState.state["flags"][_job_flag(job_id, "activateFlag")] = true
	FactionIncidents.send_job(job["offerer"], job["eventId"], job["message"])


# The job's reward, or the best lesser one if the faction cannot supply
# it. No-op unless the job is under way.
static func complete_job(job_id: String) -> void:
	if not _quests().has(job_id) or not _job_taken(job_id) or _job_done(job_id):
		return
	var job: Dictionary = _quests()[job_id]
	var contact_id: String = job["offerer"]
	var faction_id := faction_of(contact_id)
	var kinds: Array = member(contact_id)["offerPrizes"]
	for i in range(kinds.find(job["reward"]), -1, -1):
		if _prize_available(faction_id, kinds[i]):
			_give_prize(contact_id, kinds[i])
			break
	_reward_help(contact_id)
	GameState.state["flags"][_job_flag(job_id, "completeFlag")] = true
	Messages.append(contact_id, "them", job["done"])
	EventBus.mark_changed()


# Rolls the job's found-out chance (chance < 0 = the data value). Caught: the
# offerer loses standing and the faction's relation with the player drops.
static func roll_found_out(job_id: String, chance: float = -1.0) -> bool:
	if not _quests().has(job_id):
		return false
	var job: Dictionary = _quests()[job_id]
	var found: Dictionary = job["foundOut"]
	if not Rng.chance(chance if chance >= 0.0 else float(found["chance"])):
		return false
	var contact_id: String = job["offerer"]
	adjust_standing(contact_id, -int(found["standingLoss"]))
	Factions.adjust_player_relation(faction_of(contact_id), -int(found["relationLoss"]))
	Messages.append(contact_id, "them", job["foundOutLine"])
	EventBus.mark_changed()
	return true


# Contact ids that can offer today (data order).
static func offerers() -> Array:
	var ids := []
	for faction_id in GameData.FACTIONS.keys():
		for m in contenders(faction_id):
			if can_offer(m["contactId"]):
				ids.append(m["contactId"])
	return ids
