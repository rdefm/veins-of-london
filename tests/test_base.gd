extends RefCounted

# Base class for test files. Extend with `extends "res://tests/test_base.gd"`
# (path-based, not class_name — headless CLI runs can't rely on the editor
# having built a global class cache). Implement `run()` and call
# `run_case(name, fn)` once per case inside it.

# A SCRIPT ERROR only aborts the function it is raised in, so the engine's
# log is the one place a crashed case shows. test_runner.gd registers a
# recorder; a case that raises one fails.
class ScriptErrorRecorder extends Logger:
	var errors: Array[String] = []

	func _log_error(_function: String, file: String, line: int, code: String, rationale: String, _editor_notify: bool, error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		if error_type == Logger.ERROR_TYPE_SCRIPT:
			errors.append("SCRIPT ERROR %s:%d %s" % [file, line, code if rationale.is_empty() else rationale])


static var script_errors := ScriptErrorRecorder.new()
# How many recorded errors have been charged to a case.
static var script_errors_charged := 0

var passed := 0
var failed := 0
var _case_failures: Array[String] = []
# >= 0 pins GameData.CALENDAR.startWeekday (0 = MON) for each case, restored
# after it -- set at the top of run() by weekly-cadence files whose fixtures
# count days from a Monday day 1.
var calendar_start_weekday := -1


func run() -> void:
	push_error("test file did not override run()")


func run_case(case_name: String, fn: Callable) -> void:
	_case_failures = []
	EventBus.flush_now()
	var eventbus_before := _snapshot_eventbus_connections()
	# `await` here is a no-op for the overwhelming majority of cases, whose
	# `fn` never itself awaits anything -- GDScript only actually suspends at
	# a real await point, so a synchronous fn.call() still runs start-to-
	# finish, in order, before this line moves on (see bugfixes ticket 88's
	# own investigation notes for why this was verified directly rather than
	# assumed). It exists so a case that DOES need a real engine frame to
	# elapse (e.g. to prove a ScrollContainer's own deferred layout pass has
	# caught up) can `await (Engine.get_main_loop() as SceneTree).process_frame`
	# inside `fn` (test files are RefCounted, not Node, so there's no
	# get_tree() here) and have this call site actually wait for that —
	# every call site above this one
	# (run() in the case's own test file) then has to `await run_case(...)`
	# in turn for that suspension to actually propagate, same as
	# tests/test_runner.gd now `await`s each file's run().
	var start_weekday: int = GameData.CALENDAR["startWeekday"]
	if calendar_start_weekday >= 0:
		GameData.CALENDAR["startWeekday"] = calendar_start_weekday
	var errors_before := script_errors.errors.size()
	await fn.call()
	var raised := script_errors.errors.slice(errors_before)
	_case_failures.append_array(raised)
	script_errors_charged += raised.size()
	GameData.CALENDAR["startWeekday"] = start_weekday
	_disconnect_and_free_new_eventbus_connections(eventbus_before)
	if _case_failures.is_empty():
		passed += 1
		print("  PASS: %s" % case_name)
	else:
		failed += 1
		print("  FAIL: %s" % case_name)
		for msg in _case_failures:
			print("        %s" % msg)


# bugfixes ticket 116: off-tree `Screen.new(); screen._ready()` cases (the
# convention tests/test_hq_screen.gd etc. established) connect to EventBus
# signals in _ready() with no matching disconnect, and queue_free() alone
# never runs synchronously on a node that was never added to a live
# SceneTree (nothing ever flushes the deferred free), so the connection --
# and the node it targets -- both survive for the rest of the whole
# `godot --headless -s tests/test_runner.gd` process. Every later test
# file's GameState mutations then re-trigger every leaked screen's
# _refresh()/_sync(), compounding into the O(mutations * leaked listeners)
# runaway diagnosed in ticket 115. Rather than patch each of the dozen+
# affected test files individually, run_case snapshots EventBus's
# connections before each case and disconnects (and frees) whatever is new
# after -- catching any off-tree node any case builds and abandons, in any
# test file, present or future, with no per-file plumbing.
#
# bugfixes ticket 124: a project autoload can *also* look like a fresh
# connection here -- an autoload's own deferred _ready()-time EventBus
# connect() only actually appears on EventBus the first time some case
# flushes a real engine frame. That made the live GameState singleton itself pass the
# `target is Node` check below and get queue_free()'d, corrupting every
# later GameState access into a use-after-free that eventually segfaulted
# somewhere unrelated (122-diagnose-full-suite-segfault_COMPLETED.md).
# test_runner.gd now calls protect_autoloads() once, before any test file
# runs, with the live autoload set snapshotted from the SceneTree root --
# any target whose instance id is in there is skipped entirely, never
# disconnected and never freed. A leaked off-tree test node was never part
# of that snapshot, so the ticket-116 behaviour above is unaffected.
static var _protected_autoload_ids: Dictionary = {}


static func protect_autoloads(autoloads: Array[Node]) -> void:
	for node in autoloads:
		_protected_autoload_ids[node.get_instance_id()] = true


func _snapshot_eventbus_connections() -> Dictionary:
	var snapshot := {}
	for sig_name in _eventbus_signal_names():
		var callables: Array[Callable] = []
		for conn in EventBus.get_signal_connection_list(sig_name):
			callables.append(conn["callable"])
		snapshot[sig_name] = callables
	return snapshot


func _disconnect_and_free_new_eventbus_connections(before: Dictionary) -> void:
	var freed_ids := {}
	# Only the signals present in `before` can possibly have gained a new
	# connection since -- no need to re-list every EventBus signal here too.
	for sig_name in before:
		var before_callables: Array[Callable] = before[sig_name]
		for conn in EventBus.get_signal_connection_list(sig_name):
			var callable: Callable = conn["callable"]
			if before_callables.has(callable):
				continue
			var target := callable.get_object()
			if target is Node and _protected_autoload_ids.has(target.get_instance_id()):
				continue
			EventBus.disconnect(sig_name, callable)
			if target is Node and not freed_ids.has(target.get_instance_id()):
				freed_ids[target.get_instance_id()] = true
				target.queue_free()


func _eventbus_signal_names() -> Array[String]:
	var names: Array[String] = []
	for sig in EventBus.get_signal_list():
		names.append(sig["name"])
	return names


# Continue through the live event until its current card is keyed `key`.
# Capped; stops with a failure naming the event id, target and last key seen
# if the event ends, stalls on a choice, or the cap trips. True on arrival.
func advance_to_card(key: String, cap: int = 200) -> bool:
	var event_id: String = _live_event_id()
	var last_key: String = Events.current_card_key()
	for _i in cap:
		if GameState.state["event"] == null:
			return _walk_fail("event '%s' ended before reaching card '%s'" % [event_id, key], last_key)
		last_key = Events.current_card_key()
		if last_key == key:
			return true
		if Events.is_awaiting_choice():
			return _walk_fail("event '%s' stalled on a choice card before reaching '%s'" % [event_id, key], last_key)
		Events.advance()
	return _walk_fail("event '%s' exceeded %d steps reaching card '%s'" % [event_id, cap, key], last_key)


# Continue until the live event ends. Same cap and failure reporting.
func finish_event(cap: int = 200) -> bool:
	var event_id: String = _live_event_id()
	var last_key: String = Events.current_card_key()
	for _i in cap:
		if GameState.state["event"] == null:
			return true
		last_key = Events.current_card_key()
		if Events.is_awaiting_choice():
			return _walk_fail("event '%s' stalled on a choice card before ending" % event_id, last_key)
		Events.advance()
	if GameState.state["event"] == null:
		return true
	return _walk_fail("event '%s' exceeded %d steps without ending" % [event_id, cap], last_key)


func _live_event_id() -> String:
	var event_state: Variant = GameState.state["event"]
	return "" if event_state == null else str(event_state["eventId"])


func _walk_fail(reason: String, last_key: String) -> bool:
	_case_failures.append("event walk: %s (last key seen: '%s')" % [reason, last_key])
	return false


# Posts `count` available guards of `level` at `place_id` (HQ "home", a vein id
# or "reserve") straight into state.muscle.
func seat_guards(place_id: String, count: int, level: int = 1) -> void:
	for i in count:
		var g := Muscle.create_guard(level)
		g["post"] = place_id
		Muscle.guards().append(g)


func assert_eq(actual, expected, msg: String = "") -> void:
	if actual != expected:
		_case_failures.append("assert_eq: got %s, expected %s. %s" % [str(actual), str(expected), msg])


func assert_true(condition: bool, msg: String = "") -> void:
	if not condition:
		_case_failures.append("assert_true: condition was false. %s" % msg)


func assert_almost_eq(actual: float, expected: float, eps: float, msg: String = "") -> void:
	if absf(actual - expected) > eps:
		_case_failures.append("assert_almost_eq: got %s, expected %s (eps=%s). %s" % [str(actual), str(expected), str(eps), msg])
