class_name ClothesLook
extends RefCounted
## Clothes part by part (realism pass, D-1224): the details that make a lofted top and trousers read as real
## garments, laid exactly on the body's surface (the same 14-sided rings as BodyLoft.torso()).
##   • jacket: a centre-front zip (tape, teeth, slider and pull), two hip pockets with flaps, a
##     yoke seam across the chest, a hem band;
##   • tee: a ribbed crew neck, a stitched hem;
##   • hoodie: a kangaroo pocket with stitched edges, two drawstrings with metal aglets, a ribbed hem;
##   • kurta: a button placket (five buttons);
##   • trousers (under any top but the kurta): a stitched fly, slanted front pocket openings, two back pockets.
## (The jacket's and kurta's standing collars are rings in the body's skin: BodyLoft.stand_collar.)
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
	# D-1473: the body shades its colours as sRGB, PartKit as linear: convert, or every pocket and seam on this
	# cloth comes out far paler than the cloth itself (the back pockets read as white patches).
	col = col.srgb_to_linear()
	var rs := rings(w, "top")
	var dark := col.darkened(0.3)
	match cut:
		"jacket":
			_line(k, rs, 0.0, 1.015, 0.0, 1.49, 0.0045, dark, "fabric", 0.001)              # zip tape
			_line(k, rs, 0.0, 1.015, 0.0, 1.49, 0.0022, Color(0.55, 0.55, 0.57), "metal", 0.004)   # teeth
			var pull := at(rs, 0.0, 1.43, 0.008)
			k.box("metal", Color(0.6, 0.6, 0.62), pull, Vector3(0.009, 0.014, 0.004))
			k.box("polymer", Color(0.08, 0.08, 0.08), pull + Vector3(0, -0.018, -0.001), Vector3(0.008, 0.022, 0.003))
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
			_line(k, rs, -0.008, 1.3, -0.008, 1.49, 0.0035, col.darkened(0.15), "fabric", 0.001)       # placket edges
			_line(k, rs, 0.012, 1.3, 0.012, 1.49, 0.0035, col.darkened(0.15), "fabric", 0.001)
			for i in 5:
				var p := at(rs, 0.002, 1.32 + i * 0.04, 0.005)
				var nrm := normal_at(rs, 0.0, 1.32 + i * 0.04)
				k.cyl("plastic_gloss", Color(0.85, 0.8, 0.65), p - nrm * 0.004, p, 0.005, -1.0, 10)


static func trousers(k: PartKit, w: float, col: Color) -> void:
	# D-1473: the body shades its colours as sRGB, PartKit as linear: convert, or every pocket and seam on this
	# cloth comes out far paler than the cloth itself (the back pockets read as white patches).
	col = col.srgb_to_linear()
	var rs := rings(w, "bottom")
	var dark := col.darkened(0.3)
	_line(k, rs, 0.0, 0.85, 0.0, 0.975, 0.0018, dark, "fabric", 0.0015)                                  # fly seam
	_line(k, rs, 0.0, 0.85, 0.02, 0.86, 0.0018, dark, "fabric", 0.0015, false, 4)
	_line(k, rs, 0.02, 0.86, 0.025, 0.975, 0.0018, dark, "fabric", 0.0015)
	# D-1466: denim details. Tan topstitching beside every seam, curved pocket mouths, copper rivets at their
	# corners, a J-stitched fly, a waistband with belt loops.
	var thread := col.lerp(Color(0.55, 0.3, 0.06), 0.7)   # ochre topstitch (linear)
	_line(k, rs, 0.028, 0.865, 0.03, 0.968, 0.0009, thread, "fabric", 0.0022)                            # fly topstitch
	_line(k, rs, 0.006, 0.852, 0.028, 0.865, 0.0009, thread, "fabric", 0.0022, false, 4)
	for sx: float in [-1.0, 1.0]:
		var mouth := PackedVector2Array()
		var stitch := PackedVector2Array()
		for i in 9:   # a J curve from the waistband down to the side seam
			var t := float(i) / 8.0
			var x := lerpf(0.085, 0.15, t * t)
			var y := lerpf(0.972, 0.902, sqrt(t))
			mouth.append(Vector2(sx * x, y))
			stitch.append(Vector2(sx * (x - 0.008 * (1.0 - t)), y - 0.007 * t))
		for curve: Array in [[mouth, 0.0026, dark, 0.0025], [stitch, 0.0009, thread, 0.0028]]:
			var pts: PackedVector2Array = curve[0]
			var path := PackedVector3Array()
			for q in pts:
				path.append(at(rs, q.x, q.y, float(curve[3])))
			k.tube("fabric", curve[2], path, float(curve[1]), 4, false)
		var rv := at(rs, sx * 0.148, 0.906, 0.003)          # a copper rivet at the pocket's corner
		var rn := normal_at(rs, sx * 0.148, 0.906)
		k.cyl("metal_bright", Color(0.62, 0.38, 0.2), rv - rn * 0.002, rv + rn * 0.0015, 0.0035, -1.0, 8)
		# D-1519: the back pockets as jeans have them, square at the top and pointed at the bottom, topstitched in
		# the thread colour; the seat split by the yoke and the rise seam (it read as one rounded block).
		var p0 := minf(sx * 0.03, sx * 0.12)
		var p1 := maxf(sx * 0.03, sx * 0.12)
		_patch(k, rs, p0, p1, 0.842, 0.905, 0.002, col.darkened(0.02), true, thread)
		var mid := (p0 + p1) * 0.5
		for edge: float in [p0, p1]:
			_line(k, rs, edge, 0.842, mid, 0.826, 0.0016, dark, "fabric", 0.003, true, 4)
			_line(k, rs, lerpf(edge, mid, 0.08), 0.846, mid, 0.832, 0.0009, thread, "fabric", 0.0032, true, 4)
		_line(k, rs, p0 + 0.006, 0.899, p1 - 0.006, 0.899, 0.0009, thread, "fabric", 0.0032, true, 8)   # hem stitch
		_line(k, rs, sx * 0.17, 0.942, 0.0, 0.918, 0.0019, dark, "fabric", 0.0018, true, 10)                # yoke
		_line(k, rs, sx * 0.17, 0.936, 0.0, 0.912, 0.0009, thread, "fabric", 0.0022, true, 10)
	_line(k, rs, 0.0, 0.972, 0.0, 0.826, 0.0021, dark, "fabric", 0.0018, true, 14)                          # rise seam
	_line(k, rs, 0.006, 0.968, 0.005, 0.83, 0.0009, thread, "fabric", 0.0022, true, 14)
	for sx: float in [-1.0, 1.0]:
		for bx: float in [0.07, 0.15]:                       # belt loops
			_line(k, rs, sx * bx, 0.945, sx * bx, 0.975, 0.0028, col.darkened(0.1), "fabric", 0.0015, false, 2)


## A cross-body sling in the team colour (D-1229): a webbing strap from the left shoulder across the chest to a
## small bag on the right hip, and from the shoulder down the back to the bag's side; a slide adjuster and a buckle;
## the bag has a flap and a zip. Returned as triangles [[position, normal, colour], …] in the rest pose, to go into
## the body's accent surface (its colour multiplies the team colour: white = the team colour itself).
static func sling(w: float) -> Array:
	if _sling_cache.has(w):
		return _sling_cache[w]
	var rs := rings(w, "top")
	var tris: Array = []
	var web := Color(1, 1, 1)
	var edge := Color(0.8, 0.8, 0.8)
	var hw := 0.017                                   # half the strap's width
	var lift := 0.010                                 # clear of zips and pockets
	var front := PackedVector3Array()
	var front_n := PackedVector3Array()
	var n := 24                                       # D-1499: was 14, the strap kinked where the chest curves
	for i in n + 1:
		var t := float(i) / n
		var x := lerpf(-0.105, 0.125, t)
		var y := lerpf(1.488, 1.06, t)
		front.append(at(rs, x, y, lift))
		front_n.append(normal_at(rs, x, y))
	var back := PackedVector3Array()
	var back_n := PackedVector3Array()
	for i in n + 1:
		var t := float(i) / n
		var x := lerpf(-0.105, 0.15, t)
		var y := lerpf(1.488, 1.07, t)
		back.append(at(rs, x, y, lift, true))
		back_n.append(normal_at(rs, x, y, true))
	# Over the shoulder: from the back's top, up over the top of the shoulder, down to the front's top.
	var top := Vector3(-0.105 * w, 1.522, 0.004)
	var path := PackedVector3Array()
	var nrm := PackedVector3Array()
	for i in range(back.size() - 1, -1, -1):
		path.append(back[i])
		nrm.append(back_n[i])
	# D-1499: the strap rolls over the shoulder in a smooth arc (one peak point made a sharp tent), its normal
	# turning from the back's, through straight up, to the chest's.
	var b0 := back[0]
	var f0 := front[0]
	var ctrl := top * 2.0 - (b0 + f0) * 0.5   # so the arc passes through the shoulder's top at its middle
	for k in range(1, 8):
		var t := float(k) / 8.0
		var q := (b0.lerp(ctrl, t)).lerp(ctrl.lerp(f0, t), t)   # quadratic Bézier over the shoulder
		path.append(q)
		var qn := back_n[0].slerp(Vector3.UP, minf(t * 2.0, 1.0)) if t < 0.5 else Vector3.UP.slerp(front_n[0], (t - 0.5) * 2.0)
		nrm.append(qn.normalized())
	path.append_array(front)
	nrm.append_array(front_n)
	_ribbon(tris, path, nrm, hw, 0.0025, web, edge)
	# The slide adjuster on the chest and the buckle near the bag.
	for spec: Array in [[0.35, Color(0.18, 0.18, 0.19)], [0.82, Color(0.14, 0.14, 0.15)]]:
		var i := int(float(spec[0]) * n)
		var c := front[i] + front_n[i] * 0.003
		var along := (front[i + 1] - front[i - 1]).normalized()
		_block(tris, c, along, front_n[i], Vector2(hw * 2.5, 0.022), 0.005, spec[1])
	# The bag: on the right hip, its back against the body.
	var hip := at(rs, 0.135, 1.05, 0.0)
	var hn := normal_at(rs, 0.135, 1.05)
	var up := Vector3.UP
	var side := up.cross(hn).normalized()
	var body := Color(0.62, 0.62, 0.62)
	var c := hip + hn * 0.032 + Vector3(0, -0.01, 0)
	# D-1464: a soft padded pouch, not a block: rounded body, a flap that rolls over its top edge, the zip and its
	# pull, and webbing tabs where the strap's ends are sewn on.
	var o := (hn - up * hn.dot(up)).normalized()
	_pouch(tris, c, side, up, o, Vector3(0.076, 0.05, 0.028), body, 0.35)
	_pouch(tris, c + up * 0.03 + o * 0.006, side, up, o, Vector3(0.078, 0.026, 0.027), Color(0.5, 0.5, 0.5), 0.3)   # flap
	_block(tris, c - up * 0.018 + o * 0.0275, up, hn, Vector2(0.11, 0.004), 0.002, Color(0.15, 0.15, 0.15), side)  # zip
	_block(tris, c - up * 0.018 + o * 0.03 + side * 0.05, up, hn, Vector2(0.008, 0.018), 0.004, Color(0.25, 0.25, 0.26), side)  # pull
	for sd: float in [-1.0, 1.0]:   # webbing tabs at the bag's top corners
		_block(tris, c + up * 0.045 + side * sd * 0.07, up, hn, Vector2(0.03, 0.03), 0.004, Color(0.85, 0.85, 0.85), side)
	_sling_cache[w] = tris
	return tris


static var _sling_cache := {}


## A flat strap along `path` (normals `nrm`), `hw` half wide and `th` thick, with darker edges.
static func _ribbon(tris: Array, path: PackedVector3Array, nrm: PackedVector3Array, hw: float, th: float, col: Color, edge: Color) -> void:
	var rows := []
	for i in path.size():
		var a := path[maxi(i - 1, 0)]
		var b := path[mini(i + 1, path.size() - 1)]
		var t := (b - a).normalized()
		var nn := (nrm[i] - t * nrm[i].dot(t)).normalized()
		var s := t.cross(nn).normalized() * hw
		rows.append([path[i] - s, path[i] + s, nn, s.normalized()])
	for i in path.size() - 1:
		var r0: Array = rows[i]
		var r1: Array = rows[i + 1]
		var lo0: Vector3 = r0[0]
		var hi0: Vector3 = r0[1]
		var lo1: Vector3 = r1[0]
		var hi1: Vector3 = r1[1]
		var n0: Vector3 = r0[2]
		var n1: Vector3 = r1[2]
		_quad(tris, lo0 + n0 * th, hi0 + n0 * th, hi1 + n1 * th, lo1 + n1 * th, n0, col)                 # the face
		_quad(tris, lo0, lo0 + n0 * th, lo1 + n1 * th, lo1, -(r0[3] as Vector3), edge)                     # the edges
		_quad(tris, hi0 + n0 * th, hi0, hi1, hi1 + n1 * th, r0[3], edge)


## A box centred at c: `along` and `out` set its up and outward directions, `size` its width (across) and height
## (along), `depth` how far it stands out.
static func _block(tris: Array, c: Vector3, along: Vector3, out: Vector3, size: Vector2, depth: float, col: Color,
		across := Vector3.ZERO) -> void:
	var o := (out - along * out.dot(along)).normalized()
	var s := across if across != Vector3.ZERO else along.cross(o).normalized()
	var u := o.cross(s).normalized()
	var hx := s * size.x * 0.5
	var hy := u * size.y * 0.5
	var hz := o * depth * 0.5
	var faces := [[o, hx, hy], [-o, -hx, hy], [s, -hz, hy], [-s, hz, hy], [u, hx, -hz], [-u, hx, hz]]
	for f: Array in faces:
		var fn: Vector3 = f[0]
		var e1: Vector3 = f[1]
		var e2: Vector3 = f[2]
		var dist := absf(fn.dot(hx)) + absf(fn.dot(hy)) + absf(fn.dot(hz))
		var fc := c + fn * dist
		_quad(tris, fc - e1 - e2, fc + e1 - e2, fc + e1 + e2, fc - e1 + e2, fn, col)


## A rounded box (superellipsoid; `power` 1 = an egg, ~0.3 = a soft cushion) centred on `c`, with half sizes along
## `sx`, `uy`, `oz`, smooth-shaded, for padded bags and the like (D-1464).
static func _pouch(tris: Array, c: Vector3, sx: Vector3, uy: Vector3, oz: Vector3, half: Vector3, col: Color, power: float) -> void:
	var lat := 8
	var lon := 16
	var grid := []
	for i in lat + 1:
		var t := -PI * 0.5 + PI * float(i) / lat
		var row := []
		for j in lon + 1:
			var f := -PI + TAU * float(j) / lon
			var ct := cos(t)
			var st := sin(t)
			var cf := cos(f)
			var sf := sin(f)
			var lx := _sp(ct, power) * _sp(cf, power)
			var ly := _sp(st, power)
			var lz := _sp(ct, power) * _sp(sf, power)
			var nx := _sp(ct, 2.0 - power) * _sp(cf, 2.0 - power) / half.x
			var ny := _sp(st, 2.0 - power) / half.y
			var nz := _sp(ct, 2.0 - power) * _sp(sf, 2.0 - power) / half.z
			var pos := c + sx * lx * half.x + uy * ly * half.y + oz * lz * half.z
			var nrm := (sx * nx + uy * ny + oz * nz).normalized()
			if nrm == Vector3.ZERO:
				nrm = uy * signf(st)
			row.append([pos, nrm])
		grid.append(row)
	for i in lat:
		for j in lon:
			var q := [grid[i][j], grid[i][j + 1], grid[i + 1][j + 1], grid[i + 1][j]]
			for tri: Array in [[q[0], q[1], q[2]], [q[0], q[2], q[3]]]:
				var a: Array = tri[0]
				var b: Array = tri[1]
				var d: Array = tri[2]
				var avg := ((a[1] as Vector3) + (b[1] as Vector3) + (d[1] as Vector3))
				if ((b[0] as Vector3) - (a[0] as Vector3)).cross((d[0] as Vector3) - (a[0] as Vector3)).length_squared() < 1e-14:
					continue
				if ((b[0] as Vector3) - (a[0] as Vector3)).cross((d[0] as Vector3) - (a[0] as Vector3)).dot(avg) > 0.0:
					var tmp := b
					b = d
					d = tmp
				for v: Array in [a, b, d]:
					tris.append([v[0], v[1], col])


static func _sp(x: float, p: float) -> float:
	return signf(x) * pow(absf(x), p)


## Two triangles, wound so they face `n` (Godot: clockwise from the front).
static func _quad(tris: Array, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, col: Color) -> void:
	for t: Array in [[a, b, c], [a, c, d]]:
		var p0: Vector3 = t[0]
		var p1: Vector3 = t[1]
		var p2: Vector3 = t[2]
		if (p1 - p0).cross(p2 - p0).dot(n) > 0.0:
			var tmp := p1
			p1 = p2
			p2 = tmp
		tris.append([p0, n, col])
		tris.append([p1, n, col])
		tris.append([p2, n, col])
