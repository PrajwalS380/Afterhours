class_name DateParts
extends RefCounted
## The date spots' own things (D-1600), part by part: what a Kalapur terrace collects over the years (a washing line, a
## dish, a solar heater, a cot), what someone laid out for tonight (a rug, a low brass table with chai and diyas,
## cushions), and what lies on a fishing beach (a painted boat, nets, a paper-lantern row, a shut snack shack).
## Origin on the floor. Fictional names only.

const STEEL := Color(0.4, 0.41, 0.42)
const DARK := Color(0.05, 0.05, 0.055)
const WOOD := Color(0.22, 0.135, 0.07)
const BRASS := Color(0.55, 0.38, 0.13)
const CLOTHS := [Color(0.5, 0.47, 0.4), Color(0.06, 0.2, 0.32), Color(0.45, 0.28, 0.05), Color(0.09, 0.26, 0.2), Color(0.3, 0.12, 0.28), Color(0.36, 0.4, 0.46)]


static func _flame(k: PartKit) -> void:
	k.custom_mats["diya_flame"] = NightKit.glow_mat(Color(1.0, 0.62, 0.22), 4.0)


## A woven rug, `s` metres, with a border, a row of diamonds and a fringe.
static func rug(k: PartKit, s: Vector2, col: Color) -> void:
	var gold := Color(0.4, 0.29, 0.13)
	k.box("fabric", col, Vector3(0, 0.007, 0), Vector3(s.x, 0.012, s.y))
	for b: Array in [[0.16, gold], [0.24, col * 0.7], [0.5, col * 1.25]]:
		k.box("fabric", b[1], Vector3(0, 0.0085 + float(b[0]) * 0.006, 0), Vector3(s.x - b[0], 0.012, s.y - b[0]))
	for i in int(s.x / 0.3) - 1:
		for z: float in [-0.5, 0.0, 0.5]:
			k.box("fabric", gold if (i + int(z * 2.0)) % 2 == 0 else Color(0.04, 0.16, 0.2), Vector3(-s.x * 0.5 + 0.45 + i * 0.3, 0.0125, z * (s.y - 0.9)), Vector3(0.13, 0.012, 0.13), Basis(Vector3.UP, PI * 0.25))
	for e: float in [-1.0, 1.0]:
		for i in int(s.y / 0.05):
			k.box("fabric", Color(0.46, 0.4, 0.3), Vector3(e * (s.x * 0.5 + 0.035), 0.005, -s.y * 0.5 + 0.025 + i * 0.05), Vector3(0.07, 0.005, 0.016))


## A square floor cushion, plump, with piping and a button.
static func cushion(k: PartKit, at: Vector3, yaw: float, col: Color) -> void:
	k.blob("fabric", col, at + Vector3(0, 0.085, 0), Vector3(0.29, 0.085, 0.29), Basis(Vector3.UP, yaw), 0.45, 26, 12)
	k.blob("fabric", Color(0.42, 0.3, 0.12), at + Vector3(0, 0.166, 0), Vector3(0.022, 0.01, 0.022), Basis(), 1.0, 10, 5)


## A small clay lamp, lit.
static func diya(k: PartKit, at: Vector3) -> void:
	_flame(k)
	k.lathe("raw", Color(0.3, 0.13, 0.06), at, Vector3.UP, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.024, 0.0), Vector2(0.042, 0.018), Vector2(0.036, 0.02), Vector2(0.0, 0.012)]), 14)
	k.blob("diya_flame", Color.WHITE, at + Vector3(0.028, 0.038, 0), Vector3(0.007, 0.018, 0.007), Basis(), 1.0, 8, 7)


## A low carved table with a brass tray: a kettle, two glasses of chai, a dish of biscuits and three diyas.
static func low_table(k: PartKit) -> void:
	k.box("wood", WOOD, Vector3(0, 0.3, 0), Vector3(0.86, 0.04, 0.52))
	k.box("wood", WOOD * 0.7, Vector3(0, 0.255, 0), Vector3(0.78, 0.06, 0.44))
	for x: float in [-0.37, 0.37]:
		for z: float in [-0.2, 0.2]:
			k.lathe("wood", WOOD * 0.85, Vector3(x, 0, z), Vector3.UP, PackedVector2Array([Vector2(0.018, 0), Vector2(0.03, 0.05), Vector2(0.018, 0.1), Vector2(0.034, 0.16), Vector2(0.026, 0.27)]), 12)
	k.lathe("chrome", BRASS, Vector3(-0.05, 0.32, 0), Vector3.UP, PackedVector2Array([Vector2(0.0, 0.004), Vector2(0.2, 0.004), Vector2(0.215, 0.022), Vector2(0.222, 0.02), Vector2(0.205, 0.0), Vector2(0.0, 0.0)]), 34)
	k.lathe("chrome", STEEL * 1.2, Vector3(-0.12, 0.325, 0.04), Vector3.UP, PackedVector2Array([Vector2(0.05, 0.0), Vector2(0.066, 0.02), Vector2(0.06, 0.07), Vector2(0.03, 0.1), Vector2(0.034, 0.108), Vector2(0.008, 0.122), Vector2(0.01, 0.135), Vector2(0.0, 0.138)]), 22)
	k.tube("chrome", STEEL * 1.2, PackedVector3Array([Vector3(-0.17, 0.35, 0.04), Vector3(-0.21, 0.37, 0.04), Vector3(-0.23, 0.42, 0.04)]), 0.009, 7)
	k.torus("plastic_gloss", DARK, Vector3(-0.12, 0.45, 0.04), Vector3.BACK, 0.05, 0.005, 16, 5)
	for i in 2:
		var at := Vector3(0.05, 0.325, -0.06 + i * 0.12)
		k.cyl("plastic_gloss", Color(0.24, 0.1, 0.035), at + Vector3(0, 0.004, 0), at + Vector3(0, 0.055, 0), 0.019, 0.025, 14)
		k.cyl("glass", Color(0.7, 0.72, 0.7, 0.25), at, at + Vector3(0, 0.075, 0), 0.022, 0.03, 14)
	k.lathe("paint", Color(0.5, 0.5, 0.47), Vector3(0.28, 0.32, -0.12), Vector3.UP, PackedVector2Array([Vector2(0.0, 0.006), Vector2(0.05, 0.006), Vector2(0.075, 0.02), Vector2(0.07, 0.012), Vector2(0.04, 0.0)]), 20)
	for i in 5:
		k.cyl("paint_matte", Color(0.42, 0.24, 0.09), Vector3(0.26 + 0.018 * (i % 3), 0.33 + i * 0.006, -0.13 + 0.02 * (i % 2)), Vector3(0.26 + 0.018 * (i % 3), 0.336 + i * 0.006, -0.13 + 0.02 * (i % 2)), 0.026, -1.0, 14)
	for p: Vector3 in [Vector3(0.24, 0.32, 0.12), Vector3(0.34, 0.32, 0.03), Vector3(-0.36, 0.32, -0.17)]:
		diya(k, p)


## A brass lantern, 0.3 tall: frosted panes between bars, a candle inside, a domed top with a ring.
static func lantern(k: PartKit) -> void:
	_flame(k)
	k.custom_mats["lantern_pane"] = NightKit.glow_mat(Color(1.0, 0.72, 0.42), 1.1)
	k.box("chrome", BRASS, Vector3(0, 0.012, 0), Vector3(0.16, 0.024, 0.16))
	k.box("lantern_pane", Color.WHITE, Vector3(0, 0.11, 0), Vector3(0.112, 0.165, 0.112))
	for x: float in [-0.06, 0.06]:
		for z: float in [-0.06, 0.06]:
			k.box("chrome", BRASS, Vector3(x, 0.11, z), Vector3(0.013, 0.19, 0.013))
	for i in 4:
		k.push(Transform3D(Basis(Vector3.UP, i * PI * 0.5), Vector3.ZERO))
		k.box("chrome", BRASS, Vector3(0, 0.11, 0.06), Vector3(0.006, 0.17, 0.006))
		k.box("chrome", BRASS, Vector3(0, 0.14, 0.06), Vector3(0.11, 0.006, 0.006))
		k.pop()
	k.lathe("chrome", BRASS, Vector3(0, 0.2, 0), Vector3.UP, PackedVector2Array([Vector2(0.1, 0.0), Vector2(0.1, 0.012), Vector2(0.07, 0.04), Vector2(0.035, 0.06), Vector2(0.03, 0.075), Vector2(0.0, 0.08)]), 20)
	k.torus("chrome", BRASS, Vector3(0, 0.31, 0), Vector3.BACK, 0.03, 0.004, 16, 5)


## A light pole for the bulb strands, `h` tall, in a paint tin of concrete.
static func pole(k: PartKit, h: float) -> void:
	k.lathe("paint", Color(0.1, 0.22, 0.26), Vector3.ZERO, Vector3.UP, PackedVector2Array([Vector2(0.15, 0.0), Vector2(0.15, 0.3), Vector2(0.158, 0.305), Vector2(0.15, 0.31), Vector2(0.14, 0.28), Vector2(0.0, 0.28)]), 22)
	k.cyl("wood", WOOD * 1.3, Vector3(0, 0.05, 0), Vector3(0.01, h, 0), 0.032, 0.026, 10)
	for i in 4:
		k.torus("rubber", DARK, Vector3(0.01, h - 0.05 - i * 0.012, 0), Vector3.UP, 0.03, 0.006, 12, 5)


## The strand's cable from `a` to `b`, sagging, with a black holder over each bulb (the bulbs themselves are drawn apart).
static func strand(k: PartKit, a: Vector3, b: Vector3, sag: float, count: int) -> void:
	var pts := PackedVector3Array()
	for i in 25:
		var t := i / 24.0
		pts.append(a.lerp(b, t) - Vector3(0, sin(t * PI) * sag - 0.075, 0))
	k.tube("rubber", DARK, pts, 0.006, 5)
	for i in count:
		var t := (i + 0.5) / count
		var p := a.lerp(b, t) - Vector3(0, sin(t * PI) * sag, 0)
		k.cyl("plastic_gloss", DARK, p + Vector3(0, 0.028, 0), p + Vector3(0, 0.075, 0), 0.017, 0.012, 8)


## A washing line `l` long between two posts: a bedsheet, shirts, a towel, trousers, all pegged; along x.
static func washing_line(k: PartKit, l: float) -> void:
	for s: float in [-1.0, 1.0]:
		k.cyl("metal_dark", STEEL * 0.5, Vector3(s * l * 0.5, 0, 0), Vector3(s * l * 0.5, 2.05, 0), 0.026, -1.0, 9)
		k.cyl("raw", Color(0.25, 0.24, 0.23), Vector3(s * l * 0.5, 0, 0), Vector3(s * l * 0.5, 0.18, 0), 0.13, 0.1, 14)
	var pts := PackedVector3Array()
	for i in 13:
		var t := i / 12.0
		pts.append(Vector3(-l * 0.5 + l * t, 2.0 - sin(t * PI) * 0.09, 0))
	k.tube("fabric", Color(0.4, 0.42, 0.4), pts, 0.005, 5)
	var x := -l * 0.5 + 0.3
	var i := 0
	while x < l * 0.5 - 0.7:
		var w: float = [1.15, 0.52, 0.52, 0.62, 0.4][i % 5]
		var h: float = [1.25, 0.66, 0.7, 0.95, 0.9][i % 5]
		var y := 1.985 - sin((x + w * 0.5 + l * 0.5) / l * PI) * 0.09
		var col: Color = CLOTHS[(i * 5 + 1) % 6]
		var folds := 7 if w > 1.0 else 4
		for f in folds:                                              # folds: strips leaning in and out
			var fx := x + w * (f + 0.5) / folds
			k.box("fabric", col * (0.86 + 0.2 * (f % 2)), Vector3(fx, y - h * 0.5, 0.012 * (1 - 2 * (f % 2))), Vector3(w / folds * 1.06, h, 0.007), Basis(Vector3.UP, 0.3 * (1 - 2 * (f % 2))))
		if i % 5 in [1, 2]:                                           # sleeves
			for s: float in [-1.0, 1.0]:
				k.box("fabric", col * 0.9, Vector3(x + w * 0.5 + s * (w * 0.5 + 0.07), y - 0.17, 0), Vector3(0.18, 0.28, 0.02), Basis(Vector3.BACK, s * 0.5))
		if i % 5 == 0:
			k.box("fabric", CLOTHS[2], Vector3(x + w * 0.5, y - h + 0.12, 0), Vector3(w, 0.05, 0.04))
		for s: float in [0.12, 0.88]:
			k.box("wood", Color(0.45, 0.33, 0.18), Vector3(x + w * s, y + 0.012, 0), Vector3(0.012, 0.06, 0.022))
		x += w + 0.16
		i += 1


## A satellite dish on a bent pipe, looking along +z and up.
static func dish(k: PartKit) -> void:
	k.cyl("metal_dark", STEEL * 0.5, Vector3(0, 0, 0), Vector3(0, 0.55, 0), 0.024, -1.0, 9)
	k.box("metal_dark", STEEL * 0.5, Vector3(0, 0.01, 0), Vector3(0.24, 0.02, 0.24))
	k.push(Transform3D(Basis(Vector3.RIGHT, -0.7), Vector3(0, 0.62, 0.03)))
	k.lathe("paint", Color(0.42, 0.43, 0.42), Vector3.ZERO, Vector3.BACK, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.14, 0.012), Vector2(0.27, 0.05), Vector2(0.34, 0.085), Vector2(0.345, 0.078), Vector2(0.27, 0.04), Vector2(0.14, 0.0), Vector2(0.0, -0.012)]), 30)
	k.cyl("metal_dark", STEEL * 0.6, Vector3(0, -0.32, 0.07), Vector3(0, -0.02, 0.42), 0.009, -1.0, 6)
	k.cyl("paint", Color(0.5, 0.5, 0.48), Vector3(0, -0.02, 0.38), Vector3(0, 0.02, 0.47), 0.028, -1.0, 12)
	k.pop()
	k.tube("rubber", DARK, PackedVector3Array([Vector3(0, 0.5, 0.02), Vector3(0.05, 0.25, -0.02), Vector3(0.03, 0.02, -0.1), Vector3(0.4, 0.012, -0.3)]), 0.005, 5)


## A roof solar water heater, 1.9 × 1.5 × 1.6: glass tubes on a slanted frame under a steel drum.
static func solar_heater(k: PartKit) -> void:
	for s: float in [-0.85, 0.85]:
		k.cyl("metal", STEEL * 0.7, Vector3(s, 0, -0.55), Vector3(s, 1.25, -0.55), 0.02, -1.0, 7)
		k.cyl("metal", STEEL * 0.7, Vector3(s, 0.1, 0.75), Vector3(s, 1.25, -0.5), 0.02, -1.0, 7)
		k.cyl("metal", STEEL * 0.7, Vector3(s, 0.03, -0.55), Vector3(s, 0.03, 0.8), 0.016, -1.0, 7)
	for i in 14:
		var x := -0.78 + i * 0.12
		k.cyl("plastic_gloss", Color(0.012, 0.016, 0.03), Vector3(x, 0.16, 0.74), Vector3(x, 1.24, -0.42), 0.028, -1.0, 10)
	k.cyl("chrome", STEEL * 1.1, Vector3(-0.95, 1.36, -0.52), Vector3(0.95, 1.36, -0.52), 0.2, -1.0, 28)
	for s: float in [-1.0, 1.0]:
		k.blob("plastic_gloss", Color(0.05, 0.16, 0.3), Vector3(s * 0.95, 1.36, -0.52), Vector3(0.05, 0.2, 0.2), Basis(), 1.0, 22, 9)
	k.tube("plastic_gloss", Color(0.5, 0.5, 0.48), PackedVector3Array([Vector3(0.9, 1.2, -0.6), Vector3(1.05, 0.9, -0.62), Vector3(1.05, 0.05, -0.62), Vector3(1.6, 0.04, -0.62)]), 0.016, 7)


## What makes the stair hut a stair hut (its box is 3.6 × 2.6 × 2.8, origin on the floor at its middle, the door on −z at
## x −0.9): a slab roof with an overhang, a plank door in a frame with its latch, a step, a caged bulb, a meter box, pipes.
static func stair_hut(k: PartKit) -> void:
	k.custom_mats["hut_bulb"] = NightKit.glow_mat(Color(1.0, 0.8, 0.52), 5.0)
	k.box("raw", Color(0.24, 0.235, 0.225), Vector3(0, 2.66, 0), Vector3(3.95, 0.12, 3.15))
	k.box("raw", Color(0.2, 0.195, 0.19), Vector3(-0.9, 2.2, -1.62), Vector3(1.5, 0.07, 0.5))
	k.box("raw", Color(0.24, 0.235, 0.225), Vector3(-0.9, 0.06, -1.62), Vector3(1.3, 0.12, 0.45))
	var green := Color(0.035, 0.14, 0.12)
	for i in 6:
		k.box("paint", green * (0.9 + 0.1 * (i % 3)), Vector3(-1.32 + i * 0.168, 1.08, -1.455), Vector3(0.16, 1.92, 0.03))
	for y: float in [0.4, 1.1, 1.8]:
		k.box("paint", green * 0.75, Vector3(-0.9, y, -1.475), Vector3(0.98, 0.1, 0.02))
	for s: float in [-1.0, 1.0]:
		k.box("wood", WOOD, Vector3(-0.9 + s * 0.56, 1.08, -1.46), Vector3(0.1, 2.05, 0.12))
	k.box("wood", WOOD, Vector3(-0.9, 2.1, -1.46), Vector3(1.22, 0.1, 0.12))
	k.box("metal", STEEL, Vector3(-0.52, 1.1, -1.5), Vector3(0.18, 0.03, 0.02))
	k.cyl("chrome", BRASS, Vector3(-0.52, 1.02, -1.51), Vector3(-0.52, 1.08, -1.51), 0.024, -1.0, 12)
	k.cyl("metal_dark", DARK, Vector3(-0.1, 2.0, -1.4), Vector3(-0.1, 2.0, -1.5), 0.05, -1.0, 12)
	k.blob("hut_bulb", Color.WHITE, Vector3(-0.1, 1.98, -1.56), Vector3(0.035, 0.05, 0.035), Basis(), 1.0, 12, 8)
	for i in 6:
		var a := TAU * i / 6.0
		k.tube("metal_dark", DARK, PackedVector3Array([Vector3(-0.1 + cos(a) * 0.03, 1.98 + sin(a) * 0.03, -1.5), Vector3(-0.1 + cos(a) * 0.065, 1.98 + sin(a) * 0.065, -1.56), Vector3(-0.1, 1.98, -1.65)]), 0.0035, 4)
	k.box("paint", Color(0.3, 0.31, 0.3), Vector3(0.7, 1.5, -1.46), Vector3(0.4, 0.55, 0.14))
	k.box("glass", Color(0.05, 0.06, 0.06, 0.9), Vector3(0.7, 1.6, -1.535), Vector3(0.2, 0.14, 0.01))
	for i in 3:
		k.cyl("plastic_gloss", Color(0.42, 0.42, 0.4), Vector3(1.2 + i * 0.12, 0.0, -1.44), Vector3(1.2 + i * 0.12, 2.6, -1.44), 0.022, -1.0, 8)
	for i in 5:
		k.torus("rubber", DARK, Vector3(0.7, 0.85, -1.44 - i * 0.012), Vector3(0.03 * i, 0.02, 1).normalized(), 0.17, 0.008, 22, 5)


## The parapet's coping, `l` long along x, with a drip edge and a crack here and there.
static func coping(k: PartKit, l: float, seed_i: int) -> void:
	var n := int(l / 1.2)
	for i in n:
		var t := 0.9 + 0.2 * fposmod(sin(i * 12.9 + seed_i) * 43.7, 1.0)
		k.box("raw", Color(0.25, 0.24, 0.225) * t, Vector3(-l * 0.5 + (i + 0.5) * l / n, 1.08, 0), Vector3(l / n - 0.008, 0.07, 0.4))


## The board on the roof across the road: a steel frame on legs, `w` wide (letters are a Label3D over it).
static func roof_sign(k: PartKit, w: float) -> void:
	k.custom_mats["sign_tube"] = NightKit.glow_mat(Color(1.0, 0.62, 0.25), 2.5)
	for i in 5:
		var x := -w * 0.5 + i * w / 4.0
		k.box("metal_dark", DARK, Vector3(x, 2.6, -0.3), Vector3(0.18, 5.2, 0.18))
		k.cyl("metal_dark", DARK, Vector3(x, 0, -3.2), Vector3(x, 4.2, -0.4), 0.07, -1.0, 6)
	for y: float in [1.7, 3.3, 5.0]:
		k.box("metal_dark", DARK, Vector3(0, y, -0.2), Vector3(w, 0.14, 0.14))
	k.box("paint", Color(0.012, 0.03, 0.045), Vector3(0, 3.35, -0.08), Vector3(w + 0.4, 3.5, 0.12))
	for s: float in [-1.0, 1.0]:
		k.box("sign_tube", Color.WHITE, Vector3(0, 3.35 + s * 1.68, 0.02), Vector3(w + 0.3, 0.09, 0.09))
		k.box("sign_tube", Color.WHITE, Vector3(s * (w * 0.5 + 0.15), 3.35, 0.02), Vector3(0.09, 3.4, 0.09))


# ---------------------------------------------------------------- the beach

## A painted wooden fishing boat drawn up on the sand, 5.6 m, bow at +x: planked hull on rollers, gunwale, thwarts, oars,
## an outboard under a cloth, a net heaped inside, an eye painted on the bow.
static func fishing_boat(k: PartKit) -> void:
	var blue := Color(0.03, 0.14, 0.24)
	var n := 18
	var rings := 8
	var pt := func(i: int, j: int, s: float) -> Vector3:              # station i along, j up the side
		var t := float(i) / n
		var u := float(j) / rings
		var beam := 0.86 * pow(sin(clampf(t * 0.86 + 0.12, 0.0, 1.0) * PI), 0.55) if t < 0.999 else 0.03
		var keel := 0.1 + 0.55 * pow(maxf(0.0, (t - 0.62) / 0.38), 2.2) + 0.12 * pow(maxf(0.0, (0.2 - t) / 0.2), 2.0)
		var top := 0.86 + 0.34 * pow(absf(t - 0.42) / 0.58, 2.0)
		return Vector3(-2.7 + t * 5.5, lerpf(keel, top, u), s * beam * pow(u, 0.42))
	for s: float in [-1.0, 1.0]:
		for i in n:
			for j in rings:
				var a: Vector3 = pt.call(i, j, s)
				var b: Vector3 = pt.call(i + 1, j, s)
				var c: Vector3 = pt.call(i, j + 1, s)
				var d: Vector3 = pt.call(i + 1, j + 1, s)
				var mid := (a + b + c + d) * 0.25
				var along := (b - a + d - c).normalized()
				var up := (c - a + d - b)
				up = (up - along * up.dot(along)).normalized()
				var col := blue if j < rings - 2 else Color(0.44, 0.4, 0.32) if j == rings - 2 else Color(0.42, 0.22, 0.03)
				k.box("wood", col * (0.86 + 0.24 * fposmod(sin(i * 3.1 + j * 7.7) * 9.1, 1.0)), mid, Vector3((b - a).length() * 1.04, maxf(0.05, (c - a).length() * 1.05), 0.028), Basis(along, up, along.cross(up)))
		var rail := PackedVector3Array()
		for i in n + 1:
			rail.append(pt.call(i, rings, s) + Vector3(0, 0.02, 0))
		k.tube("wood", WOOD, rail, 0.035, 7)
		k.cyl("paint_matte", Color(0.6, 0.6, 0.55), Vector3(2.02, 0.98, s * 0.5), Vector3(2.03, 0.98, s * 0.535), 0.075, -1.0, 18)
		k.cyl("paint_matte", DARK, Vector3(2.03, 0.98, s * 0.53), Vector3(2.035, 0.98, s * 0.545), 0.035, -1.0, 14)
	for x: float in [-1.6, -0.3, 0.9]:
		k.box("wood", WOOD * 1.2, Vector3(x, 0.72, 0), Vector3(0.24, 0.04, 1.5))
	for s: float in [-1.0, 1.0]:                                       # the oars, laid along
		k.cyl("wood", WOOD * 1.5, Vector3(-2.2, 0.82, s * 0.34), Vector3(1.0, 0.84, s * 0.3), 0.022, -1.0, 8)
		k.box("wood", WOOD * 1.5, Vector3(1.25, 0.84, s * 0.3), Vector3(0.55, 0.02, 0.15))
	for i in 26:                                                       # the net and its floats
		var a := i * 2.4
		var r := 0.42 * sqrt(i / 26.0)
		k.torus("fabric", Color(0.05, 0.17, 0.15) * (0.8 + 0.05 * (i % 6)), Vector3(0.3 + cos(a) * r, 0.62 + 0.12 * (1.0 - r / 0.42) + 0.01 * (i % 3), sin(a) * r), Vector3(sin(a) * 0.3, 1, cos(a) * 0.3).normalized(), 0.19, 0.022, 14, 5)
		if i % 4 == 0:
			k.blob("paint", Color(0.5, 0.25, 0.03), Vector3(0.3 + cos(a) * r * 1.2, 0.76, sin(a) * r * 1.2), Vector3(0.05, 0.035, 0.035), Basis(Vector3.UP, a), 1.0, 10, 6)
	k.blob("fabric", Color(0.06, 0.14, 0.17), Vector3(-2.65, 1.12, 0), Vector3(0.22, 0.3, 0.2), Basis(), 0.6, 18, 10)
	for x: float in [-1.5, 0.9]:
		k.cyl("wood", WOOD * 0.7, Vector3(x, 0.06, -0.95), Vector3(x, 0.06, 0.95), 0.085, -1.0, 12)


## Paper lanterns on short sticks in the sand, a loose row, `n` of them, lit; along x.
static func sand_lanterns(k: PartKit, n: int, gap: float) -> void:
	k.custom_mats["paper_lamp"] = NightKit.glow_mat(Color(1.0, 0.66, 0.32), 1.6)
	for i in n:
		var at := Vector3((i - (n - 1) * 0.5) * gap, 0, 0.35 * sin(i * 2.1))
		k.cyl("wood", WOOD, at, at + Vector3(0.02, 0.62, 0), 0.012, -1.0, 6)
		k.lathe("paper_lamp", Color.WHITE, at + Vector3(0.02, 0.36, 0), Vector3.UP, PackedVector2Array([Vector2(0.05, 0.0), Vector2(0.09, 0.05), Vector2(0.1, 0.11), Vector2(0.09, 0.17), Vector2(0.05, 0.22)]), 16)
		for y: float in [0.355, 0.585]:
			k.torus("wood", DARK, at + Vector3(0.02, y, 0), Vector3.UP, 0.052, 0.006, 14, 5)


## A shut snack shack at the back of the beach, 3.4 × 2.7 × 2.4: bamboo posts, palm-leaf roof, plank front with the flap
## down, a menu board, a crate of empties.
static func shack(k: PartKit) -> void:
	var bamboo := Color(0.34, 0.25, 0.11)
	for x: float in [-1.6, 1.6]:
		for z: float in [-1.1, 1.1]:
			k.cyl("wood", bamboo, Vector3(x, 0, z), Vector3(x, 2.3, z), 0.045, 0.04, 9)
	for i in 14:
		k.box("wood", bamboo * (0.65 + 0.3 * fposmod(sin(i * 5.3) * 17.0, 1.0)), Vector3(-1.5 + i * 0.23, 0.55, 1.12), Vector3(0.21, 1.1, 0.03))
		k.box("wood", Color(0.05, 0.17, 0.19) * (0.7 + 0.4 * fposmod(sin(i * 3.7) * 11.0, 1.0)), Vector3(-1.5 + i * 0.23, 1.62, 1.12), Vector3(0.21, 0.98, 0.03))
	k.box("wood", WOOD * 1.3, Vector3(0, 1.1, 1.25), Vector3(3.4, 0.05, 0.42))
	for s: float in [-1.0, 1.0]:
		k.box("wood", bamboo * 0.6, Vector3(s * 1.6, 1.1, 0), Vector3(0.03, 2.2, 2.2))
	k.box("wood", bamboo * 0.5, Vector3(0, 1.1, -1.1), Vector3(3.2, 2.2, 0.03))
	for s: float in [-1.0, 1.0]:                                       # thatch: rows of leaves down both slopes
		for r in 6:
			for i in 26:
				var x := -1.95 + i * 0.156 + 0.05 * sin(i * 3.0 + r)
				k.box("wood", Color(0.2, 0.155, 0.075) * (0.6 + 0.6 * fposmod(sin(i * 9.1 + r * 4.3) * 31.0, 1.0)), Vector3(x, 2.88 - r * 0.115, s * (0.16 + r * 0.24)), Vector3(0.13, 0.012, 0.46),
					Basis(Vector3.RIGHT, s * 0.45) * Basis(Vector3.UP, 0.12 * sin(i * 5.0 + r)))
	k.box("paint_matte", DARK, Vector3(1.0, 1.65, 1.145), Vector3(0.6, 0.75, 0.02))
	for i in 5:
		k.box("paint_matte", Color(0.5, 0.5, 0.46), Vector3(0.94, 1.9 - i * 0.12, 1.157), Vector3(0.36 - 0.05 * (i % 3), 0.022, 0.002))
	k.box("plastic_gloss", Color(0.42, 0.2, 0.02), Vector3(-2.1, 0.16, 0.9), Vector3(0.5, 0.32, 0.36))
	for i in 12:
		k.cyl("glass", Color(0.05, 0.12, 0.08, 0.9), Vector3(-2.28 + (i % 4) * 0.12, 0.2, 0.78 + (i / 4) * 0.12), Vector3(-2.28 + (i % 4) * 0.12, 0.42, 0.78 + (i / 4) * 0.12), 0.03, 0.014, 8)


## Odds and ends the tide left (seeded): shells, a coil of rope, driftwood sticks, seaweed; spread `w` × `d`.
static func tide_line(k: PartKit, w: float, d: float, seed_i: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_i
	for i in 70:
		var at := Vector3(rng.randf_range(-w, w) * 0.5, 0.0, rng.randf_range(-d, d) * 0.5)
		var yaw := rng.randf() * TAU
		match i % 7:
			0, 1, 2:
				k.blob("paint_matte", Color(0.42, 0.37, 0.31) * rng.randf_range(0.7, 1.2), at + Vector3(0, 0.006, 0), Vector3(0.022, 0.01, 0.018) * rng.randf_range(0.8, 2.0), Basis(Vector3.UP, yaw), 1.0, 8, 5)
			3, 4:
				var l := rng.randf_range(0.15, 0.6)
				k.cyl("wood", Color(0.2, 0.17, 0.13), at + Vector3(0, 0.015, 0), at + Vector3(cos(yaw) * l, 0.03, sin(yaw) * l), 0.013, 0.006, 6)
			_:
				for q in 5:
					k.blob("fabric", Color(0.025, 0.045, 0.02), at + Vector3(rng.randf_range(-0.16, 0.16), 0.008, rng.randf_range(-0.1, 0.1)), Vector3(0.09, 0.009, 0.02), Basis(Vector3.UP, rng.randf() * TAU), 1.0, 7, 4)
