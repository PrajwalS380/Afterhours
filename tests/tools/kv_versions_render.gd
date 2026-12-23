extends Node3D
## The versions of a house beside each other, from the same place (K-11).
##   … kv_versions_render.tscn -- --in <dir with .glb> --out <dir> --only N4 [--night]
##   … --walk --level weak|middle|strong: walks through both changes in small steps, and says how much each picture differs
##   from the one before (0 to 255, on average), while a version comes and before and after it.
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
		if "--walk" in args:
			KvHouse.level = arg.call("--level", "middle")
			for end: float in KvHouse.ENDS:
				await _walk(h, cam, end, "%s/%s_walk_%s_%d" % [dir, id, KvHouse.level, end])
			h.queue_free()
			continue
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


func _walk(h: KvHouse, cam: Camera3D, end: float, path: String) -> void:
	var step := 0.04 if end < 20.0 else 0.1
	if end > 20.0 and not h.find_children("*", "OmniLight3D", true, false).is_empty():      # so far away the engine's own lamps are off, and the rooms shine by themselves (K-16)
		for o: Node3D in h.find_children("*", "OmniLight3D", true, false):
			o.visible = false
		h.shine(1.0, 1.0)
	cam.fov = 60.0 if end < 20.0 else 12.0                   # so far away a house is a few dots: look through a glass
	var last := PackedByteArray()
	var calm := [0.0, 0.0, 0]
	var change := [0.0, 0.0, 0]
	var k := 0
	var far := end + 0.8
	while far > end - KvHouse.FADE - 0.8:
		cam.position = Vector3(h.told.size.wide * 0.35, 1.6, far)
		cam.rotation = Vector3(0.12, 0.25, 0) if end < 20.0 else Vector3(0.02, 0.0, 0)
		h.look_from(cam.position)
		await get_tree().process_frame
		RenderingServer.force_draw()
		var i := get_viewport().get_texture().get_image()
		if k % 12 == 0:
			i.save_png("%s_%02d.png" % [path, k])
		var z: Dictionary = h.told.size                      # only the front of the house counts, not the ground that moves by
		var front := Rect2(cam.unproject_position(Vector3(0, z.storeys * z.storey, 0)), Vector2.ZERO).expand(cam.unproject_position(Vector3(z.wide, 0, 0)))
		var dots := Vector2(i.get_size()) / get_viewport().get_visible_rect().size
		i = i.get_region(Rect2i(front.position * dots, front.size * dots).intersection(Rect2i(Vector2i.ZERO, i.get_size())))
		i.resize(96, 96, Image.INTERPOLATE_LANCZOS)          # as eyes see it: dots melt into one another
		i.convert(Image.FORMAT_L8)
		var now := i.get_data()
		if not last.is_empty():
			var sum := 0
			for q in now.size():
				sum += absi(now[q] - last[q])
			var d := sum / float(now.size())
			var to: Array = change if h._next > 0.0 or far + step > end else calm
			if far + step > end and far > end:
				to = calm
			if "--steps" in OS.get_cmdline_user_args():
				print("STEP %.2f m, next %.2f: %.2f" % [far, h._next, d])
			to[0] += d
			to[1] = maxf(to[1], d)
			to[2] += 1
		last = now
		k += 1
		far -= step
	print("WALK %s: while it changes %.2f on average, %.2f at most; else %.2f on average, %.2f at most" % [path.get_file(), change[0] / change[2], change[1], calm[0] / calm[2], calm[1]])
