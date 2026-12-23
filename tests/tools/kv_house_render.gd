extends Node3D
## Pictures of houses from the house maker (K-06).
##   … kv_house_render.tscn -- --in <dir with .glb> --out <dir> [--only N4] [--views street,back,cut,top,room,stairs]

func _ready() -> void:
	KvSurfaces.unpack = true
	Graphics.set_process(false)
	get_viewport().msaa_3d = Viewport.MSAA_4X
	get_viewport().scaling_3d_scale = 1.0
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
		var mid := Vector3(w / 2, top * 0.5, 0)
		for v: String in (arg.call("--views", "street,back,cut,top,room,stairs") as String).split(","):
			cam.projection = Camera3D.PROJECTION_PERSPECTIVE
			cam.fov = 50
			cam.near = 0.05
			lamp.visible = v in ["room", "stairs"]
			sun.rotation_degrees = Vector3(-42, -35, 0)
			match v:
				"street":
					cam.look_at_from_position(Vector3(w * 0.5 - size * 0.62, 1.7, size * 1.05), mid)
				"eye":
					cam.look_at_from_position(Vector3(w * 0.5 + 2.2, 1.1, 3.4), Vector3(w * 0.4, 2.0, 0))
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
			for i in 4:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(dir.path_join("%s_%s.png" % [id, v]))
		h.queue_free()
	print("HOUSES DONE")
	get_tree().quit()
