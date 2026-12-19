extends "res://tests/test_base.gd"

const Base := preload("res://tests/test_proposals.gd")
const FACTION := "collective"


static func _relation() -> int:
	return int(GameState.state["factions"][FACTION]["relation"])


static func _propose(price: int, good_type: String = "life", weeks: int = 1) -> Dictionary:
	return Proposals.send(FACTION, "ore", good_type, 10, price, weeks)["contract"]


static func _passive() -> Dictionary:
	return Offers.sign_favour_contract("favour", FACTION, { "kind": "ore", "type": "life", "qty": 5 }, 100, 3)["contract"]


func _fill(contract: Dictionary) -> void:
	contract["delivered"][contract["request"]["type"]] = int(contract["request"]["qty"])
	var result := Contracts.settle(contract["id"])
	assert_true(result["ok"], str(result))


func run() -> void:
	run_case("a_proposal_earns_by_price_and_want", func():
		Base._setup()
		var quote := Market.quote("ore", "life")
		var cheap := floori(quote * 1.1)
		assert_eq(Proposals.relation_gain(FACTION, "ore", "life", 10, Market.line_total("ore", cheap, 10)), 3)
		assert_eq(Proposals.relation_gain(FACTION, "ore", "life", 10, Market.line_total("ore", cheap + 5, 10)), 2)
		GameState.state["factions"][FACTION]["holdings"]["ore"]["life"] = 100000
		TickMemo.clear()
		assert_eq(Proposals.relation_gain(FACTION, "ore", "life", 10, 1), 1, "unwanted")
	)

	run_case("filled_periods_raise_relation_on_own_and_passive", func():
		Base._setup()
		_fill(_propose(5))
		assert_eq(_relation(), 3)
		_fill(_passive())
		assert_eq(_relation(), 4)
		assert_eq(int(GameState.state["factionPressure"]["hits"][FACTION]["contractFilled"]), 4)
	)

	run_case("gains_cap_per_week_and_reset_on_monday", func():
		Base._setup()
		_fill(_propose(5))
		_fill(_propose(5))
		assert_eq(_relation(), 4, "capped")
		GameState.state["world"]["day"] = Calendar.next_weekday_after(int(GameState.state["world"]["day"]), 0)
		TickMemo.clear()
		_fill(_passive())
		assert_eq(_relation(), 5)
	)

	run_case("short_or_missed_costs_only_on_own_proposals", func():
		Base._setup()
		var own := _propose(5)
		own["delivered"]["life"] = 1
		Contracts.settle(own["id"])
		assert_eq(_relation(), -2, "short")
		Contracts.settle(_propose(5, "life", 2)["id"])
		assert_eq(_relation(), -4, "missed weekly")
		assert_eq(int(GameState.state["factionPressure"]["hits"][FACTION]["contractShort"]), -4)
		Base._setup()
		Contracts.settle(_passive()["id"])
		assert_eq(_relation(), 0)
	)

	run_case("cancel_takes_only_its_own_hit", func():
		Base._setup()
		Contracts.cancel(_propose(5)["id"])
		assert_eq(_relation(), -int(GameData.OFFER_COUNTERPARTY["cancelRelationHit"]))
	)

	run_case("sheet_states_gain_and_penalty", func():
		Base._setup()
		Proposals.open_sheet(FACTION, "ore", "life")
		var box := VBoxContainer.new()
		ModalRegistry.REGISTRY[Proposals.MODAL].build(box, GameState.state["modal"]["data"])
		var note := box.find_child("RelationNote", true, false) as Label
		assert_true(note.text.contains("+") and note.text.contains("−2"))
		box.free()
		Modal.close()
	)
