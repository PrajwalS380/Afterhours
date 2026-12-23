class_name BikeLook
extends VehicleLook
## A motorcycle built part by part (realism pass, D-1210): the Tez 160, a fictional 160 cc street bike of the kind
## that fills Indian roads. Everything is code-made with PartKit, down to the bolts:
##   • wheels: 17" five-twin-spoke cast rims with a machined lip, tyres with a block tread and sidewall, hubs, axle
##     nuts, valve stems, wave-cut brake discs on carriers with bolts, a toothed rear sprocket;
##   • front end (steers about the real raked axis): chromed fork tubes in cast sliders with dust seals and pinch
##     bolts, triple clamps, a tapered handlebar on risers, rubber grips with ribs, bar-end weights, the rider's
##     controls and live meter (BikeDash, D-3003), an LED headlight under a small screen, a front mudguard, indicators, a twin-piston caliper and its hose;
##   • frame: a steel diamond frame (head tube, twin spars, down tube, cradle, seat rails), swingarm pivot plates;
##   • engine: a finned air-cooled single (cylinder and head fins), polished head cover, crankcase, clutch and stator
##     covers with bolt rings, oil filler cap, spark-plug cap and lead, throttle body, an air box;
##   • exhaust: a heat-tinted header, a muffler with a heat shield and a machined end cap;
##   • rear: a box-section swingarm with chain adjusters, a mono-shock with its spring, a chain with links over two
##     sprockets, a chain guard, a hugger, a tail with LED lamp, number plate, grab rail, pillion pegs;
##   • tank with knee recesses and accent shrouds, a locking fuel cap, a stitched split seat, side panels, foot pegs,
##     gear and brake pedals, side stand.
## Draw calls: the body, the steering head and each wheel are one solid mesh each (plus glass, lamps, and a close-up
## layer for the fine parts), ≈ 9 with the fine layer, 5 beyond 14 m.

const RAKE_DEG := 25.0
const FORK_OFFSET := 0.035

var _steer: Node3D                      ## turns about the raked steering axis
var _front_spin: Node3D
var _rear_spin: Node3D
var _amber_mat: StandardMaterial3D
var _dials: MeshInstance3D              ## the live meter (BikeDash)
var _revs := 0.0
var _km := 0.0

# colours
var paint: Color
var accent := Color("d0521c")           ## tank shrouds and pinstripes
var frame_col := Color(0.035, 0.036, 0.04)
var cast_col := Color(0.48, 0.49, 0.5)
var black_cast := Color(0.05, 0.05, 0.055)
var rubber_col := Color(0.03, 0.03, 0.032)
var chrome_col := Color(0.82, 0.83, 0.85)
var steel_col := Color(0.55, 0.56, 0.58)


static func axle_y(d: VehicleData) -> float:
	return d.wheel_radius


## Bike side coordinates → local: f = forward (m), y = up, s = to the right.
static func V(f: float, y: float, s := 0.0) -> Vector3:
	return Vector3(s, y, -f)


func _build() -> void:
	paint = data.paint
	_body_mat = StandardMaterial3D.new()        # kept for VehicleLook's damage look (smoke position, wreck)
	_head_mat = _glow_mat(Color(1.0, 0.96, 0.88))
	_tail_mat = _glow_mat(Color(1.0, 0.04, 0.02))
	_amber_mat = _glow_mat(Color(1.0, 0.5, 0.05))
	_amber_mat.emission_energy_multiplier = 0.05       # indicators: off, but the lens still reads amber
	var with_fine := Greybox.use_realism() or OS.get_name() != "Android"
	var lamps := {"head": _head_mat, "tail": _tail_mat, "amber": _amber_mat}
	# --- the main body
	var k := PartKit.new(with_fine)
	k.custom_mats = lamps
	var key := "bike:%s:%s:" % [data.id, paint.to_html()]
	if not PartKit.cached(key + "body"):     # a second bike of the same model reuses the finished meshes
		_frame(k)
		_engine(k)
		_exhaust(k)
		_rear(k)
		_bodywork(k)
		_controls(k)
	k.commit(self, "Body", 160.0, key + "body")
	# --- the steering head, turning about the raked axis
	var half := data.wheelbase * 0.5
	var r := data.wheel_radius
	var axis_base := V(half, r) + V(-FORK_OFFSET * cos(deg_to_rad(RAKE_DEG)), -FORK_OFFSET * sin(deg_to_rad(RAKE_DEG)))
	var mount := Node3D.new()
	mount.name = "SteerAxis"
	mount.position = axis_base
	mount.rotation.x = deg_to_rad(RAKE_DEG)         # local Y = the steering axis (up and back)
	add_child(mount)
	_steer = Node3D.new()
	_steer.name = "Steer"
	mount.add_child(_steer)
	var to_steer := (mount.transform).affine_inverse()
	var kf := PartKit.new(with_fine)
	kf.custom_mats = lamps
	if not PartKit.cached(key + "front"):
		kf.push(to_steer)
		_front_end(kf)
		kf.pop()
	kf.commit(_steer, "Front", 160.0, key + "front")
	# --- wheels
	_front_spin = Node3D.new()
	_front_spin.name = "FrontWheel"
	_front_spin.position = to_steer * V(half, r)
	_front_spin.rotation.x = -deg_to_rad(RAKE_DEG)  # keep the wheel's own frame level
	_steer.add_child(_front_spin)
	var kw := PartKit.new(with_fine)
	if not PartKit.cached(key + "wheel_f"):
		_wheel(kw, true)
	kw.commit(_front_spin, "Wheel", 120.0, key + "wheel_f")
	_rear_spin = Node3D.new()
	_rear_spin.name = "RearWheel"
	_rear_spin.position = V(-half, r)
	add_child(_rear_spin)
	var kr := PartKit.new(with_fine)
	if not PartKit.cached(key + "wheel_r"):
		_wheel(kr, false)
	kr.commit(_rear_spin, "Wheel", 120.0, key + "wheel_r")
	_wheels = [_front_spin, _rear_spin]
	_dials = BikeDash.meter()
	_dials.transform = to_steer * BikeDash.meter_at(_bar_centre())
	_steer.add_child(_dials)
	# --- the headlight beam (Medium/High)
	if Greybox.use_realism():
		var s := SpotLight3D.new()
		s.light_color = Color(1.0, 0.96, 0.9)
		s.spot_range = LIGHT_RANGE
		s.spot_angle = 26.0
		s.spot_attenuation = 1.2
		s.light_energy = 3.0
		s.shadow_enabled = false
		s.position = to_steer * V(0.62, 0.93)
		s.rotation.x = -deg_to_rad(RAKE_DEG) - deg_to_rad(5.0)
		_steer.add_child(s)
		_beams.append(s)
	set_engine(false)


func set_engine(on: bool) -> void:
	super.set_engine(on)
	_head_mat.emission_energy_multiplier = 4.0 if on else 0.0


# ======================================================================================================== wheels

## One wheel around its own axle (x axis). Front: 100/80-17 with a 276 mm disc on the left; rear: 130/70-17 with a
## 220 mm disc on the right and the 42-tooth sprocket on the left.
func _wheel(k: PartKit, front: bool) -> void:
	var r := data.wheel_radius
	var w := 0.1 if front else 0.13
	var rim_r := 0.216                         # 17 inch
	var ax := Vector3.RIGHT
	var hw := w * 0.5
	# sidewall bulge and bead
	var tyre := PackedVector2Array([Vector2(rim_r + 0.004, -hw * 0.72), Vector2(rim_r + 0.03, -hw * 0.98),
		Vector2(r - 0.045, -hw * 1.0), Vector2(r - 0.016, -hw * 0.86), Vector2(r - 0.004, -hw * 0.55),
		Vector2(r, -hw * 0.2), Vector2(r, hw * 0.2), Vector2(r - 0.004, hw * 0.55), Vector2(r - 0.016, hw * 0.86),
		Vector2(r - 0.045, hw * 1.0), Vector2(rim_r + 0.03, hw * 0.98), Vector2(rim_r + 0.004, hw * 0.72)])
	k.lathe("rubber", rubber_col, Vector3.ZERO, ax, tyre, 48, 0.0, false)
	# tread grooves: angled slashes alternating left and right of the centre, dark and slightly sunk
	k.fine = true
	var n_slash := 28
	for i in n_slash:
		var a0 := TAU * i / n_slash
		var sgn := 1.0 if i % 2 == 0 else -1.0
		var pts := PackedVector3Array()
		for j in 4:
			var t := j / 3.0
			var ang := a0 + t * 0.12
			var x := sgn * lerpf(hw * 0.08, hw * 0.72, t)
			var rr := r - 0.0015 - 0.006 * t * t
			pts.append(Vector3(x, cos(ang) * rr, sin(ang) * rr))
		k.tube("rubber", Color(0.008, 0.008, 0.009), pts, 0.0035, 4, false)
	# sidewall lettering band (a raised ring) and the rim-protector line
	k.torus("rubber", Color(0.045, 0.045, 0.048), Vector3(hw * 0.97, 0, 0), ax, r - 0.05, 0.003, 40, 4)
	k.torus("rubber", Color(0.045, 0.045, 0.048), Vector3(-hw * 0.97, 0, 0), ax, r - 0.05, 0.003, 40, 4)
	k.fine = false
	# rim: a channel with a machined lip on each side
	var lip := Color(0.75, 0.76, 0.78)
	var rim_body := black_cast
	k.lathe("metal_bright", lip, Vector3(-hw * 0.8, 0, 0), ax, PackedVector2Array([Vector2(rim_r - 0.012, 0.0),
		Vector2(rim_r + 0.008, 0.0), Vector2(rim_r + 0.01, 0.006), Vector2(rim_r - 0.012, 0.008), Vector2(rim_r - 0.012, 0.0)]), 48, 0.0, false)
	k.lathe("metal_bright", lip, Vector3(hw * 0.8 - 0.008, 0, 0), ax, PackedVector2Array([Vector2(rim_r - 0.012, 0.0),
		Vector2(rim_r + 0.01, 0.002), Vector2(rim_r + 0.008, 0.008), Vector2(rim_r - 0.012, 0.008), Vector2(rim_r - 0.012, 0.0)]), 48, 0.0, false)
	k.lathe("paint", rim_body, Vector3(-hw * 0.8 + 0.008, 0, 0), ax, PackedVector2Array([Vector2(rim_r - 0.012, 0.0),
		Vector2(rim_r - 0.03, hw * 0.4), Vector2(rim_r - 0.03, hw * 1.2), Vector2(rim_r - 0.012, hw * 1.6 - 0.016)]), 40, 0.0,
		false)
	# pinstripe on the rim lip (accent)
	k.fine = true
	k.torus("paint", accent, Vector3(hw * 0.78, 0, 0), ax, rim_r - 0.016, 0.0018, 48, 4)
	k.torus("paint", accent, Vector3(-hw * 0.78, 0, 0), ax, rim_r - 0.016, 0.0018, 48, 4)
	k.fine = false
	# hub
	var hub_l := hw * 0.9
	k.lathe("cast", black_cast, Vector3(-hub_l, 0, 0), ax, PackedVector2Array([Vector2(0.028, 0.0), Vector2(0.05, 0.01),
		Vector2(0.055, hub_l * 0.6), Vector2(0.048, hub_l), Vector2(0.055, hub_l * 1.4), Vector2(0.05, hub_l * 2.0 - 0.01),
		Vector2(0.028, hub_l * 2.0)]), 20)
	# five twin spokes, each pair splitting from the hub into a Y at the rim
	for i in 5:
		var a := TAU * i / 5.0 + 0.2
		for side: float in [-1.0, 1.0]:
			var spread := 0.11 * side
			var x0 := 0.0
			var pts := PackedVector3Array([
				Vector3(x0 + side * 0.012, sin(a) * 0.05, cos(a) * 0.05),
				Vector3(x0 + side * 0.01, sin(a + spread * 0.3) * 0.11, cos(a + spread * 0.3) * 0.11),
				Vector3(x0 + side * 0.004, sin(a + spread) * (rim_r - 0.028), cos(a + spread) * (rim_r - 0.028))])
			k.loft("paint", rim_body, pts, [Vector4(0.011, 0.007, 0.6, 0), Vector4(0.009, 0.006, 0.6, 0),
				Vector4(0.007, 0.006, 0.6, 0)], Vector3.RIGHT, 8)
			# machined face on each spoke (catches the light like a real cut rim)
			k.fine = true
			var mpts := PackedVector3Array()
			for p in pts:
				mpts.append(p + Vector3(0.0068 * signf(p.x if absf(p.x) > 0.0001 else side), 0, 0))
			k.loft("metal_bright", lip, mpts, [Vector4(0.0012, 0.005, 0.8, 0), Vector4(0.0012, 0.0045, 0.8, 0),
				Vector4(0.0012, 0.004, 0.8, 0)], Vector3.RIGHT, 6)
			k.fine = false
	# axle and nuts, valve stem
	k.cyl("metal", steel_col, Vector3(-hw * 1.3, 0, 0), Vector3(hw * 1.3, 0, 0), 0.008, -1.0, 10)
	for s: float in [-1.0, 1.0]:
		k.bolt(Vector3(s * hw * 1.3, 0, 0), Vector3(s, 0, 0), 0.011, steel_col)
	k.fine = true
	k.cyl("rubber", rubber_col, Vector3(0.0, 0, rim_r - 0.03), Vector3(0.012, 0, rim_r - 0.05), 0.003, 0.0035, 6)
	k.cyl("metal_bright", Color(0.7, 0.7, 0.72), Vector3(0.012, 0, rim_r - 0.05), Vector3(0.016, 0, rim_r - 0.058),
		0.0028, -1.0, 6)
	k.fine = false
	# brake disc: a wave-cut rotor on a carrier, with drilled holes (close-up)
	var disc_r := 0.138 if front else 0.11
	var dx := -hw * 0.75 if front else hw * 0.75
	var ds := -1.0 if front else 1.0
	k.annulus("metal", Color(0.6, 0.61, 0.62), Vector3(dx, 0, 0), Vector3.RIGHT, disc_r - 0.034, disc_r, 0.005, 72, 18,
		0.006)
	# carrier: a five-armed star from the hub to the rotor's inner edge
	var star := PackedVector2Array()
	for i in 20:
		var a := TAU * i / 20.0
		var rr := (disc_r - 0.026) if i % 4 == 0 or i % 4 == 1 else 0.06
		star.append(Vector2(cos(a) * rr, sin(a) * rr))
	k.plate("cast", black_cast, Vector3(dx - ds * 0.004, 0, 0), Vector3(0, 0, 1), Vector3(0, 1, 0), star, 0.006)
	for i in 5:
		var a := TAU * i / 5.0 + 0.16
		k.bolt(Vector3(dx + ds * 0.003, sin(a) * (disc_r - 0.036), cos(a) * (disc_r - 0.036)), Vector3(ds, 0, 0), 0.005)
	k.fine = true
	for i in 30:
		var a := TAU * i / 30.0
		var rr := disc_r - 0.016 - (0.007 if i % 2 == 0 else 0.0)
		k.cyl("metal_dark", Color(0.02, 0.02, 0.02), Vector3(dx + ds * 0.0026, sin(a) * rr, cos(a) * rr),
			Vector3(dx + ds * 0.0032, sin(a) * rr, cos(a) * rr), 0.0028, -1.0, 6)
	k.fine = false
	if not front:
		_sprocket(k, Vector3(-hw * 0.85, 0, 0), 0.1, 42)


## A sprocket: a toothed plate with lightening holes, bolted to the hub.
func _sprocket(k: PartKit, c: Vector3, r: float, teeth: int) -> void:
	var outline := PackedVector2Array()
	for i in teeth:
		var a0 := TAU * i / teeth
		var a1 := TAU * (i + 0.35) / teeth
		var a2 := TAU * (i + 0.5) / teeth
		var a3 := TAU * (i + 0.85) / teeth
		outline.append(Vector2(cos(a0), sin(a0)) * (r - 0.006))
		outline.append(Vector2(cos(a1), sin(a1)) * (r + 0.004))
		outline.append(Vector2(cos(a2), sin(a2)) * (r + 0.004))
		outline.append(Vector2(cos(a3), sin(a3)) * (r - 0.006))
	k.plate("metal", Color(0.42, 0.42, 0.44), c, Vector3(0, 0, 1), Vector3(0, 1, 0), outline, 0.005)
	k.fine = true
	for i in 6:
		var a := TAU * i / 6.0
		k.cyl("metal_dark", Color(0.02, 0.02, 0.02), c + Vector3(-0.0026, sin(a) * r * 0.62, cos(a) * r * 0.62),
			c + Vector3(-0.0032, sin(a) * r * 0.62, cos(a) * r * 0.62), r * 0.17, -1.0, 10)
		k.bolt(c + Vector3(-0.003, sin(a + 0.5) * r * 0.4, cos(a + 0.5) * r * 0.4), Vector3(-1, 0, 0), 0.005)
	k.fine = false


# ===================================================================================================== front end

## Point on the fork line: t metres up the fork from the axle, s to the side.
func _fork(t: float, s := 0.0) -> Vector3:
	var half := data.wheelbase * 0.5
	var r := data.wheel_radius
	var rk := deg_to_rad(RAKE_DEG)
	return V(half - sin(rk) * t, r + cos(rk) * t, s)


## The middle of the handlebar.
func _bar_centre() -> Vector3:
	var rk := deg_to_rad(RAKE_DEG)
	return _fork(0.86, 0.0) + Vector3(0, sin(rk), -cos(rk)) * -0.045


static func _flat(n: int, v: Vector4) -> Array:
	var out := []
	out.resize(n)
	out.fill(v)
	return out


## `n` loft sections `thick` through, their half-height running through `heights`.
static func _taper(n: int, thick: float, heights: Array) -> Array:
	var out := []
	for i in n:
		var t := i / float(n - 1) * (heights.size() - 1)
		var j := mini(int(t), heights.size() - 2)
		out.append(Vector4(thick, lerpf(heights[j], heights[j + 1], t - j), 0.5, 0.0))
	return out


func _front_end(k: PartKit) -> void:
	var rk := deg_to_rad(RAKE_DEG)
	var up := Vector3(0, cos(rk), sin(rk))        # along the fork, in bike space (forward = −z)
	var fwd := Vector3(0, sin(rk), -cos(rk))      # at right angles to the fork, pointing forward
	var gap := 0.085                              # fork leg spacing from the centre
	for s: float in [-1.0, 1.0]:
		# slider (cast), axle boss, pinch bolts
		k.lathe("cast", black_cast, _fork(-0.025, s * gap), up, PackedVector2Array([Vector2(0.0, 0.0),
			Vector2(0.024, 0.004), Vector2(0.027, 0.03), Vector2(0.026, 0.42), Vector2(0.03, 0.43), Vector2(0.03, 0.455),
			Vector2(0.0, 0.455)]), 16)
		k.blob("cast", black_cast, _fork(0.0, s * gap) + Vector3(0, 0, 0.012), Vector3(0.028, 0.03, 0.035),
			Basis(Vector3.RIGHT, rk), 0.4, 12, 8)
		for j in 2:
			k.bolt(_fork(0.012 + j * 0.022, s * (gap + 0.027)) + fwd * -0.02, Vector3(s, 0, 0), 0.0045)
		# dust seal (rubber), chromed stanchion, fork cap
		k.lathe("rubber", rubber_col, _fork(0.426, s * gap), up, PackedVector2Array([Vector2(0.03, 0.0),
			Vector2(0.0305, 0.012), Vector2(0.026, 0.022), Vector2(0.0205, 0.034)]), 16)
		k.cyl("chrome", chrome_col, _fork(0.42, s * gap), _fork(0.80, s * gap), 0.0195, -1.0, 16, false)
		k.lathe("metal_dark", Color(0.12, 0.12, 0.13), _fork(0.80, s * gap), up, PackedVector2Array([
			Vector2(0.02, 0.0), Vector2(0.02, 0.012), Vector2(0.012, 0.016), Vector2(0.0, 0.016)]), 12)
		k.bolt(_fork(0.816, s * gap), up, 0.006)
	# triple clamps: plates at right angles to the steering axis, pinching both legs and the stem
	for t: float in [0.6, 0.77]:
		var thick := 0.022 if t < 0.7 else 0.016
		var outline := PackedVector2Array()
		for i in 24:
			var a := TAU * i / 24.0
			var x := cos(a) * (gap + 0.03)
			var y := sin(a) * 0.035 - 0.025
			outline.append(Vector2(x, y))
		k.plate("cast", black_cast if t < 0.7 else Color(0.34, 0.35, 0.36), _fork(t, 0.0) - fwd * 0.0, Vector3.RIGHT,
			fwd, outline, thick)
		for s: float in [-1.0, 1.0]:
			k.bolt(_fork(t, s * (gap + 0.03)) + fwd * -0.005, Vector3(s, 0, 0), 0.004)
	k.bolt(_fork(0.785, 0.0) + fwd * -0.035, up, 0.012)     # the big stem nut
	# handlebar: a tapered bar on two risers, swept back
	var bar_c := _bar_centre()
	for s: float in [-1.0, 1.0]:
		k.lathe("cast", Color(0.3, 0.31, 0.32), _fork(0.77, s * 0.032) + fwd * -0.04, up, PackedVector2Array([
			Vector2(0.014, 0.0), Vector2(0.012, 0.08), Vector2(0.0, 0.085)]), 10)
	var bar := PackedVector3Array()
	var bar_r := PackedFloat32Array()
	for i in 13:
		var x := lerpf(-0.36, 0.36, i / 12.0)
		var bend := absf(x) ** 2.0
		bar.append(bar_c + Vector3(x, -0.02 + bend * 0.25, 0.02 + bend * 0.6))
		bar_r.append(0.0145 if absf(x) < 0.12 else 0.011)
	k.tube("metal_dark", Color(0.06, 0.06, 0.065), bar, bar_r, 12)
	k.blob("cast", Color(0.3, 0.31, 0.32), bar_c + Vector3(0, -0.005, 0.0), Vector3(0.05, 0.022, 0.024), Basis(), 0.35)
	for s: float in [-1.0, 1.0]:
		k.bolt(bar_c + Vector3(s * 0.03, 0.022, 0.0), Vector3.UP, 0.004)
	# grips (ribbed rubber) and bar-end weights; throttle housing right, switch pods both sides
	for s: float in [-1.0, 1.0]:
		var g0 := bar_c + Vector3(s * 0.235, -0.02 + 0.235 ** 2 * 0.25, 0.02 + 0.235 ** 2 * 0.6)
		var g1 := bar_c + Vector3(s * 0.355, -0.02 + 0.355 ** 2 * 0.25, 0.02 + 0.355 ** 2 * 0.6)
		var gd := (g1 - g0).normalized()
		var rib := PackedVector2Array()
		for i in 25:
			var t := i / 24.0
			rib.append(Vector2(0.017 + (0.0018 if i % 2 == 0 else 0.0) + 0.002 * sin(t * PI), t * g0.distance_to(g1)))
		rib.insert(0, Vector2(0.0, 0.0))
		rib.append(Vector2(0.0, g0.distance_to(g1)))
		k.lathe("rubber", Color(0.04, 0.04, 0.042), g0, gd, rib, 14)
		k.lathe("metal_bright", Color(0.7, 0.7, 0.72), g1, gd, PackedVector2Array([Vector2(0.019, 0.0),
			Vector2(0.02, 0.012), Vector2(0.017, 0.02), Vector2(0.0, 0.022)]), 14)
	BikeDash.build(k, bar_c, _fork(0.778, 0.0) + fwd * 0.028, up)      # everything else the rider sees (D-3003)
	# brake hose down the left leg to the caliper
	var cal := _fork(0.1, -gap) + fwd * -0.055
	k.fine = true
	k.tube("rubber", Color(0.02, 0.02, 0.022), PartKit.smooth(PackedVector3Array([bar_c + Vector3(0.03, -0.13, -0.12), _fork(0.56, -0.02) + fwd * 0.04,
		_fork(0.35, -gap - 0.03) + fwd * -0.01, cal + Vector3(-0.02, 0.03, 0.0)])), 0.0045, 6, false)
	k.fine = false
	# twin-piston caliper behind the left leg, gripping the disc
	k.blob("cast", Color(0.12, 0.12, 0.13), cal, Vector3(0.022, 0.045, 0.03), Basis(Vector3.RIGHT, rk), 0.3)
	k.blob("cast", accent.darkened(0.1), cal + Vector3(-0.022, 0, 0), Vector3(0.004, 0.032, 0.018),
		Basis(Vector3.RIGHT, rk), 0.4)
	k.fine = true
	for j in 2:
		k.bolt(cal + up * (j * 0.06 - 0.03) + Vector3(-0.02, 0, 0.02), Vector3(-1, 0, 0), 0.0045)
	k.fine = false
	# front mudguard: a lofted arc over the tyre, held by the sliders
	var half := data.wheelbase * 0.5
	var r := data.wheel_radius
	var arc := PackedVector3Array()
	var secs := []
	for i in 11:
		var a := lerpf(-0.95, 0.55, i / 10.0)   # from behind the fork to the front
		arc.append(V(half + sin(a) * (r + 0.035), r + cos(a) * (r + 0.035)))
		var taper := 1.0 - absf(i - 5.0) / 12.0
		secs.append(Vector4(0.066 * taper, 0.007, 0.55, 0.0))
	k.loft("paint", paint, arc, secs, Vector3.RIGHT, 14)
	for s: float in [-1.0, 1.0]:                        # its stays to the fork legs
		k.tube("metal_dark", frame_col, PackedVector3Array([_fork(0.34, s * gap), arc[3] + Vector3(s * 0.052, -0.002, 0)]), 0.0055, 6)
		k.tube("metal_dark", frame_col, PackedVector3Array([_fork(0.12, s * (gap + 0.02)) + fwd * -0.02, arc[1] + Vector3(s * 0.045, 0, 0)]), 0.004, 6)
	k.fine = true
	var stripe := PackedVector3Array()
	var ss := []
	for i in 11:
		stripe.append(arc[i] + (arc[i] - V(half, r)).normalized() * 0.0062)
		ss.append(Vector4(0.008, 0.0008, 0.8, 0.0))
	k.loft("paint", accent, stripe, ss, Vector3.RIGHT, 6)
	k.fine = false
	# headlight: a sharp nacelle in body colour, an LED lens with two strips, and a small tinted screen above
	var hl := _fork(0.66, 0.0) + fwd * 0.085
	k.blob("paint", paint, hl + fwd * -0.02, Vector3(0.11, 0.085, 0.07), Basis(Vector3.RIGHT, rk * 0.6), 0.32)
	k.blob("polymer", Color(0.03, 0.03, 0.035), hl + fwd * 0.03, Vector3(0.095, 0.07, 0.03),
		Basis(Vector3.RIGHT, rk * 0.6), 0.35)
	k.blob("glass", Color(0.7, 0.75, 0.8, 0.5), hl + fwd * 0.052, Vector3(0.088, 0.062, 0.012),
		Basis(Vector3.RIGHT, rk * 0.6), 0.35)
	for s: float in [-1.0, 1.0]:
		k.blob("head", Color.WHITE, hl + fwd * 0.05 + Vector3(s * 0.04, 0.012, 0), Vector3(0.03, 0.018, 0.006),
			Basis(Vector3.RIGHT, rk * 0.6), 0.3, 10, 6)
	k.blob("head", Color.WHITE, hl + fwd * 0.05 + Vector3(0, -0.032, 0), Vector3(0.07, 0.005, 0.005),
		Basis(Vector3.RIGHT, rk * 0.6), 0.3, 10, 6)
	var scr := PackedVector2Array([Vector2(-0.09, 0.0), Vector2(0.09, 0.0), Vector2(0.075, 0.13), Vector2(0.0, 0.15),
		Vector2(-0.075, 0.13)])
	k.plate("glass", Color(0.08, 0.1, 0.12, 0.65), hl + up * 0.07 + fwd * 0.02, Vector3.RIGHT,
		(up * 0.8 + fwd * -0.3).normalized(), scr, 0.004)
	# front indicators on short stalks
	for s: float in [-1.0, 1.0]:
		var ip := hl + Vector3(s * 0.1, 0.02, 0.02)
		k.cyl("rubber", rubber_col, ip, ip + Vector3(s * 0.06, 0, 0), 0.007, 0.006, 8)
		k.blob("amber", Color(1.0, 0.55, 0.1), ip + Vector3(s * 0.075, 0, -0.005), Vector3(0.018, 0.012, 0.02),
			Basis(), 0.5, 10, 6)
	# horn under the headlight
	k.lathe("metal_dark", Color(0.06, 0.06, 0.065), _fork(0.5, 0.0) + fwd * 0.04, fwd, PackedVector2Array([
		Vector2(0.032, 0.0), Vector2(0.032, 0.012), Vector2(0.01, 0.02), Vector2(0.0, 0.02)]), 16)


# ======================================================================================================== frame

func _frame(k: PartKit) -> void:
	var half := data.wheelbase * 0.5
	var r := data.wheel_radius
	var rk := deg_to_rad(RAKE_DEG)
	var head_lo := _fork(0.58, 0.0) + Vector3(0, -FORK_OFFSET * sin(rk), FORK_OFFSET * cos(rk))
	var head_hi := _fork(0.79, 0.0) + Vector3(0, -FORK_OFFSET * sin(rk), FORK_OFFSET * cos(rk))
	k.cyl("metal_dark", frame_col, head_lo, head_hi, 0.03, -1.0, 16)
	k.lathe("metal_bright", Color(0.5, 0.5, 0.52), head_hi, head_hi - head_lo, PackedVector2Array([
		Vector2(0.03, 0.0), Vector2(0.026, 0.008), Vector2(0.0, 0.01)]), 12)
	# twin spars from the head tube back over the engine to the swingarm pivot
	var pivot := V(-0.12, 0.42)
	for s: float in [-1.0, 1.0]:
		k.tube("metal_dark", frame_col, PackedVector3Array([head_hi + Vector3(s * 0.02, -0.01, 0.01),
			V(0.2, 0.92, s * 0.075), V(-0.02, 0.83, s * 0.11), V(-0.1, 0.7, s * 0.11), pivot + Vector3(s * 0.11, 0.06, 0)]),
			0.017, 10)
		# seat rails and the rear subframe
		k.tube("metal_dark", frame_col, PackedVector3Array([V(-0.03, 0.83, s * 0.1), V(-0.45, 0.86, s * 0.085),
			V(-0.78, 0.9, s * 0.06)]), 0.011, 8)
		k.tube("metal_dark", frame_col, PackedVector3Array([V(-0.1, 0.62, s * 0.11), V(-0.38, 0.75, s * 0.095),
			V(-0.55, 0.86, s * 0.085)]), 0.01, 8)
		# swingarm pivot plates
		# a forging round the pivot, waisted where it meets the spar, with a drilled boss
		var spine := PackedVector3Array()
		for q: Vector2 in [Vector2(-0.01, -0.075), Vector2(0.0, -0.03), Vector2(0.002, 0.02), Vector2(-0.012, 0.09), Vector2(-0.02, 0.16)]:
			spine.append(pivot + Vector3(s * 0.116, q.y, q.x))
		k.loft("cast", Color(0.075, 0.075, 0.08), PartKit.smooth(spine, 3), _taper(13, 0.0065, [0.03, 0.058, 0.055, 0.036, 0.024]), Vector3.RIGHT, 14)
		k.lathe("cast", Color(0.16, 0.16, 0.17), pivot + Vector3(s * 0.118, 0, 0), Vector3(s, 0, 0), PackedVector2Array([Vector2(0.03, 0.0), Vector2(0.03, 0.007), Vector2(0.024, 0.0105), Vector2(0.0, 0.0105)]), 20)
		k.bolt(pivot + Vector3(s * 0.128, 0, 0), Vector3(s, 0, 0), 0.0105)
		k.bolt(pivot + Vector3(s * 0.122, -0.055, 0.008), Vector3(s, 0, 0), 0.0055)
		k.bolt(pivot + Vector3(s * 0.122, 0.085, -0.012), Vector3(s, 0, 0), 0.0055)
	# the down tube and the cradle under the engine
	k.tube("metal_dark", frame_col, PackedVector3Array([head_lo + Vector3(0, 0.02, -0.01), V(0.3, 0.6),
		V(0.24, 0.3), V(0.1, 0.18), V(-0.08, 0.2), pivot + Vector3(0, -0.05, 0)]), 0.02, 10)
	k.fine = true
	for p: Vector3 in [V(0.235, 0.3, 0.02), V(-0.02, 0.2, 0.02)]:
		k.bolt(p, Vector3.RIGHT, 0.005)
	k.fine = false


# ======================================================================================================= engine

func _engine(k: PartKit) -> void:
	var case_c := V(0.02, 0.37)
	# D-1525: the crankcase in its real parts: a round drum round the crank under the cylinder, the lower, longer
	# gearbox behind it and a shallow sump; split left and right down the middle, so the parting line is a thin lip
	# round its edge (front, top and underneath), not a stripe along its side. It was one rounded box.
	var cast := Color(0.2, 0.2, 0.21)
	k.blob("cast", cast, V(0.07, 0.37), Vector3(0.13, 0.13, 0.135), Basis(), 0.62)        # round the crank
	k.blob("cast", cast, V(-0.1, 0.355), Vector3(0.125, 0.105, 0.135), Basis(), 0.4)       # the gearbox
	k.blob("cast", cast, V(0.03, 0.27), Vector3(0.105, 0.05, 0.13), Basis(), 0.5)          # the sump
	k.fine = true
	var lip := PackedVector2Array()
	for i in 15:   # round the crank drum's front, from the cylinder's foot down to the sump
		var a := lerpf(1.25, -1.45, i / 14.0)
		lip.append(Vector2(0.07 + cos(a) * 0.137, 0.37 + sin(a) * 0.137))
	for q: Vector2 in [Vector2(0.06, 0.218), Vector2(-0.07, 0.218), Vector2(-0.2, 0.26), Vector2(-0.232, 0.33),
			Vector2(-0.225, 0.42), Vector2(-0.16, 0.463), Vector2(-0.02, 0.475)]:
		lip.append(q)   # under the sump, round the gearbox's back and over its top
	var c0 := Vector2(-0.03, 0.36)
	for i in lip.size():
		lip[i] = lip[i] - c0   # a few mm proud of the castings' edges, as a lip
	k.plate("cast", Color(0.14, 0.14, 0.15), V(c0.x, c0.y), Vector3(0, 0, -1), Vector3.UP, lip, 0.006)
	k.fine = false
	# clutch cover (right) and stator cover (left): domed, polished edges, ringed with bolts
	var cc := V(0.06, 0.36, 0.13)
	k.lathe("cast", Color(0.36, 0.37, 0.38), cc - Vector3(0.02, 0, 0), Vector3.RIGHT, PackedVector2Array([
		Vector2(0.11, 0.0), Vector2(0.11, 0.016), Vector2(0.1, 0.03), Vector2(0.075, 0.042), Vector2(0.0, 0.046)]), 28)
	k.torus("metal_bright", Color(0.75, 0.76, 0.78), cc + Vector3(0.0, 0, 0), Vector3.RIGHT, 0.1, 0.004, 28, 6)
	var sc := V(0.04, 0.36, -0.13)
	k.lathe("cast", Color(0.36, 0.37, 0.38), sc + Vector3(0.02, 0, 0), Vector3.LEFT, PackedVector2Array([
		Vector2(0.095, 0.0), Vector2(0.095, 0.014), Vector2(0.08, 0.034), Vector2(0.0, 0.04)]), 28)
	k.fine = true
	for i in 9:
		var a := TAU * i / 9.0
		k.bolt(cc + Vector3(0.016, sin(a) * 0.1, cos(a) * 0.1), Vector3.RIGHT, 0.004)
	for i in 8:
		var a := TAU * i / 8.0 + 0.2
		k.bolt(sc + Vector3(-0.012, sin(a) * 0.085, cos(a) * 0.085), Vector3.LEFT, 0.004)
	k.lathe("metal_bright", Color(0.7, 0.6, 0.3), cc + Vector3(0.024, 0.04, -0.05), Vector3.RIGHT, PackedVector2Array([
		Vector2(0.014, 0.0), Vector2(0.014, 0.008), Vector2(0.0, 0.01)]), 12)      # oil filler cap
	k.fine = false
	# sprocket cover on the left, over the front sprocket
	k.blob("polymer", Color(0.06, 0.06, 0.065), V(-0.1, 0.38, -0.12), Vector3(0.012, 0.05, 0.07), Basis(), 0.4)
	# cylinder, leaning forward: a core with 9 cooling fins, then the head with its own fins and a polished cover
	var lean := deg_to_rad(18.0)
	var cyl_axis := Vector3(0, cos(lean), -sin(lean))
	var base := V(0.08, 0.5)
	k.blob("cast", Color(0.2, 0.2, 0.21), base + cyl_axis * 0.09, Vector3(0.058, 0.1, 0.058),
		Basis(Vector3.RIGHT, lean), 0.4)
	var fin_basis := Basis(Vector3.RIGHT, lean)
	for i in 10:
		var t := 0.025 + i * 0.017
		var grow := 1.0 + 0.08 * sin(i * 0.5)
		k.blob("cast", Color(0.42, 0.43, 0.44), base + cyl_axis * t, Vector3(0.1 * grow, 0.0035, 0.088 * grow),
			fin_basis, 0.28, 16, 4)
	var head := base + cyl_axis * 0.21
	k.blob("cast", Color(0.22, 0.22, 0.23), head, Vector3(0.075, 0.05, 0.068), fin_basis, 0.35)
	for i in 4:
		k.blob("cast", Color(0.42, 0.43, 0.44), head + cyl_axis * (-0.034 + i * 0.017),
			Vector3(0.108, 0.003, 0.094), fin_basis, 0.28, 16, 4)
	k.blob("metal_bright", Color(0.78, 0.79, 0.8), head + cyl_axis * 0.055, Vector3(0.078, 0.024, 0.066), fin_basis, 0.35)
	k.fine = true
	for s: float in [-1.0, 1.0]:
		for f: float in [-1.0, 1.0]:
			k.bolt(head + cyl_axis * 0.078 + Vector3(s * 0.055, 0, f * 0.045), cyl_axis, 0.004)
	# spark-plug cap and lead
	var plug := head + Vector3(0.07, 0.0, 0.0)
	k.cyl("rubber", Color(0.02, 0.02, 0.022), plug, plug + Vector3(0.035, 0.02, 0.0), 0.011, 0.009, 10)
	k.tube("rubber", Color(0.02, 0.02, 0.022), PackedVector3Array([plug + Vector3(0.035, 0.02, 0.0),
		V(-0.05, 0.75, 0.08), V(0.02, 0.82, 0.05)]), 0.0035, 6, false)
	k.fine = false
	# throttle body and intake boot behind the cylinder, the air box under the seat
	var tb := head + Vector3(0, 0.01, 0.08)
	k.cyl("cast", Color(0.3, 0.3, 0.31), tb, tb + Vector3(0, 0.02, 0.07), 0.024, -1.0, 12)
	k.cyl("rubber", rubber_col, tb + Vector3(0, 0.02, 0.07), V(-0.26, 0.66), 0.026, 0.03, 12)
	k.blob("polymer", Color(0.05, 0.05, 0.055), V(-0.3, 0.7), Vector3(0.1, 0.07, 0.13), Basis(), 0.3)
	# sump guard
	k.plate("metal_dark", Color(0.08, 0.08, 0.09), V(0.02, 0.17), Vector3(0, 0, -1), Vector3.RIGHT,
		PackedVector2Array([Vector2(-0.14, -0.08), Vector2(0.16, -0.06), Vector2(0.2, 0.0), Vector2(0.16, 0.06),
			Vector2(-0.14, 0.08)]), 0.005)
	# oil cooler: a small finned block ahead of the engine, with lines
	var oc := V(0.27, 0.52)
	k.blob("metal_dark", Color(0.06, 0.06, 0.065), oc, Vector3(0.07, 0.04, 0.012), Basis(Vector3.RIGHT, 0.35), 0.2)
	k.fine = true
	for i in 7:
		k.box("metal", Color(0.3, 0.3, 0.32), oc + Vector3(0, -0.03 + i * 0.01, -0.013), Vector3(0.12, 0.0015, 0.006),
			Basis(Vector3.RIGHT, 0.35))
	for s: float in [-1.0, 1.0]:
		k.tube("rubber", Color(0.02, 0.02, 0.022), PackedVector3Array([oc + Vector3(s * 0.06, 0, 0.01),
			oc + Vector3(s * 0.08, -0.05, 0.06), case_c + Vector3(s * 0.08, 0.04, -0.12)]), 0.005, 6, false)
	k.fine = false


# ====================================================================================================== exhaust

func _exhaust(k: PartKit) -> void:
	var lean := deg_to_rad(18.0)
	var port := V(0.08, 0.5) + Vector3(0, cos(lean), -sin(lean)) * 0.19 + Vector3(0, 0, -0.075)
	var path := PackedVector3Array([port, port + Vector3(0.0, -0.05, -0.04), V(0.26, 0.36, 0.02),
		V(0.22, 0.2, 0.06), V(0.05, 0.14, 0.09), V(-0.15, 0.17, 0.12), V(-0.3, 0.26, 0.14)])
	# heat tint: straw → blue → grey along the header
	var tints := [Color(0.72, 0.58, 0.32), Color(0.55, 0.38, 0.32), Color(0.26, 0.28, 0.45), Color(0.32, 0.33, 0.38),
		Color(0.4, 0.4, 0.42), Color(0.42, 0.42, 0.44)]
	# D-1605: bent pipe, not straight pieces: one smooth run, its colour changing little by little along it
	var pipe := PartKit.smooth(path, 6)
	for i in range(0, pipe.size() - 1, 2):
		var at := float(i) / 6.0
		var tint: Color = (tints[int(at)] as Color).lerp(tints[mini(int(at) + 1, tints.size() - 1)], fmod(at, 1.0))
		k.tube("heat", tint, pipe.slice(maxi(i - 1, 0), i + 3), 0.019, 14, i == 0)   # one step of overlap, so no gaps in the bends
	k.lathe("metal", Color(0.4, 0.4, 0.42), port, (port - path[1]).normalized() * -1.0, PackedVector2Array([
		Vector2(0.03, -0.004), Vector2(0.03, 0.008), Vector2(0.0, 0.008)]), 12)        # port flange
	k.fine = true
	for s: float in [-1.0, 1.0]:
		k.bolt(port + Vector3(s * 0.03, 0.006, 0.0), Vector3(0, 0.3, -1), 0.005)
	k.fine = false
	# muffler: a lofted can rising to the rear, a matte heat shield over it, a machined end cap
	var m0 := V(-0.3, 0.26, 0.14)
	var m1 := V(-0.72, 0.46, 0.15)
	var can := PackedVector3Array()
	var secs := []
	for i in 7:
		var t := i / 6.0
		can.append(m0.lerp(m1, t))
		var w := lerpf(0.035, 0.055, sin(t * PI * 0.75))
		secs.append(Vector4(w * 0.85, w, 0.55, 0.0))
	k.loft("metal_dark", Color(0.09, 0.09, 0.1), can, secs, Vector3.RIGHT, 18)
	var dir := (m1 - m0).normalized()
	var over := Vector3.RIGHT.cross(dir).normalized() * -1.0
	var skin := func(t: float, a: float, off: float) -> Vector3:      # a point on the can's outer side, `off` proud of it
		var w := lerpf(0.035, 0.055, sin(t * PI * 0.75))
		return m0.lerp(m1, t) + Vector3.RIGHT * (PartKit._sp(cos(a), 0.55) * (w * 0.85 + off)) + over * (PartKit._sp(sin(a), 0.55) * (w + off))
	var shell := []
	for i in 9:
		var row := []
		for j in 9:
			row.append(skin.call(lerpf(0.13, 0.72, i / 8.0), lerpf(-0.95, 0.95, j / 8.0) * (0.75 + 0.25 * sin(i / 8.0 * PI)), 0.008))
		shell.append(row)
	k.grid("metal", Color(0.5, 0.51, 0.52), shell, false, false, func(p: Vector3) -> Vector3: return Vector3(1, 0, 0))
	k.fine = true
	for i in 5:
		for j: float in [-0.3, 0.3]:
			var a: Vector3 = skin.call(0.22 + i * 0.09, j - 0.17, 0.0086)
			var b: Vector3 = skin.call(0.25 + i * 0.09, j + 0.17, 0.0086)
			k.tube("metal_dark", Color(0.012, 0.012, 0.012), PackedVector3Array([a, b]), 0.0034, 6)
	for t: float in [0.16, 0.69]:
		k.bolt(skin.call(t, 0.0, 0.008), Vector3.RIGHT, 0.0045)
	k.fine = false
	k.lathe("metal_bright", Color(0.78, 0.78, 0.8), m1, dir, PackedVector2Array([Vector2(0.048, 0.0),
		Vector2(0.05, 0.02), Vector2(0.04, 0.03), Vector2(0.022, 0.032), Vector2(0.02, 0.022), Vector2(0.0, 0.02)]), 18)
	k.fine = true
	k.lathe("metal_dark", Color(0.01, 0.01, 0.01), m1 + dir * 0.031, dir, PackedVector2Array([Vector2(0.018, 0.0),
		Vector2(0.0, 0.0005)]), 14)
	for i in 3:
		k.bolt(m1 - dir * 0.002 + Vector3(0, sin(TAU * i / 3.0) * 0.04, cos(TAU * i / 3.0) * 0.04), dir, 0.004)
	k.fine = false
	# hanger bracket to the subframe
	var hang := m0.lerp(m1, 0.62)
	k.tube("metal_dark", frame_col, PackedVector3Array([hang + Vector3(-0.03, 0.04, 0), hang + Vector3(-0.05, 0.16, 0.0),
		V(-0.6, 0.86, 0.085)]), 0.008, 8)
	k.blob("rubber", rubber_col, hang + Vector3(-0.03, 0.045, 0), Vector3(0.012, 0.012, 0.02), Basis(), 0.5, 8, 6)


# ========================================================================================================= rear

func _rear(k: PartKit) -> void:
	var half := data.wheelbase * 0.5
	var r := data.wheel_radius
	var pivot := V(-0.12, 0.42)
	var axle := V(-half, r)
	# box-section swingarm, one arm each side, joined by a brace
	for s: float in [-1.0, 1.0]:
		var p0 := pivot + Vector3(s * 0.1, 0, 0)
		var p1 := axle + Vector3(s * 0.095, 0, 0)
		var mid := p0.lerp(p1, 0.5) + Vector3(0, 0.015, 0)
		k.loft("metal_dark", frame_col, PackedVector3Array([p0, mid, p1]), [Vector4(0.018, 0.035, 0.3, 0),
			Vector4(0.018, 0.032, 0.3, 0), Vector4(0.016, 0.022, 0.3, 0)], Vector3.RIGHT, 12)
		# chain adjuster: an end plate and a bolt
		k.box("metal_bright", Color(0.6, 0.6, 0.62), p1 + Vector3(s * 0.02, 0, -0.01), Vector3(0.004, 0.03, 0.05))
		k.bolt(p1 + Vector3(s * 0.022, 0, 0.04), Vector3(0, 0, 1), 0.005)
	k.cyl("metal_dark", frame_col, pivot.lerp(axle, 0.3) + Vector3(-0.1, 0.0, 0), pivot.lerp(axle, 0.3) + Vector3(0.1, 0, 0),
		0.016, -1.0, 10)
	# mono-shock: body, red spring, top and bottom mounts
	var sh0 := pivot.lerp(axle, 0.35) + Vector3(0, 0.04, 0)
	var sh1 := V(-0.24, 0.74)
	k.cyl("metal_dark", Color(0.1, 0.1, 0.11), sh0, sh1, 0.016, -1.0, 12)
	k.cyl("chrome", chrome_col, sh0, sh0.lerp(sh1, 0.45), 0.008, -1.0, 10)
	k.spring("paint", Color(0.75, 0.08, 0.05), sh0.lerp(sh1, 0.15), sh0.lerp(sh1, 0.85), 0.027, 0.0045, 6.5, 6)
	k.lathe("cast", Color(0.3, 0.3, 0.32), sh1, sh0 - sh1, PackedVector2Array([Vector2(0.032, 0.0),
		Vector2(0.032, 0.012), Vector2(0.0, 0.014)]), 14)
	k.bolt(sh0 + Vector3(0.02, 0, 0), Vector3.RIGHT, 0.006)
	k.bolt(sh1 + Vector3(0.02, 0, 0), Vector3.RIGHT, 0.006)
	# chain: top and bottom runs between the two sprockets, links in the close-up layer
	var fs := V(-0.1, 0.38, -0.1)
	var rs := axle + Vector3(-0.1, 0, 0)
	var runs := [[fs + Vector3(0, 0.045, 0), rs + Vector3(0, 0.1, 0)], [fs + Vector3(0, -0.045, 0), rs + Vector3(0, -0.1, 0)]]
	for run in runs:
		var a: Vector3 = run[0]
		var b: Vector3 = run[1]
		k.cyl("metal_dark", Color(0.12, 0.11, 0.1), a, b, 0.006, -1.0, 6, false)
		k.fine = true
		var n := int(a.distance_to(b) / 0.0127)
		for i in n:
			var p := a.lerp(b, (i + 0.5) / n)
			var d := (b - a).normalized()
			for s: float in [-1.0, 1.0]:
				k.box("metal", Color(0.36, 0.34, 0.32) if i % 2 == 0 else Color(0.22, 0.21, 0.2),
					p + Vector3(s * 0.006, 0, 0), Vector3(0.002, 0.009, 0.014), Basis.looking_at(d, Vector3.RIGHT))
		k.fine = false
	# chain guard over the top run
	var cg := PackedVector3Array([fs + Vector3(-0.005, 0.065, -0.05), (fs + rs) * 0.5 + Vector3(-0.005, 0.095, 0),
		rs + Vector3(-0.005, 0.13, 0.06)])
	k.loft("polymer", Color(0.04, 0.04, 0.045), cg, [Vector4(0.02, 0.006, 0.5, 0), Vector4(0.022, 0.006, 0.5, 0),
		Vector4(0.02, 0.006, 0.5, 0)], Vector3.RIGHT, 10)
	# hugger over the rear tyre
	var arc := PackedVector3Array()
	var secs := []
	for i in 7:
		var a := lerpf(-0.2, 1.05, i / 6.0)
		arc.append(V(-half + sin(a) * (r + 0.03), r + cos(a) * (r + 0.03)))
		secs.append(Vector4(0.075, 0.005, 0.6, 0))
	k.loft("polymer", Color(0.04, 0.04, 0.045), arc, secs, Vector3.RIGHT, 12)
	for s: float in [-1.0, 1.0]:
		k.tube("metal_dark", frame_col, PackedVector3Array([pivot.lerp(axle, 0.5) + Vector3(s * 0.1, 0.03, 0), arc[5] + Vector3(s * 0.07, 0, 0)]), 0.0055, 6)


# ==================================================================================================== bodywork

func _bodywork(k: PartKit) -> void:
	# fuel tank: lofted front to back, widest over the knees with recesses where the rider's knees go
	var tank := PackedVector3Array()
	var secs := []
	var st := [[0.36, 0.9, 0.1, 0.085], [0.3, 0.96, 0.15, 0.1], [0.2, 1.0, 0.18, 0.11], [0.1, 1.0, 0.175, 0.105],
		[0.0, 0.97, 0.15, 0.1], [-0.08, 0.93, 0.12, 0.085], [-0.13, 0.89, 0.1, 0.07]]
	for row in st:
		tank.append(V(row[0], row[1] - row[3]))
		secs.append(Vector4(row[2], row[3], 0.55, 0.0))
	k.loft("paint", paint, tank, secs, Vector3.RIGHT, 22)
	# knee recesses: darker rubber pads sunk into the tank's rear flanks
	for s: float in [-1.0, 1.0]:
		k.blob("rubber", Color(0.04, 0.04, 0.045), V(-0.02, 0.86, s * 0.13), Vector3(0.012, 0.05, 0.08),
			Basis(Vector3.UP, s * 0.15), 0.4)
		# accent shroud: a curved shell over the tank's lower front flank, with a dark air vent along it
		var sh := PackedVector3Array([V(0.37, 0.86, s * 0.12), V(0.3, 0.84, s * 0.165), V(0.2, 0.82, s * 0.185),
			V(0.1, 0.81, s * 0.18), V(0.03, 0.8, s * 0.155)])
		k.loft("paint", accent, sh, [Vector4(0.01, 0.035, 0.5, 0), Vector4(0.012, 0.06, 0.45, 0),
			Vector4(0.012, 0.065, 0.45, 0), Vector4(0.012, 0.05, 0.45, 0), Vector4(0.01, 0.025, 0.5, 0)],
			Vector3.RIGHT, 12)
		var vent := PackedVector3Array()
		for p in sh:
			vent.append(p + Vector3(s * 0.011, -0.012, 0))
		k.loft("polymer", Color(0.015, 0.015, 0.017), vent.slice(1, 4), [Vector4(0.003, 0.012, 0.5, 0),
			Vector4(0.003, 0.016, 0.5, 0), Vector4(0.003, 0.01, 0.5, 0)], Vector3.RIGHT, 8)
	# fuel cap: a ring screwed to the tank, a lid on its hinge, the lock under a small sliding cover
	var cap := V(0.17, 1.0)
	k.lathe("metal", Color(0.45, 0.46, 0.48), cap + Vector3(0, -0.003, 0), Vector3.UP, PackedVector2Array([Vector2(0.056, 0.0), Vector2(0.056, 0.006), Vector2(0.052, 0.009), Vector2(0.043, 0.009)]), 32, 0.0, false)
	k.lathe("metal_bright", Color(0.66, 0.67, 0.7), cap + Vector3(0, 0.003, 0), Vector3.UP, PackedVector2Array([Vector2(0.042, 0.0), Vector2(0.042, 0.007), Vector2(0.038, 0.0105), Vector2(0.022, 0.012), Vector2(0.0, 0.0125)]), 32)
	k.cyl("metal_dark", Color(0.12, 0.12, 0.125), cap + Vector3(-0.017, 0.01, -0.047), cap + Vector3(0.017, 0.01, -0.047), 0.0052, -1.0, 10)     # hinge
	k.blob("metal_dark", Color(0.1, 0.1, 0.105), cap + Vector3(0, 0.0155, 0.016), Vector3(0.0105, 0.003, 0.014), Basis(), 0.6, 14, 6)               # lock cover
	k.fine = true
	for i in 6:
		var a := TAU * i / 6.0 + PI / 6.0
		k.bolt(cap + Vector3(cos(a) * 0.0485, 0.006, sin(a) * 0.0485), Vector3.UP, 0.0026)
	# the pressed seam down the tank's spine, ahead of the cap and behind it
	for run: Array in [[[0.33, 0.938], [0.3, 0.961], [0.26, 0.984], [0.232, 0.995]], [[0.108, 1.001], [0.06, 0.991], [0.0, 0.971], [-0.04, 0.952]]]:
		var line := PackedVector3Array()
		for q: Array in run:
			line.append(V(q[0], q[1]))
		k.tube("paint", paint.darkened(0.45), PartKit.smooth(line, 4), 0.0016, 5, false)
	# where a belt buckle and knees rub: a ribbed rubber pad, and fine scratches in the lacquer round it
	for i in 5:
		k.blob("rubber", Color(0.03, 0.03, 0.032), V(-0.045 - i * 0.017, 0.9515 - i * 0.0085), Vector3(0.034 - absf(i - 1.5) * 0.004, 0.003, 0.0068), Basis(Vector3.RIGHT, 0.46), 0.5, 14, 5)
	k.fine = false
	# split seat: rider and pillion, leatherette with a stitched seam and a raised edge
	var seat := PackedVector3Array()
	var ss := []
	var rows := [[-0.1, 0.86, 0.12], [-0.2, 0.85, 0.135], [-0.32, 0.86, 0.13], [-0.42, 0.88, 0.115], [-0.47, 0.93, 0.1],
		[-0.6, 0.95, 0.095], [-0.74, 0.95, 0.08]]
	for row in rows:
		seat.append(V(row[0], row[1]))
		ss.append(Vector4(row[2], 0.035, 0.45, 0.0))
	k.loft("leather", Color(0.05, 0.05, 0.052), seat, ss, Vector3.RIGHT, 20)
	k.fine = true
	for s: float in [-1.0, 1.0]:
		var seam := PackedVector3Array()
		for row in rows:
			seam.append(V(row[0], row[1] + 0.03, s * row[2] * 0.62))
		k.tube("leather", Color(0.12, 0.12, 0.12), seam, 0.0018, 4, false)
	k.fine = false
	# side panels below the seat, and the tail cowl in body colour with an accent stripe
	for s: float in [-1.0, 1.0]:
		var sp := PackedVector3Array([V(-0.14, 0.76, s * 0.115), V(-0.24, 0.75, s * 0.125), V(-0.36, 0.76, s * 0.12),
			V(-0.46, 0.8, s * 0.105)])
		k.loft("paint", paint, sp, [Vector4(0.012, 0.04, 0.4, 0), Vector4(0.014, 0.065, 0.35, 0),
			Vector4(0.014, 0.06, 0.35, 0), Vector4(0.012, 0.035, 0.4, 0)], Vector3.RIGHT, 12)
		k.fine = true
		k.loft("paint", accent, PackedVector3Array([V(-0.17, 0.735, s * 0.1315), V(-0.24, 0.744, s * 0.1395), V(-0.36, 0.762, s * 0.1345), V(-0.42, 0.772, s * 0.1245)]),
			_flat(4, Vector4(0.0016, 0.0055, 0.6, 0)), Vector3.RIGHT, 6)
		k.fine = false
	var tail := PackedVector3Array()
	var ts := []
	for row in [[-0.45, 0.85, 0.12, 0.05], [-0.6, 0.87, 0.11, 0.05], [-0.75, 0.9, 0.085, 0.045], [-0.88, 0.94, 0.05, 0.03]]:
		tail.append(V(row[0], row[1]))
		ts.append(Vector4(row[2], row[3], 0.45, 0.0))
	k.loft("paint", paint, tail, ts, Vector3.RIGHT, 16)
	for s: float in [-1.0, 1.0]:
		k.plate("paint", accent, V(-0.66, 0.875, s * 0.108), Vector3(0, -0.12, -1).normalized(), Vector3.UP,
			PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.22, 0.03), Vector2(0.22, 0.04), Vector2(0.0, 0.014)]), 0.003)
	# LED tail lamp: a red lens with a bright strip; number-plate hugger with a light and the plate itself
	k.blob("tail", Color.WHITE, V(-0.89, 0.93), Vector3(0.045, 0.014, 0.008), Basis(), 0.35, 12, 6)
	k.blob("glass", Color(0.6, 0.05, 0.04, 0.75), V(-0.893, 0.93), Vector3(0.05, 0.02, 0.008), Basis(), 0.4)
	var plate_c := V(-0.97, 0.66)
	k.tube("metal_dark", frame_col, PackedVector3Array([V(-0.85, 0.88), V(-0.93, 0.8), plate_c + Vector3(0, 0.06, -0.01)]),
		0.01, 8)
	k.box("paint", Color(0.92, 0.92, 0.9), plate_c, Vector3(0.2, 0.1, 0.004), Basis(Vector3.RIGHT, -0.15))
	k.fine = true
	k.box("polymer", Color(0.02, 0.02, 0.02), plate_c + Vector3(0, 0.0, 0.003), Vector3(0.17, 0.035, 0.001),
		Basis(Vector3.RIGHT, -0.15))                              # the (fictional, unreadable) number band
	k.fine = false
	k.blob("polymer", Color(0.03, 0.03, 0.035), plate_c + Vector3(0, 0.06, 0.01), Vector3(0.03, 0.012, 0.015), Basis(), 0.4)
	for s: float in [-1.0, 1.0]:
		var ip := V(-0.922, 0.81, s * 0.06)
		k.cyl("rubber", rubber_col, V(-0.922, 0.81), ip + Vector3(s * 0.07, 0, 0), 0.0085, 0.006, 8)   # on the plate's stem
		k.blob("amber", Color(1.0, 0.55, 0.1), ip + Vector3(s * 0.085, 0, 0.004), Vector3(0.018, 0.012, 0.02), Basis(),
			0.5, 10, 6)
		# grab rail
		k.tube("cast", Color(0.08, 0.08, 0.09), PackedVector3Array([V(-0.5, 0.9, s * 0.13), V(-0.62, 0.95, s * 0.135),
			V(-0.74, 0.96, s * 0.1)]), 0.011, 8)


# ==================================================================================================== controls

func _controls(k: PartKit) -> void:
	for s: float in [-1.0, 1.0]:
		# rider peg on its hanger, with a rubber top; pillion peg further back and higher
		var hanger := V(-0.09, 0.33, s * 0.13)
		k.plate("cast", Color(0.25, 0.25, 0.27), hanger, Vector3(0, 0, -1), Vector3.UP, PackedVector2Array([
			Vector2(-0.05, -0.04), Vector2(0.06, -0.03), Vector2(0.03, 0.07), Vector2(-0.04, 0.06)]), 0.008)
		k.cyl("metal_dark", Color(0.1, 0.1, 0.11), hanger + Vector3(0, -0.02, 0), hanger + Vector3(s * 0.11, -0.03, 0),
			0.012, -1.0, 10)
		k.blob("rubber", Color(0.03, 0.03, 0.033), hanger + Vector3(s * 0.07, -0.015, 0), Vector3(0.04, 0.012, 0.016),
			Basis(), 0.4)
		var ph := V(-0.48, 0.48, s * 0.12)
		k.tube("cast", Color(0.08, 0.08, 0.09), PackedVector3Array([V(-0.42, 0.72, s * 0.1), V(-0.46, 0.58, s * 0.11),
			ph]), 0.012, 8)
		k.cyl("rubber", Color(0.03, 0.03, 0.033), ph, ph + Vector3(s * 0.09, 0, 0), 0.011, -1.0, 10)
	# gear lever (left) and brake pedal (right): forged arms on their pivots, not cut plates
	var arm := Color(0.16, 0.16, 0.17)
	for side: Array in [[-0.158, 0.33, [[-0.02, 0.335], [0.04, 0.338], [0.11, 0.356], [0.16, 0.37]]], [0.162, 0.3, [[-0.07, 0.31], [0.0, 0.296], [0.09, 0.283], [0.16, 0.282]]]]:
		var run := PackedVector3Array()
		for q: Array in side[2]:
			run.append(V(q[0], q[1], side[0]))
		run = PartKit.smooth(run, 4)
		var w := []
		for i in run.size():
			w.append(Vector4(0.0045, lerpf(0.0105, 0.0065, i / float(run.size())), 0.6, 0.0))
		k.loft("cast", arm, run, w, Vector3.RIGHT, 10)
		k.lathe("cast", arm, run[0] - Vector3(signf(side[0]) * 0.012, 0, 0), Vector3(signf(side[0]), 0, 0), PackedVector2Array([Vector2(0.016, 0.0), Vector2(0.016, 0.018), Vector2(0.0, 0.018)]), 14)
		k.bolt(run[0] + Vector3(signf(side[0]) * 0.006, 0, 0), Vector3(signf(side[0]), 0, 0), 0.005)
	k.cyl("rubber", rubber_col, V(0.16, 0.37, -0.155), V(0.16, 0.37, -0.205), 0.0095, -1.0, 12)
	k.blob("rubber", rubber_col, V(0.16, 0.29, 0.17), Vector3(0.025, 0.006, 0.02), Basis(), 0.3)
	# side stand, folded up along the frame (left)
	k.tube("metal_dark", Color(0.06, 0.06, 0.065), PackedVector3Array([V(0.04, 0.22, -0.1), V(-0.2, 0.2, -0.13),
		V(-0.32, 0.22, -0.14)]), 0.011, 8)
	k.blob("metal_dark", Color(0.06, 0.06, 0.065), V(-0.34, 0.22, -0.14), Vector3(0.03, 0.008, 0.02), Basis(), 0.3)


## D-1606: the rider leans to the bars with both palms on the grips (which turn with the fork) and the feet on the
## pegs; a pillion sits upright, hands on the thighs, feet on the rear pegs.
func seating(seat: int, _v: Vehicle) -> Dictionary:
	var s := data.seats[seat]
	# D-3004: upright, as people ride a 160 cc commuter. Leaning 17 degrees put the eyes straight above the bar, so in
	# first person there was no bike to see.
	var hips := s + Vector3(0, 0.07, 0.03 if seat == 0 else 0.0)
	var out := {"hips": hips, "recline": -0.06 if seat == 0 else 0.0, "feet": [], "hands": [],
		"grip": 1.0 if seat == 0 else 0.0, "bars": [Vector3(1, 0, -0.3), Vector3(-1, 0, -0.3)]}
	var bar_c := _bar_centre()
	var mount := _steer.get_parent() as Node3D
	var turned := mount.transform * _steer.transform * mount.transform.affine_inverse()
	for side: float in [-1.0, 1.0]:
		if seat == 0:
			out.hands.append(turned * (bar_c + Vector3(side * 0.3, -0.02 + 0.3 ** 2 * 0.25, 0.02 + 0.3 ** 2 * 0.6)))
			out.feet.append(V(-0.17, 0.41, side * 0.21))
		else:
			out.hands.append(hips + Vector3(side * 0.16, 0.12, -0.28))
			out.feet.append(V(-0.53, 0.57, side * 0.18))
	return out


## Wheels roll, the steering head turns about the raked axis, the bike leans into turns.
func animate(v: Vehicle, delta: float) -> void:
	_show_damage(v)
	var running := v.driver() != null or v.ambient
	if running != _engine_on:
		set_engine(running)
		if v.ambient:
			for b in _beams:
				b.visible = false
	if _engine_on:
		_tail_mat.emission_energy_multiplier = 4.0 if v.braking else 1.4
	_spin = fmod(_spin + v.speed / data.wheel_radius * delta, TAU)
	var kmh := absf(v.speed) * 3.6
	var gear := 0 if kmh < 1.0 else clampi(int(kmh / 24.0) + 1, 1, 5)       # five gears: the revs climb, drop at each change
	var want := 0.12 if gear == 0 else 0.2 + clampf((kmh - (gear - 1) * 24.0) / 30.0, 0.0, 1.0) * 0.62
	_revs = lerpf(_revs, want if _engine_on else 0.0, clampf(delta * 8.0, 0.0, 1.0))
	_km += absf(v.speed) * delta * 0.001
	_dials.set_instance_shader_parameter("kmh", kmh)
	_dials.set_instance_shader_parameter("revs", _revs)
	_dials.set_instance_shader_parameter("gear", float(gear))
	_dials.set_instance_shader_parameter("lit", 1.0 if _engine_on else 0.0)
	_dials.set_instance_shader_parameter("turn", signf(v.steer) if absf(v.steer) > 0.2 else 0.0)
	_dials.set_instance_shader_parameter("trip", _km)
	_steer.rotation.y = v.steer              # D-1606: into the turn (it pointed the other way)
	for c in _front_spin.get_children():
		(c as Node3D).rotation.x = -_spin
	for c in _rear_spin.get_children():
		(c as Node3D).rotation.x = -_spin
	var lat := v.speed * v.speed * tan(v.steer) / maxf(data.wheelbase, 0.5)
	var lean := clampf(lat * 0.035, -0.6, 0.6)
	var dip := 0.02 if v.braking and absf(v.speed) > 1.0 else 0.0
	_tilt = _tilt.lerp(Vector3(dip, 0, lean), clampf(delta * 6.0, 0.0, 1.0))
	rotation = Vector3(_tilt.x, 0, _tilt.z)
