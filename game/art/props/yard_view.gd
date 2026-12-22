class_name YardView
extends RefCounted
## What stands round and lies on a square walled yard (D-1592): the training range and the bot practice yard. The
## town over the walls, the ground drawn in tiles so a phone lights each with its nearest lamps, painted lanes, and
## the range's backstop. Looks only; not built on servers.


static func headless() -> bool:
	return DisplayServer.get_name() == "headless"


## Kalapur's streets over all four walls of a yard that reaches `half` metres from its middle.
static func town(root: Node3D, half: float) -> void:
	town_round(root, Vector2(half, half))


static func town_round(root: Node3D, half: Vector2) -> void:
	if headless():
		return
	for side in 4:
		var run := half.x if side % 2 == 0 else half.y
		var dist := half.y if side % 2 == 0 else half.x
		var n := int(ceil((run * 2.0 + 60.0) / TracksideParts.L))
		for i in n:
			var mi := MeshInstance3D.new()
			mi.name = "Town%d_%d" % [side, i]
			mi.mesh = TracksideParts.section((side * 3 + i * 5) % 8, [1.0])
			mi.material_override = TracksideParts.material()
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var b := Basis(Vector3.UP, side * PI * 0.5)
			mi.transform = Transform3D(b, b * Vector3((i - (n - 1) * 0.5) * TracksideParts.L, 0.5, dist - 6.0))
			root.add_child(mi)


## Hides `floor`'s own mesh and draws the same square as `n` × `n` tiles in `mat`.
static func tiles(floor: StaticBody3D, width: float, n: int, mat: Material) -> void:
	if headless():
		return
	for ch in floor.get_children():
		if ch is MeshInstance3D:
			(ch as MeshInstance3D).visible = false
	var pm := PlaneMesh.new()
	pm.size = Vector2.ONE * (width / n)
	pm.material = mat
	for i in n:
		for j in n:
			var mi := MeshInstance3D.new()
			mi.name = "Tile%d_%d" % [i, j]
			mi.mesh = pm
			mi.position = Vector3((i - (n - 1) * 0.5) * width / n, 0.5, (j - (n - 1) * 0.5) * width / n)
			floor.add_child(mi)


## Dry old yard concrete with a few puddles, brighter than a road.
static func concrete() -> ShaderMaterial:
	var m := NightKit.wet_road(0.67)
	m.set_shader_parameter("base_color", Color(0.24, 0.235, 0.225))
	m.set_shader_parameter("refl_windows", 0.35)
	return m


## The range's paint: a double yellow firing line, seven lanes with numbers, a cross-line every 10 m.
static func range_paint(line_z: float, length: float) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1592
	var y := DockMarkings.Y
	var w := DockMarkings.WHITE
	for dz: float in [0.0, 0.35]:
		DockMarkings._stroke(st, rng, Vector3(-12, y, line_z + dz), Vector3(12, y, line_z + dz), 0.16, DockMarkings.YELLOW)
	for i in 8:
		var x := -5.2 + i * 2.4
		if i > 0:   # the first lane line is the range's own
			DockMarkings._stroke(st, rng, Vector3(x, y, line_z - 0.6), Vector3(x, y, line_z - length), 0.08, w)
		if i < 7:
			DockMarkings._text(st, rng, str(i + 1), Vector3(x + 1.2, y, line_z - 1.6), 0.13, w)
	for k in range(1, int(length / 10.0) + 1):
		DockMarkings._stroke(st, rng, Vector3(-5.2, y, line_z - k * 10.0), Vector3(11.6, y, line_z - k * 10.0), 0.08, w)
	var mi := MeshInstance3D.new()
	mi.name = "RangePaint"
	mi.mesh = st.commit()
	var m := ShaderMaterial.new()
	m.shader = preload("res://game/art/shaders/ground_paint.gdshader")
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## The backstop, `w` metres wide along x, its face toward +z: an earth bank, tyres along its foot, sleepers holding
## the top, and seven target frames with scoring rings standing in front, one a lane.
static func backstop(k: PartKit, w: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 92
	for i in int(w * 2.2):
		var x := rng.randf_range(-w * 0.5, w * 0.5)
		var u := rng.randf()
		k.blob("raw", Color(0.115, 0.085, 0.058) * rng.randf_range(0.75, 1.25), Vector3(x, 0.15 + u * 2.3, 0.9 - u * 1.9),
			Vector3(rng.randf_range(0.8, 1.5), rng.randf_range(0.35, 0.6), rng.randf_range(0.6, 0.9)), Basis(Vector3.UP, rng.randf() * TAU), 0.8, 10, 6)
	k.box("raw", Color(0.105, 0.08, 0.055), Vector3(0, 0.9, -0.7), Vector3(w, 1.8, 1.8))
	k.box("raw", Color(0.105, 0.08, 0.055), Vector3(0, 0.7, 0.2), Vector3(w, 2.2, 0.8), Basis(Vector3.RIGHT, -0.7))
	for i in int(w / 0.72):                                      # old tyres, laid flat in two courses
		for c in 2:
			var at := Vector3(-w * 0.5 + 0.36 + i * 0.72 + c * 0.36, 0.12 + c * 0.23, 1.75 + rng.randf_range(-0.04, 0.04))
			k.torus("raw", Color(0.022, 0.022, 0.024), at, Vector3.UP, 0.25, 0.11, 18, 8)
	for i in int(w / 2.6):                                       # sleepers along the crest
		k.box("raw", Color(0.1, 0.075, 0.05).darkened(rng.randf_range(0.0, 0.3)), Vector3(-w * 0.5 + 1.3 + i * 2.6, 2.75, -0.9), Vector3(2.5, 0.24, 0.26), Basis(Vector3.UP, rng.randf_range(-0.02, 0.02)))
	for i in 7:
		var x := -4.0 + i * 2.4 - 3.2
		for sx: float in [-0.5, 0.5]:
			k.box("raw", Color(0.3, 0.21, 0.12), Vector3(x + sx, 0.95, 2.6), Vector3(0.05, 1.9, 0.05))
		k.box("raw", Color(0.62, 0.56, 0.44), Vector3(x, 1.25, 2.6), Vector3(1.0, 1.25, 0.012))
		for r in 5:
			k.torus("raw", Color(0.04, 0.04, 0.045), Vector3(x, 1.25, 2.608), Vector3.BACK, 0.09 + r * 0.095, 0.006, 26, 4)
		k.cyl("raw", Color(0.04, 0.04, 0.045), Vector3(x, 1.25, 2.6), Vector3(x, 1.25, 2.612), 0.075, -1.0, 20)
		for h in 9:                                              # old holes, patched and not
			var a := rng.randf() * TAU
			var d := absf(rng.randfn(0, 0.22))
			k.cyl("raw", Color(0.03, 0.03, 0.03) if h % 3 else Color(0.75, 0.72, 0.66), Vector3(x + cos(a) * d, 1.25 + sin(a) * d, 2.6), Vector3(x + cos(a) * d, 1.25 + sin(a) * d, 2.61), 0.011, -1.0, 8)
