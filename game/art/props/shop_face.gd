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


## The side walls that show (C-07): WallWear.edge_key of every shop-house side wall that no other house stands against.
static func row_ends(buildings: Array) -> Dictionary:
	var count := {}
	for bd: Dictionary in buildings:
		if bd.get("shop", false) and bd.has("front"):
			for e: Vector3 in _sides(bd):
				var key := WallWear.edge_key(e)
				count[key] = int(count.get(key, 0)) + 1
	var out := {}
	for key: Vector2i in count:
		if count[key] == 1:
			out[key] = true
	return out


## The middles of a house's two side walls at the ground.
static func _sides(bd: Dictionary) -> Array[Vector3]:
	var ns := absf((bd.front as Vector3).x) > 0.5
	var half := (Vector3(0, 0, bd.d) if ns else Vector3(bd.w, 0, 0)) * 0.5
	return [(bd.c as Vector3) - half, (bd.c as Vector3) + half]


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
	var ends := row_ends(buildings)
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
		_place(solid[g], fine[g], glow[g], bd, doors.get(g, []), ends)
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


static func _place(solid: Array, fine: Array, glow: Array, bd: Dictionary, group_doors: Array, ends := {}) -> void:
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
	for e in _sides(bd):                                                 # an open side wall (C-07)
		if ends.has(WallWear.edge_key(e)):
			var out := (e - c).normalized()
			var side := Transform3D(Basis(Vector3.UP, atan2(out.x, out.z)), e + out * (HarbourMap.WALL * 0.5))
			var kind := int(pick(e, 21) * END_KINDS)
			var end := _design("end|%d|%d|%d" % [kind, floors, v], func(k: PartKit) -> void: _end_wall(k, kind, floors * 3.0, full, TRIMS[v % TRIMS.size()]))
			_stamp(solid, end[0], side)
			_stamp(fine, end[1], side)
	var inv := xf.affine_inverse()
	_clutter_by(fine, bd, xf, u, group_doors)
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
	_cables(k, u, v, h)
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
					[p[2] * ea, p[2] * eb, q[2] * eb, q[2] * ea], rows == down and not open)
	_designs[key] = acc
	return acc


## `slats`: this sheet lies on a shutter; the shader breaks the light up over its slats (UV = place on it, metres).
static func _quad(acc: Array, col: Color, p: Array, bright: Array, slats := false) -> void:
	for i: int in [0, 1, 2, 0, 2, 3]:
		acc[0].append(p[i])
		acc[1].append(Vector3.BACK)
		acc[2].append(Color(col.r, col.g, col.b, bright[i]))
		acc[3].append(Vector2(p[i].x, p[i].y) if slats else Vector2(9.0, 0.0))
		acc[4].append(Vector2.ZERO)


static func _meter_box(k: PartKit, x: float, h: float) -> void:
	k.box("metal", Color(0.3, 0.33, 0.33), Vector3(x + 0.12, 1.55, 0.07), Vector3(0.34, 0.46, 0.14))
	k.box("plaster", Color(0.05, 0.06, 0.06), Vector3(x + 0.12, 1.63, 0.142), Vector3(0.2, 0.12, 0.006))
	k.box("metal", Color(0.3, 0.33, 0.33).darkened(0.3), Vector3(x + 0.12, 1.79, 0.08), Vector3(0.4, 0.03, 0.2))
	k.tube("polymer", Color(0.12, 0.12, 0.13), PackedVector3Array([Vector3(x + 0.05, 1.78, 0.03), Vector3(x + 0.05, 2.6, 0.03), Vector3(x + 0.0, h - 0.4, 0.03)]), 0.013, 4, false)
	k.tube("polymer", Color(0.12, 0.12, 0.13), PackedVector3Array([Vector3(x + 0.16, 1.78, 0.03), Vector3(x + 0.18, 2.5, 0.05), Vector3(x + 0.07, 3.2, 0.03), Vector3(x + 0.03, h - 0.5, 0.05)]), 0.01, 4, false)


## The bundle of cables every old front carries (C-07): five or six sagging from clip to clip under the first string
## course, a junction box, a coil of spare hung on a nail, and one that drops to the meter.
static func _cables(k: PartKit, u: float, v: int, h: float) -> void:
	var y := minf(h - 0.35, 3.72)
	var clips := 4
	for c in 5:
		var pts := PackedVector3Array()
		for i in clips * 4 + 1:
			var t := i / float(clips * 4)
			var sag := absf(sin(t * PI * clips)) * (0.05 + 0.025 * ((c * 7 + v) % 4))
			pts.append(Vector3((t - 0.5) * u, y - c * 0.018 - sag, 0.085 + 0.012 * (c % 3)))
		k.tube("polymer", [Color(0.03, 0.03, 0.035), Color(0.1, 0.1, 0.11), Color(0.03, 0.03, 0.035), Color(0.24, 0.22, 0.19), Color(0.04, 0.05, 0.09)][c], pts, 0.007 + 0.002 * (c % 2), 4, false)
	for i in clips + 1:
		k.box("metal", IRON.lightened(0.15), Vector3((i / float(clips) - 0.5) * (u - 0.1), y - 0.035, 0.09), Vector3(0.025, 0.13, 0.05))
	var x := u * (0.18 if v % 2 == 0 else -0.12)
	k.box("polymer", Color(0.42, 0.42, 0.39), Vector3(x, y - 0.2, 0.05), Vector3(0.2, 0.16, 0.09))
	k.tube("polymer", Color(0.04, 0.04, 0.045), PackedVector3Array([Vector3(x - 0.05, y - 0.05, 0.09), Vector3(x - 0.05, y - 0.14, 0.07)]), 0.008, 4, false)
	for r in 3:
		k.torus("polymer", Color(0.05, 0.05, 0.055), Vector3(x + 0.42, y - 0.26 - r * 0.01, 0.085 + r * 0.014), Vector3.BACK, 0.12 + r * 0.008, 0.007, 18, 4)


# ---------------------------------------------------------------- a row's open end wall (C-07)

const END_KINDS := 3


## Origin on the ground at the middle of the wall, +z out of it, `full` metres wide: plinth, corner pilasters and string
## courses carried round from the front, soil and rain pipes with their bends, a meter board with its cables, a window
## that was walled up, an exhaust fan with its greasy streak. Nothing reaches more than 0.3 m out. The middle 4.4 m
## between 0.5 and 2.8 m stay clear: that is where the painted advert or the posters go.
static func _end_wall(k: PartKit, kind: int, h: float, full: float, trim: Color) -> void:
	var half := full * 0.5
	k.box("plaster", trim.darkened(0.4), Vector3(0, 0.17, 0.035), Vector3(full, 0.34, 0.07))
	k.box("plaster", trim.darkened(0.2), Vector3(0, 0.36, 0.045), Vector3(full, 0.05, 0.09))
	for s: float in [-1.0, 1.0]:
		k.box("plaster", trim, Vector3(s * (half - 0.14), h * 0.5, 0.03), Vector3(0.26, h, 0.06))
	var f := 1
	while f * 3.0 < h - 0.5:
		k.box("plaster", trim, Vector3(0, f * 3.0 - 0.06, 0.05), Vector3(full, 0.1, 0.1))
		k.box("plaster", trim.lightened(0.06), Vector3(0, f * 3.0 + 0.01, 0.07), Vector3(full, 0.05, 0.14))
		f += 1
	var px := (half - 0.62) * (1.0 if kind != 1 else -1.0)
	for p: Array in [[0.0, 0.055, Color(0.3, 0.29, 0.27)], [0.2, 0.038, Color(0.16, 0.2, 0.2)]]:
		var x: float = px - signf(px) * float(p[0])
		var r: float = p[1]
		k.tube("polymer", p[2], PackedVector3Array([Vector3(x, h - 0.2, 0.09), Vector3(x, 0.5, 0.09), Vector3(x, 0.3, 0.12), Vector3(x, 0.16, 0.2)]), r, 8)
		k.fine = true
		var y := 0.7
		while y < h - 0.4:                                               # sockets and holderbats
			k.cyl("polymer", (p[2] as Color).darkened(0.15), Vector3(x, y, 0.09), Vector3(x, y + 0.1, 0.09), r * 1.22, -1.0, 8)
			k.box("metal", IRON.lightened(0.1), Vector3(x, y + 0.05, 0.03), Vector3(r * 2.6, 0.03, 0.06))
			y += 1.35
		k.fine = false
	if h > 4.0:                                                          # a branch from the upstairs bathroom
		k.tube("polymer", Color(0.3, 0.29, 0.27), PackedVector3Array([Vector3(px, 3.15, 0.09), Vector3(px - signf(px) * 0.5, 3.4, 0.09), Vector3(px - signf(px) * 0.52, 3.4, 0.0)]), 0.045, 7)
	var mx := -signf(px) * (half - 0.8)
	k.box("wood", Color(0.2, 0.14, 0.09), Vector3(mx, 1.75, 0.02), Vector3(0.8, 0.75, 0.04))                     # the building's meter board
	k.fine = true
	for i in 4:
		var c := Vector3(mx - 0.19 + 0.38 * (i % 2), 1.92 - 0.36 * int(i / 2.0), 0.09)
		k.box("metal", [Color(0.32, 0.35, 0.34), Color(0.25, 0.27, 0.3)][i % 2], c, Vector3(0.24, 0.26, 0.11))
		k.box("plastic_gloss", Color(0.04, 0.05, 0.05), c + Vector3(0, 0.04, 0.057), Vector3(0.15, 0.08, 0.004))
		k.box("plastic_gloss", Color(0.7, 0.68, 0.6), c + Vector3(0, -0.07, 0.057), Vector3(0.1, 0.05, 0.004))
		var top := PackedVector3Array([c + Vector3(0.06, 0.12, 0.0), c + Vector3(0.07, 0.24, -0.02), Vector3(mx + 0.03 * i, 2.35, 0.05), Vector3(mx + 0.02 * i, 2.85, 0.05)])
		k.tube("polymer", Color(0.03, 0.03, 0.035), PartKit.smooth(top, 3), 0.008, 4, false)
	k.fine = false
	k.box("metal", Color(0.24, 0.26, 0.26), Vector3(mx, 2.24, 0.11), Vector3(1.0, 0.03, 0.24))                       # its little roof
	if kind == 2 and h > 4.0:                                                 # a window walled up long ago, lintel and sill left
		k.box("plaster", trim.darkened(0.3), Vector3(0.2, 3.62, 0.012), Vector3(1.0, 0.72, 0.024))
		k.box("plaster", trim, Vector3(0.2, 4.03, 0.05), Vector3(1.24, 0.09, 0.1))
		k.box("plaster", trim, Vector3(0.2, 3.22, 0.05), Vector3(1.2, 0.07, 0.1))
	elif kind == 0:                                                           # a kitchen's exhaust fan
		var at := Vector3(0.0, 2.62 if h < 4.0 else 3.62, 0.0)
		k.box("metal", Color(0.2, 0.21, 0.21), at + Vector3(0, 0, 0.04), Vector3(0.46, 0.46, 0.08))
		k.fine = true
		for i in 6:
			k.box("metal", Color(0.4, 0.41, 0.4), at + Vector3(0, -0.19 + i * 0.075, 0.1), Vector3(0.42, 0.012, 0.05), Basis(Vector3.RIGHT, 0.6))
		k.fine = false
		k.box("plaster", Color(0.05, 0.045, 0.04), at + Vector3(0.02, -0.48, 0.004), Vector3(0.3, 0.5, 0.006))


# ---------------------------------------------------------------- what stands by the shop doors (C-07)

const CLUTTERS := 6


## Puts one thing in the widest free stretch of the front between the doors, away from the end where motorbikes park.
static func _clutter_by(fine: Array, bd: Dictionary, xf: Transform3D, u: float, group_doors: Array) -> void:
	var c: Vector3 = bd.c
	if pick(c, 60) > 0.8:
		return
	var along: Vector3 = bd.get("along", xf.basis.x)
	var way := signf(xf.basis.x.dot(along))                              # ShopRows._bikes parks them at the far end along this
	var lo := -u * 0.5 + (0.3 if way > 0.0 else 1.6)
	var hi := u * 0.5 - (1.6 if way > 0.0 else 0.3)
	var cuts: Array[Vector2] = []
	var inv := xf.affine_inverse()
	for door: Array in group_doors:
		var p: Vector3 = inv * (door[0] as Vector3)
		if absf(p.x) < u * 0.5 and absf(p.z) < 0.6:
			cuts.append(Vector2(p.x - 1.25, p.x + 1.25))
	cuts.sort()
	var best := Vector2.ZERO
	var from := lo
	for q in cuts + [Vector2(hi, INF)]:
		if minf(q.x, hi) - from > best.y - best.x:
			best = Vector2(from, minf(q.x, hi))
		from = maxf(from, q.y)
	var room := best.y - best.x
	if room < 0.62:
		return
	var kind := int(pick(c, 61) * CLUTTERS)
	if kind == 0 and room < 1.85:
		kind = 1 + int(pick(c, 62) * (CLUTTERS - 1))
	var part := _design("clutter|%d" % kind, func(k: PartKit) -> void: _clutter(k, kind))
	var at := xf * Transform3D(Basis.from_scale(Vector3(-1.0 if pick(c, 63) < 0.5 and kind != 0 else 1.0, 1, 1)), Vector3((best.x + best.y) * 0.5, 0.013, 0.0))
	_stamp_turned(fine, part[1], at)


## As _stamp, for a mirrored copy: its triangles are turned round so they still face outwards.
static func _stamp_turned(acc: Array, part: Array, xf: Transform3D) -> void:
	if xf.basis.determinant() > 0.0 or part.is_empty():
		_stamp(acc, part, xf)
		return
	var turned := []
	for a in part:
		var b = a.duplicate()
		for i in range(0, b.size(), 3):
			b[i + 1] = a[i + 2]
			b[i + 2] = a[i + 1]
		turned.append(b)
	var n := acc[1].size() as int
	_stamp(acc, turned, xf)
	var normals: PackedVector3Array = acc[1]
	for i in range(n, normals.size()):                                   # _stamp's orthonormalized basis keeps the mirror
		normals[i] = (xf.basis * (turned[1][i - n] as Vector3)).normalized()
	acc[1] = normals


## Small things against the wall, never more than 0.3 m out from it and all close-up detail.
static func _clutter(k: PartKit, kind: int) -> void:
	k.fine = true
	match kind:
		0:                                                                # a black roadster, leaned in flat
			k.push(Transform3D(Basis.from_scale(Vector3(1, 1, 0.55)), Vector3(0, 0, 0.03)))
			GarageParts.bicycle(k)
			k.pop()
		1:                                                                # a stone step, two cutting glasses of chai, slippers left beside it
			k.blob("raw", Color(0.3, 0.29, 0.27), Vector3(0, 0.085, 0.14), Vector3(0.3, 0.085, 0.13), Basis.IDENTITY, 0.14, 14, 6)
			for x: float in [-0.13, 0.02]:
				_glass(k, Vector3(x, 0.17, 0.15), x < 0.0)
			_slippers(k, Vector3(0.44, 0.0, 0.15), Color(0.1, 0.2, 0.42), 0.15)
		2:                                                                # a galvanised bucket with a rag over it, a mop beside
			_bucket(k, Vector3(-0.12, 0, 0.155))
			k.cyl("wood", Color(0.45, 0.33, 0.2), Vector3(0.24, 0.06, 0.22), Vector3(0.3, 1.32, 0.03), 0.012, -1.0, 6)
			for i in 14:
				var a := i * 2.4
				var r := 0.03 + 0.045 * fposmod(i * 0.618, 1.0)
				k.tube("fabric", Color(0.42, 0.4, 0.35).darkened(0.05 * (i % 4)), PackedVector3Array([Vector3(0.24, 0.15, 0.21), Vector3(0.24 + cos(a) * r, 0.08, 0.2 + sin(a) * r * 0.8), Vector3(0.24 + cos(a) * r * 1.5, 0.008, 0.2 + sin(a) * r)]), 0.008, 4, false)
		3:                                                                # sacks, the top one folded over
			for i in 3:
				var at: Vector3 = [Vector3(-0.2, 0.21, 0.15), Vector3(0.22, 0.2, 0.15), Vector3(0.0, 0.5, 0.14)][i]
				var lie := i == 2
				k.blob("fabric", Color(0.42, 0.33, 0.2).darkened(0.08 * i), at, Vector3(0.26, 0.11, 0.13) if lie else Vector3(0.19, 0.22, 0.13), Basis(Vector3.BACK, 0.06 * (i - 1)), 0.55, 14, 9)
				k.box("fabric", Color(0.55, 0.52, 0.42), at + Vector3(0, 0.0, 0.127), Vector3(0.17, 0.1, 0.008))
				if not lie:
					k.blob("fabric", Color(0.4, 0.31, 0.19), at + Vector3(0, 0.23, 0), Vector3(0.12, 0.035, 0.06), Basis.IDENTITY, 0.7, 10, 5)
		4:                                                                # empty bottle crates and a broom
			for i in 3:
				var c := Color(0.42, 0.1, 0.06) if i != 1 else Color(0.08, 0.2, 0.36)
				var y := 0.14 + i * 0.27
				for z: float in [0.03, 0.275]:
					for s in 3:
						k.box("plastic_gloss", c, Vector3(-0.05, y - 0.1 + s * 0.095, z), Vector3(0.42, 0.055, 0.012))
				for x: float in [-0.26, 0.16]:
					k.box("plastic_gloss", c.darkened(0.1), Vector3(x, y, 0.152), Vector3(0.014, 0.25, 0.25))
				k.box("plastic_gloss", c.darkened(0.3), Vector3(-0.05, y - 0.12, 0.152), Vector3(0.41, 0.012, 0.24))
			for i in 16:
				var a := (i / 15.0 - 0.5) * 0.34
				k.cyl("wood", Color(0.5, 0.4, 0.2).darkened(0.03 * (i % 5)), Vector3(0.32 + a, 0.0, 0.17 + 0.02 * (i % 3)), Vector3(0.33 + a * 0.12, 0.62, 0.05), 0.0035, -1.0, 3, false)
			k.cyl("fabric", Color(0.5, 0.12, 0.08), Vector3(0.33, 0.55, 0.062), Vector3(0.335, 0.66, 0.045), 0.024, 0.02, 7)
		_:                                                                # a stool with a kettle and glasses, slippers under it
			k.lathe("plastic_gloss", Color(0.1, 0.24, 0.34), Vector3(-0.1, 0.42, 0.155), Vector3.UP, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.13, 0.0), Vector2(0.14, 0.012), Vector2(0.135, 0.025), Vector2(0.0, 0.02)]), 14)
			for i in 4:
				var a := PI * 0.25 + i * PI * 0.5
				k.cyl("plastic_gloss", Color(0.1, 0.24, 0.34).darkened(0.1), Vector3(-0.1 + cos(a) * 0.105, 0.42, 0.155 + sin(a) * 0.09), Vector3(-0.1 + cos(a) * 0.145, 0.0, 0.155 + sin(a) * 0.125), 0.014, 0.017, 6)
			k.lathe("metal_bright", Color(0.62, 0.62, 0.6), Vector3(-0.13, 0.445, 0.15), Vector3.UP, PackedVector2Array([Vector2(0.06, 0.0), Vector2(0.075, 0.03), Vector2(0.07, 0.08), Vector2(0.035, 0.115), Vector2(0.03, 0.125), Vector2(0.0, 0.135)]), 14)
			k.tube("metal_bright", Color(0.62, 0.62, 0.6), PackedVector3Array([Vector3(-0.19, 0.48, 0.15), Vector3(-0.23, 0.53, 0.15), Vector3(-0.245, 0.565, 0.15)]), 0.011, 6)
			k.tube("polymer", IRON, PartKit.smooth(PackedVector3Array([Vector3(-0.195, 0.53, 0.15), Vector3(-0.17, 0.62, 0.15), Vector3(-0.09, 0.62, 0.15), Vector3(-0.065, 0.53, 0.15)]), 4), 0.006, 5)
			_glass(k, Vector3(-0.01, 0.445, 0.17), true)
			_slippers(k, Vector3(0.26, 0.0, 0.15), Color(0.32, 0.14, 0.06), -0.2)
	k.fine = false


## A cutting-chai glass, ribbed, half full or nearly empty.
static func _glass(k: PartKit, at: Vector3, full: bool) -> void:
	var tea := Color(0.34, 0.16, 0.05)
	k.lathe("plastic_gloss", tea if full else Color(0.3, 0.32, 0.31), at, Vector3.UP, PackedVector2Array([Vector2(0.0, 0.004), Vector2(0.021, 0.004), Vector2(0.026, 0.05)]), 9, 0.0, false)
	k.lathe("plastic_gloss", Color(0.48, 0.5, 0.48), at, Vector3.UP, PackedVector2Array([Vector2(0.026, 0.05), Vector2(0.03, 0.078), Vector2(0.027, 0.078), Vector2(0.024, 0.052)]), 9, 0.0, false)


static func _slippers(k: PartKit, at: Vector3, col: Color, turn: float) -> void:
	for s: float in [-1.0, 1.0]:
		var b := Basis(Vector3.UP, turn + s * 0.12)
		var c := at + b * Vector3(s * 0.058, 0.011, 0)
		k.blob("rubber", Color(0.2, 0.18, 0.15), c, Vector3(0.042, 0.011, 0.125), b, 0.6, 12, 5)
		for e: float in [-1.0, 1.0]:
			k.tube("rubber", col, PartKit.smooth(PackedVector3Array([c + b * Vector3(0, 0.01, 0.075), c + b * Vector3(e * 0.022, 0.04, 0.035), c + b * Vector3(e * 0.038, 0.012, -0.015)]), 3), 0.006, 5)


static func _bucket(k: PartKit, at: Vector3) -> void:
	k.lathe("metal", Color(0.46, 0.48, 0.48), at, Vector3.UP, PackedVector2Array([Vector2(0.0, 0.006), Vector2(0.092, 0.006), Vector2(0.095, 0.0), Vector2(0.1, 0.02), Vector2(0.132, 0.27), Vector2(0.138, 0.275), Vector2(0.132, 0.282), Vector2(0.126, 0.27), Vector2(0.112, 0.15), Vector2(0.0, 0.15)]), 18, 0.0, false)
	k.lathe("plastic_gloss", Color(0.1, 0.1, 0.09), at + Vector3(0, 0.2, 0), Vector3.UP, PackedVector2Array([Vector2(0.118, 0.0), Vector2(0.0, 0.0)]), 18, 0.0, false)
	k.tube("metal", IRON.lightened(0.2), PartKit.smooth(PackedVector3Array([at + Vector3(-0.134, 0.26, 0), at + Vector3(-0.1, 0.2, 0.11), at + Vector3(0.0, 0.175, 0.138), at + Vector3(0.1, 0.2, 0.11), at + Vector3(0.134, 0.26, 0)]), 4), 0.004, 5)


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
