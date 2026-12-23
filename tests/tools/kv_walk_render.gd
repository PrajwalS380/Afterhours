extends Node3D
## Pictures of the walk: one strip for each gait, side by side in time.
##   xvfb-run -a godot --path . --resolution 1600x900 res://tests/tools/kv_walk_render.tscn -- --out <dir> [--only stairs] [--who meera]

const DT := 1.0 / 60.0
var gait := ""
var cam := Camera3D.new()


func ground(p: Vector3) -> Dictionary:
	if gait == "stairs":
		var n := clampi(floori((p.z - 0.8) / 0.28) + 1, 0, 12)
		return {"y": n * 0.17, "n": Vector3.UP}
	if gait == "down":
		return {"y": (10 - clampi(floori((p.z - 0.2) / 0.28) + 1, 0, 10)) * 0.17, "n": Vector3.UP}
	if gait == "slope":
		return {"y": maxf(p.z, 0.0) * 0.30, "n": Vector3(0, 1, -0.30 if p.z > 0.0 else 0.0).normalized()}
	return {"y": 0.0, "n": Vector3.UP}


func _ready() -> void:
	var args: Dictionary = preload("res://game/core/cmdline.gd").current()
	var out := str(args.get("out", "user://shots"))
	DirAccess.make_dir_recursive_absolute(out)
	add_child(cam)
	cam.fov = 26
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 60, 0)
	sun.light_energy = 1.6
	sun.shadow_enabled = true
	add_child(sun)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.42, 0.44, 0.46)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.62, 0.68, 0.78)
	env.environment.ambient_light_energy = 0.75
	add_child(env)
	if args.has("night"):                      # one lamp above, the sky's blue rest, and rain on them
		sun.light_energy = 0.04
		sun.light_color = Color(0.6, 0.7, 1.0)
		env.environment.background_color = Color(0.012, 0.016, 0.024)
		env.environment.ambient_light_energy = 0.05
		env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
		for l: Array in [[Vector3(1.3, 2.9, 1.6), Color(1.0, 0.72, 0.42), 5.0], [Vector3(-1.6, 1.9, -1.8), Color(0.55, 0.75, 1.0), 2.2]]:
			var o := OmniLight3D.new()
			o.position = l[0]
			o.light_color = l[1]
			o.light_energy = l[2]
			o.omni_range = 7.0
			o.shadow_enabled = true
			add_child(o)
	for g: Array in [["walk", 1.6], ["jog", 3.4], ["sprint", 5.8], ["creep", 1.1], ["stairs", 0.9], ["down", 0.9], ["slope", 1.5], ["back", -1.1], ["stop", 1.6], ["face", 0.0], ["cold", 0.0]]:
		if args.has("only") and str(args.only) != g[0]:
			continue
		gait = g[0]
		await _strip(g[1], out, str(args.get("who", "arjun")))
	get_tree().quit()


func _strip(speed: float, out: String, who: String) -> void:
	var floor_ := MeshInstance3D.new()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(-60, 160):                                              # the ground, 5 cm at a time, 10 cm stripes to see sliding
		var a := i * 0.05
		var ya: float = ground(Vector3(0, 0, a + 0.001)).y
		var yb: float = ground(Vector3(0, 0, a + 0.049)).y
		var up: float = ground(Vector3(0, 0, a + 0.051)).y
		st.set_color(Color(0.33, 0.31, 0.29) if (i >> 1) % 2 else Color(0.40, 0.38, 0.35))
		st.set_normal(ground(Vector3(0, 0, a + 0.01)).n)
		for v: Array in [[-1, a, ya], [1, a, ya], [1, a + 0.05, yb], [-1, a, ya], [1, a + 0.05, yb], [-1, a + 0.05, yb],
				[-1, a + 0.05, yb], [1, a + 0.05, yb], [1, a + 0.05, up], [-1, a + 0.05, yb], [1, a + 0.05, up], [-1, a + 0.05, up]]:
			st.add_vertex(Vector3(v[0], v[2], v[1]))
	floor_.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	floor_.material_override = m
	add_child(floor_)
	var b := KvBody.new()
	b.who = who
	b.steps.ground = ground
	add_child(b)
	var z := -0.4 if gait in ["stairs", "down"] else -1.5
	b.set_wet(float(preload("res://game/core/cmdline.gd").current().get("wet", 0.0)))
	b.place(Vector3(0, ground(Vector3(0, 0, z)).y, z), 0.0)
	if gait == "cold":
		b.cold = 1.0
		b.air_temperature = 3.0
	var sheet := Image.create(1600, 900, false, Image.FORMAT_RGB8)
	var v := 0.0
	var shots := 0
	var t := 0.0
	var next := 1.0
	while shots < 8:
		var to := speed if not (gait == "stop" and t > 1.1) else 0.0
		v = move_toward(v, to, DT * 7.0)
		z += v * DT
		var y: float = ground(Vector3(0, 0, z)).y
		b.move(DT, Vector3(0, lerpf(b.global_position.y, y, 0.2), z), 0.0, Vector3(0, 0, v))
		t += DT
		if gait == "cold":
			await get_tree().process_frame     # breath and drops live in the real frames
		if t >= next:
			next += 0.12 if absf(speed) > 3.0 else 0.15
			var at := b.global_position + Vector3(0, 0.88, 0)
			if gait == "face":
				var eye := b.bone_at("head") + Vector3(0, 0.05, 0.05)
				var views := [[eye + Vector3(0.12, 0.03, 0.95), eye], [eye + Vector3(-0.75, 0.05, 0.6), eye], [b.bone_at("wrist_L") + Vector3(0.75, 0.1, 0.45), b.bone_at("wrist_L")],
					[b.bone_at("wrist_L") + Vector3(0.1, 0.1, 0.9), b.bone_at("wrist_L")], [at + Vector3(0, 0, 4.4), at], [at + Vector3(4.4, 0, 0), at], [at + Vector3(-3, .4, 3), at], [at + Vector3(0.6, 0.3, -4.4), at]]
				cam.global_position = views[shots][0]
				at = views[shots][1]
			elif gait == "cold":
				next += 0.35
				at += Vector3(0, 0.42 if shots < 4 else -0.05, 0.15)
				cam.global_position = at + (Vector3(1.9, 0.1, 0.9) if shots < 4 else Vector3(2.6, 0.0, 2.8))
			else:
				cam.global_position = at + Vector3(4.4, 0.25, 0.9 if shots < 4 or gait in ["stairs", "down"] else 3.2)
			cam.look_at(at)
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			var pic := get_viewport().get_texture().get_image()
			pic.convert(Image.FORMAT_RGB8)
			var s := pic.get_size()
			var w := int(s.y * 400.0 / 450.0)
			pic = pic.get_region(Rect2i((s.x - w) / 2, 0, w, s.y))
			pic.resize(400, 450, Image.INTERPOLATE_LANCZOS)
			sheet.blit_rect(pic, Rect2i(0, 0, 400, 450), Vector2i((shots % 4) * 400, (shots / 4) * 450))
			shots += 1
	sheet.save_png(out.path_join(gait + ".png"))
	b.queue_free()
	floor_.queue_free()
