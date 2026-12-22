class_name AutoLook
extends VehicleLook
## The Tuk-Lite, a fictional three-wheeled auto-rickshaw, built part by part (realism pass, D-1213):
##   • the curved front "face" panel with one round headlamp in a chrome ring, indicators, a horn and a plate;
##   • a windscreen in a tube frame with a wiper; a canvas hood stretched over four hoops, closed at the back
##     with a small rear window, open at the sides, with stitched seams and a two-tone band;
##   • a floor tub with rubber matting, lower side panels with a rubbing strip, grab rails at the doorways;
##   • the driver's seat up front and a handlebar with grips, levers, a meter and a mirror;
##   • a three-seat passenger bench (cushion, backrest), the rear body over the engine with louvres, a spare wheel
##     on the back, tail lamps, a rear plate, an exhaust;
##   • a front wheel on a single-sided fork with its mudguard (it steers), two rear wheels in their fenders;
##   • (D-1298) a visor over the headlamp and a fictional badge, mirrors both sides, side curtains rolled up under the
##     hood's edge and strapped, a dash shelf with key and switches, a fare meter on its stalk with a flag, the
##     pull-start lever by the driver's seat, a grab rail behind the driver, mud flaps with reflectors;
##   • (D-1353) the face wraps back along both sides to the driver's doorway as cheek panels, trimmed at the edge;
##     split-rim wheels with a rolled flange, rim bolts, a domed hub cap, a moulded tyre ring and a valve;
##   • (D-1354) the spare wheel gets tread blocks, a rim flange, nuts, a wing nut and its bracket.

const SEAT_COL := Color(0.08, 0.075, 0.07)
const CANVAS := Color(0.05, 0.05, 0.045)
const BAND := Color(0.85, 0.68, 0.08)        ## the yellow upper band of a city auto
const BLACK := Color(0.03, 0.03, 0.032)
const CHROME := Color(0.82, 0.83, 0.85)
const STEEL := Color(0.3, 0.31, 0.33)

var paint: Color
var _amber_mat: StandardMaterial3D


static func V(f: float, y: float, s := 0.0) -> Vector3:
	return Vector3(s, y, -f)


func _build() -> void:
	paint = data.paint
	_body_mat = StandardMaterial3D.new()
	_head_mat = _glow_mat(Color(1.0, 0.95, 0.85))
	_tail_mat = _glow_mat(Color(1.0, 0.04, 0.02))
	_amber_mat = _glow_mat(Color(1.0, 0.5, 0.05))
	_amber_mat.emission_energy_multiplier = 0.05
	var with_fine := Greybox.use_realism() or OS.get_name() != "Android"
	var k := PartKit.new(with_fine)
	k.custom_mats = {"head": _head_mat, "tail": _tail_mat, "amber": _amber_mat}
	var key := "auto:%s:%s:body" % [data.id, paint.to_html()]
	if not PartKit.cached(key):
		_face(k)
		_tub(k)
		_hood(k)
		_inside(k)
		_rear(k)
		_details(k)
	k.commit(self, "Body", 140.0, key)
	_wheels_auto(with_fine)
	if Greybox.use_realism():
		var b := SpotLight3D.new()
		b.light_color = Color(1.0, 0.94, 0.8)
		b.spot_range = LIGHT_RANGE * 0.8
		b.spot_angle = 30.0
		b.light_energy = 2.2
		b.shadow_enabled = false
		b.position = V(1.36, 0.78)
		b.rotation.x = deg_to_rad(-6.0)
		add_child(b)
		_beams.append(b)
	set_engine(false)


## The front panel: rows up its height, each an arc in plan that bulges forward; narrow at the foot, wide at the top.
func _face(k: PartKit) -> void:
	var rows := []
	for j in 11:
		var t := j / 10.0
		var y := lerpf(0.3, 1.05, t)
		var hw := lerpf(0.26, 0.6, pow(t, 0.7))
		var front := lerpf(1.3, 1.36, sin(t * PI)) - 0.18 * t * t
		var r := []
		for i in 13:
			var u := lerpf(-1.0, 1.0, i / 12.0)
			r.append(V(front - 0.16 * u * u, y, u * hw))
		rows.append(r)
	k.grid("paint", paint, rows, false, false, func(p: Vector3) -> Vector3: return Vector3(p.x * 0.3, 0.0, p.z + 1.0))
	# inside skin of the panel (dark), so it reads from the driver's seat
	var inner := []
	for r: Array in rows:
		var ri := []
		for p: Vector3 in r:
			ri.append(p + Vector3(0, 0, 0.012))
		inner.append(ri)
	k.grid("paint_matte", Color(0.1, 0.1, 0.1), inner, false, false, func(p: Vector3) -> Vector3: return Vector3(0, 0, 1))
	# D-1353: the face wraps back along both sides to the driver's doorway (a real auto's cowl is one pressed shell,
	# not a flat shield): cheek panels from the face's edge back to a sloping door edge, with a rubber trim on it.
	for col: int in [0, 12]:
		var side := 1.0 if col == 12 else -1.0
		var cheek := []
		var door := PackedVector3Array()
		for j in rows.size():
			var t := j / 10.0
			var e: Vector3 = rows[j][col]
			var back_f := lerpf(0.82, 0.98, t)
			var back_hw := lerpf(0.5, 0.6, t)
			var r := []
			for i in 5:
				var a := i / 4.0
				var f := lerpf(-e.z, back_f, a)
				var hw := lerpf(absf(e.x), back_hw, a) + 0.025 * sin(a * PI)
				r.append(V(f, e.y, side * hw))
			cheek.append(r)
			door.append(V(back_f, e.y, side * (back_hw + 0.004)))
		k.grid("paint", paint, cheek, false, false, func(p: Vector3) -> Vector3: return Vector3(signf(p.x), 0.0, 0.0))
		var cheek_in := []
		for r: Array in cheek:
			var ri := []
			for p: Vector3 in r:
				ri.append(p - Vector3(side * 0.012, 0, 0))
			cheek_in.append(ri)
		k.grid("paint_matte", Color(0.1, 0.1, 0.1), cheek_in, false, false, func(p: Vector3) -> Vector3: return Vector3(-signf(p.x), 0.0, 0.0))
		k.tube("rubber", BLACK, door, 0.011, 6)                                   # trim along the door edge
		var top := PackedVector3Array()
		for p: Vector3 in cheek[cheek.size() - 1]:
			top.append(p + Vector3(0, 0.004, 0))
		k.tube("rubber", BLACK, top, 0.011, 6)                                    # and over the top of the cheek
	var lip := PackedVector3Array()
	for p: Vector3 in rows[rows.size() - 1]:
		lip.append(p + Vector3(0, 0, 0.006))
	k.tube("rubber", BLACK, lip, 0.011, 6)
	# headlamp: chrome ring, reflector, lamp, lens
	var hl := V(1.37, 0.78)
	k.torus("chrome", CHROME, hl, Vector3.FORWARD, 0.085, 0.012, 24, 8)
	k.lathe("metal_bright", Color(0.8, 0.8, 0.82), hl + Vector3(0, 0, 0.04), Vector3.FORWARD, PackedVector2Array([
		Vector2(0.02, 0.0), Vector2(0.06, 0.02), Vector2(0.08, 0.045)]), 20, 0.0, false)
	k.blob("head", Color.WHITE, hl + Vector3(0, 0, 0.005), Vector3(0.025, 0.025, 0.02), Basis(), 1.0, 12, 8)
	k.blob("glass", Color(0.9, 0.95, 1.0, 0.25), hl + Vector3(0, 0, -0.008), Vector3(0.078, 0.078, 0.012), Basis(), 1.0, 20, 8)
	for s: float in [-1.0, 1.0]:
		k.blob("amber", Color(1, 0.6, 0.1), V(1.26, 0.92, s * 0.42), Vector3(0.04, 0.03, 0.025), Basis(), 0.5)
		k.blob("chrome", CHROME, V(1.25, 0.92, s * 0.42), Vector3(0.046, 0.036, 0.02), Basis(), 0.5)
	# horn below the lamp, the front plate, a rubber buffer at the foot
	k.lathe("metal_dark", BLACK, V(1.3, 0.55, 0.12), Vector3.FORWARD, PackedVector2Array([Vector2(0.02, 0.0),
		Vector2(0.03, 0.02), Vector2(0.045, 0.04), Vector2(0.0, 0.045)]), 16)
	k.box("plastic_gloss", Color(0.92, 0.92, 0.9), V(1.33, 0.45), Vector3(0.24, 0.07, 0.006))
	k.fine = true
	for i in 8:
		k.box("polymer", BLACK, V(1.336, 0.45, -0.09 + i * 0.026), Vector3(0.014, 0.04, 0.003))
	k.fine = false
	k.blob("rubber", BLACK, V(1.28, 0.3), Vector3(0.24, 0.03, 0.04), Basis(), 0.35)
	# windscreen in its tube frame, and a wiper
	var g0 := 1.05
	var g1 := 1.58
	var pts := PackedVector3Array([V(1.17, g0, -0.52), V(1.0, g1, -0.5), V(1.0, g1, 0.5), V(1.17, g0, 0.52)])
	k.fan("glass", Color(0.1, 0.13, 0.15, 0.35), pts, V(0.5, 1.3))
	pts.append(pts[0])
	k.tube("metal_dark", BLACK, pts, 0.012, 8, false)
	k.tube("metal_dark", BLACK, PackedVector3Array([V(1.13, 1.1, 0.25), V(1.06, 1.42, 0.0)]), 0.005, 6)


## The floor tub, lower side panels, sills and grab rails.
func _tub(k: PartKit) -> void:
	var path := PackedVector3Array()
	var secs := []
	for i in 9:
		var t := i / 8.0
		var f := lerpf(-1.28, 1.14, t)
		path.append(V(f, 0.38))
		var hw := 0.62 if f < 0.3 else lerpf(0.62, 0.2, smoothstep(0.3, 1.14, f))   # D-1353: nose tucked inside the face
		secs.append(Vector4(hw, 0.09, 0.2, 0.0))
	k.loft("paint", paint, path, secs, Vector3.RIGHT, 20)
	k.box("rubber", Color(0.06, 0.06, 0.06), V(-0.1, 0.475), Vector3(1.1, 0.008, 1.9))          # floor mat
	for s: float in [-1.0, 1.0]:
		# lower side panel over the rear section, with a rubbing strip and a two-tone band
		var p := PackedVector3Array([V(-1.28, 0.47, s * 0.62), V(-0.2, 0.47, s * 0.62), V(0.05, 0.72, s * 0.6), V(-1.3, 0.78, s * 0.62)])
		k.plate("paint", paint, V(-1.3, 0.47, s * 0.62), Vector3(0, 0, -1), Vector3.UP, PackedVector2Array([Vector2(0, 0),
			Vector2(1.1, 0), Vector2(1.32, 0.25), Vector2(1.32, 0.3), Vector2(0, 0.33)]), 0.02)
		k.tube("rubber", BLACK, PackedVector3Array([V(-1.29, 0.6, s * 0.635), V(-0.15, 0.6, s * 0.635)]), 0.01, 6)
		k.box("paint", BAND, V(-0.65, 0.775, s * 0.625), Vector3(0.012, 0.03, 1.28))
		# grab rails at the doorway, the driver's step
		k.tube("metal_bright", CHROME, PackedVector3Array([V(0.1, 0.6, s * 0.6), V(0.12, 1.2, s * 0.58), V(0.15, 1.6, s * 0.5)]), 0.013, 8)
		k.tube("metal_bright", CHROME, PackedVector3Array([V(-0.35, 0.8, s * 0.6), V(-0.15, 0.82, s * 0.6)]), 0.011, 8)
		k.box("metal_dark", STEEL, V(0.4, 0.3, s * 0.45), Vector3(0.12, 0.012, 0.3))


## Hoops and the canvas hood: closed at the back (with a little window), open at the sides below 1.25 m.
func _hood(k: PartKit) -> void:
	var hoops := [1.0, 0.3, -0.5, -1.25]
	var top := 1.74
	for f: float in hoops:
		var pts := PackedVector3Array()
		for i in 13:
			var a := lerpf(0.0, PI, i / 12.0)
			var sx := cos(a) * 0.58
			var y := 1.25 + sin(a) * (top - 1.25) * 0.4 + (top - 1.25) * 0.6 * minf(1.0, sin(a) * 2.0)
			pts.append(V(f, y, sx))
		k.tube("metal_dark", BLACK, pts, 0.012, 6, false)
		for s: float in [-1.0, 1.0]:
			k.cyl("metal_dark", BLACK, V(f, 0.72 if f < 0.0 else 1.05, s * 0.6), V(f, 1.25, s * 0.58), 0.012, -1.0, 6)
	# the canvas: rows along the length, each the hoop's shape slightly outside it, with a sag between hoops
	var rows := []
	var n_f := 22
	for j in n_f:
		var f := lerpf(-1.3, 1.04, j / float(n_f - 1))
		var sag := 0.012 * absf(sin((f - 1.0) / 0.75 * PI))
		var r := []
		for i in 15:
			var a := lerpf(-0.15, PI + 0.15, i / 14.0)
			var sx := cos(a) * 0.6
			var sa := maxf(sin(a), -0.2)
			var y := 1.25 + sa * (top - 1.25) * 0.4 + (top - 1.25) * 0.6 * clampf(sa * 2.0, -0.3, 1.0) + 0.015 - sag
			r.append(V(f, y, sx))
		rows.append(r)
	k.grid("fabric", CANVAS, rows, false, false, func(p: Vector3) -> Vector3: return Vector3(p.x, p.y - 1.2, 0))
	var inner := []
	for r: Array in rows:
		var ri := []
		for p: Vector3 in r:
			ri.append(p - Vector3(p.x, p.y - 1.2, 0).normalized() * 0.008)
		inner.append(ri)
	k.grid("fabric", Color(0.12, 0.12, 0.11), inner, false, false, func(p: Vector3) -> Vector3: return -Vector3(p.x, p.y - 1.2, 0))
	# the yellow band round the hood's lower edge
	for s: float in [-1.0, 1.0]:
		var band := PackedVector3Array()
		for j in n_f:
			# D-1505: the band is stitched to the hood's stiff edge rail, so it runs straight: it took the canvas's
			# sag between the hoops and wobbled along the side like a noodle.
			var f := lerpf(-1.3, 1.04, j / float(n_f - 1))
			var sag := 0.012 * absf(sin((f - 1.0) / 0.75 * PI))
			band.append((rows[j][0 if s > 0 else 14] as Vector3) + Vector3(s * 0.004, 0.03 + sag, 0))
		k.tube("fabric", BAND, band, 0.03, 6)
	# rear wall with a small window
	# its outline follows the hood's arch so no square corner sticks out past the canvas
	var wall := PackedVector2Array([Vector2(0, 0), Vector2(1.2, 0)])
	for i in 13:
		var p: Vector3 = rows[0][i + 1]
		wall.append(Vector2(p.x + 0.6, p.y - 0.78))
	k.plate("fabric", CANVAS, V(-1.31, 0.78, -0.6), Vector3.RIGHT, Vector3.UP, wall, 0.01)
	k.blob("glass", Color(0.1, 0.12, 0.14, 0.6), V(-1.32, 1.42), Vector3(0.22, 0.09, 0.008), Basis(), 0.25)
	k.fine = true
	for j in range(0, n_f, 3):                                                     # stitched seams
		var seam := PackedVector3Array()
		for i in range(1, 14):
			seam.append((rows[j][i] as Vector3) + Vector3(0, 0.003, 0))
		k.tube("fabric", Color(0.09, 0.09, 0.085), seam, 0.0025, 3, false)
	k.fine = false


## D-1606: the driver's hands on the bar's grips, feet on the deck behind the front panel.
func seating(seat: int, _v: Vehicle) -> Dictionary:
	var out := _sit(data.seats[seat], 0.05 if seat == 0 else 0.15, 0.47, 0.34)
	if seat == 0:
		out.hands = [V(0.94, 1.02, -0.36), V(0.94, 1.02, 0.36)]
		out.bars = [Vector3(1, 0, -0.2), Vector3(-1, 0, -0.2)]
		out.grip = 1.0
	return out


## Driver's seat, handlebar, meter, mirror; the passenger bench.
func _inside(k: PartKit) -> void:
	k.blob("leather", SEAT_COL, V(0.55, 0.62), Vector3(0.2, 0.05, 0.16), Basis(), 0.35)
	k.blob("leather", SEAT_COL, V(0.38, 0.8), Vector3(0.18, 0.12, 0.04), Basis(Vector3.RIGHT, -0.2), 0.35)
	k.cyl("metal_dark", STEEL, V(0.55, 0.47), V(0.55, 0.58), 0.03, -1.0, 8)
	# handlebar on its column
	var col_top := V(1.02, 1.0)
	k.cyl("metal_dark", BLACK, V(1.16, 0.45), col_top, 0.022, -1.0, 10)
	k.tube("metal_bright", CHROME, PackedVector3Array([V(0.95, 1.02, -0.36), V(1.0, 1.03, -0.15), col_top + Vector3(0, 0.03, 0),
		V(1.0, 1.03, 0.15), V(0.95, 1.02, 0.36)]), 0.011, 8)
	for s: float in [-1.0, 1.0]:
		k.cyl("rubber", BLACK, V(0.95, 1.02, s * 0.3), V(0.93, 1.02, s * 0.42), 0.017, -1.0, 10)
		k.tube("metal", Color(0.5, 0.5, 0.52), PackedVector3Array([V(0.97, 1.03, s * 0.24), V(0.88, 1.0, s * 0.33)]), 0.006, 6)
	k.blob("polymer", BLACK, col_top + Vector3(0, 0.07, 0.02), Vector3(0.1, 0.05, 0.04), Basis(Vector3.RIGHT, -0.4), 0.3)
	k.blob("plastic_gloss", Color(0.5, 0.6, 0.65), col_top + Vector3(0, 0.08, 0.06), Vector3(0.07, 0.035, 0.004), Basis(Vector3.RIGHT, -0.4), 0.3)
	k.tube("metal_dark", BLACK, PackedVector3Array([V(1.05, 1.1, 0.55), V(1.08, 1.22, 0.68)]), 0.008, 6)        # mirror arm
	k.blob("polymer", BLACK, V(1.08, 1.27, 0.71), Vector3(0.06, 0.04, 0.02), Basis(), 0.5)
	# passenger bench: cushion, backrest
	k.blob("leather", SEAT_COL, V(-0.55, 0.62), Vector3(0.58, 0.07, 0.22), Basis(), 0.25)
	k.blob("leather", SEAT_COL, V(-0.86, 0.95), Vector3(0.58, 0.26, 0.06), Basis(Vector3.RIGHT, 0.15), 0.25)
	k.box("paint", paint.darkened(0.2), V(-0.5, 0.52), Vector3(1.12, 0.1, 0.42))


## Rear body over the engine: rounded back, louvres, spare wheel, tail lamps, plate, exhaust.
func _rear(k: PartKit) -> void:
	var path := PackedVector3Array([V(-0.95, 0.55), V(-1.15, 0.56), V(-1.3, 0.55)])
	k.loft("paint", paint, path, [Vector4(0.62, 0.22, 0.25, 0), Vector4(0.62, 0.22, 0.25, 0), Vector4(0.6, 0.2, 0.3, 0)], Vector3.RIGHT, 20)
	k.fine = true
	for i in 6:
		k.box("paint", paint.darkened(0.4), V(-1.33, 0.48 + i * 0.03), Vector3(0.36, 0.008, 0.012))
	k.fine = false
	for s: float in [-1.0, 1.0]:
		k.blob("tail", Color(1, 0.1, 0.05), V(-1.34, 0.66, s * 0.48), Vector3(0.07, 0.05, 0.02), Basis(), 0.35)
		k.blob("amber", Color(1, 0.6, 0.1), V(-1.34, 0.58, s * 0.48), Vector3(0.04, 0.022, 0.018), Basis(), 0.4)
	k.box("plastic_gloss", Color(0.92, 0.92, 0.9), V(-1.345, 0.4), Vector3(0.26, 0.08, 0.006))
	k.fine = true
	for i in 9:
		k.box("polymer", BLACK, V(-1.35, 0.4, -0.1 + i * 0.025), Vector3(0.014, 0.045, 0.003))
	k.fine = false
	# spare wheel on a bracket above the plate
	var c := V(-1.4, 0.92)
	k.lathe("rubber", BLACK, c, Vector3.BACK, PackedVector2Array([Vector2(0.12, -0.05), Vector2(0.2, -0.05),
		Vector2(0.22, 0.0), Vector2(0.2, 0.05), Vector2(0.12, 0.05)]), 24, 0.0, false)
	k.lathe("paint", Color(0.7, 0.7, 0.7), c, Vector3.BACK, PackedVector2Array([Vector2(0.125, -0.03), Vector2(0.125, 0.03),
		Vector2(0.05, 0.035), Vector2(0.0, 0.035)]), 20)
	k.cyl("metal_dark", BLACK, V(-1.33, 0.92), V(-1.37, 0.92), 0.02, -1.0, 8)
	# D-1354: the spare's tread blocks, rim flange and nuts, a wing nut holding it on, and the bracket to the body
	k.torus("paint", Color(0.66, 0.66, 0.64), c + Vector3(0, 0, 0.03), Vector3.BACK, 0.125, 0.007, 24, 6)
	k.fine = true
	for i in 26:
		var a := TAU * i / 26.0
		k.box("rubber", Color(0.04, 0.04, 0.042), c + Vector3(cos(a), sin(a), 0) * 0.218, Vector3(0.005, 0.016, 0.06),
			Basis(Vector3.BACK, a))
	for i in 4:
		var a := TAU * i / 4.0 + 0.4
		k.bolt(c + Vector3(cos(a) * 0.045, sin(a) * 0.045, 0.036), Vector3.BACK, 0.006, Color(0.5, 0.5, 0.5))
	k.fine = false
	k.cyl("metal_dark", STEEL, c + Vector3(0, 0, 0.035), c + Vector3(0, 0, 0.07), 0.008, -1.0, 6)
	k.box("metal_dark", STEEL, c + Vector3(0, 0, 0.07), Vector3(0.09, 0.016, 0.01))   # wing nut
	for sx: float in [-1.0, 1.0]:
		k.box("metal_dark", STEEL, V(-1.36, 0.82, sx * 0.08), Vector3(0.02, 0.2, 0.03))   # bracket legs to the body
	k.lathe("heat", Color(0.35, 0.3, 0.26), V(-1.2, 0.3, 0.42), Vector3.BACK, PackedVector2Array([Vector2(0.035, 0.0),
		Vector2(0.035, 0.18), Vector2(0.025, 0.22), Vector2(0.02, 0.22)]), 12, 0.0, false)


## The small things that make it read as a working city auto (D-1298).
func _details(k: PartKit) -> void:
	var hl := V(1.37, 0.78)
	# a visor over the headlamp: a painted strip round its upper half, standing out past the ring
	var arc := PackedVector3Array()
	for i in 9:
		var a := lerpf(0.12 * PI, 0.88 * PI, i / 8.0)
		arc.append(hl + Vector3(cos(a) * 0.1, sin(a) * 0.1, -0.035))
	k.loft("paint", paint, arc, _same(9, Vector4(0.05, 0.004, 0.3, 0)), Vector3.BACK, 8)
	# a fictional badge on the face, above the lamp
	for s: float in [-1.0, 1.0]:                     # a chevron, its arms meeting at the bottom
		k.box("chrome", CHROME, V(1.19, 0.99, s * 0.03), Vector3(0.07, 0.014, 0.006), Basis(Vector3.RIGHT, -0.55) * Basis(Vector3.BACK, s * 0.5))
	# mirrors both sides, with glass facing the driver
	k.tube("metal_dark", BLACK, PackedVector3Array([V(1.05, 1.1, -0.55), V(1.08, 1.22, -0.68)]), 0.008, 6)
	k.blob("polymer", BLACK, V(1.08, 1.27, -0.71), Vector3(0.06, 0.04, 0.02), Basis(), 0.5)
	for s: float in [-1.0, 1.0]:
		k.blob("metal_bright", Color(0.7, 0.75, 0.8), V(1.058, 1.27, s * 0.71), Vector3(0.052, 0.033, 0.003), Basis(), 0.5)
	# side curtains rolled up under the hood's edge, tied with three straps a side
	for s: float in [-1.0, 1.0]:
		k.cyl("fabric", CANVAS.lightened(0.06), V(-1.22, 1.255, s * 0.63), V(0.92, 1.255, s * 0.63), 0.032, -1.0, 10)
		k.fine = true
		for f: float in [-0.95, -0.15, 0.65]:
			k.torus("fabric", Color(0.12, 0.1, 0.08), V(f, 1.255, s * 0.63), Vector3.FORWARD, 0.034, 0.004, 14, 4)
			k.box("metal_bright", Color(0.6, 0.6, 0.6), V(f, 1.222, s * 0.655), Vector3(0.012, 0.016, 0.022))     # buckle
		k.fine = false
	# dash shelf inside the face: ignition key, switches, the horn button
	k.box("paint_matte", Color(0.08, 0.08, 0.08), V(1.08, 1.02), Vector3(0.7, 0.018, 0.12))
	k.fine = true
	k.cyl("metal_bright", CHROME, V(1.06, 1.03, 0.22), V(1.06, 1.05, 0.22), 0.012, -1.0, 10)                    # key barrel
	k.box("metal_bright", CHROME, V(1.06, 1.065, 0.22), Vector3(0.004, 0.03, 0.018))                             # key
	for i in 3:
		k.box("polymer", BLACK, V(1.06, 1.035, -0.12 - i * 0.05), Vector3(0.016, 0.014, 0.02))                  # switches
	k.cyl("polymer", Color(0.6, 0.08, 0.06), V(1.06, 1.03, -0.28), V(1.06, 1.04, -0.28), 0.012, -1.0, 10)       # horn button
	k.fine = false
	# the fare meter on a stalk left of the handlebar, with its flag and a lit readout facing back
	k.tube("metal_dark", BLACK, PackedVector3Array([V(0.92, 0.98, -0.42), V(0.95, 1.12, -0.45)]), 0.01, 6)
	k.blob("paint_matte", Color(0.12, 0.12, 0.12), V(0.95, 1.18, -0.45), Vector3(0.06, 0.06, 0.045), Basis(), 0.25)
	k.box("paint", Color(0.75, 0.08, 0.05), V(0.95, 1.27, -0.45), Vector3(0.006, 0.03, 0.08))                   # the flag
	k.blob("amber", Color(1, 0.6, 0.1), V(0.903, 1.19, -0.45), Vector3(0.035, 0.014, 0.003), Basis(), 0.3)
	# pull-start lever beside the driver's seat, a grab rail behind it for the passengers
	k.tube("metal_dark", BLACK, PackedVector3Array([V(0.5, 0.48, 0.3), V(0.47, 0.62, 0.32), V(0.44, 0.74, 0.32)]), 0.011, 6)
	k.cyl("rubber", BLACK, V(0.44, 0.73, 0.32), V(0.43, 0.8, 0.32), 0.016, -1.0, 8)
	k.tube("metal_bright", CHROME, PackedVector3Array([V(0.34, 0.86, -0.24), V(0.31, 0.96, -0.22), V(0.31, 0.96, 0.22),
		V(0.34, 0.86, 0.24)]), 0.011, 8)
	# mud flaps behind the rear wheels, with red reflectors
	var r := data.wheel_radius
	var back := -data.wheelbase * 0.5 - r - 0.05
	var t3 := maxf(data.track * 0.5, data.width * 0.5 - 0.06)
	for s: float in [-1.0, 1.0]:
		k.box("rubber", Color(0.05, 0.05, 0.05), V(back, 0.2, s * t3), Vector3(0.15, 0.22, 0.006))
		k.box("tail", Color(1, 0.1, 0.05), V(back - 0.005, 0.14, s * t3), Vector3(0.06, 0.03, 0.004))


func _wheels_auto(with_fine: bool) -> void:
	var r := data.wheel_radius
	var half := data.wheelbase * 0.5
	var t3 := maxf(data.track * 0.5, data.width * 0.5 - 0.06)
	for p: Vector3 in [Vector3(0, r, -half), Vector3(-t3, r, half), Vector3(t3, r, half)]:
		var front := p.z < 0.0
		var pivot := Node3D.new()
		pivot.position = p
		add_child(pivot)
		var spin := Node3D.new()
		spin.name = "Spin"
		pivot.add_child(spin)
		var kw := PartKit.new(with_fine)
		var key := "autowheel:%s" % data.id
		if not PartKit.cached(key):
			_wheel(kw)
		kw.commit(spin, "Wheel", 100.0, key)
		var kf := PartKit.new(with_fine)
		var fkey := "autofork:%s:%d" % [data.id, int(p.x * 10)]
		if not PartKit.cached(fkey):
			if front:          # single-sided fork arm, axle cap, the mudguard (they steer with the wheel)
				kf.tube("metal_dark", BLACK, PackedVector3Array([Vector3(-0.08, 0.0, 0.0), Vector3(-0.09, 0.2, -0.02), Vector3(-0.06, 0.4, 0.03)]), 0.025, 8)
				kf.cyl("metal_bright", CHROME, Vector3(-0.09, 0, 0), Vector3(-0.1, 0, 0), 0.03, -1.0, 12)
				var guard := PackedVector3Array()
				for i in 9:
					var a := lerpf(0.4, PI - 0.1, i / 8.0)
					guard.append(Vector3(0, cos(a - PI * 0.5) * (r + 0.05), -sin(a - PI * 0.5) * (r + 0.05)) * Vector3(1, 1, 1))
				kf.loft("paint", paint, guard, _same(9, Vector4(0.07, 0.006, 0.3, 0)), Vector3.RIGHT, 10)
			else:              # fender over the rear wheel
				var guard := PackedVector3Array()
				for i in 11:
					var a := lerpf(-0.2, PI + 0.3, i / 10.0)
					guard.append(Vector3(0, sin(a) * (r + 0.05), -cos(a) * (r + 0.05)))
				kf.loft("paint", paint, guard, _same(11, Vector4(0.08, 0.006, 0.3, 0)), Vector3.RIGHT, 10)
		var holder: Node3D = pivot
		if not front:                     # rear fenders don't spin or steer
			holder = Node3D.new()
			holder.position = p
			add_child(holder)
		kf.commit(holder, "Guard", 100.0, fkey)
		_wheels.append(pivot)


static func _same(n: int, v: Vector4) -> Array:
	var out := []
	for i in n:
		out.append(v)
	return out


## A small wheel: tyre with tread, a painted steel rim with holes, hub and nuts.
func _wheel(k: PartKit) -> void:
	var r := data.wheel_radius
	var tw := 0.1
	var rim_r := r * 0.6
	var prof := PackedVector2Array()
	for i in 11:
		var t := i / 10.0
		var bulge := 1.0 - pow(absf(t * 2.0 - 1.0), 5.0)
		prof.append(Vector2(lerpf(rim_r + 0.005, r, pow(bulge, 0.3)), lerpf(-tw * 0.5, tw * 0.5, t)))
	k.lathe("rubber", BLACK, Vector3.ZERO, Vector3.RIGHT, prof, 28, 0.0, false)
	k.fine = true
	for i in 30:
		var a := TAU * i / 30.0
		k.box("rubber", Color(0.04, 0.04, 0.042), Vector3(0, sin(a), cos(a)) * (r + 0.002), Vector3(tw * 0.7, 0.005, 0.02), Basis(Vector3.RIGHT, PI * 0.5 - a))
	k.fine = false
	for s: float in [-1.0, 1.0]:
		k.lathe("paint", Color(0.75, 0.75, 0.73), Vector3(s * tw * 0.3, 0, 0), Vector3(s, 0, 0), PackedVector2Array([Vector2(rim_r, 0.0),
			Vector2(rim_r * 0.9, 0.01), Vector2(rim_r * 0.35, 0.02), Vector2(0.0, 0.025)]), 20)
	k.fine = true
	for i in 4:
		var a := TAU * i / 4.0
		k.cyl("metal_bright", Color(0.7, 0.7, 0.72), Vector3(tw * 0.3 + 0.02, sin(a) * 0.035, cos(a) * 0.035), Vector3(tw * 0.3 + 0.032, sin(a) * 0.035, cos(a) * 0.035), 0.007, -1.0, 6)
		k.blob("paint", Color(0.2, 0.2, 0.2), Vector3(tw * 0.3 + 0.012, sin(a + 0.8) * rim_r * 0.62, cos(a + 0.8) * rim_r * 0.62), Vector3(0.003, 0.015, 0.015), Basis(), 1.0, 8, 4)
	k.fine = false
	# D-1353: the rim's rolled flange on both sides, the split-rim bolts, a domed hub cap, a moulded ring on the
	# tyre wall and a valve stem, so the wheel reads as a steel split rim, not a flat grey disc.
	for s: float in [-1.0, 1.0]:
		k.torus("paint", Color(0.7, 0.7, 0.68), Vector3(s * tw * 0.32, 0, 0), Vector3.RIGHT, rim_r, 0.008, 28, 6)
		k.torus("rubber", Color(0.07, 0.07, 0.075), Vector3(s * tw * 0.47, 0, 0), Vector3.RIGHT, lerpf(rim_r, r, 0.55), 0.004, 28, 4)
	k.fine = true
	for i in 8:
		var a := TAU * i / 8.0 + 0.2
		k.bolt(Vector3(tw * 0.3 + 0.012, sin(a) * rim_r * 0.8, cos(a) * rim_r * 0.8), Vector3.RIGHT, 0.006, Color(0.5, 0.5, 0.5))
	k.cyl("metal_dark", Color(0.15, 0.15, 0.15), Vector3(tw * 0.3, rim_r * 0.82, 0.03), Vector3(tw * 0.3 + 0.03, rim_r * 0.84, 0.035), 0.0045, -1.0, 6)   # valve
	k.fine = false
	k.lathe("metal_bright", CHROME, Vector3(tw * 0.3 + 0.025, 0, 0), Vector3.RIGHT, PackedVector2Array([Vector2(0.028, 0.0),
		Vector2(0.026, 0.012), Vector2(0.016, 0.022), Vector2(0.0, 0.025)]), 16)   # hub cap
