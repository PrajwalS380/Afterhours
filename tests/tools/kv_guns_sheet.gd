extends Node
## All guns on one sheet, from the right side and from behind at an angle, near as the eye sees them.
##   xvfb-run -a godot --path . --resolution 1500x1080 res://tests/tools/kv_guns_sheet.tscn -- --out FILE.png [--only a,b] [--view side|back|left]
## With looks: --only kestrel/night_bus,bow/kite [--tall 0.3: m of the picture for each row] [--at 0.2: m from the middle]

func _ready() -> void:
	var a: Dictionary = preload("res://game/core/cmdline.gd").current()
	KvSurfaces.unpack = true
	Graphics.set_process(false)
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.20, 0.21, 0.22)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.70, 0.78, 0.90)
	e.ambient_light_energy = 0.75
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	we.environment = e
	add_child(we)
	for q: Array in [[Vector3(-38, 40, 0), Color(1.0, 0.93, 0.84), 3.0], [Vector3(-15, 160, 0), Color(0.6, 0.75, 1.0), 1.1]]:
		var l := DirectionalLight3D.new()
		l.rotation_degrees = q[0]
		l.light_color = q[1]
		l.light_energy = q[2]
		add_child(l)
	var kinds: Array = Array(str(a.only).split(",")) if a.has("only") else KvGuns.KINDS.keys()
	var view := str(a.get("view", "side"))
	var cols := 1 if kinds.size() <= 2 else 2
	var rows := ceili(kinds.size() / float(cols))
	var c := Camera3D.new()
	c.projection = Camera3D.PROJECTION_ORTHOGONAL
	var tall := float(a.get("tall", 0.46))
	c.size = tall * rows
	add_child(c)
	c.look_at_from_position(Vector3(0, 0, 5), Vector3.ZERO, Vector3.UP)
	c.current = true
	for i in kinds.size():
		var g := str(kinds[i]).get_slice("/", 0)
		var n: MeshInstance3D = KvGuns.make(g) if KvGuns.KINDS.has(g) else KvGunShape.held(g)
		if n is KvGunShape:
			n.by_itself = false
			if str(kinds[i]).contains("/"):
				KvGunLook.dress(n, str(kinds[i]).get_slice("/", 1))
			n.set_level(str(a.get("level", "near")))
		add_child(n)
		var turn := Basis(Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0))      # y → right, z → up
		if view == "left":
			turn = Basis(Vector3.UP, PI) * turn
		elif view == "back":
			turn = Basis(Vector3.RIGHT, 0.35) * Basis(Vector3.UP, 0.75) * turn
		var long: float = KvArms.LONG.get(str(kinds[i]).get_slice("/", 0), 0.28)
		n.transform = Transform3D(turn, Vector3((i % cols - (cols - 1) / 2.0) * tall * rows * get_viewport().get_visible_rect().size.aspect() / cols, ((rows - 1) / 2.0 - i / cols) * tall, 0))
		n.position -= turn * Vector3(0, (long - 0.30) / 2.0 if long > 0.3 else long / 2.0, -0.02)
		n.position -= turn * Vector3(0, float(a.get("at", 0.0)), 0)
		var tris := 0
		for m: MeshInstance3D in [n] + n.find_children("*", "MeshInstance3D", true, false):
			for s in m.mesh.get_surface_count() if m.mesh else 0:
				tris += (m.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3
		print("GUN %s %d triangles" % [kinds[i], tris])
	for i in int(a.get("wait", 12)):
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(str(a.out))
	OS.kill(OS.get_process_id())
