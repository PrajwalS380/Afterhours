class_name CrimeSceneParts
## What a crime scene is made of on realistic screens (D-1446): the evidence itself at a size you can find, the
## numbered tents beside it and the posts the tape runs between. Each builder takes a PartKit with the origin on the
## ground under the thing.

const BRASS := Color(0.78, 0.6, 0.26)


## A spent rifle case lying on its side (drawn a little over real size, about 6 cm, so it can be found in the rain):
## the body, the shoulder and neck, the extraction groove, the rim and the dented primer; a second one rolled nearby.
static func casing(k: PartKit) -> void:
	for c: Array in [[Vector3(0, 0.0095, 0), 0.0], [Vector3(0.09, 0.0095, 0.05), 1.9]]:
		var o: Vector3 = c[0]
		var dir := Vector3(cos(c[1]), 0, sin(c[1]))
		var prof := PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.0095, 0.0), Vector2(0.0095, 0.003), Vector2(0.0075, 0.004),
			Vector2(0.0075, 0.007), Vector2(0.0092, 0.008), Vector2(0.0088, 0.044), Vector2(0.006, 0.05), Vector2(0.0052, 0.051),
			Vector2(0.0052, 0.06), Vector2(0.0045, 0.06)])
		k.lathe("metal_bright", BRASS, o - dir * 0.03, dir, prof, 14, 0.0, false)
		k.cyl("metal", Color(0.62, 0.5, 0.3), o - dir * 0.0302, o - dir * 0.0298, 0.0035, -1.0, 10)   # primer
		k.fine = true
		k.blob("metal", BRASS.darkened(0.5), o - dir * 0.0305, Vector3(0.0012, 0.0012, 0.0012), Basis.IDENTITY, 1.0, 6, 4)   # firing-pin dent
		k.fine = false


## A panel pulled off the kiosk (aluminium, 50 × 35 cm) lying on the ground, dusted for prints: grey powder over a
## patch and the lifted whorls of two fingertips and a palm edge, and the bent screw holes where it came off.
static func print_panel(k: PartKit) -> void:
	k.box("metal", Color(0.62, 0.63, 0.62), Vector3(0, 0.004, 0), Vector3(0.5, 0.008, 0.35), Basis(Vector3.FORWARD, 0.02))
	k.box("metal", Color(0.55, 0.56, 0.55), Vector3(0, 0.012, -0.168), Vector3(0.5, 0.02, 0.012))   # folded edge
	k.box("paint_matte", Color(0.3, 0.3, 0.32), Vector3(0.05, 0.0085, 0.02), Vector3(0.2, 0.001, 0.15))   # powder
	for f: Array in [[Vector3(0.01, 0.009, 0.0), 0.016], [Vector3(0.07, 0.009, -0.01), 0.014], [Vector3(0.11, 0.009, 0.05), 0.022]]:
		for r in 4:
			k.torus("paint_matte", Color(0.85, 0.85, 0.83), f[0], Vector3.UP, float(f[1]) * (0.3 + r * 0.22), 0.0007, 16, 3)
	for p: Vector3 in [Vector3(-0.23, 0.009, -0.15), Vector3(0.23, 0.009, -0.15), Vector3(-0.23, 0.009, 0.15), Vector3(0.23, 0.009, 0.15)]:
		k.cyl("metal_dark", Color(0.05, 0.05, 0.05), p, p + Vector3(0, 0.001, 0), 0.006, -1.0, 8)


## A doorbell camera ripped off the wall (drawn at twice real size so it reads), lying on its back: a rounded body
## with the lens, the IR ring and the lit button, its back plate a step away and the torn wires between.
static func doorbell(k: PartKit) -> void:
	k.custom_mats["led"] = NightKit.glow_mat(Color(1.0, 0.16, 0.24), 1.5)
	var b := Basis(Vector3.RIGHT, -PI * 0.5)
	k.blob("plastic_gloss", Color(0.12, 0.13, 0.15), Vector3(0, 0.035, 0), Vector3(0.06, 0.13, 0.035), b, 0.35)
	k.box("plastic_gloss", Color(0.02, 0.02, 0.025), Vector3(0, 0.07, -0.07), Vector3(0.09, 0.002, 0.08))   # glass face
	k.cyl("glass", Color(0.1, 0.15, 0.2, 0.6), Vector3(0, 0.07, -0.07), Vector3(0, 0.074, -0.07), 0.016, -1.0, 16)   # lens
	k.torus("metal_bright", Color(0.5, 0.5, 0.52), Vector3(0, 0.072, -0.07), Vector3.UP, 0.022, 0.002, 16, 4)
	k.torus("led", Color.WHITE, Vector3(0, 0.071, 0.07), Vector3.UP, 0.028, 0.004, 20, 4)       # the button's ring
	k.cyl("plastic_gloss", Color(0.2, 0.2, 0.22), Vector3(0, 0.07, 0.07), Vector3(0, 0.073, 0.07), 0.022, -1.0, 16)
	k.box("plastic_gloss", Color(0.75, 0.75, 0.73), Vector3(0.2, 0.005, 0.06), Vector3(0.11, 0.01, 0.24), Basis(Vector3.UP, 0.4))   # back plate
	for w: Array in [[Color(0.7, 0.1, 0.08), 0.0], [Color(0.85, 0.85, 0.8), 0.012]]:
		k.tube("rubber", w[0], PackedVector3Array([Vector3(0.05, 0.02, 0.03 + w[1]), Vector3(0.1, 0.006, 0.05 + w[1]),
			Vector3(0.16, 0.006, 0.03 + w[1])]), 0.0025, 6)


## A dropped phone face down with a cracked back and its camera bump, and a black work glove beside it.
static func dropped(k: PartKit) -> void:
	k.blob("plastic_gloss", Color(0.1, 0.1, 0.12), Vector3(0, 0.005, 0), Vector3(0.04, 0.005, 0.08), Basis(Vector3.UP, 0.5), 0.2)
	k.blob("metal", Color(0.3, 0.3, 0.32), Vector3(-0.012, 0.011, -0.05).rotated(Vector3.UP, 0.5), Vector3(0.015, 0.002, 0.015),
		Basis(Vector3.UP, 0.5), 0.3)
	k.fine = true
	for c: Vector3 in [Vector3(0.0, 0.0105, 0.02), Vector3(0.01, 0.0105, 0.03)]:
		k.box("paint_matte", Color(0.55, 0.55, 0.58), c.rotated(Vector3.UP, 0.5), Vector3(0.0008, 0.0002, 0.05), Basis(Vector3.UP, 0.5 + c.x * 40.0))
	k.fine = false
	# the glove: palm, cuff and four fingers splayed, one bent under
	var g := Vector3(0.16, 0, -0.04)
	var black := Color(0.06, 0.06, 0.065)
	k.blob("leather", black, g + Vector3(0, 0.012, 0), Vector3(0.05, 0.012, 0.055), Basis(Vector3.UP, -0.3), 0.5)
	k.blob("fabric", Color(0.12, 0.12, 0.13), g + Vector3(0.03, 0.012, 0.07), Vector3(0.05, 0.013, 0.035), Basis(Vector3.UP, -0.3), 0.6)
	for i in 4:
		var a := -0.3 + (i - 1.5) * 0.18
		var base := g + Vector3(-sin(a) * 0.05, 0.01, -cos(a) * 0.05)
		var tip := base + Vector3(-sin(a) * 0.07, -0.001 if i != 3 else 0.004, -cos(a) * 0.07) * (1.0 if i != 3 else 0.6)
		k.cyl("leather", black, base, tip, 0.009, 0.008, 8)
	k.cyl("leather", black, g + Vector3(0.04, 0.01, -0.01), g + Vector3(0.09, 0.008, -0.05), 0.01, 0.009, 8)   # thumb


## A numbered evidence tent: folded yellow card, a black band across each face (the number goes on it).
static func tent(k: PartKit) -> void:
	var yellow := Color(1.0, 0.78, 0.08)
	for side: float in [-1.0, 1.0]:
		var b := Basis(Vector3.RIGHT, side * 0.42)
		k.box("plastic_gloss", yellow, Vector3(0, 0.1, side * 0.04), Vector3(0.14, 0.22, 0.003), b)
		k.box("plastic_gloss", Color(0.03, 0.03, 0.03), Vector3(0, 0.17, side * 0.031) + b * Vector3(0, 0, side * 0.002), Vector3(0.14, 0.03, 0.002), b)
	k.box("plastic_gloss", yellow.darkened(0.1), Vector3(0, 0.2, 0), Vector3(0.14, 0.006, 0.012))   # the fold


## A barricade post the tape runs to: a weighted rubber base, a black-and-yellow banded post and the tape cassette.
static func post(k: PartKit) -> void:
	k.cyl("rubber", Color(0.05, 0.05, 0.05), Vector3(0, 0.0, 0), Vector3(0, 0.05, 0), 0.17, 0.15, 16)
	for i in 5:
		k.cyl("plastic_gloss", Color(1.0, 0.78, 0.08) if i % 2 == 0 else Color(0.04, 0.04, 0.04), Vector3(0, 0.05 + i * 0.2, 0),
			Vector3(0, 0.25 + i * 0.2, 0), 0.03, -1.0, 12)
	k.cyl("plastic_gloss", Color(0.95, 0.95, 0.93), Vector3(0, 1.05, 0), Vector3(0, 1.08, 0), 0.034, -1.0, 12)
	k.box("plastic_gloss", Color(0.1, 0.1, 0.11), Vector3(0, 0.95, 0), Vector3(0.09, 0.12, 0.09))   # the cassette
