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
				k.cyl("metal_bright", STEEL, p + Vector3(0, f, 0), p + Vector3(0, f + door_h, 0), 0.02, -1.0, 8)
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
