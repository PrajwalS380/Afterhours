extends "res://tests/test_case.gd"
## LC-014 AC3 (D-1057): a game server can load new LAST CALL tuning for its next match without a new build;
## every value is checked and one bad value means none apply.


func _teardown_tuning() -> void:
	LastCallTuning.reset()


func test_good_values_apply_and_merge_into_the_built_in_ones() -> void:
	var errors := LastCallTuning.apply({"VAULT_HOLD": 8, "POWER_CUT_TIMES": [200, 400, 600, 800],
		"EXTRACTIONS": {"heli": {"open": 600}}, "LOOT_TABLES": {"low": {"mamba": 9}}, "VAULT_CASH": [1000, 1200]})
	assert_eq(errors.size(), 0, str(errors))
	assert_eq(LastCallConfig.VAULT_HOLD, 8.0)
	assert_eq(LastCallConfig.POWER_CUT_TIMES, [200.0, 400.0, 600.0, 800.0])
	var heli: Dictionary = LastCallConfig.EXTRACTIONS.filter(func(e: Dictionary) -> bool: return e.id == "heli")[0]
	assert_eq(heli.open, 600.0, "changed")
	assert_eq(heli.close, 720.0, "the rest of the heli kept")
	assert_eq(LastCallConfig.EXTRACTIONS.size(), 5, "other extractions kept")
	assert_eq(LastCallConfig.LOOT_TABLES.low.mamba, 9)
	assert_eq(LastCallConfig.LOOT_TABLES.low.bandage, 6, "other weights kept")
	assert_eq(LastCallConfig.VAULT_CASH, [1000, 1200])
	assert_true(LastCallTuning.tuning_id() != "default")
	_teardown_tuning()


func test_one_bad_value_and_nothing_applies() -> void:
	var errors := LastCallTuning.apply({"VAULT_HOLD": 8, "BOUNTY_EVERY": 5})
	assert_eq(errors.size(), 1, str(errors))
	assert_eq(LastCallConfig.VAULT_HOLD, 6.0, "the good value is not applied either")
	assert_eq(LastCallTuning.tuning_id(), "default")
	_teardown_tuning()


func test_what_can_never_be_tuned() -> void:
	assert_true(LastCallTuning.apply({"DURATION": 60}).size() > 0, "match length is fixed")
	assert_true(LastCallTuning.apply({"XP": {"extracted": 9999}}).size() > 0, "progression is fixed")
	assert_true(LastCallTuning.apply({"QUICK_CHAT": ["hi"]}).size() > 0, "quick chat phrases are a safety rule")
	assert_true(LastCallTuning.apply({"LOOT_TABLES": {"high": {"golden_gun": 5}}}).size() > 0, "no new items")
	assert_true(LastCallTuning.apply({"LOOT_TABLES": {"secret": {"mamba": 5}}}).size() > 0, "no new tiers")
	assert_true(LastCallTuning.apply({"POWER_CUT_TIMES": [400, 200]}).size() > 0, "times must go up")
	assert_true(LastCallTuning.apply({"EXTRACTIONS": {"heli": {"open": 700}}}).size() > 0, "open at least 30 s")
	assert_true(LastCallTuning.apply({"EXTRACTIONS": {"heli": {"seats": 12}}}).size() > 0, "seats 1–4")
	assert_true(LastCallTuning.apply({"SAFE_CASH_AMOUNT": 99.5}).size() > 0, "Cash is whole numbers")
	assert_true(LastCallTuning.apply({"COURIER_SPEED": "fast"}).size() > 0, "numbers only")
	_teardown_tuning()


func test_reset_and_files() -> void:
	LastCallTuning.apply({"BLACKOUT_DRAIN": 3})
	LastCallTuning.reset()
	assert_eq(LastCallConfig.BLACKOUT_DRAIN, 1.5)
	assert_eq(LastCallTuning.load_file("res://docs/ops/no-such-file.json").size(), 0, "no file = built-in values")
	var path := "user://tuning_test.json"
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string("not json")
	f.close()
	assert_eq(LastCallTuning.load_file(path).size(), 1, "broken file reported")
	assert_eq(LastCallTuning.tuning_id(), "default")
	DirAccess.remove_absolute(path)
	_teardown_tuning()


func test_the_example_file_is_valid() -> void:
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://docs/ops/tuning-example.json")) \
		if FileAccess.file_exists("res://docs/ops/tuning-example.json") else null
	if data == null:   # docs/ is skipped by Godot (.gdignore); read it from disk instead
		data = JSON.parse_string(FileAccess.get_file_as_string(ProjectSettings.globalize_path("res://").path_join("docs/ops/tuning-example.json")))
	assert_true(data is Dictionary, "example parses")
	assert_eq(LastCallTuning.validate(data).size(), 0, str(LastCallTuning.validate(data)))
	_teardown_tuning()


func test_a_new_match_uses_the_new_power_cut_times() -> void:
	LastCallTuning.apply({"POWER_CUT_TIMES": [100, 200]})
	var map := HarbourMap.new()
	add_child(map)
	map.build(2026)
	var rules := LastCallRules.new()
	add_child(rules)
	rules.set_physics_process(false)
	var nobody: Array[PlayerBody] = []
	rules.start(11, nobody, map)
	assert_eq(rules.cut_order.size(), 2, "two power cuts this match")
	for n in get_tree().get_nodes_in_group("loot"):
		n.free()
	for n in get_tree().root.find_children("*", "Courier", true, false):
		n.free()
	rules.free()
	map.free()
	_teardown_tuning()
	assert_eq(LastCallConfig.POWER_CUT_TIMES.size(), 4, "back to built-in")
