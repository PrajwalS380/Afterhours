extends Node
## Minimal headless test runner (decision T-12). No plugins needed.
## Run: godot --headless --fixed-fps 30 --path . res://tests/test_runner.tscn
## Only some files while you work: add `-- --only car_look,vehicles` (parts of file names). CI always runs all of them.
## `-- --part 1/2`: each second file, for running halves at the same time (tools/ci/unit_tests.sh).
## (--fixed-fps makes each frame exactly one 30 Hz physics tick, so physics tests run fast and repeatably.)
## Tests may be async: a test can `await get_tree().physics_frame` to step the game.
## Exit code 0 = all tests passed, 1 = at least one failure.
## A test in which a script crashes has failed, even if every check before the crash was fine. CI looks for that in the log too.

const TEST_DIR := "res://tests/unit"
const WATCHDOG_S := 240.0   ## a stuck (never-finishing) test fails the run instead of hanging CI (per test, game time)


## Hears every script error, from any thread.
class Crashes extends Logger:
	var found := PackedStringArray()
	var _lock := Mutex.new()

	func _log_error(_function: String, file: String, line: int, code: String, rationale: String, _editor: bool, type: int, _traces: Array[ScriptBacktrace]) -> void:
		if type == ERROR_TYPE_SCRIPT:
			_lock.lock()
			found.append("crashed: %s (%s:%d)" % [rationale if rationale != "" else code, file.get_file(), line])
			_lock.unlock()

	func take() -> PackedStringArray:
		_lock.lock()
		var out := found.duplicate()
		found.clear()
		_lock.unlock()
		return out


func _ready() -> void:
	await get_tree().process_frame           # the tree is still being set up: a test that runs first could add nothing to itself
	var crashes := Crashes.new()
	OS.add_logger(crashes)
	var passed := 0
	var failed := 0
	var files := _find_test_files()
	if files.is_empty():
		printerr("TESTS: no test files found in ", TEST_DIR)
		get_tree().quit(1)
		return

	for path in files:
		var script = load(path)
		if script == null or not script.can_instantiate():
			printerr("FAIL  ", path, " (could not load — check for a parse error)")
			failed += 1
			continue
		var case = script.new()
		add_child(case)
		for method in script.get_script_method_list():
			var method_name: String = method["name"]
			if not method_name.begins_with("test_"):
				continue
			case.failures.clear()
			crashes.take()
			var watchdog := get_tree().create_timer(WATCHDOG_S, true, false, true)
			var stuck := func() -> void:
				printerr("TESTS: watchdog — %s :: %s did not finish within %d s" % [path.get_file(), method_name, WATCHDOG_S])
				get_tree().quit(1)
			watchdog.timeout.connect(stuck)
			await case.call(method_name)   # works for normal and async (await-ing) tests
			watchdog.timeout.disconnect(stuck)
			case.failures.append_array(crashes.take())
			if case.failures.is_empty():
				passed += 1
				print("ok    ", path.get_file(), " :: ", method_name)
			else:
				failed += 1
				for reason in case.failures:
					printerr("FAIL  ", path.get_file(), " :: ", method_name, " — ", reason)
		case.queue_free()

	print("TESTS: in %d files" % files.size())
	print("TESTS: %d passed, %d failed" % [passed, failed])
	get_tree().quit(0 if failed == 0 and passed > 0 else 1)


func _find_test_files() -> PackedStringArray:
	var result := PackedStringArray()
	for file in DirAccess.get_files_at(TEST_DIR):
		if file.begins_with("test_") and file.ends_with(".gd"):
			result.append(TEST_DIR.path_join(file))
	result.sort()
	var part := str(preload("res://game/core/cmdline.gd").current().get("part", "")).split("/", false)
	if part.size() == 2:
		var all := result
		result = PackedStringArray()
		for i in range(int(part[0]) - 1, all.size(), maxi(int(part[1]), 1)):
			result.append(all[i])
	var only := str(preload("res://game/core/cmdline.gd").current().get("only", "")).split(",", false)
	if only.is_empty():
		return result
	return PackedStringArray(Array(result).filter(func(f: String) -> bool: return Array(only).any(func(k: String) -> bool: return k in f)))
