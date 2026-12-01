extends Node
## Dev tool: renders a scene on a (virtual) screen and saves screenshots, so changes can be
## checked visually without a phone. Not part of the game build (tests/ is excluded from export).
## Usage (needs a display; in CI/containers use xvfb-run + Mesa's software Vulkan):
##   godot --path . --resolution 1280x720 res://tests/tools/screenshot.tscn -- --out /tmp/shots --view tpp
## Saves <out>/<view>_start.png and <view>_walked.png.

const Cmdline := preload("res://game/core/cmdline.gd")


func _ready() -> void:
	var args := Cmdline.current()
	var out := str(args.get("out", "user://shots"))
	var view := str(args.get("view", "tpp"))
	DirAccess.make_dir_recursive_absolute(out)
	Settings.set_value("controls", "camera_view", view)
	var range_scene: Node = load("res://game/scenes/training/training_range.tscn").instantiate()
	add_child(range_scene)
	await _frames(20)
	_save(out.path_join(view + "_start.png"))
	# Walk forward-left, look slightly right and down, crouch: shows movement, camera and HUD.
	range_scene.controller.body = null   # the tool drives the body itself
	range_scene.controller.yaw = -0.35
	range_scene.controller.pitch = -0.15
	var cmd_move := Vector2(-0.3, 1.0)
	for i in 45:
		var c := InputCommand.new()
		c.move = cmd_move
		c.yaw = range_scene.controller.yaw
		c.pitch = range_scene.controller.pitch
		c.buttons = InputCommand.Flag.SPRINT
		await get_tree().physics_frame
		range_scene.player.apply_command(c, 1.0 / 30.0)
	await _frames(10)
	_save(out.path_join(view + "_walked.png"))
	get_tree().quit()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _save(path: String) -> void:
	var img := get_viewport().get_texture().get_image()
	img.save_png(path)
	print("saved ", path)
