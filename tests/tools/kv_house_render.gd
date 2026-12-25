extends Node3D
## Pictures of houses from the house maker (K-06, K-09).
##   … kv_house_render.tscn -- --in <dir with .glb> --out <dir> [--only N4] [--low] [--views street,back,cut,top,room,stairs,shop,in:<use>,to:<use>,"at:x y z x y z"]

func _ready() -> void:
	KvSurfaces.unpack = true
	Graphics.set_process(false)
	RenderingServer.render_loop_enabled = false            # one drawn picture for each view: much faster here
	var low := "--low" in OS.get_cmdline_user_args()       # as a weak phone draws it: fewer dots, lamps without shadows
	get_viewport().msaa_3d = Viewport.MSAA_DISABLED if low else Viewport.MSAA_2X
	get_viewport().scaling_3d_scale = 0.7 if low else 1.0
	get_viewport().texture_mipmap_bias = 0.0
	var args := OS.get_cmdline_user_args()
	var arg := func(n: String, d: String) -> String:
		var i := args.find(n)
		return args[i + 1] if i >= 0 and i + 1 < args.size() else d
	var src: String = arg.call("--in", "user://houses")
	var dir: String = arg.call("--out", "user://house_pictures")
	DirAccess.make_dir_recursive_absolute(dir)
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.62, 0.68, 0.74)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.72, 0.8, 0.9)
	e.ambient_light_energy = 0.55
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	we.environment = e
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color(1, 0.93, 0.82)
	sun.light_energy = 1.5
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 60
	add_child(sun)
	var lamp := OmniLight3D.new()
	lamp.light_color = Color(1, 0.82, 0.6)
	lamp.omni_range = 9
	lamp.light_energy = 1.6
	lamp.shadow_enabled = true
	add_child(lamp)
	var cam := Camera3D.new()
	cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(cam)
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(80, 80)
	ground.mesh = pm
	ground.material_override = KvSurfaces.material("slab", true, true)
	add_child(ground)
	for f in DirAccess.get_files_at(src):
		var id := f.get_basename()
		if not f.ends_with(".glb") or arg.call("--only", id) != id:
			continue
		var h := KvHouse.read(src.path_join(id))
		add_child(h)
		var inp: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(src.path_join(id + ".json"))).get("size", {})
		var w: float = inp.wide
		var d: float = inp.deep
		var top: float = inp.storeys * inp.storey
		var sl: float = inp.slope
		ground.position = Vector3(w / 2, -inp.up - sl * w / 2, -d / 2)
		ground.rotation = Vector3(0, 0, -atan(sl))
		print("HOUSE %s: %d triangles, %d marks, refused %s" % [id, h.triangles, h.marks.all.size(), h.marks.problems])
		var blocks: Array[MeshInstance3D] = []
		for side in 2:                                     # plain neighbours, where a wall is shared
			var high: float = inp.next[side]
			if high > 0.5:
				var b := MeshInstance3D.new()
				var bm := BoxMesh.new()
				bm.size = Vector3(4, high + 1.5, d)
				b.mesh = bm
				b.position = Vector3(-2.0 if side == 0 else w + 2.0, high / 2 - 0.75, -d / 2)
				b.material_override = KvSurfaces.material("lime_wash", true)
				h.add_child(b)
				blocks.append(b)
		var size := maxf(w, top + 3.0)
		var own: Array[OmniLight3D] = []
		var mid := Vector3(w / 2, top * 0.5, 0)
		for v: String in (arg.call("--views", "street,back,cut,top,room,stairs") as String).split(","):
			cam.projection = Camera3D.PROJECTION_PERSPECTIVE
			cam.fov = 50
			cam.near = 0.05
			lamp.visible = v in ["room", "stairs"]
			sun.rotation_degrees = Vector3(-42, -35, 0)
			var night := v.ends_with("_night") or v.substr(0, 3) in ["in:", "to:", "at:"]
			sun.visible = not night
			e.background_color = Color(0.02, 0.03, 0.045) if night else Color(0.62, 0.68, 0.74)
			e.ambient_light_energy = 0.05 if night else 0.55
			e.tonemap_mode = Environment.TONE_MAPPER_AGX if night else Environment.TONE_MAPPER_FILMIC
			e.tonemap_exposure = 1.6 if night else 1.0
			if night and own.is_empty():
				own = h.lights(0 if low else 2)
			for o in own:
				o.visible = night
			h.shine(1.0 if night else 0.0)
			if v.begins_with("at:"):                       # from where to where: "at:x y z x y z"
				var q := v.substr(3).split_floats(" ")
				cam.look_at_from_position(Vector3(q[0], q[1], q[2]), Vector3(q[3], q[4], q[5]))
			if v.begins_with("day:"):                      # the same with soft light and one lamp in the middle of the way
				var q := v.substr(4).split_floats(" ")
				cam.fov = 78
				cam.look_at_from_position(Vector3(q[0], q[1], q[2]), Vector3(q[3], q[4], q[5]))
				lamp.visible = true
				lamp.position = cam.position.lerp(Vector3(q[3], q[4], q[5]), 0.5) + Vector3(0, 0.7, 0)
			if v.begins_with("to:"):                       # the same room from the other side
				for r: Dictionary in h.told.rooms:
					if r.use == v.substr(3):
						cam.fov = 82
						cam.look_at_from_position(Vector3(r.x[1] - 0.4, r.y + 1.65, r.z[0] + 0.5), Vector3(r.x[0], r.y + 1.1, r.z[1] - 0.6))
						break
			if v.begins_with("in:"):                       # a room by its use, seen from the corner nearest to the street
				for r: Dictionary in h.told.rooms:
					if r.use == v.substr(3):
						cam.fov = 82
						cam.look_at_from_position(Vector3(r.x[0] + 0.45, r.y + 1.65, r.z[1] - 0.95), Vector3(r.x[1], r.y + 1.25, r.z[0] + 0.3))
						break
			match v.trim_suffix("_night"):
				"street":
					cam.look_at_from_position(Vector3(w * 0.5 - size * 0.62, 1.7, size * 1.05), mid)
				"eye":
					cam.look_at_from_position(Vector3(w * 0.5 + 2.2, 1.1, 3.4), Vector3(w * 0.4, 2.0, 0))
				"shop":                                      # from the street through the open shutter
					cam.fov = 55
					cam.look_at_from_position(Vector3(w * 0.5 + 1.0, 1.35, 1.6), Vector3(w * 0.36, 0.95, -2.2))
				"back":
					sun.rotation_degrees = Vector3(-42, 150, 0)
					cam.look_at_from_position(Vector3(w * 0.5 + size * 0.7, top * 0.75, -d - size * 1.05), Vector3(w / 2, top * 0.45, -d))
				"top":
					cam.look_at_from_position(Vector3(w * 0.5 - size * 0.8, top + size * 0.75, size * 0.7), Vector3(w / 2, top * 0.75, -d / 2))
				"cut":
					sun.rotation_degrees = Vector3(-35, -75, 0)
					cam.projection = Camera3D.PROJECTION_ORTHOGONAL
					cam.size = maxf(top + 4.6, (d + 2.6) * 0.625)
					cam.look_at_from_position(Vector3(w + 20, top * 0.5 + 0.5, -d / 2), Vector3(0, top * 0.5 + 0.5, -d / 2))
					cam.near = 20.0 + w - float(inp.cut)
				"corner":                                    # the worst broken place on the front, from an arm's length
					var b: Array = h.told.broken.filter(func(q: Dictionary) -> bool: return q.face == "front")
					cam.look_at_from_position(Vector3(b[0].u + 0.9, b[0].y + 0.55, 1.35), Vector3(b[0].u + 0.35, b[0].y + 0.1, 0))
				"meter":
					var q: KvMarks.Mark = h.marks.all.filter(func(k: KvMarks.Mark) -> bool: return k.data.kind == "power")[0]
					cam.look_at_from_position(q.at.origin + Vector3(0.75, 0.25, 1.5), q.at.origin + Vector3(-0.2, 0.35, 0))
				"room":
					var r: Array = inp.room
					cam.fov = 75
					cam.look_at_from_position(Vector3(r[0] + 0.3, r[4] + 1.6, -r[3] + 0.3), Vector3(r[1] - 0.6, r[4] + 1.1, -r[2] - 0.2))
					lamp.position = Vector3((r[0] + r[1]) / 2, r[4] + 2.3, -(r[2] + r[3]) / 2)
				"stairs":
					var r: Array = inp.hall
					if r.is_empty():
						continue
					cam.fov = 80
					var left: bool = inp.stairs_left
					cam.look_at_from_position(Vector3((r[1] - 0.3) if left else (r[0] + 0.3), r[4] + 1.6, -r[2] - 0.15), Vector3((r[0] + r[1]) / 2, r[4] + 1.5, -r[3]))
					lamp.position = Vector3((r[0] + r[1]) / 2, r[4] + 2.4, -r[2] - 0.5)
			for b in blocks:
				b.visible = v != "cut"
			var t0 := Time.get_ticks_msec()
			for i in 3:
				await get_tree().process_frame
			var t1 := Time.get_ticks_msec()
			RenderingServer.force_draw()
			print("  picture %s: waited %d ms, drew %d ms" % [v, t1 - t0, Time.get_ticks_msec() - t1])
			get_viewport().get_texture().get_image().save_png(dir.path_join("%s_%s.png" % [id, v.replace(":", "_").replace(" ", "_")]))
		h.queue_free()
	print("HOUSES DONE")
	get_tree().quit()
