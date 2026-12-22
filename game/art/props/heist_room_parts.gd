class_name HeistRoomParts
extends RefCounted
## Furniture for the heist targets' rooms, part by part (D-1593). Unless a builder says otherwise: origin on the floor
## at the middle of its footprint, the back toward −z (a wall), the front +z. Colours are linear.

const STEEL := Color(0.34, 0.35, 0.36)
const DARK := Color(0.03, 0.031, 0.034)
const GREY := Color(0.2, 0.21, 0.22)
const BRASS := Color(0.45, 0.3, 0.08)
const WALNUT := Color(0.13, 0.062, 0.032)
const CREAM := Color(0.5, 0.47, 0.4)
const LEATHER := Color(0.05, 0.034, 0.026)


static func _glow(k: PartKit, bucket: String, c: Color, e := 1.2) -> void:
	if not k.custom_mats.has(bucket):
		k.custom_mats[bucket] = NightKit.glow_mat(c, e)


static func _screen(k: PartKit, at: Vector3, w: float, h: float, b: Basis, seed_v: int, camera := false) -> void:
	## A flat monitor: bezel, dark glass and what is on it (rows of text, or a grey camera picture).
	_glow(k, "scr_blue", Color(0.12, 0.3, 0.42), 0.9)
	_glow(k, "scr_grey", Color(0.2, 0.24, 0.24), 0.8)
	_glow(k, "scr_white", Color(0.6, 0.75, 0.8), 1.0)
	k.push(Transform3D(b, at))
	k.box("polymer", DARK, Vector3(0, 0, -0.015), Vector3(w + 0.03, h + 0.03, 0.035))
	k.box("scr_grey" if camera else "scr_blue", Color.WHITE, Vector3(0, 0, 0.004), Vector3(w, h, 0.004))
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	if camera:   # a corridor seen from its ceiling: walls drawn as dark wedges, a lit doorway, the time stamp
		k.box("polymer", Color(0.02, 0.022, 0.022), Vector3(-w * 0.34, -h * 0.05, 0.007), Vector3(w * 0.26, h * 0.86, 0.002), Basis(Vector3.BACK, -0.25))
		k.box("polymer", Color(0.02, 0.022, 0.022), Vector3(w * 0.36, -h * 0.02, 0.007), Vector3(w * 0.22, h * 0.86, 0.002), Basis(Vector3.BACK, 0.3))
		k.box("scr_white", Color.WHITE, Vector3(rng.randf_range(-0.06, 0.08) * w, h * 0.14, 0.008), Vector3(w * 0.08, h * 0.26, 0.002))
		k.box("scr_white", Color.WHITE, Vector3(-w * 0.32, -h * 0.42, 0.009), Vector3(w * 0.26, h * 0.035, 0.002))
	else:
		for i in 7:
			var l := rng.randf_range(0.2, 0.8) * w
			k.box("scr_white", Color.WHITE, Vector3(-w * 0.44 + l * 0.5, h * (0.36 - i * 0.12), 0.008), Vector3(l, h * 0.03, 0.002))
	k.pop()


## A cash machine, 0.8 × 1.9 × 0.7: steel fascia, a tilted lit screen, the keypad, card and cash slots, a lit header.
static func atm(k: PartKit) -> void:
	_glow(k, "atm_head", Color(0.1, 0.42, 0.5), 1.6)
	k.box("paint", Color(0.05, 0.12, 0.16), Vector3(0, 0.95, -0.04), Vector3(0.8, 1.9, 0.6))
	k.box("metal", STEEL, Vector3(0, 0.55, 0.27), Vector3(0.74, 1.0, 0.03))
	k.box("atm_head", Color.WHITE, Vector3(0, 1.74, 0.265), Vector3(0.7, 0.2, 0.02))
	k.box("paint", Color(0.6, 0.62, 0.6), Vector3(0, 1.74, 0.277), Vector3(0.34, 0.07, 0.006))
	k.box("polymer", DARK, Vector3(0, 1.33, 0.24), Vector3(0.7, 0.5, 0.06))
	_screen(k, Vector3(-0.08, 1.36, 0.285), 0.36, 0.27, Basis(Vector3.RIGHT, -0.12), 5)
	for i in 4:                                                  # soft keys either side
		for s: float in [-0.3, 0.14]:
			k.box("metal", STEEL, Vector3(s, 1.27 + i * 0.06, 0.28), Vector3(0.03, 0.022, 0.012))
	k.box("metal", STEEL * 1.1, Vector3(0, 1.0, 0.36), Vector3(0.62, 0.03, 0.2), Basis(Vector3.RIGHT, 0.22))
	for r in 4:
		for c in 4:
			k.box("polymer", Color(0.5, 0.5, 0.48) if c < 3 else Color(0.5, 0.36, 0.05), Vector3(-0.13 + c * 0.05, 1.03 - r * 0.011, 0.30 + r * 0.04), Vector3(0.036, 0.016, 0.03))
	k.box("polymer", DARK, Vector3(0.24, 1.12, 0.275), Vector3(0.12, 0.05, 0.03))
	k.box("atm_head", Color.WHITE, Vector3(0.24, 1.12, 0.292), Vector3(0.08, 0.008, 0.004))
	k.box("polymer", DARK, Vector3(0, 0.82, 0.292), Vector3(0.36, 0.07, 0.02))
	k.box("metal_dark", DARK, Vector3(0, 0.04, 0.02), Vector3(0.76, 0.08, 0.62))


## A two-seat waiting sofa 1.7 × 0.8 × 0.8: a steel frame on four legs, leather seat and back cushions with a seam.
static func sofa(k: PartKit, col: Color) -> void:
	for sx: float in [-0.76, 0.76]:
		k.tube("metal", STEEL, PackedVector3Array([Vector3(sx, 0.0, 0.32), Vector3(sx, 0.58, 0.32), Vector3(sx, 0.58, -0.34), Vector3(sx, 0.0, -0.34)]), 0.016, 8)
		k.blob("leather", col.darkened(0.1), Vector3(sx, 0.6, 0.0), Vector3(0.05, 0.025, 0.33), Basis(), 0.4, 10, 6)
	k.box("metal", STEEL, Vector3(0, 0.27, 0.0), Vector3(1.5, 0.03, 0.62))
	for sx: float in [-0.37, 0.37]:
		k.blob("leather", col, Vector3(sx, 0.36, 0.04), Vector3(0.36, 0.09, 0.33), Basis(), 0.3, 16, 8)
		k.blob("leather", col, Vector3(sx, 0.64, -0.27), Vector3(0.36, 0.24, 0.085), Basis(Vector3.RIGHT, -0.16), 0.3, 16, 8)
		k.cyl("leather", col.darkened(0.4), Vector3(sx - 0.33, 0.448, 0.1), Vector3(sx + 0.33, 0.448, 0.1), 0.004, -1.0, 5)


## An indoor palm in a square planter, 0.6 wide, 1.9 tall: the trough, soil, arching fronds of narrow leaflets.
static func palm(k: PartKit, seed_v: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	k.box("paint_matte", Color(0.09, 0.09, 0.095), Vector3(0, 0.24, 0), Vector3(0.46, 0.48, 0.46))
	k.box("raw", Color(0.03, 0.02, 0.013), Vector3(0, 0.475, 0), Vector3(0.42, 0.03, 0.42))
	for i in 11:
		var a := i * 2.4 + rng.randf() * 0.4
		var out := Vector3(cos(a), 0, sin(a))
		var tall := rng.randf_range(1.0, 1.75)
		var reach := rng.randf_range(0.18, 0.42)
		var pts := PackedVector3Array()
		for s in 6:
			var t := s / 5.0
			pts.append(Vector3(0, 0.48, 0) + out * (0.03 + reach * t * t) + Vector3.UP * (tall - 0.48) * (t - 0.25 * t * t * t))
		var green := Color(0.02, 0.07, 0.02) * rng.randf_range(0.7, 1.5)
		k.tube("polymer", Color(0.05, 0.08, 0.02), pts, 0.006, 5)
		var side := out.cross(Vector3.UP)
		for s in 9:
			var t := 0.4 + s * 0.066
			var at := pts[4].lerp(pts[5], (t - 0.8) / 0.2) if t > 0.8 else pts[int(t * 5)].lerp(pts[int(t * 5) + 1], t * 5 - int(t * 5))
			for sd: float in [-1.0, 1.0]:
				var tip := at + side * sd * 0.2 * (1.25 - t) * 1.6 + out * 0.07 + Vector3.DOWN * 0.05
				k.tube("polymer", green, PackedVector3Array([at, at.lerp(tip, 0.5) + Vector3.UP * 0.015, tip]), [0.004, 0.013, 0.001], 4)


## A cork notice board on the wall (origin at its middle on the wall, 1.5 × 0.95): an aluminium frame, notices, pins.
static func notice_board(k: PartKit, seed_v: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	k.box("raw", Color(0.25, 0.15, 0.07), Vector3(0, 0, 0.012), Vector3(1.44, 0.9, 0.016))
	for s: float in [-1.0, 1.0]:
		k.box("metal", STEEL, Vector3(0, s * 0.46, 0.015), Vector3(1.5, 0.03, 0.03))
		k.box("metal", STEEL, Vector3(s * 0.735, 0, 0.015), Vector3(0.03, 0.95, 0.03))
	for i in 9:
		var at := Vector3(-0.54 + (i % 5) * 0.27, 0.2 - (i / 5) * 0.42 + rng.randf_range(-0.03, 0.03), 0.022 + i * 0.0004)
		var b := Basis(Vector3.BACK, rng.randf_range(-0.05, 0.05))
		var paper: Color = [Color(0.72, 0.71, 0.66), Color(0.66, 0.6, 0.32), Color(0.4, 0.58, 0.62), Color(0.7, 0.7, 0.68)][rng.randi() % 4]
		k.box("paint_matte", paper, at, Vector3(0.2, 0.29, 0.001), b)
		k.box("paint_matte", Color(0.05, 0.09, 0.16), at + b * Vector3(0, 0.11, 0.001), Vector3(0.14, 0.022, 0.001), b)
		for l in 6:
			var lw := rng.randf_range(0.08, 0.16)
			k.box("paint_matte", Color(0.16, 0.16, 0.17), at + b * Vector3(-0.08 + lw * 0.5, 0.07 - l * 0.03, 0.001), Vector3(lw, 0.006, 0.001), b)
		k.blob("polymer", Color(0.04, 0.2, 0.4), at + b * Vector3(0, 0.135, 0.008), Vector3.ONE * 0.008, Basis(), 1.0, 8, 5)


## A water cooler, 0.36 square, 1.3 tall: a white cabinet, two taps over a drip tray, a blue bottle, a cup tube.
static func water_cooler(k: PartKit) -> void:
	k.box("paint", Color(0.6, 0.61, 0.6), Vector3(0, 0.48, 0), Vector3(0.32, 0.92, 0.32))
	k.box("polymer", DARK, Vector3(0, 0.72, 0.15), Vector3(0.24, 0.24, 0.03))
	for s: float in [-0.05, 0.05]:
		k.box("polymer", Color(0.05, 0.2, 0.5) if s < 0 else Color(0.5, 0.2, 0.02), Vector3(s, 0.79, 0.18), Vector3(0.03, 0.035, 0.05))
	k.box("metal", STEEL, Vector3(0, 0.605, 0.18), Vector3(0.22, 0.012, 0.09))
	k.lathe("glass", Color(0.12, 0.3, 0.45, 0.55), Vector3(0, 0.94, 0), Vector3.UP, PackedVector2Array([
		Vector2(0.05, 0.0), Vector2(0.06, 0.05), Vector2(0.135, 0.09), Vector2(0.14, 0.16), Vector2(0.132, 0.2), Vector2(0.14, 0.24),
		Vector2(0.14, 0.36), Vector2(0.12, 0.4), Vector2(0.0, 0.405)]), 20)
	k.cyl("paint", Color(0.66, 0.66, 0.64), Vector3(0.19, 0.7, 0.05), Vector3(0.19, 1.05, 0.05), 0.035, -1.0, 12)


## Three four-drawer filing cabinets side by side (1.4 × 1.32 × 0.6): label holders, bar handles, one drawer ajar,
## box files and a tray on top.
static func filing(k: PartKit, seed_v: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	var body: Color = [Color(0.2, 0.22, 0.2), Color(0.24, 0.24, 0.23), Color(0.1, 0.13, 0.16)][seed_v % 3]
	for c in 3:
		var x := (c - 1) * 0.47
		k.box("paint", body, Vector3(x, 0.66, -0.02), Vector3(0.46, 1.32, 0.56))
		for d in 4:
			var out := 0.14 if c == seed_v % 3 and d == 2 else 0.0
			var at := Vector3(x, 0.17 + d * 0.32, 0.27 + out)
			k.box("paint", body * 1.12, at, Vector3(0.42, 0.295, 0.022))
			k.box("metal", STEEL, at + Vector3(0, -0.03, 0.025), Vector3(0.14, 0.014, 0.014))
			for s: float in [-0.06, 0.06]:
				k.box("metal", STEEL, at + Vector3(s, -0.03, 0.016), Vector3(0.01, 0.012, 0.016))
			k.box("metal", STEEL, at + Vector3(0, 0.06, 0.012), Vector3(0.09, 0.045, 0.004))
			k.box("paint_matte", Color(0.7, 0.69, 0.62), at + Vector3(0, 0.06, 0.015), Vector3(0.076, 0.032, 0.002))
			if out > 0.0:
				for f in 8:
					k.box("paint_matte", Color(0.5, 0.38, 0.2) * rng.randf_range(0.8, 1.2), at + Vector3(0, 0.02, -0.02 - f * 0.014), Vector3(0.36, 0.28, 0.004))
	for b in 5:
		k.box("paint_matte", [Color(0.05, 0.06, 0.09), Color(0.16, 0.05, 0.04), Color(0.06, 0.1, 0.08)][b % 3], Vector3(-0.6 + b * 0.085, 1.475, -0.06), Vector3(0.075, 0.31, 0.27))
		k.box("paint_matte", Color(0.65, 0.64, 0.58), Vector3(-0.6 + b * 0.085, 1.5, 0.077), Vector3(0.05, 0.1, 0.002))
	k.box("polymer", DARK, Vector3(0.4, 1.35, 0.0), Vector3(0.26, 0.05, 0.34))
	k.box("paint_matte", Color(0.7, 0.7, 0.66), Vector3(0.4, 1.385, 0.0), Vector3(0.21, 0.02, 0.297), Basis(Vector3.UP, 0.05))


## Three server cabinets in a row (1.86 × 2.1 × 0.9): perforated doors with handles, equipment behind them with rows of
## small green and blue lights, a cable ladder over the top.
static func server_racks(k: PartKit, seed_v: int) -> void:
	_glow(k, "led_green", Color(0.1, 0.9, 0.35), 2.2)
	_glow(k, "led_blue", Color(0.15, 0.5, 1.0), 2.4)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	for c in 3:
		var x := (c - 1) * 0.62
		k.box("paint", Color(0.022, 0.023, 0.025), Vector3(x, 1.03, -0.03), Vector3(0.6, 2.02, 0.82))
		for sx: float in [-0.285, 0.285]:
			k.box("paint", Color(0.05, 0.052, 0.055), Vector3(x + sx, 1.03, 0.4), Vector3(0.03, 1.98, 0.05))
		var y := 0.14
		while y < 1.92:
			var h: float = [0.044, 0.088, 0.088, 0.176][rng.randi() % 4]
			var tone := rng.randf_range(0.03, 0.09)
			k.box("metal", Color(tone, tone, tone * 1.05), Vector3(x, y + h * 0.5, 0.39), Vector3(0.52, h - 0.006, 0.02))
			var kind := rng.randi() % 3
			if kind == 0:                                        # a row of drives
				for i in 8:
					k.box("polymer", DARK, Vector3(x - 0.21 + i * 0.06, y + h * 0.5, 0.402), Vector3(0.052, h * 0.75, 0.006))
					k.box("led_green" if rng.randf() < 0.8 else "led_blue", Color.WHITE, Vector3(x - 0.225 + i * 0.06, y + h * 0.25, 0.407), Vector3(0.006, 0.006, 0.003))
			elif kind == 1:                                      # a switch with its patch leads
				for i in 12:
					k.box("led_green", Color.WHITE, Vector3(x - 0.22 + i * 0.038, y + h * 0.78, 0.402), Vector3(0.005, 0.005, 0.003))
				for i in 5:
					var px := x - 0.2 + i * 0.085
					k.tube("rubber", [Color(0.02, 0.1, 0.3), Color(0.3, 0.2, 0.02), Color(0.04, 0.16, 0.06)][i % 3], PackedVector3Array([
						Vector3(px, y + h * 0.4, 0.4), Vector3(px + 0.02, y - 0.03, 0.43), Vector3(px + 0.1, y - 0.05, 0.42)]), 0.0035, 5)
			else:
				k.box("led_blue", Color.WHITE, Vector3(x + 0.22, y + h * 0.5, 0.402), Vector3(0.012, 0.012, 0.003))
			y += h + 0.006
		k.box("metal", STEEL, Vector3(x + 0.27, 1.05, 0.43), Vector3(0.016, 0.16, 0.02))
	for sz: float in [-0.12, 0.12]:
		k.box("metal", STEEL * 0.8, Vector3(0, 2.25, sz), Vector3(1.86, 0.04, 0.02))
	for i in 8:
		k.box("metal", STEEL * 0.8, Vector3(-0.82 + i * 0.235, 2.24, 0), Vector3(0.02, 0.02, 0.24))
	for i in 5:
		k.tube("rubber", [DARK, Color(0.02, 0.07, 0.2)][i % 2], PackedVector3Array([Vector3(-0.92, 2.27, -0.08 + i * 0.035), Vector3(0.0, 2.275, -0.07 + i * 0.03), Vector3(0.92, 2.27, -0.08 + i * 0.035)]), 0.013, 6)


## The guards' desk with its wall of screens (2.8 × 2.2 × 1.0): eight camera pictures in a steel frame, a long desk, two
## working monitors, a keyboard, a joystick, a radio on charge, a tea glass, and a swivel chair in front.
static func monitor_wall(k: PartKit, seed_v: int) -> void:
	k.box("wood", WALNUT * 1.6, Vector3(0, 0.74, 0.05), Vector3(2.8, 0.04, 0.8))
	for sx: float in [-1.36, 0.0, 1.36]:
		k.box("paint", GREY * 0.5, Vector3(sx, 0.36, 0.0), Vector3(0.04, 0.72, 0.66))
	k.box("paint", GREY * 0.5, Vector3(0, 0.45, -0.3), Vector3(2.7, 0.5, 0.02))
	for sx: float in [-1.3, 1.3]:
		k.box("metal_dark", DARK, Vector3(sx, 1.5, -0.42), Vector3(0.05, 1.5, 0.05))
	for y: float in [1.18, 1.62, 2.06]:
		k.box("metal_dark", DARK, Vector3(0, y, -0.43), Vector3(2.65, 0.03, 0.03))
	for i in 8:
		_screen(k, Vector3(-0.98 + (i % 4) * 0.655, 1.4 + (i / 4) * 0.44, -0.37), 0.6, 0.38, Basis(Vector3.RIGHT, 0.05), seed_v + i, true)
	for sx: float in [-0.42, 0.42]:
		k.cyl("metal_dark", DARK, Vector3(sx, 0.76, -0.1), Vector3(sx, 0.9, -0.1), 0.02, -1.0, 8)
		k.box("metal_dark", DARK, Vector3(sx, 0.766, -0.08), Vector3(0.24, 0.012, 0.18))
		_screen(k, Vector3(sx, 1.02, -0.07), 0.52, 0.3, Basis(Vector3.UP, -sx * 0.4), seed_v + 40 + int(sx * 10))
	k.box("polymer", DARK, Vector3(0.0, 0.772, 0.24), Vector3(0.44, 0.02, 0.15))
	for r in 4:
		k.box("polymer", Color(0.09, 0.09, 0.095), Vector3(0.0, 0.784, 0.19 + r * 0.033), Vector3(0.41, 0.006, 0.025))
	k.box("polymer", DARK, Vector3(0.7, 0.79, 0.22), Vector3(0.18, 0.05, 0.16))
	k.cyl("polymer", DARK, Vector3(0.7, 0.81, 0.22), Vector3(0.72, 0.89, 0.2), 0.012, -1.0, 8)
	k.box("polymer", DARK, Vector3(-1.05, 0.79, 0.12), Vector3(0.1, 0.06, 0.1))
	k.box("polymer", Color(0.05, 0.05, 0.055), Vector3(-1.05, 0.88, 0.12), Vector3(0.06, 0.15, 0.035))
	k.cyl("polymer", DARK, Vector3(-1.07, 0.95, 0.12), Vector3(-1.07, 1.06, 0.12), 0.005, -1.0, 6)
	k.cyl("glass", Color(0.35, 0.15, 0.04, 0.8), Vector3(1.08, 0.762, 0.2), Vector3(1.08, 0.84, 0.2), 0.026, 0.032, 14)
	k.push(Transform3D(Basis(Vector3.UP, 0.5), Vector3(0.2, 0, 0.85)))
	swivel_chair(k)
	k.pop()


## A swivel chair facing −z: five-star base on castors, gas column, a padded seat, a curved mesh back, armrests.
static func swivel_chair(k: PartKit) -> void:
	for i in 5:
		var a := i * TAU / 5
		var d := Vector3(cos(a), 0, sin(a))
		k.cyl("metal_dark", DARK, Vector3(0, 0.1, 0), d * 0.3 + Vector3(0, 0.07, 0), 0.02, 0.014, 6)
		k.cyl("rubber", DARK, d * 0.3 + Vector3(-0.015, 0.03, 0), d * 0.3 + Vector3(0.015, 0.03, 0), 0.03, -1.0, 10)
	k.cyl("metal", STEEL, Vector3(0, 0.1, 0), Vector3(0, 0.43, 0), 0.025, -1.0, 10)
	k.blob("fabric", Color(0.035, 0.037, 0.042), Vector3(0, 0.48, 0), Vector3(0.24, 0.045, 0.24), Basis(), 0.4, 16, 7)
	k.blob("fabric", Color(0.04, 0.042, 0.048), Vector3(0, 0.82, 0.24), Vector3(0.22, 0.28, 0.035), Basis(Vector3.RIGHT, 0.12), 0.35, 16, 8)
	k.box("metal_dark", DARK, Vector3(0, 0.56, 0.25), Vector3(0.05, 0.22, 0.02))
	for sx: float in [-0.27, 0.27]:
		k.box("polymer", DARK, Vector3(sx, 0.58, 0.04), Vector3(0.02, 0.18, 0.04))
		k.box("polymer", DARK, Vector3(sx, 0.68, 0.0), Vector3(0.05, 0.025, 0.24))


## A framed picture on the wall (origin at its middle on the wall, `w` × `h`): a stepped gilt frame, a mount and a
## painted scene of our own: hills, water, a low sun, a boat; `seed_v` varies them. A brass picture light above.
static func painting(k: PartKit, w: float, h: float, seed_v: int) -> void:
	_glow(k, "pic_lamp", Color(1.0, 0.8, 0.5), 2.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v * 31 + 7
	for s: float in [-1.0, 1.0]:
		k.box("metal", BRASS, Vector3(0, s * (h * 0.5 + 0.03), 0.025), Vector3(w + 0.14, 0.07, 0.05))
		k.box("metal", BRASS, Vector3(s * (w * 0.5 + 0.03), 0, 0.025), Vector3(0.07, h + 0.14, 0.05))
		k.box("metal", BRASS * 0.6, Vector3(0, s * (h * 0.5 - 0.002), 0.03), Vector3(w, 0.012, 0.03))
		k.box("metal", BRASS * 0.6, Vector3(s * (w * 0.5 - 0.002), 0, 0.03), Vector3(0.012, h, 0.03))
	var hue := rng.randf_range(0.05, 0.62)
	var sky := Color.from_hsv(hue, 0.35, 0.42)
	for i in 10:                                                 # the sky, brushed in bands
		k.box("paint_matte", sky.lerp(Color(0.55, 0.36, 0.16), i / 10.0 * 0.8).darkened(rng.randf() * 0.12), Vector3(0, h * (0.47 - i * 0.055), 0.014), Vector3(w, h * 0.058, 0.002), Basis(Vector3.BACK, rng.randf_range(-0.004, 0.004)))
	k.cyl("paint_matte", Color(0.75, 0.52, 0.22), Vector3(w * 0.18, h * 0.12, 0.0152), Vector3(w * 0.18, h * 0.12, 0.0165), h * 0.055, -1.0, 24)
	for layer in 3:                                              # three ranges of hills, nearer ones darker
		var col := Color.from_hsv(hue + 0.08, 0.4, 0.2 - layer * 0.055)
		for i in 14:
			var x := -w * 0.5 + (i + 0.5) * w / 14.0
			var top := h * (0.03 - layer * 0.07) + h * 0.09 * sin(i * (0.5 + layer * 0.22) + seed_v + layer * 2.0)
			var base := -h * 0.2
			k.box("paint_matte", col.lightened(rng.randf() * 0.05), Vector3(x, (top + base) * 0.5, 0.0166 + layer * 0.0008), Vector3(w / 13.6, top - base, 0.0012), Basis(Vector3.BACK, 0.0))
	for i in 7:                                                  # water catching the light
		k.box("paint_matte", Color.from_hsv(hue, 0.4, 0.14 + 0.03 * (i % 3)), Vector3(0, -h * (0.22 + i * 0.042), 0.0195), Vector3(w, h * 0.046, 0.001))
		k.box("paint_matte", Color(0.55, 0.38, 0.16), Vector3(w * (0.18 + rng.randf_range(-0.04, 0.04)), -h * (0.22 + i * 0.04), 0.0205), Vector3(w * rng.randf_range(0.04, 0.12), h * 0.007, 0.001))
	var bx := -w * rng.randf_range(0.08, 0.3)
	k.box("paint_matte", Color(0.03, 0.02, 0.015), Vector3(bx, -h * 0.29, 0.021), Vector3(w * 0.14, h * 0.022, 0.001))
	k.box("paint_matte", Color(0.42, 0.36, 0.26), Vector3(bx, -h * 0.2, 0.021), Vector3(w * 0.05, h * 0.15, 0.001), Basis(Vector3.BACK, 0.12))
	k.tube("metal", BRASS, PackedVector3Array([Vector3(0, h * 0.5 + 0.06, 0.03), Vector3(0, h * 0.5 + 0.15, 0.07), Vector3(0, h * 0.5 + 0.13, 0.17)]), 0.008, 7)
	k.cyl("metal", BRASS, Vector3(-w * 0.22, h * 0.5 + 0.125, 0.17), Vector3(w * 0.22, h * 0.5 + 0.125, 0.17), 0.022, -1.0, 12)
	k.box("pic_lamp", Color.WHITE, Vector3(0, h * 0.5 + 0.105, 0.17), Vector3(w * 0.4, 0.006, 0.02))
	k.box("metal", BRASS, Vector3(0, -h * 0.5 - 0.13, 0.006), Vector3(0.16, 0.04, 0.006))


## A fire extinguisher on its wall bracket (origin on the floor line at the wall): cylinder, valve, hose, sign above.
static func extinguisher(k: PartKit) -> void:
	var red := Color(0.32, 0.018, 0.014)
	k.lathe("paint", red, Vector3(0, 0.45, 0.1), Vector3.UP, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.07, 0.0), Vector2(0.075, 0.02),
		Vector2(0.075, 0.42), Vector2(0.055, 0.48), Vector2(0.025, 0.5), Vector2(0.0, 0.5)]), 18)
	k.box("paint_matte", Color(0.6, 0.6, 0.56), Vector3(0, 0.68, 0.172), Vector3(0.09, 0.14, 0.006))
	k.box("metal", STEEL, Vector3(0, 0.98, 0.1), Vector3(0.03, 0.05, 0.03))
	k.box("metal_dark", DARK, Vector3(0, 1.01, 0.13), Vector3(0.022, 0.014, 0.12), Basis(Vector3.RIGHT, 0.15))
	k.tube("rubber", DARK, PackedVector3Array([Vector3(0.02, 0.97, 0.1), Vector3(0.1, 0.95, 0.12), Vector3(0.1, 0.75, 0.13), Vector3(0.085, 0.58, 0.13)]), 0.01, 7)
	k.box("metal_dark", DARK, Vector3(0, 0.8, 0.02), Vector3(0.1, 0.05, 0.03))
	k.box("paint_matte", Color(0.4, 0.03, 0.02), Vector3(0, 1.5, 0.006), Vector3(0.2, 0.3, 0.006))
	k.box("paint_matte", Color(0.68, 0.68, 0.64), Vector3(0, 1.52, 0.01), Vector3(0.05, 0.14, 0.003))
	k.box("paint_matte", Color(0.68, 0.68, 0.64), Vector3(0, 1.41, 0.01), Vector3(0.13, 0.02, 0.003))


## A jewellery case, 1.5 × 1.1 × 0.62: a walnut plinth, a glass box with brass edges and a warm strip light; inside on
## a dark velvet step, necklaces on busts, a row of ring cushions, bangles.
static func jewel_case(k: PartKit, seed_v: int) -> void:
	_glow(k, "case_light", Color(1.0, 0.86, 0.62), 2.2)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	k.box("metal_dark", DARK, Vector3(0, 0.04, 0), Vector3(1.4, 0.08, 0.52))
	k.box("wood", WALNUT, Vector3(0, 0.36, 0), Vector3(1.5, 0.56, 0.62))
	for i in 3:
		k.box("wood", WALNUT * 1.5, Vector3(-0.48 + i * 0.48, 0.36, 0.312), Vector3(0.42, 0.42, 0.012))
	var velvet := Color(0.016, 0.02, 0.05)
	k.box("fabric", velvet, Vector3(0, 0.655, 0), Vector3(1.44, 0.03, 0.56))
	k.box("fabric", velvet, Vector3(0, 0.72, -0.14), Vector3(1.4, 0.12, 0.24))
	for sx: float in [-0.74, 0.74]:
		for sz: float in [-0.3, 0.3]:
			k.box("metal", BRASS, Vector3(sx, 0.88, sz), Vector3(0.014, 0.46, 0.014))
	for sz: float in [-0.3, 0.3]:
		k.box("metal", BRASS, Vector3(0, 1.1, sz), Vector3(1.5, 0.014, 0.014))
		k.box("glass", Color(0.4, 0.5, 0.5, 0.12), Vector3(0, 0.88, sz), Vector3(1.47, 0.43, 0.006))
	for sx: float in [-0.74, 0.74]:
		k.box("metal", BRASS, Vector3(sx, 1.1, 0), Vector3(0.014, 0.014, 0.62))
	k.box("glass", Color(0.4, 0.5, 0.5, 0.12), Vector3(0, 1.104, 0), Vector3(1.47, 0.008, 0.6))
	k.box("case_light", Color.WHITE, Vector3(0, 1.085, 0.28), Vector3(1.4, 0.01, 0.014))
	var gold := Color(0.75, 0.42, 0.08)
	for i in 3:                                                  # necklaces on velvet busts
		var c := Vector3(-0.48 + i * 0.48, 0.78, -0.14)
		k.blob("fabric", velvet * 2.4, c + Vector3(0, 0.07, 0), Vector3(0.09, 0.09, 0.045), Basis(), 0.7, 14, 8)
		k.cyl("fabric", velvet * 2.4, c + Vector3(0, 0.13, 0), c + Vector3(0, 0.2, 0), 0.034, 0.03, 12)
		for b in 17:
			var a := PI * (0.08 + 0.84 * b / 16.0)
			var p := c + Vector3(cos(a) * 0.066, 0.13 - sin(a) * 0.085, 0.05 + 0.006 * sin(a))
			k.blob("metal", gold if i != 1 else Color(0.7, 0.72, 0.74), p, Vector3.ONE * (0.006 + 0.004 * sin(a)), Basis(), 1.0, 8, 5)
		k.blob("glass", [Color(0.02, 0.4, 0.2, 0.9), Color(0.1, 0.3, 0.8, 0.9), Color(0.5, 0.25, 0.7, 0.9)][i], c + Vector3(0, 0.032, 0.066), Vector3(0.011, 0.015, 0.008), Basis(), 0.6, 8, 5)
	for i in 10:                                                 # ring cushions
		var c := Vector3(-0.58 + i * 0.128, 0.685, 0.12)
		k.blob("fabric", Color(0.35, 0.33, 0.3), c, Vector3(0.036, 0.018, 0.036), Basis(), 0.4, 10, 5)
		k.torus("metal", gold if rng.randf() < 0.6 else Color(0.7, 0.72, 0.74), c + Vector3(0, 0.022, 0), Vector3(0.2, 0.0, 1).normalized(), 0.011, 0.002, 14, 5)
		k.blob("glass", Color.from_hsv(rng.randf_range(0.3, 0.8), 0.6, 0.7, 0.9), c + Vector3(0, 0.036, 0), Vector3.ONE * 0.005, Basis(), 1.6, 6, 4)
	for i in 5:
		k.torus("metal", gold, Vector3(-0.4 + i * 0.2, 0.695, 0.22), Vector3.UP, 0.03, 0.004, 20, 6)


## A sculpture on a plinth behind a rope (0.9 square, 2.3 tall): `seed_v` picks a dancer's twisting column, a bronze
## horse's head, or a stone wheel of a chariot. Our own shapes.
static func statue(k: PartKit, seed_v: int) -> void:
	k.box("raw", Color(0.3, 0.28, 0.24), Vector3(0, 0.06, 0), Vector3(0.9, 0.12, 0.9))
	k.box("raw", Color(0.36, 0.34, 0.3), Vector3(0, 0.5, 0), Vector3(0.66, 0.78, 0.66))
	k.box("raw", Color(0.3, 0.28, 0.24), Vector3(0, 0.92, 0), Vector3(0.76, 0.07, 0.76))
	k.box("metal", BRASS, Vector3(0, 0.62, 0.334), Vector3(0.24, 0.1, 0.006))
	var bronze := Color(0.09, 0.055, 0.025)
	match seed_v % 3:
		0:                                                       # a carved wheel: rim, hub, eight thick spokes
			var stone := Color(0.42, 0.3, 0.17)
			var c := Vector3(0, 1.52, 0)
			k.torus("raw", stone, c, Vector3.BACK, 0.46, 0.055, 40, 10)
			k.torus("raw", stone * 0.85, c, Vector3.BACK, 0.38, 0.018, 36, 6)
			k.cyl("raw", stone, c + Vector3(0, 0, -0.09), c + Vector3(0, 0, 0.09), 0.1, -1.0, 24)
			k.blob("raw", stone, c + Vector3(0, 0, 0.09), Vector3(0.06, 0.06, 0.03), Basis(), 1.0, 14, 7)
			for i in 8:
				var a := i * TAU / 8
				var d := Vector3(cos(a), sin(a), 0)
				k.lathe("raw", stone, c + d * 0.09, d, PackedVector2Array([Vector2(0.03, 0), Vector2(0.05, 0.12), Vector2(0.022, 0.2), Vector2(0.04, 0.26), Vector2(0.02, 0.33)]), 12)
				k.blob("raw", stone * 1.1, c + d * 0.24 + Vector3(0, 0, 0.035), Vector3(0.03, 0.03, 0.02), Basis(), 1.0, 10, 5)
			k.box("raw", stone * 0.8, Vector3(0, 1.0, 0), Vector3(0.4, 0.1, 0.24))
		1:                                                       # a horse's head and neck
			var pts := PackedVector3Array([Vector3(-0.12, 0.95, 0), Vector3(-0.08, 1.25, 0), Vector3(0.0, 1.55, 0), Vector3(0.1, 1.74, 0)])
			k.tube("metal", bronze, pts, [0.2, 0.17, 0.125, 0.09], 18)
			k.tube("metal", bronze, PackedVector3Array([Vector3(0.03, 1.77, 0), Vector3(0.2, 1.7, 0), Vector3(0.36, 1.55, 0), Vector3(0.43, 1.46, 0)]), [0.085, 0.1, 0.06, 0.05], 16)
			for s: float in [-1.0, 1.0]:
				k.blob("metal", bronze, Vector3(0.02, 1.88, s * 0.05), Vector3(0.022, 0.07, 0.022), Basis(Vector3.RIGHT, s * 0.2), 1.2, 8, 6)
				k.blob("metal", bronze * 0.5, Vector3(0.18, 1.74, s * 0.083), Vector3(0.02, 0.014, 0.01), Basis(), 1.0, 8, 5)
				k.blob("metal", bronze * 0.4, Vector3(0.42, 1.48, s * 0.035), Vector3(0.012, 0.012, 0.012), Basis(), 1.0, 8, 5)
			for i in 14:
				var t := i / 13.0
				k.blob("metal", bronze * 0.8, Vector3(-0.27 + 0.26 * t, 1.1 + 0.74 * t, 0.012 * sin(i * 1.9)), Vector3(0.035, 0.075, 0.03), Basis(Vector3.BACK, -0.5 + 0.2 * t), 0.9, 8, 5)
		_:                                                       # a dancer as three turning ribbons round a core
			for r in 3:
				var pts := PackedVector3Array()
				var rad: Array = []
				for i in 22:
					var t := i / 21.0
					var a := r * TAU / 3 + t * 5.2
					var out := 0.24 * sin(PI * clampf(t * 1.05, 0.0, 1.0)) * (1.0 - 0.45 * t) + 0.035
					pts.append(Vector3(cos(a) * out, 0.96 + t * 1.2, sin(a) * out))
					rad.append(0.05 * (1.0 - 0.65 * t))
				k.tube("metal", bronze, pts, rad, 12)
			k.blob("metal", bronze, Vector3(0, 2.22, 0), Vector3(0.06, 0.08, 0.06), Basis(), 1.0, 14, 9)


## The gem cutter's bench (1.8 × 0.8): a white top, a microscope, a faceting wheel, a lens lamp, trays of stones, a scale.
static func gem_bench(k: PartKit) -> void:
	_glow(k, "lab_lamp", Color(0.9, 0.95, 1.0), 2.6)
	k.box("paint", Color(0.55, 0.56, 0.55), Vector3(0, 0.88, 0), Vector3(1.8, 0.04, 0.76))
	for sx: float in [-0.6, 0.6]:
		k.box("paint", Color(0.3, 0.33, 0.35), Vector3(sx, 0.44, -0.02), Vector3(0.5, 0.84, 0.66))
		for d in 3:
			k.box("paint", Color(0.36, 0.39, 0.41), Vector3(sx, 0.2 + d * 0.27, 0.315), Vector3(0.45, 0.24, 0.014))
			k.box("metal", STEEL, Vector3(sx, 0.27 + d * 0.27, 0.332), Vector3(0.16, 0.012, 0.018))
	var m := Vector3(-0.5, 0.9, 0.0)                             # the microscope
	k.box("paint", Color(0.55, 0.55, 0.53), m + Vector3(0, 0.02, 0), Vector3(0.18, 0.04, 0.24))
	k.tube("paint", Color(0.55, 0.55, 0.53), PackedVector3Array([m + Vector3(0, 0.03, -0.09), m + Vector3(0, 0.22, -0.11), m + Vector3(0, 0.33, -0.04)]), 0.022, 10)
	k.cyl("polymer", DARK, m + Vector3(0, 0.33, 0.0), m + Vector3(0, 0.2, 0.02), 0.024, 0.016, 14)
	for s: float in [-0.03, 0.03]:
		k.cyl("polymer", DARK, m + Vector3(s, 0.33, 0.0), m + Vector3(s, 0.42, 0.07), 0.016, 0.019, 12)
	k.box("polymer", DARK, m + Vector3(0, 0.12, 0.02), Vector3(0.13, 0.012, 0.12))
	for s: float in [-0.05, 0.05]:
		k.cyl("polymer", DARK, m + Vector3(s, 0.1, -0.1), m + Vector3(s * 1.6, 0.1, -0.1), 0.02, -1.0, 12)
	k.cyl("metal_dark", DARK, Vector3(0.12, 0.9, 0), Vector3(0.12, 0.96, 0), 0.14, -1.0, 26)   # the cutting wheel
	k.cyl("metal", STEEL * 1.3, Vector3(0.12, 0.96, 0), Vector3(0.12, 0.972, 0), 0.12, -1.0, 26)
	k.cyl("metal", BRASS, Vector3(0.3, 0.9, -0.05), Vector3(0.3, 1.15, -0.05), 0.008, -1.0, 8)
	k.cyl("metal", BRASS, Vector3(0.3, 1.02, -0.05), Vector3(0.17, 0.985, 0.0), 0.006, -1.0, 8)
	k.tube("metal_dark", DARK, PackedVector3Array([Vector3(0.62, 0.9, -0.3), Vector3(0.6, 1.3, -0.26), Vector3(0.34, 1.42, 0.0)]), 0.01, 7)
	k.torus("paint", Color(0.55, 0.55, 0.53), Vector3(0.28, 1.38, 0.05), Vector3(0.2, 1, 0.3).normalized(), 0.09, 0.016, 26, 8)
	k.cyl("glass", Color(0.6, 0.7, 0.75, 0.2), Vector3(0.28, 1.376, 0.05), Vector3(0.28, 1.384, 0.052), 0.085, -1.0, 24)
	k.cyl("lab_lamp", Color.WHITE, Vector3(0.28, 1.362, 0.046), Vector3(0.28, 1.366, 0.047), 0.086, -1.0, 24)
	for t in 2:
		var c := Vector3(0.62 + t * 0.0, 0.905, 0.02 + t * 0.2)
		k.box("wood", WALNUT, c, Vector3(0.34, 0.016, 0.17))
		for i in 18:
			k.blob("glass", Color.from_hsv(fmod(0.33 + i * 0.13, 0.55) + 0.3, 0.6, 0.7, 0.9), c + Vector3(-0.14 + (i % 6) * 0.056, 0.014, -0.05 + (i / 6) * 0.05), Vector3.ONE * 0.008, Basis(), 1.6, 6, 4)


## Two brass queue posts with a sagging rope between them, 1.6 apart along x.
static func queue_rope(k: PartKit) -> void:
	for sx: float in [-0.8, 0.8]:
		k.lathe("metal", BRASS, Vector3(sx, 0, 0), Vector3.UP, PackedVector2Array([Vector2(0.15, 0.0), Vector2(0.155, 0.02), Vector2(0.06, 0.045),
			Vector2(0.022, 0.07), Vector2(0.02, 0.9), Vector2(0.032, 0.91), Vector2(0.032, 0.94), Vector2(0.018, 0.955), Vector2(0.03, 0.985), Vector2(0.0, 1.01)]), 18)
	var pts := PackedVector3Array()
	for i in 13:
		var t := i / 12.0
		pts.append(Vector3(-0.78 + 1.56 * t, 0.9 - 0.22 * 4.0 * t * (1.0 - t), 0))
	k.tube("fabric", Color(0.03, 0.04, 0.12), pts, 0.018, 8)


## A manager's desk (1.8 × 0.76 × 0.9; the sitter at −z): walnut with a leather inlay and brass pulls, a banker's lamp,
## a phone, a pen set, a blotter, a nameplate, and a high-backed leather chair behind it.
static func exec_desk(k: PartKit) -> void:
	_glow(k, "green_lamp", Color(0.25, 0.7, 0.3), 1.6)
	k.box("wood", WALNUT * 1.3, Vector3(0, 0.74, 0), Vector3(1.8, 0.05, 0.9))
	k.box("leather", Color(0.02, 0.05, 0.03), Vector3(0, 0.767, -0.08), Vector3(1.1, 0.004, 0.56))
	for sx: float in [-0.62, 0.62]:
		k.box("wood", WALNUT, Vector3(sx, 0.36, 0), Vector3(0.46, 0.72, 0.8))
		k.box("wood", WALNUT * 1.4, Vector3(sx, 0.38, 0.406), Vector3(0.36, 0.54, 0.014))
		for d in 3:
			k.box("wood", WALNUT * 1.4, Vector3(sx, 0.18 + d * 0.21, -0.406), Vector3(0.4, 0.18, 0.014))
			k.cyl("metal", BRASS, Vector3(sx - 0.05, 0.18 + d * 0.21, -0.425), Vector3(sx + 0.05, 0.18 + d * 0.21, -0.425), 0.006, -1.0, 7)
	k.box("wood", WALNUT, Vector3(0, 0.44, 0.36), Vector3(0.8, 0.54, 0.02))
	k.cyl("metal", BRASS, Vector3(0.62, 0.765, 0.05), Vector3(0.62, 0.785, 0.05), 0.08, 0.07, 20)
	k.cyl("metal", BRASS, Vector3(0.62, 0.78, 0.05), Vector3(0.62, 1.08, 0.05), 0.01, -1.0, 8)
	k.cyl("green_lamp", Color.WHITE, Vector3(0.5, 1.09, 0.02), Vector3(0.74, 1.09, 0.02), 0.055, -1.0, 16)
	k.box("polymer", DARK, Vector3(-0.62, 0.795, -0.05), Vector3(0.2, 0.05, 0.2))
	k.blob("polymer", DARK, Vector3(-0.67, 0.84, -0.05), Vector3(0.025, 0.02, 0.1), Basis(), 0.5, 10, 6)
	k.box("paint_matte", Color(0.66, 0.65, 0.6), Vector3(0.05, 0.772, -0.1), Vector3(0.21, 0.004, 0.297), Basis(Vector3.UP, 0.15))
	k.box("metal", BRASS, Vector3(0, 0.79, 0.34), Vector3(0.26, 0.05, 0.03), Basis(Vector3.RIGHT, -0.4))
	k.push(Transform3D(Basis(Vector3.UP, PI + 0.25), Vector3(0.05, 0, -0.8)))
	for i in 5:
		var a := i * TAU / 5
		k.cyl("metal", STEEL, Vector3(0, 0.1, 0), Vector3(cos(a) * 0.32, 0.05, sin(a) * 0.32), 0.02, -1.0, 7)
	k.cyl("metal", STEEL, Vector3(0, 0.1, 0), Vector3(0, 0.42, 0), 0.03, -1.0, 10)
	k.blob("leather", LEATHER, Vector3(0, 0.48, 0), Vector3(0.28, 0.07, 0.27), Basis(), 0.35, 16, 8)
	for i in 4:
		k.blob("leather", LEATHER, Vector3(0, 0.66 + i * 0.16, 0.25 + i * 0.02), Vector3(0.27 - i * 0.01, 0.095, 0.06), Basis(Vector3.RIGHT, 0.12), 0.4, 16, 7)
	for sx: float in [-0.31, 0.31]:
		k.blob("leather", LEATHER, Vector3(sx, 0.68, 0.0), Vector3(0.04, 0.03, 0.2), Basis(), 0.5, 10, 6)
		k.box("metal", STEEL, Vector3(sx, 0.56, 0.1), Vector3(0.02, 0.22, 0.03))
	k.pop()


## An air handler with its duct up the wall (1.4 × 1.9 × 0.8): louvred panels, a fan grille, a lagged pipe pair, gauge.
static func air_handler(k: PartKit) -> void:
	k.box("paint", Color(0.24, 0.27, 0.28), Vector3(0, 0.72, -0.02), Vector3(1.4, 1.2, 0.7))
	k.box("metal_dark", DARK, Vector3(0, 0.06, 0), Vector3(1.44, 0.12, 0.72))
	for i in 9:
		k.box("paint", Color(0.3, 0.33, 0.34), Vector3(-0.36, 0.32 + i * 0.085, 0.345), Vector3(0.56, 0.05, 0.03), Basis(Vector3.RIGHT, 0.5))
	k.cyl("polymer", DARK, Vector3(0.36, 0.72, 0.325), Vector3(0.36, 0.72, 0.335), 0.27, -1.0, 28)
	for r in 5:
		k.torus("metal", STEEL, Vector3(0.36, 0.72, 0.35), Vector3.BACK, 0.05 + r * 0.055, 0.005, 28, 5)
	for i in 5:
		var a := i * TAU / 5
		k.box("metal", STEEL * 0.6, Vector3(0.36 + cos(a) * 0.12, 0.72 + sin(a) * 0.12, 0.34), Vector3(0.2, 0.09, 0.006), Basis(Vector3.BACK, a) * Basis(Vector3.RIGHT, 0.4))
	k.box("metal", STEEL, Vector3(0, 2.6, -0.1), Vector3(0.6, 2.6, 0.4))
	for i in 4:
		k.box("metal", STEEL * 0.8, Vector3(0, 1.5 + i * 0.65, -0.1), Vector3(0.64, 0.03, 0.44))
	for sx: float in [0.52, 0.62]:
		k.cyl("fabric", Color(0.42, 0.42, 0.4), Vector3(sx, 1.3, -0.2), Vector3(sx, 3.9, -0.2), 0.045, -1.0, 12)
	k.cyl("metal", BRASS, Vector3(-0.55, 1.2, 0.33), Vector3(-0.55, 1.2, 0.36), 0.05, -1.0, 16)
	k.cyl("paint_matte", Color(0.65, 0.65, 0.6), Vector3(-0.55, 1.2, 0.36), Vector3(-0.55, 1.2, 0.363), 0.042, -1.0, 16)


## A fixed steel ladder up to a hatch in the ceiling (origin on the floor at the wall, 0.5 wide, `h` tall).
static func hatch_ladder(k: PartKit, h: float) -> void:
	for sx: float in [-0.24, 0.24]:
		k.cyl("paint", Color(0.42, 0.28, 0.02), Vector3(sx, 0, 0.2), Vector3(sx, h, 0.2), 0.022, -1.0, 9)
		for y: float in [0.5, 1.8, 3.1]:
			k.cyl("paint", Color(0.42, 0.28, 0.02), Vector3(sx, y, 0.2), Vector3(sx, y, 0.0), 0.014, -1.0, 7)
	for i in int(h / 0.3):
		k.cyl("metal", STEEL, Vector3(-0.24, 0.3 + i * 0.3, 0.2), Vector3(0.24, 0.3 + i * 0.3, 0.2), 0.013, -1.0, 8)
	k.box("metal_dark", DARK, Vector3(0, h - 0.04, 0.55), Vector3(0.96, 0.06, 0.96))
	k.box("metal", STEEL * 0.7, Vector3(0, h - 0.075, 0.55), Vector3(0.84, 0.02, 0.84))
	k.torus("paint", Color(0.42, 0.28, 0.02), Vector3(0, h - 0.13, 0.62), Vector3.UP, 0.12, 0.012, 22, 7)


## Two-tier ship's bunks (2.0 × 1.75 × 0.85): steel frame, mattresses, tucked blankets, pillows, a reading light, a
## ladder, a kitbag underneath.
static func bunks(k: PartKit) -> void:
	_glow(k, "read_lamp", Color(1.0, 0.8, 0.5), 2.0)
	var paint := Color(0.3, 0.34, 0.33)
	for sx: float in [-0.98, 0.98]:
		for sz: float in [-0.38, 0.38]:
			k.box("paint", paint, Vector3(sx, 0.88, sz), Vector3(0.045, 1.76, 0.045))
	for t in 2:
		var y := 0.42 + t * 0.85
		for sz: float in [-0.39, 0.39]:
			k.box("paint", paint, Vector3(0, y, sz), Vector3(1.96, 0.09, 0.03))
		k.box("paint", paint, Vector3(0, y - 0.03, 0), Vector3(1.94, 0.02, 0.76))
		k.blob("fabric", Color(0.36, 0.35, 0.32), Vector3(0, y + 0.08, 0), Vector3(0.95, 0.075, 0.36), Basis(), 0.2, 18, 7)
		k.blob("fabric", [Color(0.03, 0.05, 0.09), Color(0.1, 0.09, 0.06)][t], Vector3(0.22, y + 0.1, 0), Vector3(0.7, 0.08, 0.385), Basis(), 0.22, 18, 7)
		k.blob("fabric", Color(0.5, 0.49, 0.46), Vector3(-0.7, y + 0.18, 0.0), Vector3(0.19, 0.06, 0.26), Basis(Vector3.BACK, 0.08), 0.5, 14, 7)
		k.box("metal", STEEL, Vector3(-0.85, y + 0.42, -0.38), Vector3(0.14, 0.05, 0.06))
		k.box("read_lamp", Color.WHITE, Vector3(-0.85, y + 0.39, -0.37), Vector3(0.11, 0.008, 0.04))
	for i in 4:
		k.cyl("metal", STEEL, Vector3(0.6, 0.35 + i * 0.28, 0.44), Vector3(0.92, 0.35 + i * 0.28, 0.44), 0.012, -1.0, 7)
	for sx: float in [0.6, 0.92]:
		k.cyl("metal", STEEL, Vector3(sx, 0.05, 0.44), Vector3(sx, 1.35, 0.44), 0.014, -1.0, 8)
	k.blob("fabric", Color(0.07, 0.08, 0.05), Vector3(-0.3, 0.16, 0.05), Vector3(0.42, 0.15, 0.17), Basis(), 0.55, 14, 8)


## The ship's helm (2.6 × 1.3 × 0.8): a sloped console with a wheel, two lever throttles, round gauges, a radar scope and
## a chart; a brass compass on its stand.
static func helm(k: PartKit) -> void:
	_glow(k, "radar", Color(0.05, 0.55, 0.25), 1.4)
	_glow(k, "dial", Color(0.7, 0.5, 0.2), 1.0)
	var body := Color(0.09, 0.13, 0.12)
	k.box("paint", body, Vector3(0, 0.45, -0.05), Vector3(2.6, 0.9, 0.6))
	k.box("paint", body * 1.4, Vector3(0, 0.98, -0.02), Vector3(2.6, 0.05, 0.62), Basis(Vector3.RIGHT, 0.3))
	k.box("paint", body, Vector3(0, 1.12, -0.32), Vector3(2.6, 0.3, 0.08))
	for i in 7:
		var c := Vector3(-1.08 + i * 0.36, 1.13, -0.275)
		k.torus("metal", BRASS, c, Vector3.BACK, 0.085, 0.012, 24, 7)
		k.cyl("dial", Color.WHITE, c, c + Vector3(0, 0, 0.004), 0.08, -1.0, 22)
		for t in 8:
			var a := -0.6 + t * 0.62
			k.box("paint_matte", DARK, c + Vector3(cos(a) * 0.066, sin(a) * 0.066, 0.006), Vector3(0.012, 0.003, 0.002), Basis(Vector3.BACK, a))
		k.box("paint_matte", DARK, c + Vector3(0, 0.02, 0.008), Vector3(0.004, 0.06, 0.002), Basis(Vector3.BACK, i * 0.7))
	var w := Vector3(0, 1.02, 0.38)                              # the wheel
	k.torus("wood", WALNUT * 1.6, w, Vector3(0, 0.25, 1).normalized(), 0.3, 0.02, 36, 9)
	k.cyl("metal", BRASS, w + Vector3(0, -0.04, -0.14), w + Vector3(0, 0.01, 0.03), 0.05, -1.0, 16)
	for i in 8:
		var a := i * TAU / 8
		var d := Vector3(cos(a), sin(a), -sin(a) * 0.25)
		k.cyl("wood", WALNUT * 1.6, w + d * 0.05, w + d * 0.4, 0.013, 0.016, 8)
	for i in 2:
		k.box("metal_dark", DARK, Vector3(0.62 + i * 0.16, 1.02, 0.05), Vector3(0.1, 0.05, 0.26), Basis(Vector3.RIGHT, 0.3))
		k.cyl("metal", STEEL, Vector3(0.62 + i * 0.16, 1.03, 0.08), Vector3(0.62 + i * 0.16, 1.22, 0.12 - i * 0.1), 0.01, -1.0, 8)
		k.blob("polymer", [Color(0.35, 0.03, 0.02), DARK][i], Vector3(0.62 + i * 0.16, 1.23, 0.12 - i * 0.1), Vector3.ONE * 0.026, Basis(), 1.0, 10, 7)
	k.push(Transform3D(Basis(Vector3.RIGHT, 0.3), Vector3(-0.72, 1.02, 0.02)))
	k.cyl("metal_dark", DARK, Vector3(0, -0.02, 0), Vector3(0, 0.035, 0), 0.2, 0.19, 30)
	k.cyl("radar", Color.WHITE, Vector3(0, 0.035, 0), Vector3(0, 0.038, 0), 0.165, -1.0, 28)
	for r in 3:
		k.torus("paint_matte", Color(0.01, 0.06, 0.03), Vector3(0, 0.039, 0), Vector3.UP, 0.05 + r * 0.05, 0.0015, 26, 4)
	k.pop()
	k.box("paint_matte", Color(0.55, 0.52, 0.42), Vector3(1.05, 1.015, 0.02), Vector3(0.36, 0.004, 0.44), Basis(Vector3.RIGHT, 0.3))


## A marine diesel (2.4 × 1.6 × 1.1): block with side doors, six cylinder heads with injectors and pipes, an exhaust
## manifold wrapped in lagging, a flywheel, oil filters, a drip tray and grab rails.
static func ship_engine(k: PartKit) -> void:
	var green := Color(0.06, 0.13, 0.09)
	k.box("metal_dark", DARK, Vector3(0, 0.06, 0), Vector3(2.5, 0.12, 1.1))
	k.box("paint", green, Vector3(0, 0.55, 0), Vector3(2.1, 0.86, 0.7))
	for i in 6:
		var x := -0.85 + i * 0.34
		k.box("paint", green * 1.4, Vector3(x, 0.52, 0.355), Vector3(0.28, 0.42, 0.03))
		for s: float in [-0.11, 0.11]:
			for y: float in [0.36, 0.68]:
				k.bolt(Vector3(x + s, y, 0.37), Vector3.BACK, 0.014)
		k.box("metal", STEEL * 0.7, Vector3(x, 1.08, 0), Vector3(0.29, 0.22, 0.56))
		k.box("paint", green * 1.2, Vector3(x, 1.24, 0.03), Vector3(0.25, 0.1, 0.36))
		k.cyl("metal", BRASS, Vector3(x, 1.28, 0.03), Vector3(x, 1.38, 0.03), 0.018, -1.0, 9)
		k.tube("metal", BRASS, PackedVector3Array([Vector3(x, 1.38, 0.03), Vector3(x + 0.02, 1.42, 0.14), Vector3(x + 0.05, 1.2, 0.33), Vector3(x + 0.05, 0.95, 0.38)]), 0.008, 6)
		k.tube("metal", STEEL * 0.6, PackedVector3Array([Vector3(x, 1.12, -0.27), Vector3(x, 1.18, -0.4), Vector3(x, 1.32, -0.42)]), 0.05, 10)
	k.cyl("fabric", Color(0.36, 0.35, 0.32), Vector3(-1.05, 1.38, -0.42), Vector3(1.05, 1.38, -0.42), 0.1, -1.0, 16)
	for i in 8:
		k.torus("metal", STEEL, Vector3(-0.95 + i * 0.27, 1.38, -0.42), Vector3.RIGHT, 0.1, 0.007, 18, 5)
	k.tube("fabric", Color(0.36, 0.35, 0.32), PackedVector3Array([Vector3(1.05, 1.38, -0.42), Vector3(1.2, 1.5, -0.42), Vector3(1.2, 3.9, -0.42)]), 0.1, 14)
	k.cyl("metal", STEEL * 0.6, Vector3(-1.08, 0.62, 0), Vector3(-1.2, 0.62, 0), 0.42, -1.0, 34)
	k.torus("metal", STEEL, Vector3(-1.14, 0.62, 0), Vector3.RIGHT, 0.41, 0.03, 34, 7)
	for i in 3:
		k.cyl("paint", Color(0.42, 0.28, 0.02), Vector3(0.5 + i * 0.2, 0.2, 0.46), Vector3(0.5 + i * 0.2, 0.48, 0.46), 0.075, -1.0, 16)
	k.tube("paint", Color(0.42, 0.28, 0.02), PackedVector3Array([Vector3(-1.0, 0.1, 0.52), Vector3(-1.0, 0.95, 0.52), Vector3(0.3, 0.95, 0.52), Vector3(0.3, 0.1, 0.52)]), 0.016, 8)


## A slatted wooden bench for a gallery or a corridor (1.6 × 0.45 × 0.45).
static func plain_bench(k: PartKit) -> void:
	for i in 6:
		k.box("wood", WALNUT * 1.8, Vector3(0, 0.44, -0.19 + i * 0.076), Vector3(1.6, 0.035, 0.06))
	for sx: float in [-0.62, 0.62]:
		k.box("metal_dark", DARK, Vector3(sx, 0.21, 0), Vector3(0.05, 0.42, 0.38))
		k.box("metal_dark", DARK, Vector3(sx, 0.01, 0), Vector3(0.09, 0.02, 0.42))


## An enclosed lifeboat on its cradle (3.4 × 1.9 × 1.4): an orange hull with a chine and rubbing strake, a cabin with
## small windows and a hatch, grab lines, a propeller.
static func lifeboat(k: PartKit) -> void:
	var orange := Color(0.5, 0.13, 0.012)
	for sx: float in [-0.95, 0.95]:
		k.box("metal_dark", DARK, Vector3(sx, 0.2, 0), Vector3(0.1, 0.4, 1.2))
		for s: float in [-0.5, 0.5]:
			k.box("rubber", DARK, Vector3(sx, 0.46, s), Vector3(0.16, 0.2, 0.08), Basis(Vector3.RIGHT, s * 0.9))
	k.blob("paint", orange, Vector3(0, 0.95, 0), Vector3(1.7, 0.55, 0.62), Basis(), 0.6, 30, 14)
	k.blob("paint", orange * 1.1, Vector3(-0.1, 1.4, 0), Vector3(1.15, 0.42, 0.5), Basis(), 0.45, 26, 12)
	for s: float in [-1.0, 1.0]:
		k.tube("rubber", DARK, PackedVector3Array([Vector3(-1.6, 1.02, s * 0.2), Vector3(-1.2, 1.0, s * 0.53), Vector3(0, 0.98, s * 0.635), Vector3(1.2, 1.0, s * 0.53), Vector3(1.62, 1.04, s * 0.2)]), 0.03, 8)
		for i in 4:
			k.box("glass", Color(0.03, 0.05, 0.06, 0.95), Vector3(-0.8 + i * 0.42, 1.52, s * 0.47), Vector3(0.22, 0.14, 0.04), Basis(Vector3.RIGHT, -s * 0.35))
			var x := -1.1 + i * 0.6
			k.tube("fabric", Color(0.5, 0.5, 0.45), PackedVector3Array([Vector3(x, 0.96, s * 0.62), Vector3(x + 0.3, 0.78, s * 0.63), Vector3(x + 0.6, 0.96, s * 0.61)]), 0.009, 5)
	k.box("paint", orange * 0.7, Vector3(0.55, 1.8, 0), Vector3(0.5, 0.05, 0.5))
	k.cyl("metal", BRASS, Vector3(-1.72, 0.62, 0), Vector3(-1.62, 0.62, 0), 0.03, -1.0, 9)
	for i in 3:
		k.blob("metal", BRASS, Vector3(-1.7, 0.62, 0) + Vector3(0, cos(i * 2.094), sin(i * 2.094)) * 0.09, Vector3(0.012, 0.085, 0.045), Basis(Vector3.RIGHT, i * 2.094), 0.9, 10, 6)


## A deck winch with coiled mooring rope (1.5 × 1.0 × 0.9).
static func winch(k: PartKit) -> void:
	var paint := Color(0.06, 0.12, 0.15)
	k.box("paint", paint, Vector3(0, 0.05, 0), Vector3(1.5, 0.1, 0.8))
	for sx: float in [-0.5, 0.35]:
		k.box("paint", paint * 1.3, Vector3(sx, 0.4, 0), Vector3(0.07, 0.7, 0.5))
	k.cyl("metal", STEEL * 0.5, Vector3(-0.5, 0.55, 0), Vector3(0.35, 0.55, 0), 0.16, -1.0, 20)
	for i in 17:
		k.torus("fabric", Color(0.3, 0.25, 0.15) * (0.8 + 0.1 * (i % 4)), Vector3(-0.44 + i * 0.045, 0.55, 0), Vector3(1, 0.06, 0).normalized(), 0.2, 0.024, 22, 6)
	k.box("paint", paint, Vector3(0.55, 0.42, 0), Vector3(0.3, 0.44, 0.34))
	k.lathe("metal", STEEL * 0.7, Vector3(-0.54, 0.55, 0), Vector3.LEFT, PackedVector2Array([Vector2(0.15, 0), Vector2(0.1, 0.05), Vector2(0.09, 0.15), Vector2(0.15, 0.2), Vector2(0.0, 0.2)]), 20)
	for r in 4:
		k.torus("fabric", Color(0.3, 0.25, 0.15), Vector3(0.1, 0.13 + r * 0.045, 0.62 - r * 0.004), Vector3.UP, 0.26, 0.028, 26, 7)


## A goods lift's doors in the wall (origin on the floor at the wall face, 2.2 × 2.5): two steel leaves, a frame, the call
## panel and the floor number above.
static func lift_doors(k: PartKit) -> void:
	_glow(k, "lift_num", Color(1.0, 0.5, 0.1), 2.0)
	for s: float in [-1.0, 1.0]:
		k.box("metal", STEEL, Vector3(s * 0.46, 1.1, 0.03), Vector3(0.9, 2.2, 0.03))
		k.box("metal", STEEL * 0.7, Vector3(s * 1.0, 1.15, 0.05), Vector3(0.16, 2.3, 0.1))
		for i in 3:
			k.box("metal", STEEL * 0.85, Vector3(s * 0.46, 0.4 + i * 0.7, 0.047), Vector3(0.78, 0.03, 0.006))
	k.box("metal", STEEL * 0.7, Vector3(0, 2.32, 0.05), Vector3(2.16, 0.2, 0.1))
	k.box("polymer", DARK, Vector3(0, 2.32, 0.102), Vector3(0.24, 0.12, 0.008))
	k.box("lift_num", Color.WHITE, Vector3(0, 2.32, 0.108), Vector3(0.018, 0.08, 0.003))
	k.box("metal_dark", DARK, Vector3(0, 1.1, 0.047), Vector3(0.008, 2.18, 0.004))
	k.box("metal", STEEL, Vector3(1.22, 1.15, 0.012), Vector3(0.13, 0.26, 0.02))
	for y: float in [1.1, 1.2]:
		k.cyl("lift_num", Color.WHITE, Vector3(1.22, y, 0.02), Vector3(1.22, y, 0.028), 0.018, -1.0, 14)


## Steel drums on a pallet, or loose (1.25 × 0.9 × 1.25): ribs, bungs, a hazard-free label, one with a hand pump.
static func drums(k: PartKit, seed_v: int) -> void:
	var cols := [Color(0.03, 0.1, 0.22), Color(0.05, 0.14, 0.09), Color(0.2, 0.2, 0.19)]
	for i in 4:
		var c := Vector3(-0.31 + (i % 2) * 0.62, 0.0, -0.31 + (i / 2) * 0.62)
		var col: Color = cols[(i + seed_v) % 3]
		k.lathe("paint", col, c, Vector3.UP, PackedVector2Array([Vector2(0.28, 0.0), Vector2(0.295, 0.015), Vector2(0.285, 0.03), Vector2(0.285, 0.28), Vector2(0.297, 0.3),
			Vector2(0.285, 0.32), Vector2(0.285, 0.57), Vector2(0.297, 0.59), Vector2(0.285, 0.61), Vector2(0.285, 0.85), Vector2(0.297, 0.87), Vector2(0.28, 0.88), Vector2(0.275, 0.865), Vector2(0.0, 0.865)]), 26)
		k.cyl("metal", STEEL, c + Vector3(0.18, 0.865, 0), c + Vector3(0.18, 0.885, 0), 0.032, -1.0, 12)
		k.box("paint_matte", Color(0.6, 0.6, 0.55), c + Vector3(0, 0.45, 0.283), Vector3(0.18, 0.14, 0.008))
	k.cyl("metal", STEEL, Vector3(-0.13, 0.87, 0.31), Vector3(-0.13, 1.18, 0.31), 0.018, -1.0, 9)
	k.tube("metal", STEEL, PackedVector3Array([Vector3(-0.13, 1.1, 0.31), Vector3(-0.02, 1.13, 0.38), Vector3(0.03, 1.0, 0.42)]), 0.012, 7)


## A restorer's table (1.9 × 0.95): a picture under repair on a tilted easel board, jars of brushes, a lamp, solvents.
static func easel_bench(k: PartKit) -> void:
	_glow(k, "lab_lamp", Color(0.9, 0.95, 1.0), 2.6)
	k.box("wood", WALNUT * 2.0, Vector3(0, 0.84, 0), Vector3(1.9, 0.06, 0.85))
	for sx: float in [-0.85, 0.85]:
		for sz: float in [-0.34, 0.34]:
			k.box("wood", WALNUT * 1.6, Vector3(sx, 0.41, sz), Vector3(0.07, 0.82, 0.07))
	k.box("wood", WALNUT * 1.6, Vector3(0, 0.24, 0), Vector3(1.7, 0.04, 0.6))
	k.push(Transform3D(Basis(Vector3.RIGHT, -0.5), Vector3(-0.25, 1.2, -0.12)))
	k.box("wood", WALNUT * 1.8, Vector3(0, 0, -0.03), Vector3(1.05, 0.75, 0.025))
	painting(k, 0.72, 0.5, 11)
	k.pop()
	for i in 3:
		var c := Vector3(0.5 + i * 0.13, 0.87, 0.18 - i * 0.1)
		k.cyl("glass", Color(0.4, 0.45, 0.45, 0.4), c, c + Vector3(0, 0.11, 0), 0.04, -1.0, 14)
		for b in 5:
			var d := Vector3(sin(b * 2.0 + i) * 0.03, 0.24, cos(b * 2.0) * 0.03)
			k.cyl("wood", Color(0.35, 0.22, 0.1), c, c + d, 0.004, 0.005, 5)
			k.blob("fabric", Color(0.1, 0.06, 0.03), c + d * 1.06, Vector3(0.007, 0.018, 0.007), Basis(), 1.0, 6, 5)
	k.tube("metal_dark", DARK, PackedVector3Array([Vector3(0.82, 0.87, -0.3), Vector3(0.75, 1.45, -0.25), Vector3(0.3, 1.62, 0.0)]), 0.011, 7)
	k.lathe("paint", Color(0.5, 0.5, 0.47), Vector3(0.28, 1.6, 0.02), Vector3(-0.1, -1, 0.05).normalized(), PackedVector2Array([Vector2(0.02, -0.06), Vector2(0.03, 0.0), Vector2(0.09, 0.09)]), 18)
	k.cyl("lab_lamp", Color.WHITE, Vector3(0.274, 1.54, 0.023), Vector3(0.273, 1.53, 0.0235), 0.07, -1.0, 16)
