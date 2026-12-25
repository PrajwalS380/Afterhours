class_name KvWreckShape
extends RefCounted
## The wreck that hangs in the rock of level 25 (K-42), 40 m, as plain planks: one mesh that is its body too. In its own metres:
## x across, y over its keel, z along (stern at -20, bow at +20). Sizes from rock_ways.json, so the ways through it fit.

const T := 0.10                          ## m, how thick decks and hull are
const LINE := [[0.0, 0.05], [0.25, 0.50], [0.7, 0.68], [1.6, 0.88], [3.1, 0.97], [5.5, 1.0], [6.4, 0.99]]      ## [over the keel, share of half its beam]
const HOLE := Rect2(0.2, 0.55, 2.0, 2.3)       ## in the stern: x, y, wide, high
const HATCH_T := Rect2(-1.9, 2.75, 1.4, 0.95)       ## x, z in the lower deck
const HATCH_D := Rect2(0.3, -5.9, 1.4, 1.05)         ## in the upper one
## Planks that are gone, at the height of eyes: one sees and shoots through, nobody fits (0.48 m high). [side, y0, y1, z0, z1]
const GAPS := [[1, 2.00, 2.24, -12.3, -9.6], [1, 2.24, 2.48, -11.5, -10.4], [1, 2.05, 2.29, -3.2, -1.9], [1, 1.95, 2.19, 2.3, 4.7], [1, 2.19, 2.43, 3.0, 4.1],
	[1, 4.55, 4.79, -10.2, -7.7], [1, 4.31, 4.55, -9.1, -8.2], [1, 4.45, 4.69, -4.4, -2.7], [1, 4.50, 4.74, 0.9, 3.6], [1, 4.74, 4.98, 1.7, 2.6], [1, 4.4, 4.64, 7.2, 9.5],
	[-1, 2.05, 2.29, -2.6, 2.4], [-1, 1.81, 2.05, -1.2, 1.3], [-1, 4.45, 4.69, -3.4, 2.1], [-1, 4.21, 4.45, -2.2, 0.8],      # towards the crack: one sees who climbs there
	[-1, 2.05, 2.29, -9.4, -7.2], [-1, 2.29, 2.53, -8.9, -8.1], [-1, 2.1, 2.34, 6.4, 8.3], [-1, 4.45, 4.69, -7.4, -5.2], [-1, 4.5, 4.74, 4.8, 7.1]]

var _v := PackedVector3Array()
var _n := PackedVector3Array()
var _uv := PackedVector2Array()          ## m along the planks, m across them
var _c := PackedColorArray()             ## r: 0 hull outside, 0.5 deck and inside, 1 squared timber. g: how dark it is there
var _kind := 0.0
var _along := Vector3.BACK
var _dark := 0.0
var _half := 3.7
var _h: Dictionary


static func mesh(h: Dictionary) -> ArrayMesh:
	var w := KvWreckShape.new()
	w._h = h
	w._half = h.beam * 0.5
	return w._build()


## How wide it is at a place, 0 to 1.
static func full(z: float) -> float:
	if z > 8.0:
		var k := clampf((z - 8.0) / 12.0, 0.0, 1.0)
		return maxf(pow(1.0 - k * k, 0.75), 0.05)
	return lerpf(0.74, 1.0, smoothstep(-20.0, -11.0, z))


func wide(y: float, z: float) -> float:
	var s := 1.0
	for i in LINE.size() - 1:
		if y <= LINE[i + 1][0]:
			s = lerpf(LINE[i][1], LINE[i + 1][1], clampf((y - LINE[i][0]) / (LINE[i + 1][0] - LINE[i][0]), 0.0, 1.0))
			break
	return s * _half * full(z)


func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	var n := (c - a).cross(b - a).normalized()
	var across := n.cross(_along).normalized() if absf(n.dot(_along)) < 0.9 else Vector3.UP
	for p: Vector3 in [a, b, c, a, c, d]:
		_v.append(p)
		_n.append(n)
		_uv.append(Vector2(p.dot(_along), p.dot(across)))
		_c.append(Color(_kind, _dark, 0, 1))


func box(lo: Vector3, hi: Vector3) -> void:
	var size := hi - lo
	_along = [Vector3.RIGHT, Vector3.UP, Vector3.BACK][size.max_axis_index()]
	_kind = 1.0
	var p := func(x: int, y: int, z: int) -> Vector3: return Vector3([lo.x, hi.x][x], [lo.y, hi.y][y], [lo.z, hi.z][z])
	quad(p.call(0, 1, 0), p.call(1, 1, 0), p.call(1, 1, 1), p.call(0, 1, 1))
	quad(p.call(0, 0, 1), p.call(1, 0, 1), p.call(1, 0, 0), p.call(0, 0, 0))
	quad(p.call(0, 0, 0), p.call(1, 0, 0), p.call(1, 1, 0), p.call(0, 1, 0))
	quad(p.call(1, 0, 1), p.call(0, 0, 1), p.call(0, 1, 1), p.call(1, 1, 1))
	quad(p.call(0, 0, 1), p.call(0, 0, 0), p.call(0, 1, 0), p.call(0, 1, 1))
	quad(p.call(1, 0, 0), p.call(1, 0, 1), p.call(1, 1, 1), p.call(1, 1, 0))


## A deck between two places, as wide as the hull is there, with a hole (x, z) in it.
func deck(y: float, z0: float, z1: float, hole := Rect2()) -> void:
	var zs: Array[float] = []
	var z := z0
	while z < z1:
		zs.append(z)
		z += 2.0
	zs.append(z1)
	if hole.size.x > 0.0:
		zs.append_array([hole.position.y, hole.end.y] as Array[float])
	zs.sort()
	for i in zs.size() - 1:
		var a := zs[i]
		var b := zs[i + 1]
		if b - a < 0.01:
			continue
		var wa := wide(y, a) - 0.03
		var wb := wide(y, b) - 0.03
		var cuts := [[-wa, -wb, wa, wb]]
		if hole.size.x > 0.0 and a > hole.position.y - 0.01 and b < hole.end.y + 0.01:
			cuts = [[-wa, -wb, hole.position.x, hole.position.x], [hole.end.x, hole.end.x, wa, wb]]
			for x: float in [hole.position.x, hole.end.x]:
				quad(Vector3(x, y - T, a), Vector3(x, y, a), Vector3(x, y, b), Vector3(x, y - T, b))
		for c: Array in cuts:
			quad(Vector3(c[0], y, a), Vector3(c[2], y, a), Vector3(c[3], y, b), Vector3(c[1], y, b))
			quad(Vector3(c[1], y - T, b), Vector3(c[3], y - T, b), Vector3(c[2], y - T, a), Vector3(c[0], y - T, a))


func _hull() -> void:
	for side: float in [-1.0, 1.0]:
		for i in LINE.size() - 1:
			var y0: float = LINE[i][0]
			var y1: float = LINE[i + 1][0]
			for k in 20:
				var a := -20.0 + k * 2.0
				var b := a + 2.0
				_panel(side, i, y0, y1, a, b)
	# its stern, with the hole one gets in by
	for i in LINE.size() - 1:
		var y0: float = LINE[i][0]
		var y1: float = LINE[i + 1][0]
		var ys: Array[float] = [y0, y1]
		for y: float in [HOLE.position.y, HOLE.end.y]:
			if y > y0 and y < y1:
				ys.append(y)
		ys.sort()
		for k in ys.size() - 1:
			var m := (ys[k] + ys[k + 1]) * 0.5
			var w0 := wide(ys[k], -20.0)
			var w1 := wide(ys[k + 1], -20.0)
			var cuts := [[-w0, -w1, w0, w1]]
			if m > HOLE.position.y and m < HOLE.end.y:
				cuts = [[-w0, -w1, HOLE.position.x, HOLE.position.x], [minf(HOLE.end.x, w0), minf(HOLE.end.x, w1), w0, w1]]
			for c: Array in cuts:
				for inner: float in [0.0, T]:
					var z := -20.0 + inner
					_kind = 0.0 if inner == 0.0 else 0.5
					_dark = 0.0 if inner == 0.0 or y0 > 5.0 else 0.8
					_along = Vector3.RIGHT
					var p := [Vector3(c[0], ys[k], z), Vector3(c[1], ys[k + 1], z), Vector3(c[3], ys[k + 1], z), Vector3(c[2], ys[k], z)]
					if inner == 0.0:
						quad(p[0], p[3], p[2], p[1])
					else:
						quad(p[0], p[1], p[2], p[3])


## A piece of a side between two frames, without the planks that are gone.
func _panel(side: float, i: int, y0: float, y1: float, a: float, b: float) -> void:
	var ys: Array[float] = [y0, y1]
	var zs: Array[float] = [a, b]
	var here := GAPS.filter(func(g: Array) -> bool: return g[0] == side and g[1] < y1 and g[2] > y0 and g[3] < b and g[4] > a)
	for g: Array in here:
		for y: float in [g[1], g[2]]:
			if y > y0 and y < y1 and not ys.has(y):
				ys.append(y)
		for z: float in [g[3], g[4]]:
			if z > a and z < b and not zs.has(z):
				zs.append(z)
	ys.sort()
	zs.sort()
	var at := func(y: float, z: float, inner: float) -> Vector3:
		return Vector3(side * maxf(lerpf(wide(y, a), wide(y, b), (z - a) / (b - a)) - inner, 0.0), y + (inner if i == 0 and y == y0 else 0.0), z)
	var gone := func(y: float, z: float) -> bool:
		return y > y0 and y < y1 and here.any(func(g: Array) -> bool: return y > g[1] and y < g[2] and z > g[3] and z < g[4])
	_along = Vector3.BACK
	for j in ys.size() - 1:
		for k in zs.size() - 1:
			var y := (ys[j] + ys[j + 1]) * 0.5
			var z := (zs[k] + zs[k + 1]) * 0.5
			if gone.call(y, z):
				continue
			for inner: float in [0.0, T]:
				_kind = 0.0 if inner == 0.0 else 0.5
				_dark = 0.0 if inner == 0.0 or y0 > 5.0 else 0.8
				var p := [at.call(ys[j], zs[k], inner), at.call(ys[j + 1], zs[k], inner), at.call(ys[j + 1], zs[k + 1], inner), at.call(ys[j], zs[k + 1], inner)]
				if (side > 0.0) == (inner == 0.0):
					quad(p[0], p[3], p[2], p[1])
				else:
					quad(p[0], p[1], p[2], p[3])
			# the broken wood round a gap, as thick as the side is
			_kind = 1.0
			_dark = 0.2
			for e: Array in [[ys[j], zs[k], ys[j], zs[k + 1], Vector2(ys[j] - 0.01, z)], [ys[j + 1], zs[k + 1], ys[j + 1], zs[k], Vector2(ys[j + 1] + 0.01, z)],
				[ys[j + 1], zs[k], ys[j], zs[k], Vector2(y, zs[k] - 0.01)], [ys[j], zs[k + 1], ys[j + 1], zs[k + 1], Vector2(y, zs[k + 1] + 0.01)]]:
				if gone.call(e[4].x, e[4].y):
					var q := [at.call(e[0], e[1], 0.0), at.call(e[2], e[3], 0.0), at.call(e[2], e[3], T), at.call(e[0], e[1], T)]
					quad(q[0], q[1], q[2], q[3])
					quad(q[3], q[2], q[1], q[0])


func _build() -> ArrayMesh:
	_hull()
	_kind = 0.5
	_along = Vector3.BACK
	_dark = 0.9
	deck(_h.hold, -19.9, 16.0)
	_dark = 0.7
	deck(_h.tween, -13.0, 17.0, HATCH_T)
	_dark = 0.0
	deck(_h.deck, -19.9, 19.0, HATCH_D)
	_dark = 0.8
	# a wall that came down in the hold: one crawls below it
	box(Vector3(-3.3, _h.hold + 0.98, -3.9), Vector3(3.3, _h.tween - T, -2.7))
	_dark = 0.0
	# the mast, a place to stand up there, and its yard towards the rock
	var up: float = _h.deck + 9.0
	box(Vector3(-0.15, _h.deck, -9.40), Vector3(0.15, up - 0.06, -9.10))
	box(Vector3(-0.75, up - 0.10, -10.5), Vector3(0.75, up, -9.12))
	box(Vector3(0.45, up, -10.4), Vector3(0.70, up + 4.5, -10.15))
	box(Vector3(-3.3, up - 0.12, -10.0), Vector3(-0.7, up, -9.4))
	box(Vector3(0.7, up - 0.12, -9.85), Vector3(5.5, up - 0.02, -9.6))
	box(Vector3(-0.17, _h.deck, 8.8), Vector3(0.17, _h.deck + 4.6, 9.14))        # what is left of the one before it
	var ar := []
	ar.resize(Mesh.ARRAY_MAX)
	ar[Mesh.ARRAY_VERTEX] = _v
	ar[Mesh.ARRAY_NORMAL] = _n
	ar[Mesh.ARRAY_TEX_UV] = _uv
	ar[Mesh.ARRAY_COLOR] = _c
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar)
	return m
