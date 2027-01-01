extends Node
## Pictures of what the robot player found, each taken from exactly where the camera stood (needs a picture: xvfb-run):
##   … res://tests/robot/robot_eyes.tscn -- --faults <file of --out> --out <dir> [--kind "camera in a wall"] [--most 12]

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var given := func(k: String, d: String) -> String: return a[a.find(k) + 1] if a.has(k) else d
	var said: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(given.call("--faults", "")))
	KvSurfaces.unpack = true                                 # no phone chip here that reads packed pictures
	Graphics.set_process(false)
	KvSurviveNight.level = int(said.level)
	var n := KvSurviveNight.new()
	n.seed_ = 3
	add_child(n)
	RenderingServer.render_loop_enabled = false
	while not n.walker.screen.enabled:
		await get_tree().process_frame
	n._others_go(false)
	n.walker.set_process(false)
	n.walker.set_physics_process(false)
	n.walker.screen.visible = false
	n.feel.visible = false
	var out: String = given.call("--out", "user://")
	DirAccess.make_dir_recursive_absolute(out)
	var i := 0
	for f: Dictionary in said.faults:
		if given.call("--kind", f.kind) != f.kind or i >= int(given.call("--most", "12")):
			continue
		n.walker.body.global_position = Vector3(f.feet[0], f.feet[1], f.feet[2])
		n.walker.look.place(n.walker.body.global_position, float(f.yaw) + PI)
		n.walker.eye.global_transform = str_to_var(f.cam)
		n.walker.eye.near = float(f.get("near", 0.05))
		for k in 8:
			await get_tree().process_frame
		RenderingServer.render_loop_enabled = true
		for k in 3:
			await RenderingServer.frame_post_draw
		i += 1
		var to := "%s/%02d.png" % [out, i]
		get_viewport().get_texture().get_image().save_png(to)
		RenderingServer.render_loop_enabled = false
		print("%s %s (%.1f, %.1f, %.1f) %s %s" % [to, f.kind, f.at[0], f.at[1], f.at[2], f.place, f.what])
	get_tree().quit()
