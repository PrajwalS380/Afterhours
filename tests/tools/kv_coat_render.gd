extends Node3D
## The coat: standing, walking, running, in wind, kneeling, sitting: -- --out <dir> [--who arjun]


func _ready() -> void:
	Graphics.set_process(false)              # on a slow machine it would change the picture in the middle
	var args: Dictionary = preload("res://game/core/cmdline.gd").current()
	var out := str(args.get("out", "user://shots"))
	DirAccess.make_dir_recursive_absolute(out)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.30, 0.32, 0.34)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.62, 0.68, 0.78)
	env.environment.ambient_light_energy = 0.8
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38, 40, 0)
	sun.light_energy = 2.0
	sun.shadow_enabled = true
	add_child(sun)
	var cam := Camera3D.new()
	cam.fov = 27.0
	add_child(cam)
	var sheet := Image.create(8 * 266, 960, false, Image.FORMAT_RGB8)
	# [name, speed, wind, wet, kneel, sit, from the side]
	var shots := [["stand", 0.0, 0.0, 0.0, 0.0, 0.0, 0.9], ["back", 0.0, 0.0, 1.0, 0.0, 0.0, 3.6], ["walk", 1.4, 1.0, 0.3, 0.0, 0.0, 1.5], ["run", 4.5, 1.0, 0.3, 0.0, 0.0, 1.5], ["run front", 5.0, 0.0, 1.0, 0.0, 0.0, 0.4],
		["wind", 0.0, 9.0, 0.2, 0.0, 0.0, 1.2], ["kneel", 0.0, 0.0, 0.5, 1.0, 0.0, 1.1], ["sit", 0.0, 0.0, 0.5, 0.0, 1.0, 0.9]]
	for s in shots.size():
		var a: Array = shots[s]
		var b := KvBody.new()
		b.who = str(args.get("who", "arjun"))
		b.steps.ground = func(_p: Vector3) -> Dictionary: return {"y": 0.0, "n": Vector3.UP}
		add_child(b)
		b.place(Vector3.ZERO, 0.0)
		b.set_wet(a[3])
		if b.coat:
			b.coat.wet = a[3]
			if args.has("bare"):
				b.put_on(Color(0, 0, 0, 0))
		KvBody.wind = Vector3(-a[2], 0, -a[2] * 0.4)
		b.kneel = a[4]
		b.sit = a[5]
		var z := 0.0
		var spent := 0
		RenderingServer.render_loop_enabled = false
		for k in 97:
			z += a[1] / 30.0
			var t := Time.get_ticks_usec()
			b.move(1.0 / 30, Vector3(0, 0, z), 0.0, Vector3(0, 0, a[1]))
			spent += Time.get_ticks_usec() - t
			await get_tree().process_frame
		RenderingServer.render_loop_enabled = true
		var mid := Vector3(0, 0.88, z)
		for v in 2:
			cam.global_position = (mid + Vector3(sin(a[6]), 0.10, cos(a[6])) * 4.3) if v == 0 else (mid + Vector3(sin(a[6] + 0.5), 0.12, cos(a[6] + 0.5)) * 2.4)
			cam.look_at(mid if v == 0 else mid + Vector3.UP * (0.25 if a[5] == 0.0 else -0.2))
			for q in 2:
				await RenderingServer.frame_post_draw
			var pic := get_viewport().get_texture().get_image()
			pic.convert(Image.FORMAT_RGB8)
			var g := pic.get_size()
			var w := int(g.y * 266.0 / 480.0)
			pic = pic.get_region(Rect2i((g.x - w) / 2, 0, w, g.y))
			pic.resize(266, 480, Image.INTERPOLATE_LANCZOS)
			sheet.blit_rect(pic, Rect2i(0, 0, 266, 480), Vector2i(s * 266, v * 480))
		print("%s: %.2f ms for a tick of the whole body" % [a[0], spent / 97000.0])
		b.queue_free()
		await get_tree().process_frame
	sheet.save_png(out.path_join("coat.png"))
	get_tree().quit()
