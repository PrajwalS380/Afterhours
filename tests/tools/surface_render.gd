extends Node
## Old and new surface side by side (C-13): the downloaded picture (while it is still on disk) on the left half, ours on
## the right, on the ground and up a wall, from 1, 5 and 30 m, dry or wet.
##   xvfb-run -a godot --path . --resolution 1280x720 res://tests/tools/surface_render.tscn -- --out /tmp/surf \
##     [--items weathered_planks] [--at 1,5,30] [--wet 0|1] [--night 1]
## --time 1: also prints the milliseconds a full-screen view takes (only good for comparing on the same computer).

const Cmdline := preload("res://game/core/cmdline.gd")
const PH := "res://game/art/third_party/polyhaven/textures/%s/%s_%s.jpg"
const SCALE := {"asphalt_02": 0.28, "cracked_concrete": 0.25, "dirty_concrete": 0.6, "concrete_wall_008": 0.35, "container_side": 0.4,
	"green_metal_rust": 0.3, "coast_sand_01": 0.35, "weathered_planks": 0.7, "metal_plate": 1.2}
## As the game asks for them (docks_dressing.gd, date_spots.gd).
const OPTS := {"weathered_planks": {"porosity": 0.6, "tint": Color(0.55, 0.38, 0.24), "tint_amount": 0.35},
	"coast_sand_01": {"porosity": 0.8, "tint": Color(0.62, 0.6, 0.55), "tint_amount": 0.6}, "metal_plate": {"metal": 0.7, "brightness": 0.7},
	"container_side": {"metal": 0.6, "tint": Color("8c3b2e"), "tint_amount": 0.8}, "green_metal_rust": {"metal": 0.5},
	"asphalt_02": {"puddles": 0.3}, "cracked_concrete": {"puddles": 0.4}}


func _ready() -> void:
	var args := Cmdline.current()
	var out := str(args.get("out", "user://surf"))
	DirAccess.make_dir_recursive_absolute(out)
	Greybox.force_realism = true
	var wet := float(args.get("wet", 0.0))
	if args.has("night"):
		var n := Node3D.new()
		add_child(n)
		Greybox.new(n).night_environment()
		for x: float in [-6.0, 6.0]:
			var lamp := OmniLight3D.new()
			lamp.light_color = Color("ffc58a")
			lamp.light_energy = 5.0
			lamp.omni_range = 16.0
			lamp.position = Vector3(x, 5.0, -4.0)
			add_child(lamp)
	else:
		var e := Environment.new()
		e.background_mode = Environment.BG_COLOR
		e.background_color = Color(0.3, 0.33, 0.37)
		e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		e.ambient_light_color = Color(0.6, 0.65, 0.72)
		e.ambient_light_energy = 0.7
		e.tonemap_mode = Environment.TONE_MAPPER_AGX
		var env := WorldEnvironment.new()
		env.environment = e
		add_child(env)
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = Vector3(-32, 58, 0)
		sun.light_energy = 1.7
		add_child(sun)
	var parts := []
	for s: float in [-1.0, 1.0]:
		var pair := []
		for b: Array in [[Vector3(s * 20.0, -0.5, 0), Vector3(40, 1, 80)], [Vector3(s * 20.0, 5, -8.5), Vector3(40, 10, 1)]]:
			var mi := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = b[1]
			mi.mesh = bm
			mi.position = b[0]
			add_child(mi)
			pair.append(mi)
		parts.append(pair)
	var cam := Camera3D.new()
	cam.fov = 60.0
	cam.near = 0.05
	cam.far = 200.0
	add_child(cam)
	cam.make_current()
	var only := str(args.get("items", "")).split(",", false)
	for id: String in OwnSurfaces.KINDS:
		if only.size() > 0 and not id in only:
			continue
		var opts: Dictionary = (OPTS.get(id, {}) as Dictionary).duplicate()
		opts["wetness"] = wet
		var pair := [_old(id, opts), OwnSurfaces.make(id, opts)]
		for i in 2:
			for mi: MeshInstance3D in parts[i]:
				mi.material_override = pair[i]
				mi.visible = pair[i] != null
		for d: String in str(args.get("at", "1,5,30")).split(","):
			var far := float(d)
			if far < 3.0:
				cam.position = Vector3(0, far, -2.0)
				cam.look_at(Vector3(0, 0, -2.0 - far * 0.55))
			else:
				cam.position = Vector3(0, 1.7, -8.0 + far)
				cam.look_at(Vector3(0, 1.0 if far < 10.0 else 1.5, -8.0))
			for i in 6:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/%s_%s_%d.png" % [out, id, "wet" if wet > 0.5 else "dry", int(far)])
		if args.has("time"):
			var ms := [0.0, 0.0]
			var rid := get_viewport().get_viewport_rid()
			RenderingServer.viewport_set_measure_render_time(rid, true)
			cam.position = Vector3(0, 1.7, -3.0)
			for i in 2:
				cam.look_at(cam.position + Vector3(-1.0 if i == 0 else 1.0, -0.6, -0.2))
				for f in 25:
					await get_tree().process_frame
					if f > 4:
						ms[i] += RenderingServer.viewport_get_measured_render_time_gpu(rid) / 20.0
			print("SURFACE %s: old %.1f ms, ours %.1f ms" % [id, ms[0], ms[1]])
	get_tree().quit()


func _old(id: String, opts: Dictionary) -> Material:
	if not ResourceLoader.exists(PH % [id, id, "diff"]):
		return null
	var m := ShaderMaterial.new()
	m.shader = load("res://game/art/shaders/kalapur_surface.gdshader")
	for pair: Array in [["diff", "albedo_tex"], ["nor_gl", "normal_tex"], ["rough", "rough_tex"], ["ao", "ao_tex"]]:
		if ResourceLoader.exists(PH % [id, id, pair[0]]):
			m.set_shader_parameter(pair[1], load(PH % [id, id, pair[0]]))
	m.set_shader_parameter("puddle_noise", NightKit.noise(0.02, 256))
	m.set_shader_parameter("uv_scale", SCALE[id])
	for k: String in opts:
		m.set_shader_parameter(k, opts[k])
	return m
