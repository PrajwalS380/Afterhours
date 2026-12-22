class_name AutoDash
extends RefCounted
## The auto-rickshaw's cockpit as its driver sees it (D-3001): a padded dash with a meter pod (round speedometer, fuel
## gauge, warning lamps, all live), a mechanical fare meter with its flag, switches with bezels, key and choke, a bar
## with ribbed grips, levers and cables, a wiper with its motor, and the things a driver adds to their own auto:
## marigolds, a clip-on fan, a checked cloth, a picture card. Big shapes go in the main mesh, small ones close up.
## Coordinates as in AutoLook: V(forward, up, side).

const DARK := Color(0.05, 0.05, 0.053)
const PANEL := Color(0.17, 0.16, 0.14)
const CHROME := Color(0.82, 0.83, 0.85)
const STEEL := Color(0.34, 0.35, 0.37)
const POD := Vector3(0, 1.092, -1.012)                 ## the middle of the meter pod
const POD_TILT := 0.66                                 ## leans back to face the driver's eyes (1.40 m up, 0.4 m behind)
const FARE := Vector3(-0.45, 1.18, -0.95)
const WIPER := Vector2(0.14, 1.085)                     ## its pivot on the glass (across, up); auto_screen.gdshader knows it
const NEAR_M := 9.0
const ODO_KM := 48213.0

static var _meter_mat: ShaderMaterial
static var _screen_mat: ShaderMaterial


static func V(f: float, y: float, s := 0.0) -> Vector3:
	return Vector3(s, y, -f)


## How far forward the windscreen is at height `y`.
static func glass_f(y: float) -> float:
	return 1.17 - 0.3208 * (y - 1.05)


static func screen_material() -> ShaderMaterial:
	if _screen_mat == null:
		_screen_mat = ShaderMaterial.new()
		_screen_mat.shader = preload("res://game/art/shaders/auto_screen.gdshader")
		_screen_mat.set_shader_parameter("grain_tex", PartKit.grain_texture())
	return _screen_mat


static func pod_basis() -> Basis:
	return Basis(Vector3.RIGHT, -POD_TILT)


static func fare_basis() -> Basis:
	return Basis(Vector3.UP, 0.75) * Basis(Vector3.RIGHT, -0.3)


static func build(k: PartKit) -> void:
	_dash(k)
	_pod(k)
	_switches(k)
	_bar(k)
	_fare_meter(k)
	_wiper(k)
	_floor(k)
	for s: float in [-1.0, 1.0]:
		_mirror(k, s)
	_life(k)


## A point on the dash's sloping face: `t` 0 at the top edge … 1 at the lower edge, `s` across.
static func _slope(t: float, s: float) -> Vector3:
	return V(lerpf(1.112, 1.04, t) - 0.1 * (s / 0.6) * (s / 0.6), lerpf(1.066, 1.006, t), s)


const SLOPE_N := Vector3(0, 0.768, 0.64)


static func _dash(k: PartKit) -> void:
	var prof := PackedVector2Array([Vector2(1.165, 1.05), Vector2(1.15, 1.066), Vector2(1.125, 1.072), Vector2(1.112, 1.066),
		Vector2(1.04, 1.006), Vector2(1.03, 0.99), Vector2(1.034, 0.972), Vector2(1.05, 0.962)])
	var low := PackedVector2Array([Vector2(1.05, 0.962), Vector2(1.046, 0.93), Vector2(1.06, 0.87), Vector2(1.1, 0.8), Vector2(1.15, 0.76)])
	for part: Array in [["leather", DARK, prof], ["polymer", PANEL, low]]:
		var rows := []
		for i in 15:
			var s := lerpf(-0.47, 0.47, i / 14.0)
			var row := []
			for p: Vector2 in part[2]:
				row.append(V(p.x - 0.1 * (s / 0.6) * (s / 0.6), p.y, s))
			rows.append(row)
		k.grid(part[0], part[1], rows, false, false, func(p: Vector3) -> Vector3: return p - V(1.16, 0.9, p.x))
	var trim := PackedVector3Array()
	for i in 15:
		var s := lerpf(-0.47, 0.47, i / 14.0)
		trim.append(V(1.043 - 0.1 * (s / 0.6) * (s / 0.6), 0.964, s))
	k.tube("metal", Color(0.45, 0.45, 0.46), trim, 0.0035, 6)
	# an open parcel tray under the dash, either side of the column, with a rolled steel lip
	for side: float in [-1.0, 1.0]:
		k.box("polymer", Color(0.03, 0.03, 0.032), V(1.045, 0.9, side * 0.24), Vector3(0.26, 0.05, 0.012))
		k.tube("metal_dark", STEEL, PackedVector3Array([V(1.05, 0.93, side * 0.1), V(1.028, 0.872, side * 0.11), V(1.022, 0.872, side * 0.37), V(1.035, 0.93, side * 0.38)]), 0.005, 6)
	k.fine = true
	for i in 40:                                          # the pad's stitching
		var s := lerpf(-0.45, 0.45, i / 39.0)
		k.box("fabric", Color(0.45, 0.4, 0.3), _slope(0.03, s) + SLOPE_N * 0.001, Vector3(0.012, 0.0018, 0.0018))
	for side: float in [-1.0, 1.0]:
		for s: float in [0.15, 0.3, 0.44]:
			k.bolt(V(1.05 - 0.1 * (s / 0.6) * (s / 0.6), 0.945, side * s), Vector3.BACK, 0.004)
	k.fine = false


## The meter pod: a moulded shell with a peak, three chromed bezels, screws. The faces are `instruments()`.
static func _pod(k: PartKit) -> void:
	k.push(Transform3D(pod_basis(), POD))
	k.blob("polymer", DARK, Vector3.ZERO, Vector3(0.13, 0.064, 0.036), Basis(), 0.38, 28, 12)
	k.blob("polymer", Color(0.035, 0.035, 0.037), Vector3(0, 0.058, 0.03), Vector3(0.122, 0.009, 0.024), Basis(Vector3.RIGHT, 0.12), 0.4, 20, 8)   # the peak
	k.torus("chrome", CHROME, Vector3(0, -0.002, 0.038), Vector3.BACK, 0.0535, 0.0032, 40, 8)
	for x: float in [-0.09, 0.09]:
		k.torus("chrome", CHROME, Vector3(x, -0.006, 0.038), Vector3.BACK, 0.0275, 0.0024, 28, 8)
	k.fine = true
	for x: float in [-0.116, 0.116]:
		k.bolt(Vector3(x, 0.034, 0.034), Vector3.BACK, 0.003, Color(0.4, 0.4, 0.42))
	k.cyl("rubber", DARK, Vector3(0.04, -0.056, 0.03), Vector3(0.04, -0.061, 0.047), 0.004, 0.003, 8)          # the trip meter's reset
	k.fine = false
	k.pop()
	k.tube("rubber", DARK, PartKit.smooth(PackedVector3Array([POD + Vector3(0.03, -0.02, -0.03), V(1.09, 1.05, 0.03), V(1.12, 0.98, 0.04), V(1.14, 0.8, 0.03)])), 0.006, 6)


## Key with its ring on the right, switches and the horn on the left, the choke under the pad.
static func _switches(k: PartKit) -> void:
	var b := Basis(Vector3.RIGHT, -0.876)                  # +z out of the slope
	for i in 4:                                            # toggle switches: bezel, ball, bat
		var at := _slope(0.5, -0.165 - i * 0.05)
		k.push(Transform3D(b, at))
		k.box("metal_dark", Color(0.12, 0.12, 0.125), Vector3(0, 0, 0.001), Vector3(0.034, 0.05, 0.004))
		k.lathe("chrome", CHROME, Vector3(0, 0, 0.003), Vector3.BACK, PackedVector2Array([Vector2(0.0095, 0.0), Vector2(0.0095, 0.003), Vector2(0.007, 0.006), Vector2(0.004, 0.0065)]), 12)
		var up := 1.0 if i in [0, 2] else -1.0              # two are on
		k.tube("chrome", CHROME, PackedVector3Array([Vector3(0, 0, 0.006), Vector3(0, up * 0.006, 0.015), Vector3(0, up * 0.0105, 0.024)]), [0.0024, 0.003, 0.0042], 8)
		k.fine = true
		for y: float in [-0.02, 0.02]:
			k.cyl("metal_bright", CHROME, Vector3(0, y, 0.003), Vector3(0, y, 0.0045), 0.0026, -1.0, 8)
		k.blob("plastic_gloss", [Color(0.9, 0.85, 0.7), Color(0.9, 0.5, 0.05), Color(0.2, 0.7, 0.3), Color(0.3, 0.5, 0.9)][i], Vector3(0.0115, 0.0165, 0.0035), Vector3(0.0022, 0.0022, 0.0012), Basis(), 1.0, 8, 4)
		k.fine = false
		k.pop()
	# the ignition: a chromed barrel, the key in it, a ring with a second key and a brass tag hanging over the pad
	var kp := _slope(0.45, 0.19)
	k.push(Transform3D(b, kp))
	k.lathe("chrome", CHROME, Vector3.ZERO, Vector3.BACK, PackedVector2Array([Vector2(0.018, 0.0), Vector2(0.018, 0.004), Vector2(0.013, 0.008), Vector2(0.0, 0.008)]), 20)
	k.box("metal_bright", Color(0.75, 0.75, 0.72), Vector3(0, 0, 0.014), Vector3(0.0022, 0.009, 0.014))
	k.blob("polymer", Color(0.03, 0.03, 0.035), Vector3(0, 0, 0.031), Vector3(0.0032, 0.0125, 0.012), Basis(), 0.55, 12, 8)
	k.fine = true
	k.torus("chrome", CHROME, Vector3(0, -0.02, 0.036), Vector3.RIGHT, 0.0115, 0.0009, 20, 5)
	k.pop()
	k.box("metal_bright", Color(0.72, 0.55, 0.25), kp + Vector3(0.002, -0.016, 0.05), Vector3(0.018, 0.028, 0.0016), Basis(Vector3.UP, 0.4))
	k.box("metal_bright", Color(0.7, 0.7, 0.68), kp + Vector3(-0.006, -0.012, 0.047), Vector3(0.007, 0.03, 0.0016), Basis(Vector3.BACK, 0.3))
	k.fine = false
	# the choke: a pull knob on a chromed stem
	var ck := _slope(0.5, 0.255)
	k.cyl("chrome", CHROME, ck, ck + SLOPE_N * 0.02, 0.004, -1.0, 8)
	k.lathe("polymer", Color(0.02, 0.02, 0.022), ck + SLOPE_N * 0.018, SLOPE_N, PackedVector2Array([Vector2(0.006, 0.0), Vector2(0.013, 0.006), Vector2(0.0135, 0.012), Vector2(0.009, 0.0155), Vector2(0.0, 0.016)]), 16)


## The handlebar: bent tube, clamp, ribbed grips with end caps, switch housings, blade levers on pivots, cables.
## The grips stay exactly where the driver's hands are (AutoLook.seating, D-1606).
static func _bar(k: PartKit) -> void:
	var top := V(1.02, 1.0)
	k.cyl("metal_dark", DARK, V(1.16, 0.45), top, 0.024, -1.0, 14)
	k.lathe("rubber", DARK, V(1.07, 0.8), V(0.14, -0.55).normalized(), PackedVector2Array([Vector2(0.026, 0.0), Vector2(0.034, 0.02), Vector2(0.029, 0.035), Vector2(0.038, 0.05), Vector2(0.032, 0.065), Vector2(0.044, 0.085)]), 16)   # gaiter
	k.tube("metal_bright", CHROME, PartKit.smooth(PackedVector3Array([V(0.95, 1.02, -0.36), V(1.0, 1.03, -0.15), V(1.02, 1.03, 0.0), V(1.0, 1.03, 0.15), V(0.95, 1.02, 0.36)]), 4), 0.011, 10)
	k.blob("cast", STEEL, V(1.02, 1.025), Vector3(0.036, 0.018, 0.02), Basis(), 0.3)
	for s: float in [-1.0, 1.0]:
		var a := V(0.957, 1.02, s * 0.285)
		var e := V(0.93, 1.02, s * 0.425)
		var ax := (e - a).normalized()
		k.cyl("rubber", DARK, a, e, 0.0165, -1.0, 14)
		k.lathe("rubber", DARK, a, ax, PackedVector2Array([Vector2(0.016, -0.002), Vector2(0.0235, 0.0), Vector2(0.0235, 0.004), Vector2(0.016, 0.006)]), 16)
		k.lathe("chrome", CHROME, e, ax, PackedVector2Array([Vector2(0.0165, 0.0), Vector2(0.0165, 0.006), Vector2(0.01, 0.011), Vector2(0.0, 0.012)]), 14)
		k.fine = true
		for i in 14:
			k.torus("rubber", Color(0.03, 0.03, 0.032), a.lerp(e, 0.1 + i * 0.062), ax, 0.0165, 0.0016, 14, 4)
		k.fine = false
		# the switch housing (right: the twist throttle's drum), split by a seam with two screws
		var h := V(0.967, 1.023, s * 0.248)
		var hb := Basis(Vector3.UP, s * 0.2)
		k.blob("polymer", DARK, h, Vector3(0.026, 0.024, 0.023), hb, 0.4, 16, 10)
		# lever: pivot on the housing, a blade swept along in front of the fingers, a ball at its end
		var pv := h + Vector3(s * 0.006, 0.006, -0.03)
		k.blob("cast", STEEL, pv, Vector3(0.016, 0.011, 0.014), hb, 0.4, 12, 8)
		var blade := PartKit.smooth(PackedVector3Array([pv, pv + Vector3(s * 0.05, 0.0, -0.008), pv + Vector3(s * 0.11, -0.003, 0.004), pv + Vector3(s * 0.158, -0.004, 0.012)]), 4)
		var secs := []
		for i in blade.size():
			secs.append(Vector4(0.0095 - 0.003 * i / blade.size(), 0.0035, 0.5, 0.0))
		k.loft("metal_bright", Color(0.62, 0.63, 0.65), blade, secs, Vector3.UP, 10)
		k.blob("metal_bright", Color(0.62, 0.63, 0.65), blade[blade.size() - 1], Vector3(0.0085, 0.0085, 0.0085), Basis(), 1.0, 10, 8)
		k.tube("rubber", DARK, PartKit.smooth(PackedVector3Array([pv + Vector3(-s * 0.014, 0, 0), pv + Vector3(-s * 0.06, 0.012, -0.012), V(1.035, 1.015, s * 0.09), V(1.05, 0.93, s * 0.05), V(1.1, 0.72, s * 0.035)]), 5), 0.0042, 6)
		k.fine = true
		k.bolt(pv + Vector3(0, 0.011, 0), Vector3.UP, 0.0045)
		k.cyl("metal_bright", CHROME, pv + Vector3(-s * 0.012, 0, 0), pv + Vector3(-s * 0.03, 0.004, -0.004), 0.0062, -1.0, 8)     # the cable's adjuster
		k.box("polymer", Color(0.012, 0.012, 0.013), h, Vector3(0.0012, 0.05, 0.048), hb)                                     # the seam
		if s < 0.0:        # horn, dip switch and indicator slide, facing the thumb
			k.cyl("plastic_gloss", Color(0.62, 0.42, 0.05), h + hb * Vector3(0.01, -0.006, 0.021), h + hb * Vector3(0.01, -0.006, 0.027), 0.0062, -1.0, 12)
			k.box("plastic_gloss", Color(0.35, 0.36, 0.38), h + hb * Vector3(-0.009, 0.009, 0.023), Vector3(0.009, 0.007, 0.006), hb)
			k.box("plastic_gloss", Color(0.35, 0.36, 0.38), h + hb * Vector3(-0.009, -0.009, 0.023), Vector3(0.012, 0.005, 0.006), hb)
		else:
			k.blob("plastic_gloss", Color(0.7, 0.3, 0.04), h + hb * Vector3(-0.004, 0.004, 0.023), Vector3(0.007, 0.0045, 0.0035), hb, 0.4, 10, 6)     # engine stop
		k.fine = false


## The fare meter: a cast box on a bracket, a hooded display, a winding knob, a row of keys, and the "for hire" flag:
## a round-ended plate on a lever at the side.
static func _fare_meter(k: PartKit) -> void:
	k.tube("metal_dark", DARK, PartKit.smooth(PackedVector3Array([V(1.06, 1.0, -0.42), V(0.99, 1.03, -0.45), V(0.955, 1.13, -0.452)]), 5), 0.011, 8)
	k.push(Transform3D(fare_basis(), FARE))
	k.blob("cast", Color(0.17, 0.18, 0.18), Vector3.ZERO, Vector3(0.068, 0.052, 0.036), Basis(), 0.3, 24, 12)
	k.blob("polymer", DARK, Vector3(0, 0.014, 0.034), Vector3(0.058, 0.025, 0.007), Basis(), 0.25, 20, 8)            # the display's frame
	k.blob("polymer", DARK, Vector3(0, 0.041, 0.043), Vector3(0.058, 0.0032, 0.014), Basis(Vector3.RIGHT, 0.15), 0.3, 16, 6)   # and its hood
	k.tube("metal_bright", CHROME, PackedVector3Array([Vector3(-0.066, 0.0, 0.0), Vector3(-0.082, 0.004, 0.0), Vector3(-0.084, 0.06, 0.0)]), 0.0042, 8)
	var flag := PackedVector2Array()
	for i in 9:
		var a := lerpf(-PI / 2, PI / 2, i / 8.0)
		flag.append(Vector2(0.05 + cos(a) * 0.017, sin(a) * 0.017))
	flag.append(Vector2(0, 0.017))
	flag.append(Vector2(0, -0.017))
	k.plate("paint", Color(0.85, 0.62, 0.05), Vector3(-0.084, 0.075, 0.0), Vector3.RIGHT, Vector3.UP, flag, 0.003)
	k.lathe("metal_bright", CHROME, Vector3(0.066, -0.012, 0), Vector3.RIGHT, PackedVector2Array([Vector2(0.007, 0.0), Vector2(0.007, 0.006), Vector2(0.013, 0.008), Vector2(0.013, 0.017), Vector2(0.0, 0.018)]), 14)
	k.fine = true
	for i in 4:
		k.blob("plastic_gloss", Color(0.5, 0.51, 0.5) if i else Color(0.15, 0.5, 0.22), Vector3(-0.036 + i * 0.024, -0.029, 0.036), Vector3(0.0085, 0.0055, 0.003), Basis(), 0.4, 10, 6)
	for c: Vector2 in [Vector2(-0.058, 0.043), Vector2(0.058, 0.043), Vector2(-0.058, -0.043), Vector2(0.058, -0.043)]:
		k.bolt(Vector3(c.x, c.y, 0.031), Vector3.BACK, 0.003)
	k.cyl("metal", Color(0.45, 0.44, 0.4), Vector3(0.05, -0.029, 0.036), Vector3(0.05, -0.029, 0.041), 0.005, -1.0, 10)    # the inspector's lead seal
	k.fine = false
	k.pop()


## The wiper, parked low on the left so the road stays clear: motor inside, arm with its spring, a hinged blade.
static func _wiper(k: PartKit) -> void:
	var g := func(x: float, y: float, off: float) -> Vector3: return V(glass_f(y) + off, y, x)
	var pv: Vector3 = g.call(WIPER.x, WIPER.y, 0.012)
	k.blob("cast", STEEL, g.call(WIPER.x, WIPER.y + 0.004, -0.024), Vector3(0.026, 0.02, 0.018), Basis(), 0.45, 14, 8)       # motor
	k.lathe("metal_dark", DARK, pv, Vector3.FORWARD, PackedVector2Array([Vector2(0.012, -0.004), Vector2(0.012, 0.008), Vector2(0.007, 0.014), Vector2(0.0, 0.014)]), 12)
	var mid: Vector3 = g.call(-0.13, 1.15, 0.018)
	k.tube("metal_dark", DARK, PackedVector3Array([pv + Vector3(0, 0, -0.008), g.call(0.05, 1.108, 0.022), mid]), [0.006, 0.0045, 0.0035], 6)
	k.box("rubber", DARK, g.call(-0.13, 1.147, 0.008), Vector3(0.3, 0.013, 0.005), Basis(Vector3.BACK, -0.24))
	k.tube("metal_dark", DARK, PackedVector3Array([g.call(-0.25, 1.182, 0.011), mid, g.call(-0.01, 1.124, 0.011)]), 0.003, 5)
	k.fine = true
	k.cyl("rubber", DARK, g.call(WIPER.x, WIPER.y, -0.04), V(1.13, 1.05, WIPER.x + 0.03), 0.003, -1.0, 6)
	k.fine = false


## The footwell: a ribbed rubber mat up to the front panel, the brake pedal under the right foot, the tool box under the seat.
static func _floor(k: PartKit) -> void:
	var mat := Color(0.1, 0.1, 0.102)
	k.plate("rubber", mat, V(0.3, 0.481), Vector3.RIGHT, Vector3.FORWARD, PackedVector2Array([Vector2(-0.5, 0), Vector2(0.5, 0), Vector2(0.46, 0.3), Vector2(0.27, 0.74), Vector2(-0.27, 0.74), Vector2(-0.46, 0.3)]), 0.008)
	for i in 21:
		var f := 0.35 + i * 0.033
		var hw := 0.45 if f < 0.6 else lerpf(0.45, 0.26, (f - 0.6) / 0.44)
		k.box("rubber", Color(0.14, 0.14, 0.142), V(f, 0.487, 0), Vector3(hw * 2.0, 0.005, 0.011))
	# the hump over the front wheel: its mudguard rises 2 cm above the floor and turns with the bar, so it needs the room
	k.blob("rubber", Color(0.065, 0.065, 0.067), V(0.975, 0.474), Vector3(0.115, 0.036, 0.13), Basis(), 0.4, 24, 12)
	# brake pedal: arm from under the dash, a pad with rubber ribs, its return spring
	k.tube("metal_dark", STEEL, PartKit.smooth(PackedVector3Array([V(1.15, 0.8, 0.2), V(1.09, 0.68, 0.2), V(1.02, 0.6, 0.2), V(0.96, 0.568, 0.19)]), 4), 0.008, 8)
	var pb := Basis(Vector3.RIGHT, -0.75)
	k.box("metal", STEEL, V(0.955, 0.565, 0.19), Vector3(0.075, 0.055, 0.006), pb)
	k.box("rubber", DARK, V(0.952, 0.568, 0.19), Vector3(0.07, 0.05, 0.007), pb)
	# the box under the driver's seat, with a hinged lid
	var tb := V(0.56, 0.522)
	k.blob("paint", Color(0.09, 0.2, 0.14), tb, Vector3(0.19, 0.046, 0.12), Basis(), 0.16, 20, 8)
	k.box("metal_dark", STEEL, tb + Vector3(0, 0.03, -0.119), Vector3(0.36, 0.004, 0.006))
	k.fine = true
	for i in 5:
		k.box("rubber", Color(0.02, 0.02, 0.022), V(0.952, 0.568, 0.19) + pb * Vector3(-0.026 + i * 0.013, 0, 0.0045), Vector3(0.005, 0.046, 0.003), pb)
	k.spring("metal", STEEL, V(1.06, 0.64, 0.206), V(1.14, 0.62, 0.206), 0.006, 0.0012, 9.0, 4)
	k.box("chrome", CHROME, tb + Vector3(0, 0.022, -0.123), Vector3(0.03, 0.026, 0.006))
	k.torus("chrome", CHROME, tb + Vector3(0, 0.006, -0.127), Vector3.FORWARD, 0.007, 0.0016, 12, 5)
	k.fine = false


## A round-backed mirror on a bent stem with a rubber boot, its glass in a rim, turned a little toward the driver.
static func _mirror(k: PartKit, s: float) -> void:
	var at := V(1.08, 1.275, s * 0.7)
	k.tube("chrome", CHROME, PartKit.smooth(PackedVector3Array([V(1.04, 1.06, s * 0.56), V(1.07, 1.14, s * 0.6), V(1.095, 1.22, s * 0.68), at + Vector3(0, -0.02, -0.018)]), 5), 0.006, 8)
	k.lathe("rubber", DARK, V(1.04, 1.055, s * 0.56), V(0.2, 0.7, s * 0.3).normalized(), PackedVector2Array([Vector2(0.016, 0.0), Vector2(0.013, 0.015), Vector2(0.008, 0.035)]), 12)
	k.push(Transform3D(Basis(Vector3.UP, -s * 0.28), at))
	mirror_head(k)
	k.pop()


## A mirror's head at the origin, its glass toward +Z: domed shell, rubber rim, convex glass (the bike's too).
static func mirror_head(k: PartKit) -> void:
	k.blob("plastic_gloss", DARK, Vector3(0, 0, -0.012), Vector3(0.072, 0.05, 0.026), Basis(), 0.72, 24, 14)
	var rim := PackedVector3Array()
	for i in 29:
		var a := TAU * i / 28.0
		rim.append(Vector3(PartKit._sp(cos(a), 0.72) * 0.067, PartKit._sp(sin(a), 0.72) * 0.0455, 0.012))
	k.tube("rubber", DARK, rim, 0.0045, 6, false)
	k.blob("plastic_gloss", Color(0.17, 0.22, 0.29), Vector3(0, 0, 0.008), Vector3(0.066, 0.045, 0.006), Basis(), 0.72, 24, 8)       # convex glass


## What a driver adds: marigolds across the top of the glass, a clip-on fan, a checked cloth, a picture card.
static func _life(k: PartKit) -> void:
	k.fine = true
	var string := PackedVector3Array()
	for i in 41:
		var t := i / 40.0
		var x := lerpf(-0.47, 0.47, t)
		var y := 1.555 - 0.045 * absf(sin(t * TAU))              # two shallow swags
		string.append(V(glass_f(y) - 0.022, y, x))
		var c := Color(0.95, 0.4, 0.03) if i % 3 else Color(0.97, 0.68, 0.08)
		k.blob("fabric", c, string[i], Vector3(0.0125, 0.0105, 0.0125), Basis(Vector3.UP, i * 1.3), 0.85, 8, 5)
	for x: float in [-0.47, 0.0, 0.47]:                          # a leaf and a tassel at each knot
		var p := V(glass_f(1.555) - 0.022, 1.55, x)
		for j in 3:
			k.blob("fabric", Color(0.95, 0.6, 0.06) if j < 2 else Color(0.14, 0.34, 0.08), p + Vector3(0, -0.018 - j * 0.016, 0.002), Vector3(0.01, 0.009 + j * 0.003, 0.01 - j * 0.003), Basis(), 0.85, 8, 5)
	k.fine = false
	_fan(k, V(1.0, 1.47, -0.41))
	_cloth(k)
	_card(k)


## A small fan clipped to the windscreen's pillar: cage of rings and spokes, three twisted blades, its motor.
static func _fan(k: PartKit, at: Vector3) -> void:
	k.cyl("metal_dark", STEEL, at + Vector3(-0.02, 0.0, -0.05), V(glass_f(1.45) - 0.005, 1.45, -0.5), 0.005, -1.0, 6)
	k.push(Transform3D(Basis(Vector3.UP, 0.75) * Basis(Vector3.RIGHT, 0.12), at))
	k.lathe("plastic_gloss", Color(0.6, 0.63, 0.6), Vector3(0, 0, -0.045), Vector3.BACK, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.014, 0.004), Vector2(0.018, 0.02), Vector2(0.015, 0.034), Vector2(0.0, 0.036)]), 14)
	k.torus("chrome", CHROME, Vector3(0, 0, 0.004), Vector3.BACK, 0.056, 0.0022, 28, 6)
	for i in 3:
		var a := TAU * i / 3.0 + 0.4
		k.blob("plastic_gloss", Color(0.2, 0.42, 0.5), Vector3(cos(a), sin(a), 0) * 0.029, Vector3(0.022, 0.014, 0.0016), Basis(Vector3.BACK, a) * Basis(Vector3.RIGHT, 0.5), 0.8, 12, 6)
	k.lathe("chrome", CHROME, Vector3(0, 0, 0.0), Vector3.BACK, PackedVector2Array([Vector2(0.011, 0.0), Vector2(0.009, 0.009), Vector2(0.0, 0.012)]), 12)
	k.fine = true
	for r: float in [0.022, 0.034, 0.046]:
		k.torus("chrome", CHROME, Vector3(0, 0, 0.0145 - r * 0.12), Vector3.BACK, r, 0.0008, 24, 4)
	for i in 12:
		var a := TAU * i / 12.0
		var d := Vector3(cos(a), sin(a), 0)
		k.tube("chrome", CHROME, PackedVector3Array([d * 0.01 + Vector3(0, 0, 0.0135), d * 0.036 + Vector3(0, 0, 0.0115), d * 0.056 + Vector3(0, 0, 0.004), d * 0.05 + Vector3(0, 0, -0.018), d * 0.016 + Vector3(0, 0, -0.03)]), 0.0008, 4, false)
	k.fine = false
	k.pop()


## A folded checked cotton cloth thrown over the dash's right end: strips across, creased, hanging over the edge.
static func _cloth(k: PartKit) -> void:
	var across := 14
	var over := PackedVector2Array([Vector2(1.14, 1.076), Vector2(1.118, 1.079), Vector2(1.095, 1.064), Vector2(1.065, 1.037), Vector2(1.036, 1.012),
		Vector2(1.02, 0.992), Vector2(1.018, 0.96), Vector2(1.022, 0.925), Vector2(1.02, 0.893)])
	var at := func(i: int, j: int) -> Vector3:
		var s := lerpf(0.29, 0.41, i / float(across))
		var p := over[j]
		var hang := clampf((j - 3) / 5.0, 0.0, 1.0)
		var fold := sin(i * 1.15 + j * 0.25) * (0.0025 + 0.0065 * hang)
		return V(p.x - 0.1 * (s / 0.6) * (s / 0.6) - 0.004 - fold - 0.004 * hang, p.y + 0.003 + fold * (0.6 - 0.5 * hang) + 0.008 * hang * sin(i * 0.6), s + 0.008 * hang * sin(j * 0.9))
	for i in across:
		for j in over.size() - 1:
			var light := (i % 3 == 0) != (j % 3 == 0)
			var c := Color(0.78, 0.74, 0.64) if light else (Color(0.1, 0.24, 0.34) if i % 3 and j % 3 else Color(0.36, 0.45, 0.5))
			k.grid("fabric", c, [[at.call(i, j), at.call(i + 1, j)], [at.call(i, j + 1), at.call(i + 1, j + 1)]], false, false, func(_p: Vector3) -> Vector3: return SLOPE_N)


## A picture card leaning on the glass: evening sky, a sun, two rows of hills, water and a sail. Drawn, not printed.
static func _card(k: PartKit) -> void:
	k.push(Transform3D(Basis(Vector3.RIGHT, -0.32) * Basis(Vector3.BACK, 0.05), V(1.115, 1.1, 0.215)))
	k.box("fabric", Color(0.85, 0.82, 0.74), Vector3.ZERO, Vector3(0.082, 0.058, 0.0015))
	k.fine = true
	var layer := func(col: Color, z: float, pts: Array) -> void:
		var v := PackedVector3Array()
		for p: Vector2 in pts:
			v.append(Vector3(p.x * 0.036, p.y * 0.024, z))
		k.fan("fabric", col, v, Vector3(0, 0, -1))
	layer.call(Color(0.95, 0.55, 0.25), 0.0012, [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)])
	layer.call(Color(0.35, 0.4, 0.62), 0.0016, [Vector2(-1, 0.55), Vector2(1, 0.4), Vector2(1, 1), Vector2(-1, 1)])
	var sun := []
	for i in 14:
		sun.append(Vector2(0.25 + cos(TAU * i / 14.0) * 0.17, 0.12 + sin(TAU * i / 14.0) * 0.25))
	layer.call(Color(1.0, 0.86, 0.5), 0.002, sun)
	layer.call(Color(0.32, 0.27, 0.42), 0.0024, [Vector2(-1, -0.4), Vector2(1, -0.4), Vector2(1, 0.2), Vector2(0.6, 0.02), Vector2(-0.1, -0.05), Vector2(-0.55, 0.3), Vector2(-1, 0.05)])
	layer.call(Color(0.12, 0.26, 0.22), 0.0028, [Vector2(-1, -0.5), Vector2(0.5, -0.5), Vector2(0.1, -0.22), Vector2(-0.5, -0.1), Vector2(-1, -0.2)])
	layer.call(Color(0.2, 0.38, 0.5), 0.0032, [Vector2(-1, -1), Vector2(1, -1), Vector2(1, -0.4), Vector2(-1, -0.45)])
	layer.call(Color(0.95, 0.92, 0.84), 0.0036, [Vector2(0.35, -0.6), Vector2(0.62, -0.6), Vector2(0.42, -0.05)])
	k.fine = false
	k.pop()


## The live faces: discs for speed, fuel and lamps in the pod, and the fare meter's display. One mesh, one draw.
static func instruments() -> MeshInstance3D:
	if _meter_mat == null:
		_meter_mat = ShaderMaterial.new()
		_meter_mat.shader = preload("res://game/art/shaders/auto_meter.gdshader")
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pod := Transform3D(pod_basis(), POD)
	for d: Array in [[Vector3(0, -0.002, 0.0375), 0.052, 0.0], [Vector3(-0.09, -0.006, 0.0375), 0.0265, 0.25], [Vector3(0.09, -0.006, 0.0375), 0.0265, 0.5]]:
		for i in 36:
			for a: float in [-1.0, TAU * (i + 1) / 36.0, TAU * i / 36.0]:
				var uv := Vector2.ZERO if a < 0.0 else Vector2(cos(a), sin(a)) * float(d[1])
				_vertex(st, pod, d[2], uv, d[0])
	var h := Vector2(0.05, 0.017)
	for c: Vector2 in [Vector2(-1, -1), Vector2(-1, 1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, 1), Vector2(1, -1)]:
		_vertex(st, Transform3D(fare_basis(), FARE), 0.75, c * h, Vector3(0, 0.014, 0.0418))
	st.index()
	var mi := MeshInstance3D.new()
	mi.name = "Instruments"
	mi.mesh = st.commit()
	mi.material_override = _meter_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = NEAR_M
	return mi


static func _vertex(st: SurfaceTool, xf: Transform3D, panel: float, uv: Vector2, at: Vector3) -> void:
	st.set_color(Color(panel, 0, 0))
	st.set_uv(uv)
	st.set_normal(xf.basis.z)
	st.add_vertex(xf * (at + Vector3(uv.x, uv.y, 0)))
