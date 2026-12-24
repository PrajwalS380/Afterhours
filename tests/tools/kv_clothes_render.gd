extends Node3D
## The 24 pieces (K-32), worn, hung and folded: -- --out <dir> [--how worn|hung|folded] [--kinds a,b] [--wet 1] [--pose stand|walk|fight|sit|lie] [--far 15] [--who arjun] [--turn 0.5]


func _ready() -> void:
	Graphics.set_process(false)
	var args: Dictionary = preload("res://game/core/cmdline.gd").current()
	Graphics.force_tier(int(args.get("tier", 1)))
	var out := str(args.get("out", "user://shots"))
	DirAccess.make_dir_recursive_absolute(out)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.20, 0.22, 0.24)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.62, 0.68, 0.78)
	env.environment.ambient_light_energy = 0.7
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38, 40, 0)
	sun.light_energy = 1.7
	sun.shadow_enabled = true
	add_child(sun)
	var cam := Camera3D.new()
	add_child(cam)
	var how := str(args.get("how", "worn"))
	var kinds: Array = Array(str(args.kinds).split(",")) if args.has("kinds") else KvWardrobe.PIECES.keys()
	var turn := float(args.get("turn", 0.5))
	var wet := float(args.get("wet", 0.0))
	var pose := str(args.get("pose", "stand"))
	var cell := Vector2i(300, 540) if how != "folded" else Vector2i(400, 260)
	var cols := mini(kinds.size(), 8 if how != "folded" else 6)
	var sheet := Image.create(cols * cell.x, ceili(kinds.size() / float(cols)) * cell.y, false, Image.FORMAT_RGB8)
	KvBody.wind = Vector3(-float(args.get("wind", 0.6)), 0, 0)
	var spent := 0
	for i in kinds.size():
		var kind: String = kinds[i]
		var n: Node3D
		var mid := Vector3(0, 0.88, 0)
		var far := 4.4
		cam.fov = 27.0
		if how == "worn":
			var b := KvBody.new()
			n = b
			b.who = str(args.get("who", ["arjun", "p_tara", "p_dev", "p_zoya"][i % 4]))
			b.steps.ground = func(_p: Vector3) -> Dictionary: return {"y": 0.0, "n": Vector3.UP}
			add_child(b)
			b.place(Vector3.ZERO, 0.0)
			b.wear(Array(kind.split("+")))
			b.set_wet(wet)
			if args.has("carry"):
				b.worn.carry(str(args.carry))
			b.fight = float(pose == "fight")
			b.sit = float(pose == "sit")
			b.kneel = float(pose == "kneel")
			b.lie = float(pose == "lie")
			b.hands_up = float(pose == "hands")
			var v := {"walk": 1.4, "run": 4.5}.get(pose, 0.0) as float
			var z := 0.0
			RenderingServer.render_loop_enabled = false
			for k in 60:
				z += v / 30.0
				var t := Time.get_ticks_usec()
				b.move(1.0 / 30, Vector3(0, 0, z), 0.0, Vector3(0, 0, v))
				spent += Time.get_ticks_usec() - t
				if wet > 0.0 and k == 0:
					b.worn.wet = wet
					if b.coat:
						b.coat.wet = wet
				await get_tree().process_frame
			RenderingServer.render_loop_enabled = true
			mid.z = z
			if args.has("near"):
				mid.y = 1.52
				far = 1.5
			if args.has("far"):
				far = float(args.far)
		else:
			n = KvPieceShapes.thing(kind, how)
			add_child(n)
			(n as MeshInstance3D).set_instance_shader_parameter("soaked", wet)
			var box := (n as MeshInstance3D).mesh.get_aabb()
			mid = Vector3(0, box.get_center().y, 0)
			far = 3.4 if how == "hung" else 1.1
		cam.global_position = mid + Vector3(sin(turn), 0.10 if how != "folded" else 0.8, cos(turn)) * far
		cam.look_at(mid)
		for q in 4:
			await RenderingServer.frame_post_draw
		var pic := get_viewport().get_texture().get_image()
		pic.convert(Image.FORMAT_RGB8)
		var g := pic.get_size()
		var w := mini(g.x, int(g.y * float(cell.x) / cell.y))
		var h := int(w * float(cell.y) / cell.x)
		pic = pic.get_region(Rect2i((g.x - w) / 2, (g.y - h) / 2, w, h))
		pic.resize(cell.x, cell.y, Image.INTERPOLATE_LANCZOS)
		sheet.blit_rect(pic, Rect2i(Vector2i.ZERO, cell), Vector2i(i % cols * cell.x, i / cols * cell.y))
		n.queue_free()
		await get_tree().process_frame
	print("CLOTHES %s: %.2f ms for a tick of one body" % [how, spent / 60000.0 / kinds.size()])
	sheet.save_png(out.path_join(str(args.get("name", "clothes")) + ".png"))
	get_tree().quit()
