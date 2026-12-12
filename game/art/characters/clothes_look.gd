class_name ClothesLook
extends RefCounted
## Clothes part by part (realism pass, D-1224): the details that make a lofted top and trousers read as real
## garments, laid exactly on the body's surface (the same 14-sided rings as BodyLoft.torso()).
##   • jacket: a centre-front zip (tape, teeth, slider and pull), a standing collar, two hip pockets with flaps, a
##     yoke seam across the chest, a hem band;
##   • tee: a ribbed crew neck, a stitched hem;
##   • hoodie: a kangaroo pocket with stitched edges, two drawstrings with metal aglets, a ribbed hem;
##   • kurta: a mandarin collar and a button placket (five buttons);
##   • trousers (under any top but the kurta): a stitched fly, slanted front pocket openings, two back pockets.
## Top parts ride the torso bone, trouser parts the hips bone. One mesh per cut, build and colours, shared by
## everyone dressed the same. Looks only, drawn within NEAR_M, no shadows.

const NEAR_M := 15.0
const BONE_Y := 0.95                   ## the torso and hips bones' height at rest (StandInHuman.BONES)


## Rings of one colour key from BodyLoft.torso(), as [centre, half-width, half-depth], sorted by height.
static func rings(w: float, key: String) -> Array:
	var out := []
	for r: Array in BodyLoft.torso(w):
		if r[3] == key:
			out.append([r[0], float(r[1]), float(r[2])])
	out.sort_custom(func(a: Array, b: Array) -> bool: return (a[0] as Vector3).y < (b[0] as Vector3).y)
	return out


static func _ring_at(rs: Array, y: float) -> Array:
	if y <= (rs[0][0] as Vector3).y:
		return rs[0]
	for i in rs.size() - 1:
		var a: Array = rs[i]
		var b: Array = rs[i + 1]
		var ya := (a[0] as Vector3).y
		var yb := (b[0] as Vector3).y
		if y >= ya and y <= yb:
			var t := (y - ya) / maxf(yb - ya, 0.0001)
			return [(a[0] as Vector3).lerp(b[0], t), lerpf(a[1], b[1], t), lerpf(a[2], b[2], t)]
	return rs[rs.size() - 1]


## The point on the ring's 14-sided outline at angle `a` (0 = right side, PI/2 = front, 3PI/2 = back), as on the
## lofted mesh, and its outward normal.
static func on_ring(r: Array, a: float) -> Array:
	var n := BodyLoft.SIDES
	var step := TAU / n
	a = fposmod(a, TAU)
	var k := int(floor(a / step))
	var t := (a - k * step) / step
	var pts := []
	for kk in [k, (k + 1) % n]:
		var ang: float = TAU * kk / n
		pts.append((r[0] as Vector3) + Vector3(cos(ang) * float(r[1]), 0, -sin(ang) * float(r[2])))
	var p: Vector3 = (pts[0] as Vector3).lerp(pts[1], t)
	var chord: Vector3 = (pts[1] as Vector3) - (pts[0] as Vector3)
	var nrm := Vector3(-chord.z, 0, chord.x).normalized()
	if nrm.dot(p - (r[0] as Vector3)) < 0.0:
		nrm = -nrm
	return [p, nrm]


## The surface point at height y whose x is `x`, on the front (or the back), lifted `lift` off it.
static func at(rs: Array, x: float, y: float, lift := 0.002, back := false) -> Vector3:
	var r := _ring_at(rs, y)
	var lo := PI if back else 0.0
	var hi := TAU if back else PI
	for i in 24:                                           # x falls from the right (a = 0) across the front to the left
		var mid := (lo + hi) * 0.5
		var px: float = (on_ring(r, mid)[0] as Vector3).x
		if (px > x) != back:
			lo = mid
		else:
			hi = mid
	var hit := on_ring(r, (lo + hi) * 0.5)
	return (hit[0] as Vector3) + (hit[1] as Vector3) * lift


static func normal_at(rs: Array, x: float, y: float, back := false) -> Vector3:
	var p := at(rs, x, y, 0.0, back)
	var r := _ring_at(rs, y)
	var n := p - (r[0] as Vector3)
	n.y = 0.0
	var a := atan2(-n.z / float(r[2]), n.x / float(r[1]))
	return on_ring(r, a)[1]


## A line over the surface from (x0, y0) to (x1, y1).
static func _line(k: PartKit, rs: Array, x0: float, y0: float, x1: float, y1: float, r: float, col: Color, bucket := "fabric",
		lift := 0.002, back := false, n := 10) -> void:
	var path := PackedVector3Array()
	for i in n + 1:
		var t := float(i) / n
		path.append(at(rs, lerpf(x0, x1, t), lerpf(y0, y1, t), lift, back))
	k.tube(bucket, col, path, r, 4, false)


## A ring round the body at height y (a hem, a collar), `grow` out, as a tube; `gap` leaves the front open.
static func _round(k: PartKit, rs: Array, y: float, grow: float, r: float, col: Color, bucket := "fabric", gap := 0.0) -> void:
	var ring := _ring_at(rs, y)
	var path := PackedVector3Array()
	var n := 29
	for i in n + 1:
		var a := PI * 0.5 + gap + (TAU - 2.0 * gap) * float(i) / n
		var hit := on_ring(ring, a)
		path.append((hit[0] as Vector3) + (hit[1] as Vector3) * grow)
	k.tube(bucket, col, path, r, 5, false)


## A patch of cloth over the surface: a grid from (x0, y0) to (x1, y1), lifted, with a stitched edge.
static func _patch(k: PartKit, rs: Array, x0: float, x1: float, y0: float, y1: float, lift: float, col: Color,
		back := false, stitch := Color(0, 0, 0, 0)) -> void:
	var rows := []
	for j in 5:
		var row := []
		for i in 6:
			row.append(at(rs, lerpf(x0, x1, i / 5.0), lerpf(y0, y1, j / 4.0), lift, back))
		rows.append(row)
	k.grid("fabric", col, rows, false, false)          # both faces: the grid's facing flips with the side
	k.grid("fabric", col, rows, false, true)
	var edge := col.darkened(0.3) if stitch.a == 0.0 else stitch
	_line(k, rs, x0, y0, x1, y0, 0.0015, edge, "fabric", lift + 0.001, back)
	_line(k, rs, x1, y0, x1, y1, 0.0015, edge, "fabric", lift + 0.001, back)
	_line(k, rs, x1, y1, x0, y1, 0.0015, edge, "fabric", lift + 0.001, back)
	_line(k, rs, x0, y1, x0, y0, 0.0015, edge, "fabric", lift + 0.001, back)


static func top(k: PartKit, cut: String, w: float, col: Color) -> void:
	var rs := rings(w, "top")
	var dark := col.darkened(0.3)
	match cut:
		"jacket":
			_line(k, rs, 0.0, 1.015, 0.0, 1.49, 0.0045, dark, "fabric", 0.001)              # zip tape
			_line(k, rs, 0.0, 1.015, 0.0, 1.49, 0.0022, Color(0.55, 0.55, 0.57), "metal", 0.004)   # teeth
			var pull := at(rs, 0.0, 1.43, 0.008)
			k.box("metal", Color(0.6, 0.6, 0.62), pull, Vector3(0.009, 0.014, 0.004))
			k.box("polymer", Color(0.08, 0.08, 0.08), pull + Vector3(0, -0.018, -0.001), Vector3(0.008, 0.022, 0.003))
			_round(k, rs, 1.5, 0.006, 0.012, col.darkened(0.12), "fabric", 0.12)        # standing collar
			_round(k, rs, 1.525, 0.012, 0.006, col.darkened(0.18), "fabric", 0.12)
			for sx: float in [-1.0, 1.0]:
				var fx0 := sx * 0.05
				var fx1 := sx * 0.13
				_patch(k, rs, minf(fx0, fx1), maxf(fx0, fx1), 1.075, 1.105, 0.004, col.darkened(0.06))   # pocket flap
				_line(k, rs, fx0, 1.06, fx1, 1.06, 0.0025, dark, "fabric", 0.002)                       # welt
			_line(k, rs, -0.16, 1.36, 0.16, 1.36, 0.0018, dark, "fabric", 0.0015, false, 16)             # yoke seam
			_line(k, rs, -0.16, 1.36, 0.16, 1.36, 0.0018, dark, "fabric", 0.0015, true, 16)
			_round(k, rs, 1.01, 0.002, 0.008, col.darkened(0.15))                                       # hem band
		"tee":
			_round(k, rs, 1.505, 0.0, 0.009, col.darkened(0.1))                                         # crew neck rib
			_round(k, rs, 1.49, 0.002, 0.003, col.darkened(0.25))
			_round(k, rs, 1.015, 0.001, 0.0025, col.darkened(0.25))                                     # hem stitch
		"hoodie":
			_patch(k, rs, -0.11, 0.11, 1.04, 1.17, 0.005, col.darkened(0.04))                            # kangaroo pocket
			for sx: float in [-1.0, 1.0]:
				_line(k, rs, sx * 0.11, 1.17, sx * 0.075, 1.04, 0.0035, col.darkened(0.2), "fabric", 0.007)   # pocket mouths
				var top_p := at(rs, sx * 0.035, 1.49, 0.006)
				var path := PackedVector3Array([top_p, at(rs, sx * 0.04, 1.43, 0.007), at(rs, sx * 0.045, 1.35, 0.007)])
				k.tube("fabric", Color(0.85, 0.85, 0.82), path, 0.0028, 5, false)                          # drawstring
				k.cyl("metal", Color(0.6, 0.6, 0.62), path[2], path[2] + Vector3(0, -0.02, 0), 0.0034, -1.0, 6)   # aglet
			_round(k, rs, 1.03, 0.002, 0.012, col.darkened(0.12))                                         # ribbed hem
		"kurta":
			_round(k, rs, 1.505, 0.004, 0.01, col.darkened(0.1), "fabric", 0.05)                          # mandarin collar
			_line(k, rs, -0.008, 1.3, -0.008, 1.49, 0.0035, col.darkened(0.15), "fabric", 0.001)       # placket edges
			_line(k, rs, 0.012, 1.3, 0.012, 1.49, 0.0035, col.darkened(0.15), "fabric", 0.001)
			for i in 5:
				var p := at(rs, 0.002, 1.32 + i * 0.04, 0.005)
				var nrm := normal_at(rs, 0.0, 1.32 + i * 0.04)
				k.cyl("plastic_gloss", Color(0.85, 0.8, 0.65), p - nrm * 0.004, p, 0.005, -1.0, 10)


static func trousers(k: PartKit, w: float, col: Color) -> void:
	var rs := rings(w, "bottom")
	var dark := col.darkened(0.3)
	_line(k, rs, 0.0, 0.85, 0.0, 0.975, 0.0018, dark, "fabric", 0.0015)                                  # fly seam
	_line(k, rs, 0.0, 0.85, 0.02, 0.86, 0.0018, dark, "fabric", 0.0015, false, 4)
	_line(k, rs, 0.02, 0.86, 0.025, 0.975, 0.0018, dark, "fabric", 0.0015)
	for sx: float in [-1.0, 1.0]:
		_line(k, rs, sx * 0.09, 0.975, sx * 0.145, 0.9, 0.0028, dark, "fabric", 0.0025)               # pocket mouth
		_patch(k, rs, minf(sx * 0.03, sx * 0.12), maxf(sx * 0.03, sx * 0.12), 0.86, 0.95, 0.003, col.darkened(0.04), true)
