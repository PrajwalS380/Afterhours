class_name OnboardingParts
## Enter the Night's rooms part by part (D-1456): the rooftop stair-room door and its bulkhead lamp, the paper
## table with its lamp, pen and folded papers, the bathroom tiles, and the jacket on its hook by the lane door.
## Each builder notes its origin; +z is towards the camera.

const STEEL := Color("3b4046")
const WOOD := Color("3a2618")
const PAPER := Color("e9e2d0")
const INK := Color(0.12, 0.12, 0.13)
const OLIVE := Color(0.13, 0.14, 0.09)      # reads as "3b3f2e" olive once the fabric finish has lit it


## The roof door's leaf (origin on the hinge edge at the floor, the leaf runs to −x, 0.95 × 2.3, its face at
## z 0.03): pressed steel panels, three hinges, a lever handle on a rose with its lock, a scuffed kick plate,
## the peephole slot's frame and its slide, rust from the hinges and chipped paint.
static func roof_door(k: PartKit) -> void:
	var face := 0.03
	# pressed panels: two raised frames on the leaf
	for p: Vector4 in [Vector4(-0.86, 1.28, -0.1, 2.12), Vector4(-0.86, 0.18, -0.1, 1.02)]:
		var cx := (p.x + p.z) * 0.5
		var cy := (p.y + p.w) * 0.5
		var w := p.z - p.x
		var h := p.w - p.y
		k.box("paint", STEEL.lightened(0.04), Vector3(cx, p.w, face + 0.006), Vector3(w, 0.025, 0.012))
		k.box("paint", STEEL.darkened(0.15), Vector3(cx, p.y, face + 0.006), Vector3(w, 0.025, 0.012))
		k.box("paint", STEEL.lightened(0.02), Vector3(p.x, cy, face + 0.006), Vector3(0.025, h, 0.012))
		k.box("paint", STEEL.darkened(0.08), Vector3(p.z, cy, face + 0.006), Vector3(0.025, h, 0.012))
	# hinges on the outside: leaves and barrels with pins
	for y: float in [0.22, 1.15, 2.08]:
		k.box("metal_dark", Color(0.16, 0.16, 0.17), Vector3(-0.05, y, face + 0.003), Vector3(0.1, 0.12, 0.006))
		k.cyl("metal_dark", Color(0.18, 0.18, 0.19), Vector3(0.004, y - 0.065, face + 0.012), Vector3(0.004, y + 0.065, face + 0.012), 0.012, -1.0, 10)
		k.cyl("metal", Color(0.4, 0.4, 0.42), Vector3(0.004, y + 0.065, face + 0.012), Vector3(0.004, y + 0.075, face + 0.012), 0.007, -1.0, 8)
		for by: float in [-0.035, 0.035]:
			k.bolt(Vector3(-0.07, y + by, face + 0.006), Vector3.BACK, 0.005)
		k.fine = true      # rust weeping from each hinge
		k.box("paint_matte", Color(0.32, 0.17, 0.08), Vector3(-0.02, y - 0.16, face + 0.0015), Vector3(0.018, 0.2, 0.001))
		k.box("paint_matte", Color(0.4, 0.22, 0.1), Vector3(-0.035, y - 0.1, face + 0.0016), Vector3(0.01, 0.09, 0.001))
		k.fine = false
	# the lever handle on its rose, and the lock under it
	var hx := -0.86
	k.box("metal", Color(0.5, 0.5, 0.5), Vector3(hx, 1.04, face + 0.005), Vector3(0.055, 0.24, 0.01))
	k.cyl("metal", Color(0.55, 0.55, 0.56), Vector3(hx, 1.1, face + 0.01), Vector3(hx, 1.1, face + 0.055), 0.011, -1.0, 10)
	k.tube("metal", Color(0.58, 0.58, 0.6), PackedVector3Array([Vector3(hx, 1.1, face + 0.055), Vector3(hx + 0.03, 1.1, face + 0.062),
		Vector3(hx + 0.12, 1.095, face + 0.062)]), 0.009, 8)
	k.cyl("metal_bright", Color(0.7, 0.62, 0.35), Vector3(hx, 0.98, face + 0.01), Vector3(hx, 0.98, face + 0.016), 0.012, -1.0, 12)
	k.box("metal_dark", Color(0.05, 0.05, 0.05), Vector3(hx, 0.98, face + 0.0165), Vector3(0.003, 0.012, 0.001))
	k.bolt(Vector3(hx, 1.145, face + 0.01), Vector3.BACK, 0.004)
	k.bolt(Vector3(hx, 0.935, face + 0.01), Vector3.BACK, 0.004)
	# kick plate, scuffed
	k.box("metal", Color(0.42, 0.43, 0.44), Vector3(-0.475, 0.13, face + 0.002), Vector3(0.88, 0.24, 0.004))
	for i in 10:
		k.bolt(Vector3(-0.9 + i * 0.094, 0.235, face + 0.004), Vector3.BACK, 0.003)
	# peephole: a frame round the slot and the slide that covers it
	var sy := 1.62
	k.box("metal", Color(0.3, 0.31, 0.32), Vector3(-0.48, sy + 0.045, face + 0.008), Vector3(0.3, 0.035, 0.012))
	k.box("metal", Color(0.3, 0.31, 0.32), Vector3(-0.48, sy - 0.045, face + 0.008), Vector3(0.3, 0.035, 0.012))
	k.box("metal", Color(0.3, 0.31, 0.32), Vector3(-0.615, sy, face + 0.008), Vector3(0.03, 0.06, 0.012))
	k.box("metal", Color(0.3, 0.31, 0.32), Vector3(-0.345, sy, face + 0.008), Vector3(0.03, 0.06, 0.012))
	k.box("metal_dark", Color(0.03, 0.03, 0.03), Vector3(-0.48, sy, face + 0.001), Vector3(0.22, 0.05, 0.002))
	k.box("metal_dark", Color(0.2, 0.2, 0.21), Vector3(-0.48, sy + 0.095, face + 0.016), Vector3(0.24, 0.06, 0.004))
	k.cyl("metal", Color(0.45, 0.45, 0.46), Vector3(-0.48, sy + 0.1, face + 0.018), Vector3(-0.48, sy + 0.1, face + 0.03), 0.006, -1.0, 8)
	k.fine = true      # chipped paint and a stencilled warning
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	for i in 22:
		var c := Vector3(rng.randf_range(-0.9, -0.05), rng.randf_range(0.05, 2.25), face + 0.0012)
		k.box("metal_dark", Color(0.24, 0.2, 0.17), c, Vector3(rng.randf_range(0.005, 0.03), rng.randf_range(0.004, 0.02), 0.001))
	k.box("paint_matte", Color(0.85, 0.75, 0.2), Vector3(-0.48, 1.9, face + 0.013), Vector3(0.36, 0.05, 0.001))
	for i in 6:
		k.box("paint_matte", Color(0.08, 0.08, 0.08), Vector3(-0.63 + i * 0.06, 1.9, face + 0.0136), Vector3(0.03, 0.05, 0.001), Basis(Vector3.BACK, 0.6))
	k.fine = false


## The roof door's frame, threshold and services (origin on the floor in the middle of the opening, the wall's face at
## z 0.025): angle-steel jambs and head, a steel threshold, a conduit with saddles from the lamp to a junction box,
## and a rain-streaked electricity box.
static func door_frame(k: PartKit) -> void:
	var f := 0.025
	for sx: float in [-1.0, 1.0]:
		k.box("paint", STEEL.darkened(0.2), Vector3(sx * 0.53, 1.17, f + 0.004), Vector3(0.07, 2.36, 0.008))
		k.box("paint", STEEL.darkened(0.2), Vector3(sx * 0.502, 1.17, f - 0.06), Vector3(0.008, 2.36, 0.12))
		for y: float in [0.3, 1.2, 2.1]:
			k.bolt(Vector3(sx * 0.545, y, f + 0.008), Vector3.BACK, 0.005)
	k.box("paint", STEEL.darkened(0.2), Vector3(0, 2.335, f + 0.004), Vector3(1.13, 0.07, 0.008))
	k.box("paint", STEEL.darkened(0.2), Vector3(0, 2.302, f - 0.06), Vector3(1.0, 0.008, 0.12))
	k.box("metal", Color(0.35, 0.35, 0.36), Vector3(0, 0.012, -0.08), Vector3(1.0, 0.024, 0.24))
	for i in 12:
		k.box("metal_dark", Color(0.2, 0.2, 0.21), Vector3(-0.44 + i * 0.08, 0.0245, -0.08), Vector3(0.03, 0.002, 0.2))
	# conduit from the lamp to a junction box, then down the wall
	var c := f + 0.018
	k.tube("metal", Color(0.5, 0.5, 0.5), PackedVector3Array([Vector3(0.12, 2.62, c), Vector3(1.63, 2.62, c)]), 0.012, 8)
	k.box("metal", Color(0.45, 0.46, 0.46), Vector3(1.7, 2.62, f + 0.03), Vector3(0.14, 0.14, 0.06))
	k.bolt(Vector3(1.7, 2.62, f + 0.061), Vector3.BACK, 0.006)
	k.tube("metal", Color(0.5, 0.5, 0.5), PackedVector3Array([Vector3(1.7, 2.55, c), Vector3(1.7, 1.72, c)]), 0.012, 8)
	for x: float in [0.5, 0.95, 1.4]:
		k.box("metal", Color(0.55, 0.55, 0.55), Vector3(x, 2.62, c), Vector3(0.018, 0.034, 0.03))
	# electricity box: steel cabinet with a hinge, a latch and a hazard plate
	k.box("paint", Color(0.42, 0.44, 0.4), Vector3(1.7, 1.45, f + 0.08), Vector3(0.36, 0.5, 0.16))
	k.box("paint", Color(0.38, 0.4, 0.36), Vector3(1.7, 1.71, f + 0.09), Vector3(0.4, 0.03, 0.2))
	k.box("metal_dark", Color(0.15, 0.15, 0.15), Vector3(1.53, 1.45, f + 0.162), Vector3(0.012, 0.4, 0.01))
	k.box("metal", Color(0.55, 0.55, 0.55), Vector3(1.86, 1.45, f + 0.165), Vector3(0.02, 0.06, 0.012))
	k.box("paint_matte", Color(0.9, 0.75, 0.15), Vector3(1.7, 1.55, f + 0.161), Vector3(0.12, 0.1, 0.002))
	k.box("paint_matte", Color(0.08, 0.08, 0.08), Vector3(1.7, 1.55, f + 0.1625), Vector3(0.012, 0.07, 0.001), Basis(Vector3.BACK, 0.35))
	k.fine = true
	for x: float in [1.58, 1.66, 1.79]:
		k.box("paint_matte", Color(0.2, 0.15, 0.1), Vector3(x, 1.12, f + 0.161), Vector3(0.008, 0.16, 0.001))
	k.fine = false


## The caged bulkhead lamp over the roof door (origin at its lens; the wall's face is 0.135 behind): an oval cast
## body on its back plate, a glowing lens, a cage of bars on a rim and two screws.
static func bulkhead(k: PartKit, light: Color) -> void:
	k.custom_mats["lens"] = NightKit.glow_mat(light, 5.0)
	var back := -0.135
	k.blob("cast", Color(0.2, 0.2, 0.19), Vector3(0, 0, back + 0.02), Vector3(0.17, 0.1, 0.02), Basis.IDENTITY, 0.6, 16, 6)
	k.blob("cast", Color(0.24, 0.24, 0.23), Vector3(0, 0, back + 0.07), Vector3(0.15, 0.085, 0.05), Basis.IDENTITY, 0.6, 16, 8)
	k.blob("lens", Color.WHITE, Vector3(0, 0, -0.04), Vector3(0.12, 0.065, 0.04), Basis.IDENTITY, 0.6, 16, 8)
	k.torus("metal_dark", Color(0.18, 0.18, 0.18), Vector3(0, 0, -0.04), Vector3.BACK, 0.135, 0.008, 24)
	for x: float in [-0.08, -0.027, 0.027, 0.08]:
		var h := 0.075 * sqrt(maxf(0.0, 1.0 - pow(x / 0.135, 2.0)))
		k.tube("metal_dark", Color(0.18, 0.18, 0.18), PackedVector3Array([Vector3(x, -h, -0.04), Vector3(x, -h * 0.6, 0.005),
			Vector3(x, 0, 0.012), Vector3(x, h * 0.6, 0.005), Vector3(x, h, -0.04)]), 0.0045, 6, false)
	for sx: float in [-1.0, 1.0]:
		k.bolt(Vector3(sx * 0.15, 0, back + 0.042), Vector3.BACK, 0.007)
	k.fine = true
	k.box("paint_matte", Color(0.15, 0.1, 0.06), Vector3(0.0, -0.16, back + 0.002), Vector3(0.12, 0.12, 0.001))
	k.fine = false


## The table (origin on the floor under the top's middle, 1.6 × 0.9, top at 0.79): a planked top with a bevelled
## edge, an apron, turned legs and stretchers, a ring stain, a glass of chai and a box of matches.
static func table(k: PartKit) -> void:
	k.box("wood", WOOD, Vector3(0, 0.77, 0), Vector3(1.6, 0.04, 0.9))
	k.box("wood", WOOD.darkened(0.15), Vector3(0, 0.745, 0), Vector3(1.57, 0.012, 0.87))
	for x: float in [-0.4, 0.0, 0.4]:
		k.box("wood", WOOD.darkened(0.45), Vector3(x, 0.7905, 0), Vector3(0.004, 0.001, 0.9))
	for sz: float in [-1.0, 1.0]:
		k.box("wood", WOOD.darkened(0.08), Vector3(0, 0.69, sz * 0.38), Vector3(1.36, 0.08, 0.024))
	for sx: float in [-1.0, 1.0]:
		k.box("wood", WOOD.darkened(0.08), Vector3(sx * 0.7, 0.69, 0), Vector3(0.024, 0.08, 0.72))
	var leg := PackedVector2Array([Vector2(0.026, 0.0), Vector2(0.024, 0.02), Vector2(0.018, 0.05), Vector2(0.022, 0.1),
		Vector2(0.02, 0.35), Vector2(0.026, 0.42), Vector2(0.03, 0.44), Vector2(0.03, 0.75)])
	for c: Vector2 in [Vector2(-0.72, -0.4), Vector2(0.72, -0.4), Vector2(-0.72, 0.4), Vector2(0.72, 0.4)]:
		k.lathe("wood", WOOD, Vector3(c.x, 0, c.y), Vector3.UP, leg, 10)
	for sz: float in [-1.0, 1.0]:
		k.cyl("wood", WOOD.darkened(0.05), Vector3(-0.72, 0.16, sz * 0.4), Vector3(0.72, 0.16, sz * 0.4), 0.012, -1.0, 8)
	k.cyl("wood", WOOD.darkened(0.05), Vector3(-0.72, 0.16, -0.4), Vector3(-0.72, 0.16, 0.4), 0.012, -1.0, 8)
	k.cyl("wood", WOOD.darkened(0.05), Vector3(0.72, 0.16, -0.4), Vector3(0.72, 0.16, 0.4), 0.012, -1.0, 8)
	# chai glass and a matchbox, a ring stain where another glass stood
	k.lathe("glass", Color(0.85, 0.7, 0.45, 0.65), Vector3(0.66, 0.79, -0.3), Vector3.UP, PackedVector2Array([Vector2(0, 0),
		Vector2(0.024, 0.0), Vector2(0.031, 0.085), Vector2(0.0, 0.085)]), 12)
	k.box("paint_matte", Color(0.75, 0.2, 0.12), Vector3(0.6, 0.798, 0.18), Vector3(0.05, 0.016, 0.035), Basis(Vector3.UP, 0.5))
	k.box("paint_matte", Color(0.35, 0.18, 0.1), Vector3(0.6, 0.8065, 0.18), Vector3(0.046, 0.001, 0.008), Basis(Vector3.UP, 0.5))
	k.fine = true
	k.torus("wood", WOOD.darkened(0.5), Vector3(-0.2, 0.7902, 0.28), Vector3.UP, 0.03, 0.0025, 20)
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	for i in 14:
		k.box("wood", WOOD.lightened(0.18), Vector3(rng.randf_range(-0.75, 0.75), 0.7903, rng.randf_range(-0.42, 0.42)),
			Vector3(rng.randf_range(0.03, 0.12), 0.0006, 0.0015), Basis(Vector3.UP, rng.randf_range(-0.6, 0.6)))
	k.fine = false


## One folded paper (origin at its middle on the table, 0.3 wide × 0.4 deep, its head towards −z): a sheet folded in
## three and opened, the last third still lifting off the table, a printed heading, body text, a stamp and the
## line to sign on. `kind` 0, 1, 2 changes the layout a little.
static func paper(k: PartKit, kind: int) -> void:
	var t := 0.0015
	var third := 0.4 / 3.0
	k.box("paint_matte", PAPER, Vector3(0, t * 0.5, -third), Vector3(0.3, t, third))
	k.box("paint_matte", PAPER.darkened(0.03), Vector3(0, t * 0.5, 0), Vector3(0.3, t, third))
	var lift := 0.09 + 0.03 * kind
	var b := Basis(Vector3.RIGHT, -lift)
	k.box("paint_matte", PAPER.darkened(0.06), Vector3(0, t * 0.5, third * 0.5) + b * Vector3(0, 0, third * 0.5), Vector3(0.3, t, third), b)
	for z: float in [-third * 0.5, third * 0.5]:
		k.box("paint_matte", PAPER.darkened(0.18), Vector3(0, t + 0.0002, z), Vector3(0.3, 0.0004, 0.0015))
	# heading, body lines and a stamp
	var top := t + 0.0004
	k.box("paint_matte", INK, Vector3(-0.04, top, -0.18), Vector3(0.16 - 0.02 * kind, 0.0004, 0.012))
	k.box("paint_matte", INK.lightened(0.25), Vector3(-0.06, top, -0.163), Vector3(0.12, 0.0004, 0.005))
	var rng := RandomNumberGenerator.new()
	rng.seed = 30 + kind
	var z := -0.145
	while z < 0.06:
		if rng.randf() < 0.15:
			z += 0.01      # a paragraph break
		var w := 0.24 if rng.randf() > 0.2 else rng.randf_range(0.08, 0.2)
		k.box("paint_matte", INK.lightened(0.35), Vector3(-0.12 + w * 0.5, top, z), Vector3(w, 0.0004, 0.0035))
		z += 0.0095
	k.torus("paint_matte", Color(0.25, 0.3, 0.55), Vector3(0.09, top, -0.03 + 0.04 * kind), Vector3.UP, 0.022, 0.0016, 18)
	# signature line and its cross on the lifted third
	var sig := Vector3(0, t * 0.5, third * 0.5) + b * Vector3(0, t * 0.5 + 0.0004, third * 0.55)
	k.box("paint_matte", INK, sig, Vector3(0.18, 0.0004, 0.0018), b)
	k.box("paint_matte", INK, sig + b * Vector3(-0.1, 0, -0.008), Vector3(0.012, 0.0004, 0.002), b * Basis(Vector3.UP, 0.8))
	k.box("paint_matte", INK, sig + b * Vector3(-0.1, 0, -0.008), Vector3(0.012, 0.0004, 0.002), b * Basis(Vector3.UP, -0.8))


## A ballpoint pen lying on the table (origin at its middle, along +z, 0.14 long): a steel tip, a rubber grip, a
## glossy barrel with its push button and a clip.
static func pen(k: PartKit) -> void:
	var r := 0.0055
	k.lathe("plastic_gloss", Color(0.06, 0.06, 0.07), Vector3(0, r, -0.07), Vector3.BACK, PackedVector2Array([
		Vector2(0.0, 0.0), Vector2(0.0012, 0.0), Vector2(0.002, 0.006)]), 8)
	k.lathe("metal_bright", Color(0.75, 0.75, 0.75), Vector3(0, r, -0.07), Vector3.BACK, PackedVector2Array([
		Vector2(0.002, 0.006), Vector2(0.004, 0.016), Vector2(0.0045, 0.02)]), 10, 0.0, false)
	k.cyl("rubber", Color(0.1, 0.1, 0.11), Vector3(0, r, -0.05), Vector3(0, r, -0.01), r, -1.0, 12)
	k.cyl("plastic_gloss", Color(0.1, 0.13, 0.3), Vector3(0, r, -0.01), Vector3(0, r, 0.06), r, -1.0, 12)
	k.cyl("metal_bright", Color(0.75, 0.75, 0.75), Vector3(0, r, 0.06), Vector3(0, r, 0.063), r * 1.05, -1.0, 12)
	k.cyl("plastic_gloss", Color(0.1, 0.13, 0.3), Vector3(0, r, 0.063), Vector3(0, r, 0.07), r * 0.6, -1.0, 10)
	k.box("metal_bright", Color(0.75, 0.75, 0.75), Vector3(0, r * 2.0 + 0.0008, 0.035), Vector3(0.003, 0.0012, 0.05))
	k.box("metal_bright", Color(0.75, 0.75, 0.75), Vector3(0, r * 1.6, 0.059), Vector3(0.003, 0.006, 0.004))


## The table lamp hanging on its cord (origin at the bulb; the cord runs up to `cord_up`): a green enamel shade with
## a white inside and a rolled rim, a steel cap and socket, a pearl bulb and a fabric cord to a ceiling rose.
static func hanging_lamp(k: PartKit, glow: Color, cord_up: float) -> void:
	k.custom_mats["bulb"] = NightKit.glow_mat(glow, 4.0)
	var o := Vector3(0, -0.08, 0)
	var shade := PackedVector2Array([Vector2(0.162, 0.0), Vector2(0.15, 0.03), Vector2(0.115, 0.08), Vector2(0.08, 0.13),
		Vector2(0.06, 0.16)])
	k.lathe("paint", Color("1e3b2c"), o, Vector3.UP, shade, 24, 0.0, false)
	var inner := PackedVector2Array()
	for i in range(shade.size() - 1, -1, -1):
		inner.append(Vector2(shade[i].x - 0.004, shade[i].y))
	k.lathe("paint_matte", Color(0.92, 0.9, 0.85), o, Vector3.UP, inner, 24, 0.0, false)
	k.torus("paint", Color("1e3b2c"), o, Vector3.UP, 0.161, 0.004, 24)
	k.lathe("metal", Color(0.5, 0.5, 0.52), o + Vector3(0, 0.155, 0), Vector3.UP, PackedVector2Array([Vector2(0.064, 0.0),
		Vector2(0.04, 0.025), Vector2(0.016, 0.035), Vector2(0.0, 0.04)]), 16)
	k.cyl("polymer", Color(0.12, 0.11, 0.1), Vector3(0, 0.02, 0), Vector3(0, 0.11, 0), 0.016, -1.0, 12)
	k.blob("bulb", Color.WHITE, Vector3(0, -0.015, 0), Vector3(0.03, 0.04, 0.03), Basis.IDENTITY, 1.0, 12, 8)
	var cord := PackedVector3Array()
	for i in 9:
		var y := 0.19 + (cord_up - 0.19) * float(i) / 8.0
		cord.append(Vector3(0.002 * sin(i * 1.7), y, 0.002 * cos(i * 1.7)))
	k.tube("fabric", Color(0.2, 0.17, 0.14), cord, 0.004, 6)
	k.lathe("paint", Color(0.85, 0.84, 0.8), Vector3(0, cord_up, 0), Vector3.UP, PackedVector2Array([Vector2(0.01, -0.03),
		Vector2(0.04, -0.02), Vector2(0.045, 0.0)]), 16)


## The bathroom's back wall dressing (origin on the floor at the wall's face, +z into the room, 4 m wide): grout lines
## over the tiles, a chipped dado border, a cold-water pipe with its valve, and a towel on a hook.
static func bathroom_wall(k: PartKit, tile: Color) -> void:
	var grout := tile.darkened(0.35)
	for i in 13:
		k.box("paint_matte", grout, Vector3(0, 0.15 + i * 0.15, 0.002), Vector3(3.6, 0.006, 0.003))
	for i in 25:
		k.box("paint_matte", grout, Vector3(-1.8 + i * 0.15, 0.97, 0.002), Vector3(0.006, 1.94, 0.003))
	k.box("paint", tile.darkened(0.25), Vector3(0, 1.98, 0.008), Vector3(3.6, 0.06, 0.016))
	k.box("paint", Color(0.2, 0.2, 0.2), Vector3(0, 0.05, 0.01), Vector3(3.6, 0.1, 0.02))
	k.tube("metal", Color(0.5, 0.5, 0.48), PackedVector3Array([Vector3(1.4, 2.9, 0.04), Vector3(1.4, 1.3, 0.04),
		Vector3(1.4, 1.25, 0.06), Vector3(1.4, 1.25, 0.16)]), 0.012, 8)
	k.cyl("metal_bright", Color(0.7, 0.6, 0.3), Vector3(1.4, 1.6, 0.04), Vector3(1.4, 1.6, 0.08), 0.02, -1.0, 10)
	k.cyl("paint", Color(0.6, 0.12, 0.1), Vector3(1.4, 1.6, 0.08), Vector3(1.4, 1.6, 0.09), 0.035, -1.0, 6)
	for y: float in [2.4, 1.9]:
		k.box("metal", Color(0.55, 0.55, 0.55), Vector3(1.4, y, 0.03), Vector3(0.04, 0.02, 0.03))
	# towel on a hook
	k.box("metal", Color(0.6, 0.6, 0.6), Vector3(-1.3, 1.62, 0.01), Vector3(0.04, 0.06, 0.02))
	k.tube("metal", Color(0.6, 0.6, 0.6), PackedVector3Array([Vector3(-1.3, 1.6, 0.015), Vector3(-1.3, 1.6, 0.05),
		Vector3(-1.3, 1.64, 0.06)]), 0.005, 6)
	k.blob("cloth", Color(0.75, 0.68, 0.55), Vector3(-1.3, 1.32, 0.05), Vector3(0.16, 0.28, 0.025), Basis.IDENTITY, 0.5, 12, 8)
	k.blob("cloth", Color(0.7, 0.4, 0.3), Vector3(-1.3, 1.14, 0.06), Vector3(0.162, 0.02, 0.022), Basis.IDENTITY, 0.5, 12, 6)
	k.fine = true
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	for i in 10:
		k.box("paint_matte", tile.darkened(0.5), Vector3(rng.randf_range(-1.7, 1.7), rng.randf_range(0.2, 1.9), 0.0035),
			Vector3(rng.randf_range(0.01, 0.04), rng.randf_range(0.01, 0.03), 0.001))
	k.fine = false


## The olive field jacket on its hook (origin where the old jacket's middle was; the hook's tip is at y 0.45,
## the wall's face 0.1 behind): a body with a yoke, sleeves with rib cuffs, a stand collar with a hanging loop,
## chest pockets with buttoned flaps, a zip with its puller, a drawcord at the hem.
static func jacket(k: PartKit) -> void:
	var c := OLIVE
	k.blob("fabric", c, Vector3(0, -0.06, 0), Vector3(0.235, 0.35, 0.05), Basis.IDENTITY, 0.45, 16, 10)
	k.blob("fabric", c.darkened(0.08), Vector3(0, 0.2, 0.004), Vector3(0.22, 0.08, 0.05), Basis.IDENTITY, 0.5, 16, 8)
	for sx: float in [-1.0, 1.0]:
		var sh := Vector3(sx * 0.2, 0.22, 0.0)
		var el := Vector3(sx * 0.27, -0.08, 0.02)
		var cu := Vector3(sx * 0.26, -0.38, 0.03)
		k.cyl("fabric", c, sh, el, 0.058, 0.05, 12)
		k.blob("fabric", c, sh + Vector3(-sx * 0.015, -0.005, 0), Vector3(0.07, 0.05, 0.055), Basis(Vector3.BACK, sx * 0.5), 0.8, 12, 8)
		k.cyl("fabric", c, el, cu, 0.05, 0.045, 12)
		k.blob("fabric", c, el, Vector3(0.05, 0.05, 0.048), Basis.IDENTITY, 1.0, 10, 8)
		k.cyl("fabric", c.darkened(0.25), cu, cu + Vector3(0, -0.045, 0.002), 0.043, 0.04, 12)
		for i in 5:
			var y := -0.39 - i * 0.008
			k.torus("fabric", c.darkened(0.32), Vector3(cu.x, y, cu.z + 0.0005), Vector3.UP, 0.0435, 0.0018, 12)
		# chest pocket with a flap and a button
		var px := sx * 0.11
		k.box("fabric", c.lightened(0.04), Vector3(px, 0.06, 0.052), Vector3(0.12, 0.14, 0.008))
		k.box("fabric", c.darkened(0.05), Vector3(px, 0.13, 0.058), Vector3(0.13, 0.045, 0.01))
		k.cyl("plastic_gloss", Color(0.15, 0.14, 0.1), Vector3(px, 0.118, 0.062), Vector3(px, 0.118, 0.067), 0.007, -1.0, 8)
		# lower pocket
		k.box("fabric", c.darkened(0.06), Vector3(sx * 0.13, -0.27, 0.054), Vector3(0.13, 0.025, 0.008))
	# stand collar and the loop over the hook
	var collar := PackedVector3Array()
	for i in 9:
		var a := PI * (0.1 + 0.8 * float(i) / 8.0)
		collar.append(Vector3(-cos(a) * 0.1, 0.275, -sin(a) * 0.035 + 0.02))
	k.tube("fabric", c.darkened(0.12), collar, 0.022, 8)
	k.tube("fabric", c.darkened(0.2), PackedVector3Array([Vector3(-0.012, 0.31, -0.02), Vector3(-0.008, 0.43, -0.045),
		Vector3(0.008, 0.43, -0.045), Vector3(0.012, 0.31, -0.02)]), 0.004, 5)
	# zip and puller, hem drawcord with toggles
	k.box("metal", Color(0.35, 0.34, 0.3), Vector3(0, -0.06, 0.054), Vector3(0.012, 0.66, 0.004))
	k.box("metal_bright", Color(0.6, 0.58, 0.5), Vector3(0, 0.18, 0.058), Vector3(0.012, 0.03, 0.005))
	k.box("metal_bright", Color(0.6, 0.58, 0.5), Vector3(0, 0.15, 0.06), Vector3(0.008, 0.035, 0.003))
	k.blob("fabric", c.darkened(0.15), Vector3(0, -0.39, 0.0), Vector3(0.237, 0.022, 0.054), Basis.IDENTITY, 0.5, 16, 6)
	for sx: float in [-1.0, 1.0]:
		k.tube("cloth", Color(0.15, 0.15, 0.13), PackedVector3Array([Vector3(sx * 0.2, -0.4, 0.062), Vector3(sx * 0.205, -0.44, 0.064)]), 0.0025, 5)
		k.blob("polymer", Color(0.1, 0.1, 0.1), Vector3(sx * 0.205, -0.45, 0.064), Vector3(0.006, 0.01, 0.006), Basis.IDENTITY, 1.0, 8, 6)
	k.fine = true      # stitch lines down the front and round the yoke
	for sx: float in [-1.0, 1.0]:
		k.box("fabric", c.darkened(0.3), Vector3(sx * 0.018, -0.06, 0.0545), Vector3(0.002, 0.66, 0.002))
	k.box("fabric", c.darkened(0.3), Vector3(0, 0.125, 0.051), Vector3(0.42, 0.002, 0.002))
	k.fine = false


## A brass coat hook (origin at its plate on the wall's face, +z out): a round plate with two screws and an arm that
## curls up at the tip.
static func coat_hook(k: PartKit) -> void:
	k.cyl("metal_bright", Color(0.62, 0.5, 0.25), Vector3.ZERO, Vector3(0, 0, 0.006), 0.025, -1.0, 14)
	for sy: float in [-1.0, 1.0]:
		k.bolt(Vector3(0, sy * 0.014, 0.006), Vector3.BACK, 0.004)
	k.tube("metal_bright", Color(0.62, 0.5, 0.25), PackedVector3Array([Vector3(0, 0, 0.006), Vector3(0, -0.01, 0.05),
		Vector3(0, 0.0, 0.08), Vector3(0, 0.025, 0.085)]), 0.006, 8)
	k.blob("metal_bright", Color(0.62, 0.5, 0.25), Vector3(0, 0.028, 0.085), Vector3(0.008, 0.008, 0.008), Basis.IDENTITY, 1.0, 8, 6)


## The lane door's leaf (origin on its hinge edge at the floor, the leaf runs to −x, 1.0 × 2.2, its face at
## z 0.025): a four-panel timber door in cracked brown paint, a brass knob and lock, three hinges and a letter flap.
static func lane_door(k: PartKit) -> void:
	var paint := Color("4a3020")
	var f := 0.025
	for p: Vector4 in [Vector4(-0.9, 1.25, -0.55, 2.05), Vector4(-0.45, 1.25, -0.1, 2.05), Vector4(-0.9, 0.15, -0.55, 0.95),
			Vector4(-0.45, 0.15, -0.1, 0.95)]:
		var cx := (p.x + p.z) * 0.5
		var cy := (p.y + p.w) * 0.5
		k.box("wood", paint.darkened(0.12), Vector3(cx, cy, f - 0.008), Vector3(p.z - p.x, p.w - p.y, 0.004))
		k.box("wood", paint.lightened(0.05), Vector3(cx, p.w, f + 0.004), Vector3(p.z - p.x + 0.03, 0.015, 0.01))
		k.box("wood", paint.darkened(0.25), Vector3(cx, p.y, f + 0.004), Vector3(p.z - p.x + 0.03, 0.015, 0.01))
		k.box("wood", paint.lightened(0.03), Vector3(p.x, cy, f + 0.004), Vector3(0.015, p.w - p.y, 0.01))
		k.box("wood", paint.darkened(0.15), Vector3(p.z, cy, f + 0.004), Vector3(0.015, p.w - p.y, 0.01))
	var brass := Color(0.66, 0.52, 0.25)
	k.cyl("metal_bright", brass, Vector3(-0.9, 1.0, f), Vector3(-0.9, 1.0, f + 0.006), 0.03, -1.0, 14)
	k.cyl("metal_bright", brass, Vector3(-0.9, 1.0, f + 0.006), Vector3(-0.9, 1.0, f + 0.05), 0.008, -1.0, 8)
	k.blob("metal_bright", brass, Vector3(-0.9, 1.0, f + 0.065), Vector3(0.028, 0.028, 0.02), Basis.IDENTITY, 1.0, 12, 8)
	k.box("metal_bright", brass, Vector3(-0.9, 1.1, f + 0.003), Vector3(0.03, 0.06, 0.006))
	k.box("metal_dark", Color(0.05, 0.05, 0.05), Vector3(-0.9, 1.1, f + 0.0065), Vector3(0.006, 0.02, 0.001))
	k.box("metal_bright", brass, Vector3(-0.5, 1.1, f + 0.004), Vector3(0.26, 0.06, 0.008))
	k.box("metal_dark", Color(0.05, 0.05, 0.05), Vector3(-0.5, 1.1, f + 0.0085), Vector3(0.22, 0.015, 0.001))
	for y: float in [0.2, 1.1, 2.0]:
		k.cyl("metal_dark", Color(0.2, 0.18, 0.15), Vector3(0.004, y - 0.05, f + 0.006), Vector3(0.004, y + 0.05, f + 0.006), 0.009, -1.0, 8)
	k.fine = true      # paint cracked along the rails and lifted at the bottom
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	for i in 26:
		k.box("wood", Color(0.55, 0.45, 0.32), Vector3(rng.randf_range(-0.95, -0.05), rng.randf_range(0.02, 0.4) if i < 12 else rng.randf_range(0.4, 2.15),
			f + 0.0012), Vector3(rng.randf_range(0.004, 0.03), rng.randf_range(0.002, 0.012), 0.001))
	k.fine = false


## The lane door's frame (origin on the floor at the opening's middle, 1.1 wide × 2.2, the wall's face at z 0.0): a
## moulded architrave, a worn threshold and a light switch beside it.
static func lane_frame(k: PartKit) -> void:
	var trim := Color(0.8, 0.78, 0.7)
	for sx: float in [-1.0, 1.0]:
		k.box("paint", trim, Vector3(sx * 0.6, 1.12, 0.012), Vector3(0.09, 2.24, 0.024))
		k.box("paint", trim.darkened(0.1), Vector3(sx * 0.565, 1.12, 0.026), Vector3(0.012, 2.24, 0.006))
	k.box("paint", trim, Vector3(0, 2.25, 0.012), Vector3(1.29, 0.09, 0.024))
	k.box("wood", Color(0.3, 0.2, 0.12), Vector3(0, 0.012, -0.03), Vector3(1.1, 0.024, 0.18))
	k.box("plastic_gloss", Color(0.88, 0.86, 0.8), Vector3(-0.82, 1.3, 0.006), Vector3(0.08, 0.08, 0.012))
	k.box("plastic_gloss", Color(0.8, 0.78, 0.72), Vector3(-0.82, 1.3, 0.014), Vector3(0.02, 0.035, 0.008))


## The lane wall's dressing around the spray spot (origin on the road at the wall's face, +z into the lane, the wall
## 12 m wide): a raised footpath with a kerb, a cast-iron drainpipe with its brackets and shoe, a shop's rolled
## shutter, sagging cables on clips, and torn posters and old tags kept clear of the name in the middle.
static func lane_wall(k: PartKit) -> void:
	# footpath and kerb
	k.box("raw", Color(0.3, 0.29, 0.27), Vector3(0, 0.06, 0.6), Vector3(12, 0.12, 1.2))
	k.box("raw", Color(0.4, 0.39, 0.36), Vector3(0, 0.07, 1.25), Vector3(12, 0.14, 0.12))
	for i in 20:
		k.box("raw", Color(0.18, 0.18, 0.17), Vector3(-5.7 + i * 0.6, 0.121, 0.6), Vector3(0.008, 0.002, 1.2))
	k.box("raw", Color(0.18, 0.18, 0.17), Vector3(0, 0.121, 0.6), Vector3(12, 0.002, 0.008))
	# drainpipe
	var px := 2.9
	k.cyl("cast", Color(0.14, 0.15, 0.15), Vector3(px, 0.3, 0.09), Vector3(px, 5.0, 0.09), 0.05, -1.0, 12)
	k.tube("cast", Color(0.14, 0.15, 0.15), PackedVector3Array([Vector3(px, 0.32, 0.09), Vector3(px, 0.2, 0.12),
		Vector3(px, 0.16, 0.26)]), 0.05, 12)
	for y: float in [1.0, 2.2, 3.4, 4.6]:
		k.torus("cast", Color(0.12, 0.12, 0.12), Vector3(px, y, 0.09), Vector3.UP, 0.055, 0.01, 14)
		k.box("cast", Color(0.12, 0.12, 0.12), Vector3(px, y, 0.025), Vector3(0.03, 0.03, 0.05))
	for y: float in [1.6, 2.8, 4.0]:
		k.cyl("cast", Color(0.16, 0.16, 0.16), Vector3(px, y, 0.09), Vector3(px, y + 0.05, 0.09), 0.058, -1.0, 12)
	# a shop shutter, rolled down
	var sx := 4.4
	k.box("metal", Color(0.42, 0.44, 0.45), Vector3(sx, 1.3, 0.04), Vector3(2.0, 2.6, 0.02))
	for i in 34:
		k.box("metal", Color(0.36, 0.38, 0.39), Vector3(sx, 0.05 + i * 0.076, 0.052), Vector3(2.0, 0.012, 0.006))
	k.box("paint", Color(0.3, 0.31, 0.32), Vector3(sx, 2.75, 0.17), Vector3(2.2, 0.32, 0.32))
	for s: float in [-1.0, 1.0]:
		k.box("metal", Color(0.3, 0.31, 0.32), Vector3(sx + s * 1.03, 1.3, 0.06), Vector3(0.06, 2.6, 0.08))
	k.box("metal_dark", Color(0.2, 0.2, 0.2), Vector3(sx, 0.06, 0.07), Vector3(2.0, 0.05, 0.04))
	k.box("metal", Color(0.55, 0.55, 0.55), Vector3(sx - 0.3, 0.12, 0.08), Vector3(0.12, 0.05, 0.03))
	k.cyl("metal_bright", Color(0.7, 0.62, 0.35), Vector3(sx - 0.3, 0.12, 0.095), Vector3(sx - 0.3, 0.06, 0.1), 0.012, -1.0, 8)
	# cables on clips, sagging between them
	for c in 3:
		var pts := PackedVector3Array()
		for i in 25:
			var x := -6.0 + i * 0.5
			pts.append(Vector3(x, 4.35 - c * 0.07 - 0.05 * sin(PI * fmod(i, 4.0) / 4.0), 0.04 + c * 0.02))
		k.tube("polymer", Color(0.06, 0.06, 0.06), pts, 0.011, 6)
	for i in 7:
		k.box("metal", Color(0.4, 0.4, 0.4), Vector3(-6.0 + i * 2.0, 4.3, 0.04), Vector3(0.04, 0.2, 0.05))
	# torn posters and old tags, left of the name
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	var colours := [Color(0.8, 0.75, 0.6), Color(0.75, 0.3, 0.2), Color(0.3, 0.45, 0.6), Color(0.85, 0.8, 0.3)]
	for i in 6:
		var c := Vector3(-3.6 + rng.randf_range(-0.5, 0.5), 1.6 + rng.randf_range(-0.3, 0.4), 0.004 + i * 0.002)
		k.box("paint_matte", colours[i % 4].darkened(rng.randf_range(0.1, 0.4)), c,
			Vector3(rng.randf_range(0.35, 0.6), rng.randf_range(0.45, 0.8), 0.002), Basis(Vector3.BACK, rng.randf_range(-0.08, 0.08)))
		k.box("paint_matte", Color(0.1, 0.1, 0.1), c + Vector3(0, 0.15, 0.0012), Vector3(0.3, 0.05, 0.001))
	k.fine = true
	for i in 9:
		var c := Vector3(rng.randf_range(-5.5, -2.4), rng.randf_range(0.5, 1.2), 0.003)
		k.box("paint_matte", colours[i % 4].darkened(0.3), c, Vector3(rng.randf_range(0.1, 0.4), 0.03, 0.001),
			Basis(Vector3.BACK, rng.randf_range(-0.5, 0.5)))
	k.fine = false
