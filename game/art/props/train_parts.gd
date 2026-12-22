class_name TrainParts
extends RefCounted
## LAST TRAIN's coach details as real parts (D-1377), built once with PartKit and placed on every coach. The boxes the
## rules collide with are unchanged; these are the things a rider's eye lands on: round wheels on sprung bogies, the
## grab poles, the hanging handle loops of a crowded local, caged ceiling fans, roof ventilators, and the strongbox.

const STEEL := Color(0.34, 0.35, 0.37)
const DARK := Color(0.1, 0.098, 0.095)
const GREASE := Color(0.22, 0.19, 0.16)   # brake dust and grease


## One coach's dressing, in the coach's frame (origin at the coach's centre on the rail head plane, x along the train;
## `f` = floor height, `top` = ceiling, `hw` = half width, `l` = coach length, `doors` = door centres along x,
## `door_w` door width, `door_h` door height).
static func coach(k: PartKit, f: float, top: float, hw: float, l: float, doors: Array, door_w: float, door_h: float) -> void:
	# --- bogies: two per coach, each a pair of wheelsets in a side frame with coil springs, a bolster and brake blocks
	for bx: float in [-l * 0.5 + 3.0, l * 0.5 - 3.0]:
		for wx: float in [-0.95, 0.95]:
			var ax := Vector3(bx + wx, 0.6, 0)
			k.cyl("paint_matte", GREASE, ax + Vector3(0, 0, -0.95), ax + Vector3(0, 0, 0.95), 0.07, -1.0, 10)   # axle
			for wz: float in [-1.0, 1.0]:
				var wc := ax + Vector3(0, 0, wz * 0.72)
				var o := Vector3(0, 0, wz)
				# a wheel: tread, flange on the inside, dished web, hub
				k.lathe("paint_matte", GREASE.lightened(0.05), wc - o * 0.05, o, PackedVector2Array([Vector2(0.08, 0),
					Vector2(0.5, 0), Vector2(0.5, 0.025), Vector2(0.45, 0.03), Vector2(0.45, 0.1), Vector2(0.38, 0.1),
					Vector2(0.3, 0.06), Vector2(0.14, 0.08), Vector2(0.12, 0.13), Vector2(0.08, 0.13)]), 28, 0.0, true)
				k.cyl("metal_bright", Color(0.5, 0.5, 0.52), wc + o * 0.0, wc + o * 0.05, 0.451, 0.449, 28, false)   # bright tread
				k.cyl("paint_matte", DARK, wc + o * 0.2, wc + o * 0.32, 0.12, -1.0, 12)                                # axlebox
				var bb := wc + Vector3(-signf(wx) * 0.47, 0.05, 0) + o * 0.04   # brake block on the tread
				k.box("paint_matte", DARK, bb, Vector3(0.08, 0.3, 0.09), Basis(Vector3.BACK, signf(wx) * 0.15))
		for sz: float in [-1.0, 1.0]:   # the side frames outside the wheels
			var fz := sz * 1.06
			k.box("paint_matte", DARK, Vector3(bx, 0.68, fz), Vector3(2.6, 0.14, 0.08))
			k.box("paint_matte", DARK, Vector3(bx, 0.52, fz), Vector3(1.0, 0.18, 0.08))
			for wx: float in [-0.95, 0.95]:
				k.box("paint_matte", DARK, Vector3(bx + wx, 0.6, fz), Vector3(0.36, 0.34, 0.1))   # horn guides
			for sx: float in [-0.35, 0.35]:   # coil springs under the bolster
				k.spring("metal", Color(0.2, 0.17, 0.12), Vector3(bx + sx, 0.76, fz), Vector3(bx + sx, 1.0, fz), 0.07, 0.014, 5.0)
		k.box("paint_matte", DARK, Vector3(bx, 1.02, 0), Vector3(0.5, 0.08, 2.2))   # the bolster
		k.box("paint_matte", DARK, Vector3(bx, 0.62, 0), Vector3(0.24, 0.1, 1.9))   # transom
	# underframe gear between the bogies: tanks, a compressor and a battery box
	k.cyl("paint_matte", DARK, Vector3(-3.6, 0.72, 0.55), Vector3(-1.2, 0.72, 0.55), 0.2, -1.0, 14)
	k.cyl("paint_matte", DARK, Vector3(1.0, 0.72, -0.5), Vector3(3.0, 0.72, -0.5), 0.17, -1.0, 14)
	k.box("paint_matte", Color(0.06, 0.065, 0.07), Vector3(0.0, 0.66, 0.6), Vector3(1.4, 0.5, 0.6))
	# --- grab poles: round steel, a pair either side of each doorway inside, and the aisle poles
	for dx: float in doors:
		for side: float in [-1.0, 1.0]:
			for px: float in [-0.5, 0.5]:
				var p := Vector3(dx + px * door_w, 0, side * (hw - 0.16))
				k.cyl("paint", Color(0.5, 0.51, 0.52), p + Vector3(0, f, 0), p + Vector3(0, f + door_h, 0), 0.02, -1.0, 8)
	# --- handle loops: a rail over each bench row and the aisle, hung with plastic loops on straps (the local's crowd)
	for side: float in [-1.0, 1.0]:
		var rz := side * 0.88
		var spans := []
		var edges: Array = [-l * 0.5 + 0.6]
		for dx: float in doors:
			edges.append(dx - door_w * 0.5 - 0.1)
			edges.append(dx + door_w * 0.5 + 0.1)
		edges.append(l * 0.5 - 0.6)
		for e in range(0, edges.size(), 2):
			spans.append([edges[e], edges[e + 1]])
		for s in spans:
			var a: float = s[0]
			var b: float = s[1]
			k.cyl("metal_bright", STEEL, Vector3(a, top - 0.2, rz), Vector3(b, top - 0.2, rz), 0.016, -1.0, 8)
			for hx: float in [a, b]:
				k.cyl("metal_bright", STEEL, Vector3(hx, top - 0.2, rz), Vector3(hx, top, rz), 0.012, -1.0, 6)
			var x := a + 0.22
			var n := 0
			while x < b - 0.1:
				var sway := 0.03 * sin(n * 1.7)
				var strap_bot := Vector3(x + sway, top - 0.42, rz)
				k.box("polymer", Color(0.1, 0.1, 0.11), (Vector3(x, top - 0.2, rz) + strap_bot) * 0.5, Vector3(0.02, 0.22, 0.008),
					Basis(Vector3.BACK, -sway * 4.0))
				k.torus("polymer", Color(0.62, 0.55, 0.2) if n % 3 else Color(0.5, 0.12, 0.1), strap_bot + Vector3(0, -0.06, 0), Vector3(0, 0, 1), 0.06, 0.012, 14, 6)
				x += 0.34
				n += 1
	# --- ceiling fans: a motor drum, three blades, a round wire guard (the boxes were flat squares)
	var lx := -l * 0.5 + 1.5
	while lx < l * 0.5 - 1.0:
		var c := Vector3(lx + 1.25, top - 0.08, 0)
		k.cyl("metal", Color(0.26, 0.27, 0.28), c + Vector3(0, 0.08, 0), c, 0.06, 0.09, 14)
		for i in 3:
			var a := TAU * i / 3.0 + 0.4
			var d := Vector3(cos(a), 0, sin(a))
			k.box("metal", Color(0.3, 0.31, 0.32), c + d * 0.13 + Vector3(0, -0.02, 0), Vector3(0.2, 0.008, 0.07), Basis(Vector3.UP, -a) * Basis(Vector3.RIGHT, 0.2))
		for r: float in [0.08, 0.16, 0.24]:
			k.torus("metal", Color(0.22, 0.23, 0.24), c + Vector3(0, -0.07, 0), Vector3.UP, r, 0.004, 20, 4)
		for i in 8:
			var a := TAU * i / 8.0
			k.cyl("metal", Color(0.22, 0.23, 0.24), c + Vector3(0, -0.07, 0), c + Vector3(cos(a) * 0.24, -0.07, sin(a) * 0.24), 0.004, -1.0, 4)
		lx += 2.5
	# --- roof ventilators: low domed cowls in a line down the roof (low enough to step over)
	var vx := -l * 0.5 + 2.4
	while vx < l * 0.5 - 2.0:
		k.blob("metal", Color(0.3, 0.31, 0.32), Vector3(vx, top + 0.29, 0), Vector3(0.3, 0.1, 0.36), Basis(), 0.5, 14, 6)
		k.box("metal_dark", DARK, Vector3(vx - 0.28, top + 0.27, 0), Vector3(0.02, 0.05, 0.5))
		vx += 3.2


## The strongbox (origin on the cage floor, 0.62 x 0.36 x 0.42): a riveted steel trunk with pressed ribs, brass
## corner caps and band, folding side handles and a hasp with a heavy padlock.
static func strongbox(k: PartKit) -> void:
	var steel := Color(0.1, 0.2, 0.13)   # bottle-green enamel
	var brass := Color(0.62, 0.43, 0.15)
	k.chamfer = 0.008
	k.edge_wear = 0.5
	k.box("paint", steel, Vector3(0, 0.15, 0), Vector3(0.62, 0.3, 0.42))
	k.box("paint", steel.lightened(0.05), Vector3(0, 0.32, 0), Vector3(0.63, 0.06, 0.43))   # lid
	k.chamfer = 0.0
	for x: float in [-0.18, 0.0, 0.18]:   # pressed ribs
		k.box("paint", steel.lightened(0.08), Vector3(x, 0.15, 0.212), Vector3(0.03, 0.24, 0.006))
		k.box("paint", steel.lightened(0.08), Vector3(x, 0.15, -0.212), Vector3(0.03, 0.24, 0.006))
	k.box("paint", brass, Vector3(0, 0.29, 0), Vector3(0.64, 0.035, 0.44))           # the band
	for cx: float in [-1.0, 1.0]:
		for cz: float in [-1.0, 1.0]:
			for cy: float in [0.02, 0.33]:
				k.box("paint", brass, Vector3(cx * 0.3, cy, cz * 0.2), Vector3(0.05, 0.05, 0.05))
		var hc := Vector3(cx * 0.318, 0.2, 0)   # folding handle
		k.box("paint_matte", DARK, hc, Vector3(0.006, 0.05, 0.14))
		k.tube("paint_matte", DARK, PackedVector3Array([hc + Vector3(cx * 0.01, 0, -0.06), hc + Vector3(cx * 0.02, -0.06, -0.05),
			hc + Vector3(cx * 0.02, -0.06, 0.05), hc + Vector3(cx * 0.01, 0, 0.06)]), 0.007, 6, false)
	for i in 10:   # rivets along the band
		var x := -0.27 + i * 0.06
		k.bolt(Vector3(x, 0.29, 0.222), Vector3(0, 0, 1), 0.006, brass.lightened(0.2))
	# the hasp and padlock on the front
	k.box("paint_matte", DARK, Vector3(0, 0.28, 0.218), Vector3(0.05, 0.09, 0.01))
	k.torus("metal_bright", Color(0.55, 0.56, 0.58), Vector3(0, 0.235, 0.24), Vector3(1, 0, 0), 0.022, 0.005, 14, 6)
	k.box("paint", brass.darkened(0.1), Vector3(0, 0.19, 0.24), Vector3(0.06, 0.06, 0.025))
	k.cyl("paint_matte", DARK, Vector3(0, 0.18, 0.253), Vector3(0, 0.18, 0.256), 0.006, -1.0, 8)   # keyhole

## The ride scene's coach seen up close from the bench (D-1378; frame of TrainRide: x along the coach, floor y 0,
## far wall at z −1.5, ceiling `h`, coach length `l`, the open doorway at `door_x`): round grab poles, ceiling fans
## with guards, slatted bench tops with brackets, round window bars and the overhead rails on their hangers.
static func ride_coach(k: PartKit, l: float, h: float, door_x: float) -> void:
	var steel := Color(0.5, 0.52, 0.54)   # enamelled: bare metal mirrors the black night and reads as a hole
	for px: float in [-6.0, -2.0, 6.0]:
		k.cyl("paint", steel, Vector3(px, 0, 0), Vector3(px, h, 0), 0.022, -1.0, 10)
		for y: float in [0.0, h]:   # floor and ceiling flanges
			k.cyl("paint", steel, Vector3(px, y, 0), Vector3(px, y + (0.025 if y == 0.0 else -0.025), 0), 0.045, -1.0, 12)
	k.cyl("paint", steel, Vector3(door_x, 0, -1.42), Vector3(door_x, 2.2, -1.42), 0.022, -1.0, 10)
	for fx: float in [-6.0, 0.0, 6.0]:   # fans: down rod, motor, three blades, a round guard
		var c := Vector3(fx, h - 0.16, 0)
		k.cyl("metal", Color(0.24, 0.25, 0.26), Vector3(fx, h, 0), c + Vector3(0, 0.06, 0), 0.012, -1.0, 6)
		k.cyl("metal", Color(0.24, 0.25, 0.26), c + Vector3(0, 0.06, 0), c, 0.07, 0.1, 16)
		for i in 3:
			var a := TAU * i / 3.0 + fx
			var d := Vector3(cos(a), 0, sin(a))
			k.box("metal", Color(0.28, 0.29, 0.3), c + d * 0.24 + Vector3(0, -0.01, 0), Vector3(0.36, 0.006, 0.09),
				Basis(Vector3.UP, -a) * Basis(Vector3.RIGHT, 0.18))
		for r: float in [0.12, 0.26, 0.4]:
			k.torus("metal", Color(0.2, 0.21, 0.22), c + Vector3(0, -0.05, 0), Vector3.UP, r, 0.005, 28, 4)
		for i in 10:
			var a := TAU * i / 10.0
			k.cyl("metal", Color(0.2, 0.21, 0.22), c + Vector3(0, -0.05, 0), c + Vector3(cos(a) * 0.4, -0.05, sin(a) * 0.4), 0.005, -1.0, 4)
	for side: float in [-1.0, 1.0]:
		var z := side * 1.12
		for seg in [[-l * 0.5 + 0.3, door_x - 1.0], [door_x + 1.0, l * 0.5 - 0.3]]:
			var a: float = seg[0]
			var b: float = seg[1]
			for s in 5:   # five rounded slats across the seat, a hair proud of the old flat top
				var sz := z - 0.2 + s * 0.1
				k.blob("paint", steel.darkened(0.05 * (s % 2)), Vector3((a + b) * 0.5, 0.495, sz),
					Vector3((b - a) * 0.5, 0.012, 0.042), Basis(), 0.18, 16, 4)
			var bx := a + 0.4
			while bx < b - 0.2:   # leg brackets
				k.box("metal_dark", Color(0.08, 0.08, 0.09), Vector3(bx, 0.24, z - side * 0.1), Vector3(0.04, 0.46, 0.04))
				bx += 1.6
		k.cyl("paint", steel, Vector3(-l * 0.5 + 0.2, 1.95, side * 0.55), Vector3(l * 0.5 - 0.2, 1.95, side * 0.55), 0.02, -1.0, 8)
		var hx := -l * 0.5 + 1.0
		while hx < l * 0.5:
			k.cyl("paint", steel, Vector3(hx, 1.95, side * 0.55), Vector3(hx, h, side * 0.55), 0.01, -1.0, 6)
			hx += 2.4
	# window bars: round, two per bay along the open windows
	for seg in [[-l * 0.5, door_x - 0.75], [door_x + 0.75, l * 0.5]]:
		for by: float in [1.25, 1.55]:
			k.cyl("paint", steel, Vector3(seg[0], by, -1.46), Vector3(seg[1], by, -1.46), 0.014, -1.0, 8)


# ---------------------------------------------------------------- the line outside (D-1413)

## An overhead-line mast (origin at the middle of its 7 m height, as the old box; the track toward +z): a galvanised
## H-section column on a bolted base plate and concrete plinth, a cantilever tube with a stay out over the track,
## a pair of brown disc insulators at its root, a registration arm and dropper to the contact wire, a numbered plate.
static func ohle_mast(k: PartKit) -> void:
	var galv := Color(0.3, 0.31, 0.31)
	var foot := -3.5
	k.box("paint_matte", Color(0.2, 0.19, 0.18), Vector3(0, foot + 0.2, 0), Vector3(0.6, 0.4, 0.6))
	k.box("metal", galv.darkened(0.2), Vector3(0, foot + 0.42, 0), Vector3(0.4, 0.03, 0.4))
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			k.cyl("metal", galv.darkened(0.3), Vector3(sx * 0.15, foot + 0.43, sz * 0.15), Vector3(sx * 0.15, foot + 0.49, sz * 0.15), 0.015, -1.0, 6)
	for sx: float in [-1.0, 1.0]:   # flanges
		k.box("metal", galv, Vector3(sx * 0.09, 0.22, 0), Vector3(0.015, 6.5, 0.2))
	k.box("metal", galv.darkened(0.08), Vector3(0, 0.22, 0), Vector3(0.17, 6.5, 0.012))   # web
	k.box("paint", Color(0.85, 0.8, 0.1), Vector3(0.1, -0.5, 0.0), Vector3(0.003, 0.18, 0.12))   # number plate
	k.box("paint_matte", Color(0.05, 0.05, 0.05), Vector3(0.102, -0.5, 0.0), Vector3(0.001, 0.08, 0.06))
	var root := Vector3(0, 2.9, 0.12)
	var tip := Vector3(0, 2.75, 2.8)
	k.cyl("metal", galv, root, tip, 0.03, -1.0, 8)   # cantilever
	k.cyl("metal", galv, Vector3(0, 3.5, 0.12), tip + Vector3(0, 0.05, -0.3), 0.02, -1.0, 6)   # stay
	for i in 4:
		k.cyl("plastic_gloss", Color(0.25, 0.1, 0.04), root + Vector3(0, 0, 0.12 + i * 0.07), root + Vector3(0, 0, 0.15 + i * 0.07), 0.07, -1.0, 12)
	k.cyl("metal", galv, tip, tip + Vector3(0, -0.45, 0.3), 0.015, -1.0, 6)   # registration arm
	k.cyl("metal_bright", Color(0.45, 0.3, 0.15), tip + Vector3(0, -0.47, -20.0 + 20.3), tip + Vector3(0, -0.47, 0.32), 0.006, -1.0, 4)


## A station platform in its own frame (D-1413; x along the line −45 … 45, the track edge at z −1.7): a concrete deck
## with a coping and a yellow tactile strip, the canopy on steel columns every 8 m with cantilever beams and a
## corrugated roof sheet, a tube fitting under each bay, benches and bins along the back, rain-dark patches.
static func platform(k: PartKit) -> void:
	k.custom_mats["tube"] = _tube_glow()
	var conc := Color(0.26, 0.255, 0.24)
	k.box("paint_matte", conc, Vector3(0, -0.6, -3.75), Vector3(90, 1.2, 4.1))
	k.box("paint_matte", conc.lightened(0.1), Vector3(0, -0.02, -1.85), Vector3(90, 0.06, 0.32))   # coping
	k.box("paint_matte", Color(0.6, 0.45, 0.02), Vector3(0, 0.003, -2.3), Vector3(90, 0.008, 0.4))   # tactile strip
	for i in 120:
		k.box("paint_matte", Color(0.5, 0.37, 0.02), Vector3(-44.6 + i * 0.75, 0.009, -2.3), Vector3(0.6, 0.004, 0.36))
	var rng := RandomNumberGenerator.new()
	rng.seed = 404
	for i in 14:   # wet patches
		k.box("plastic_gloss", conc.darkened(0.45), Vector3(rng.randf_range(-42, 42), 0.002, rng.randf_range(-5.2, -2.7)),
			Vector3(rng.randf_range(0.8, 3.0), 0.002, rng.randf_range(0.4, 1.4)))
	var steel := Color(0.12, 0.13, 0.14)
	for b in 11:
		var x := -40.0 + b * 8.0
		var cx := x + 4.0
		k.box("paint", steel, Vector3(cx, 1.75, -5.2), Vector3(0.18, 3.5, 0.18))
		k.box("paint", steel, Vector3(cx, 0.02, -5.2), Vector3(0.36, 0.04, 0.36))
		k.box("paint", steel, Vector3(cx, 3.4, -3.6), Vector3(0.14, 0.24, 4.4), Basis(Vector3.RIGHT, -0.03))   # cantilever
		k.cyl("paint", steel, Vector3(cx, 2.6, -5.1), Vector3(cx, 3.35, -3.6), 0.04, -1.0, 6)   # strut
		k.box("tube", Color.WHITE, Vector3(x, 3.36, -3.4), Vector3(1.5, 0.04, 0.08))
		k.box("paint", Color(0.7, 0.7, 0.68), Vector3(x, 3.4, -3.4), Vector3(1.6, 0.05, 0.14))
		if b % 3 == 1:   # a bench
			for sx: float in [-0.7, 0.7]:
				k.box("paint", steel, Vector3(cx - 2.0 + sx, 0.22, -5.0), Vector3(0.05, 0.44, 0.4))
			for s in 3:
				k.box("wood", Color(0.25, 0.14, 0.06), Vector3(cx - 2.0, 0.45, -5.15 + s * 0.13), Vector3(1.6, 0.03, 0.1))
			for s in 2:
				k.box("wood", Color(0.25, 0.14, 0.06), Vector3(cx - 2.0, 0.62 + s * 0.13, -5.33), Vector3(1.6, 0.1, 0.03))
		elif b % 3 == 2:   # a bin
			k.cyl("paint", Color(0.1, 0.2, 0.12), Vector3(cx - 1.0, 0, -5.3), Vector3(cx - 1.0, 0.8, -5.3), 0.22, -1.0, 12)
			k.cyl("paint", Color(0.08, 0.08, 0.08), Vector3(cx - 1.0, 0.8, -5.3), Vector3(cx - 1.0, 0.86, -5.3), 0.24, 0.2, 12)
	for i in 90:   # corrugated roof sheet
		var x := -44.75 + i * 1.0
		k.box("metal", Color(0.22, 0.24, 0.23), Vector3(x, 3.56, -3.7), Vector3(0.5, 0.03, 4.8), Basis(Vector3.RIGHT, -0.04))
		k.box("metal", Color(0.18, 0.2, 0.19), Vector3(x + 0.5, 3.58, -3.7), Vector3(0.5, 0.03, 4.8), Basis(Vector3.RIGHT, -0.04))
	k.box("paint", Color(0.18, 0.2, 0.19), Vector3(0, 3.5, -1.3), Vector3(90, 0.2, 0.03))   # fascia


static func _tube_glow() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.emission_enabled = true
	m.emission = Color(0.85, 0.95, 0.9)
	m.emission_energy_multiplier = 2.4
	return m


## A prestressed concrete sleeper (D-1414; origin at its centre as the old 0.26 × 0.12 × 2.5 box, rails at z ±0.72):
## tapered in plan and section, a rubber pad under each rail seat, a pair of steel spring clips gripping each rail
## foot, grime under the rails.
static func sleeper(k: PartKit) -> void:
	var conc := Color(0.26, 0.25, 0.23)
	k.box("paint_matte", conc, Vector3(0, -0.01, 0), Vector3(0.24, 0.1, 2.5))
	k.box("paint_matte", conc.lightened(0.04), Vector3(0, 0.045, 0), Vector3(0.18, 0.02, 2.45))
	k.box("paint_matte", conc.darkened(0.1), Vector3(0, 0.03, 0), Vector3(0.2, 0.02, 0.5))   # narrower waist
	for rz: float in [-0.72, 0.72]:
		k.box("rubber", Color(0.03, 0.03, 0.03), Vector3(0, 0.057, rz), Vector3(0.2, 0.008, 0.16))
		k.box("paint_matte", Color(0.12, 0.09, 0.06), Vector3(0, 0.0561, rz), Vector3(0.26, 0.003, 0.34))   # grime
		for s: float in [-1.0, 1.0]:
			var c := Vector3(0, 0.07, rz + s * 0.1)
			k.box("metal", Color(0.08, 0.08, 0.08), c + Vector3(0, 0.012, 0), Vector3(0.12, 0.016, 0.018))   # the spring clip
			k.box("metal", Color(0.1, 0.09, 0.08), c + Vector3(0, -0.005, s * 0.04), Vector3(0.05, 0.03, 0.04))   # shoulder


## Everything you see inside a LAST TRAIN coach (D-1583), in the coach's frame (x along it, `f` the floor, `top` the
## ceiling, `hw` half its width): barred windows with frames and sills, slatted benches with backs and end screens,
## luggage racks, round poles, panel seams and screws, a checker-plate floor, ceiling panels with tube housings, route
## maps over the doors, plain poster frames, an alarm chain and an extinguisher.
static func inside(k: PartKit, f: float, top: float, hw: float, l: float, doors: Array, door_w: float, door_h: float) -> void:
	var steel := Color(0.45, 0.47, 0.48)
	var green := Color(0.36, 0.45, 0.4)
	var glass := StandardMaterial3D.new()
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color = Color(0.35, 0.45, 0.45, 0.13)
	glass.roughness = 0.08
	glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	k.custom_mats["window"] = glass
	var bays := []
	var from := -l * 0.5
	for d: float in doors:
		bays.append([from, d - door_w * 0.5])
		from = d + door_w * 0.5
	bays.append([from, l * 0.5])
	for side: float in [-1.0, 1.0]:
		var wall := side * (hw - 0.1)
		for b in bays.size():
			var x0: float = bays[b][0]
			var x1: float = bays[b][1]
			var w0 := x0 + 0.16
			var w1 := x1 - 0.16
			var n := maxi(int((w1 - w0) / 1.35), 1)
			for i in n:                                   # windows
				var a := lerpf(w0, w1, float(i) / n)
				var c := lerpf(w0, w1, float(i + 1) / n)
				var mid := (a + c) * 0.5
				k.box("window", Color.WHITE, Vector3(mid, f + 1.35, side * (hw - 0.04)), Vector3(c - a, 0.7, 0.006))
				for e: float in [a, c]:
					k.box("metal", steel, Vector3(e, f + 1.35, side * (hw - 0.05)), Vector3(0.07, 0.72, 0.13))
				k.box("metal", steel, Vector3(mid, f + 1.0, side * (hw - 0.07)), Vector3(c - a, 0.04, 0.17))
				k.box("metal", steel, Vector3(mid, f + 1.7, side * (hw - 0.05)), Vector3(c - a, 0.04, 0.13))
				for y in 4:
					k.cyl("metal", steel.darkened(0.25), Vector3(a, f + 1.12 + y * 0.15, side * (hw - 0.02)), Vector3(c, f + 1.12 + y * 0.15, side * (hw - 0.02)), 0.009, -1.0, 6, false)
				k.box("paint", green.darkened(0.25), Vector3(a, f + 0.5, wall), Vector3(0.014, 1.0, 0.006))      # panel seams
				k.box("paint", green.darkened(0.25), Vector3(a, f + 2.12, wall), Vector3(0.014, 0.78, 0.006))
				for y: float in [0.62, 0.92, 1.8, 2.4]:
					for s: float in [-0.05, 0.05]:
						k.cyl("metal", steel, Vector3(a + s, f + y, wall), Vector3(a + s, f + y, wall - side * 0.006), 0.009, -1.0, 6)
			k.box("paint", Color(0.09, 0.1, 0.1), Vector3((x0 + x1) * 0.5, f + 0.06, wall), Vector3(x1 - x0, 0.12, 0.02))   # skirting
			if x1 - x0 < 2.4:
				continue
			# The bench: a steel frame, five wooden slats, a slatted back, end screens with a pole beside each doorway.
			var s0 := x0 + (0.9 if b == 0 else 0.3)
			var s1 := x1 - (0.9 if b == bays.size() - 1 else 0.3)
			var sm := (s0 + s1) * 0.5
			var sl := s1 - s0
			for i in 5:
				k.box("wood", Color(0.36, 0.2, 0.085).darkened(0.06 * (i % 2)), Vector3(sm, f + 0.45, side * (hw - 0.18 - i * 0.092)), Vector3(sl, 0.03, 0.078))
			for i in 3:
				k.box("wood", Color(0.36, 0.2, 0.085), Vector3(sm, f + 0.6 + i * 0.12, side * (hw - 0.135 - i * -0.008)), Vector3(sl, 0.095, 0.022))
			var legs := int(sl / 1.1) + 1
			for i in legs + 1:
				var x := lerpf(s0 + 0.05, s1 - 0.05, float(i) / legs)
				k.box("metal", steel.darkened(0.4), Vector3(x, f + 0.41, side * (hw - 0.36)), Vector3(0.04, 0.05, 0.48))
				k.box("metal", steel.darkened(0.4), Vector3(x, f + 0.2, side * (hw - 0.56)), Vector3(0.04, 0.4, 0.04))
			k.box("metal", steel.darkened(0.5), Vector3(sm, f + 0.2, side * (hw - 0.16)), Vector3(sl, 0.4, 0.02))
			for e: float in [s0, s1]:
				k.box("paint", green.darkened(0.15), Vector3(e, f + 0.62, side * (hw - 0.36)), Vector3(0.03, 0.8, 0.5))
				k.cyl("paint", Color(0.5, 0.51, 0.52), Vector3(e, f, side * (hw - 0.63)), Vector3(e, top - 0.02, side * (hw - 0.63)), 0.018, -1.0, 10, false)
			# The luggage rack: two tubes and wire on brackets.
			for z: float in [0.14, 0.42]:
				k.cyl("metal", steel, Vector3(s0, f + 1.86, side * (hw - z)), Vector3(s1, f + 1.86, side * (hw - z)), 0.013, -1.0, 8, false)
			for i in int(sl / 0.12):
				k.cyl("metal", steel.darkened(0.2), Vector3(s0 + i * 0.12, f + 1.86, side * (hw - 0.14)), Vector3(s0 + i * 0.12, f + 1.86, side * (hw - 0.42)), 0.004, -1.0, 4, false)
			for i in legs + 1:
				k.box("metal", steel.darkened(0.3), Vector3(lerpf(s0 + 0.1, s1 - 0.1, float(i) / legs), f + 1.82, side * (hw - 0.26)), Vector3(0.025, 0.05, 0.34))
			# A plain framed poster above the rack.
			var hue := Color.from_hsv(fposmod(b * 0.29 + side * 0.17 + 0.4, 1.0), 0.55, 0.45)
			k.box("metal", steel, Vector3(sm, f + 2.16, wall), Vector3(0.96, 0.34, 0.012))
			k.box("paint_matte", hue, Vector3(sm, f + 2.16, wall - side * 0.008), Vector3(0.9, 0.29, 0.004))
			k.box("paint_matte", hue.lightened(0.55), Vector3(sm - 0.24, f + 2.16, wall - side * 0.011), Vector3(0.3, 0.2, 0.003))
			for i in 3:
				k.box("paint_matte", Color(0.8, 0.78, 0.7), Vector3(sm + 0.17, f + 2.23 - i * 0.07, wall - side * 0.011), Vector3(0.4 - i * 0.09, 0.03, 0.003))
		# Over each doorway: the line map (a stripe with stops) in a frame.
		for d: float in doors:
			var y := f + door_h + 0.2
			k.box("metal", steel, Vector3(d, y, wall), Vector3(door_w - 0.06, 0.24, 0.012))
			k.box("paint_matte", Color(0.75, 0.74, 0.68), Vector3(d, y, wall - side * 0.008), Vector3(door_w - 0.12, 0.19, 0.004))
			k.box("paint_matte", Color(0.5, 0.05, 0.07), Vector3(d, y + 0.02, wall - side * 0.011), Vector3(door_w - 0.3, 0.018, 0.003))
			for i in 7:
				var sx := d - (door_w - 0.36) * 0.5 + i * (door_w - 0.36) / 6.0
				k.cyl("paint_matte", Color(0.03, 0.03, 0.04), Vector3(sx, y + 0.02, wall - side * 0.01), Vector3(sx, y + 0.02, wall - side * 0.014), 0.014, -1.0, 8)
				k.box("paint_matte", Color(0.2, 0.2, 0.2), Vector3(sx, y - 0.035, wall - side * 0.011), Vector3(0.07, 0.012, 0.003))
			k.box("metal_bright", Color(0.5, 0.5, 0.48), Vector3(d, f + 0.004, side * (hw - 0.12)), Vector3(door_w, 0.012, 0.22))   # worn door sill
			for i in 5:
				k.box("metal", Color(0.25, 0.25, 0.25), Vector3(d, f + 0.012, side * (hw - 0.2 + i * 0.035)), Vector3(door_w, 0.004, 0.012))
		# The alarm chain in its pipe.
		k.cyl("paint", Color(0.55, 0.05, 0.04), Vector3(-l * 0.5 + 0.3, top - 0.12, side * (hw - 0.14)), Vector3(l * 0.5 - 0.3, top - 0.12, side * (hw - 0.14)), 0.012, -1.0, 6, false)
	# Floor: rubber down the middle, a raised diamond tread (staggered bars), worn paler by the doors.
	k.box("rubber", Color(0.075, 0.08, 0.08), Vector3(0, f + 0.003, 0), Vector3(l - 0.1, 0.006, 1.5))
	for i in int(l / 0.16):
		for j in 7:
			var a := 0.7 if (i + j) % 2 == 0 else -0.7
			k.box("rubber", Color(0.12, 0.125, 0.125), Vector3(-l * 0.5 + 0.12 + i * 0.16, f + 0.007, -0.6 + j * 0.2), Vector3(0.09, 0.004, 0.018), Basis(Vector3.UP, a))
	# Ceiling: enamel panels with seams, tube housings and a rail for the poles.
	for i in int(l / 1.6) + 1:
		k.box("paint", Color(0.4, 0.42, 0.4), Vector3(-l * 0.5 + 0.1 + i * 1.6, top - 0.032, 0), Vector3(0.02, 0.006, hw * 2.0 - 0.3))
	for z: float in [-0.62, 0.62]:
		var x := -l * 0.5 + 1.5
		while x < l * 0.5 - 1.0:
			k.box("paint", Color(0.6, 0.62, 0.6), Vector3(x, top - 0.035, z), Vector3(1.34, 0.03, 0.16))
			for e: float in [-0.64, 0.64]:
				k.box("plastic", Color(0.7, 0.7, 0.66), Vector3(x + e, top - 0.06, z), Vector3(0.05, 0.06, 0.09))
			x += 2.5
	# Round poles down the middle, a rubber foot and a collar each.
	for b: Array in bays:
		for px in range(int(b[0]) + 1, int(b[1]), 3):
			for p: Vector2 in [Vector2(px, 0.42), Vector2(px + 1.5, -0.42)]:
				if absf(p.x) > l * 0.5 - 0.5:
					continue
				k.cyl("paint", Color(0.5, 0.51, 0.52), Vector3(p.x, f, p.y), Vector3(p.x, top - 0.02, p.y), 0.019, -1.0, 12, false)
				k.cyl("rubber", Color(0.04, 0.04, 0.04), Vector3(p.x, f, p.y), Vector3(p.x, f + 0.03, p.y), 0.04, 0.03, 12)
				k.cyl("metal", steel, Vector3(p.x, top - 0.05, p.y), Vector3(p.x, top - 0.02, p.y), 0.036, -1.0, 12)
	# An extinguisher by the far door.
	var ex := Vector3(l * 0.5 - 0.35, f + 0.75, hw - 0.24)
	k.cyl("paint", Color(0.5, 0.03, 0.03), ex, ex + Vector3(0, 0.42, 0), 0.07, -1.0, 14)
	k.cyl("paint", Color(0.5, 0.03, 0.03), ex + Vector3(0, 0.42, 0), ex + Vector3(0, 0.48, 0), 0.07, 0.03, 14)
	k.box("metal", Color(0.08, 0.08, 0.08), ex + Vector3(0, 0.52, -0.02), Vector3(0.03, 0.07, 0.13))
