class_name ShopFace
extends RefCounted
## What makes a row of shop-houses read as old Bombay instead of painted boxes (L-518): on every house a plinth,
## pilasters at the party walls, stepped cornices, a parapet with a coping and one of four tops (plain, stepped Art
## Deco, curved gable, pierced balustrade), a balcony on brackets with iron railings (washing, plants, a chair), an
## awning over the shutter, a tube light that washes the wall under it, a meter box with its conduit, and on the
## roof a stair cabin, a dish and a clothes line.
## Looks only, on Medium/High: nothing collides and no roof here can be reached, so cover, bots and sims are
## unchanged. Everything is picked from where the house stands (no rng), the same on every phone. One mesh per 100 m
## group with lower-detail versions, plus one additive draw for the tubes.
##
## House frame: origin on the ground at the middle of the front wall's outer face, +x along the wall, +z to the road.

const FAR_M := 170.0
const DETAIL_M := 75.0             ## from a 100 m group's middle, so everything within ~25 m of you always has it
const WASH := preload("res://game/art/shaders/wall_wash.gdshader")
const TRIMS := [Color(0.58, 0.55, 0.47), Color(0.47, 0.46, 0.42), Color(0.55, 0.47, 0.35), Color(0.38, 0.43, 0.42)]
const PAINTS := {"shop_a": Color(0.36, 0.5, 0.47), "shop_b": Color(0.56, 0.47, 0.29), "wall": Color(0.4, 0.4, 0.39)}
const CLOTHS := [Color(0.1, 0.24, 0.42), Color(0.12, 0.33, 0.24), Color(0.5, 0.34, 0.1), Color(0.35, 0.36, 0.38)]
const WASHING := [Color(0.75, 0.74, 0.7), Color(0.2, 0.33, 0.5), Color(0.72, 0.55, 0.2), Color(0.25, 0.45, 0.38), Color(0.6, 0.62, 0.66)]
const IRON := Color(0.09, 0.1, 0.11)
const TUBE_COOL := Color(0.72, 0.9, 1.0)
const TUBE_WARM := Color(1.0, 0.74, 0.42)
const BALCONY_DEEP := 0.95


## 0..1, fixed by the place and what it is asked for.
static func pick(at: Vector3, salt: int) -> float:
	return fposmod(sin(at.x * 12.9898 + at.z * 78.233 + salt * 37.719) * 43758.5453, 1.0)


## The floor (1-based storey index) that has a balcony, or 0. The windows there carry no AC unit or box grille.
static func balcony_floor(centre: Vector3, floors: int) -> int:
	if floors < 2 or pick(centre, 1) > 0.62:
		return 0
	return floors - 1


## Where a balcony's slab lies: over a first floor's shop board it sits just above the board.
static func balcony_y(f: int) -> float:
	return f * 3.0 - 0.02 if f > 1 else 3.74


## Every shop-house in `buildings`. `wash_mat` (sector) → the material its tubes use. Returns the nodes added.
## A house's parts are built once per design (width class, storeys, paint and one of VARIANTS) and stamped along the
## street: building all ~200 houses part by part took seconds of loading. Railings, washing, plants and other small
## parts are a second mesh per group, drawn only within DETAIL_M.
static func add(root: Node3D, buildings: Array, openings: Array, wash_mat: Callable) -> Array:
	var solid := {}                                                      # group → [verts, normals, colors, uv, uv2]
	var fine := {}
	var glow := {}
	var sector_of := {}
	var doors := {}
	for o: Dictionary in openings:
		if o.door and str(o.get("style", "")) in ["shop", "shop_shut"]:
			if not doors.has(o.group):
				doors[o.group] = []
			doors[o.group].append([o.pos, o.style == "shop"])
	for bd: Dictionary in buildings:
		if not bd.get("shop", false) or not bd.has("front"):
			continue
		var g: String = bd.group
		if not solid.has(g):
			solid[g] = _empty()
			fine[g] = _empty()
			glow[g] = _empty()
			sector_of[g] = bd.sector
		_place(solid[g], fine[g], glow[g], bd, doors.get(g, []))
	var names := solid.keys()
	names.sort()
	var added := []
	for g: String in names:
		added.append(_node(root, "ShopFace_" + g, solid[g], PartKit.shared("solid"), FAR_M))
		if not (fine[g][0] as PackedVector3Array).is_empty():
			var mi := _node(root, "ShopDetail_" + g, fine[g], PartKit.shared("solid"), DETAIL_M)
			mi.visibility_range_end_margin = 6.0
			mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
			added.append(mi)
		if not (glow[g][0] as PackedVector3Array).is_empty():
			added.append(_node(root, "ShopTubes_" + g, glow[g], wash_mat.call(sector_of[g]), FAR_M))
	return added


static func _node(root: Node3D, node_name: String, acc: Array, mat: Material, far: float) -> MeshInstance3D:
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _arrays(acc))
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = far
	root.add_child(mi)
	return mi


static func _empty() -> Array:
	return [PackedVector3Array(), PackedVector3Array(), PackedColorArray(), PackedVector2Array(), PackedVector2Array()]


static func _arrays(acc: Array) -> Array:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = acc[0]
	a[Mesh.ARRAY_NORMAL] = acc[1]
	a[Mesh.ARRAY_COLOR] = acc[2]
	a[Mesh.ARRAY_TEX_UV] = acc[3]
	a[Mesh.ARRAY_TEX_UV2] = acc[4]
	return a


## Adds a copy of `part` (a design's main or fine arrays) at `xf` to a group's arrays.
static func _stamp(acc: Array, part: Array, xf: Transform3D) -> void:
	if part.is_empty():
		return
	acc[0].append_array(xf * (part[0] as PackedVector3Array))
	acc[1].append_array(Transform3D(xf.basis.orthonormalized(), Vector3.ZERO) * (part[1] as PackedVector3Array))
	acc[2].append_array(part[2])
	acc[3].append_array(part[3])
	acc[4].append_array(part[4])


const VARIANTS := 4
static var _designs := {}


## A design's arrays, [main parts, fine parts], built the first time it is needed.
static func _design(key: String, build: Callable) -> Array:
	if not _designs.has(key):
		var k := PartKit.new(true)
		build.call(k)
		var out := []
		for fine_layer in [false, true]:
			var mesh := k._mesh_for(fine_layer, false)
			if mesh == null:
				out.append([])
				continue
			var a := BuildingParts._flat(mesh.surface_get_arrays(0))
			out.append([a[Mesh.ARRAY_VERTEX], a[Mesh.ARRAY_NORMAL], a[Mesh.ARRAY_COLOR], a[Mesh.ARRAY_TEX_UV], a[Mesh.ARRAY_TEX_UV2]])
		_designs[key] = out
	return _designs[key]


## The front-wall frame of a building.
static func _frame_of(bd: Dictionary) -> Transform3D:
	var front: Vector3 = bd.front
	var deep: float = bd.w if absf(front.x) > 0.5 else bd.d
	return Transform3D(Basis(Vector3.UP, atan2(front.x, front.z)), (bd.c as Vector3) + front * (deep * 0.5 + HarbourMap.WALL * 0.5))


static func _place(solid: Array, fine: Array, glow: Array, bd: Dictionary, group_doors: Array) -> void:
	var c: Vector3 = bd.c
	var ns := absf((bd.front as Vector3).x) > 0.5
	var u: float = bd.d if ns else bd.w
	var full: float = (bd.w if ns else bd.d) + HarbourMap.WALL
	var floors := int(round(float(bd.height) / 3.0))
	var mat: String = bd.get("mat", "wall")
	var bf := balcony_floor(c, floors)
	var xf := _frame_of(bd)
	var v := int(pick(c, 2) * VARIANTS)
	var wide := u >= 7.0
	var std := 7.7 if wide else 6.25                                     # drawn at this width, stretched a few % to fit
	var key := "%s|%d|%d|%s|%d" % [mat, floors, v, wide, bf]
	var part := _design(key, func(k: PartKit) -> void: _house(k, v, std, floors * 3.0, full, floors, bf, mat))
	var fit := xf * Transform3D(Basis.from_scale(Vector3(u / std, 1, 1)), Vector3.ZERO)
	_stamp(solid, part[0], fit)
	_stamp(fine, part[1], fit)
	var inv := xf.affine_inverse()
	for door: Array in group_doors:
		var d: Vector3 = door[0]
		var p := inv * d
		if absf(p.x) > u * 0.5 or absf(p.z) > 0.6:
			continue
		var at := xf * Transform3D(Basis.IDENTITY, Vector3(p.x, 0, 0))
		if pick(d, 3) < 0.62:
			var kind := int(pick(d, 8) * (CLOTHS.size() + 2))             # two in six are tin
			var half := minf(1.55, u * 0.5 - absf(p.x) - 0.1)
			_stamp(solid, _design("awning|%d" % kind, func(k: PartKit) -> void: _awning(k, kind))[0], at * Transform3D(Basis.from_scale(Vector3(half / 1.5, 1, 1)), Vector3.ZERO))
		if pick(d, 10) < 0.62:                                           # not every shopkeeper leaves a light on
			_stamp(solid, _design("batten", _batten)[0], at)
			var light := _light(pick(d, 11) < 0.35, door[1])
			_stamp(glow, light, at)
			var id := PackedVector2Array()
			id.resize((light[0] as PackedVector3Array).size())
			id.fill(Vector2(pick(d, 12), 0))
			var end: PackedVector2Array = glow[4]
			glow[4] = end.slice(0, end.size() - id.size()) + id


static func _house(k: PartKit, v: int, u: float, h: float, full: float, floors: int, bf: int, mat: String) -> void:
	var c := Vector3(v * 3.7 + floors * 11.3, 0, bf * 5.1 + mat.length() * 2.3 + u)   # what `pick` varies this design by
	var trim: Color = TRIMS[v % TRIMS.size()]
	var paint: Color = PAINTS.get(mat, PAINTS["wall"])
	var half := u * 0.5
	# --- the wall's own architecture
	for s: float in [-1.0, 1.0]:
		var x := s * (half - 0.14)
		k.box("plaster", trim.darkened(0.45), Vector3(s * (half - 0.17), 0.2, 0.05), Vector3(0.34, 0.4, 0.1))          # pilaster feet
		k.box("plaster", trim, Vector3(x, 0.4 + (h - 0.4) * 0.5, 0.035), Vector3(0.24, h - 0.4, 0.07))
		k.box("plaster", trim.darkened(0.12), Vector3(x, h * 0.5 + 0.2, 0.075), Vector3(0.1, h - 1.6, 0.012))        # sunk panel's shade
		for f in range(1, floors + 1):                                                                              # a capital at each floor
			k.box("plaster", trim.lightened(0.06), Vector3(x, f * 3.0 - 0.28, 0.05), Vector3(0.3, 0.09, 0.1))
	for f in range(2, floors):                                                                                     # stepped string courses
		_course(k, trim, u - 0.02, f * 3.0 - 0.1, 0.6)
	_course(k, trim, u, h - 0.12, 1.0)
	_top(k, v, u, h, full, trim, paint)
	# --- windows' surrounds upstairs: a raised plaster band each side
	var spots: Array = [0.0] if u < 7.0 else [-u * 0.24, u * 0.24]
	for f in range(1, floors):
		for sx: float in spots:
			for e: float in [-1.0, 1.0]:
				k.box("plaster", trim, Vector3(sx + e * 0.93, f * 3.0 + 1.6, 0.02), Vector3(0.12, 1.36, 0.04))
	if bf > 0:
		_balcony(k, c, u, balcony_y(bf), bf, trim)
	k.fine = true
	_meter_box(k, -half + 0.52, h)
	k.fine = false
	_roof(k, c, u, h, full, trim, paint)


## A cornice of three steps, `m` its size.
static func _course(k: PartKit, trim: Color, w: float, y: float, m: float) -> void:
	k.box("plaster", trim.darkened(0.1), Vector3(0, y - 0.07 * m, 0.05 * m), Vector3(w, 0.08 * m, 0.1 * m))
	k.box("plaster", trim, Vector3(0, y, 0.09 * m), Vector3(w, 0.07 * m, 0.18 * m))
	k.box("plaster", trim.lightened(0.08), Vector3(0, y + 0.07 * m, 0.14 * m), Vector3(w, 0.07 * m, 0.28 * m))


## The parapet round the roof and the front's own top.
static func _top(k: PartKit, kind: int, u: float, h: float, full: float, trim: Color, paint: Color) -> void:
	var wall := paint.lerp(trim, 0.25)
	var ph := 0.75
	for side in 3:                                                      # back and both ends: plain wall with a coping
		var along := side == 0
		var at := Vector3(0, h + ph * 0.5, -full + 0.07) if along else Vector3((-1.0 if side == 1 else 1.0) * (u * 0.5 - 0.07), h + ph * 0.5, -full * 0.5)
		var size := Vector3(u, ph, 0.14) if along else Vector3(0.14, ph, full - 0.2)
		k.box("plaster", wall.darkened(0.08), at, size)
		k.box("plaster", trim, at + Vector3(0, ph * 0.5 + 0.03, 0), size * Vector3(1.0, 0.0, 1.0) + Vector3(0.08 if not along else 0.0, 0.06, 0.08 if along else 0.0))
	match kind:
		0:                                                              # plain, with sunk panels
			k.box("plaster", wall, Vector3(0, h + 0.42, -0.08), Vector3(u, 0.84, 0.16))
			var n := maxi(2, int(u / 1.6))
			for i in n:
				k.box("plaster", wall.darkened(0.2), Vector3((i + 0.5) / n * u - u * 0.5, h + 0.42, 0.004), Vector3(u / n - 0.3, 0.44, 0.01))
			k.box("plaster", trim, Vector3(0, h + 0.88, -0.06), Vector3(u, 0.08, 0.28))
		1:                                                              # Art Deco: three steps and upright fins
			for i in 3:
				var w := u * (1.0 - i * 0.27)
				k.box("plaster", wall if i < 2 else trim, Vector3(0, h + 0.3 + i * 0.36, -0.1 + i * 0.02), Vector3(w, 0.6 if i == 0 else 0.4, 0.2))
				k.box("plaster", trim, Vector3(0, h + 0.63 + i * 0.36, -0.06), Vector3(w + 0.06, 0.06, 0.28))
			for e in [-1, 0, 1]:
				k.box("plaster", trim.lightened(0.05), Vector3(e * 0.26, h + 0.72, 0.03), Vector3(0.1, 1.5 - absi(e) * 0.24, 0.12))
		2:                                                              # a curved gable with a round boss
			var pts := PackedVector2Array([Vector2(-u * 0.5, 0.0), Vector2(-u * 0.5, 0.62)])
			for i in 13:
				var t := i / 12.0
				pts.append(Vector2(lerpf(-u * 0.36, u * 0.36, t), 0.62 + 0.72 * pow(sin(t * PI), 0.75)))
			pts.append(Vector2(u * 0.5, 0.62))
			pts.append(Vector2(u * 0.5, 0.0))
			k.plate("plaster", wall, Vector3(0, h, -0.08), Vector3.RIGHT, Vector3.UP, pts, 0.16)
			var rim := PackedVector3Array()
			for i in range(1, pts.size() - 1):
				rim.append(Vector3(pts[i].x, h + pts[i].y + 0.03, -0.06))
			k.tube("plaster", trim, rim, 0.055, 5)
			k.lathe("plaster", trim, Vector3(0, h + 0.82, 0.0), Vector3.BACK, PackedVector2Array([Vector2(0.27, 0.0), Vector2(0.27, 0.05), Vector2(0.2, 0.07), Vector2(0.18, 0.03), Vector2(0.0, 0.05)]), 14)
		_:                                                              # a pierced balustrade between piers
			k.box("plaster", wall, Vector3(0, h + 0.1, -0.08), Vector3(u, 0.2, 0.16))
			k.box("plaster", trim, Vector3(0, h + 0.86, -0.08), Vector3(u, 0.1, 0.24))
			var m := int(u / 0.3)
			for i in m:
				var x := (i + 0.5) / m * u - u * 0.5
				k.lathe("plaster", trim, Vector3(x, h + 0.2, -0.08), Vector3.UP, PackedVector2Array([Vector2(0.05, 0.0), Vector2(0.085, 0.16), Vector2(0.04, 0.38), Vector2(0.06, 0.61)]), 6, 0.0, false)
			for x: float in [-u * 0.5 + 0.17, 0.0, u * 0.5 - 0.17]:
				k.box("plaster", trim, Vector3(x, h + 0.52, -0.08), Vector3(0.32, 1.04, 0.28))
				k.blob("plaster", trim, Vector3(x, h + 1.14, -0.08), Vector3(0.11, 0.12, 0.11), Basis.IDENTITY, 1.0, 8, 5)


static func _balcony(k: PartKit, c: Vector3, u: float, y: float, f: int, trim: Color) -> void:
	var w := u - 0.9
	var z1 := BALCONY_DEEP
	k.box("plaster", trim.darkened(0.18), Vector3(0, y - 0.07, z1 * 0.5), Vector3(w, 0.14, z1))
	k.box("plaster", trim, Vector3(0, y - 0.03, z1 * 0.5 + 0.02), Vector3(w + 0.08, 0.05, z1 + 0.04))
	var brackets := maxi(2, int(round(w / 1.9)) + 1)
	for i in brackets:                                                   # curved brackets under the slab
		var x := lerpf(-w * 0.5 + 0.14, w * 0.5 - 0.14, i / float(brackets - 1))
		if f == 1:                                                       # over the shop boards: short ones, clear of the letters
			k.box("plaster", trim.darkened(0.1), Vector3(x, y - 0.18, 0.2), Vector3(0.12, 0.1, 0.4))
			continue
		k.plate("plaster", trim.darkened(0.1), Vector3(x, y - 0.14, 0.0), Vector3.BACK, Vector3.UP, PackedVector2Array([
			Vector2(0, 0), Vector2(0, -0.55), Vector2(0.07, -0.52), Vector2(0.14, -0.34), Vector2(0.3, -0.18), Vector2(0.62, -0.1), Vector2(0.7, 0)]), 0.12)
	var iron := pick(c, 5) < 0.7
	var rail := y + 0.95
	var runs := [[Vector3(-w * 0.5 + 0.05, 0, z1 - 0.05), Vector3(w * 0.5 - 0.05, 0, z1 - 0.05)],
		[Vector3(-w * 0.5 + 0.05, 0, 0.0), Vector3(-w * 0.5 + 0.05, 0, z1 - 0.05)],
		[Vector3(w * 0.5 - 0.05, 0, 0.0), Vector3(w * 0.5 - 0.05, 0, z1 - 0.05)]]
	for run: Array in runs:
		var a: Vector3 = run[0]
		var b: Vector3 = run[1]
		var mid := (a + b) * 0.5
		var long := a.distance_to(b)
		var turn := Basis(Vector3.UP, atan2(-(b - a).z, (b - a).x))
		k.box("metal" if iron else "plaster", IRON if iron else trim, Vector3(mid.x, rail, mid.z), Vector3(long + 0.06, 0.05, 0.07), turn)
		if iron:
			k.fine = true
			k.box("metal", IRON, Vector3(mid.x, y + 0.1, mid.z), Vector3(long, 0.03, 0.03), turn)
			k.box("metal", IRON, Vector3(mid.x, y + 0.76, mid.z), Vector3(long, 0.025, 0.025), turn)
			var n := maxi(3, int(long / 0.13))
			for i in n + 1:
				var p := a.lerp(b, i / float(n))
				k.box("metal", IRON, Vector3(p.x, y + 0.5, p.z), Vector3(0.018, 0.86, 0.018))
			var rings := maxi(1, int(long / 0.26))
			for i in rings:                                              # a row of rings under the hand rail
				var p := a.lerp(b, (i + 0.5) / rings)
				k.torus("metal", IRON, Vector3(p.x, y + 0.855, p.z), turn * Vector3.BACK, 0.07, 0.009, 8, 3)
			k.fine = false
		else:
			k.box("plaster", trim.darkened(0.06), Vector3(mid.x, y + 0.2, mid.z), Vector3(long, 0.4, 0.1), turn)
			var n := maxi(2, int(long / 0.34))
			for i in n:
				var p := a.lerp(b, (i + 0.5) / n)
				k.box("plaster", trim, Vector3(p.x, y + 0.66, p.z), Vector3(0.12, 0.54, 0.09), turn)
	# what people keep there
	k.fine = true
	if pick(c, 6) < 0.6:                                                 # washing over the rail
		var x := -w * 0.5 + 0.5
		var i := 0
		while x < w * 0.5 - 0.5:
			var r := pick(c, 20 + i)
			if r < 0.55:
				var ww := 0.35 + r * 0.5
				var col: Color = WASHING[(i + int(r * 40.0)) % WASHING.size()]
				_cloth(k, col, Vector3(x + ww * 0.5, rail + 0.03, z1 - 0.05), ww, 0.4 + r * 0.6)
				x += ww
			x += 0.18 + r * 0.4
			i += 1
	if pick(c, 7) < 0.6:                                                 # plants in clay pots
		for i in 3:
			_plant(k, Vector3(w * 0.5 - 0.3 - i * 0.36, y, 0.68), 0.8 + 0.4 * pick(c, 30 + i))
	k.fine = false


## A piece of washing hung over a rail: both halves, wavy at the hem.
static func _cloth(k: PartKit, col: Color, at: Vector3, w: float, drop: float) -> void:
	for s: float in [1.0, -1.0]:
		var rows := []
		for v in 4:
			var t := v / 3.0
			var row := []
			for i in 6:
				var x := (i / 5.0 - 0.5) * w
				row.append(at + Vector3(x * (1.0 - 0.06 * t), -t * drop * (1.0 if s > 0.0 else 0.6), s * (0.04 + 0.03 * t * sin(i * 2.1 + at.x * 5.0))))
			rows.append(row)
		k.grid("fabric", col, rows, false, s < 0.0)


static func _plant(k: PartKit, at: Vector3, m: float) -> void:
	k.lathe("plaster", Color(0.45, 0.24, 0.14), at, Vector3.UP, PackedVector2Array([Vector2(0.08, 0.0), Vector2(0.12, 0.2), Vector2(0.14, 0.21), Vector2(0.14, 0.25), Vector2(0.0, 0.23)]), 8)
	for i in 9:
		var a := i * 2.4
		var tip := at + Vector3(cos(a) * (0.12 + 0.03 * (i % 4)), 0.3 + 0.3 * m * (0.5 + 0.5 * fposmod(i * 0.37, 1.0)), sin(a) * (0.12 + 0.03 * (i % 4)))
		var side := Vector3(-sin(a), 0, cos(a)) * 0.05
		var root := at + Vector3(0, 0.22, 0)
		var mid := root.lerp(tip, 0.6) + Vector3(0, 0.06, 0)
		for flip in [false, true]:
			k.grid("fabric", Color(0.1, 0.25 + 0.02 * (i % 4), 0.09), [[root, root], [mid - side, mid + side], [tip, tip]], false, flip)


## Over the shutter: a sloping sheet on two arms, its front edge hanging. Tarpaulin with seams, or ribbed tin.
static func _awning(k: PartKit, kind: int) -> void:
	var tin := kind >= CLOTHS.size()
	var col: Color = Color(0.36, 0.38, 0.39) if tin else CLOTHS[kind]
	var x := 0.0
	var half := 1.5
	var y0 := 2.87
	var out := 1.05
	var y1 := 2.46
	var n := 24 if tin else 12
	for under in [false, true]:
		var rows := []
		for v in 4:
			var t := v / 3.0
			var row := []
			for i in n + 1:
				var fx := i / float(n)
				var rib := 0.018 * (1.0 if i % 2 == 0 else -1.0) if tin else -0.05 * sin(t * PI) * absf(sin(fx * PI * 3.0))
				row.append(Vector3(x + (fx - 0.5) * half * 2.0, lerpf(y0, y1, t) + rib - (0.006 if under else 0.0), 0.02 + t * out))
			rows.append(row)
		if not tin:                                                      # the valance
			var hem := []
			for i in n + 1:
				hem.append(rows[3][i] + Vector3(0, -0.13 - 0.04 * absf(sin(i * PI * 0.5)), 0.01))
			rows.append(hem)
		k.grid("metal" if tin else "fabric", col.darkened(0.35) if under else col, rows, false, under)
	for s: float in [-1.0, 1.0]:
		var ax := x + s * (half - 0.06)
		k.tube("metal", IRON.lightened(0.1), PackedVector3Array([Vector3(ax, 2.2, 0.02), Vector3(ax, y1 - 0.03, out - 0.02)]), 0.014, 4, false)
	k.tube("metal", IRON.lightened(0.1), PackedVector3Array([Vector3(x - half, y1 - 0.02, out), Vector3(x + half, y1 - 0.02, out)]), 0.016, 4, false)


## A tube light's batten on two arms, in front of the shutter's box.
const TUBE_Y := 2.72
const TUBE_Z := 0.46


static func _batten(k: PartKit) -> void:
	k.box("polymer", Color(0.75, 0.75, 0.73), Vector3(0, TUBE_Y + 0.035, TUBE_Z - 0.03), Vector3(1.24, 0.045, 0.06))
	for s: float in [-1.0, 1.0]:
		k.box("metal", IRON, Vector3(s * 0.45, TUBE_Y + 0.05, TUBE_Z * 0.5 - 0.02), Vector3(0.02, 0.02, TUBE_Z))


## The tube and its light: down the shutter's box, the shutter and the wall, and out over the pavement. Over an open
## door nothing hangs in the doorway: a sheet of light there would veil whoever stands inside.
static func _light(warm: bool, open: bool) -> Array:
	var key := "light|%s|%s" % [warm, open]
	if _designs.has(key):
		return _designs[key]
	var col := TUBE_WARM if warm else TUBE_COOL
	var acc := _empty()
	var y := TUBE_Y
	var z := TUBE_Z
	_quad(acc, col, [Vector3(-0.58, y + 0.012, z), Vector3(0.58, y + 0.012, z), Vector3(0.58, y - 0.018, z), Vector3(-0.58, y - 0.018, z)], [1.0, 1.0, 1.0, 1.0])
	_quad(acc, col, [Vector3(-0.58, y - 0.018, z), Vector3(0.58, y - 0.018, z), Vector3(0.58, y - 0.018, z - 0.05), Vector3(-0.58, y - 0.018, z - 0.05)], [1.0, 1.0, 1.0, 1.0])
	# rows of [height, distance out from the wall, brightness], then the pavement
	var down := [[2.68, 0.375, 0.34], [2.36, 0.375, 0.3], [2.34, 0.15, 0.24], [1.7, 0.15, 0.17], [0.95, 0.15, 0.09], [0.05, 0.15, 0.045]]
	var ground := [[0.05, 0.12, 0.07], [0.05, 0.9, 0.1], [0.05, 1.8, 0.055], [0.05, 2.9, 0.0]]
	for rows: Array in [down.slice(0, 2) if open else down, ground]:
		for i in rows.size() - 1:
			for c in 6:
				var a := c / 3.0 - 1.0
				var b := (c + 1) / 3.0 - 1.0
				var p: Array = rows[i]
				var q: Array = rows[i + 1]
				var ea := pow(1.0 - a * a, 2.0)
				var eb := pow(1.0 - b * b, 2.0)
				_quad(acc, col, [Vector3(a * 1.75, p[0], p[1]), Vector3(b * 1.75, p[0], p[1]), Vector3(b * 1.75, q[0], q[1]), Vector3(a * 1.75, q[0], q[1])],
					[p[2] * ea, p[2] * eb, q[2] * eb, q[2] * ea])
	_designs[key] = acc
	return acc


static func _quad(acc: Array, col: Color, p: Array, bright: Array) -> void:
	for i: int in [0, 1, 2, 0, 2, 3]:
		acc[0].append(p[i])
		acc[1].append(Vector3.BACK)
		acc[2].append(Color(col.r, col.g, col.b, bright[i]))
		acc[3].append(Vector2.ZERO)
		acc[4].append(Vector2.ZERO)


static func _meter_box(k: PartKit, x: float, h: float) -> void:
	k.box("metal", Color(0.3, 0.33, 0.33), Vector3(x + 0.12, 1.55, 0.07), Vector3(0.34, 0.46, 0.14))
	k.box("plaster", Color(0.05, 0.06, 0.06), Vector3(x + 0.12, 1.63, 0.142), Vector3(0.2, 0.12, 0.006))
	k.box("metal", Color(0.3, 0.33, 0.33).darkened(0.3), Vector3(x + 0.12, 1.79, 0.08), Vector3(0.4, 0.03, 0.2))
	k.tube("polymer", Color(0.12, 0.12, 0.13), PackedVector3Array([Vector3(x + 0.05, 1.78, 0.03), Vector3(x + 0.05, 2.6, 0.03), Vector3(x + 0.0, h - 0.4, 0.03)]), 0.013, 4, false)
	k.tube("polymer", Color(0.12, 0.12, 0.13), PackedVector3Array([Vector3(x + 0.16, 1.78, 0.03), Vector3(x + 0.18, 2.5, 0.05), Vector3(x + 0.07, 3.2, 0.03), Vector3(x + 0.03, h - 0.5, 0.05)]), 0.01, 4, false)


static func _roof(k: PartKit, c: Vector3, u: float, h: float, full: float, trim: Color, paint: Color) -> void:
	if pick(c, 13) < 0.55:                                               # the stair cabin, at the back
		var s := -1.0 if pick(c, 14) < 0.5 else 1.0
		var at := Vector3(s * (u * 0.5 - 1.5), h, -full + 1.8)
		k.box("plaster", paint.lerp(trim, 0.35), at + Vector3(0, 1.15, 0), Vector3(2.4, 2.3, 2.8))
		k.box("plaster", trim.darkened(0.1), at + Vector3(0, 2.37, 0), Vector3(2.8, 0.14, 3.2))
		k.box("plaster", Color(0.15, 0.24, 0.26), at + Vector3(0, 0.98, 1.41), Vector3(0.85, 1.95, 0.03))
	if pick(c, 15) < 0.5:                                                # a dish on the parapet, looking up
		var at := Vector3((pick(c, 16) - 0.5) * (u - 1.6), h + 0.85, -0.5)
		k.tube("metal", IRON.lightened(0.2), PackedVector3Array([at - Vector3(0, 0.85, 0), at + Vector3(0, 0.15, 0)]), 0.02, 5)
		var aim := Vector3(-0.5, 0.62, 0.6).normalized()
		k.lathe("metal", Color(0.62, 0.63, 0.64), at + Vector3(0, 0.2, 0), aim, PackedVector2Array([Vector2(0.0, -0.02), Vector2(0.2, 0.0), Vector2(0.36, 0.09), Vector2(0.35, 0.1), Vector2(0.2, 0.015), Vector2(0.0, 0.0)]), 12)
		k.tube("metal", IRON.lightened(0.2), PackedVector3Array([at + Vector3(0, 0.02, 0), at + Vector3(0, 0.2, 0) + aim * 0.36]), 0.009, 4)
	k.fine = true
	if pick(c, 17) < 0.45:                                               # a clothes line across the roof
		var z := -full * 0.4
		for s: float in [-1.0, 1.0]:
			k.tube("wood", Color(0.3, 0.22, 0.15), PackedVector3Array([Vector3(s * (u * 0.5 - 0.7), h, z), Vector3(s * (u * 0.5 - 0.7), h + 1.95, z)]), 0.03, 5)
		k.tube("polymer", Color(0.6, 0.6, 0.55), PackedVector3Array([Vector3(-u * 0.5 + 0.7, h + 1.9, z), Vector3(0, h + 1.76, z), Vector3(u * 0.5 - 0.7, h + 1.9, z)]), 0.006, 3, false)
		for i in 4:
			var r := pick(c, 40 + i)
			_cloth(k, WASHING[(i * 2 + int(r * 10.0)) % WASHING.size()], Vector3((i - 1.5) * (u - 2.2) * 0.25, h + 1.8, z), 0.45 + r * 0.4, 0.6 + r * 0.5)
	k.fine = false
