class_name HallFit
extends RefCounted
## What LAST CALL's halls are for (C-08, D-3012): a godown's fire buckets, racks and chain hoist; a home's kitchen, steel
## cupboard and television; the station's line map and lit adverts; the club's sofas, speakers and lamps; an office's
## files. Along the walls (never more than 35 cm deep, so nobody can stand behind it) and under the ceiling (never below
## 2 m). Nothing collides, nothing is near a door, a stair or a place where loot lies. One mesh, one draw per building.
## A unit is built in the wall's own frame: x along it, y up, z into the room.

const DEEP := 0.35
const FAR_M := 48.0
const STEEL := Color(0.5, 0.52, 0.54)
const RUST := Color(0.2, 0.13, 0.09)
const JUTE := Color(0.42, 0.32, 0.19)
const KRAFT := Color(0.42, 0.3, 0.18)
const UNITS := {
	HallLining.Style.GODOWN: ["g_buckets", "g_rack", "g_sacks", "g_board", "g_rack_b", "g_ropes"],
	HallLining.Style.HOME: ["h_kitchen", "h_almirah", "h_tv", "h_hooks", "h_frames"],
	HallLining.Style.STATION: ["s_ad", "s_map", "s_seats", "s_fire", "s_ad_b"],
	HallLining.Style.CLUB: ["c_sofa", "c_speaker", "c_sofa", "c_neon"],
	HallLining.Style.OFFICE: ["o_files", "o_board", "o_bales", "o_cooler", "o_ledgers"],
}
const OVERHEAD := {HallLining.Style.GODOWN: "g_hoist", HallLining.Style.STATION: "s_sign", HallLining.Style.CLUB: "c_truss"}

static var _cache := {}


static func material() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://game/art/shaders/hall_part.gdshader")
	m.set_shader_parameter("grain_tex", PartKit.grain_texture())
	return m


## A unit's triangles: [vertices, normals, colours, uv, uv2]. Built once.
static func unit(id: String) -> Array:
	if not _cache.has(id):
		var k := PartKit.new(true)
		_build(k, id)
		var out := [PackedVector3Array(), PackedVector3Array(), PackedColorArray(), PackedVector2Array(), PackedVector2Array()]
		for layer in [false, true]:
			var mesh := k._mesh_for(layer, false)
			if mesh:
				var a := BuildingParts._flat(mesh.surface_get_arrays(0))
				for i in 5:
					out[i].append_array(a[[Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2][i]])
		_cache[id] = out
	return _cache[id]


static func _pick(p: Vector3, n: int) -> float:
	return fposmod(sin(p.x * 12.9898 + p.z * 78.233 + p.y * 3.71 + n * 37.719) * 43758.5453, 1.0)


## Where things go in one building: [id, transform, floor].
static func places(bd: Dictionary) -> Array:
	var out := []
	var style := HallLining.style_of(bd)
	if not UNITS.has(style):
		return out
	var c: Vector3 = bd.c
	var w: float = bd.w
	var d: float = bd.d
	var n := HallLining.cells(w, d)
	var floors := roundi(float(bd.height) / HarbourMap.FLOOR_H)
	var stairs := HarbourMap.RAMP_RUN + 1.6                 # kept clear at the south end of both side walls
	var ids: Array = UNITS[style]
	for f in floors:
		var turn := int(_pick(c + Vector3(0, f, 0), 1) * ids.size())
		for side: Array in [[Vector3.BACK, Vector3(0, 0, -d * 0.5), w, n.x], [Vector3.FORWARD, Vector3(0, 0, d * 0.5), w, n.x],
				[Vector3.LEFT, Vector3(w * 0.5, 0, 0), d, n.y], [Vector3.RIGHT, Vector3(-w * 0.5, 0, 0), d, n.y]]:
			var into: Vector3 = side[0]
			var basis := Basis(Vector3.UP.cross(into), Vector3.UP, into)
			var cell: float = side[2] / side[3]
			for i in int(side[3]) * 2:
				var t: float = -side[2] * 0.5 + (i + 0.5) * cell * 0.5
				var p: Vector3 = c + side[1] + into * (HarbourMap.WALL * 0.5 + 0.008) + basis.x * t + Vector3(0, f * HarbourMap.FLOOR_H, 0)
				var q := p - c
				if absf(t) < 3.1 or absf(t) > side[2] * 0.5 - 1.3 or _pick(p, 2) > 0.78:
					continue
				if absf(into.x) > 0.5 and q.z > d * 0.5 - stairs or into.z < -0.5 and absf(q.x) > w * 0.5 - HarbourMap.RAMP_W - 1.6:
					continue                                    # the stairs
				if f == floors - 1 and Vector2(q.x + w * 0.5, q.z + d * 0.5).length() < 3.4:
					continue                                    # the safe's corner
				turn += 1
				var id: String = ids[turn % ids.size()]
				if style == HallLining.Style.STATION and q.z < -d * 0.5 + 8.0:   # across the tracks and by the platform's ends
					if f > 0:
						continue
					id = "s_ad" if turn % 2 == 0 else "s_ad_b"
				out.append([id, Transform3D(basis, p), f])
		if OVERHEAD.has(style):
			for ix in range(0, n.x):
				for iz in n.y:
					if (ix + iz * 2 + f) % 3 != 0:
						continue
					var q := Vector3(-w * 0.5 + (ix + 0.5) * w / n.x, f * HarbourMap.FLOOR_H, -d * 0.5 + (iz + 0.5) * d / n.y + 1.1)
					if q.z > d * 0.5 - stairs - 1.0 or q.z < -d * 0.5 + (9.0 if style == HallLining.Style.STATION else 1.5):
						continue
					out.append([OVERHEAD[style], Transform3D(Basis(), c + q), f])
		if style == HallLining.Style.CLUB:
			out.append(["c_ball", Transform3D(Basis(), c + Vector3(0.0, f * HarbourMap.FLOOR_H, 0.0)), f])
	return out


static func build(bd: Dictionary) -> MeshInstance3D:
	var all := places(bd)
	if all.is_empty():
		return null
	var c: Vector3 = bd.c
	var n := HallLining.cells(bd.w, bd.d)
	var style := HallLining.style_of(bd)
	var acc := [PackedVector3Array(), PackedVector3Array(), PackedColorArray(), PackedVector2Array(), PackedVector2Array()]
	var cu0 := PackedFloat32Array()
	var cu1 := PackedFloat32Array()
	for a: Array in all:
		var part := unit(a[0])
		var xf: Transform3D = a[1]
		acc[0].append_array(Transform3D(xf.basis, xf.origin - c) * (part[0] as PackedVector3Array))
		acc[1].append_array(Transform3D(xf.basis, Vector3.ZERO) * (part[1] as PackedVector3Array))
		for i in [2, 3, 4]:
			acc[i].append_array(part[i])
		var count: int = part[0].size()
		cu0.append_array(_same([c.x - bd.w * 0.5, c.z - bd.d * 0.5, c.y + a[2] * HarbourMap.FLOOR_H, HallLining.seed_of(c, a[2]) + style * 2.0], count))
		cu1.append_array(_same([bd.w / n.x, bd.d / n.y, n.x, n.y], count))
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = acc[0]
	arr[Mesh.ARRAY_NORMAL] = acc[1]
	arr[Mesh.ARRAY_COLOR] = acc[2]
	arr[Mesh.ARRAY_TEX_UV] = acc[3]
	arr[Mesh.ARRAY_TEX_UV2] = acc[4]
	arr[Mesh.ARRAY_CUSTOM0] = cu0
	arr[Mesh.ARRAY_CUSTOM1] = cu1
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
		| Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)
	var mi := MeshInstance3D.new()
	mi.name = "Fit_%s_%d_%d" % [bd.sector, int(c.x), int(c.z)]
	mi.mesh = m
	mi.position = c
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = FAR_M + maxf(bd.w, bd.d) * 0.5
	mi.visibility_range_end_margin = 6.0
	return mi


## The same four numbers `count` times, by doubling (a loop per vertex would take seconds on a phone).
static func _same(four: Array, count: int) -> PackedFloat32Array:
	var a := PackedFloat32Array(four)
	while a.size() < count * 4:
		a.append_array(a)
	a.resize(count * 4)
	return a


# ---------------------------------------------------------------- the units

static func _build(k: PartKit, id: String) -> void:
	match id:
		"g_buckets": _g_buckets(k)
		"g_rack": _g_rack(k, 1)
		"g_rack_b": _g_rack(k, 2)
		"g_sacks": _g_sacks(k)
		"g_board": _g_board(k)
		"g_ropes": _g_ropes(k)
		"g_hoist": _g_hoist(k)
		"h_kitchen": _h_kitchen(k)
		"h_almirah": _h_almirah(k)
		"h_tv": _h_tv(k)
		"h_hooks": _h_hooks(k)
		"h_frames": _h_frames(k)
		"s_ad": _s_ad(k, 0)
		"s_ad_b": _s_ad(k, 1)
		"s_map": _s_map(k)
		"s_seats": _s_seats(k)
		"s_fire": _s_fire(k)
		"s_sign": _s_sign(k)
		"c_sofa": _c_sofa(k)
		"c_speaker": _c_speaker(k)
		"c_neon": _c_neon(k)
		"c_truss": _c_truss(k)
		"c_ball": _c_ball(k)
		"o_files": _o_files(k)
		"o_board": _o_board(k)
		"o_bales": _o_shelf(k, true)
		"o_ledgers": _o_shelf(k, false)
		"o_cooler": _o_cooler(k)


static func _bucket(k: PartKit, col: Color, at: Vector3, r: float, h: float) -> void:
	k.lathe("paint_matte", col, at, Vector3.UP, PackedVector2Array([Vector2(0, 0), Vector2(r * 0.72, 0), Vector2(r, h), Vector2(r * 1.06, h), Vector2(r * 0.94, h - 0.01), Vector2(r * 0.7, h * 0.7), Vector2(0, h * 0.72)]), 12)


static func _g_buckets(k: PartKit) -> void:
	k.box("wood", Color(0.35, 0.05, 0.035), Vector3(0, 1.95, 0.012), Vector3(1.5, 0.28, 0.024))
	k.words("paint_matte", Color(0.8, 0.78, 0.7), "FIRE", Vector3(0, 1.95, 0.026), Vector3.RIGHT, Vector3.UP, 0.15)
	k.tube("metal", STEEL.darkened(0.4), PackedVector3Array([Vector3(-0.8, 1.62, 0.0), Vector3(-0.8, 1.62, 0.17), Vector3(0.8, 1.62, 0.17), Vector3(0.8, 1.62, 0.0)]), 0.014, 7)
	for i in 4:
		var x := -0.57 + i * 0.38
		_bucket(k, Color(0.45, 0.045, 0.03), Vector3(x, 1.17, 0.17), 0.14, 0.27)
		k.tube("metal", STEEL.darkened(0.3), PartKit.smooth(PackedVector3Array([Vector3(x - 0.145, 1.42, 0.17), Vector3(x - 0.09, 1.55, 0.17), Vector3(x, 1.63, 0.17), Vector3(x + 0.09, 1.55, 0.17), Vector3(x + 0.145, 1.42, 0.17)]), 3), 0.004, 5)
		k.cyl("concrete", Color(0.4, 0.33, 0.22), Vector3(x, 1.38, 0.17), Vector3(x, 1.39, 0.17), 0.125, -1.0, 12)      # sand


## Slotted-angle racking against the wall, loaded.
static func _g_rack(k: PartKit, seed_n: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_n * 91
	var w := 2.1
	var steel := Color(0.12, 0.2, 0.3) if seed_n == 1 else Color(0.3, 0.32, 0.33)
	for sx: float in [-1.0, 0.0, 1.0]:
		for z: float in [0.03, DEEP - 0.03]:
			k.box("paint_matte", steel, Vector3(sx * w * 0.5, 1.1, z), Vector3(0.04, 2.2, 0.04))
	for y: float in [0.12, 0.8, 1.45, 2.1]:
		k.box("paint_matte", steel.darkened(0.2), Vector3(0, y, DEEP * 0.5), Vector3(w + 0.04, 0.03, DEEP - 0.01))
		k.box("paint_matte", steel, Vector3(0, y - 0.005, DEEP - 0.012), Vector3(w + 0.04, 0.06, 0.012))
		if y > 2.0:
			continue
		var x := -w * 0.5 + 0.05
		while x < w * 0.5 - 0.2:
			var bw := rng.randf_range(0.24, 0.46)
			if x + bw > w * 0.5 - 0.03:
				break
			var bh := rng.randf_range(0.2, 0.5)
			var at := Vector3(x + bw * 0.5, y + 0.016, DEEP * 0.5)
			var r := rng.randf()
			if r < 0.62:                                                  # cartons, taped and labelled
				var col := KRAFT * rng.randf_range(0.75, 1.2)
				k.box("cardboard", col, at + Vector3(0, bh * 0.5, 0), Vector3(bw - 0.02, bh, DEEP - 0.07))
				k.box("plastic_gloss", col.darkened(0.25), at + Vector3(0, bh * 0.5, DEEP * 0.5 - 0.034), Vector3(0.045, bh, 0.002))
				k.box("paint_matte", Color(0.75, 0.73, 0.66), at + Vector3(bw * 0.24, bh * 0.35, DEEP * 0.5 - 0.034), Vector3(0.09, 0.06, 0.003))
			elif r < 0.85:                                                # tins and drums
				k.cyl("paint_matte", [Color(0.1, 0.22, 0.4), Color(0.4, 0.09, 0.05), Color(0.35, 0.3, 0.08)][rng.randi() % 3], at, at + Vector3(0, minf(bh, 0.34), 0), minf(bw * 0.45, 0.14), -1.0, 12)
			else:
				k.blob("fabric", JUTE, at + Vector3(0, 0.1, 0), Vector3(bw * 0.5, 0.1, DEEP * 0.42), Basis(), 0.5)
			x += bw


static func _g_sacks(k: PartKit) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 17
	k.box("wood", Color(0.24, 0.16, 0.09), Vector3(0, 0.07, DEEP * 0.5), Vector3(2.3, 0.02, DEEP - 0.02))
	for x: float in [-1.0, 0.0, 1.0]:
		k.box("wood", Color(0.2, 0.13, 0.07), Vector3(x, 0.03, DEEP * 0.5), Vector3(0.09, 0.06, DEEP - 0.02))
	for row in 4:
		var n := 3 - int(row == 3)
		for i in n:
			var x := (i - (n - 1) * 0.5) * 0.76 + rng.randf_range(-0.04, 0.04)
			var col := JUTE * rng.randf_range(0.8, 1.15)
			var at := Vector3(x, 0.18 + row * 0.19, DEEP * 0.5 + rng.randf_range(-0.01, 0.01))
			k.blob("fabric", col, at, Vector3(0.385, 0.105, DEEP * 0.46), Basis(Vector3.BACK, rng.randf_range(-0.05, 0.05)), 0.42, 14, 6)
			k.box("fabric", col.darkened(0.35), at + Vector3(0.37, 0, 0), Vector3(0.03, 0.02, DEEP * 0.6))              # the sewn mouth


static func _g_board(k: PartKit) -> void:
	k.box("wood", Color(0.25, 0.16, 0.09), Vector3(0, 1.6, 0.012), Vector3(1.5, 1.0, 0.024))
	k.box("paint_matte", Color(0.03, 0.045, 0.04), Vector3(0, 1.6, 0.026), Vector3(1.42, 0.92, 0.006))
	var chalk := Color(0.6, 0.6, 0.56)
	k.words("paint_matte", chalk, "GODOWN 4", Vector3(-0.3, 1.97, 0.031), Vector3.RIGHT, Vector3.UP, 0.09)
	for r in 6:
		k.box("paint_matte", chalk.darkened(0.45), Vector3(0, 1.86 - r * 0.12, 0.0295), Vector3(1.34, 0.004, 0.001))
		for t in 2 + (r * 5) % 7:                                      # tally strokes, a slash through every fifth
			k.box("paint_matte", chalk, Vector3(0.0 + t * 0.045, 1.805 - r * 0.12, 0.03), Vector3(0.006, 0.07, 0.001), Basis(Vector3.BACK, -1.0 if t % 5 == 4 else 0.06))
		k.box("paint_matte", chalk, Vector3(-0.42, 1.805 - r * 0.12, 0.03), Vector3(0.3 + 0.05 * ((r * 3) % 4), 0.012, 0.001))
	k.box("wood", Color(0.25, 0.16, 0.09), Vector3(0, 1.09, 0.05), Vector3(1.5, 0.02, 0.09))
	for i in 3:
		k.box("paint_matte", Color(0.62, 0.6, 0.5), Vector3(0.95 + i * 0.03, 1.75 - i * 0.02, 0.01 + i * 0.004), Vector3(0.21, 0.3, 0.003), Basis(Vector3.BACK, 0.05 * i))
	k.box("metal", STEEL, Vector3(0.98, 1.9, 0.024), Vector3(0.08, 0.03, 0.012))


static func _g_ropes(k: PartKit) -> void:
	k.box("wood", Color(0.22, 0.14, 0.08), Vector3(0, 1.85, 0.02), Vector3(1.9, 0.12, 0.04))
	for i in 5:
		var x := -0.76 + i * 0.38
		k.tube("metal", STEEL.darkened(0.3), PackedVector3Array([Vector3(x, 1.85, 0.03), Vector3(x, 1.85, 0.12), Vector3(x, 1.89, 0.14)]), 0.009, 6)
	for i in 3:                                                           # coiled rope, chain slings
		k.torus("fabric", JUTE.lightened(0.05 * i), Vector3(-0.76, 1.6 - i * 0.012, 0.08 + i * 0.03), Vector3(0.05, 0, 1).normalized(), 0.22 - i * 0.01, 0.022, 20, 6)
	for j in 2:
		for i in 9:
			k.torus("metal", STEEL.darkened(0.35), Vector3(-0.38 + (0.06 if j else -0.06) * sin(i * 0.35), 1.83 - i * 0.075, 0.1), Vector3.RIGHT if i % 2 else Vector3.BACK, 0.036, 0.008, 9, 5)
	k.tube("wood", Color(0.4, 0.28, 0.15), PackedVector3Array([Vector3(0.0, 1.86, 0.1), Vector3(0.02, 0.62, 0.06)]), 0.017, 7)        # a shovel
	k.blob("metal", STEEL.darkened(0.4), Vector3(0.025, 0.45, 0.06), Vector3(0.12, 0.18, 0.012), Basis(), 0.4)
	k.tube("wood", Color(0.36, 0.25, 0.14), PackedVector3Array([Vector3(0.38, 1.86, 0.1), Vector3(0.37, 0.8, 0.05)]), 0.014, 7)       # a broom
	k.blob("fabric", Color(0.45, 0.37, 0.18), Vector3(0.37, 0.6, 0.06), Vector3(0.1, 0.24, 0.04), Basis(), 0.7)
	k.blob("fabric", Color(0.5, 0.28, 0.04), Vector3(0.76, 1.5, 0.1), Vector3(0.2, 0.36, 0.07), Basis(), 0.6)                         # a safety vest
	k.box("lit", Color(0.35, 0.36, 0.3), Vector3(0.76, 1.42, 0.172), Vector3(0.36, 0.04, 0.002))


## A hand chain hoist on a rail under the ceiling.
static func _g_hoist(k: PartKit) -> void:
	var y := 2.6
	var yellow := Color(0.5, 0.33, 0.02)
	k.box("paint_matte", yellow.darkened(0.3), Vector3(0, y + 0.07, 0), Vector3(5.6, 0.012, 0.1))
	k.box("paint_matte", yellow.darkened(0.3), Vector3(0, y - 0.07, 0), Vector3(5.6, 0.012, 0.1))
	k.box("paint_matte", yellow.darkened(0.4), Vector3(0, y, 0), Vector3(5.6, 0.14, 0.008))
	for x: float in [-2.6, 0.0, 2.6]:
		k.box("metal_dark", RUST, Vector3(x, y + 0.11, 0), Vector3(0.12, 0.1, 0.12))
	var at := Vector3(1.1, y - 0.12, 0)
	for s: float in [-1.0, 1.0]:
		k.cyl("metal", STEEL.darkened(0.3), at + Vector3(0, 0.075, s * 0.03), at + Vector3(0, 0.075, s * 0.05), 0.045, -1.0, 10)
		k.box("metal_dark", RUST.lightened(0.1), at + Vector3(0, 0.0, s * 0.058), Vector3(0.2, 0.2, 0.01))
	k.cyl("paint", yellow, at + Vector3(0, -0.13, -0.08), at + Vector3(0, -0.13, 0.08), 0.1, -1.0, 16)
	for i in 5:
		k.torus("metal", STEEL.darkened(0.2), at + Vector3(0.0, -0.25 - i * 0.045, 0), Vector3.RIGHT if i % 2 else Vector3.BACK, 0.02, 0.006, 8, 5)
	k.tube("metal", Color(0.4, 0.05, 0.03), PartKit.smooth(PackedVector3Array([at + Vector3(0, -0.37, 0), at + Vector3(0.0, -0.42, 0), at + Vector3(0.05, -0.47, 0), at + Vector3(0, -0.51, 0), at + Vector3(-0.045, -0.46, 0)]), 3), 0.013, 7)


static func _pot(k: PartKit, at: Vector3, r: float, h: float, col := Color(0.62, 0.63, 0.65)) -> void:
	k.lathe("metal_bright", col, at, Vector3.UP, PackedVector2Array([Vector2(0, 0), Vector2(r * 0.86, 0), Vector2(r, h * 0.2), Vector2(r, h), Vector2(r * 1.12, h * 1.02), Vector2(r * 0.95, h * 1.05), Vector2(r * 0.3, h * 1.16), Vector2(0, h * 1.18)]), 14)


static func _h_kitchen(k: PartKit) -> void:
	var w := 2.3
	k.box("ceramic", Color(0.5, 0.52, 0.48), Vector3(0, 1.2, 0.006), Vector3(w, 0.66, 0.012))               # tiled splashback
	for i in 11:
		k.box("paint_matte", Color(0.2, 0.2, 0.18), Vector3(-w * 0.5 + (i + 0.5) * w / 11.0 + w / 22.0, 1.2, 0.0125), Vector3(0.004, 0.66, 0.001))
	for y: float in [1.09, 1.31]:
		k.box("paint_matte", Color(0.2, 0.2, 0.18), Vector3(0, y, 0.0125), Vector3(w, 0.004, 0.001))
	k.box("polymer", Color(0.035, 0.035, 0.04), Vector3(0, 0.85, DEEP * 0.5), Vector3(w, 0.035, DEEP))      # black granite
	for x: float in [-w * 0.5 + 0.05, 0.0, w * 0.5 - 0.05]:
		k.box("ceramic", Color(0.46, 0.44, 0.38), Vector3(x, 0.415, DEEP * 0.5 - 0.01), Vector3(0.08, 0.83, DEEP - 0.04))
	# a two-burner stove, a pressure cooker and a pan on it
	k.box("metal_bright", Color(0.6, 0.6, 0.6), Vector3(-0.5, 0.91, 0.17), Vector3(0.62, 0.07, 0.3))
	for x: float in [-0.66, -0.34]:
		k.torus("metal_dark", Color(0.03, 0.03, 0.03), Vector3(x, 0.955, 0.17), Vector3.UP, 0.07, 0.01, 14, 5)
		k.cyl("plastic_gloss", Color(0.03, 0.03, 0.03), Vector3(x, 0.91, 0.32), Vector3(x, 0.91, 0.342), 0.018, -1.0, 8)
	_pot(k, Vector3(-0.66, 0.962, 0.17), 0.1, 0.13)
	k.box("plastic_gloss", Color(0.03, 0.03, 0.03), Vector3(-0.52, 1.08, 0.2), Vector3(0.16, 0.022, 0.025))
	k.lathe("metal_dark", Color(0.05, 0.05, 0.05), Vector3(-0.34, 0.962, 0.17), Vector3.UP, PackedVector2Array([Vector2(0, 0), Vector2(0.09, 0), Vector2(0.12, 0.045), Vector2(0.115, 0.045), Vector2(0.085, 0.008), Vector2(0, 0.008)]), 14)
	k.tube("metal_dark", Color(0.05, 0.05, 0.05), PackedVector3Array([Vector3(-0.23, 1.0, 0.2), Vector3(-0.08, 1.02, 0.25)]), 0.01, 6)
	# the gas cylinder under the slab, and its pipe
	k.lathe("paint", Color(0.4, 0.035, 0.03), Vector3(-0.42, 0.0, 0.18), Vector3.UP, PackedVector2Array([Vector2(0, 0.02), Vector2(0.13, 0.02), Vector2(0.15, 0.08), Vector2(0.15, 0.44), Vector2(0.11, 0.54), Vector2(0.03, 0.57), Vector2(0.03, 0.62), Vector2(0, 0.62)]), 14)
	k.tube("polymer", Color(0.5, 0.2, 0.03), PartKit.smooth(PackedVector3Array([Vector3(-0.42, 0.62, 0.18), Vector3(-0.3, 0.7, 0.14), Vector3(-0.22, 0.62, 0.11), Vector3(-0.2, 0.83, 0.1)]), 4), 0.008, 5)
	# the sink and its tap
	k.box("metal_bright", Color(0.55, 0.56, 0.57), Vector3(0.62, 0.86, 0.18), Vector3(0.5, 0.03, 0.3))
	k.box("metal_dark", Color(0.12, 0.12, 0.12), Vector3(0.62, 0.8765, 0.18), Vector3(0.42, 0.001, 0.24))
	k.tube("chrome", Color(0.7, 0.7, 0.7), PartKit.smooth(PackedVector3Array([Vector3(0.62, 1.06, 0.0), Vector3(0.62, 1.07, 0.1), Vector3(0.62, 1.05, 0.15), Vector3(0.62, 0.99, 0.16)]), 3), 0.013, 7)
	_bucket(k, Color(0.05, 0.2, 0.4), Vector3(0.6, 0.0, 0.18), 0.15, 0.3)
	# steel plates in their rack on the wall, jars on a shelf
	k.box("metal", STEEL, Vector3(0.55, 1.62, 0.12), Vector3(0.9, 0.012, 0.24))
	for i in 12:
		k.cyl("metal_bright", Color(0.66, 0.67, 0.68), Vector3(0.15 + i * 0.066, 1.76, 0.13), Vector3(0.154 + i * 0.066, 1.76, 0.13), 0.125 if i % 3 else 0.09, -1.0, 16)
	k.tube("metal", STEEL, PackedVector3Array([Vector3(0.1, 1.82, 0.23), Vector3(1.0, 1.82, 0.23)]), 0.005, 5)
	k.box("wood", Color(0.3, 0.19, 0.1), Vector3(-0.5, 1.66, 0.1), Vector3(1.0, 0.024, 0.2))
	for i in 7:
		var col: Color = [Color(0.5, 0.3, 0.03), Color(0.35, 0.06, 0.03), Color(0.5, 0.46, 0.36), Color(0.2, 0.24, 0.06)][i % 4]
		k.cyl("plastic_gloss", col, Vector3(-0.92 + i * 0.14, 1.672, 0.1), Vector3(-0.92 + i * 0.14, 1.80 + 0.03 * (i % 2), 0.1), 0.05, -1.0, 12)
		k.cyl("plastic_gloss", Color(0.4, 0.04, 0.03) if i % 2 else Color(0.03, 0.15, 0.3), Vector3(-0.92 + i * 0.14, 1.80 + 0.03 * (i % 2), 0.1), Vector3(-0.92 + i * 0.14, 1.825 + 0.03 * (i % 2), 0.1), 0.053, -1.0, 12)


static func _h_almirah(k: PartKit) -> void:
	var g := Color(0.2, 0.26, 0.24)
	k.box("paint", g, Vector3(0, 1.0, DEEP * 0.5), Vector3(0.98, 1.88, DEEP - 0.03))
	for s: float in [-1.0, 1.0]:
		k.box("paint", g.lightened(0.06), Vector3(s * 0.243, 1.0, DEEP - 0.01), Vector3(0.476, 1.78, 0.016))
		k.box("paint", g.darkened(0.15), Vector3(s * 0.243, 0.45, DEEP - 0.001), Vector3(0.36, 0.5, 0.004))
		for z: float in [0.04, DEEP - 0.06]:
			k.box("metal_dark", Color(0.05, 0.05, 0.05), Vector3(s * 0.44, 0.03, z), Vector3(0.05, 0.06, 0.05))
	k.box("chrome", Color(0.55, 0.6, 0.62), Vector3(-0.243, 1.35, DEEP + 0.0), Vector3(0.36, 0.85, 0.004))       # the mirror
	k.box("chrome", Color(0.6, 0.6, 0.6), Vector3(0.04, 1.05, DEEP + 0.002), Vector3(0.03, 0.16, 0.012))
	k.tube("chrome", Color(0.6, 0.6, 0.6), PackedVector3Array([Vector3(0.04, 1.05, DEEP), Vector3(0.12, 1.05, DEEP - 0.0)]), 0.008, 6)
	for i in 2:                                                                                              # suitcases and a rolled mattress on top
		k.blob("polymer", [Color(0.25, 0.05, 0.05), Color(0.06, 0.1, 0.2)][i], Vector3(-0.12, 2.05 + i * 0.17, 0.17), Vector3(0.34 - i * 0.05, 0.08, 0.15), Basis(), 0.25)
	k.cyl("fabric", Color(0.38, 0.12, 0.14), Vector3(0.36, 1.94 + 0.13, 0.03), Vector3(0.36, 2.07, 0.33), 0.12, -1.0, 12)


static func _h_tv(k: PartKit) -> void:
	k.box("wood", Color(0.16, 0.09, 0.05), Vector3(0, 0.95, 0.15), Vector3(1.3, 0.03, 0.3))
	for x: float in [-0.5, 0.5]:
		k.plate("metal_dark", Color(0.06, 0.06, 0.06), Vector3(x, 0.93, 0.0), Vector3.BACK, Vector3.UP, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.26, 0.0), Vector2(0.0, -0.22)]), 0.02)
	k.box("plastic_gloss", Color(0.015, 0.015, 0.018), Vector3(0, 1.36, 0.08), Vector3(0.98, 0.58, 0.05))
	k.box("lit", Color(0.05, 0.13, 0.26), Vector3(0, 1.365, 0.106), Vector3(0.94, 0.53, 0.003))                  # an old film on
	k.box("lit", Color(0.35, 0.22, 0.1), Vector3(-0.2, 1.28, 0.108), Vector3(0.3, 0.35, 0.001))
	k.box("lit", Color(0.2, 0.3, 0.36), Vector3(0.24, 1.4, 0.108), Vector3(0.22, 0.2, 0.001))
	k.box("plastic_gloss", Color(0.02, 0.02, 0.02), Vector3(0.34, 0.99, 0.18), Vector3(0.24, 0.04, 0.16))
	k.box("lit", Color(0.02, 0.4, 0.05), Vector3(0.42, 0.99, 0.262), Vector3(0.012, 0.006, 0.002))
	for i in 5:
		k.box("cardboard", [Color(0.4, 0.1, 0.08), Color(0.08, 0.2, 0.34), Color(0.5, 0.42, 0.2), Color(0.1, 0.26, 0.14), Color(0.42, 0.4, 0.36)][i], Vector3(-0.56 + i * 0.045, 1.07, 0.14), Vector3(0.036, 0.21, 0.15))
	k.tube("polymer", Color(0.02, 0.02, 0.02), PartKit.smooth(PackedVector3Array([Vector3(0.1, 1.1, 0.04), Vector3(0.14, 0.8, 0.02), Vector3(0.5, 0.55, 0.02), Vector3(0.6, 0.4, 0.015)]), 4), 0.006, 5)
	k.box("plastic_gloss", Color(0.55, 0.54, 0.5), Vector3(0.6, 0.36, 0.01), Vector3(0.12, 0.09, 0.02))


static func _h_hooks(k: PartKit) -> void:
	k.box("wood", Color(0.3, 0.18, 0.09), Vector3(0, 1.8, 0.012), Vector3(1.5, 0.1, 0.024))
	var cols := [Color(0.46, 0.48, 0.5), Color(0.36, 0.1, 0.08), Color(0.08, 0.14, 0.26), Color(0.42, 0.33, 0.1)]
	for i in 6:
		var x := -0.62 + i * 0.25
		k.tube("metal", STEEL, PackedVector3Array([Vector3(x, 1.8, 0.02), Vector3(x, 1.78, 0.08), Vector3(x, 1.83, 0.1)]), 0.006, 6)
		if i < 4:                                                          # clothes hanging in folds
			var rows := []
			for v in 7:
				var row := []
				var t := v / 6.0
				for a in 13:
					var u := a / 12.0 - 0.5
					var fold := sin(u * 22.0 + i * 2.0) * 0.016 * t
					row.append(Vector3(x + u * lerpf(0.05, 0.24 + 0.05 * (i % 2), minf(1.0, t * 1.6)), 1.8 - t * (0.62 + 0.12 * (i % 3)), 0.09 + fold + 0.03 * cos(u * PI)))
				rows.append(row)
			k.grid("fabric", cols[i], rows, false, true)
			k.grid("fabric", cols[i].darkened(0.3), rows, false, false)
	k.blob("leather", Color(0.1, 0.06, 0.035), Vector3(0.38, 1.35, 0.1), Vector3(0.15, 0.19, 0.06), Basis(), 0.5)                # a school bag
	k.tube("leather", Color(0.1, 0.06, 0.035), PackedVector3Array([Vector3(0.28, 1.5, 0.1), Vector3(0.38, 1.8, 0.09), Vector3(0.48, 1.5, 0.1)]), 0.01, 5)
	k.tube("fabric", Color(0.03, 0.03, 0.035), PackedVector3Array([Vector3(0.63, 1.78, 0.08), Vector3(0.63, 1.1, 0.07), Vector3(0.63, 0.98, 0.07)]), PackedFloat32Array([0.018, 0.035, 0.006]), 8)      # an umbrella
	for r in 2:                                                            # the shoe rack
		k.box("metal", STEEL.darkened(0.2), Vector3(0, 0.1 + r * 0.25, 0.16), Vector3(1.0, 0.014, 0.28))
		for i in 4:
			for s: float in [-1.0, 1.0]:
				k.blob("leather", [Color(0.05, 0.035, 0.03), Color(0.3, 0.3, 0.3), Color(0.2, 0.05, 0.04), Color(0.05, 0.08, 0.15)][(i + r) % 4], Vector3(-0.36 + i * 0.24 + s * 0.05, 0.142 + r * 0.25, 0.17), Vector3(0.042, 0.036, 0.12), Basis(), 0.6, 8, 5)
	for x: float in [-0.49, 0.49]:
		k.box("metal", STEEL.darkened(0.3), Vector3(x, 0.24, 0.16), Vector3(0.014, 0.48, 0.28))


## Framed pictures of hills, a boat and the sea; a mirror with a comb shelf.
static func _h_frames(k: PartKit) -> void:
	var pics := [[Vector3(-0.55, 1.7, 0), Vector2(0.5, 0.36)], [Vector3(0.05, 1.82, 0), Vector2(0.34, 0.44)], [Vector3(0.0, 1.38, 0), Vector2(0.3, 0.22)]]
	for i in pics.size():
		var at: Vector3 = pics[i][0]
		var s: Vector2 = pics[i][1]
		k.box("wood", Color(0.16, 0.09, 0.04) if i != 1 else Color(0.36, 0.26, 0.08), at + Vector3(0, 0, 0.012), Vector3(s.x + 0.05, s.y + 0.05, 0.024))
		k.box("paint_matte", [Color(0.42, 0.3, 0.2), Color(0.16, 0.26, 0.34), Color(0.45, 0.44, 0.38)][i], at + Vector3(0, 0, 0.0255), Vector3(s.x, s.y, 0.002))
		k.box("paint_matte", [Color(0.1, 0.16, 0.08), Color(0.05, 0.12, 0.16), Color(0.2, 0.15, 0.1)][i], at + Vector3(0, -s.y * 0.27, 0.027), Vector3(s.x, s.y * 0.46, 0.002))
		k.cyl("paint_matte", Color(0.6, 0.45, 0.2), at + Vector3(s.x * 0.2, s.y * 0.2, 0.0265), at + Vector3(s.x * 0.2, s.y * 0.2, 0.028), s.y * 0.1, -1.0, 12)
	k.box("wood", Color(0.3, 0.17, 0.07), Vector3(0.75, 1.55, 0.012), Vector3(0.44, 0.62, 0.024))
	k.box("chrome", Color(0.5, 0.55, 0.57), Vector3(0.75, 1.55, 0.026), Vector3(0.38, 0.56, 0.003))
	k.box("wood", Color(0.3, 0.17, 0.07), Vector3(0.75, 1.21, 0.06), Vector3(0.5, 0.02, 0.12))
	k.cyl("plastic_gloss", Color(0.05, 0.2, 0.35), Vector3(0.6, 1.22, 0.06), Vector3(0.6, 1.33, 0.06), 0.03, -1.0, 10)
	k.cyl("plastic_gloss", Color(0.5, 0.48, 0.4), Vector3(0.7, 1.22, 0.06), Vector3(0.7, 1.28, 0.06), 0.035, -1.0, 10)
	# a plastic chair's worth of sitting: a low trunk under them
	k.box("paint", Color(0.06, 0.13, 0.2), Vector3(-0.1, 0.22, 0.17), Vector3(1.1, 0.42, 0.32))
	for x: float in [-0.4, 0.2]:
		k.box("metal", STEEL, Vector3(x, 0.32, 0.332), Vector3(0.06, 0.1, 0.008))
	k.box("fabric", Color(0.4, 0.16, 0.06), Vector3(-0.1, 0.445, 0.17), Vector3(1.0, 0.03, 0.3))


## A lit advert in an aluminium box: a cup of chai, or the ferry at night. Our own brands.
static func _s_ad(k: PartKit, v: int) -> void:
	var c := Vector3(0, 1.38, 0.05)
	k.box("metal", STEEL.lightened(0.1), c, Vector3(1.9, 1.3, 0.1))
	var back := Color(0.42, 0.22, 0.05) if v == 0 else Color(0.02, 0.07, 0.16)
	k.box("lit", back, c + Vector3(0, 0, 0.0505), Vector3(1.8, 1.2, 0.002))
	if v == 0:
		k.box("lit", Color(0.5, 0.36, 0.14), c + Vector3(0, -0.42, 0.052), Vector3(1.8, 0.36, 0.002))
		k.plate("lit", Color(0.2, 0.07, 0.02), c + Vector3(0.5, -0.1, 0.054), Vector3.RIGHT, Vector3.UP, PackedVector2Array([Vector2(-0.13, -0.25), Vector2(0.13, -0.25), Vector2(0.19, 0.22), Vector2(-0.19, 0.22)]), 0.002)
		k.box("lit", Color(0.5, 0.4, 0.26), c + Vector3(0.5, 0.13, 0.056), Vector3(0.37, 0.05, 0.002))
		k.words("lit", Color(0.55, 0.52, 0.4), "HARBOUR CHAI", c + Vector3(-0.32, 0.22, 0.054), Vector3.RIGHT, Vector3.UP, 0.13)
		k.words("lit", Color(0.5, 0.42, 0.26), "ONE MORE CUP", c + Vector3(-0.32, 0.02, 0.054), Vector3.RIGHT, Vector3.UP, 0.075)
	else:
		k.box("lit", Color(0.01, 0.03, 0.06), c + Vector3(0, -0.4, 0.052), Vector3(1.8, 0.4, 0.002))
		k.cyl("lit", Color(0.5, 0.46, 0.34), c + Vector3(-0.55, 0.28, 0.052), c + Vector3(-0.55, 0.28, 0.054), 0.13, -1.0, 20)
		k.plate("lit", Color(0.36, 0.38, 0.4), c + Vector3(0.35, -0.2, 0.054), Vector3.RIGHT, Vector3.UP, PackedVector2Array([Vector2(-0.4, -0.06), Vector2(0.34, -0.06), Vector2(0.46, 0.06), Vector2(-0.46, 0.06)]), 0.002)
		k.box("lit", Color(0.4, 0.3, 0.12), c + Vector3(0.28, -0.08, 0.054), Vector3(0.52, 0.09, 0.002))
		for i in 6:
			k.box("lit", Color(0.4, 0.28, 0.1), c + Vector3(0.08 + i * 0.09, -0.34 - 0.03 * (i % 2), 0.0535), Vector3(0.05, 0.008, 0.001))
		k.words("lit", Color(0.5, 0.55, 0.6), "KALAPUR FERRY", c + Vector3(0.22, 0.3, 0.054), Vector3.RIGHT, Vector3.UP, 0.12)
		k.words("lit", Color(0.35, 0.42, 0.5), "ALL NIGHT", c + Vector3(0.22, 0.12, 0.054), Vector3.RIGHT, Vector3.UP, 0.08)


static func _s_map(k: PartKit) -> void:
	var c := Vector3(0, 1.45, 0.02)
	k.box("metal", STEEL, c, Vector3(2.1, 1.05, 0.04))
	k.box("paint_matte", Color(0.62, 0.63, 0.6), c + Vector3(0, 0, 0.021), Vector3(2.02, 0.97, 0.002))
	k.words("paint_matte", Color(0.05, 0.08, 0.1), "KALAPUR METRO", c + Vector3(-0.55, 0.39, 0.024), Vector3.RIGHT, Vector3.UP, 0.085)
	var lines := [[Color(0.0, 0.25, 0.32), [Vector2(-0.9, 0.1), Vector2(-0.3, 0.1), Vector2(0.0, -0.15), Vector2(0.9, -0.15)]],
		[Color(0.5, 0.12, 0.03), [Vector2(-0.7, -0.38), Vector2(-0.25, -0.12), Vector2(0.2, 0.18), Vector2(0.85, 0.18)]],
		[Color(0.35, 0.28, 0.02), [Vector2(0.45, 0.4), Vector2(0.45, -0.4)]]]
	for l: Array in lines:
		var pts: Array = l[1]
		for i in pts.size() - 1:
			var a: Vector2 = pts[i]
			var b: Vector2 = pts[i + 1]
			var m := (a + b) * 0.5
			k.box("paint_matte", l[0], c + Vector3(m.x, m.y, 0.024), Vector3(a.distance_to(b) + 0.015, 0.024, 0.002), Basis(Vector3.BACK, (b - a).angle()))
			for j in 4:
				var s := a.lerp(b, (j + 0.5) / 4.0)
				k.cyl("paint_matte", Color(0.7, 0.7, 0.68), c + Vector3(s.x, s.y, 0.024), c + Vector3(s.x, s.y, 0.028), 0.016, -1.0, 8)
	k.box("paint_matte", Color(0.45, 0.03, 0.02), c + Vector3(0.0, -0.15, 0.029), Vector3(0.05, 0.05, 0.002), Basis(Vector3.BACK, PI * 0.25))       # you are here


static func _s_seats(k: PartKit) -> void:
	k.box("metal", STEEL.darkened(0.2), Vector3(0, 0.4, 0.1), Vector3(2.3, 0.06, 0.06))
	for x: float in [-0.9, 0.9]:
		k.box("metal", STEEL.darkened(0.3), Vector3(x, 0.2, 0.12), Vector3(0.05, 0.4, 0.05))
		k.box("metal", STEEL.darkened(0.3), Vector3(x, 0.01, 0.17), Vector3(0.06, 0.02, 0.32))
	for i in 4:
		var x := -0.84 + i * 0.56
		var path := PartKit.smooth(PackedVector3Array([Vector3(x, 0.45, 0.34), Vector3(x, 0.44, 0.2), Vector3(x, 0.45, 0.08), Vector3(x, 0.6, 0.045), Vector3(x, 0.86, 0.02)]), 4)
		var sec := []
		for j in path.size():
			sec.append(Vector4(0.24, 0.006, 0.3, 0.0))
		k.loft("metal_bright", Color(0.55, 0.57, 0.58), path, sec, Vector3.RIGHT, 10)


static func _s_fire(k: PartKit) -> void:
	var red := Color(0.45, 0.03, 0.025)
	k.box("paint", red, Vector3(-0.35, 1.2, 0.11), Vector3(0.7, 0.85, 0.22))
	k.box("plastic_gloss", Color(0.05, 0.05, 0.055), Vector3(-0.35, 1.25, 0.2215), Vector3(0.54, 0.55, 0.003))
	k.torus("fabric", Color(0.5, 0.46, 0.38), Vector3(-0.35, 1.25, 0.215), Vector3.BACK, 0.17, 0.035, 22, 7)
	k.torus("metal", Color(0.5, 0.36, 0.1), Vector3(-0.35, 1.25, 0.22), Vector3.BACK, 0.06, 0.015, 14, 6)
	k.words("paint_matte", Color(0.7, 0.68, 0.62), "FIRE HOSE", Vector3(-0.35, 0.86, 0.224), Vector3.RIGHT, Vector3.UP, 0.06)
	for x: float in [0.3, 0.62]:
		k.lathe("paint", red, Vector3(x, 0.72, 0.12), Vector3.UP, PackedVector2Array([Vector2(0, 0), Vector2(0.075, 0), Vector2(0.08, 0.02), Vector2(0.08, 0.4), Vector2(0.05, 0.47), Vector2(0.025, 0.49), Vector2(0.025, 0.54), Vector2(0, 0.54)]), 14)
		k.box("metal_dark", Color(0.05, 0.05, 0.05), Vector3(x + 0.02, 1.28, 0.14), Vector3(0.03, 0.03, 0.12))
		k.tube("polymer", Color(0.03, 0.03, 0.03), PartKit.smooth(PackedVector3Array([Vector3(x - 0.02, 1.24, 0.12), Vector3(x - 0.1, 1.2, 0.14), Vector3(x - 0.1, 1.0, 0.16), Vector3(x - 0.08, 0.84, 0.17)]), 3), 0.01, 6)
		k.box("paint_matte", Color(0.65, 0.63, 0.55), Vector3(x, 1.0, 0.2005), Vector3(0.09, 0.14, 0.004))
	k.box("lit", Color(0.02, 0.3, 0.1), Vector3(0.46, 1.95, 0.02), Vector3(0.5, 0.2, 0.04))
	k.words("lit", Color(0.5, 0.6, 0.52), "WAY OUT", Vector3(0.46, 1.95, 0.0415), Vector3.RIGHT, Vector3.UP, 0.09)


static func _s_sign(k: PartKit) -> void:
	for x: float in [-0.8, 0.8]:
		k.cyl("metal", STEEL, Vector3(x, 2.75, 0), Vector3(x, 2.5, 0), 0.012, -1.0, 7)
	k.box("metal_dark", Color(0.03, 0.03, 0.035), Vector3(0, 2.36, 0), Vector3(2.1, 0.3, 0.09))
	for s: float in [-1.0, 1.0]:
		k.box("lit", Color(0.0, 0.09, 0.12), Vector3(0, 2.36, s * 0.046), Vector3(2.04, 0.25, 0.002))
		k.words("lit", Color(0.55, 0.58, 0.55), "PLATFORM 1" if s > 0.0 else "WAY OUT", Vector3(0.15, 2.36, s * 0.048), Vector3.RIGHT * s, Vector3.UP, 0.12)
		k.plate("lit", Color(0.55, 0.42, 0.05), Vector3(-0.78 * s, 2.36, s * 0.048), Vector3.RIGHT * s, Vector3.UP, PackedVector2Array([Vector2(-0.08, 0.0), Vector2(0.0, 0.08), Vector2(0.08, 0.0), Vector2(0.03, 0.0), Vector2(0.03, -0.08), Vector2(-0.03, -0.08), Vector2(-0.03, 0.0)]), 0.002)


static func _c_sofa(k: PartKit) -> void:
	var red := Color(0.2, 0.012, 0.04)
	k.box("polymer", Color(0.02, 0.02, 0.022), Vector3(0, 0.12, 0.15), Vector3(2.4, 0.16, 0.26))
	k.box("lit", Color(0.5, 0.04, 0.24), Vector3(0, 0.035, 0.27), Vector3(2.36, 0.018, 0.01))                      # light along the plinth
	for i in 4:
		k.blob("leather", red, Vector3(-0.9 + i * 0.6, 0.33, 0.2), Vector3(0.298, 0.11, 0.15), Basis(), 0.3)
		k.blob("leather", red.lightened(0.02), Vector3(-0.9 + i * 0.6, 0.7, 0.09), Vector3(0.298, 0.3, 0.075), Basis(), 0.3)
		for b in 4:
			k.cyl("metal", Color(0.5, 0.36, 0.12), Vector3(-1.05 + i * 0.6 + 0.3 * (b % 2), 0.6 + 0.2 * int(b / 2.0), 0.16), Vector3(-1.05 + i * 0.6 + 0.3 * (b % 2), 0.6 + 0.2 * int(b / 2.0), 0.168), 0.012, -1.0, 8)
	k.box("wood", Color(0.05, 0.025, 0.015), Vector3(0, 1.02, 0.06), Vector3(2.44, 0.05, 0.12))


static func _c_speaker(k: PartKit) -> void:
	for i in 3:
		var y := 0.45 + i * 0.78
		k.box("polymer", Color(0.018, 0.018, 0.02), Vector3(0, y, 0.17), Vector3(0.72, 0.75, 0.33))
		k.torus("metal_dark", Color(0.05, 0.05, 0.05), Vector3(0, y - 0.08, 0.336), Vector3.BACK, 0.25, 0.018, 24, 6)
		k.lathe("polymer", Color(0.04, 0.04, 0.045), Vector3(0, y - 0.08, 0.336), Vector3.BACK, PackedVector2Array([Vector2(0.24, 0.0), Vector2(0.13, -0.05), Vector2(0.075, -0.045), Vector2(0.05, -0.02), Vector2(0, -0.015)]), 20)
		k.box("metal_dark", Color(0.06, 0.06, 0.06), Vector3(0, y + 0.27, 0.338), Vector3(0.5, 0.09, 0.006))
		for s: float in [-1.0, 1.0]:
			k.box("metal_dark", Color(0.1, 0.1, 0.1), Vector3(s * 0.35, y + 0.36, 0.33), Vector3(0.05, 0.05, 0.02))
	k.box("lit", Color(0.05, 0.4, 0.5), Vector3(0.28, 2.05, 0.338), Vector3(0.012, 0.012, 0.004))


## A cocktail glass bent out of neon tube.
static func _c_neon(k: PartKit) -> void:
	k.box("polymer", Color(0.02, 0.02, 0.022), Vector3(0, 1.45, 0.01), Vector3(1.0, 1.1, 0.02))
	var pink := Color(0.62, 0.05, 0.3)
	var blue := Color(0.04, 0.36, 0.6)
	k.tube("lit", pink, PackedVector3Array([Vector3(-0.3, 1.78, 0.05), Vector3(0.3, 1.78, 0.05), Vector3(0.0, 1.45, 0.05), Vector3(-0.3, 1.78, 0.05)]), 0.012, 6)
	k.tube("lit", pink, PackedVector3Array([Vector3(0, 1.45, 0.05), Vector3(0, 1.12, 0.05)]), 0.012, 6)
	k.tube("lit", pink, PackedVector3Array([Vector3(-0.18, 1.1, 0.05), Vector3(0.18, 1.1, 0.05)]), 0.012, 6)
	k.tube("lit", blue, PackedVector3Array([Vector3(-0.22, 1.7, 0.055), Vector3(0.22, 1.7, 0.055)]), 0.01, 6)
	k.torus("lit", Color(0.1, 0.5, 0.12), Vector3(0.24, 1.86, 0.05), Vector3.BACK, 0.06, 0.01, 14, 6)
	k.tube("lit", Color(0.55, 0.4, 0.06), PackedVector3Array([Vector3(0.24, 1.86, 0.055), Vector3(0.05, 1.55, 0.055)]), 0.007, 5)


static func _c_truss(k: PartKit) -> void:
	var y := 2.52
	var alu := Color(0.45, 0.46, 0.48)
	for a: Vector2 in [Vector2(-0.1, 0.1), Vector2(0.1, 0.1), Vector2(-0.1, -0.1), Vector2(0.1, -0.1)]:
		k.tube("metal", alu, PackedVector3Array([Vector3(-2.4, y + a.y, a.x), Vector3(2.4, y + a.y, a.x)]), 0.018, 6)
	for i in 16:
		var x := -2.4 + i * 0.3
		for z: float in [-0.1, 0.1]:
			k.tube("metal", alu, PackedVector3Array([Vector3(x, y - 0.1, z), Vector3(x + 0.15, y + 0.1, z), Vector3(x + 0.3, y - 0.1, z)]), 0.008, 4, false)
	for i in 4:
		var at := Vector3(-1.8 + i * 1.2, y - 0.2, 0)
		var aim := Vector3(0.3 * (1 if i % 2 else -1), -1.0, 0.35).normalized()
		var col: Color = [Color(0.6, 0.04, 0.26), Color(0.05, 0.3, 0.62), Color(0.55, 0.34, 0.05), Color(0.3, 0.06, 0.6)][i]
		k.tube("metal_dark", Color(0.04, 0.04, 0.04), PackedVector3Array([at + Vector3(-0.09, 0.0, 0), at + Vector3(-0.09, 0.12, 0), at + Vector3(0.09, 0.12, 0), at + Vector3(0.09, 0, 0)]), 0.008, 5)
		k.cyl("metal_dark", Color(0.03, 0.03, 0.032), at - aim * 0.1, at + aim * 0.13, 0.055, 0.08, 14)
		k.cyl("lit", col, at + aim * 0.122, at + aim * 0.132, 0.07, -1.0, 14)
	

static func _c_ball(k: PartKit) -> void:
	var c := Vector3(0, 2.3, 0)
	k.cyl("metal", STEEL, Vector3(0, 2.75, 0), Vector3(0, 2.53, 0), 0.008, -1.0, 6)
	k.cyl("metal_dark", Color(0.05, 0.05, 0.05), Vector3(0, 2.74, 0), Vector3(0, 2.68, 0), 0.05, -1.0, 10)
	for i in 11:                                                             # rings of little mirrors, each flat
		var a := PI * (i + 0.5) / 11.0
		var n := maxi(4, int(22 * sin(a)))
		for j in n:
			var b := TAU * j / n + i * 0.3
			var d := Vector3(sin(a) * cos(b), cos(a), sin(a) * sin(b))
			var lit := (i * 7 + j * 5) % 11 == 0
			k.box("lit" if lit else "chrome", Color(0.5, 0.35, 0.55) if lit else Color(0.5, 0.45, 0.55), c + d * 0.23, Vector3(0.058, 0.058, 0.006), Basis.looking_at(d, Vector3.UP if absf(d.y) < 0.95 else Vector3.RIGHT))


static func _o_files(k: PartKit) -> void:
	for i in 3:
		var g := [Color(0.2, 0.23, 0.22), Color(0.23, 0.22, 0.18), Color(0.2, 0.23, 0.22)][i] as Color
		var x := -0.5 + i * 0.5
		k.box("paint_matte", g, Vector3(x, 0.67, DEEP * 0.5 - 0.01), Vector3(0.47, 1.32, DEEP - 0.04))
		for r in 4:
			k.box("paint_matte", g.lightened(0.05), Vector3(x, 0.17 + r * 0.325, DEEP - 0.025), Vector3(0.435, 0.3, 0.014))
			k.box("metal", STEEL, Vector3(x, 0.21 + r * 0.325, DEEP - 0.014), Vector3(0.12, 0.018, 0.014))
			k.box("paint_matte", Color(0.6, 0.58, 0.48), Vector3(x, 0.265 + r * 0.325, DEEP - 0.016), Vector3(0.08, 0.035, 0.004))
		var y := 1.335
		for f in 5 - i:                                                    # files tied with string, piled on top
			var col: Color = [Color(0.36, 0.26, 0.12), Color(0.35, 0.12, 0.08), Color(0.14, 0.2, 0.26), Color(0.4, 0.36, 0.26)][(f + i) % 4]
			k.box("cardboard", col, Vector3(x + 0.02 * ((f * 7) % 3 - 1), y + 0.03, 0.16), Vector3(0.36, 0.055, 0.25), Basis(Vector3.UP, 0.08 * ((f * 5) % 3 - 1)))
			k.box("paint_matte", Color(0.55, 0.52, 0.44), Vector3(x, y + 0.03, 0.165), Vector3(0.33, 0.04, 0.25))
			y += 0.062


static func _o_board(k: PartKit) -> void:
	k.box("wood", Color(0.3, 0.18, 0.09), Vector3(0, 1.55, 0.014), Vector3(1.7, 1.05, 0.028))
	k.box("fabric", Color(0.04, 0.13, 0.08), Vector3(0, 1.55, 0.029), Vector3(1.6, 0.95, 0.004))
	var rng := RandomNumberGenerator.new()
	rng.seed = 23
	for i in 12:
		var at := Vector3(-0.62 + 0.25 * (i % 6) + rng.randf_range(-0.03, 0.03), 1.76 - 0.42 * int(i / 6.0) + rng.randf_range(-0.05, 0.05), 0.033 + i * 0.0006)
		var s := Vector2(0.2, 0.28) * rng.randf_range(0.7, 1.1)
		var tilt := Basis(Vector3.BACK, rng.randf_range(-0.08, 0.08))
		k.box("paint_matte", [Color(0.62, 0.61, 0.55), Color(0.6, 0.55, 0.3), Color(0.5, 0.58, 0.6), Color(0.62, 0.61, 0.55)][i % 4], at, Vector3(s.x, s.y, 0.001), tilt)
		for l in 5:
			k.box("paint_matte", Color(0.15, 0.15, 0.17), at + tilt * Vector3(-0.01 * (l % 2), s.y * (0.3 - l * 0.13), 0.0009), Vector3(s.x * (0.78 - 0.1 * (l % 3)), 0.007, 0.0004), tilt)
		k.cyl("plastic_gloss", [Color(0.5, 0.04, 0.03), Color(0.03, 0.15, 0.45), Color(0.45, 0.35, 0.03)][i % 3], at + tilt * Vector3(0, s.y * 0.44, 0), at + tilt * Vector3(0, s.y * 0.44, 0.012), 0.008, -1.0, 7)


## Wooden shelves of cloth bales (a wholesaler) or of ledgers (an office).
static func _o_shelf(k: PartKit, cloth: bool) -> void:
	var w := 2.2
	var wood := Color(0.24, 0.14, 0.07)
	for sx: float in [-1.0, 0.0, 1.0]:
		k.box("wood", wood, Vector3(sx * w * 0.5, 1.1, DEEP * 0.5 - 0.01), Vector3(0.03, 2.2, DEEP - 0.03))
	var rng := RandomNumberGenerator.new()
	rng.seed = 31 + int(cloth)
	for r in 5:
		var y := 0.1 + r * 0.52
		k.box("wood", wood.lightened(0.04), Vector3(0, y, DEEP * 0.5 - 0.01), Vector3(w, 0.024, DEEP - 0.03))
		if r == 4:
			continue
		var x := -w * 0.5 + 0.03
		while x < w * 0.5 - 0.1:
			if absf(x) < 0.05:
				x = 0.03
			if cloth:
				var col := Color.from_hsv(rng.randf(), 0.55, rng.randf_range(0.18, 0.5))
				for lv in rng.randi_range(2, 3):
					k.blob("fabric", col.lightened(0.05 * lv), Vector3(x + 0.17, y + 0.08 + lv * 0.135, DEEP * 0.5), Vector3(0.165, 0.066, DEEP * 0.42), Basis(), 0.35, 8, 4)
				x += 0.35
			else:
				var t := rng.randf_range(0.055, 0.1)
				var h := rng.randf_range(0.3, 0.38)
				var col: Color = [Color(0.3, 0.05, 0.04), Color(0.08, 0.14, 0.1), Color(0.1, 0.1, 0.2), Color(0.34, 0.26, 0.12)][rng.randi() % 4]
				k.box("cardboard", col, Vector3(x + t * 0.5, y + 0.012 + h * 0.5, 0.17), Vector3(t - 0.004, h, 0.24), Basis(Vector3.BACK, 0.12 if rng.randf() < 0.1 else 0.0))
				k.box("paint_matte", Color(0.6, 0.57, 0.46), Vector3(x + t * 0.5, y + 0.012 + h * 0.62, 0.291), Vector3(t * 0.7, 0.07, 0.002))
				x += t


static func _o_cooler(k: PartKit) -> void:
	k.box("plastic_gloss", Color(0.55, 0.55, 0.52), Vector3(-0.3, 0.5, 0.17), Vector3(0.33, 1.0, 0.32))
	k.box("polymer", Color(0.05, 0.05, 0.055), Vector3(-0.3, 0.78, 0.331), Vector3(0.26, 0.22, 0.004))
	for i in 2:
		k.box("plastic_gloss", [Color(0.05, 0.15, 0.45), Color(0.45, 0.04, 0.03)][i], Vector3(-0.36 + i * 0.12, 0.84, 0.338), Vector3(0.03, 0.045, 0.02))
	k.lathe("plastic_gloss", Color(0.1, 0.26, 0.4), Vector3(-0.3, 1.0, 0.17), Vector3.UP, PackedVector2Array([Vector2(0.03, 0), Vector2(0.04, 0.03), Vector2(0.13, 0.08), Vector2(0.135, 0.2), Vector2(0.125, 0.21), Vector2(0.135, 0.22), Vector2(0.135, 0.38), Vector2(0.11, 0.41), Vector2(0, 0.41)]), 16)
	k.cyl("plastic_gloss", Color(0.6, 0.6, 0.56), Vector3(-0.04, 0.95, 0.05), Vector3(-0.04, 1.3, 0.05), 0.035, -1.0, 10)        # paper cups
	# a wall fan and the visitors' chairs folded under it
	var c := Vector3(0.45, 2.0, 0.24)
	k.box("plastic_gloss", Color(0.1, 0.12, 0.14), Vector3(0.45, 1.9, 0.03), Vector3(0.14, 0.2, 0.06))
	k.tube("plastic_gloss", Color(0.1, 0.12, 0.14), PackedVector3Array([Vector3(0.45, 1.92, 0.05), Vector3(0.45, 1.96, 0.12), c - Vector3(0, 0, 0.06)]), 0.025, 7)
	for i in 5:
		k.torus("metal", STEEL, c + Vector3(0, 0, 0.05 - 0.012 * i), Vector3.BACK, 0.06 + i * 0.036, 0.003, 22, 4)
	for i in 14:
		var a := TAU * i / 14.0
		k.tube("metal", STEEL, PackedVector3Array([c + Vector3(cos(a) * 0.05, sin(a) * 0.05, 0.055), c + Vector3(cos(a) * 0.205, sin(a) * 0.205, 0.0)]), 0.0022, 3, false)
	for i in 3:
		var a := TAU * i / 3.0 + 0.4
		k.box("plastic_gloss", Color(0.12, 0.2, 0.3), c + Vector3(cos(a), sin(a), 0) * 0.1, Vector3(0.15, 0.08, 0.004), Basis(Vector3.BACK, a) * Basis(Vector3.RIGHT, 0.4))
	for i in 3:
		var x := 0.25 + i * 0.09
		k.box("paint_matte", Color(0.12, 0.16, 0.2), Vector3(x, 0.45, 0.17), Vector3(0.02, 0.8, 0.3), Basis(Vector3.BACK, 0.09))
