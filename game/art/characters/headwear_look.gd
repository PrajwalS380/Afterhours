class_name HeadwearLook
extends RefCounted
## Headwear shaped to the head, part by part (realism pass, D-1483), in place of a scaled sphere and a ring (the
## beanie read as a shower cap, the cap's peak as a flat board). Built like the hair scalp (HairCards.scalp): a shell
## that follows the head from the crown to an edge line, in the head bone's frame, with its own colours. It stands
## off the head by the hair's thickness under it, so the hair never shows through.
##   • beanie: a knitted shell pulled down to just above the brows, over the tops of the ears and down the back of
##     the skull, slouching a little at the back of the crown; a folded cuff (a second layer) with knitted ribs, a
##     edge tucked in against the head;
##   • cap: six panels (seams and stitched eyelets), a button on top, the back strap opening with its strap, and a
##     curved peak with a darker underside and a stitched edge.
## Front is −z (azimuth 180°); azimuth 0° is the back of the head; polar angle 0° is the crown.

const NTH := 96
const NPHI := 28

## Edge line (degrees down from the crown) at each azimuth.
const BEANIE_EDGE := [Vector2(0, 110), Vector2(50, 102), Vector2(90, 79), Vector2(135, 69), Vector2(180, 64)]
const CAP_EDGE := [Vector2(0, 92), Vector2(60, 88), Vector2(100, 70), Vector2(140, 60), Vector2(180, 56)]

static var _cache := {}


static func edge(keys: Array, th: float) -> float:
	var a := absf(wrapf(th, -180.0, 180.0))
	for i in keys.size() - 1:
		var k0: Vector2 = keys[i]
		var k1: Vector2 = keys[i + 1]
		if a <= k1.x:
			return lerpf(k0.y, k1.y, smoothstep(0.0, 1.0, (a - k0.x) / (k1.x - k0.x)))
	return (keys[-1] as Vector2).y


## How thick the hair under the headwear is for `style` at `phi` degrees from the crown (as the scalp: fuller on top).
static func under(style: String, phi: float) -> float:
	return float(HairCards.SCALP_DEPTH.get(style, 0.0)) * (0.78 + 0.5 * cos(deg_to_rad(phi)))


## A point on the head's surface pushed out by `off` along its normal, at polar `phi`, azimuth `th` (degrees).
static func on_head(phi: float, th: float, off: float) -> Vector3:
	var d := HairCards.dir(phi, th)
	var n := (d / StandInFace.HEAD_R).normalized()
	return StandInFace.HEAD_C + d * StandInFace.HEAD_R + n * off


static func beanie(knit: Color, style: String) -> ArrayMesh:
	var key := "beanie/%s/%s" % [knit.to_html(false), style]
	if _cache.has(key):
		return _cache[key]
	var cuff_deg := 17.0
	var rows := []
	var cols := []
	for j in NPHI + 3:
		var row := []
		var crow := []
		for i in NTH + 1:
			var th := -180.0 + 360.0 * i / NTH
			var e := edge(BEANIE_EDGE, th)
			var back := clampf(cos(deg_to_rad(th)), 0.0, 1.0)
			var p: Vector3
			var c := knit
			var rib := 0.5 + 0.5 * cos(deg_to_rad(th) * 64.0)            # knit columns round the head
			var base := 0.0035 + under(style, minf(e, 100.0) * float(mini(j, NPHI)) / NPHI)
			if j <= NPHI:
				var phi := e * float(j) / NPHI
				var off := base
				off += 0.016 * back * pow(sin(deg_to_rad(clampf(phi * 1.6, 0.0, 180.0))), 2.0)   # the slouch
				off += 0.004 * (1.0 - smoothstep(0.0, 18.0, phi))                               # gathered crown
				if phi > e - cuff_deg:                                                            # the cuff, folded up
					off += (0.0045 + 0.0012 * rib) * (1.0 - 0.45 * smoothstep(e - 7.0, e, phi))   # hugging at its edge
					c = knit.darkened(0.06 + 0.16 * (1.0 - rib))
					if absf(phi - (e - cuff_deg)) < 1.3:
						c = knit.darkened(0.35)                                                   # the fold's shadow line
				else:
					c = knit.darkened(0.04 + 0.08 * (1.0 - rib))
				p = on_head(phi, th, off)
			else:   # the edge's thickness, tucked in against the head
				var t := float(j - NPHI) / 2.0
				p = on_head(e + 0.5 * t, th, lerpf(base + 0.0025, 0.0008, t))
				c = knit.darkened(0.3)
			row.append(p)
			crow.append(c)
		rows.append(row)
		cols.append(crow)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_shell(st, rows, cols)
	var mesh := _finish(st)
	_cache[key] = mesh
	return mesh


static func cap(col: Color, style: String) -> ArrayMesh:
	var key := "cap/%s/%s" % [col.to_html(false), style]
	if _cache.has(key):
		return _cache[key]
	var rows := []
	var cols := []
	for j in NPHI + 1:
		var row := []
		var crow := []
		for i in NTH + 1:
			var th := -180.0 + 360.0 * i / NTH
			var e := edge(CAP_EDGE, th)
			var opening := 1.0 - smoothstep(14.0, 26.0, absf(wrapf(th, -180.0, 180.0)))   # the strap arch at the back
			e -= 16.0 * opening
			var phi := e * float(j) / NPHI
			var c := col
			var seam := 99.0
			for s in 6:
				seam = minf(seam, absf(wrapf(th - 30.0 - s * 60.0, -180.0, 180.0)))
			if seam * sin(deg_to_rad(phi)) < 1.1 and phi > 5.0:
				c = col.darkened(0.3)                                                      # panel seams
			if phi < 4.5:
				c = col.darkened(0.15)                                                     # the button
			var off := 0.004 + under(style, phi) + (0.006 if phi < 4.5 else 0.0) + 0.002 * sin(deg_to_rad(phi) * 2.0)
			if j == NPHI:
				c = col.darkened(0.2)                                                      # the sweatband's edge
			for s in 6:   # stitched eyelets, one per panel, high up
				var ang := 60.0 * s
				var dth := absf(wrapf(th - ang, -180.0, 180.0)) * sin(deg_to_rad(phi))
				if dth < 1.6 and absf(phi - 30.0) < 2.2:
					c = col.darkened(0.45)
			row.append(on_head(phi, th, off))
			crow.append(c)
		rows.append(row)
		cols.append(crow)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_shell(st, rows, cols)
	_add_peak(st, col, 0.004 + under(style, 60.0))
	_add_strap(st, col, 0.004 + under(style, 90.0))
	var mesh := _finish(st)
	_cache[key] = mesh
	return mesh


## The peak: a curved D-shaped plate from the front edge, top in the cap's colour, underside darker, stitched rows.
static func _add_peak(st: SurfaceTool, col: Color, base: float) -> void:
	var span := 58.0
	var nu := 24
	var nv := 8
	var top := []
	var bot := []
	for iu in nu + 1:
		var dth := -span + 2.0 * span * iu / nu
		var th := 180.0 + dth
		var b := on_head(edge(CAP_EDGE, th), th, base + 0.002)
		var out := Vector3(sin(deg_to_rad(th)), 0.0, cos(deg_to_rad(th))).normalized()
		var s := dth / span
		var length := 0.074 * sqrt(maxf(0.0, 1.0 - s * s)) + 0.004
		var trow := []
		var brow := []
		for iv in nv + 1:
			var v := float(iv) / nv
			var p := b + out * length * v + Vector3(0, -length * v * 0.22 - 0.018 * s * s * v, 0)
			trow.append(p)
			brow.append(p + Vector3(0, -0.006, 0))
		top.append(trow)
		bot.append(brow)
	for iu in nu:
		for iv in nv:
			_quad(st, top[iu][iv], top[iu + 1][iv], top[iu + 1][iv + 1], top[iu][iv + 1], col, Vector3.UP)
			_quad(st, bot[iu][iv], bot[iu + 1][iv], bot[iu + 1][iv + 1], bot[iu][iv + 1], col.darkened(0.35), Vector3.DOWN)
		# the rim at the tip
		var a: Vector3 = top[iu][nv]
		var b2: Vector3 = top[iu + 1][nv]
		var out_n := ((a + b2) * 0.5 - StandInFace.HEAD_C)
		out_n.y = 0.0
		_quad(st, a, b2, bot[iu + 1][nv], bot[iu][nv], col.darkened(0.2), out_n.normalized())
	# D-1500: the stitching is rows of short thread dashes following the brim's curve (whole darkened quads, 3 × 9 mm,
	# read as holes punched in it): four rows, two dashes per segment, each 0.9 mm wide and just proud of the top.
	var thread := col.darkened(0.3)
	for vf: float in [0.3, 0.52, 0.72, 0.9]:
		for iu in nu:
			for dash: Array in [[0.08, 0.44], [0.56, 0.92]]:
				var a0 := _peak_at(top, nv, iu + float(dash[0]), vf, 0.00045)
				var a1 := _peak_at(top, nv, iu + float(dash[1]), vf, 0.00045)
				var a0b := _peak_at(top, nv, iu + float(dash[0]), vf + 0.012, 0.00045)
				var a1b := _peak_at(top, nv, iu + float(dash[1]), vf + 0.012, 0.00045)
				_quad(st, a0, a1, a1b, a0b, thread, Vector3.UP)


## A point on the peak's top grid at fractional column `u` (0 … nu) and fraction `v` out from the edge, lifted `lift`.
static func _peak_at(top: Array, nv: int, u: float, v: float, lift: float) -> Vector3:
	var iu := mini(int(u), top.size() - 2)
	var fu := u - iu
	var fv := clampf(v, 0.0, 1.0) * nv
	var iv := mini(int(fv), nv - 1)
	fv -= iv
	var a: Vector3 = (top[iu][iv] as Vector3).lerp(top[iu][iv + 1], fv)
	var b: Vector3 = (top[iu + 1][iv] as Vector3).lerp(top[iu + 1][iv + 1], fv)
	return a.lerp(b, fu) + Vector3(0, lift, 0)


## The strap across the back opening, with its buckle.
static func _add_strap(st: SurfaceTool, col: Color, base: float) -> void:
	var n := 12
	for i in n:
		var th0 := -26.0 + 52.0 * i / n
		var th1 := -26.0 + 52.0 * (i + 1) / n
		var e0 := edge(CAP_EDGE, th0)
		var e1 := edge(CAP_EDGE, th1)
		var c := col.darkened(0.3)
		if i == n / 2:
			c = Color(0.5, 0.5, 0.52)   # the buckle
		_quad(st, on_head(e0 - 6.0, th0, base + 0.003), on_head(e1 - 6.0, th1, base + 0.003),
			on_head(e1, th1, base + 0.003), on_head(e0, th0, base + 0.003), c, (HairCards.dir(e0, th0)).normalized())


## A quad a-b-c-d facing `n` (Godot's front faces are clockwise).
static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color, n: Vector3) -> void:
	for tri: Array in [[a, b, c], [a, c, d]]:
		var v0: Vector3 = tri[0]
		var v1: Vector3 = tri[1]
		var v2: Vector3 = tri[2]
		if (v1 - v0).cross(v2 - v0).dot(n) > 0.0:
			var sw := v1
			v1 = v2
			v2 = sw
		for v: Vector3 in [v0, v1, v2]:
			st.set_color(col)
			st.set_normal(n)
			st.add_vertex(v)


## A closed shell from rows of points (crown first) into `st`, normals off the head's ellipsoid, own colours.
static func _shell(st: SurfaceTool, rows: Array, cols: Array) -> void:
	var mid := StandInFace.HEAD_C
	var r2 := StandInFace.HEAD_R * StandInFace.HEAD_R
	for j in rows.size() - 1:
		for i in NTH:
			var q := [[j, i], [j, i + 1], [j + 1, i + 1], [j + 1, i]]
			for t: Array in [[0, 1, 2], [0, 2, 3]]:
				var vs := [q[t[0]], q[t[1]], q[t[2]]]
				var v0: Vector3 = rows[vs[0][0]][vs[0][1]]
				var v1: Vector3 = rows[vs[1][0]][vs[1][1]]
				var v2: Vector3 = rows[vs[2][0]][vs[2][1]]
				var face := (v1 - v0).cross(v2 - v0)
				if face.length() < 1e-12:
					continue
				if face.dot((v0 + v1 + v2) / 3.0 - mid) > 0.0:
					var sw = vs[1]
					vs[1] = vs[2]
					vs[2] = sw
				for v: Array in vs:
					var p: Vector3 = rows[v[0]][v[1]]
					st.set_color(cols[v[0]][v[1]])
					st.set_normal(((p - mid) / r2).normalized())
					st.add_vertex(p)


static func _finish(st: SurfaceTool) -> ArrayMesh:
	st.index()
	var mesh := st.commit()
	mesh.set_meta("own_colors", true)
	return mesh
