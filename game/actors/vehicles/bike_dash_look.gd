class_name BikeDash
extends RefCounted
## What a rider sees of their own bike (D-3003): the live meter in its hooded case, switch pods with raised symbols,
## blade levers on pivots, the brake reservoir with its fluid window, cables and hoses in proper bends, mirrors with
## glass, the key in the top clamp. Built in the steering head's space, so all of it turns with the bar.
## `c` is the middle of the handlebar; the grips themselves stay in BikeLook, where the rider's hands are placed.

const DARK := Color(0.045, 0.045, 0.048)
const CHROME := Color(0.82, 0.83, 0.85)
const ALLOY := Color(0.42, 0.43, 0.45)
const WHITE := Color(0.8, 0.8, 0.78)
const NEAR_M := 9.0
const METER_TILT := 0.86                 ## leans back to face the rider's eyes
const METER_SIZE := 1.3                  ## as big as a phone, so the figures read on one
const METER_HALF := Vector2(0.064, 0.033)

static var _meter_mat: ShaderMaterial


## Where the meter sits: ahead of the bar, above the headlamp.
static func meter_at(c: Vector3) -> Transform3D:
	return Transform3D(Basis(Vector3.RIGHT, -METER_TILT).scaled(Vector3.ONE * METER_SIZE), c + Vector3(0, 0.107, -0.175))


## The grip's line on side `s`: [inner end, outer end] (the bar is a gentle bow, see BikeLook._front_end).
static func grip(c: Vector3, s: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	for x: float in [0.235, 0.355]:
		out.append(c + Vector3(s * x, -0.02 + x * x * 0.25, 0.02 + x * x * 0.6))
	return out


static func build(k: PartKit, c: Vector3, clamp_top: Vector3, up: Vector3) -> void:
	_meter_case(k, c)
	_key(k, clamp_top, up)
	for s: float in [-1.0, 1.0]:
		var g := grip(c, s)
		var gd := (g[1] - g[0]).normalized()
		var pod := g[0] - gd * 0.035
		_pod(k, pod, gd, s)
		_lever(k, pod, gd, s)
		_mirror(k, pod, s)
	_reservoir(k, grip(c, 1.0)[0] + Vector3(-0.055, 0.045, -0.04), c)
	_cables(k, c)


static func _meter_case(k: PartKit, c: Vector3) -> void:
	k.push(meter_at(c))
	k.blob("polymer", DARK, Vector3(0, -0.001, -0.016), Vector3(0.079, 0.046, 0.021), Basis(), 0.3, 28, 12)
	k.blob("polymer", Color(0.03, 0.03, 0.033), Vector3(0, 0.041, 0.008), Vector3(0.077, 0.0055, 0.02), Basis(Vector3.RIGHT, 0.12), 0.35, 20, 8)     # the hood over its top edge
	for s: float in [-1.0, 1.0]:
		k.tube("polymer", Color(0.03, 0.03, 0.033), PackedVector3Array([Vector3(s * 0.072, 0.038, 0.007), Vector3(s * 0.072, -0.036, 0.004)]), 0.005, 8)
		k.cyl("rubber", DARK, Vector3(s * 0.03, -0.0405, 0.002), Vector3(s * 0.03, -0.0405, 0.0085), 0.0055, 0.0045, 10)                          # its two buttons
	k.fine = true
	for x: float in [-0.071, 0.071]:
		k.bolt(Vector3(x, -0.041, 0.004), Vector3.BACK, 0.0026, Color(0.4, 0.4, 0.42))
	k.fine = false
	k.pop()
	for s: float in [-1.0, 1.0]:                # the bracket to the top clamp
		k.tube("metal_dark", DARK, PackedVector3Array([c + Vector3(s * 0.04, 0.085, -0.17), c + Vector3(s * 0.042, 0.02, -0.13), c + Vector3(s * 0.05, -0.035, -0.09)]), 0.0055, 6)
	k.tube("rubber", DARK, PartKit.smooth(PackedVector3Array([c + Vector3(0.02, 0.08, -0.185), c + Vector3(0.03, 0.03, -0.18), c + Vector3(0.02, -0.05, -0.14)])), 0.005, 6)


## The ignition in the top clamp with the key in it, a rubber fob on a short strap.
static func _key(k: PartKit, at: Vector3, up: Vector3) -> void:
	var f := PartKit.frame_for(up)
	k.push(Transform3D(Basis(f[0], up, (f[0] as Vector3).cross(up)), at))
	k.lathe("metal_dark", Color(0.1, 0.1, 0.105), Vector3.ZERO, Vector3.UP, PackedVector2Array([Vector2(0.019, 0.0), Vector2(0.019, 0.018), Vector2(0.0165, 0.021), Vector2(0.0, 0.021)]), 20)
	k.torus("chrome", CHROME, Vector3(0, 0.021, 0), Vector3.UP, 0.0095, 0.0014, 18, 5)
	k.box("metal_bright", Color(0.75, 0.75, 0.72), Vector3(0, 0.028, 0), Vector3(0.0075, 0.014, 0.0022))
	k.blob("polymer", DARK, Vector3(0, 0.044, 0), Vector3(0.0125, 0.0115, 0.0036), Basis(), 0.5, 12, 8)
	k.fine = true
	k.torus("chrome", CHROME, Vector3(0.012, 0.047, 0.004), Vector3(0.4, 0, 1).normalized(), 0.0085, 0.0008, 16, 5)
	k.box("rubber", Color(0.6, 0.22, 0.05), Vector3(0.026, 0.034, 0.008), Vector3(0.012, 0.03, 0.003), Basis(Vector3.BACK, 0.5))
	k.fine = false
	k.pop()


## A switch pod: two moulded halves with a seam, buttons facing the thumb, each with a raised white symbol.
static func _pod(k: PartKit, at: Vector3, gd: Vector3, s: float) -> void:
	var out := gd * s                                      # always toward +x
	var n := Vector3(0, 0.72, 0.69)                       # toward the rider's eyes
	var z := (n - out * n.dot(out)).normalized()
	k.push(Transform3D(Basis(out, z.cross(out), z), at))
	k.blob("polymer", DARK, Vector3.ZERO, Vector3(0.027, 0.027, 0.026), Basis(), 0.42, 18, 12)
	k.fine = true
	k.box("polymer", Color(0.012, 0.012, 0.013), Vector3(0, 0, 0), Vector3(0.0012, 0.0555, 0.0535))                       # seam between the halves
	for y: float in [-0.022, 0.022]:
		k.bolt(Vector3(-0.012, y, 0.0225), Vector3.BACK, 0.002)
	if s < 0.0:
		_button(k, Vector3(0.004, 0.0135, 0.0255), Vector3(0.0085, 0.0048, 0.0032), Color(0.13, 0.13, 0.14))               # main beam
		_symbol(k, Vector3(0.004, 0.0135, 0.0289), [Vector2(-0.001, 0.0024), Vector2(0.0028, 0.0), Vector2(-0.001, -0.0024)], Color(0.3, 0.5, 0.95))
		k.box("polymer", Color(0.02, 0.02, 0.022), Vector3(0.004, 0.001, 0.0255), Vector3(0.026, 0.0085, 0.002))           # the indicator slide in its slot
		_button(k, Vector3(0.004, 0.001, 0.0275), Vector3(0.0055, 0.0036, 0.0036), Color(0.16, 0.16, 0.17))
		for d: float in [-1.0, 1.0]:
			_symbol(k, Vector3(0.004 + d * 0.0105, 0.001, 0.0268), [Vector2(d * 0.0024, 0.0), Vector2(-d * 0.0012, 0.0024), Vector2(-d * 0.0012, -0.0024)], Color(0.2, 0.85, 0.3))
		_button(k, Vector3(0.004, -0.0135, 0.0255), Vector3(0.0085, 0.0052, 0.0036), Color(0.55, 0.4, 0.06))               # horn
		_symbol(k, Vector3(0.004, -0.0135, 0.0293), [Vector2(-0.003, 0.0008), Vector2(0.0025, 0.0026), Vector2(0.0025, -0.0026), Vector2(-0.003, -0.0008)], WHITE)
	else:
		_button(k, Vector3(-0.004, 0.0085, 0.0255), Vector3(0.0085, 0.0062, 0.0038), Color(0.72, 0.26, 0.03))              # engine stop rocker
		_symbol(k, Vector3(-0.004, 0.0085, 0.0295), [Vector2(-0.0032, 0.0006), Vector2(0.0032, 0.0006), Vector2(0.0032, -0.0006), Vector2(-0.0032, -0.0006)], WHITE)
		_button(k, Vector3(-0.004, -0.01, 0.0255), Vector3(0.0085, 0.0052, 0.0034), Color(0.13, 0.13, 0.14))               # starter
		_symbol(k, Vector3(-0.004, -0.01, 0.0291), [Vector2(-0.0004, 0.0032), Vector2(0.0018, 0.0004), Vector2(0.0002, 0.0002), Vector2(0.0006, -0.0032), Vector2(-0.0018, -0.0003), Vector2(-0.0002, -0.0002)], WHITE)
	k.fine = false
	k.pop()


static func _button(k: PartKit, at: Vector3, half: Vector3, col: Color) -> void:
	k.blob("plastic_gloss", col, at, half, Basis(), 0.38, 14, 6)


static func _symbol(k: PartKit, at: Vector3, pts: Array, col: Color) -> void:
	k.plate("plastic_gloss", col, at, Vector3.RIGHT, Vector3.UP, PackedVector2Array(pts), 0.0006)


## Perch, pivot bolt and a blade lever ahead of the fingers, its end a ball; two fingers' width of dogleg at the root.
static func _lever(k: PartKit, pod: Vector3, gd: Vector3, s: float) -> void:
	var perch := pod - gd * 0.034
	k.blob("cast", ALLOY.darkened(0.45), perch, Vector3(0.0135, 0.0175, 0.0175), Basis(), 0.4, 14, 8)
	var pv := perch + Vector3(0, 0.002, -0.036)
	k.blob("cast", ALLOY.darkened(0.45), perch.lerp(pv, 0.6), Vector3(0.0115, 0.009, 0.024), Basis(), 0.4, 12, 8)
	var path := PartKit.smooth(PackedVector3Array([pv, pv + gd * 0.045 + Vector3(0, 0.0, -0.016), pv + gd * 0.11 + Vector3(0, -0.003, -0.018),
		pv + gd * 0.17 + Vector3(0, -0.006, -0.004), pv + gd * 0.2 + Vector3(0, -0.006, 0.004)]), 4)
	var secs := []
	for i in path.size():
		secs.append(Vector4(lerpf(0.0095, 0.006, i / float(path.size())), 0.0036, 0.5, 0.0))
	k.loft("metal", ALLOY.lightened(0.12), path, secs, Vector3.UP, 10)
	k.blob("metal", ALLOY.lightened(0.12), path[path.size() - 1], Vector3(0.0085, 0.0085, 0.0085), Basis(), 1.0, 12, 8)
	k.bolt(pv + Vector3(0, 0.0085, 0), Vector3.UP, 0.0052)
	k.fine = true
	if s < 0.0:                                          # the clutch cable's knurled adjuster
		k.cyl("metal_bright", CHROME, pv + Vector3(0.012, 0, 0), pv + Vector3(0.036, 0.002, -0.004), 0.0062, -1.0, 10)
	k.fine = false


static func _mirror(k: PartKit, pod: Vector3, s: float) -> void:
	var foot := pod + Vector3(-s * 0.022, 0.018, -0.006)
	var head := pod + Vector3(s * 0.185, 0.262, -0.125)
	k.lathe("rubber", DARK, foot, Vector3(s * 0.15, 1, -0.25).normalized(), PackedVector2Array([Vector2(0.0105, 0.0), Vector2(0.0095, 0.018), Vector2(0.006, 0.03)]), 12)
	k.tube("metal_dark", DARK, PartKit.smooth(PackedVector3Array([foot, foot + Vector3(s * 0.012, 0.08, -0.03), foot + Vector3(s * 0.08, 0.185, -0.09), head + Vector3(-s * 0.03, -0.018, -0.02)]), 5), 0.0055, 8)
	k.push(Transform3D(Basis(Vector3.UP, -s * 0.22) * Basis(Vector3.RIGHT, -0.12), head))
	AutoDash.mirror_head(k)
	k.pop()


## The front brake's reservoir on its perch: a cup with a screwed lid and a round window with the fluid's level.
static func _reservoir(k: PartKit, at: Vector3, c: Vector3) -> void:
	k.lathe("polymer", DARK, at, Vector3.UP, PackedVector2Array([Vector2(0.017, 0.0), Vector2(0.021, 0.004), Vector2(0.022, 0.03), Vector2(0.0, 0.03)]), 20)
	k.lathe("metal", ALLOY.darkened(0.3), at + Vector3(0, 0.03, 0), Vector3.UP, PackedVector2Array([Vector2(0.024, 0.0), Vector2(0.024, 0.005), Vector2(0.021, 0.0075), Vector2(0.0, 0.0075)]), 20)
	k.cyl("cast", ALLOY.darkened(0.45), at + Vector3(0.012, -0.004, 0.01), at + Vector3(0.028, -0.036, 0.034), 0.008, -1.0, 8)
	k.fine = true
	for a: float in [0.6, 2.7, 4.8]:
		k.bolt(at + Vector3(cos(a) * 0.017, 0.0375, sin(a) * 0.017), Vector3.UP, 0.0022)
	var n := Vector3(-0.25, 0.15, 0.95).normalized()
	k.lathe("chrome", CHROME, at + Vector3(0, 0.014, 0) + n * 0.0195, n, PackedVector2Array([Vector2(0.0088, 0.0), Vector2(0.0088, 0.003), Vector2(0.0072, 0.004)]), 16, 0.0, false)
	k.blob("plastic_gloss", Color(0.75, 0.56, 0.22), at + Vector3(0, 0.014, 0) + n * 0.021, Vector3(0.007, 0.007, 0.0015), Basis(), 1.0, 12, 6)
	k.tube("rubber", Color(0.02, 0.02, 0.022), PartKit.smooth(PackedVector3Array([at + Vector3(-0.012, 0.004, -0.012), at + Vector3(-0.05, 0.012, -0.05), c + Vector3(0.045, -0.01, -0.125), c + Vector3(0.03, -0.13, -0.12)])), 0.0046, 8, false)
	k.fine = false


## Clutch cable on the left, throttle pair on the right: out of their adjusters, up over the bar and down behind the lamp.
static func _cables(k: PartKit, c: Vector3) -> void:
	k.fine = true
	var black := Color(0.02, 0.02, 0.022)
	k.tube("rubber", black, PartKit.smooth(PackedVector3Array([c + Vector3(-0.142, -0.006, -0.028), c + Vector3(-0.1, 0.01, -0.07), c + Vector3(-0.05, -0.01, -0.12), c + Vector3(-0.04, -0.13, -0.1)])), 0.0042, 8, false)
	for i in 2:
		k.tube("rubber", black, PartKit.smooth(PackedVector3Array([c + Vector3(0.19, -0.03 - i * 0.012, 0.03), c + Vector3(0.14, -0.045 - i * 0.01, -0.02), c + Vector3(0.09, -0.03 - i * 0.012, -0.075), c + Vector3(0.055 + i * 0.008, -0.13, -0.09)])), 0.0036, 8, false)
	k.fine = false


## The lit face as one quad, in the steering head's space.
static func meter() -> MeshInstance3D:
	if _meter_mat == null:
		_meter_mat = ShaderMaterial.new()
		_meter_mat.shader = preload("res://game/art/shaders/bike_meter.gdshader")
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for q: Vector2 in [Vector2(-1, -1), Vector2(-1, 1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, 1), Vector2(1, -1)]:
		st.set_uv(q * METER_HALF)
		st.set_normal(Vector3.BACK)
		st.add_vertex(Vector3(q.x * METER_HALF.x, q.y * METER_HALF.y, 0.0062))
	st.index()
	var mi := MeshInstance3D.new()
	mi.name = "Instruments"
	mi.mesh = st.commit()
	mi.material_override = _meter_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = NEAR_M
	return mi
