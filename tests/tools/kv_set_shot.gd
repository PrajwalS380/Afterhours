extends Node3D
## A sculpted set of clothes (K-54) on a player, under a lane's lamp at night, from as many sides as asked for, side by side:
##   xvfb-run -a godot --path . --resolution 720x960 res://tests/tools/kv_set_shot.tscn -- --out DIR [--who arjun] [--wear rain_coat,rain_hat,...]
##     [--views "turn,height,metres[,look at];…"] [--pose stand|walk|run|fight|kneel|aim] [--wet 0.6] [--tier 2] [--level 0, else by distance] [--day 1]
##     [--dark 20: no picture, but how much they stand out from the night at so many metres, beside what people find]


func _ready() -> void:
	Graphics.set_process(false)
	var args: Dictionary = preload("res://game/core/cmdline.gd").current()
	Graphics.force_tier(int(args.get("tier", 2)))
	var out := str(args.get("out", "user://shots"))
	DirAccess.make_dir_recursive_absolute(out)
	var day := args.has("day")
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.20, 0.22, 0.24) if day else Color(0.035, 0.045, 0.060)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.55, 0.66, 0.85)
	env.environment.ambient_light_energy = 0.7 if day else 0.34
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment.glow_enabled = true
	env.environment.glow_intensity = 0.35
	add_child(env)
	if day:
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = Vector3(-38, 40, 0)
		sun.light_energy = 1.6
		sun.shadow_enabled = true
		add_child(sun)
	else:
		for l: Array in [[Vector3(1.5, 3.2, 2.0), Color(1.0, 0.72, 0.42), 5.0], [Vector3(-2.2, 2.8, -1.6), Color(0.55, 0.75, 1.0), 3.4]]:
			var o := OmniLight3D.new()
			o.position = l[0]
			o.light_color = l[1]
			o.light_energy = l[2]
			o.omni_range = 9.0
			o.shadow_enabled = l[0].x > 0.0
			add_child(o)
	var floor_ := MeshInstance3D.new()
	floor_.mesh = PlaneMesh.new()
	(floor_.mesh as PlaneMesh).size = Vector2(12, 12)
	floor_.material_override = KvSurfaces.material("lime_wash")
	add_child(floor_)
	var cam := Camera3D.new()
	cam.fov = 28.0
	add_child(cam)
	var b := KvBody.new()
	b.who = str(args.get("who", "arjun"))
	b.steps.ground = func(_p: Vector3) -> Dictionary: return {"y": 0.0, "n": Vector3.UP}
	add_child(b)
	b.place(Vector3.ZERO, 0.0)
	var kinds := Array(str(args.get("wear", "rain_coat,rain_hat,rain_boots,rain_cistern")).split(","))
	if kinds != [""]:
		b.wear(kinds)
	var wet := float(args.get("wet", 0.0))
	b.set_wet(wet)
	var pose := str(args.get("pose", "stand"))
	b.fight = float(pose == "fight")
	b.kneel = float(pose == "kneel")
	b.aim = float(pose == "aim")
	b.aim_way = Vector3(0.1, 0.0, 1.0).normalized()
	var v: float = {"walk": 1.4, "run": 5.0}.get(pose, 0.0)
	if args.has("dark"):
		await _dark(b, cam, float(args.dark))
		return
	var pics: Array[Image] = []
	var z := 0.0
	for view: String in str(args.get("views", "25,1.3,3.6;110,1.3,3.6;205,1.5,3.6")).split(";"):
		var p := view.split_floats(",")
		var turn := deg_to_rad(p[0])
		RenderingServer.render_loop_enabled = false
		for k in 45:
			z += v / 30.0
			b.move(1.0 / 30, Vector3(0, 0, z), 0.0, Vector3(0, 0, v))
			if b.worn:
				b.worn.wet = wet
			var mid := Vector3(0, p[3] if p.size() > 3 else 0.95, z)
			cam.global_position = Vector3(mid.x, p[1], mid.z) + Vector3(sin(turn), 0, cos(turn)) * p[2]
			cam.look_at(mid)
			await get_tree().process_frame
		if args.has("level") and b.worn:
			for slot: String in b.worn._sets:
				KvSet.ready(b, b.worn.on[slot], int(args.level), true)
				b.worn._sets[slot][0].mesh = KvSet.mesh(b, b.worn.on[slot], int(args.level))
				b.worn._sets[slot][0].material_override = KvSet.material(b.worn.on[slot], int(args.level))
		RenderingServer.render_loop_enabled = true
		for q in 4:
			await RenderingServer.frame_post_draw
		var pic := get_viewport().get_texture().get_image()
		pic.convert(Image.FORMAT_RGB8)
		pics.append(pic)
	var size := pics[0].get_size()
	var sheet := Image.create(size.x * pics.size(), size.y, false, Image.FORMAT_RGB8)
	for i in pics.size():
		sheet.blit_rect(pics[i], Rect2i(Vector2i.ZERO, size), Vector2i(i * size.x, 0))
	sheet.save_png(out.path_join(str(args.get("name", "set")) + ".png"))
	print("SET SHOT ", ", ".join(b.worn._sets.keys().map(func(k: String) -> String: return "%s level %d, %d triangles" % [k, b.worn._sets[k][1], b.worn._sets[k][0].mesh.surface_get_array_index_len(0) / 3])) if b.worn else "")
	get_tree().quit()


## How far somebody's light is from the empty picture's, front and back, for every coat people find and for the set.
func _dark(b: KvBody, cam: Camera3D, metres: float) -> void:
	cam.fov = 7.0
	var seen := {}
	for kind: String in ["", "oilskin", "wool", "cotton", "ferry", "padded", "poncho", "cape", "tarp", "rain"]:
		b.wear(["rain_coat", "rain_hat", "rain_boots", "rain_cistern"] if kind == "rain" else [kind])
		var sum := 0.0
		for turn: float in [0.4, PI + 0.4]:
			cam.global_position = Vector3(sin(turn) * metres, 1.5, cos(turn) * metres)
			cam.look_at(Vector3(0, 0.95, 0))
			var two: Array[Image] = []
			for here in [true, false]:
				b.visible = here
				for k in 8:
					b.move(1.0 / 30, Vector3.ZERO, 0.0, Vector3.ZERO)
					await get_tree().process_frame
				await RenderingServer.frame_post_draw
				two.append(get_viewport().get_texture().get_image())
			for y in two[0].get_height():
				for x in two[0].get_width():
					var d := absf(two[0].get_pixel(x, y).get_luminance() - two[1].get_pixel(x, y).get_luminance())
					sum += d
		b.visible = true
		seen[kind] = sum
		print("DARK %-8s %.1f" % [kind if kind != "" else "shirt", sum])
	var found := seen.duplicate()
	found.erase("rain")
	var ok: bool = seen.rain <= found.values().max() and seen.rain >= found.values().min()
	print("SET SHOT dark check %s: the set %.1f, what people find %.1f to %.1f" % ["PASS" if ok else "FAIL", seen.rain, found.values().min(), found.values().max()])
	get_tree().quit()
