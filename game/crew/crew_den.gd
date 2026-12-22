class_name CrewDen
extends RefCounted
## What makes the crew's HQ theirs (D-1587): a sofa and table where they wait for the night, a rug, helmets and jackets
## on hooks, a radio, crates and spare parts, a neon line under the crew's name, a banner in its colour, strings of small
## bulbs, wiring; from the warehouse up also a painted wall, high barred windows, a duct, a stock rack and a punching bag.
## One merged mesh per level and colour. A menu room, so nothing here collides; everything stays clear of the stations.

const STEEL := Color(0.42, 0.44, 0.45)
const WOOD := Color(0.34, 0.2, 0.1)
const PAPER := Color(0.78, 0.76, 0.68)


## `r` the room's size, `level` 1–4, `tint` the crew's colour.
static func build(k: PartKit, r: Vector3, level: int, tint: Color) -> void:
	var hx := r.x * 0.5 - 0.1
	var hz := r.z * 0.5 - 0.1
	var big := level >= 2
	k.custom_mats["neon"] = NightKit.glow_mat(tint.lightened(0.15), 3.0)
	k.custom_mats["bulb"] = NightKit.glow_mat(Color(1.0, 0.76, 0.42), 3.0)
	k.custom_mats["pane"] = NightKit.glow_mat(Color(0.16, 0.2, 0.28), 0.6)
	_rug(k, Vector3(-0.3, 0.0, 0.3), Vector2(3.2, 2.5), Color(0.045, 0.065, 0.12))   # never red on a floor
	# The corner where they wait: left of the evidence wall, under the trophy shelf.
	var corner := Vector3(-hx + 1.35, 0, -hz + 0.5) if not big else Vector3(-hx * 0.62, 0, -hz + 0.5)
	k.push(Transform3D(Basis(), corner))
	_sofa(k, 1.9 if not big else 2.3, Color(0.13, 0.2, 0.19))
	k.pop()
	k.push(Transform3D(Basis(Vector3.UP, 0.06), corner + Vector3(0.15, 0, 1.05)))
	_low_table(k)
	k.pop()
	# Under the evidence wall: a bench of crates with the radio and tins on it.
	k.push(Transform3D(Basis(), Vector3(0.35, 0, -hz + 0.32)))
	for i in 3:
		k.push(Transform3D(Basis(Vector3.UP, 0.04 * (i - 1)), Vector3(-0.55 + i * 0.56, 0, 0)))
		PrisonParts.crate(k, Vector3(0.52, 0.42, 0.44))
		k.pop()
	_radio(k, Vector3(-0.5, 0.45, 0.02), tint)
	for i in 4:
		k.cyl("paint", [Color(0.45, 0.33, 0.06), Color(0.1, 0.25, 0.14), Color(0.12, 0.2, 0.36)][i % 3], Vector3(0.1 + i * 0.14, 0.44, 0.03 * (i % 2)), Vector3(0.1 + i * 0.14, 0.6, 0.03 * (i % 2)), 0.05, -1.0, 14)
	k.pop()
	# The neon line under the crew's name (the name itself is a label the HQ draws).
	var ny := 2.5 if not big else 3.12
	for y: float in [ny, ny - 0.045]:
		k.cyl("neon", tint, Vector3(-1.35, y, -hz + 0.05), Vector3(1.55, y, -hz + 0.05), 0.011, -1.0, 8)
	for x: float in [-1.2, 0.1, 1.4]:
		k.box("metal", Color(0.08, 0.08, 0.08), Vector3(x, ny - 0.02, -hz + 0.02), Vector3(0.03, 0.09, 0.05))
	# Hooks with helmets and jackets on the left wall, behind the workbench.
	k.push(Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-hx, 0, -hz + 1.75 if not big else -0.7)))
	_hooks(k, tint)
	k.pop()
	# Bulb strings between the roof beams.
	var by := r.y - 0.32
	for z: float in [-hz * 0.55, hz * 0.2]:
		_bulbs(k, Vector3(-hx, by, z), Vector3(hx, by - 0.05, z - 0.5))
	# Surface wiring along the back wall and down to a switchboard.
	k.cyl("plastic", Color(0.5, 0.5, 0.47), Vector3(-hx, r.y - 0.5, -hz + 0.02), Vector3(hx, r.y - 0.5, -hz + 0.02), 0.013, -1.0, 8, false)
	for i in int(hx * 2.0 / 0.8):
		k.box("metal", STEEL, Vector3(-hx + 0.4 + i * 0.8, r.y - 0.5, -hz + 0.018), Vector3(0.03, 0.05, 0.03))
	# Posters: plain colours and shapes, no faces and no brands.
	for i in 3 if not big else 4:
		k.push(Transform3D(Basis(Vector3.UP, PI * 0.5) * Basis(Vector3.BACK, 0.025 * (i - 1)), Vector3(-hx + 0.005, 2.35 + 0.12 * (i % 2), 0.1 + i * 0.7)))
		_poster(k, i, tint)
		k.pop()
	if big:
		_hall(k, r, hx, hz, tint, level)


static func _rug(k: PartKit, at: Vector3, s: Vector2, col: Color) -> void:
	k.box("fabric", col, at + Vector3(0, 0.008, 0), Vector3(s.x, 0.012, s.y))
	k.box("fabric", Color(0.42, 0.32, 0.17), at + Vector3(0, 0.0105, 0), Vector3(s.x - 0.2, 0.012, s.y - 0.2))
	k.box("fabric", col.lightened(0.05), at + Vector3(0, 0.013, 0), Vector3(s.x - 0.3, 0.012, s.y - 0.3))
	for i in 9:
		for j: float in [-1.0, 1.0]:
			k.box("fabric", Color(0.42, 0.32, 0.17), at + Vector3(-s.x * 0.4 + i * s.x * 0.1, 0.0155, j * (s.y * 0.5 - 0.32)), Vector3(0.13, 0.01, 0.13), Basis(Vector3.UP, PI * 0.25))
	for e: float in [-1.0, 1.0]:                                     # fringe
		for i in int(s.y / 0.06):
			k.box("fabric", Color(0.5, 0.44, 0.32), at + Vector3(e * (s.x * 0.5 + 0.035), 0.005, -s.y * 0.5 + 0.03 + i * 0.06), Vector3(0.07, 0.005, 0.02))


## A tired three-seat sofa, back to the wall at z −0.4: rounded arms, sagging cushions, a blanket over one end.
static func _sofa(k: PartKit, w: float, col: Color) -> void:
	k.box("wood", WOOD.darkened(0.5), Vector3(0, 0.13, 0), Vector3(w - 0.1, 0.12, 0.74))
	for x: float in [-1.0, 1.0]:
		for z: float in [-0.3, 0.3]:
			k.cyl("wood", WOOD.darkened(0.3), Vector3(x * (w * 0.5 - 0.12), 0, z), Vector3(x * (w * 0.5 - 0.12), 0.1, z), 0.022, 0.03, 10)
		k.box("fabric", col.darkened(0.12), Vector3(x * (w * 0.5 - 0.1), 0.36, 0.0), Vector3(0.2, 0.42, 0.8))
		k.cyl("fabric", col.darkened(0.05), Vector3(x * (w * 0.5 - 0.1), 0.57, -0.4), Vector3(x * (w * 0.5 - 0.1), 0.57, 0.4), 0.115, -1.0, 18)
	k.box("fabric", col.darkened(0.15), Vector3(0, 0.5, -0.33), Vector3(w - 0.3, 0.66, 0.15))
	var n := 3
	var cw := (w - 0.42) / n
	for i in n:
		var x := -(w - 0.42) * 0.5 + cw * (i + 0.5)
		k.blob("fabric", col.lightened(0.02 * i), Vector3(x, 0.33, 0.06), Vector3(cw * 0.5 - 0.005, 0.1, 0.35), Basis(Vector3.BACK, 0.015 * (i - 1)), 0.28, 20, 10)
		k.blob("fabric", col.lightened(0.03), Vector3(x, 0.6, -0.2), Vector3(cw * 0.5 - 0.01, 0.25, 0.1), Basis(Vector3.RIGHT, -0.16), 0.32, 20, 10)
	for i in 5:                                                       # the blanket, striped, over the arm and seat
		k.box("fabric", [Color(0.4, 0.13, 0.08), Color(0.45, 0.33, 0.13), Color(0.1, 0.18, 0.28)][i % 3], Vector3(w * 0.5 - 0.42 + i * 0.075, 0.448, 0.08), Vector3(0.078, 0.02, 0.78))


## A cable drum turned on its side as a table: chai glasses, cards, a torch, a bowl of peanuts.
static func _low_table(k: PartKit) -> void:
	for y: float in [0.03, 0.4]:
		k.cyl("wood", Color(0.36, 0.24, 0.13), Vector3(0, y - 0.025, 0), Vector3(0, y + 0.025, 0), 0.42, -1.0, 28)
	k.cyl("wood", Color(0.3, 0.2, 0.11), Vector3(0, 0.05, 0), Vector3(0, 0.38, 0), 0.2, -1.0, 20)
	for i in 8:
		var a := TAU * i / 8.0
		k.cyl("metal", STEEL, Vector3(cos(a) * 0.15, 0.425, sin(a) * 0.15), Vector3(cos(a) * 0.15, 0.433, sin(a) * 0.15), 0.014, -1.0, 6)
	for i in 3:                                                       # glasses of chai
		var p := Vector3(-0.2 + i * 0.13, 0.426, 0.18 - 0.05 * (i % 2))
		k.cyl("paint", Color(0.36, 0.19, 0.08), p, p + Vector3(0, 0.06, 0), 0.022, 0.026, 12)
		k.cyl("paint", Color(0.55, 0.55, 0.52), p + Vector3(0, 0.06, 0), p + Vector3(0, 0.082, 0), 0.027, 0.028, 12, false)
	for i in 7:                                                       # a hand of cards
		k.box("paint_matte", PAPER.lightened(0.2), Vector3(0.12 + 0.03 * i, 0.428 + i * 0.0008, -0.14 + 0.02 * (i % 3)), Vector3(0.063, 0.001, 0.088), Basis(Vector3.UP, 0.4 * i))
	k.lathe("metal", STEEL, Vector3(-0.17, 0.426, -0.15), Vector3.UP, PackedVector2Array([Vector2(0.03, 0), Vector2(0.06, 0.012), Vector2(0.085, 0.045), Vector2(0.08, 0.045), Vector2(0.055, 0.016), Vector2(0.0, 0.012)]), 20, 0.0, true)


static func _radio(k: PartKit, at: Vector3, tint: Color) -> void:
	k.box("plastic", Color(0.07, 0.07, 0.075), at + Vector3(0, 0.12, 0), Vector3(0.46, 0.22, 0.13))
	for x: float in [-0.145, 0.145]:
		k.cyl("plastic", Color(0.03, 0.03, 0.03), at + Vector3(x, 0.105, 0.065), at + Vector3(x, 0.105, 0.072), 0.078, -1.0, 24)
		for r: float in [0.03, 0.055, 0.078]:
			k.torus("metal", STEEL, at + Vector3(x, 0.105, 0.073), Vector3.BACK, r, 0.003, 22, 4)
	k.box("paint_matte", tint.darkened(0.3), at + Vector3(0, 0.2, 0.066), Vector3(0.4, 0.022, 0.004))
	k.box("plastic", Color(0.02, 0.02, 0.02), at + Vector3(0, 0.1, 0.067), Vector3(0.11, 0.075, 0.004))
	k.cyl("metal", STEEL, at + Vector3(-0.16, 0.27, 0), at + Vector3(0.16, 0.27, 0), 0.011, -1.0, 8)
	for x: float in [-0.16, 0.16]:
		k.cyl("metal", STEEL, at + Vector3(x, 0.23, 0), at + Vector3(x, 0.27, 0), 0.008, -1.0, 6)
	k.cyl("metal_bright", STEEL, at + Vector3(0.2, 0.23, -0.05), at + Vector3(0.34, 0.6, -0.05), 0.0035, -1.0, 6)


static func _hooks(k: PartKit, tint: Color) -> void:
	k.box("wood", WOOD, Vector3(0, 1.72, 0.015), Vector3(1.5, 0.1, 0.03))
	for i in 4:
		var x := -0.56 + i * 0.37
		k.cyl("metal", STEEL, Vector3(x, 1.72, 0.03), Vector3(x, 1.7, 0.1), 0.008, -1.0, 6)
		if i % 2 == 0:                                                  # helmets, one in the crew's colour
			k.blob("paint", tint.darkened(0.35) if i == 0 else Color(0.06, 0.06, 0.065), Vector3(x, 1.55, 0.15), Vector3(0.125, 0.13, 0.15), Basis(), 1.0, 20, 12)
			k.box("plastic", Color(0.015, 0.02, 0.025), Vector3(x, 1.53, 0.275), Vector3(0.18, 0.085, 0.05))
		else:                                                           # jackets
			var c := Color(0.09, 0.1, 0.12) if i == 1 else Color(0.2, 0.14, 0.08)
			k.blob("fabric", c, Vector3(x, 1.34, 0.1), Vector3(0.2, 0.34, 0.075), Basis(), 0.5, 18, 10)
			for s: float in [-1.0, 1.0]:
				k.cyl("fabric", c.darkened(0.1), Vector3(x + s * 0.17, 1.55, 0.1), Vector3(x + s * 0.235, 1.05, 0.11), 0.055, 0.045, 12)
			k.box("metal", STEEL, Vector3(x, 1.33, 0.174), Vector3(0.008, 0.5, 0.004))


static func _bulbs(k: PartKit, a: Vector3, b: Vector3) -> void:
	var n := 18
	var last := a
	for i in n:
		var u := (i + 1.0) / n
		var p := a.lerp(b, u) - Vector3(0, 0.28 * 4.0 * u * (1.0 - u), 0)
		k.cyl("rubber", Color(0.03, 0.03, 0.03), last, p, 0.004, -1.0, 5, false)
		if i < n - 1:
			k.cyl("plastic", Color(0.05, 0.05, 0.05), p, p - Vector3(0, 0.03, 0), 0.009, -1.0, 8)
			k.blob("bulb", Color(1.0, 0.76, 0.42), p - Vector3(0, 0.05, 0), Vector3(0.016, 0.022, 0.016), Basis(), 1.0, 8, 6)
		last = p


static func _poster(k: PartKit, i: int, tint: Color) -> void:
	var col: Color = [Color(0.1, 0.2, 0.32), tint.darkened(0.45), Color(0.38, 0.3, 0.12), Color(0.1, 0.26, 0.2)][i % 4]
	k.box("paint_matte", col, Vector3(0, 0, 0.004), Vector3(0.48, 0.66, 0.004))
	match i % 4:
		0:                                                              # a sun over water
			k.cyl("paint_matte", Color(0.75, 0.5, 0.2), Vector3(0, 0.08, 0.006), Vector3(0, 0.08, 0.009), 0.12, -1.0, 24)
			for j in 4:
				k.box("paint_matte", PAPER, Vector3(0, -0.09 - j * 0.055, 0.009), Vector3(0.36 - j * 0.06, 0.012, 0.002))
		1:                                                              # stripes
			for j in 5:
				k.box("paint_matte", PAPER.darkened(0.1 * j), Vector3(0, 0.2 - j * 0.09, 0.008), Vector3(0.38, 0.03, 0.002), Basis(Vector3.BACK, 0.25))
		2:                                                              # a wheel
			for q: float in [0.17, 0.11, 0.05]:
				k.torus("paint_matte", Color(0.06, 0.06, 0.07), Vector3(0, 0.05, 0.008), Vector3.BACK, q, 0.01, 28, 4)
		_:                                                              # a skyline
			for j in 7:
				k.box("paint_matte", Color(0.02, 0.05, 0.05), Vector3(-0.19 + j * 0.063, -0.2 + 0.06 * ((j * 5) % 4), 0.008), Vector3(0.058, 0.2 + 0.12 * ((j * 5) % 4), 0.002))
	k.box("paint_matte", PAPER, Vector3(0, -0.27, 0.0095), Vector3(0.34, 0.03, 0.002))


## The bigger places: a painted wall band, high barred windows, a round duct, a stock rack, a bag to punch, a banner.
static func _hall(k: PartKit, r: Vector3, hx: float, hz: float, tint: Color, level: int) -> void:
	var band := Color(0.11, 0.17, 0.2)
	k.box("paint", band, Vector3(0, 0.65, -hz + 0.004), Vector3(hx * 2.0, 1.3, 0.008))
	k.box("paint", tint.darkened(0.3), Vector3(0, 1.33, -hz + 0.005), Vector3(hx * 2.0, 0.05, 0.01))
	k.box("paint", band, Vector3(-hx + 0.004, 0.65, 0), Vector3(0.008, 1.3, hz * 2.0))
	k.box("paint", tint.darkened(0.3), Vector3(-hx + 0.005, 1.33, 0), Vector3(0.01, 0.05, hz * 2.0))
	var wy := r.y - 1.15
	for i in 3:                                                       # windows up high on the left wall, the night behind them
		var z := -hz + 1.6 + i * (hz * 2.0 - 3.2) / 2.0
		k.box("metal", STEEL.darkened(0.45), Vector3(-hx + 0.02, wy, z), Vector3(0.05, 0.86, 1.5))
		for p in 6:
			k.box("pane", Color.WHITE, Vector3(-hx + 0.048, wy + (0.2 if p < 3 else -0.2), z - 0.47 + (p % 3) * 0.47), Vector3(0.006, 0.36, 0.42))
		for b in 8:
			k.cyl("metal", STEEL.darkened(0.5), Vector3(-hx + 0.09, wy - 0.42, z - 0.7 + b * 0.2), Vector3(-hx + 0.09, wy + 0.42, z - 0.7 + b * 0.2), 0.009, -1.0, 6, false)
	k.cyl("paint_matte", Color(0.4, 0.42, 0.43), Vector3(-hx, r.y - 0.62, -hz + 0.62), Vector3(hx, r.y - 0.62, -hz + 0.62), 0.2, -1.0, 24)
	for i in int(hx * 2.0 / 1.5) + 1:
		k.cyl("paint_matte", Color(0.33, 0.35, 0.36), Vector3(-hx + i * 1.5 - 0.02, r.y - 0.62, -hz + 0.62), Vector3(-hx + i * 1.5 + 0.02, r.y - 0.62, -hz + 0.62), 0.212, -1.0, 24)
	# The stock rack between the evidence wall and the lockers.
	k.push(Transform3D(Basis(), Vector3(2.15, 0, -hz + 0.34)))
	for x: float in [-0.6, 0.6]:
		for z: float in [-0.22, 0.22]:
			k.box("metal", STEEL.darkened(0.2), Vector3(x, 1.0, z), Vector3(0.04, 2.0, 0.04))
	for t in 4:
		k.box("metal", STEEL, Vector3(0, 0.16 + t * 0.58, 0), Vector3(1.24, 0.03, 0.48))
		for i in 3:
			k.push(Transform3D(Basis(), Vector3(-0.4 + i * 0.4, 0.175 + t * 0.58, 0)))
			if (t + i) % 3 == 2:
				BusinessDressing._jar(k, 0.1, 0.3, Color(0.14, 0.2, 0.16), Color(0.06, 0.06, 0.06))
			else:
				BusinessDressing._carton(k, Vector3(0.34, 0.26 + 0.07 * ((t + i) % 2), 0.38), Color(0.33, 0.23, 0.13) if i % 2 else Color(0.14, 0.18, 0.2))
			k.pop()
	k.pop()
	if level >= 3:                                                    # a heavy bag on its chain
		k.push(Transform3D(Basis(), Vector3(hx * 0.42, 0, -hz + 2.0)))
		FightParts.heavy_bag(k, r.y, Color(0.12, 0.14, 0.17))
		k.pop()
	# The crew's banner, hung from the beam over the corner.
	var bn := Vector3(-hx * 0.62, r.y - 1.75, -hz + 0.12)
	k.cyl("wood", WOOD, bn + Vector3(-0.5, 0.75, 0), bn + Vector3(0.5, 0.75, 0), 0.018, -1.0, 10)
	for i in 8:                                                       # soft folds
		k.cyl("fabric", tint.darkened(0.45 + 0.08 * (i % 2)), bn + Vector3(-0.4 + i * 0.115, 0.74, 0.01 * (i % 2)), bn + Vector3(-0.4 + i * 0.115, -0.45, 0.012 * (i % 2)), 0.064, 0.066, 10)
	k.torus("paint_matte", PAPER, bn + Vector3(0, 0.2, 0.08), Vector3.BACK, 0.2, 0.02, 28, 5)
	k.box("paint_matte", PAPER, bn + Vector3(0, 0.2, 0.08), Vector3(0.24, 0.24, 0.006), Basis(Vector3.BACK, PI * 0.25))
