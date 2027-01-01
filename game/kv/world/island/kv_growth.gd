class_name KvGrowth
extends Node3D
## What grows and lies on the big island (chapter 70): palms, bushes, grass, boulders. Places come from grows.json, made by
## tools/kv/island/ground.py, so phone and server have the same. One draw for each kind and distance; the shapes are made here.
##   KvGrowth.bodies()          # boulders and trunks one can't walk through: on the server too

const FILE := "res://game/kv/world/island/grows.json"
enum { BOULDER, KNEE, STONES, PALM, BUSH, CRAG }
const PALM_NEAR := [14.0, 24.0, 36.0]     ## m for each picture setting
const PALM_MIDDLE := [40.0, 60.0, 95.0]
const FARTHER := 150.0                   ## m: from here on palms and rocks a few pixels high, one shape for each
const PALM_SHADE := 48.0                 ## m: as far as the moon draws shadows. The simple shape throws them
const BUSH_NEAR := [12.0, 20.0, 30.0]
const BUSH_FAR := [55.0, 85.0, 120.0]
const ROCK_NEAR := [20.0, 34.0, 50.0]
const STONES_FAR := [30.0, 50.0, 75.0]
const GRASS := [[30, 0.42], [46, 0.42], [72, 0.40]]      ## [tufts across, m between them]
const PAVED: Array[Rect2] = [Rect2(-4.2, -17.6, 133.2, 35.2), Rect2(-18.0, 17.6, 125.0, 211.4)]      ## the lane and the port: block0 and block1 in the shader
const AHEAD := 4.5                       ## m that the square of grass lies before the eye
const CELL := 40.0                       ## m: things in one cell are left out together when they lie behind one
const ROCKS := ["rock 0 0", "rock 0 1", "rock 1 0", "rock 1 1", "rock 2 0", "rock 2 1"]
const SHAPES := 3                         ## different boulders

## Between houses one sees few of the plots of plants (K-64): seen.bin tells for each spot of SPOT metres in the lane and the port,
## at two heights over its ground, which ones. Made by tools/kv/island/seen.py. Higher up and elsewhere all count as seen.
const SEEN := "res://game/kv/world/island/seen.bin"
const SEEN_IN := Rect2(-27, -45, 198, 285)
const SPOT := 3.0                        ## m
const BANDS := [0.2, 3.8, 7.6]           ## m over the ground

static var _table := {}                  ## {plots: {Vector2i: number}, rows: [PackedByteArray], of: PackedInt32Array}
static var _all: Array = []
static var _made := {}

var leaves := ShaderMaterial.new()
var grass := ShaderMaterial.new()
var stone := ShaderMaterial.new()
var _seen := Vector3.INF
var _grass_at := Vector2.INF
var _put := {}                           ## what was given to the engine last: name → numbers
var _spot := -1                          ## where in the table one stands, -1: nowhere
var ground := Callable()                 ## (x, z) → m, KvLanePlan.level: without it everything counts as seen
var _many := {}                          ## name → MultiMeshInstance3D
var _cells := []                         ## [middle, its things as [kind, x, z, near shape, 12 numbers], what of it is drawn far away: {id: numbers}, reach]
var _looked := Vector2.ZERO
var stands := 0.0                        ## 0…1: time stands still
var _tuft: MultiMeshInstance3D
var _t := 0.0


static func all() -> Array:
	if _all.is_empty():
		_all = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	return _all


static func placed(q: Array) -> Transform3D:
	var s: float = q[5]
	if q[0] == CRAG:                           # the hill's bones: they stand upright and deep in it
		return Transform3D(Basis(Vector3.UP, q[4]) * Basis.from_scale(Vector3(s, s * 1.15, s)), Vector3(q[1], q[2] - 0.05 * s, q[3]))
	if q[0] <= STONES:                         # stones lie askew and sunk in
		return Transform3D(Basis(Vector3.UP, q[4]) * Basis(Vector3.RIGHT, sin(q[4] * 7.0) * 0.18) * Basis.from_scale(Vector3(s, s * (0.75 + 0.35 * absf(sin(q[4] * 5.0))), s)), Vector3(q[1], q[2] - 0.12 * s, q[3]))
	return Transform3D(Basis(Vector3.UP, q[4]).scaled(Vector3.ONE * s), Vector3(q[1], q[2] - 0.05, q[3]))


func _init() -> void:
	name = "Growth"
	var ground := KvGroundPlan.the()
	leaves.shader = load("res://game/kv/world/island/kv_leaves.gdshader")
	grass.shader = KvShaders.with(leaves.shader, "#define KV_GRASS")
	stone.shader = load("res://game/kv/world/island/kv_boulder.gdshader")
	for m: ShaderMaterial in [leaves, grass, stone]:
		m.set_shader_parameter("noise", KvGroundLook.noise())
		KvFog.join(m)
	stone.set_shader_parameter("colours", load("res://game/kv/world/scans/ground_colour.webp"))
	stone.set_shader_parameter("forms", load("res://game/kv/world/scans/ground_form.webp"))
	var n := KvGroundPlan.N
	grass.set_shader_parameter("heights", ImageTexture.create_from_image(Image.create_from_data(n, n, false, Image.FORMAT_RF, ground.high.to_byte_array())))
	grass.set_shader_parameter("first", ImageTexture.create_from_image(Image.create_from_data(n, n, false, Image.FORMAT_RGBA8, ground.first)))
	_sort()
	_group("rock far", _shape("rock 0", 2), stone, 420, false)
	for k in 4:
		_group("palm %d" % k, _shape("palm", k), leaves, 300, false)
	_group("palm shade", _shape("palm", 2), leaves, 300, true)
	(_many["palm shade"] as MultiMeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	for k in 2:
		_group("bush %d" % k, _shape("bush", k), leaves, 900, false)
		for i in SHAPES:
			_group("rock %d %d" % [i, k], _shape("rock %d" % i, k), stone, 420, k == 0)
	_tufts()
	Graphics.tier_changed.connect(_again)
	see(Vector3.ZERO)


func _again(_tier: int) -> void:
	_seen = Vector3.INF
	_grass_at = Vector2.INF
	_tufts()


func _group(id: String, mesh: Mesh, skin: Material, most: int, shadow: bool) -> void:
	var m := MultiMeshInstance3D.new()
	m.name = id
	m.multimesh = MultiMesh.new()
	m.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	m.multimesh.mesh = mesh
	m.multimesh.instance_count = most
	m.multimesh.visible_instance_count = 0
	m.material_override = skin
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.layers = KvLane.OUTSIDE
	m.custom_aabb = AABB(Vector3(KvGroundPlan.X0, -2, KvGroundPlan.Z0), Vector3(KvGroundPlan.SIZE, 60, KvGroundPlan.SIZE))
	m.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(m)
	_many[id] = m


func _tufts() -> void:
	var g: Array = GRASS[clampi(Graphics.tier, 0, 2)]
	if _tuft == null:
		_tuft = MultiMeshInstance3D.new()
		_tuft.name = "grass"
		_tuft.material_override = grass
		_tuft.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_tuft.layers = KvLane.OUTSIDE
		_tuft.custom_aabb = AABB(Vector3(KvGroundPlan.X0, -2, KvGroundPlan.Z0), Vector3(KvGroundPlan.SIZE, 60, KvGroundPlan.SIZE))
		add_child(_tuft)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _shape("grass", 0)
	mm.instance_count = g[0] * g[0]
	_tuft.multimesh = mm
	grass.set_shader_parameter("across", g[0])
	grass.set_shader_parameter("cell", g[1])


func weather(wet: float, wind := 0.35) -> void:
	for m: ShaderMaterial in [leaves, grass, stone]:
		m.set_shader_parameter("wet", wet)
	for m: ShaderMaterial in [leaves, grass]:
		m.set_shader_parameter("wind", wind)


## How far leaves swing in a wind of so many m/s: 0.35 in a fresh one, 1 in a storm.
static func sways(wind: float) -> float:
	return clampf(0.08 + wind * 0.045, 0.08, 1.0)


func _process(dt: float) -> void:
	_t = fmod(_t + dt * (1.0 - stands), 3600.0)
	leaves.set_shader_parameter("now", _t)
	grass.set_shader_parameter("now", _t)


## Things of the same neighbourhood together, with their numbers ready as the engine wants them.
func _sort() -> void:
	var by := {}
	var list := all()
	for i in list.size():
		var q: Array = list[i]
		var k := Vector2i(floori(q[1] / CELL), floori(q[3] / CELL))
		if not by.has(k):
			by[k] = [(Vector2(k) + Vector2(0.5, 0.5)) * CELL, [], {}, table().plots.get(k, 0)]
		var w := placed(q)
		var n := PackedFloat32Array([w.basis.x.x, w.basis.y.x, w.basis.z.x, w.origin.x, w.basis.x.y, w.basis.y.y, w.basis.z.y, w.origin.y, w.basis.x.z, w.basis.y.z, w.basis.z.z, w.origin.z])
		by[k][1].append([int(q[0]), Vector2(q[1], q[3]), i % SHAPES, n])
		if int(q[0]) in [PALM, BOULDER, CRAG]:           # the others can't be seen from afar
			var id := "palm 2" if q[0] == PALM else "rock %d 1" % (i % SHAPES)
			if not by[k][2].has(id):
				by[k][2][id] = PackedFloat32Array()
			var all_: PackedFloat32Array = by[k][2][id]
			all_.append_array(n)
			by[k][2][id] = all_
	_cells = by.values()


## Each picture. `way`: where one looks (x, z), ZERO: all round. Things change between their near and far shapes when one has walked
## a few steps, and what lies behind one isn't drawn.
func see(eye: Vector3, way := Vector2.ZERO) -> void:
	way = way.normalized()
	var mid := Vector2(eye.x, eye.z) + way * AHEAD
	grass.set_shader_parameter("middle", mid)
	if mid.distance_squared_to(_grass_at) > 0.25:
		_grass_at = mid
		_tuft.visible = KvGroundPlan.the().off_shore(eye.x, eye.z) < 20.0 and grassy(mid, float(grass.get_shader_parameter("across")) * float(grass.get_shader_parameter("cell")) * 0.5 + 1.0)
	var spot := _spot_of(eye)
	if spot == _spot and eye.distance_squared_to(_seen) < 9.0 and (way == _looked or way.dot(_looked) > 0.97):          # 14 degrees
		return
	_seen = eye
	_spot = spot
	_looked = way
	var row := PackedByteArray() if spot < 0 else _table.rows[_table.of[spot]] as PackedByteArray
	var t := clampi(Graphics.tier, 0, 2)
	var at := Vector2(eye.x, eye.z)
	var put := {}
	for id: String in _many:
		put[id] = PackedFloat32Array()
	var close: float = PALM_MIDDLE[t] + CELL * 0.75
	for c: Array in _cells:
		var to: Vector2 = c[0] - at
		var d := to.length()
		if way != Vector2.ZERO and d > CELL * 1.6 and to.dot(way) < d * -0.17 - CELL * 0.75:       # 100 degrees to each side: the widest lens sees 62, one may have turned 14, and turn 20 more until the next picture
			continue
		if not row.is_empty() and not (row[c[3] >> 3] & 1 << (c[3] & 7)):      # behind houses
			if d <= close:
				for q: Array in c[1]:
					if q[0] == PALM and at.distance_to(q[1]) < PALM_SHADE * 0.5:
						_add(put, "palm shade", q[3])           # its shadow may fall where one sees it
			continue
		if d > close:
			for id: String in c[2]:
				_add(put, id if d < FARTHER else "palm 3" if id == "palm 2" else "rock far", c[2][id])
			continue
		for q: Array in c[1]:
			var away := at.distance_to(q[1])
			match int(q[0]):
				PALM:
					if away < PALM_SHADE:
						_add(put, "palm shade", q[3])
					_add(put, "palm 0" if away < PALM_NEAR[t] else "palm 1" if away < PALM_MIDDLE[t] else "palm 2", q[3])
				BUSH:
					if away < BUSH_FAR[t]:
						_add(put, "bush 0" if away < BUSH_NEAR[t] else "bush 1", q[3])
				_:
					if q[0] in [KNEE, STONES] and away > STONES_FAR[t] * (1.6 if q[0] == KNEE else 1.0):
						continue
					_add(put, ROCKS[q[2] * 2 + (0 if away < ROCK_NEAR[t] * (0.4 if q[0] == STONES else 1.0) else 1)], q[3])
	_put = put
	for id: String in _many:
		var mm: MultiMesh = _many[id].multimesh
		var b: PackedFloat32Array = put[id]
		var many := mini(b.size() / 12, mm.instance_count)
		_many[id].visible = many > 0
		if many > 0:
			b.resize(mm.instance_count * 12)
			mm.buffer = b
			mm.visible_instance_count = many


## Does any grass stand within `r` of `p`? The same rule as in kv_leaves.gdshader, where tufts on paving shrink to nothing.
static func grassy(p: Vector2, r: float) -> bool:
	var g := KvGroundPlan.the()
	var step := KvGroundPlan.STEP
	for j in range(floori((p.y - r - KvGroundPlan.Z0) / step), ceili((p.y + r - KvGroundPlan.Z0) / step) + 1):
		for i in range(floori((p.x - r - KvGroundPlan.X0) / step), ceili((p.x + r - KvGroundPlan.X0) / step) + 1):
			if i < 0 or j < 0 or i >= KvGroundPlan.N or j >= KvGroundPlan.N:
				continue
			var at := Vector2(KvGroundPlan.X0 + i * step, KvGroundPlan.Z0 + j * step)
			if at.distance_to(p) > r + step or PAVED.any(func(b: Rect2) -> bool: return b.grow(-step).has_point(at)):
				continue
			var k := (j * KvGroundPlan.N + i) * 4
			if g.first[k] + g.first[k + 1] * 0.8 > 5.0 and g.high[k / 4] > KvFar.SEA - 0.5:      # none under water
				return true
	return false


## The number of the spot at `eye` in the table, -1 where all is seen.
func _spot_of(eye: Vector3) -> int:
	var p := Vector2(eye.x, eye.z)
	if not ground.is_valid() or not SEEN_IN.has_point(p) or _table.rows.is_empty():
		return -1
	var up: float = eye.y - float(ground.call(eye.x, eye.z))
	if up < BANDS[0] or up >= BANDS[2]:
		return -1
	var wide := int(SEEN_IN.size.x / SPOT)
	return (floori((p.y - SEEN_IN.position.y) / SPOT) * wide + floori((p.x - SEEN_IN.position.x) / SPOT)) * 2 + int(up >= BANDS[1])


static func table() -> Dictionary:
	if _table.is_empty():
		_table = {"plots": {}, "rows": [], "of": PackedInt32Array()}
		var f := FileAccess.open(SEEN, FileAccess.READ)
		if f == null:
			return _table
		var b := f.get_buffer(f.get_length())
		b = b.slice(4).decompress(b.decode_u32(0), FileAccess.COMPRESSION_GZIP)
		var many := b.decode_u16(0)
		for i in many:
			_table.plots[Vector2i(b.decode_s16(2 + i * 4), b.decode_s16(4 + i * 4))] = i
		var at := 2 + many * 4
		var rows := b.decode_u16(at)
		var long := (many + 7) >> 3
		for i in rows:
			_table.rows.append(b.slice(at + 2 + i * long, at + 2 + (i + 1) * long))
		at += 2 + rows * long
		for i in (b.size() - at) / 2:
			_table.of.append(b.decode_u16(at + i * 2))
	return _table


## How much room one of them takes, before placed().
static func box_of(q: Array) -> AABB:
	return _shape("palm" if q[0] == PALM else "bush" if q[0] == BUSH else "rock 0", 0).get_aabb()


static func _add(put: Dictionary, id: String, n: PackedFloat32Array) -> void:
	var b: PackedFloat32Array = put[id]
	put[id] = null                              # or the engine copies it each time
	b.append_array(n)
	put[id] = b


# --- bodies -------------------------------------------------------------------------------------------------------------

static func bodies() -> StaticBody3D:
	var b := StaticBody3D.new()
	b.name = "growth"
	b.collision_layer = 1 | 1 << (KvWalker.FEET_LAYER - 1)
	b.set_meta("wide", true)
	var list := all()
	for i in list.size():
		var q: Array = list[i]
		if q[0] == STONES or q[0] == BUSH:
			continue
		var c := CollisionShape3D.new()
		if q[0] == PALM:
			var s := CylinderShape3D.new()
			s.radius = 0.17 * q[5]
			s.height = 4.0
			c.shape = s
			c.position = Vector3(q[1], q[2] + 1.8, q[3])
		else:
			var w := placed(q)
			var hull := ConvexPolygonShape3D.new()
			var pts := PackedVector3Array()
			for v in _hull(i % SHAPES):
				pts.append(w.basis * v)
			hull.points = pts
			c.shape = hull
			c.position = w.origin
		b.add_child(c)
	return b


static func _hull(i: int) -> PackedVector3Array:
	var id := "hull %d" % i
	if not _made.has(id):
		_made[id] = _rock(i, 1)[0]
	return _made[id]


# --- shapes -------------------------------------------------------------------------------------------------------------

static func _shape(id: String, far: int) -> Mesh:
	var key := "%s/%d" % [id, far]
	if not _made.has(key):
		var a := []
		if id == "palm":
			a = _palm(far)
		elif id == "bush":
			a = _bush(far)
		elif id == "grass":
			a = _grass()
		else:
			a = _rock_mesh(int(id.get_slice(" ", 1)), 2 - far)
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		_made[key] = mesh
	return _made[key]


## [points, triangles] of a stone about 1 m in half its width: a ball, cut by planes as frost cuts rock, then roughened.
static func _rock(which: int, fine: int) -> Array:
	var v := PackedVector3Array()
	var idx := PackedInt32Array()
	var g := (1.0 + sqrt(5.0)) / 2.0
	for p: Vector3 in [Vector3(-1, g, 0), Vector3(1, g, 0), Vector3(-1, -g, 0), Vector3(1, -g, 0), Vector3(0, -1, g), Vector3(0, 1, g), Vector3(0, -1, -g), Vector3(0, 1, -g), Vector3(g, 0, -1), Vector3(g, 0, 1), Vector3(-g, 0, -1), Vector3(-g, 0, 1)]:
		v.append(p.normalized())
	idx.append_array([0, 11, 5, 0, 5, 1, 0, 1, 7, 0, 7, 10, 0, 10, 11, 1, 5, 9, 5, 11, 4, 11, 10, 2, 10, 7, 6, 7, 1, 8, 3, 9, 4, 3, 4, 2, 3, 2, 6, 3, 6, 8, 3, 8, 9, 4, 9, 5, 2, 4, 11, 6, 2, 10, 8, 6, 7, 9, 8, 1])
	for s in fine:
		var mid := {}
		var next := PackedInt32Array()
		var half := func(a: int, b: int) -> int:
			var k := Vector2i(mini(a, b), maxi(a, b))
			if not mid.has(k):
				mid[k] = v.size()
				v.append(((v[a] + v[b]) * 0.5).normalized())
			return mid[k]
		for i in range(0, idx.size(), 3):
			var a: int = half.call(idx[i], idx[i + 1])
			var b: int = half.call(idx[i + 1], idx[i + 2])
			var c: int = half.call(idx[i + 2], idx[i])
			next.append_array([idx[i], a, c, idx[i + 1], b, a, idx[i + 2], c, b, a, b, c])
		idx = next
	var rng := RandomNumberGenerator.new()
	rng.seed = 700 + which
	var cuts := []
	for i in 13:
		cuts.append([Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.25, 0.9), rng.randf_range(-1, 1)).normalized(), rng.randf_range(0.52, 0.84)])
	var rough := FastNoiseLite.new()
	rough.seed = which
	rough.frequency = 1.3
	for i in v.size():
		var p := v[i] * 1.12
		for c: Array in cuts:
			var over: float = p.dot(c[0]) - c[1]
			if over > 0.0:
				p -= (c[0] as Vector3) * over * 0.97
		p *= 1.0 + 0.13 * rough.get_noise_3dv(p * 1.4)
		p.y = maxf(p.y, -0.35)
		v[i] = Vector3(p.x * [1.15, 0.95, 1.3][which], p.y * [0.95, 1.25, 0.8][which] + 0.12, p.z)
	return [v, idx]


static func _rock_mesh(which: int, fine: int) -> Array:
	var r := _rock(which, fine)
	var v: PackedVector3Array = r[0]
	var idx: PackedInt32Array = r[1]
	var n := PackedVector3Array()
	n.resize(v.size())
	var turned := PackedInt32Array()
	for i in range(0, idx.size(), 3):
		var f := (v[idx[i + 1]] - v[idx[i]]).cross(v[idx[i + 2]] - v[idx[i]])          # points out: the list runs the other way round than the engine wants
		for k in 3:
			n[idx[i + k]] += f
		turned.append_array([idx[i], idx[i + 2], idx[i + 1]])
	for i in n.size():
		n[i] = n[i].normalized()
	return _arrays(v, n, PackedColorArray(), turned)


static func _arrays(v: PackedVector3Array, n: PackedVector3Array, c: PackedColorArray, idx: PackedInt32Array) -> Array:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	if not c.is_empty():
		a[Mesh.ARRAY_COLOR] = c
	a[Mesh.ARRAY_INDEX] = idx
	return a


## A toddy palm of about 8 m. far: 0 near, 1 middle, 2 far away.
static func _palm(far: int) -> Array:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var idx := PackedInt32Array()
	var rng := RandomNumberGenerator.new()
	rng.seed = 71
	var rings: int = [14, 6, 3, 1][far]
	var sides: int = [8, 5, 3, 3][far]
	var stem := func(t: float) -> Vector3: return Vector3(0.95 * t * t, 7.6 * t, 0.35 * t * t * t)
	for i in rings + 1:
		var t := float(i) / rings
		var at: Vector3 = stem.call(t)
		var r := lerpf(0.21, 0.125, smoothstep(0.0, 0.7, t)) + 0.10 * exp(-t * 26.0) + (0.014 if far == 0 and i % 2 == 0 else 0.0) + 0.05 * smoothstep(0.93, 1.0, t)
		for k in sides:
			var a := TAU * k / sides
			var o := Vector3(cos(a), 0, sin(a))
			v.append(at + o * r)
			n.append(o)
			c.append(Color(0.15, 0.125, 0.10, 0.0) * (0.75 if i % 2 == 0 else 1.1) if far == 0 else Color(0.14, 0.12, 0.10, 0.0))
			c[-1].a = 0.10 * t * t
			if i > 0:
				var p := (i - 1) * sides
				var k2 := (k + 1) % sides
				idx.append_array([p + k, i * sides + k, p + k2, p + k2, i * sides + k, i * sides + k2])
	var top: Vector3 = stem.call(1.0)
	var fronds: int = [21, 14, 9, 9][far]
	for f in fronds:
		var dead := far < 2 and f >= fronds - 4
		var a := f * 2.39996 + rng.randf_range(-0.15, 0.15)
		var lift := lerpf(1.15, -0.35, float(f) / fronds) if not dead else -1.05
		var long := rng.randf_range(2.7, 3.5) * (0.7 if dead else 1.0)
		var out := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-sin(a), 0, cos(a))
		var rib := func(t: float) -> Vector3: return top + out * long * (t * cos(lift) * (1.0 - 0.22 * t)) + Vector3.UP * (long * t * sin(lift) - 1.75 * t * t * (0.35 if dead else 1.0))
		var green := Color(0.085, 0.115, 0.032).lerp(Color(0.055, 0.085, 0.028), rng.randf()) if not dead else Color(0.16, 0.105, 0.05)
		if far == 3:                                        # one strip, bent once
			var b := v.size()
			for i in 3:
				var p: Vector3 = rib.call(i / 2.0)
				var w: float = [0.25, 0.62, 0.18][i]
				v.append_array([p - side * w - Vector3.UP * w * 0.3, p + side * w - Vector3.UP * w * 0.3])
				for q in 2:
					n.append(Vector3.UP)
					c.append(Color(green, 0.175 * i + 0.1))
			idx.append_array([b, b + 1, b + 2, b + 2, b + 1, b + 3, b + 2, b + 3, b + 4, b + 4, b + 3, b + 5])
			continue
		if far == 2:                                        # two leaning strips
			for s: float in [-1.0, 1.0]:
				var b := v.size()
				for i in 4:
					var t := i / 3.0
					var p: Vector3 = rib.call(t)
					var w := 0.62 * sin(PI * minf(t * 0.85 + 0.12, 1.0))
					v.append_array([p, p + side * s * w - Vector3.UP * w * 0.55])
					for q in 2:
						n.append((Vector3.UP + side * s * 0.6).normalized())
						c.append(Color(green, 0.35 * t + 0.1))
					if i > 0:
						idx.append_array([b + i * 2 - 2, b + i * 2 - 1, b + i * 2, b + i * 2, b + i * 2 - 1, b + i * 2 + 1])
			continue
		var many: int = [19, 6][far]
		var wide: float = [0.062, 0.19][far]
		for i in many:
			var t := (i + 0.6) / many
			var p: Vector3 = rib.call(t)
			var on: Vector3 = (rib.call(minf(t + 0.03, 1.0)) - rib.call(t - 0.03)).normalized()
			var l := 0.86 * sin(PI * minf(t * 0.80 + 0.17, 1.0)) * rng.randf_range(0.85, 1.12)
			for s: float in [-1.0, 1.0]:
				var tip := p + (side * s * 0.80 + on * 0.55).normalized() * l * 0.85 - Vector3.UP * l * rng.randf_range(0.30, 0.62)
				var nn := (Vector3.UP * 0.9 + side * s * 0.5 + out * 0.25).normalized()
				var b := v.size()
				var mid_ := p.lerp(tip, 0.5) + Vector3.UP * l * 0.09
				v.append_array([p - on * wide * 0.5, p + on * wide * 0.5, mid_ + on * wide * 0.55, mid_ - on * wide * 0.55, tip])
				for q in 5:
					n.append(nn)
					c.append(Color(green * (0.8 + 0.12 * q), 0.12 + 0.35 * t + 0.10 * q))
				idx.append_array([b, b + 1, b + 2, b, b + 2, b + 3, b + 3, b + 2, b + 4])
		# the rib itself
		for i in 6:
			var b := v.size()
			var p: Vector3 = rib.call(i / 6.0)
			var q_: Vector3 = rib.call((i + 1) / 6.0)
			var r := side * 0.028 * (1.0 - i / 7.0)
			v.append_array([p - r, p + r, q_ + r, q_ - r])
			for q in 4:
				n.append(Vector3.UP)
				c.append(Color(0.20, 0.17, 0.06, 0.12 + 0.35 * (i + (0.0 if q < 2 else 1.0)) / 6.0))
			idx.append_array([b, b + 1, b + 2, b, b + 2, b + 3])
	return _arrays(v, n, c, idx)


## A shrub, waist to chest high: stems with leaves, dense enough to lie behind.
static func _bush(far: int) -> Array:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var idx := PackedInt32Array()
	var rng := RandomNumberGenerator.new()
	rng.seed = 72
	var many: int = [230, 72][far]
	var big: float = [0.82, 1.4][far]
	for i in many:
		var a := rng.randf() * TAU
		var up := rng.randf()
		var o := Vector3(cos(a) * sqrt(1.0 - up * up * 0.9), up * 1.05, sin(a) * sqrt(1.0 - up * up * 0.9))
		var lump := 0.75 + 0.25 * sin(a * 3.0 + 1.0) + 0.12 * sin(a * 7.0)
		var p := Vector3(o.x * 0.78 * lump, 0.06 + o.y * 0.95 * (0.8 + 0.2 * lump), o.z * 0.78 * lump) * rng.randf_range(0.62, 1.0)
		var out := (o + Vector3(rng.randf_range(-0.6, 0.6), rng.randf_range(0.0, 0.7), rng.randf_range(-0.6, 0.6))).normalized()
		var side := out.cross(Vector3.UP).normalized().rotated(out, rng.randf_range(-0.8, 0.8))
		var l := rng.randf_range(0.17, 0.30) * big
		var w := l * 0.34
		var b := v.size()
		var deep := 0.45 + 0.55 * clampf(p.length() / 0.9, 0.0, 1.0)              # dark inside
		var green := Color(0.075, 0.105, 0.030).lerp(Color(0.115, 0.115, 0.040), rng.randf()) * deep
		v.append_array([p, p + out * l * 0.5 + side * w, p + out * l - Vector3.UP * l * 0.2, p + out * l * 0.5 - side * w])
		for q in 4:
			n.append((o * 0.7 + Vector3.UP * 0.5).normalized())
			c.append(Color(green * [0.7, 1.0, 1.15, 1.0][q], 0.10 + 0.14 * p.y + (0.04 if q == 2 else 0.0)))
		idx.append_array([b, b + 1, b + 2, b, b + 2, b + 3])
	return _arrays(v, n, c, idx)


## One tuft: eight thin blades.
static func _grass() -> Array:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var idx := PackedInt32Array()
	var rng := RandomNumberGenerator.new()
	rng.seed = 73
	for i in 8:
		var a := i * 2.39996
		var out := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-sin(a), 0, cos(a)) * 0.0065
		var foot := Vector3(rng.randf_range(-0.2, 0.2), 0, rng.randf_range(-0.2, 0.2))
		var tall := rng.randf_range(0.10, 0.34)
		var tip := foot + out * tall * rng.randf_range(0.35, 1.0) + Vector3.UP * tall
		var mid := foot.lerp(tip, 0.55) + Vector3.UP * tall * 0.16
		var green := Color(0.080, 0.082, 0.030).lerp(Color(0.145, 0.115, 0.055), rng.randf() * rng.randf() * 1.3)
		var b := v.size()
		v.append_array([foot - side, foot + side, mid + side * 0.8, tip])
		for q in 4:
			n.append(Vector3.UP)
			c.append(Color(green * [0.55, 0.55, 1.0, 1.35][q], [0.0, 0.0, 0.4, 1.0][q]))
		idx.append_array([b, b + 1, b + 2, b, b + 2, b + 3])
	return _arrays(v, n, c, idx)
