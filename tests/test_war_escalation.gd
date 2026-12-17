extends "res://tests/test_base.gd"

# R§3.1 "Establishment escalation".


static func _fresh(weariness: float) -> void:
	GameState.reset()
	GameState.state["world"]["day"] = 10
	GameState.state["factions"]["conclave"]["resources"] = 100000
	FactionAI._war()["wars"].append({ "parties": [Shares.PLAYER, "conclave"], "startDay": 10, "lastHostileDay": 10,
		"weariness": { Shares.PLAYER: 0.0, "conclave": weariness } })
	GameState.state["factionStances"]["pairs"][FactionAI.pair_key("conclave", "guild")]["stance"] = FactionAI.PARTNER
	GameState.state["factions"]["guild"]["relation"] = 10


static func _threshold() -> float:
	var cfg: Dictionary = GameData.FACTIONS["conclave"]["establishment"]["escalation"]
	return float(cfg["atPeaceFraction"]) * FactionAI.accept_peace_at("conclave")


static func _guards() -> int:
	return Muscle.counts_total(Muscle.faction_all_counts("conclave"))


func test_below_threshold_nothing_happens() -> void:
	_fresh(_threshold() - 1.0)
	var before := _guards()
	FactionAI._escalate_establishment_wars()
	assert_eq(FactionAI.at_war(Shares.PLAYER, "guild"), false)
	assert_eq(_guards(), before)


func test_partners_join_and_guards_are_hired() -> void:
	_fresh(_threshold())
	var before := _guards()
	FactionAI._escalate_establishment_wars()
	assert_eq(FactionAI.at_war(Shares.PLAYER, "guild"), true)
	assert_eq(FactionAI.player_stance("guild"), FactionAI.HOSTILE)
	assert_eq(FactionAI.at_war(Shares.PLAYER, "firm"), false, "not a partner")
	assert_eq(_guards(), before + int(GameData.FACTIONS["conclave"]["establishment"]["escalation"]["extraGuards"]))


func test_joined_partner_stays_at_war_through_rollover() -> void:
	_fresh(_threshold())
	GameState.state["factionStances"]["player"]["conclave"]["stance"] = FactionAI.HOSTILE
	FactionAI._war()["lastHostile"][FactionAI.war_key(Shares.PLAYER, "conclave")] = 10
	FactionAI.update_wars()
	assert_eq(FactionAI.at_war(Shares.PLAYER, "guild"), true, "rollover escalates")
	GameState.state["world"]["day"] += 1
	FactionAI.update_wars()
	assert_eq(FactionAI.at_war(Shares.PLAYER, "guild"), true, "still at war next day")


func test_partner_in_truce_stays_out() -> void:
	_fresh(_threshold())
	FactionAI.truces().append({ "parties": [Shares.PLAYER, "guild"], "startDay": 10, "endDay": 20, "dailyBonus": 0, "weekly": [] })
	FactionAI._escalate_establishment_wars()
	assert_eq(FactionAI.at_war(Shares.PLAYER, "guild"), false)


func test_fires_once_per_war() -> void:
	_fresh(_threshold())
	FactionAI._escalate_establishment_wars()
	var after := _guards()
	FactionAI._escalate_establishment_wars()
	assert_eq(_guards(), after)


func run() -> void:
	run_case("below_threshold_nothing_happens", test_below_threshold_nothing_happens)
	run_case("partners_join_and_guards_are_hired", test_partners_join_and_guards_are_hired)
	run_case("joined_partner_stays_at_war_through_rollover", test_joined_partner_stays_at_war_through_rollover)
	run_case("partner_in_truce_stays_out", test_partner_in_truce_stays_out)
	run_case("fires_once_per_war", test_fires_once_per_war)
