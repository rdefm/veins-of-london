extends "res://tests/test_base.gd"


func run() -> void:
	run_case("get_or_computes_live_while_closed", func():
		TickMemo.clear()
		var calls := [0]
		var fn := func() -> int:
			calls[0] += 1
			return calls[0]
		assert_eq(TickMemo.get_or("t|k", fn), 1, "first")
		assert_eq(TickMemo.get_or("t|k", fn), 2, "no caching outside a scope")
		assert_true(TickMemo.is_empty(), "nothing stored")
	)

	run_case("open_scope_caches_and_close_empties", func():
		var calls := [0]
		var fn := func() -> int:
			calls[0] += 1
			return calls[0]
		TickMemo.open("t")
		assert_eq(TickMemo.get_or("t|k", fn), 1, "computed")
		assert_eq(TickMemo.get_or("t|k", fn), 1, "cached")
		TickMemo.close("t")
		assert_true(TickMemo.is_empty(), "empty after close")
	)

	run_case("trade_leaves_memo_empty", func():
		GameState.reset()
		FactionSim.trade()
		assert_true(TickMemo.is_empty(), "empty after trade")
	)

	run_case("rewind_and_state_reset_clear_memo", func():
		TickMemo.open("t")
		TickMemo.get_or("t|k", func() -> int: return 1)
		GameState.reset()
		assert_true(TickMemo.is_empty(), "empty after reset")
	)
