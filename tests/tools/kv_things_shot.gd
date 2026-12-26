extends Node
## Pictures of every piece of clothing, every arm and every person, on nothing: -- --out dir  (then tools/kv/cove/things.py)
func _ready() -> void:
	var a: Dictionary = preload("res://game/core/cmdline.gd").current()
	Graphics.force_tier(0)
	KvSurfaces.unpack = true
	Graphics.set_process(false)
	var v := SubViewport.new()
	v.size = Vector2i(768, 768)
	v.transparent_bg = true
	v.own_world_3d = true
	v.msaa_3d = Viewport.MSAA_4X
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(v)
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color.BLACK
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.62, 0.72, 0.90)
	e.ambient_light_energy = 0.75
	e.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	we.environment = e
	v.add_child(we)
	for q: Array in [[Vector3(-0.8, -0.7, -0.6), Color(1.0, 0.82, 0.62), 2.0], [Vector3(0.9, -0.3, -0.5), Color(0.60, 0.76, 1.0), 0.9], [Vector3(0.5, -0.4, 1.0), Color(1.0, 0.70, 0.40), 1.4]]:
		var l := DirectionalLight3D.new()
		v.add_child(l)
		l.look_at_from_position(Vector3.ZERO, q[0])
		l.light_color = q[1]
		l.light_energy = q[2]
	var c := Camera3D.new()
	c.projection = Camera3D.PROJECTION_ORTHOGONAL
	c.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	v.add_child(c)
	c.current = true
	for who: String in KvBody.PLAYERS if a.has("who") else []:
		var b := _body(v, who)
		b.wear(["rucksack"])
		c.size = 0.62
		await _take(v, c, Vector3(0, 1.60, 0), a.out + "/who_" + who + ".png", 24)
		b.queue_free()
	for who: String in KvSurvivor.BODIES if a.has("faces") else []:      # for the takedown sign (chapter 67)
		var b := _body(v, who)
		c.size = 0.31
		await _take(v, c, Vector3(0, b.bone_at("head").y + 0.045, 0), a.out + "/face_" + who + ".png", 24, 0.32)
		b.queue_free()
	for k: String in KvSupplies.KINDS if a.has("supplies") else {}:      # for the pockets of the roll (chapter 68)
		var n := KvSupplies.make(k)
		v.add_child(n)
		c.size = 0.30
		await _take(v, c, n.get_aabb().get_center(), a.out + "/bag_" + k + ".png", 12, 0.45)
		n.queue_free()
	for k: String in KvChest.KINDS if a.has("chests") else []:           # for the Bazaar (chapter 65), without the sand
		var n := KvChest.make(k)
		v.add_child(n)
		for o in n.get_children():
			if o != n.box and o is Node3D:
				o.visible = false
		c.size = 1.35
		await _take(v, c, Vector3(0, 0.18, 0), a.out + "/chest_" + k + ".png", 12, 0.48)
		n.queue_free()
	if a.has("faces") or a.has("supplies") or a.has("chests"):
		OS.kill(OS.get_process_id())
	for k: String in KvWardrobe.PIECES if a.get("only", "") != "arms" else {}:
		if a.has("just") and k not in str(a.just).split(","):
			continue
		var b := _body(v, KvBody.PLAYERS[0])
		for i in 2:
			await get_tree().process_frame
		for m: Node in b.find_children("*", "GeometryInstance3D", true, false):
			(m as GeometryInstance3D).layers = 0
		b.wear([k])
		c.size = 2.1
		await _take(v, c, Vector3(0, 0.95, 0), a.out + "/" + k + ".png", 60, PI - 0.5 if KvWardrobe.of(k).slot == "back" else 0.42)
		var seen := v.get_texture().get_image().get_used_rect()      # once more, as near as it fits
		if seen.size.x > 0 and maxi(seen.size.x, seen.size.y) < 700:
			var one := c.size / float(v.size.y)
			var off := (Vector2(seen.get_center()) - Vector2(v.size) * 0.5) * one
			var mid := Vector3(0, 0.95, 0) + c.global_basis.x * off.x - c.global_basis.y * off.y
			c.size = maxi(seen.size.x, seen.size.y) * one * 1.3
			await _take(v, c, mid, a.out + "/" + k + ".png", 12, PI - 0.5 if KvWardrobe.of(k).slot == "back" else 0.42)
		b.queue_free()
	for k: String in KvArms.KINDS if not a.has("just") else {}:
		var m := KvArms.make(k)
		var turn := Node3D.new()
		v.add_child(turn)
		turn.add_child(m)
		var box := m.mesh.get_aabb() if m.mesh else AABB()
		for q: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
			var b2: AABB = m.global_transform.affine_inverse() * q.global_transform * q.get_aabb()
			box = b2 if box.size == Vector3.ZERO else box.merge(b2)
		var s := box.size
		var long := s.max_axis_index()
		m.basis = Basis(Vector3(0, 0, 1), -PI / 2) if long == 1 else Basis(Vector3.UP, PI / 2) if long == 2 else Basis()
		if KvGuns.is_gun(k):                 # from its right side: barrel to the right, sights up
			m.basis = Basis(Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0))
		m.position = -(m.basis * box.get_center())
		turn.rotation = Vector3(0.30, -0.22, 0.0) if KvGuns.is_gun(k) else Vector3(0.12, 0.0, 0.0)
		c.size = (s[long] + (0.10 if KvGuns.is_gun(k) else 0.0)) * 1.15
		await _take(v, c, Vector3.ZERO, a.out + "/arm_" + k + ".png", 6)
		turn.queue_free()
	print("DONE")
	OS.kill(OS.get_process_id())


func _body(v: Node, who: String) -> KvBody:
	var b := KvBody.new()
	b.who = who
	v.add_child(b)
	KvWorn.prepare(b)
	b.place(Vector3.ZERO, 0.0)
	return b


func _take(v: SubViewport, c: Camera3D, at: Vector3, file: String, n: int, turn := 0.0) -> void:
	c.look_at_from_position(at + Vector3(0, 0.25, 6.0).rotated(Vector3.UP, turn), at)
	for i in n:
		for b in v.get_children():
			if b is KvBody and not b.is_queued_for_deletion():
				b.move(1.0 / 30.0, Vector3.ZERO, 0.0, Vector3.ZERO)      # cloth hangs only while somebody lives in it
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	v.get_texture().get_image().save_png(file)
	print("SHOT ", file.get_file())
