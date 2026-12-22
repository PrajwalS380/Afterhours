class_name DocksView
extends RefCounted
## What stands round the first night's docks (D-1591): Kalapur's streets behind the gate and west of the yard, a
## loaded ship under its cranes across the basin, far shore lights, and paint on the road and yard. Looks only, all
## of it outside the walls, on the far water or flat on the ground. Not built on servers.

const Y := DockMarkings.Y


## Returns the town's materials in the order its lights go out at dawn (`order`: the blackout order of the intro).
static func dress(root: Node3D, order: Array) -> Array[ShaderMaterial]:
	var mats: Array[ShaderMaterial] = []
	if DisplayServer.get_name() == "headless":
		return mats
	for i: int in order:
		var m: ShaderMaterial = TracksideParts.material().duplicate()
		mats.append(m)
		var mi := MeshInstance3D.new()
		mi.name = "Town%d" % i
		mi.mesh = TracksideParts.section(i, [1.0])
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if i < 4:      # behind the back gate, facing the road
			mi.position = Vector3(-88.0 + i * 40.0, 2.0, 6.0)
		else:          # west of the warehouse and the yard, facing east
			mi.transform = Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(-26.0, 2.0, 8.0 - (i - 4) * 40.0))
		root.add_child(mi)
	var land := StandardMaterial3D.new()
	land.albedo_color = Color(0.1, 0.1, 0.1)
	land.roughness = 0.9
	for slab: Array in [[Vector3(-46, -0.95, 64), Vector3(180, 1.8, 118)], [Vector3(-90, -0.95, -64), Vector3(130, 1.8, 160)], [Vector3(150, -0.7, -60), Vector3(80, 2.6, 230)]]:
		var b := BoxMesh.new()
		b.size = slab[1]
		NightKit.mesh(root, b, land, slab[0])
	# Across the basin: the ship, her cranes behind her, their booms out over the deck.
	PortView._look(root, "port_ship", PortView.ship, Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(94, -3.0, -66)), 460.0)
	for z: float in [-104.0, -62.0, -20.0]:
		PortView._look(root, "port_sts", PortView.quay_crane, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(119, 0.6, z)), 460.0)
	root.add_child(_shore())
	root.add_child(_paint())
	return mats


## The far shore: a low dark hill line with a long row of small lights, past the jetty's end and the open bay.
static func _shore() -> MeshInstance3D:
	var k := PartKit.new(false)
	k.custom_mats["shore_warm"] = NightKit.glow_mat(Color(1.0, 0.66, 0.32), 2.2)
	k.custom_mats["shore_white"] = NightKit.glow_mat(Color(0.85, 0.92, 1.0), 2.2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 317
	for i in 46:
		var a := deg_to_rad(-118.0 + i * 3.1)                     # from the south-west round to the east
		var d := Vector3(sin(a + PI * 0.5), 0, -cos(a + PI * 0.5) * 1.0)
		var p := Vector3(0, 0, -110) + Vector3(cos(a), 0, sin(a)) * 262.0
		k.box("raw", Color(0.018, 0.022, 0.03), p + Vector3(0, 2.0 + 3.0 * sin(i * 0.7) + rng.randf() * 3.0, 0), Vector3(16, 14, 16), Basis(Vector3.UP, -a))
		var near := Vector3(0, 0, -110) + Vector3(cos(a), 0, sin(a)) * 250.0
		for j in 3:
			k.box("shore_warm" if rng.randf() < 0.7 else "shore_white", Color.WHITE,
				near + Vector3(d.x * rng.randf_range(-7, 7), rng.randf_range(0.5, 6.0), d.z * rng.randf_range(-7, 7)), Vector3(0.55, 0.45, 0.55))
	var mi := MeshInstance3D.new()
	mi.name = "FarShore"
	mi.mesh = k.mesh()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


static func _paint() -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 317
	var w := DockMarkings.WHITE
	var yel := DockMarkings.YELLOW
	for x: float in [-5.4, 5.3]:                                  # the road's edges and its dashed middle
		DockMarkings._stroke(st, rng, Vector3(x, Y, 3.5), Vector3(x, Y, -39.0), 0.14, yel if x > 0.0 else w)
	for i in 8:
		DockMarkings._stroke(st, rng, Vector3(0, Y, 1.0 - i * 5.0), Vector3(0, Y, -1.4 - i * 5.0), 0.12, w)
	DockMarkings._arrow(st, rng, Vector3(-2.6, Y, -5.0), -1.0)
	DockMarkings._arrow(st, rng, Vector3(2.6, Y, -30.0), 1.0)
	for z: float in [-6.0, -24.0]:                                # keep clear in front of the warehouse doors
		for i in 6:
			DockMarkings._stroke(st, rng, Vector3(-5.2, Y, z - 2.4 + i * 0.9), Vector3(-3.8, Y, z - 1.5 + i * 0.9), 0.12, yel)
	for i in 12:                                                  # the yard's entrance
		DockMarkings._stroke(st, rng, Vector3(-6.0 + i * 1.05, Y, -45.4), Vector3(-5.2 + i * 1.05, Y, -43.4), 0.16, yel)
	for x: float in [-3.4, 3.4]:                                  # the truck lane down to the jetty
		DockMarkings._stroke(st, rng, Vector3(x, Y, -57.5), Vector3(x, Y, -71.0), 0.14, w)
	for n in 10:                                                  # empty bays across the middle, numbered
		var x0 := -21.0 + n * 4.3
		if absf(x0 + 1.5) < 5.0:
			continue
		for e: float in [0.0, 3.0]:
			DockMarkings._stroke(st, rng, Vector3(x0 + e, Y, -58.0), Vector3(x0 + e, Y, -70.6), 0.12, w)
		DockMarkings._stroke(st, rng, Vector3(x0, Y, -58.0), Vector3(x0 + 3.0, Y, -58.0), 0.12, w)
		DockMarkings._stroke(st, rng, Vector3(x0, Y, -70.6), Vector3(x0 + 3.0, Y, -70.6), 0.12, w)
		DockMarkings._text(st, rng, "%s%d" % ["C" if n < 5 else "D", n + 1], Vector3(x0 + 1.5, Y, -59.6), 0.13, w)
	var mi := MeshInstance3D.new()
	mi.name = "GroundPaint"
	mi.mesh = st.commit()
	var m := ShaderMaterial.new()
	m.shader = preload("res://game/art/shaders/ground_paint.gdshader")
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi
