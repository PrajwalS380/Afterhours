extends Node3D
## The versions of a house beside each other, from the same place (K-11).
##   … kv_versions_render.tscn -- --in <dir with .glb> --out <dir> --only N4 [--night]
## Pictures: <id>_<metres>_<version>.png

const FROM := {4.0: ["house", "plain"], 8.0: ["house", "plain", "middle"], 45.0: ["middle", "far"]}


func _ready() -> void:
	KvSurfaces.unpack = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	Graphics.set_process(false)
	RenderingServer.render_loop_enabled = false
	get_viewport().msaa_3d = Viewport.MSAA_2X
	get_viewport().scaling_3d_scale = 1.0
	get_viewport().use_occlusion_culling = false
	var args := OS.get_cmdline_user_args()
	var arg := func(n: String, d: String) -> String:
		var i := args.find(n)
		return args[i + 1] if i >= 0 and i + 1 < args.size() else d
	var dir: String = arg.call("--out", "user://versions")
	DirAccess.make_dir_recursive_absolute(dir)
	var night := "--night" in args
	KvLane.daylight(self)
	var env: Environment = (get_child(-2) as WorldEnvironment).environment
	(get_child(-1) as DirectionalLight3D).rotation_degrees = Vector3(-42, -35, 0)
	(get_child(-1) as DirectionalLight3D).visible = not night
	if night:
		env.background_color = Color(0.02, 0.03, 0.045)
		env.ambient_light_energy = 0.08
		env.tonemap_mode = Environment.TONE_MAPPER_AGX
		env.tonemap_exposure = 1.6
	var ground := MeshInstance3D.new()
	var flat := PlaneMesh.new()
	flat.size = Vector2(140, 140)
	ground.mesh = flat
	ground.material_override = KvSurfaces.material("slab", true)
	add_child(ground)
	var cam := Camera3D.new()
	add_child(cam)
	cam.make_current()
	for id: String in String(arg.call("--only", "N4")).split(","):
		var h := KvHouse.read(String(arg.call("--in", "")) + "/" + id)
		add_child(h)
		ground.position.y = -h.told.size.up
		if night:
			h.lights(1)
			h.shine(1.0, 0.35)
		await get_tree().process_frame
		var w: float = h.told.size.wide
		for far: float in FROM:
			cam.fov = 60.0 if far < 30.0 else 14.0
			cam.look_at_from_position(Vector3(w * 0.5 + far * 0.45, 1.3, far * 0.9), Vector3(w * 0.5, minf(3.0, h.told.size.storeys * 1.6), 0))
			for kind: String in FROM[far]:
				h.look_from(cam.position)
				for n: String in h.parts:
					if n.get_slice("_", 0) in ["house", "plain", "middle", "far"]:
						h.parts[n].visible = n.get_slice("_", 0) == kind
						if n != "house":
							KvHouse._fade(h.parts[n], 1.0)
				await get_tree().process_frame
				RenderingServer.force_draw()
				get_viewport().get_texture().get_image().save_png("%s/%s_%d_%s.png" % [dir, id, far, kind])
		h.queue_free()
	print("VERSIONS DONE")
	get_tree().quit()
