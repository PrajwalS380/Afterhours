extends Node3D
## Faces from close by: day, and a lamp at night in the rain: -- --out <dir> [--who a,b,c]


func _ready() -> void:
	Graphics.set_process(false)
	var args: Dictionary = preload("res://game/core/cmdline.gd").current()
	var out := str(args.get("out", "user://shots"))
	DirAccess.make_dir_recursive_absolute(out)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 6.0
	add_child(sun)
	var cam := Camera3D.new()
	cam.fov = 15.0
	cam.near = 0.1
	add_child(cam)
	var ids := str(args.get("who", "arjun,meera,kale,rukmini,javed")).split(",")
	var sheet := Image.create(ids.size() * 400, 960, false, Image.FORMAT_RGB8)
	for i in ids.size():
		var b := KvBody.new()
		b.who = ids[i]
		b.steps.ground = func(_p: Vector3) -> Dictionary: return {"y": 0.0, "n": Vector3.UP}
		add_child(b)
		b.place(Vector3.ZERO, 0.0)
		b.look_at_point = Vector3(0.1, 1.55, 3.0)
		for k in 40:
			b.move(1.0 / 30, Vector3.ZERO, 0.0, Vector3.ZERO)
		var head := b.bone_at("head") + Vector3(0, 0.05, 0.05)
		for v in 2:
			var night := v == 1
			env.environment.background_color = Color(0.03, 0.035, 0.05) if night else Color(0.30, 0.32, 0.34)
			env.environment.ambient_light_color = Color(0.35, 0.45, 0.65) if night else Color(0.62, 0.68, 0.78)
			env.environment.ambient_light_energy = 0.25 if night else 0.6
			sun.light_color = Color(1.0, 0.72, 0.42) if night else Color.WHITE
			sun.light_energy = 1.5 if night else 1.6
			sun.rotation_degrees = Vector3(-35, -62, 0) if night else Vector3(-32, 38, 0)
			b.set_wet(0.7 if night else 0.0)
			cam.global_position = head + (Vector3(-0.75, 0.0, 1.0) if night else Vector3(0.28, 0.02, 1.22))
			cam.look_at(head)
			for q in 2:
				await RenderingServer.frame_post_draw
			var pic := get_viewport().get_texture().get_image()
			pic.convert(Image.FORMAT_RGB8)
			var g := pic.get_size()
			var w := int(g.y * 400.0 / 480.0)
			pic = pic.get_region(Rect2i((g.x - w) / 2, 0, w, g.y))
			pic.resize(400, 480, Image.INTERPOLATE_LANCZOS)
			sheet.blit_rect(pic, Rect2i(0, 0, 400, 480), Vector2i(i * 400, v * 480))
		b.queue_free()
		await get_tree().process_frame
	sheet.save_png(out.path_join("faces.png"))
	get_tree().quit()
