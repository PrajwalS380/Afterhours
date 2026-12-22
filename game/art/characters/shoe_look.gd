class_name ShoeLook
extends RefCounted
## Shoes part by part (realism pass, D-1223), worn over the body's lofted shoe and riding the shin bone:
##   • trainer: a cushioned midsole in the sole colour with a darker rubber outsole and tread notches round its edge,
##     a foxing line, a toe bumper, eyelets in two rows, criss-cross flat laces tied in a bow, a heel tab and pull loop;
##   • boot: a thick lugged rubber sole with a stacked heel block, a stitched welt, eyelets low and speed hooks up the
##     ankle, round laces in a bow, a pull loop at the back;
##   • loafer: a thin leather sole with a heel block, moc-toe stitching round the apron, a penny strap with its slot.
## Built in the shoe's own frame (x across, −z toward the toe, y up, sole on y = 0) along the same rings as
## BodyLoft.shoe(), so it sits on the lofted shoe exactly; one mesh is shared by both feet and everyone in the same
## style and colours. Looks only, drawn within NEAR_M.

const NEAR_M := 15.0
const LACE := Color(0.9, 0.9, 0.88)


## [z, centre y, half width, half height] heel to toe, matching BodyLoft.shoe().
static func rings(style: String) -> Array:
	var out := []
	for r: Array in BodyLoft.shoe(1.0, style):
		var p: Vector3 = r[0]
		out.append(Vector4(p.z, p.y, r[1], r[2]))
	return out


## The ring at z (between the heel and the toe), as Vector4(z, y, half width, half height).
static func ring_at(rs: Array, z: float) -> Vector4:
	for i in rs.size() - 1:
		var a: Vector4 = rs[i]
		var b: Vector4 = rs[i + 1]
		if z <= a.x and z >= b.x:
			var t := (a.x - z) / maxf(a.x - b.x, 0.0001)
			return a.lerp(b, t)
	return rs[0] if z > (rs[0] as Vector4).x else rs[rs.size() - 1]


## A point on the shoe's upper surface at (x, z), pushed out by `lift`.
static func top(rs: Array, x: float, z: float, lift := 0.002) -> Vector3:
	var r := ring_at(rs, z)
	var u := clampf(x / r.z, -0.98, 0.98)
	return Vector3(x, r.y + r.w * sqrt(1.0 - u * u) + lift, z)


## The footprint's outline (top view, as (x, −z)), grown by `grow`. D-1529: the toe and heel are rounded off in arcs
## and the sides sampled finely (13 straight cuts with a square toe read as a faceted tray under the shoe).
static func outline(rs: Array, grow: float) -> PackedVector2Array:
	var heel: Vector4 = rs[0]
	var toe: Vector4 = rs[rs.size() - 1]
	var heel_r := 0.014          # the heel and toe arcs' depth along the foot
	var toe_r := 0.024
	var z0 := heel.x - heel_r    # the straight sides run between these
	var z1 := toe.x + toe_r
	var right := PackedVector2Array()
	var n := 20
	for i in n + 1:
		var z := lerpf(z0, z1, float(i) / n)
		right.append(Vector2(ring_at(rs, z).z + grow, -z))
	var out := PackedVector2Array(right)
	var arc := 8
	for j in range(1, arc):      # round the toe, right to left
		var a := PI * float(j) / arc
		out.append(Vector2(right[n].x * cos(a), -z1 + (toe_r + grow) * sin(a)))
	for i in range(n, -1, -1):
		out.append(Vector2(-right[i].x, right[i].y))
	for j in range(1, arc):      # round the heel, left to right
		var a := PI * float(j) / arc
		out.append(Vector2(-right[0].x * cos(a), -z0 - (heel_r + grow) * sin(a)))
	return out


static func build(k: PartKit, style: String, upper: Color, sole: Color) -> void:
	var rs := rings(style)
	match style:
		"boot":
			_boot(k, rs, upper)
		"loafer":
			_loafer(k, rs, upper)
		_:
			_trainer(k, rs, upper, sole)


static func _sole_plate(k: PartKit, rs: Array, bucket: String, col: Color, y0: float, y1: float, grow: float) -> void:
	k.plate(bucket, col, Vector3(0, (y0 + y1) * 0.5, 0), Vector3.RIGHT, Vector3.FORWARD, outline(rs, grow), y1 - y0)


## A thin line round the shoe at height y (a foxing line, a welt stitch), `grow` outside the footprint.
static func _ring_line(k: PartKit, rs: Array, y: float, grow: float, r: float, col: Color, bucket := "polymer") -> void:
	var o := outline(rs, grow)
	var path := PackedVector3Array()
	for p in o:
		path.append(Vector3(p.x, y, -p.y))
	path.append(path[0])
	k.tube(bucket, col, path, r, 4, false)


static func _laces(k: PartKit, rs: Array, z_from: float, z_to: float, rows: int, half: float, col: Color, r: float) -> void:
	var holes := []
	for i in rows:
		var z := lerpf(z_from, z_to, float(i) / (rows - 1))
		for sx: float in [-1.0, 1.0]:
			var p := top(rs, sx * half, z, 0.001)
			holes.append(p)
			k.torus("metal", Color(0.55, 0.55, 0.57), p, Vector3.UP, 0.0035, 0.0012, 8, 4)
	for i in rows - 1:
		var a: Vector3 = holes[i * 2]
		var b: Vector3 = holes[i * 2 + 1]
		var c: Vector3 = holes[(i + 1) * 2]
		var d: Vector3 = holes[(i + 1) * 2 + 1]
		var lift := Vector3(0, 0.003, 0)
		k.tube("fabric", col, PackedVector3Array([a + lift, (a + d) * 0.5 + lift * 1.6, d + lift]), r, 4, false)
		k.tube("fabric", col, PackedVector3Array([b + lift, (b + c) * 0.5 + lift * 2.0, c + lift]), r, 4, false)
	# The bow at the top pair.
	var knot: Vector3 = (holes[holes.size() - 2] + holes[holes.size() - 1]) * 0.5 + Vector3(0, 0.005, 0.004)
	k.blob("fabric", col, knot, Vector3(0.004, 0.003, 0.004))
	for sx: float in [-1.0, 1.0]:
		k.torus("fabric", col, knot + Vector3(sx * 0.011, 0.002, -0.003), Vector3(0.2, 1.0, 0.0).normalized(), 0.008, r, 12, 4)
		k.tube("fabric", col, PackedVector3Array([knot, knot + Vector3(sx * 0.006, -0.008, -0.012),
			knot + Vector3(sx * 0.012, -0.02, -0.016)]), r, 4, false)


static func _trainer(k: PartKit, rs: Array, upper: Color, sole: Color) -> void:
	_sole_plate(k, rs, "rubber", Color(0.12, 0.12, 0.13), -0.002, 0.006, 0.006)
	_sole_plate(k, rs, "polymer", sole, 0.006, 0.026, 0.005)
	for i in 14:                                          # tread notches round the outsole edge
		var z := lerpf(0.05, -0.18, i / 13.0)
		var r := ring_at(rs, z)
		for sx: float in [-1.0, 1.0]:
			k.box("rubber", Color(0.05, 0.05, 0.05), Vector3(sx * (r.z + 0.0062), 0.002, z), Vector3(0.002, 0.004, 0.006))
	_ring_line(k, rs, 0.027, 0.0045, 0.0018, sole.darkened(0.25))
	var toe: Vector4 = rs[rs.size() - 1]
	k.blob("rubber", sole.darkened(0.05), Vector3(0, 0.02, toe.x - 0.001), Vector3(0.026, 0.008, 0.007), Basis(), 0.6)   # toe bumper, low and flat (D-1529)
	_laces(k, rs, -0.115, -0.02, 5, 0.019, LACE, 0.0016)
	_trainer_panels(k, rs, upper)
	var heel: Vector4 = rs[0]
	k.box("leather", upper.darkened(0.25), Vector3(0, heel.y + 0.012, heel.x + 0.003), Vector3(0.026, 0.05, 0.006))   # heel tab
	k.torus("fabric", Color(0.15, 0.15, 0.16), Vector3(0, heel.y + heel.w + 0.004, heel.x + 0.002), Vector3.RIGHT, 0.008, 0.0018, 10, 4)


static func _boot(k: PartKit, rs: Array, upper: Color) -> void:
	var rubber := Color(0.08, 0.07, 0.06)
	_sole_plate(k, rs, "rubber", rubber, -0.004, 0.012, 0.007)
	var heel: Vector4 = rs[0]
	k.box("rubber", rubber, Vector3(0, 0.004, heel.x - 0.03), Vector3(heel.z * 2.0 + 0.01, 0.016, 0.07))   # heel block
	for i in 8:                                           # lugs showing at the edge
		var z := lerpf(0.04, -0.18, i / 7.0)
		var r := ring_at(rs, z)
		for sx: float in [-1.0, 1.0]:
			k.box("rubber", rubber.darkened(0.4), Vector3(sx * (r.z + 0.0072), 0.0, z), Vector3(0.003, 0.008, 0.012))
	_ring_line(k, rs, 0.014, 0.004, 0.0022, upper.darkened(0.3), "leather")   # welt
	_ring_line(k, rs, 0.0165, 0.0035, 0.0009, Color(0.75, 0.68, 0.5), "fabric")   # its stitch
	_laces(k, rs, -0.09, -0.01, 4, 0.02, Color(0.25, 0.18, 0.1), 0.0018)
	for i in 2:                                           # speed hooks up the ankle
		var y := heel.y + 0.012 + i * 0.016
		for sx: float in [-1.0, 1.0]:
			var p := Vector3(sx * 0.022, y, heel.x - 0.055 + i * 0.004)
			k.torus("metal_dark", Color(0.2, 0.2, 0.2), p, Vector3.RIGHT, 0.004, 0.0012, 8, 4)
	k.torus("fabric", Color(0.15, 0.12, 0.1), Vector3(0, heel.y + heel.w + 0.006, heel.x + 0.003), Vector3.RIGHT, 0.01, 0.002, 10, 4)


static func _loafer(k: PartKit, rs: Array, upper: Color) -> void:
	var leather := Color(0.16, 0.09, 0.05)
	_sole_plate(k, rs, "leather", leather, -0.002, 0.006, 0.004)
	var heel: Vector4 = rs[0]
	k.box("leather", leather.darkened(0.2), Vector3(0, -0.006, heel.x - 0.022), Vector3(heel.z * 2.0, 0.012, 0.05))
	_ring_line(k, rs, 0.007, 0.003, 0.0012, Color(0.6, 0.5, 0.35), "fabric")
	# Moc-toe stitching: a U round the apron.
	var path := PackedVector3Array()
	for i in 13:
		var t := float(i) / 12.0
		var ang := lerpf(-PI * 0.5, PI * 0.5, t)
		var z := -0.12 - cos(ang) * 0.055
		var x := sin(ang) * 0.028
		path.append(top(rs, x, z, 0.0012))
	k.tube("leather", upper.darkened(0.3), path, 0.0022, 4, false)
	# Penny strap across the instep, with its slot.
	var z0 := -0.075
	var row := PackedVector3Array()
	for i in 9:
		var x := lerpf(-0.034, 0.034, i / 8.0)
		row.append(top(rs, x, z0, 0.002))
	k.tube("leather", upper.darkened(0.12), row, 0.005, 6, false)
	k.box("leather", Color(0.03, 0.02, 0.01), top(rs, 0.0, z0, 0.006), Vector3(0.016, 0.002, 0.005))


## D-1529: the seams a trainer's upper is sewn from, so it stops reading as one smooth moulded shell: the toe cap's
## seam across the front, and on each side the overlay that sweeps from the heel up to the lacing, each a raised edge
## with a stitch line beside it.
static func _trainer_panels(k: PartKit, rs: Array, upper: Color) -> void:
	var edge := upper.lightened(0.09)
	var thread := upper.lightened(0.2)
	var cap := PackedVector3Array()
	var cap_st := PackedVector3Array()
	for i in 11:
		var u := lerpf(-1.0, 1.0, i / 10.0)
		var z := -0.142 - 0.016 * (1.0 - u * u)          # curving forward at the middle
		var r := ring_at(rs, z)
		cap.append(top(rs, u * r.z * 0.93, z, 0.0012))
		cap_st.append(top(rs, u * r.z * 0.9, z + 0.006, 0.0009))
	k.tube("leather", edge, cap, 0.0014, 4, false)
	k.fine = true
	k.tube("fabric", thread, cap_st, 0.0006, 3, false)
	k.fine = false
	for sx: float in [-1.0, 1.0]:
		var sweep := PackedVector3Array()
		var stitch := PackedVector3Array()
		for i in 12:
			var t := i / 11.0
			var z := lerpf(0.035, -0.118, t)
			var r := ring_at(rs, z)
			var w := lerpf(0.94, 0.0, smoothstep(0.0, 1.0, t)) * r.z + lerpf(0.0, 0.026, smoothstep(0.2, 1.0, t))
			var p := top(rs, sx * minf(w, r.z * 0.94), z, 0.0012)
			sweep.append(p)
			stitch.append(top(rs, sx * minf(w + 0.005, r.z * 0.96), z + 0.004, 0.0009))
		k.tube("leather", edge, sweep, 0.0014, 4, false)
		k.fine = true
		k.tube("fabric", thread, stitch, 0.0006, 3, false)
		k.fine = false
