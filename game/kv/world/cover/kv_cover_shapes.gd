class_name KvCoverShapes
extends RefCounted
## The pieces that fall and the bits that fly (K-33), made once while the game loads.

static var _made := {}


## [[mesh, its box], …]
static func of(kind: String) -> Array:
	if not _made.has(kind):
		var out := []
		for i in 3 if kind != "wood" else 2:
			match kind:
				"plaster": out.append(_plaster(i))
				"brick": out.append(_brick(i))
				"glass": out.append(_glass(i))
				"wood": out.append(_wood(i))
		_made[kind] = out
	return _made[kind]


## A flat piece with a broken edge: `sides` corners, `thick`. In front the face it had, behind and at its edge what it's made of.
static func _plate(seed_: int, wide: Vector2, thick: float, sides: int, front: Color, inside: Color, what: Vector2) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var b := KvBuild.new()
	b.uv2 = what
	var ring := []
	for i in sides:
		var a := TAU * i / sides + rng.randf_range(-0.2, 0.2)
		ring.append(Vector2(cos(a) * wide.x, sin(a) * wide.y) * 0.5 * rng.randf_range(0.62, 1.12))
	var z := thick * 0.5
	for i in sides:
		var p: Vector2 = ring[i]
		var q: Vector2 = ring[(i + 1) % sides]
		for v: Vector2 in [Vector2.ZERO, q, p]:
			b.corner(Vector3(v.x, v.y, z), Vector3(v.x * 2.0, v.y * 2.0, 1.0).normalized(), front * (0.84 + 0.32 * absf(sin(v.x * 131.0 + v.y * 217.0))), v)
		for v: Vector2 in [Vector2.ZERO, p, q]:
			b.corner(Vector3(v.x * 0.94, v.y * 0.94, -z * (1.5 if v == Vector2.ZERO else 1.0)), Vector3(v.x * 3.0, v.y * 3.0, -1.0).normalized(), inside * (0.78 + 0.44 * absf(sin(v.x * 171.0 + v.y * 93.0))), v)
		var out := (p + q).normalized()
		var n := Vector3(out.x, out.y, 0)
		for c: Vector3 in [Vector3(p.x, p.y, z), Vector3(q.x, q.y, z), Vector3(q.x * 0.94, q.y * 0.94, -z), Vector3(p.x, p.y, z), Vector3(q.x * 0.94, q.y * 0.94, -z), Vector3(p.x * 0.94, p.y * 0.94, -z)]:
			b.corner(c, n, inside, Vector2(c.x + c.y, c.z))
	return [b.mesh(KvThings.material()), Vector3(wide.x, wide.y, thick)]


static func _plaster(i: int) -> Array:
	return _plate(40 + i, [Vector2(0.17, 0.13), Vector2(0.12, 0.10), Vector2(0.08, 0.09)][i], [0.022, 0.017, 0.014][i], 9, Color(0.66, 0.62, 0.54, 0.95), Color(0.58, 0.52, 0.43, 0.98), Vector2(KvBuild.MATT, 0))


static func _brick(i: int) -> Array:
	return _plate(50 + i, [Vector2(0.15, 0.075), Vector2(0.11, 0.075), Vector2(0.07, 0.06)][i], [0.10, 0.08, 0.05][i], 6, Color(0.58, 0.30, 0.22, 0.95), Color(0.62, 0.29, 0.19, 0.95), Vector2(KvBuild.MATT, 0))


## Clear, green at its edge.
static func _glass(i: int) -> Array:
	var p := _plate(60 + i, [Vector2(0.18, 0.11), Vector2(0.11, 0.09), Vector2(0.08, 0.05)][i], 0.004, [3, 4, 3][i], Color(0.62, 0.74, 0.70), Color(0.40, 0.62, 0.55), Vector2.ZERO)
	(p[0] as ArrayMesh).surface_set_material(0, KvThings.material(true))
	return p


## A length of board, split at both ends.
static func _wood(i: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = 70 + i
	var b := KvBuild.new()
	b.uv2 = Vector2(KvBuild.WOOD, 0)
	var long: float = [0.26, 0.17][i]
	var high := 0.075
	var z := 0.011
	var teeth := 5
	var skin := Color(0.46, 0.36, 0.27, 0.75)
	var raw := Color(0.70, 0.54, 0.36, 0.9)
	var ends := []
	for k in teeth + 1:
		ends.append(Vector2(-long * 0.5 + rng.randf() * 0.05, long * 0.5 - rng.randf() * 0.05))
	for k in teeth:
		var y0 := high * (float(k) / teeth - 0.5)
		var y1 := high * (float(k + 1) / teeth - 0.5)
		var mid: Vector2 = (ends[k] + ends[k + 1]) * 0.5 + Vector2(-0.02, 0.02) * rng.randf()
		var ym := (y0 + y1) * 0.5
		var line := [Vector2(ends[k].x, y0), Vector2(ends[k].y, y0), Vector2(mid.y, ym), Vector2(ends[k + 1].y, y1), Vector2(ends[k + 1].x, y1), Vector2(mid.x, ym)]
		for t in range(1, 5):
			for v: Vector2 in [line[0], line[t + 1], line[t]]:
				b.corner(Vector3(v.x, v.y, z), Vector3.BACK, skin, v)
			for v: Vector2 in [line[0], line[t], line[t + 1]]:
				b.corner(Vector3(v.x, v.y, -z), Vector3.FORWARD, raw, v)
		for e: Array in [[1, 2], [2, 3], [4, 5], [5, 0]]:
			_edge(b, line[e[0]], line[e[1]], z, raw)
		if k == 0:
			_edge(b, line[0], line[1], z, skin)
		if k == teeth - 1:
			_edge(b, line[3], line[4], z, skin)
	return [b.mesh(KvThings.material()), Vector3(long, high, z * 2.0)]


static func _edge(b: KvBuild, p: Vector2, q: Vector2, z: float, c: Color) -> void:
	var d := (q - p).normalized()
	var n := Vector3(d.y, -d.x, 0)
	for v: Vector3 in [Vector3(p.x, p.y, z), Vector3(q.x, q.y, z), Vector3(q.x, q.y, -z), Vector3(p.x, p.y, z), Vector3(q.x, q.y, -z), Vector3(p.x, p.y, -z)]:
		b.corner(v, n, c, Vector2(v.x + v.y, v.z))


static func crumb() -> Mesh:
	var m := BoxMesh.new()
	m.size = Vector3(0.012, 0.007, 0.019)
	return m


static func spark() -> Mesh:
	var m := BoxMesh.new()
	m.size = Vector3(0.0035, 0.055, 0.0035)
	return m


static func plain() -> Material:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.9
	return m


static func glow() -> Material:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color(3.0, 2.4, 1.8)
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	return m


static func dust() -> Material:
	if not _made.has("dust"):
		var g := Gradient.new()
		g.colors = PackedColorArray([Color(1, 1, 1, 0.85), Color(1, 1, 1, 0.35), Color(1, 1, 1, 0)])
		g.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
		var t := GradientTexture2D.new()
		t.gradient = g
		t.width = 64
		t.height = 64
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(1.0, 0.5)
		var m := StandardMaterial3D.new()
		m.albedo_texture = t
		m.vertex_color_use_as_albedo = true
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		m.billboard_keep_scale = true
		m.roughness = 1.0
		_made.dust = m
	return _made.dust


static func grows() -> Curve:
	var c := Curve.new()
	c.add_point(Vector2(0, 0.25))
	c.add_point(Vector2(0.25, 0.75))
	c.add_point(Vector2(1, 1))
	return c


static func goes() -> Gradient:
	var g := Gradient.new()
	g.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.7), Color(1, 1, 1, 0)])
	g.offsets = PackedFloat32Array([0.0, 0.3, 1.0])
	return g
