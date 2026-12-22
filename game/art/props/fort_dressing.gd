class_name FortDressing
extends RefCounted
## The Fort as a royal ruin at night (D-1588): amber floodlights washing the walls the way the great forts are lit,
## domed pavilions (chhatris) on the corner towers and the keep, blind arches along the walls, a carved front round each
## gate with a banner either side, worn tracks up to the gates, grass, stones and thorn bushes on the hill, and the old
## town with its lit windows round the foot of it. All looks only: nothing here collides, blocks a shot or hides a body
## (tufts are ankle high and the bushes stand at the hill's edge). Not built on servers.

const H := FortLayout.HALF
const SAND := Color(0.32, 0.23, 0.14)
const DARK := Color(0.1, 0.07, 0.045)
const GOLD := Color(0.55, 0.38, 0.1)
const CLOTH := Color(0.05, 0.13, 0.2)
const FLOOD := Color("ffb060")
const TOWN_R := 128.0                          ## where the old town starts, past the hill's edge wall


static func dress(fort: Node3D) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var corners := []
	for cx: float in [-1.0, 1.0]:
		for cz: float in [-1.0, 1.0]:
			corners.append(Transform3D(Basis.from_scale(Vector3.ONE * 1.12), Vector3(cx * (H - 1.5), FortLayout.WALK_Y + 2.0, cz * (H - 1.5))))
	var t := FortLayout.TOWER
	for cx: float in [-1.0, 1.0]:
		for cz: float in [-1.0, 1.0]:
			corners.append(Transform3D(Basis.from_scale(Vector3(0.36, 0.46, 0.36)), t + Vector3(cx * 4.72, FortLayout.TOWER_TOP_Y + 1.4, cz * 4.72)))
	_many(fort, "Chhatris", corners, chhatri, 260.0)
	for side in 4:   # each wall's stonework is its own mesh, so its own floods reach it (at most 8 lamps a mesh)
		var panels := []
		var inner := []
		var yaw := side * PI * 0.5
		var b := Basis(Vector3.UP, yaw)
		for i in 9:
			var x := -24.0 + i * 6.0
			if not _open_at(side, x, 4.6):
				panels.append(Transform3D(b, b * Vector3(x, 0.9, H + 0.02)))
				inner.append(Transform3D(b * Basis(Vector3.UP, PI), b * Vector3(x, 0.0, H - FortLayout.WALL_T - 0.02)))
		_many(fort, "WallArches%d" % side, panels, arch, 170.0)
		_many(fort, "InnerArches%d" % side, inner, arch, 90.0)
	for id: String in FortLayout.GATES:
		var g: Vector3 = FortLayout.GATES[id]
		_many(fort, "GateFront_" + id, [Transform3D(Basis(Vector3.UP, atan2(g.x, g.z)), g)], gate_front, 200.0)
	_ground(fort)
	_floods(fort)
	_town(fort)


## True where a gate or a weak section takes the wall. Side 0 south, 1 east, 2 north, 3 west; `x` in the side's frame.
static func _open_at(side: int, x: float, reach: float) -> bool:
	var at := Basis(Vector3.UP, side * PI * 0.5) * Vector3(x, 0, H)
	for p: Vector3 in FortLayout.GATES.values():
		if at.distance_to(p) < 9.0:   # the gate's own front, with its balconies and banners, goes there
			return true
	for p: Vector3 in FortLayout.BREACHES.values():
		if at.distance_to(p) < reach + 1.4:
			return true
	return false


static func _many(root: Node3D, node_name: String, xfs: Array, build: Callable, far: float) -> void:
	var k := PartKit.new(false)
	build.call(k)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = k.mesh()
	mm.instance_count = xfs.size()
	for i in xfs.size():
		mm.set_instance_transform(i, xfs[i])
	var mi := MultiMeshInstance3D.new()
	mi.name = node_name
	mi.multimesh = mm
	mi.visibility_range_end = far
	root.add_child(mi)


# ---------------------------------------------------------------- stone

## The outline of a cusped arch from its left springing to its right, half width `w`, `h` to the point.
static func _arch_line(w: float, spring: float, h: float) -> PackedVector2Array:
	var out := PackedVector2Array([Vector2(-w, 0), Vector2(-w, spring)])
	for i in range(1, 16):
		var u := i / 16.0
		var x := lerpf(-w, w, u)
		var rise := pow(1.0 - pow(absf(x) / w, 2.2), 0.62)
		var cusp := absf(sin(u * PI * 7.0)) * 0.05 * w
		out.append(Vector2(x, spring + (h - spring) * rise - cusp))
	out.append(Vector2(w, spring))
	out.append(Vector2(w, 0))
	return out


## A blind arch 3.6 m wide: a framed panel, a moulded cusped arch, a dark recess, a rosette in each corner, a ledge.
static func arch(k: PartKit) -> void:
	var line := _arch_line(1.15, 1.7, 2.75)
	for i in line.size() - 1:
		var a := Vector3(line[i].x, line[i].y, 0.05)
		var b := Vector3(line[i + 1].x, line[i + 1].y, 0.05)
		k.cyl("raw", SAND.lightened(0.05), a, b, 0.075, -1.0, 8, false)
		k.cyl("raw", SAND.darkened(0.15), a * Vector3(1.09, 1.02, 1), b * Vector3(1.09, 1.02, 1), 0.045, -1.0, 6, false)
	for i in range(1, line.size() - 2):                                  # the recess, in upright strips
		var x0 := line[i].x
		var x1 := line[i + 1].x
		if x1 - x0 < 0.01:
			continue
		var top := minf(line[i].y, line[i + 1].y)
		k.box("raw", DARK, Vector3((x0 + x1) * 0.5, top * 0.5, 0.012), Vector3(x1 - x0 + 0.004, top, 0.012))
	for x: float in [-1.62, 1.62]:
		k.box("raw", SAND.darkened(0.08), Vector3(x, 1.62, 0.045), Vector3(0.2, 3.24, 0.09))
		k.box("raw", SAND, Vector3(x, 0.14, 0.07), Vector3(0.28, 0.28, 0.14))
		k.box("raw", SAND, Vector3(x, 3.1, 0.07), Vector3(0.28, 0.16, 0.14))
		var c := Vector3(signf(x) * 1.12, 2.75, 0.02)
		for p in 8:
			var a := TAU * p / 8.0
			k.blob("raw", SAND.lightened(0.08), c + Vector3(cos(a), sin(a), 0) * 0.1, Vector3(0.055, 0.055, 0.03), Basis(), 1.0, 8, 4)
		k.blob("raw", SAND.lightened(0.15), c, Vector3(0.05, 0.05, 0.05), Basis(), 1.0, 8, 4)
	k.box("raw", SAND, Vector3(0, 3.24, 0.08), Vector3(3.56, 0.12, 0.16))
	for i in 13:                                                         # little brackets under the ledge
		k.box("raw", SAND.darkened(0.2), Vector3(-1.62 + i * 0.27, 3.13, 0.07), Vector3(0.09, 0.12, 0.12))


## A domed pavilion on eight slim pillars, 3.4 m square at the foot, about 4.6 m to the finial.
static func chhatri(k: PartKit) -> void:
	k.box("raw", SAND, Vector3(0, 0.12, 0), Vector3(3.3, 0.24, 3.3))
	k.box("raw", SAND.lightened(0.05), Vector3(0, 0.28, 0), Vector3(3.0, 0.1, 3.0))
	for sx: float in [-1.0, 0.0, 1.0]:
		for sz: float in [-1.0, 0.0, 1.0]:
			if sx == 0.0 and sz == 0.0:
				continue
			var p := Vector3(sx * 1.18, 0.33, sz * 1.18)
			k.box("raw", SAND, p + Vector3(0, 0.12, 0), Vector3(0.3, 0.24, 0.3))
			k.lathe("raw", SAND.lightened(0.04), p + Vector3(0, 0.24, 0), Vector3.UP, PackedVector2Array([Vector2(0.13, 0), Vector2(0.15, 0.08),
				Vector2(0.095, 0.2), Vector2(0.085, 1.1), Vector2(0.12, 1.2), Vector2(0.1, 1.26), Vector2(0.16, 1.4)]), 12, 0.0, false)
			k.box("raw", SAND, p + Vector3(0, 1.69, 0), Vector3(0.36, 0.1, 0.36))
	for s in 4:                                                          # cusped arches between the pillars
		k.push(Transform3D(Basis(Vector3.UP, s * PI * 0.5), Vector3.ZERO))
		for h: float in [-0.59, 0.59]:
			var line := _arch_line(0.47, 0.0, 0.42)
			for i in range(1, line.size() - 2):
				k.cyl("raw", SAND, Vector3(h + line[i].x, 1.62 + line[i].y, 1.18), Vector3(h + line[i + 1].x, 1.62 + line[i + 1].y, 1.18), 0.045, -1.0, 6, false)
		k.box("raw", SAND, Vector3(0, 2.16, 1.18), Vector3(2.66, 0.2, 0.22))
		k.box("raw", SAND.lightened(0.06), Vector3(0, 2.3, 1.52), Vector3(3.5, 0.05, 0.75), Basis(Vector3.RIGHT, 0.32))   # the sloping eave
		for i in 9:
			k.box("raw", SAND.darkened(0.2), Vector3(-1.2 + i * 0.3, 2.14, 1.38), Vector3(0.07, 0.16, 0.2))
		k.pop()
	k.cyl("raw", SAND, Vector3(0, 2.32, 0), Vector3(0, 2.62, 0), 1.2, 1.14, 32)
	k.torus("raw", SAND.lightened(0.08), Vector3(0, 2.6, 0), Vector3.UP, 1.16, 0.06, 32, 6)
	k.lathe("raw", SAND.lightened(0.12), Vector3(0, 2.6, 0), Vector3.UP, PackedVector2Array([Vector2(1.08, 0.0), Vector2(1.17, 0.25), Vector2(1.15, 0.52),
		Vector2(1.0, 0.86), Vector2(0.72, 1.16), Vector2(0.38, 1.38), Vector2(0.14, 1.5), Vector2(0.06, 1.62), Vector2(0.0, 1.64)]), 36, 0.0, true)
	for i in 16:                                                         # lotus petals round the crown
		var a := TAU * i / 16.0
		k.blob("raw", SAND.lightened(0.02), Vector3(cos(a) * 0.36, 4.02, sin(a) * 0.36), Vector3(0.1, 0.035, 0.17), Basis(Vector3.UP, -a + PI * 0.5) * Basis(Vector3.RIGHT, 0.55), 1.0, 8, 4)
	k.lathe("metal", GOLD, Vector3(0, 4.18, 0), Vector3.UP, PackedVector2Array([Vector2(0.05, 0), Vector2(0.13, 0.1), Vector2(0.06, 0.2), Vector2(0.09, 0.28),
		Vector2(0.04, 0.36), Vector2(0.012, 0.72), Vector2(0.0, 0.74)]), 14, 0.0, true)


## Round a gate (origin at the middle of its foot on the wall's outer face, +z outward): jambs in steps, a cusped arch
## over the lintel, brackets, a balcony window either side above, lamps' niches and a hanging banner on each flank.
static func gate_front(k: PartKit) -> void:
	for s: float in [-1.0, 1.0]:
		for i in 3:
			k.box("raw", SAND.lightened(0.03 * i), Vector3(s * (3.2 + i * 0.3), 2.5, 0.2 - i * 0.05), Vector3(0.32, 5.0, 0.4 - i * 0.1))
		k.box("raw", SAND, Vector3(s * 3.5, 0.25, 0.26), Vector3(1.15, 0.5, 0.52))
		# a jharokha: a small bay window on brackets with its own dome
		var c := Vector3(s * 5.4, 3.0, 0.0)
		k.box("raw", SAND, c + Vector3(0, -0.12, 0.35), Vector3(1.6, 0.14, 0.75))
		for i in 4:
			k.box("raw", SAND.darkened(0.15), c + Vector3(-0.6 + i * 0.4, -0.36, 0.22), Vector3(0.12, 0.36, 0.4), Basis(Vector3.RIGHT, -0.35))
		k.box("raw", DARK, c + Vector3(0, 0.75, 0.2), Vector3(1.2, 1.3, 0.38))
		for x: float in [-0.66, -0.22, 0.22, 0.66]:
			k.cyl("raw", SAND.lightened(0.05), c + Vector3(x, 0, 0.6), c + Vector3(x, 1.35, 0.6), 0.05, -1.0, 10, false)
		k.box("raw", SAND.lightened(0.04), c + Vector3(0, 0.22, 0.63), Vector3(1.42, 0.4, 0.05))
		for i in 11:
			k.box("raw", DARK, c + Vector3(-0.6 + i * 0.12, 0.24, 0.658), Vector3(0.05, 0.24, 0.004), Basis(Vector3.BACK, PI * 0.25))
		k.box("raw", SAND.lightened(0.05), c + Vector3(0, 1.42, 0.45), Vector3(1.9, 0.05, 1.0), Basis(Vector3.RIGHT, 0.22))
		k.lathe("raw", SAND.lightened(0.1), c + Vector3(0, 1.46, 0.3), Vector3.UP, PackedVector2Array([Vector2(0.62, 0), Vector2(0.66, 0.14), Vector2(0.5, 0.38), Vector2(0.2, 0.55), Vector2(0.05, 0.62), Vector2(0.0, 0.8)]), 24, 0.0, false)
		# the banner: deep blue cloth in folds with a gold border and a sun
		var b := Vector3(s * 7.6, 0.9, 0.12)
		k.cyl("wood", Color(0.2, 0.12, 0.06), b + Vector3(-0.75, 3.62, 0.05), b + Vector3(0.75, 3.62, 0.05), 0.035, -1.0, 10)
		for i in 10:
			k.cyl("fabric", CLOTH.lightened(0.03 * (i % 2)), b + Vector3(-0.585 + i * 0.13, 3.6, 0.02 * (i % 2)), b + Vector3(-0.585 + i * 0.13, 0.4 + 0.035 * absf(i - 4.5), 0.03 * (i % 2)), 0.072, 0.075, 8)
		for x: float in [-0.62, 0.62]:
			k.box("fabric", GOLD, b + Vector3(x, 2.05, 0.085), Vector3(0.05, 3.1, 0.012))
		k.torus("fabric", GOLD, b + Vector3(0, 2.5, 0.1), Vector3.BACK, 0.3, 0.035, 28, 6)
		for i in 12:
			var a := TAU * i / 12.0
			k.box("fabric", GOLD, b + Vector3(cos(a) * 0.43, 2.5 + sin(a) * 0.43, 0.1), Vector3(0.13, 0.035, 0.012), Basis(Vector3.BACK, a))
	var line := _arch_line(3.0, 0.0, 0.85)
	for i in range(1, line.size() - 2):
		var a := Vector3(line[i].x, 4.0 + line[i].y, 0.22)
		var b2 := Vector3(line[i + 1].x, 4.0 + line[i + 1].y, 0.22)
		k.cyl("raw", SAND.lightened(0.08), a, b2, 0.12, -1.0, 8, false)
	k.box("raw", SAND, Vector3(0, 5.0, 0.22), Vector3(8.0, 0.16, 0.44))
	for i in 15:                                                         # a row of lotus buds along the cornice
		k.blob("raw", SAND.lightened(0.1), Vector3(-3.78 + i * 0.54, 4.84, 0.38), Vector3(0.1, 0.13, 0.08), Basis(), 1.0, 8, 6)


# ---------------------------------------------------------------- the hill

## Worn tracks to the gates, grass, stones and thorn bushes.
static func _ground(fort: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1588
	var tufts := []
	var stones := []
	while tufts.size() < 1500:
		var p := Vector3(rng.randf_range(-98, 98), 0, rng.randf_range(-98, 98))
		if maxf(absf(p.x), absf(p.z)) < H + 1.0:
			continue
		if (absf(p.x) < 4.2 and p.z < 0.0) or (absf(p.z) < 4.2 and p.x > 0.0):   # nothing grows on the tracks
			continue
		var patch := sin(p.x * 0.11) * cos(p.z * 0.09) + 0.4 * sin(p.x * 0.31 + p.z * 0.27)
		if patch < rng.randf_range(-0.6, 0.6):
			continue
		tufts.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.6, 1.35)), p))
		if tufts.size() % 7 == 0:
			stones.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.4, 1.0)), p + Vector3(rng.randf(), 0, rng.randf())))
	_many(fort, "Grass", tufts, tuft, 75.0)
	_many(fort, "Stones", stones, stone, 90.0)
	var bushes := []
	for i in 44:
		var a := TAU * i / 44.0 + rng.randf_range(-0.05, 0.05)
		var d := Vector3(cos(a), 0, sin(a))
		var r := 98.3 / maxf(absf(d.x), absf(d.z))
		bushes.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.8, 1.5)), d * r))
	_many(fort, "Bushes", bushes, bush, 220.0)


static func tuft(k: PartKit) -> void:
	for i in 11:
		var a := i * 2.4
		var base := Vector3(cos(a), 0, sin(a)) * 0.05 * (i % 4)
		var tip := base + Vector3(cos(a) * 0.13, 0.17 + 0.03 * (i % 4), sin(a) * 0.13)
		k.cyl("raw", Color(0.3, 0.27, 0.11) if i % 3 else Color(0.15, 0.2, 0.07), base, tip, 0.014, 0.002, 3, false)


static func stone(k: PartKit) -> void:
	k.blob("raw", Color(0.16, 0.125, 0.085), Vector3(0, 0.04, 0), Vector3(0.2, 0.1, 0.15), Basis(), 0.6, 9, 5)
	k.blob("raw", Color(0.13, 0.105, 0.075), Vector3(0.24, 0.02, 0.09), Vector3(0.09, 0.06, 0.08), Basis(), 0.6, 7, 4)


static func bush(k: PartKit) -> void:
	for i in 9:
		var a := i * 2.4
		var tip := Vector3(cos(a) * 0.7, 0.8 + 0.18 * (i % 4), sin(a) * 0.7)
		k.cyl("raw", Color(0.09, 0.06, 0.035), Vector3.ZERO, tip, 0.03, 0.008, 5, false)
		for j in 7:
			var q := tip * (0.55 + 0.09 * j) + Vector3(sin(j * 3.1 + i), cos(j * 2.3), sin(j * 1.7 + i * 2.0)) * 0.17
			k.blob("raw", Color(0.045, 0.08 + 0.012 * (j % 3), 0.03), q, Vector3(0.13, 0.05, 0.1), Basis(Vector3.UP, j + i) * Basis(Vector3.RIGHT, 0.5), 1.0, 6, 3)


# ---------------------------------------------------------------- light and town

## Amber floods at the foot of each wall, four a side, and two on the keep: no shadows (the moon casts them). Each
## reaches only its own wall: a phone lights a mesh with at most 8 lamps, and the wall has torches too.
static func _floods(fort: Node3D) -> void:
	var at := []
	for side in 4:
		var b := Basis(Vector3.UP, side * PI * 0.5)
		for x: float in [-21.0, -9.0, 9.0, 21.0]:
			at.append([b * Vector3(x, 0.8, H + 2.6), 9.2, 4.4])
	for x: float in [-6.6, 6.6]:
		at.append([FortLayout.TOWER + Vector3(x, 1.0, -7.4), 17.0, 4.0])
	var heads := []
	for f: Array in at:
		var l := OmniLight3D.new()
		l.light_color = FLOOD
		l.light_energy = f[2]
		l.omni_range = f[1]
		l.omni_attenuation = 0.85
		l.position = (f[0] as Vector3) + Vector3(0, 0.4, 0)
		l.light_specular = 0.2
		l.distance_fade_enabled = true
		l.distance_fade_begin = 110.0
		l.distance_fade_length = 25.0
		fort.add_child(l)
		var p: Vector3 = f[0]
		heads.append(Transform3D(Basis(Vector3.UP, atan2(-p.x, -p.z)), Vector3(p.x, 0, p.z)))
	_many(fort, "FloodHeads", heads, flood, 120.0)


## A ground flood: a low concrete foot, a yoke and a finned head tipped at the wall, its lens lit.
static func flood(k: PartKit) -> void:
	k.custom_mats["flood_lens"] = NightKit.glow_mat(Color(1.0, 0.75, 0.42), 3.0)
	k.box("raw", Color(0.2, 0.19, 0.17), Vector3(0, 0.06, 0), Vector3(0.4, 0.12, 0.3))
	for x: float in [-0.17, 0.17]:
		k.box("metal", Color(0.12, 0.12, 0.12), Vector3(x, 0.22, 0), Vector3(0.02, 0.24, 0.04))
	k.push(Transform3D(Basis(Vector3.RIGHT, -0.7), Vector3(0, 0.3, 0)))
	k.box("metal", Color(0.12, 0.12, 0.125), Vector3.ZERO, Vector3(0.3, 0.2, 0.12))
	for i in 6:
		k.box("metal", Color(0.1, 0.1, 0.1), Vector3(-0.12 + i * 0.048, 0, -0.08), Vector3(0.012, 0.18, 0.05))
	k.box("flood_lens", Color.WHITE, Vector3(0, 0, 0.063), Vector3(0.26, 0.16, 0.006))
	k.pop()


## The old town round the hill's foot: twelve street sections seen over the edge wall, and a lit haze behind them.
static func _town(fort: Node3D) -> void:
	for side in 4:
		for i in 6:
			var mi := MeshInstance3D.new()
			mi.name = "Town%d_%d" % [side, i]
			mi.mesh = TracksideParts.section((side * 5 + i * 3) % 8, [1.0])
			mi.material_override = TracksideParts.material()
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var b := Basis(Vector3.UP, side * PI * 0.5)
			mi.transform = Transform3D(b, b * Vector3(-100.0 + i * 40.0, -5.0, TOWN_R - 20.0))
			fort.add_child(mi)
