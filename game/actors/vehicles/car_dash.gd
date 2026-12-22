class_name CarDash
extends RefCounted
## The cockpit of a car as its driver sees it (D-1605): a padded dashboard over a lighter lower panel, vents, a
## glovebox, radio and air knobs in the middle, a console with cup holders, gear lever and handbrake, stalks and the
## key at the column, door cards with armrest, winder and speaker, bolstered seats with piping and belts. The parts
## that move are nodes of their own, drawn only from near: the steering wheel and the lit instruments.

const DARK := Color(0.045, 0.045, 0.048)
const PANEL := Color(0.2, 0.185, 0.16)          ## the lower half of the cabin: warm grey-beige
const CHROME := Color(0.85, 0.86, 0.88)
const NEAR_M := 9.0

const Cluster := preload("res://game/art/shaders/car_cluster.gdshader")

static var _cluster_mat: ShaderMaterial


## `V`: forward, up, side → the car's space.
static func V(f: float, y: float, s := 0.0) -> Vector3:
	return Vector3(s, y, -f)


## dx: how far forward the dashboard's middle is; belt: the height of the windows' lower edge; w: half the car's width;
## wheel_s: the steering wheel's side; tunnel: how far forward the console's middle is.
static func dashboard(k: PartKit, dx: float, belt: float, w: float, wheel_s: float, tunnel: float) -> void:
	var hw := w - 0.11
	var face := PackedVector2Array([Vector2(0.36, -0.03), Vector2(0.12, 0.034), Vector2(-0.06, 0.042), Vector2(-0.14, 0.034),
		Vector2(-0.176, 0.012), Vector2(-0.186, -0.018), Vector2(-0.18, -0.034)])
	var low := PackedVector2Array([Vector2(-0.176, -0.036), Vector2(-0.18, -0.1), Vector2(-0.158, -0.17), Vector2(-0.11, -0.225), Vector2(0.02, -0.26)])
	_sheet(k, "leather", DARK, face, dx, belt, hw)
	_sheet(k, "polymer", PANEL, low, dx, belt, hw)
	k.tube("metal", Color(0.42, 0.42, 0.43), PackedVector3Array([V(dx - 0.181, belt - 0.035, -hw), V(dx - 0.181, belt - 0.035, hw)]), 0.0035, 6)   # the trim line
	k.fine = true
	for i in 46:                                 # stitches along the pad's edge
		k.box("fabric", Color(0.34, 0.3, 0.24), V(dx - 0.1525, belt + 0.0288, lerpf(-hw + 0.03, hw - 0.03, i / 45.0)), Vector3(0.014, 0.002, 0.0022), Basis(Vector3.RIGHT, -0.5))
	k.fine = false
	for s: float in [-hw + 0.09, -0.077, 0.077, hw - 0.07]:
		_vent(k, V(dx - 0.181, belt - 0.069, s))
	# the middle: a black fascia with the radio (its display is lit, see `cluster`), its keys and volume knob, then three air knobs
	k.box("plastic_gloss", Color(0.02, 0.02, 0.022), V(dx - 0.175, belt - 0.122, 0.0), Vector3(0.2, 0.05, 0.02))
	k.box("polymer", DARK, V(dx - 0.16, belt - 0.178, 0.0), Vector3(0.21, 0.052, 0.03), Basis(Vector3.RIGHT, 0.32))
	for s in [-0.084, 0.084]:
		_knob(k, V(dx - 0.186, belt - 0.122, s), Vector3(0, 0, 1), 0.0115)
	for i in 3:
		_knob(k, V(dx - 0.176, belt - 0.178, (i - 1) * 0.066), Vector3(0, -0.3, 1), 0.017)
	k.fine = true
	for i in 6:
		k.box("polymer", Color(0.13, 0.13, 0.135), V(dx - 0.186, belt - 0.141, -0.05 + i * 0.02), Vector3(0.016, 0.006, 0.004))
	k.box("plastic_gloss", Color(0.7, 0.08, 0.06), V(dx - 0.184, belt - 0.05, 0.0), Vector3(0.014, 0.011, 0.004))   # hazard switch between the vents
	k.fine = false
	# glovebox on the passenger's side: its lid stands a hair proud, a dark gap all round, a pull handle
	var gs := -signf(wheel_s) * (hw * 0.56)
	k.push(Transform3D(Basis(Vector3.RIGHT, 0.2), V(dx - 0.17, belt - 0.138, gs)))
	k.box("polymer", Color(0.02, 0.02, 0.02), Vector3(0, 0, -0.004), Vector3(0.372, 0.098, 0.012))
	k.box("polymer", PANEL.lightened(0.03), Vector3(0, 0, 0.0), Vector3(0.364, 0.09, 0.014))
	k.blob("metal", Color(0.4, 0.4, 0.41), Vector3(0, 0.026, 0.01), Vector3(0.036, 0.01, 0.007), Basis(), 0.4, 10, 6)
	k.pop()
	# instrument hood: a deep brow over the dials, open towards the driver
	var c := V(dx - 0.13, belt + 0.083, wheel_s)
	var rows := []
	for d: float in [-0.012, 0.03, 0.075, 0.13]:            # towards the driver … forward
		var row := []
		for i in 17:
			var a := PI * i / 16.0
			var grow := 1.0 - maxf(d, 0.0) * 1.5
			row.append(c + Vector3(cos(a) * 0.137 * grow, (pow(sin(a), 0.6) * 0.056 - 0.006) * (1.0 - maxf(d, 0.0) * 1.2), 0.012 - d + (0.02 * sin(a) if d < 0.0 else 0.0)))
		rows.append(row)
	k.grid("leather", DARK, rows, false, false, func(p: Vector3) -> Vector3: return p - (c + Vector3(0, -0.05, -0.05)))
	k.grid("polymer", DARK.darkened(0.4), rows.slice(0, 3), false, false, func(p: Vector3) -> Vector3: return (c + Vector3(0, -0.05, -0.05)) - p)
	k.box("polymer", DARK.darkened(0.3), c + Vector3(0, -0.049, -0.02), Vector3(0.262, 0.01, 0.07))
	for s: float in [-0.068, 0.068]:
		k.torus("chrome", CHROME, c + Vector3(s, 0, 0.0015), Vector3(0, 0, 1), 0.0425, 0.0022, 28, 6)
	_console(k, dx, belt, tunnel)


static func _sheet(k: PartKit, bucket: String, col: Color, prof: PackedVector2Array, dx: float, belt: float, hw: float) -> void:
	var rows := []
	for i in 9:
		var s := lerpf(-1.0, 1.0, i / 8.0)
		var row := []
		for p in prof:
			row.append(V(dx + p.x - 0.045 * pow(absf(s), 3.0) * (1.0 if p.x < 0.1 else 0.0) * -1.0, belt + p.y, s * hw))   # the ends curve away from you
		rows.append(row)
	k.grid(bucket, col, rows, false, false, func(p: Vector3) -> Vector3: return p - V(dx + 0.05, belt - 0.12, p.x))


static func _vent(k: PartKit, at: Vector3) -> void:
	k.box("polymer", Color(0.075, 0.075, 0.08), at, Vector3(0.122, 0.052, 0.012))
	k.box("polymer", Color(0.008, 0.008, 0.008), at + Vector3(0, 0, 0.0045), Vector3(0.108, 0.039, 0.004))
	k.fine = true
	for j in 4:
		k.box("polymer", Color(0.11, 0.11, 0.115), at + Vector3(0, -0.0135 + j * 0.009, 0.0065), Vector3(0.106, 0.0022, 0.009), Basis(Vector3.RIGHT, 0.4))
	k.box("chrome", CHROME, at + Vector3(0, 0.0, 0.0105), Vector3(0.007, 0.012, 0.005))      # the tab that aims it
	k.cyl("polymer", Color(0.15, 0.15, 0.16), at + Vector3(0.061, 0.009, 0.004), at + Vector3(0.061, -0.009, 0.004), 0.006, -1.0, 12)
	k.fine = false


static func _knob(k: PartKit, at: Vector3, out: Vector3, r: float) -> void:
	k.lathe("polymer", Color(0.06, 0.06, 0.062), at, out, PackedVector2Array([Vector2(r * 1.1, 0.0), Vector2(r, 0.004), Vector2(r * 0.94, r * 1.2), Vector2(r * 0.8, r * 1.35), Vector2(0.0, r * 1.35)]), 20)
	k.fine = true
	k.torus("chrome", CHROME, at + out.normalized() * 0.003, out, r * 1.12, r * 0.09, 20, 5)
	k.box("paint_matte", Color(0.9, 0.9, 0.88), at + out.normalized() * (r * 1.36) + Vector3(0, r * 0.45, 0), Vector3(0.0018, r * 0.6, 0.001))
	k.fine = false


## The console on the tunnel: a tray with cup holders under the dash, the gear lever in its boot with a shift pattern
## on the knob, the handbrake, a padded lid between the seats.
static func _console(k: PartKit, dx: float, _belt: float, tunnel: float) -> void:
	var y := 0.5
	k.blob("polymer", PANEL.darkened(0.45), V(tunnel + 0.14, y - 0.045, 0.0), Vector3(0.095, 0.055, dx - tunnel + 0.12), Basis(), 0.18, 18, 8)
	var cup := V(dx - 0.26, y + 0.006, 0.0)
	for s: float in [-0.043, 0.043]:
		k.cyl("polymer", Color(0.012, 0.012, 0.012), cup + Vector3(s, 0.0, 0), cup + Vector3(s, 0.004, 0), 0.036, -1.0, 20)
		k.torus("metal", Color(0.4, 0.4, 0.41), cup + Vector3(s, 0.005, 0), Vector3.UP, 0.037, 0.0025, 22, 6)
	k.cyl("paint", Color(0.72, 0.62, 0.44), cup + Vector3(0.043, 0.0, 0), cup + Vector3(0.043, 0.085, 0), 0.027, 0.034, 18)   # a paper cup of chai, its sleeve
	k.cyl("paint", Color(0.35, 0.2, 0.1), cup + Vector3(0.043, 0.026, 0), cup + Vector3(0.043, 0.06, 0), 0.0305, 0.0335, 18)
	k.torus("paint", Color(0.8, 0.74, 0.6), cup + Vector3(0.043, 0.086, 0), Vector3.UP, 0.034, 0.0018, 18, 5)
	var g := V(tunnel + 0.27, y + 0.005, 0.0)
	k.box("metal", Color(0.35, 0.35, 0.36), g + Vector3(0, 0.002, 0), Vector3(0.105, 0.006, 0.125))
	k.lathe("leather", DARK, g, Vector3(0, 1, 0.12), PackedVector2Array([Vector2(0.046, 0.0), Vector2(0.044, 0.012), Vector2(0.034, 0.02), Vector2(0.036, 0.03), Vector2(0.024, 0.04),
		Vector2(0.026, 0.05), Vector2(0.014, 0.062), Vector2(0.01, 0.072)]), 14)   # a gathered boot
	var top := g + Vector3(0, 0.165, 0.022)
	k.cyl("chrome", CHROME, g + Vector3(0, 0.06, 0.008), top, 0.0055, -1.0, 10)
	k.lathe("leather", DARK, top, Vector3(0, 1, 0.12), PackedVector2Array([Vector2(0.01, 0.0), Vector2(0.021, 0.012), Vector2(0.0255, 0.03), Vector2(0.021, 0.046), Vector2(0.0, 0.052)]), 18)
	k.fine = true
	for i in 3:                                  # the shift pattern
		k.box("paint_matte", Color(0.9, 0.9, 0.88), top + Vector3(-0.007 + i * 0.007, 0.0535, 0.0065), Vector3(0.0012, 0.001, 0.014))
	k.box("paint_matte", Color(0.9, 0.9, 0.88), top + Vector3(0, 0.0535, 0.0065), Vector3(0.014, 0.001, 0.0012))
	k.fine = false
	var hb := V(tunnel + 0.06, y + 0.015, 0.0)
	k.tube("polymer", Color(0.05, 0.05, 0.05), PackedVector3Array([hb + Vector3(0.03, 0, 0.08), hb + Vector3(0.03, 0.03, 0.0), hb + Vector3(0.03, 0.062, -0.09)]), [0.013, 0.012, 0.015], 10)
	k.cyl("chrome", CHROME, hb + Vector3(0.03, 0.061, -0.088), hb + Vector3(0.03, 0.068, -0.108), 0.007, -1.0, 10)
	k.blob("leather", DARK, V(tunnel - 0.16, y + 0.05, 0.0), Vector3(0.085, 0.045, 0.14), Basis(), 0.3, 16, 8)   # armrest lid


## What stays put round the steering column: its cowl, the stalks and the key with a tag on its ring.
static func column(k: PartKit, hub: Vector3, axis: Vector3) -> void:
	k.lathe("polymer", DARK, hub - axis * 0.26, axis, PackedVector2Array([Vector2(0.055, 0.0), Vector2(0.056, 0.14), Vector2(0.046, 0.2), Vector2(0.036, 0.215)]), 16)
	var from := hub - axis * 0.075
	for s: float in [-1.0, 1.0]:
		var tip := from + Vector3(s * 0.145, 0.012, 0.012)
		k.tube("polymer", Color(0.05, 0.05, 0.052), PackedVector3Array([from + Vector3(s * 0.03, 0, 0), from + Vector3(s * 0.09, 0.008, 0.002), tip]), [0.007, 0.0065, 0.0095], 10)
		k.fine = true
		for i in 2:
			k.torus("paint_matte", Color(0.75, 0.75, 0.74), tip - Vector3(s * (0.012 + i * 0.018), 0.001, 0.001), Vector3(s, 0.05, 0.05), 0.0092, 0.0008, 14, 4)
		k.fine = false
	var key := hub - axis * 0.13 + Vector3(0.052, -0.012, 0.0)
	k.cyl("metal", Color(0.5, 0.5, 0.5), key, key + Vector3(0.012, 0, 0.004), 0.013, -1.0, 14)
	k.box("polymer", Color(0.03, 0.03, 0.03), key + Vector3(0.03, 0, 0.01), Vector3(0.026, 0.004, 0.018))
	k.torus("chrome", CHROME, key + Vector3(0.046, -0.008, 0.014), Vector3(0, 0, 1), 0.01, 0.0012, 16, 5)
	k.box("paint", Color(0.62, 0.26, 0.1), key + Vector3(0.046, -0.034, 0.014), Vector3(0.018, 0.032, 0.003))


## The steering wheel by itself, lying flat round the origin (its axis is +Y, the driver looks at it from +Y; the
## bottom spoke points to +Z).
static func steering_wheel(k: PartKit) -> void:
	k.torus("leather", Color(0.03, 0.03, 0.032), Vector3.ZERO, Vector3.UP, 0.178, 0.0145, 44, 10)
	k.fine = true
	for i in 60:                                 # the seam's stitches on the inside of the rim
		var a := TAU * i / 60.0
		k.box("fabric", Color(0.36, 0.32, 0.26), Vector3(cos(a) * 0.1645, 0.004, sin(a) * 0.1645), Vector3(0.002, 0.0022, 0.009), Basis(Vector3.UP, -a + 0.35))
	k.fine = false
	for s: float in [-1.0, 1.0]:
		k.tube("polymer", DARK, PackedVector3Array([Vector3(s * 0.05, -0.012, 0.0), Vector3(s * 0.11, -0.012, 0.0), Vector3(s * 0.17, 0.0, -0.004)]), [0.02, 0.013, 0.012], 10)
		k.box("metal", Color(0.42, 0.42, 0.43), Vector3(s * 0.115, 0.0015, 0.0), Vector3(0.07, 0.004, 0.016))
		k.blob("leather", Color(0.03, 0.03, 0.032), Vector3(s * 0.17, 0.002, -0.028), Vector3(0.013, 0.015, 0.03), Basis(Vector3.UP, s * 0.16), 0.8, 8, 6)   # thumb rests
		k.fine = true
		for i in 3:
			k.box("polymer", Color(0.14, 0.14, 0.145), Vector3(s * (0.09 + i * 0.016), 0.0045, 0.0), Vector3(0.012, 0.003, 0.01))
		k.fine = false
	k.tube("polymer", DARK, PackedVector3Array([Vector3(0, -0.012, 0.04), Vector3(0, -0.012, 0.1), Vector3(0, 0.0, 0.17)]), [0.022, 0.014, 0.012], 10)
	k.blob("leather", DARK, Vector3(0, -0.006, 0.004), Vector3(0.072, 0.018, 0.058), Basis(), 0.35, 20, 8)          # horn pad
	k.torus("chrome", CHROME, Vector3(0, 0.0125, 0.0), Vector3.UP, 0.0155, 0.0017, 24, 6)                             # the maker's ring
	k.box("chrome", CHROME, Vector3(0, 0.0125, 0.0), Vector3(0.0035, 0.002, 0.029), Basis(Vector3.UP, 0.5))


## The lit panels: two quads facing +Z. `at_dials` and `at_radio` are their middles.
static func cluster(at_dials: Vector3, at_radio: Vector3) -> MeshInstance3D:
	if _cluster_mat == null:
		_cluster_mat = ShaderMaterial.new()
		_cluster_mat.shader = Cluster
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for q: Array in [[at_dials, Vector2(0.125, 0.044), 0.0], [at_radio, Vector2(0.066, 0.0145), 1.0]]:
		var h: Vector2 = q[1]
		for c: Vector2 in [Vector2(-1, -1), Vector2(-1, 1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, 1), Vector2(1, -1)]:
			st.set_color(Color(q[2], 0, 0))
			st.set_uv(c * h)
			st.set_normal(Vector3(0, 0, 1))
			st.add_vertex((q[0] as Vector3) + Vector3(c.x * h.x, c.y * h.y, 0))
	var mi := MeshInstance3D.new()
	mi.name = "Instruments"
	mi.mesh = st.commit()
	mi.material_override = _cluster_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = NEAR_M
	return mi


## A front seat: cushion and back with raised side bolsters, a stitched centre panel, piping, a headrest on posts, and
## the belt hanging from the pillar (`out`: the door's side, −1 or 1).
static func seat(k: PartKit, at: Vector3, out: float, cloth: Color) -> void:
	var mid := cloth.lightened(0.09)
	k.blob("fabric", cloth, at + Vector3(0, -0.05, 0.02), Vector3(0.24, 0.07, 0.25), Basis(), 0.3)
	var lean := Basis(Vector3.RIGHT, 0.18)
	var back := at + Vector3(0, 0.3, 0.24)
	k.blob("fabric", cloth, back, Vector3(0.23, 0.31, 0.065), lean, 0.3)
	for s: float in [-1.0, 1.0]:
		k.blob("leather", cloth.darkened(0.25), at + Vector3(s * 0.2, -0.022, 0.03), Vector3(0.05, 0.07, 0.22), Basis(), 0.7, 18, 12)
		k.blob("leather", cloth.darkened(0.25), back + lean * Vector3(s * 0.19, -0.03, -0.035), Vector3(0.05, 0.25, 0.07), lean, 0.7, 18, 12)
	for i in 5:                                  # the centre panel's padded rolls
		k.blob("fabric", mid, at + Vector3(0, 0.012, 0.16 - i * 0.075), Vector3(0.145, 0.014, 0.036), Basis(), 0.45, 12, 6)
		k.blob("fabric", mid, back + lean * Vector3(0, -0.2 + i * 0.09, -0.061), Vector3(0.14, 0.043, 0.012), lean, 0.45, 12, 6)
	k.blob("fabric", cloth, at + Vector3(0, 0.7, 0.3), Vector3(0.125, 0.085, 0.05), lean, 0.4)
	for s: float in [-0.06, 0.06]:
		k.cyl("chrome", CHROME, at + Vector3(s, 0.57, 0.285), at + Vector3(s, 0.64, 0.295), 0.005, -1.0, 8)
	var strap := PackedVector3Array([at + Vector3(out * 0.27, 0.72, 0.36), at + Vector3(out * 0.275, 0.3, 0.33), at + Vector3(out * 0.27, -0.06, 0.26)])
	for i in 2:
		var a := strap[i]
		var b := strap[i + 1]
		k.box("fabric", Color(0.035, 0.035, 0.04), (a + b) * 0.5, Vector3(0.003, a.distance_to(b) + 0.004, 0.045), Basis(Vector3.RIGHT, atan2(a.z - b.z, a.y - b.y)))
	k.box("chrome", CHROME, strap[1] + Vector3(-out * 0.004, 0, 0), Vector3(0.004, 0.05, 0.04))           # the tongue parked on it
	k.box("polymer", DARK, at + Vector3(-out * 0.25, 0.03, 0.16), Vector3(0.022, 0.06, 0.035))              # the buckle by the tunnel
	k.box("plastic_gloss", Color(0.6, 0.06, 0.05), at + Vector3(-out * 0.25, 0.0605, 0.155), Vector3(0.014, 0.003, 0.014))


## The inside of a front door (x = its inner face at mid height, `s` its side, f0/f1 its rear and front edges, belt the
## window's lower edge): a cloth panel, an armrest with the grab handle, the window winder, the opening lever in its
## cup, a map pocket and a speaker behind its grille.
static func door_card(k: PartKit, x: float, s: float, f0: float, f1: float, belt: float) -> void:
	var into := Vector3(-s, 0, 0)
	var mid := (f0 + f1) * 0.5
	var long := f1 - f0
	var turn := Basis(Vector3.UP, -s * PI / 2.0)                  # a part's +z looks into the car
	k.blob("fabric", PANEL.lightened(0.05), V(mid - 0.03, belt - 0.14, x) + into * 0.004, Vector3(long * 0.4, 0.09, 0.012), turn, 0.3, 18, 8)
	k.tube("metal", Color(0.42, 0.42, 0.43), PackedVector3Array([V(f0 + 0.06, belt - 0.045, x) + into * 0.012, V(f1 - 0.1, belt - 0.045, x) + into * 0.012]), 0.003, 6)
	k.blob("leather", DARK, V(mid - 0.07, belt - 0.245, x) + into * 0.035, Vector3(long * 0.3, 0.028, 0.045), turn, 0.35, 16, 8)
	k.tube("leather", DARK, PackedVector3Array([V(mid + 0.1, belt - 0.235, x) + into * 0.05, V(mid + 0.17, belt - 0.2, x) + into * 0.055, V(mid + 0.21, belt - 0.13, x) + into * 0.03, V(mid + 0.22, belt - 0.09, x) + into * 0.005]), 0.013, 10)
	var lever := V(mid + 0.12, belt - 0.085, x) + into * 0.014
	k.blob("polymer", Color(0.02, 0.02, 0.02), lever, Vector3(0.05, 0.022, 0.006), turn, 0.4, 12, 6)
	k.blob("chrome", CHROME, lever + into * 0.009, Vector3(0.036, 0.008, 0.005), turn, 0.45, 12, 6)
	var hub := V(mid + 0.02, belt - 0.33, x) + into * 0.008
	k.cyl("polymer", DARK, hub, hub + into * 0.016, 0.022, 0.018, 16)
	var arm := V(0.075, -0.03)                                       # the winder's arm, forward and down
	k.tube("chrome", CHROME, PackedVector3Array([hub + into * 0.018, hub + into * 0.024 + arm * 0.5, hub + into * 0.024 + arm]), [0.007, 0.0055, 0.005], 8)
	k.lathe("polymer", Color(0.05, 0.05, 0.05), hub + into * 0.024 + arm, into, PackedVector2Array([Vector2(0.009, 0.0), Vector2(0.0125, 0.01), Vector2(0.0115, 0.024), Vector2(0.0, 0.028)]), 12)
	k.blob("polymer", DARK, V(mid - 0.05, belt - 0.47, x) + into * 0.02, Vector3(long * 0.33, 0.05, 0.026), turn, 0.3, 14, 6)   # map pocket
	var sp := V(f1 - 0.2, belt - 0.37, x) + into * 0.01
	k.cyl("polymer", Color(0.02, 0.02, 0.02), sp, sp + into * 0.004, 0.072, -1.0, 24)
	k.torus("polymer", Color(0.09, 0.09, 0.095), sp + into * 0.004, into, 0.074, 0.006, 26, 6)
	k.fine = true
	for i in 7:                                                     # the grille's slats, shorter toward top and bottom
		var y := (i - 3) * 0.019
		k.box("polymer", Color(0.08, 0.08, 0.085), sp + into * 0.006 + Vector3(0, y, 0), Vector3(2.0 * sqrt(0.07 * 0.07 - y * y), 0.005, 0.004), turn)
	k.fine = false


## Marigolds on a thread from the mirror, as half the city's taxis have.
static func garland(k: PartKit, at: Vector3) -> void:
	k.cyl("fabric", Color(0.7, 0.6, 0.4), at, at + Vector3(0, -0.1, 0), 0.0009, -1.0, 5)
	for i in 5:
		var c := Color(0.95, 0.42, 0.04) if i % 2 == 0 else Color(0.95, 0.66, 0.08)
		k.blob("fabric", c, at + Vector3(0, -0.04 - i * 0.0128, 0), Vector3(0.0085, 0.0068, 0.0085), Basis(Vector3.UP, i), 0.8, 9, 6)
	k.blob("fabric", Color(0.12, 0.3, 0.07), at + Vector3(0, -0.106, 0), Vector3(0.004, 0.009, 0.004), Basis(), 0.8, 7, 5)
