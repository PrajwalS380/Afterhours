extends SceneTree
## Loads every GDScript under res://game and res://tests and fails if any does not compile.
## Catches parse/type errors in scripts no scene uses yet. Run:
##   godot --headless --path . --script res://tests/tools/compile_all.gd

var _failed := 0
var _count := 0


func _initialize() -> void:
	for root in ["res://game", "res://tests"]:
		_scan(root)
	print("COMPILE: %d scripts, %d failed" % [_count, _failed])
	quit(1 if _failed > 0 else 0)


func _scan(dir_path: String) -> void:
	for d in DirAccess.get_directories_at(dir_path):
		_scan(dir_path.path_join(d))
	for f in DirAccess.get_files_at(dir_path):
		if f.ends_with(".gd"):
			_count += 1
			var script := load(dir_path.path_join(f)) as GDScript
			if script == null or not script.can_instantiate():
				_failed += 1
				printerr("COMPILE FAIL: ", dir_path.path_join(f))
