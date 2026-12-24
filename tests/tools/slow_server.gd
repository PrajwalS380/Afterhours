extends Node
## The game server at a slower pace, for films (SlowClock). -- --server --slow 12 and everything a server takes.

func _ready() -> void:
	var c := SlowClock.new()
	c.by = float(preload("res://game/core/cmdline.gd").current().get("slow", 1.0))
	get_tree().root.add_child.call_deferred(c)
	get_tree().change_scene_to_file.call_deferred(ProjectSettings.get_setting("application/run/main_scene"))
