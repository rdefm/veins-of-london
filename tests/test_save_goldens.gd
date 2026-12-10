extends "res://tests/test_base.gd"

# Each supported save version has a checked-in fixture (tests/fixtures/saves/
# README.md) and a golden: the state it becomes after load. A mismatch means
# backfill or migration gave a save a different loaded state; if intended,
# regenerate with scripts/export_save_goldens.gd and review the golden diff.

const DIR := "res://tests/fixtures/saves/"


func _loaded_text(version: int) -> String:
	var text := FileAccess.get_file_as_string(DIR + "save_v%d.json" % version)
	assert_true(SaveManager.import_string(text)["ok"], "v%d fixture loads" % version)
	return JSON.stringify(GameState.state, "  ", true) + "\n"


func _assert_matches_golden(version: int) -> void:
	var golden := FileAccess.get_file_as_string(DIR + "save_v%d.golden.json" % version)
	assert_true(golden != "", "v%d golden exists" % version)
	var actual := _loaded_text(version)
	if actual == golden:
		return
	var got := actual.split("\n")
	var want := golden.split("\n")
	for i in mini(got.size(), want.size()):
		if got[i] != want[i]:
			assert_true(false, "v%d load differs from golden at line %d: got %s / want %s" % [version, i + 1, got[i].strip_edges(), want[i].strip_edges()])
			return
	assert_true(false, "v%d load differs from golden in length (%d vs %d lines)" % [version, got.size(), want.size()])


func run() -> void:
	run_case("v16_fixture_loads_to_golden", func(): _assert_matches_golden(16))
	run_case("v17_fixture_loads_to_golden", func(): _assert_matches_golden(17))
	run_case("v18_fixture_loads_to_golden", func(): _assert_matches_golden(18))
	run_case("v16_fixture_drops_dial_and_stamps_current_version", func():
		_loaded_text(16)
		assert_eq(GameState.state["player"]["dial"], null, "v16 dial dropped")
		assert_eq(GameState.state["player"]["movementInventory"], [], "v16 movements dropped")
		assert_eq(GameState.state["meta"]["saveVersion"], SaveManager.SAVE_VERSION, "stamped current")
	)
	run_case("fixtures_cover_every_supported_version", func():
		assert_eq(SaveManager.MIN_SUPPORTED_VERSION, 16, "fixture set starts at MIN_SUPPORTED_VERSION")
		assert_eq(SaveManager.SAVE_VERSION, 18, "fixture set ends at SAVE_VERSION; add a fixture on bump")
	)
