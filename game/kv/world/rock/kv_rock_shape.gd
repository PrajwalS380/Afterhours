class_name KvRockShape
extends RefCounted
## The rock of level 25 as one mesh (K-40): body and look in one, so nobody stands in the air. KvRockPlan.shape() rolled out
## along its ledge, so that the ledge's edges are edges of the mesh. What is walked on differs from the plan by 3 cm at most;
## the faces between are broken stone, up to 1.4 m in or out. By numbers alone: the server builds the same one.
## Colours for kv_rock.gdshader: r = walked on, g = near an edge one can fall from, b = hollow (0 open, 1 deep), a = 1.

const ROUND := 192                       ## columns for one turn
const FIRST := -0.45                     ## the ledge from this angle …
const LAST := KvRockPlan.END + 0.45      ## … to this one
const OUT := KvRockPlan.FAR0 + KvRockPlan.SHELF + 9.0
const ROUGH := 1.4                       ## m a face goes in or out

static var _mesh: ArrayMesh
static var _sheet: ArrayMesh

var _v := PackedVector3Array()
var _n := PackedVector3Array()
var _c := PackedColorArray()
var _uv := PackedVector2Array()
var _i := PackedInt32Array()
var _big := FastNoiseLite.new()
var _blocks := FastNoiseLite.new()


static func mesh() -> ArrayMesh:
	if _mesh == null:
		_mesh = KvRockShape.new()._build(false)
	return _mesh


## Its outer faces once more, coarser and 20 cm before them, for the water that runs down. UV: metres along and down.
static func sheet() -> ArrayMesh:
	if _sheet == null:
		_sheet = KvRockShape.new()._build(true)
	return _sheet


# ---------------------------------------------------------------- the ledge at an angle that goes on counting

static func far(b: float) -> float:
	return lerpf(KvRockPlan.FAR0, KvRockPlan.FAR1, clampf(b / KvRockPlan.END, 0.0, 1.0))


static func high(b: float) -> float:
	return KvRockPlan.TOP * clampf(b / KvRockPlan.END, 0.0, 1.0)


static func wide(b: float) -> float:
	return KvRockPlan.SHELF if b < 0.12 else lerpf(KvRockPlan.SHELF, KvRockPlan.LEDGE, smoothstep(0.12, 0.45, b))


static func _at(b: float, r: float, h: float) -> Vector3:
	return Vector3(cos(b) * r, h, sin(b) * r)


## Between two flat places, as KvRockPlan._pass has it.
static func _face(k: float, from: float, to: float) -> float:
	return lerpf(from, to, smoothstep(0.0, 1.0, k) * 0.55 + k * 0.45)


func _init() -> void:
	_big.seed = 5
	_big.frequency = 0.085
	_big.fractal_octaves = 3
	_blocks.seed = 11
	_blocks.noise_type = FastNoiseLite.TYPE_CELLULAR
	_blocks.cellular_return_type = FastNoiseLite.RETURN_CELL_VALUE
	_blocks.cellular_jitter = 0.9
	_blocks.frequency = 0.20
	_blocks.domain_warp_enabled = true
	_blocks.domain_warp_amplitude = 2.0
	_blocks.domain_warp_frequency = 0.15


func _build(sheet_: bool) -> ArrayMesh:
	var all := PackedFloat32Array()
	var b := FIRST
	while b < LAST - 0.004:
		all.append(b)
		b += TAU / ROUND
	all.append(LAST)
	var turn := FIRST + TAU                  # from here on there is a ledge below, before it only the sea
	var ends := LAST - TAU                   # from here on nothing is above it but the top
	if sheet_:
		_patch(_columns(all, turn, LAST), 9, func(a: float, k: float) -> Vector3: return _fall(a, k), Callable(), 0.2)
		_patch(_columns(all, FIRST, turn), 9, func(a: float, k: float) -> Vector3: return _skirt(a, k * 0.62), Callable(), 0.2)
		return _done()
	_patch(all, 6, func(a: float, k: float) -> Vector3: return _ledge(a, k),
		func(_a: float, k: float) -> Color: return Color(1, smoothstep(0.62, 1.0, k), 0.55 * smoothstep(0.30, 0.0, k), 1))
	_patch(_columns(all, turn, LAST), 22, func(a: float, k: float) -> Vector3: return _fall(a, k),
		func(_a: float, k: float) -> Color: return Color(0, smoothstep(0.05, 0.0, k), 0.75 * smoothstep(0.72, 1.0, k), 1))
	_patch(_columns(all, FIRST, turn), 26, func(a: float, k: float) -> Vector3: return _skirt(a, k),
		func(_a: float, k: float) -> Color: return Color(0, smoothstep(0.04, 0.0, k), 0, 1))
	var above := _columns(all, ends, LAST)
	_patch(above, 12, func(a: float, k: float) -> Vector3: return _cap(a, k),
		func(_a: float, k: float) -> Color: return Color(0, smoothstep(0.06, 0.0, k), 0.6 * smoothstep(0.75, 1.0, k), 1))
	_patch(above, 5, func(a: float, k: float) -> Vector3: return _top(a, k),
		func(_a: float, k: float) -> Color: return Color(1, 0.6 * smoothstep(0.8, 1.0, k), 0, 1))
	# two places where the ledge just ends: a broken wall closes them, corner to corner with its neighbours
	var ledge0 := [[far(FIRST) - wide(FIRST), 0.0], [far(FIRST) + reach(FIRST), 0.0]]
	_wall(FIRST, _outline(turn, 22, _fall) + ledge0 + _outline(FIRST, 26, _skirt), _outline(turn, 26, _skirt))
	_wall(LAST, _outline(ends, 12, _cap), [[KvRockPlan.FLAT, KvRockPlan.TOP]] + _outline(LAST, 22, _fall))
	return _done()


func _columns(all: PackedFloat32Array, from: float, to: float) -> PackedFloat32Array:
	var out := PackedFloat32Array([from])
	for b in all:
		if b > from + 0.004 and b < to - 0.004:
			out.append(b)
	out.append(to)
	return out


# ---------------------------------------------------------------- its parts: an angle, and 0 to 1 from the middle outwards

## How far the ledge reaches outwards. Where the slab of the quay lies on it, it ends earlier: with its end turned up the slab
## would otherwise stand 65 cm lower than the edge it leads to.
static func reach(b: float) -> float:
	var there := smoothstep(0.200, 0.165, absf(b))
	return lerpf(wide(b), minf(wide(b), (KvRockPlan.HINGE - KvRockPlan.SLAB.x * 0.87 - KvRockPlan.AT.x) / cos(b) - far(b)), there) if absf(b) < 0.2 else wide(b)


func _ledge(b: float, k: float) -> Vector3:
	var p := _at(b, far(b) + lerpf(-wide(b), reach(b), k), high(b))
	p.y += 0.03 * _big.get_noise_2d(p.x * 9.0, p.z * 9.0 + high(b)) * sin(k * PI)
	return p


func _top(b: float, k: float) -> Vector3:
	var p := _at(b, KvRockPlan.FLAT * k, KvRockPlan.TOP)
	p.y += 0.03 * _big.get_noise_2d(p.x * 9.0, p.z * 9.0) * sin(k * PI)
	return p


func _fall(b: float, k: float) -> Vector3:
	var r0 := far(b) + wide(b)
	var r1 := far(b - TAU) - wide(b - TAU)
	return _broken(_at(b, lerpf(r0, r1, k), _face(k, high(b), high(b - TAU))), b, k, r1 - r0)


func _cap(b: float, k: float) -> Vector3:
	var r1 := far(b) - wide(b)
	return _broken(_at(b, lerpf(KvRockPlan.FLAT, r1, k), _face(k, KvRockPlan.TOP, high(b))), b, k, r1 - KvRockPlan.FLAT)


func _skirt(b: float, k: float) -> Vector3:
	var r0 := far(b) + reach(b)
	return _broken(_at(b, lerpf(r0, OUT, k), lerpf(high(b), KvRockPlan.DEEP, k ** 0.72)), b, minf(k * 1.6, 0.6), OUT - r0)


## Stone breaks in blocks: whole pieces stand out or are gone. Near what is walked on, and where two parts meet, it's quiet.
func _broken(p: Vector3, b: float, k: float, room: float) -> Vector3:
	var out := Vector3(cos(b), 0, sin(b))
	var much := smoothstep(0.0, 0.10, k) * clampf(room / 4.0, 0.0, 1.0)
	for seam: float in [FIRST, FIRST + TAU, LAST, LAST - TAU]:
		much *= smoothstep(0.0, 0.16, absf(b - seam))
	var gully := 1.0 - 2.4 * absf(_big.get_noise_2d(b * 34.0, p.y * 0.35 + 90.0))      # water cut it from top to bottom
	var way := 1.05 * _blocks.get_noise_3d(p.x, p.y * 0.75, p.z) + 0.9 * _big.get_noise_3dv(p * 1.5) - 0.65 * maxf(gully - 0.45, 0.0)
	way = clampf(way, -1.0, 1.0)
	if much_low(k) < 1.0 and way > 0.0:
		way *= much_low(k)
	return p + out * way * ROUGH * much * smoothstep(1.0, 0.94, k)


## Low down a face may only go in, so that nothing stands in the way of those who walk below it.
static func much_low(k: float) -> float:
	return smoothstep(0.86, 0.62, k)


## A part of the outline at an angle: [metres from the middle, height] for each row.
func _outline(b: float, rows: int, part: Callable) -> Array:
	var out := []
	for j in rows + 1:
		var p: Vector3 = part.call(b, float(j) / rows)
		out.append([Vector2(p.x, p.z).length(), p.y])
	return out


static func _on(line: Array, r: float) -> float:
	for i in line.size() - 1:
		if r <= line[i + 1][0]:
			return lerpf(line[i][1], line[i + 1][1], clampf((r - line[i][0]) / maxf(line[i + 1][0] - line[i][0], 1e-5), 0.0, 1.0))
	return line[-1][1]


## Where the rock is cut at an angle: from the lower of two outlines to the higher one, facing whichever side is empty.
func _wall(b: float, after: Array, before: Array) -> void:
	var side := Vector3(-sin(b), 0, cos(b))
	var all := {}
	for q: Array in after + before:
		all[snappedf(q[0], 0.001)] = true
	var rs := PackedFloat32Array(all.keys())
	rs.sort()
	var r0 := maxf(after[0][0], before[0][0]) - 0.001
	var r1 := minf(after[-1][0], before[-1][0]) + 0.001
	rs = PackedFloat32Array(Array(rs).filter(func(r: float) -> bool: return r >= r0 and r <= r1))
	for way: float in [-1.0, 1.0]:
		_patch(rs, 7, func(r: float, k: float) -> Vector3:
			var a := _on(after, r)
			var c := _on(before, r)
			var p := _at(b, r, lerpf(maxf(a, c), c if way < 0.0 else a, k))
			var quiet := sin(k * PI) * clampf((maxf(a, c) - (c if way < 0.0 else a)) / 6.0, 0.0, 1.0) * sin(clampf((r - r0) / (r1 - r0), 0.0, 1.0) * PI)
			return p + side * way * 0.8 * quiet * _blocks.get_noise_3dv(p),
			func(_r: float, k: float) -> Color: return Color(0, smoothstep(0.1, 0.0, k), 0, 1), 0.0, way > 0.0)


# ---------------------------------------------------------------- the mesh

## A net of columns × rows; smooth in itself, with an edge where the next one begins.
func _patch(columns: PackedFloat32Array, rows: int, where: Callable, paint: Callable, lift := 0.0, turned := false) -> void:
	var n := columns.size()
	var ps := PackedVector3Array()
	for b in columns:
		for j in rows + 1:
			ps.append(where.call(b, float(j) / rows))
	var ns := PackedVector3Array()
	ns.resize(ps.size())
	for i in n:
		for j in rows + 1:
			var along: Vector3 = ps[mini(i + 1, n - 1) * (rows + 1) + j] - ps[maxi(i - 1, 0) * (rows + 1) + j]
			var down: Vector3 = ps[i * (rows + 1) + mini(j + 1, rows)] - ps[i * (rows + 1) + maxi(j - 1, 0)]
			var out := along.cross(down).normalized() * (-1.0 if turned else 1.0)
			ns[i * (rows + 1) + j] = out if out.length_squared() > 0.5 else Vector3.UP
	var k0 := _v.size()
	var long := 0.0
	for i in n:
		if i > 0:
			long += ps[i * (rows + 1)].distance_to(ps[(i - 1) * (rows + 1)])
		var down_ := 0.0
		for j in rows + 1:
			var at := i * (rows + 1) + j
			if j > 0:
				down_ += ps[at].distance_to(ps[at - 1])
			_v.append(ps[at] + ns[at] * lift)
			_n.append(ns[at])
			_uv.append(Vector2(long, down_))
			_c.append(paint.call(columns[i], float(j) / rows) if paint.is_valid() else Color(0, 0, 0, sin(PI * j / rows)))
	for i in n - 1:
		for j in rows:
			var a := k0 + i * (rows + 1) + j
			var q := [a, a + 1, a + rows + 1, a + rows + 1, a + 1, a + rows + 2]
			for t in 2:
				var x: int = q[t * 3]
				var y: int = q[t * 3 + 1]
				var z: int = q[t * 3 + 2]
				if (_v[y] - _v[x]).cross(_v[z] - _v[x]).length_squared() < 1e-8:
					continue
				_i.append_array([x, z, y] if turned else [x, y, z])


func _done() -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = _v
	a[Mesh.ARRAY_NORMAL] = _n
	a[Mesh.ARRAY_COLOR] = _c
	a[Mesh.ARRAY_TEX_UV] = _uv
	a[Mesh.ARRAY_INDEX] = _i
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m
