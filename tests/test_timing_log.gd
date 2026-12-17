extends "res://tests/test_base.gd"

# Prologue timing log: entries made on event start/end and fight open/exit,
# kept outside GameState.state.


func run() -> void:
	run_case("event_start_and_completion_log_one_entry", func():
		GameState.reset()
		TimingLog.clear()
		var event_id: String = GameData.EVENTS.keys()[0]
		TimingLog.begin(TimingLog.KIND_EVENT, event_id)
		assert_eq(TimingLog.entries.size(), 0, "open entry is not listed yet")
		TimingLog.end(TimingLog.KIND_EVENT, event_id)

		assert_eq(TimingLog.entries.size(), 1, "one finished entry")
		var entry: Dictionary = TimingLog.entries[0]
		assert_eq(entry["kind"], "event", "kind")
		assert_eq(entry["id"], event_id, "id")
		assert_true(float(entry["durationSec"]) >= 0.0, "duration set")
		assert_eq(entry["startDay"], GameState.state["world"]["day"], "day stamped")
		assert_true(entry.has("endBlock"), "end block stamped")
		TimingLog.clear()
	)

	run_case("start_event_then_abandon_logs_an_event_entry", func():
		GameState.reset()
		TimingLog.clear()
		var event_id: String = GameData.EVENTS.keys()[0]
		Events.start_event(event_id)
		Events.abandon()

		assert_eq(TimingLog.entries.size(), 1, "abandon closes the entry")
		assert_eq(TimingLog.entries[0]["id"], event_id, "id")
		TimingLog.clear()
	)

	run_case("fight_open_and_exit_log_a_fight_entry", func():
		GameState.reset()
		TimingLog.clear()
		Combat.start_mugging()
		assert_eq(TimingLog.entries.size(), 0, "fight still open")
		Combat.exit_combat()

		assert_eq(TimingLog.entries.size(), 1, "exit closes the entry")
		assert_eq(TimingLog.entries[0]["kind"], "fight", "kind")
		TimingLog.clear()
	)

	run_case("rollover_is_timed_only_when_switched_on_and_a_tick_runs", func():
		GameState.reset()
		TimingLog.rollovers.clear()
		TimeSystem.do_rest()
		assert_eq(TimingLog.rollovers.size(), 0, "off by default")

		TimingLog.rollover_on = true
		TimeSystem.advance_time_block()
		assert_eq(TimingLog.rollovers.size(), 0, "mid-day block not recorded")
		TimeSystem.do_rest()
		assert_eq(TimingLog.rollovers.size(), 1, "rollover recorded")
		var entry: Dictionary = TimingLog.rollovers[0]
		assert_eq(entry["source"], "rest", "source")
		var labels: Array = entry["laps"].map(func(l): return l[0])
		assert_true(labels.has("⑤g3 trade") and labels.has("autosave"), "steps lapped")
		TimingLog.rollover_frame_drawn()
		assert_true(TimingLog.rollover_report().contains("to drawn frame"), "report text")

		TimingLog.rollover_on = false
		TimingLog.rollovers.clear()
	)

	run_case("state_tree_holds_no_timing_data_and_csv_has_total", func():
		GameState.reset()
		TimingLog.clear()
		TimingLog.begin(TimingLog.KIND_EVENT, "x")
		TimingLog.end(TimingLog.KIND_EVENT, "x")

		assert_true(not JSON.stringify(GameState.state).contains("startMsec"), "no real-time stamps in state")
		var csv := TimingLog.to_csv()
		assert_true(csv.contains("event,x,"), "row present")
		assert_true(csv.contains("total,"), "total row present")
		TimingLog.clear()
	)
