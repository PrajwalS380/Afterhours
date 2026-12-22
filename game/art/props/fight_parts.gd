class_name FightParts
extends RefCounted
## The fight club under the fish market, part by part (realism pass, D-1401). Looks only: the venue's boxes stay as
## collision (hidden where a look replaces them), so the bouts, the warm-up spots and the bots are unchanged.
## Colours are linear (part_finish reads vertex colours as linear).

const VINYL := Color(0.012, 0.012, 0.013)
const STEEL := Color(0.09, 0.09, 0.09)
const CANVAS := Color(0.17, 0.165, 0.15)
const RED := Color(0.3, 0.02, 0.015)


## A cage post (origin at its foot, +z away from the cage centre): a steel box post under a stitched black vinyl pad
## from the canvas to the top rail, a red band near the top, a cap, the top-rail clamp.
static func cage_post(k: PartKit) -> void:
	k.box("metal_dark", STEEL, Vector3(0, 1.05, 0), Vector3(0.1, 2.1, 0.1))
	var pad := PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.11, 0.0), Vector2(0.13, 0.03), Vector2(0.13, 1.57),
		Vector2(0.11, 1.6), Vector2(0.0, 1.6)])
	k.lathe("leather", VINYL, Vector3(0, 0.2, 0), Vector3.UP, pad, 8, PI / 8.0)
	k.lathe("leather", RED, Vector3(0, 1.45, 0), Vector3.UP, PackedVector2Array([Vector2(0.133, 0.0), Vector2(0.133, 0.12)]), 8, PI / 8.0, false)
	for i in 4:   # stitch lines down the pad
		var a := PI / 8.0 + i * PI * 0.5
		k.box("leather", Color(0.04, 0.04, 0.04), Vector3(cos(a) * 0.128, 1.0, sin(a) * 0.128), Vector3(0.006, 1.5, 0.006))
	k.box("metal_dark", STEEL, Vector3(0, 2.12, 0), Vector3(0.14, 0.04, 0.14))
	k.box("metal_dark", STEEL.lightened(0.05), Vector3(0, 2.02, 0), Vector3(0.18, 0.1, 0.18))   # rail clamp


## One side of the octagon between two posts (origin at the side's middle on the ground, +z out), `w` long: the top
## rail tube, a padded vinyl cap over it, the bottom rail, a padded apron over the platform edge, the platform's
## black skirting.
static func cage_side(k: PartKit, w: float) -> void:
	k.cyl("metal_dark", STEEL, Vector3(-w * 0.5, 2.02, 0), Vector3(w * 0.5, 2.02, 0), 0.035, -1.0, 8)
	k.lathe("leather", VINYL, Vector3(-w * 0.5, 2.04, 0), Vector3.RIGHT, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.06, 0.0),
		Vector2(0.065, w * 0.5), Vector2(0.06, w), Vector2(0.0, w)]), 10)
	k.box("metal_dark", STEEL, Vector3(0, 0.12, 0), Vector3(w, 0.06, 0.05))
	k.box("leather", VINYL, Vector3(0, 0.1, 0.12), Vector3(w + 0.05, 0.16, 0.22))
	k.box("leather", RED, Vector3(0, 0.181, 0.12), Vector3(w + 0.05, 0.004, 0.2))
	k.box("paint_matte", Color(0.01, 0.01, 0.01), Vector3(0, 0.03, 0.33), Vector3(w + 0.1, 0.06, 0.02))


## The cage's canvas (origin at the centre on the floor), octagonal, `r` to the middle of a side: the stretched
## canvas over the platform, a rolled edge, a painted ring and a crescent mark in the middle (the club's own sign),
## scuffs and dark sweat patches where the fighters stand and fall.
static func canvas(k: PartKit, r: float) -> void:
	var rr := r / cos(PI / 8.0) + 0.3
	k.lathe("cloth", CANVAS, Vector3.ZERO, Vector3.UP, PackedVector2Array([Vector2(0.0, 0.06), Vector2(rr - 0.05, 0.06),
		Vector2(rr, 0.04), Vector2(rr, 0.0)]), 8, PI / 8.0)
	k.torus("cloth", Color(0.04, 0.1, 0.28), Vector3(0, 0.061, 0), Vector3.UP, 1.3, 0.05, 32, 3)
	k.torus("cloth", Color(0.25, 0.24, 0.22), Vector3(0, 0.061, 0), Vector3.UP, 1.42, 0.012, 32, 3)
	var moon := PackedVector3Array()
	for i in 13:
		var a := -1.2 + i * 0.2
		moon.append(Vector3(cos(a) * 0.45 - 0.05, 0.062, sin(a) * 0.45))
	k.tube("cloth", Color(0.03, 0.07, 0.2), moon, 0.07, 4, false)
	var rng := RandomNumberGenerator.new()
	rng.seed = 317
	for i in 26:
		var a := rng.randf() * TAU
		var d := rng.randf_range(0.6, r - 0.4)
		var col := CANVAS.darkened(rng.randf_range(0.15, 0.4)) if i % 5 else CANVAS.lerp(Color(0.05, 0.05, 0.05), 0.5)   # scuffs, an old stain
		k.box("cloth", col, Vector3(cos(a) * d, 0.0615, sin(a) * d), Vector3(rng.randf_range(0.1, 0.5), 0.001, rng.randf_range(0.05, 0.3)),
			Basis(Vector3.UP, rng.randf() * PI))


## A warm-up ring corner (origin at its foot, +x and +z pointing out of the ring): a steel post, a red padded corner
## cushion, three eye bolts with turnbuckles where the ropes meet it.
static func ring_post(k: PartKit) -> void:
	k.box("metal_dark", STEEL, Vector3(0, 0.7, 0), Vector3(0.12, 1.4, 0.12))
	k.box("metal_dark", STEEL, Vector3(0, 0.01, 0), Vector3(0.3, 0.02, 0.3))
	for i in 4:
		k.bolt(Vector3(-0.1 + 0.2 * float(i % 2), 0.02, -0.1 + 0.2 * float(i / 2)), Vector3.UP, 0.012, Color(0.2, 0.2, 0.2))
	k.box("leather", RED, Vector3(-0.08, 0.85, -0.08), Vector3(0.2, 0.95, 0.2), Basis(Vector3.UP, PI * 0.25))
	for y: float in [0.45, 0.85, 1.25]:
		for d: Vector3 in [Vector3(-1, 0, 0), Vector3(0, 0, -1)]:
			k.cyl("metal", Color(0.4, 0.4, 0.38), Vector3(0, y, 0) + d * 0.06, Vector3(0, y, 0) + d * 0.22, 0.012, -1.0, 6)
			k.torus("metal", Color(0.4, 0.4, 0.38), Vector3(0, y, 0) + d * 0.25, Vector3(0, 1, 0), 0.025, 0.006, 8, 4)


## One ring rope (origin at one end, running along +x for `l` m): sagging a little, wrapped in white tape at the
## ends and every metre.
static func ring_rope(k: PartKit, l: float) -> void:
	var pts := PackedVector3Array()
	for i in 9:
		var t := i / 8.0
		pts.append(Vector3(t * l, -0.04 * 4.0 * t * (1.0 - t), 0))
	k.tube("cloth", Color(0.22, 0.025, 0.02), pts, 0.022, 6, false)
	var x := 0.3
	while x < l - 0.2:
		var t := x / l
		k.cyl("cloth", Color(0.7, 0.7, 0.66), Vector3(x - 0.04, -0.16 * t * (1.0 - t), 0), Vector3(x + 0.04, -0.16 * t * (1.0 - t), 0), 0.025, -1.0, 6)
		x += 1.0


## A plastic fish crate (origin at its foot centre, 0.9 × 0.38 × 0.6 m): ribbed walls, hand slots in the ends, a
## lip round the top, scuffs; `col` blue, red or yellow.
static func fish_crate(k: PartKit, col: Color) -> void:
	var hx := 0.45
	var hz := 0.3
	var h := 0.38
	k.box("plastic_gloss", col.darkened(0.2), Vector3(0, 0.015, 0), Vector3(0.86, 0.03, 0.56))
	for sz: float in [-1.0, 1.0]:
		k.box("plastic_gloss", col, Vector3(0, h * 0.5, sz * (hz - 0.01)), Vector3(0.88, h, 0.02))
		for i in 7:
			k.box("plastic_gloss", col.darkened(0.12), Vector3(-0.36 + i * 0.12, h * 0.5, sz * hz), Vector3(0.025, h - 0.06, 0.012))
	for sx: float in [-1.0, 1.0]:
		k.box("plastic_gloss", col, Vector3(sx * (hx - 0.01), h * 0.5, 0), Vector3(0.02, h, 0.58))
		k.box("plastic_gloss", Color(0.0, 0.0, 0.0), Vector3(sx * hx, h - 0.08, 0), Vector3(0.006, 0.05, 0.16))   # hand slot
	k.box("plastic_gloss", col.lightened(0.05), Vector3(0, h - 0.01, 0), Vector3(0.92, 0.02, 0.62))
	k.box("plastic_gloss", Color(0.02, 0.02, 0.02), Vector3(0, h - 0.009, 0), Vector3(0.84, 0.022, 0.54))   # open top


## An insulated ice box (origin at its foot centre, 1.0 × 0.9 × 1.3 m, long along z): moulded walls with rounded
## edges, a lid with two hinges and a latch, a drain plug, handles, a melt puddle around its foot.
static func ice_box(k: PartKit) -> void:
	var body := Color(0.02, 0.07, 0.2)
	var lid := Color(0.6, 0.6, 0.58)
	k.box("plastic_gloss", body, Vector3(0, 0.4, 0), Vector3(1.0, 0.8, 1.3))
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			k.cyl("plastic_gloss", body.lightened(0.04), Vector3(sx * 0.48, 0.02, sz * 0.63), Vector3(sx * 0.48, 0.78, sz * 0.63), 0.03, -1.0, 8)
	k.box("plastic_gloss", lid, Vector3(0, 0.84, 0), Vector3(1.04, 0.08, 1.34))
	for sz: float in [-0.4, 0.4]:
		k.box("metal", Color(0.4, 0.4, 0.38), Vector3(-0.52, 0.8, sz), Vector3(0.02, 0.06, 0.12))
	k.box("plastic_gloss", Color(0.05, 0.05, 0.05), Vector3(0.53, 0.76, 0), Vector3(0.03, 0.12, 0.1))   # latch
	for sz: float in [-1.0, 1.0]:
		k.box("plastic_gloss", body.darkened(0.3), Vector3(0, 0.62, sz * 0.66), Vector3(0.3, 0.05, 0.04))     # handles
	k.cyl("plastic_gloss", Color(0.6, 0.1, 0.05), Vector3(0.3, 0.08, 0.65), Vector3(0.3, 0.08, 0.69), 0.025, -1.0, 8)   # drain
	k.box("glass", Color(0.05, 0.06, 0.07, 0.5), Vector3(0.25, 0.002, 0.7), Vector3(0.6, 0.002, 0.4))   # melt water


## The fighters' bench by the cage (origin at its foot centre, 0.5 × 0.5 × 2.4 m, long along z): planks on steel
## legs, rolls of white tape, folded towels, a water bottle, a pair of hand wraps, a spit bucket under it.
static func kit_bench(k: PartKit) -> void:
	var wood := Color(0.14, 0.08, 0.04)
	for i in 3:
		k.box("wood", wood.darkened(0.1 * float(i)), Vector3(-0.16 + i * 0.16, 0.47, 0), Vector3(0.15, 0.04, 2.4))
	for sz: float in [-1.0, 1.0]:
		for sx: float in [-1.0, 1.0]:
			k.box("metal_dark", STEEL, Vector3(sx * 0.2, 0.225, sz * 1.05), Vector3(0.04, 0.45, 0.04))
		k.box("metal_dark", STEEL, Vector3(0, 0.43, sz * 1.05), Vector3(0.44, 0.04, 0.04))
	for i in 3:
		k.lathe("cloth", Color(0.75, 0.75, 0.72), Vector3(-0.1 + i * 0.09, 0.49, 0.8), Vector3.UP, PackedVector2Array([
			Vector2(0.015, 0.0), Vector2(0.038, 0.0), Vector2(0.038, 0.05), Vector2(0.015, 0.05)]), 12)
	for i in 3:   # towels, folded and stacked
		k.box("cloth", [Color(0.6, 0.6, 0.58), Color(0.1, 0.2, 0.45), Color(0.6, 0.6, 0.58)][i], Vector3(-0.05, 0.505 + i * 0.05, 0.45),
			Vector3(0.35, 0.045, 0.5), Basis(Vector3.UP, 0.05 * i))
	k.lathe("plastic_gloss", Color(0.1, 0.2, 0.35), Vector3(0.12, 0.49, -0.2), Vector3.UP, PackedVector2Array([Vector2(0.0, 0.0),
		Vector2(0.035, 0.0), Vector2(0.036, 0.18), Vector2(0.02, 0.22), Vector2(0.015, 0.25), Vector2(0.0, 0.25)]), 12)
	k.tube("cloth", RED, PackedVector3Array([Vector3(-0.15, 0.5, -0.5), Vector3(-0.05, 0.5, -0.65), Vector3(0.05, 0.495, -0.55),
		Vector3(0.1, 0.495, -0.75)]), 0.02, 5, false)
	k.lathe("polymer", Color(0.08, 0.08, 0.08), Vector3(0, 0, -0.4), Vector3.UP, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.13, 0.0),
		Vector2(0.15, 0.3), Vector2(0.14, 0.3), Vector2(0.12, 0.02), Vector2(0.0, 0.02)]), 14)


## A flat hand cart (origin at its foot centre, 1.6 × 0.9 m deck): a chequer-plate deck on a steel frame, four
## castors, a push handle at one end, a strap left on it.
static func hand_cart(k: PartKit) -> void:
	k.box("metal", Color(0.2, 0.2, 0.19), Vector3(0, 0.22, 0), Vector3(1.6, 0.03, 0.9))
	for i in 12:
		for j in 6:
			k.box("metal", Color(0.26, 0.26, 0.25), Vector3(-0.72 + i * 0.13, 0.237, -0.36 + j * 0.145), Vector3(0.05, 0.004, 0.015),
				Basis(Vector3.UP, 0.8 if (i + j) % 2 == 0 else -0.8))
	k.box("metal_dark", STEEL, Vector3(0, 0.19, 0), Vector3(1.6, 0.05, 0.05))
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var w := Vector3(sx * 0.68, 0.08, sz * 0.36)
			k.box("metal_dark", STEEL, w + Vector3(0, 0.07, 0), Vector3(0.06, 0.06, 0.06))
			k.cyl("rubber", Color(0.02, 0.02, 0.02), w + Vector3(0, 0, -0.03), w + Vector3(0, 0, 0.03), 0.08, -1.0, 12)
	for sz: float in [-1.0, 1.0]:
		k.tube("metal", Color(0.12, 0.25, 0.4), PackedVector3Array([Vector3(-0.78, 0.23, sz * 0.4), Vector3(-0.82, 0.9, sz * 0.4)]), 0.016, 8)
	k.cyl("metal", Color(0.12, 0.25, 0.4), Vector3(-0.82, 0.9, -0.4), Vector3(-0.82, 0.9, 0.4), 0.016, -1.0, 8)
	k.tube("cloth", Color(0.5, 0.35, 0.02), PackedVector3Array([Vector3(0.3, 0.245, -0.45), Vector3(0.25, 0.25, 0.0), Vector3(0.4, 0.245, 0.3)]), 0.02, 4, false)


## A basement column (origin at its foot, 0.6 m square, `h` tall): board-marked concrete with chamfered edges, a
## band of black and yellow tape at shoulder height, a dark damp line at the foot, a conduit run up one face to a box.
static func column(k: PartKit, h: float) -> void:
	var conc := Color(0.11, 0.11, 0.105)
	k.box("paint_matte", conc, Vector3(0, h * 0.5, 0), Vector3(0.56, h, 0.56))
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			k.box("paint_matte", conc.lightened(0.05), Vector3(sx * 0.27, h * 0.5, sz * 0.27), Vector3(0.04, h, 0.04), Basis(Vector3.UP, PI * 0.25))
	for i in 3:   # shuttering board lines
		k.box("paint_matte", conc.darkened(0.15), Vector3(0, 0.9 + i * 1.0, 0), Vector3(0.565, 0.01, 0.565))
	for f in 4:
		var n := Vector3(sin(f * PI * 0.5), 0, cos(f * PI * 0.5))
		for i in 6:
			var along := n.cross(Vector3.UP)
			k.box("paint", Color(0.5, 0.32, 0.0) if i % 2 == 0 else Color(0.01, 0.01, 0.01), n * 0.283 + along * (-0.235 + i * 0.094) + Vector3(0, 1.45, 0),
				Vector3(0.094, 0.1, 0.004), Basis(along, Vector3.UP, n))
	k.box("paint_matte", conc.darkened(0.45), Vector3(0, 0.12, 0), Vector3(0.57, 0.24, 0.57))
	k.cyl("metal", Color(0.3, 0.3, 0.28), Vector3(0.1, 0.0, 0.305), Vector3(0.1, h, 0.305), 0.012, -1.0, 6, false)
	k.box("metal", Color(0.3, 0.3, 0.28), Vector3(0.1, 1.3, 0.32), Vector3(0.1, 0.14, 0.05))


## Overhead services (origin at the ceiling, running along +x for `l` m): a pipe on drop-rod hangers with couplings
## and a gate valve; `r` its radius, `drop` how far below the slab.
static func pipe_run(k: PartKit, l: float, r: float, drop: float, col: Color) -> void:
	k.cyl("metal", col, Vector3(0, -drop, 0), Vector3(l, -drop, 0), r, -1.0, 10, false)
	var x := 0.6
	while x < l:
		k.cyl("metal_dark", STEEL, Vector3(x, 0, 0), Vector3(x, -drop + r, 0), 0.006, -1.0, 4, false)
		k.torus("metal_dark", STEEL, Vector3(x, -drop, 0), Vector3(1, 0, 0), r + 0.01, 0.006, 10, 4)
		x += 1.5
	x = 2.0
	while x < l:
		k.cyl("metal", col.darkened(0.2), Vector3(x - 0.05, -drop, 0), Vector3(x + 0.05, -drop, 0), r + 0.012, -1.0, 10)
		x += 3.0
	var v := Vector3(l * 0.4, -drop, 0)
	k.box("cast", col.darkened(0.3), v, Vector3(0.14, r * 2.6, r * 2.6))
	k.cyl("metal", Color(0.5, 0.05, 0.02), v + Vector3(0, r * 1.3, 0), v + Vector3(0, r * 1.3 + 0.12, 0), 0.01, -1.0, 6)
	k.torus("metal", Color(0.5, 0.05, 0.02), v + Vector3(0, r * 1.3 + 0.12, 0), Vector3.UP, 0.07, 0.008, 12, 4)


## A cable tray under the slab (origin at the ceiling, running along +x for `l` m, 0.4 m wide): a ladder tray on drop
## rods with a bundle of cables lying in it, a few sagging out between rungs.
static func cable_tray(k: PartKit, l: float) -> void:
	for sz: float in [-1.0, 1.0]:
		k.box("metal", Color(0.3, 0.3, 0.28), Vector3(l * 0.5, -0.12, sz * 0.2), Vector3(l, 0.06, 0.01))
	var x := 0.15
	while x < l:
		k.box("metal", Color(0.3, 0.3, 0.28), Vector3(x, -0.145, 0), Vector3(0.03, 0.01, 0.4))
		x += 0.3
	x = 0.8
	while x < l:
		for sz: float in [-1.0, 1.0]:
			k.cyl("metal_dark", STEEL, Vector3(x, 0, sz * 0.22), Vector3(x, -0.15, sz * 0.22), 0.006, -1.0, 4, false)
		x += 2.0
	for c in 5:
		var z := -0.14 + c * 0.07
		var col: Color = [Color(0.02, 0.02, 0.02), Color(0.3, 0.02, 0.01), Color(0.02, 0.02, 0.02), Color(0.4, 0.3, 0.0), Color(0.05, 0.05, 0.05)][c]
		k.cyl("rubber", col, Vector3(0, -0.125, z), Vector3(l, -0.125, z), 0.012, -1.0, 5, false)
	for s in 3:   # loops sagging out of the tray
		var sx := l * (0.2 + s * 0.3)
		k.tube("rubber", Color(0.02, 0.02, 0.02), PackedVector3Array([Vector3(sx, -0.13, 0.15), Vector3(sx + 0.3, -0.35, 0.24),
			Vector3(sx + 0.6, -0.13, 0.15)]), 0.012, 5, false)


## A hard work lamp hung from the slab (origin at the ceiling): a deep enamel reflector bowl with a wire guard over
## the bulb, its cable down from a ceiling rose, the bulb itself drawn by the venue (it glows).
static func work_lamp(k: PartKit, drop: float) -> void:
	k.lathe("paint", Color(0.05, 0.055, 0.05), Vector3(0, 0, 0), Vector3.DOWN, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.05, 0.0),
		Vector2(0.05, 0.03), Vector2(0.0, 0.03)]), 10)
	k.cyl("rubber", Color(0.02, 0.02, 0.02), Vector3(0, -0.03, 0), Vector3(0, -drop + 0.2, 0), 0.006, -1.0, 4, false)
	var b := Vector3(0, -drop + 0.2, 0)
	k.lathe("paint", Color(0.06, 0.07, 0.06), b, Vector3.DOWN, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.04, 0.0),
		Vector2(0.06, 0.04), Vector2(0.18, 0.18), Vector2(0.24, 0.3), Vector2(0.245, 0.31)]), 18, 0.0, false)
	k.lathe("paint_matte", Color(0.55, 0.53, 0.48), b + Vector3(0, -0.004, 0), Vector3.DOWN, PackedVector2Array([Vector2(0.04, 0.0),
		Vector2(0.06, 0.04), Vector2(0.18, 0.18), Vector2(0.235, 0.3)]), 18, 0.0, false)   # the white enamel inside
	for i in 6:   # wire guard
		var a := i * TAU / 6.0
		k.tube("metal", Color(0.3, 0.3, 0.28), PackedVector3Array([b + Vector3(cos(a) * 0.23, -0.3, sin(a) * 0.23),
			b + Vector3(cos(a) * 0.12, -0.38, sin(a) * 0.12), b + Vector3(0, -0.4, 0)]), 0.004, 4, false)


## A fluorescent fitting hung on two chains (origin at the ceiling, 1.2 m long along x, `drop` m down): a steel
## channel with end caps, the tube in it (drawn by the venue, it glows), dust on top.
static func tube_fitting(k: PartKit, drop: float) -> void:
	k.box("paint", Color(0.55, 0.55, 0.52), Vector3(0, -drop + 0.04, 0), Vector3(1.24, 0.05, 0.1))
	for sx: float in [-1.0, 1.0]:
		k.box("polymer", Color(0.5, 0.5, 0.48), Vector3(sx * 0.6, -drop, 0), Vector3(0.03, 0.06, 0.06))
		var y := 0.0
		while y > -drop + 0.08:
			k.torus("metal", Color(0.3, 0.3, 0.28), Vector3(sx * 0.5, y - 0.02, 0), Vector3(1, 0, 0) if int(-y / 0.04) % 2 == 0 else Vector3(0, 0, 1),
				0.012, 0.003, 6, 3)
			y -= 0.04
	k.box("paint_matte", Color(0.25, 0.24, 0.22), Vector3(0, -drop + 0.066, 0), Vector3(1.2, 0.003, 0.08))   # dust


## A bare bulb on its flex (origin at the ceiling, `drop` m down): a ceiling rose, the twisted flex, a brass lamp
## holder (the bulb is the venue's glow).
static func pendant(k: PartKit, drop: float) -> void:
	k.lathe("plastic_gloss", Color(0.6, 0.58, 0.54), Vector3.ZERO, Vector3.DOWN, PackedVector2Array([Vector2(0.0, 0.0),
		Vector2(0.05, 0.0), Vector2(0.045, 0.03), Vector2(0.0, 0.035)]), 12)
	k.cyl("rubber", Color(0.04, 0.035, 0.03), Vector3(0, -0.03, 0), Vector3(0, -drop + 0.08, 0), 0.005, -1.0, 4, false)
	k.lathe("metal", Color(0.45, 0.33, 0.12), Vector3(0, -drop + 0.08, 0), Vector3.DOWN, PackedVector2Array([Vector2(0.0, 0.0),
		Vector2(0.018, 0.0), Vector2(0.02, 0.06), Vector2(0.016, 0.065)]), 10, 0.0, false)


## The stair up to the market (D-1419; origin at the foot of the first riser, middle of its width `w`, climbing +z):
## `n` concrete steps (`rise` × `run`) with steel nosings painted with worn hazard stripes, grimy risers, a chipped
## edge or two, a pipe handrail on brackets along both walls, a cable clipped up the side.
static func stair(k: PartKit, n: int, rise: float, run: float, w: float) -> void:
	var conc := Color(0.14, 0.135, 0.125)
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for i in n:
		var top := rise * (i + 1)
		var z := run * (i + 0.5)
		k.box("paint_matte", conc.lightened(rng.randf() * 0.05), Vector3(0, top * 0.5, z), Vector3(w, top, run))
		k.box("paint_matte", Color(0.08, 0.075, 0.07), Vector3(0, top - rise * 0.5, z - run * 0.5 - 0.002), Vector3(w - 0.02, rise - 0.04, 0.004))   # riser grime
		k.box("metal", Color(0.15, 0.15, 0.15), Vector3(0, top - 0.015, z - run * 0.5 + 0.03), Vector3(w, 0.03, 0.06))   # nosing
		for s in 6:
			k.box("paint_matte", Color(0.55, 0.42, 0.02) if s % 2 == 0 else Color(0.04, 0.04, 0.04), Vector3(-w * 0.5 + (s + 0.5) * w / 6.0, top + 0.001, z - run * 0.5 + 0.03),
				Vector3(w / 6.0 - 0.01, 0.002, 0.05))
		if rng.randf() < 0.4:
			k.box("paint_matte", conc.lightened(0.15), Vector3(rng.randf_range(-w * 0.4, w * 0.4), top - 0.04, z - run * 0.5 + 0.005), Vector3(0.08, 0.05, 0.01))
	for sx: float in [-1.0, 1.0]:
		var x := sx * (w * 0.5 - 0.08)
		var a := Vector3(x, 0.9, -0.2)
		var b := Vector3(x, rise * n + 0.9, run * n)
		k.cyl("paint", Color(0.3, 0.06, 0.04), a, b, 0.022, -1.0, 8)
		for t in 3:
			var p := a.lerp(b, (t + 0.5) / 3.0)
			k.box("metal", Color(0.12, 0.12, 0.12), p + Vector3(sx * 0.05, -0.04, 0), Vector3(0.1, 0.02, 0.02))
	k.cyl("polymer", Color(0.04, 0.04, 0.04), Vector3(-w * 0.5 + 0.03, 0.2, 0), Vector3(-w * 0.5 + 0.03, rise * n + 0.2, run * n), 0.01, -1.0, 5)


## A basement wall's dressing (D-1421; origin at the wall's inner face, floor level, running along +x for `l` m and
## facing +z): blockwork joints above a painted dado with a dark line along its top, the paint scuffed and flaking
## in patches, a damp tide mark along the foot, a skirting of grime, and a grey conduit at 2.6 m with junction boxes
## and drops to switch boxes.
static func basement_wall(k: PartKit, l: float, h: float, seed_i: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_i
	var conc := Color(0.13, 0.13, 0.125)
	var dado := 1.15
	k.box("paint_matte", Color(0.07, 0.11, 0.1), Vector3(l * 0.5, dado * 0.5, 0.004), Vector3(l, dado, 0.008))
	k.box("paint_matte", Color(0.02, 0.025, 0.025), Vector3(l * 0.5, dado + 0.03, 0.006), Vector3(l, 0.06, 0.012))
	for i in int(l / 2.2):   # scuffs and flaking paint showing the block under
		var x := rng.randf_range(0.3, l - 0.3)
		var y := rng.randf_range(0.3, dado - 0.2)
		k.box("paint_matte", conc.lightened(rng.randf_range(0.0, 0.08)), Vector3(x, y, 0.009),
			Vector3(rng.randf_range(0.08, 0.3), rng.randf_range(0.05, 0.18), 0.004), Basis(Vector3.BACK, rng.randf_range(-0.3, 0.3)))
	var x := 0.0
	while x < l:   # the damp tide mark, ragged
		var seg := rng.randf_range(0.4, 1.0)
		var th := rng.randf_range(0.18, 0.38)
		k.box("paint_matte", Color(0.035, 0.05, 0.045), Vector3(minf(x + seg * 0.5, l - seg * 0.5), th * 0.5, 0.011), Vector3(seg, th, 0.004))
		x += seg
	k.box("paint_matte", Color(0.015, 0.015, 0.014), Vector3(l * 0.5, 0.05, 0.014), Vector3(l, 0.1, 0.006))   # grime skirting
	# Blockwork joints above the dado (400 × 200 mm blocks, half-bond).
	var joint := conc.darkened(0.35)
	var rows := int((h - dado - 0.06) / 0.2)
	for r in rows:
		var y := dado + 0.06 + (r + 1) * 0.2
		k.box("paint_matte", joint, Vector3(l * 0.5, y, 0.003), Vector3(l, 0.012, 0.006))
		var jx := 0.2 if r % 2 == 0 else 0.4
		while jx < l:
			k.box("paint_matte", joint, Vector3(jx, y - 0.1, 0.003), Vector3(0.012, 0.2, 0.006))
			jx += 0.4
	# The conduit with junction boxes and drops.
	var cy := 2.6
	var grey := Color(0.32, 0.32, 0.3)
	k.cyl("plastic_gloss", grey, Vector3(0, cy, 0.03), Vector3(l, cy, 0.03), 0.012, -1.0, 6, false)
	var bx := rng.randf_range(1.0, 2.5)
	while bx < l - 0.5:
		k.box("plastic_gloss", grey, Vector3(bx, cy, 0.04), Vector3(0.1, 0.1, 0.05))
		for s: float in [-1.0, 1.0]:
			k.box("metal", STEEL, Vector3(bx + s * 0.2, cy, 0.035), Vector3(0.03, 0.035, 0.012))   # saddle clips
		if rng.randf() < 0.4:
			k.cyl("plastic_gloss", grey, Vector3(bx, cy - 0.05, 0.03), Vector3(bx, 1.45, 0.03), 0.012, -1.0, 6, false)
			k.box("plastic_gloss", Color(0.6, 0.58, 0.52), Vector3(bx, 1.38, 0.025), Vector3(0.09, 0.14, 0.04))
			k.box("plastic_gloss", Color(0.08, 0.08, 0.08), Vector3(bx, 1.4, 0.047), Vector3(0.02, 0.035, 0.008))
		bx += rng.randf_range(3.0, 5.0)


## A downstand beam under the slab (D-1421; origin at its middle on the slab's underside, spanning ±x by `l`):
## board-marked concrete with chamfered edges and a rust stain where a fixing bleeds.
static func slab_beam(k: PartKit, l: float) -> void:
	var conc := Color(0.11, 0.11, 0.105)
	k.box("paint_matte", conc, Vector3(0, -0.2, 0), Vector3(l, 0.4, 0.34))
	for s: float in [-1.0, 1.0]:
		k.box("paint_matte", conc.lightened(0.05), Vector3(0, -0.4, s * 0.17), Vector3(l, 0.035, 0.035), Basis(Vector3.RIGHT, PI * 0.25))
		k.box("paint_matte", conc.darkened(0.15), Vector3(0, -0.2, s * 0.171), Vector3(l, 0.008, 0.004))   # board line
	for x: float in [-l * 0.3, l * 0.15, l * 0.4]:
		k.box("paint_matte", Color(0.12, 0.05, 0.02), Vector3(x, -0.25, 0.172), Vector3(0.04, 0.3, 0.003))


## A heavy bag on its chains (D-1581), hung from the slab `h` up: stitched canvas with taped middle, a leather crown
## with four straps, a swivel. Origin on the floor under it.
static func heavy_bag(k: PartKit, h: float, col: Color) -> void:
	var top := 1.95
	var prof := PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.13, 0.005), Vector2(0.17, 0.05), Vector2(0.185, 0.2),
		Vector2(0.18, 0.5), Vector2(0.172, 0.72), Vector2(0.178, 1.0), Vector2(0.175, 1.18), Vector2(0.15, 1.2), Vector2(0.0, 1.2)])
	k.lathe("fabric", col, Vector3(0, top - 1.2, 0), Vector3.UP, prof, 24)
	for y: float in [0.5, 0.56, 0.62, 0.68]:           # grey tape round the middle, a little uneven
		k.cyl("plastic", Color(0.32, 0.33, 0.34), Vector3(0, top - 1.2 + y, 0), Vector3(0.004, top - 1.2 + y + 0.055, 0), 0.1845, -1.0, 24, false)
	for y: float in [0.1, 1.08]:                        # leather bands with rivets
		k.cyl("leather", Color(0.05, 0.035, 0.025), Vector3(0, top - 1.2 + y, 0), Vector3(0, top - 1.2 + y + 0.05, 0), 0.189, -1.0, 24, false)
	var ring := Vector3(0, top + 0.42, 0)
	for i in 4:
		var a := i * PI * 0.5 + PI * 0.25
		var d := Vector3(sin(a), 0, cos(a))
		k.box("leather", Color(0.05, 0.035, 0.025), Vector3(0, top - 0.09, 0) + d * 0.186, Vector3(0.045, 0.24, 0.012), Basis(Vector3.UP, a))
		k.torus("steel", Color(0.5, 0.5, 0.5), Vector3(0, top + 0.04, 0) + d * 0.18, Vector3(d.z, 0, -d.x), 0.022, 0.004, 10)
		_chain(k, Vector3(0, top + 0.06, 0) + d * 0.178, ring)
	k.torus("steel", Color(0.5, 0.5, 0.5), ring, Vector3.RIGHT, 0.03, 0.006, 12)
	_chain(k, ring + Vector3(0, 0.03, 0), Vector3(0, h - 0.06, 0))
	k.box("steel", Color(0.2, 0.2, 0.21), Vector3(0, h - 0.01, 0), Vector3(0.16, 0.02, 0.16))
	k.cyl("steel", Color(0.35, 0.35, 0.36), Vector3(0, h - 0.07, 0), Vector3(0, h - 0.02, 0), 0.025, -1.0, 10)


## Links from a to b: every other one turned a quarter.
static func _chain(k: PartKit, a: Vector3, b: Vector3) -> void:
	var dir := (b - a).normalized()
	var side := dir.cross(Vector3.FORWARD if absf(dir.z) < 0.8 else Vector3.RIGHT).normalized()
	var n := maxi(int(a.distance_to(b) / 0.045), 1)
	for i in n:
		var s := side if i % 2 == 0 else dir.cross(side)
		var c := a.lerp(b, (i + 0.5) / n)
		var link := PackedVector3Array()
		for j in 7:
			var t := j / 6.0 * TAU
			link.append(c + s * cos(t) * 0.011 + dir * sin(t) * 0.028)
		k.tube("steel", Color(0.45, 0.45, 0.46), link, 0.0035, 4, false)


## A pipe rack of boxing gloves and pads against a wall (back on z = 0, facing +z), 2.4 m wide.
static func glove_rack(k: PartKit) -> void:
	var steel := Color(0.08, 0.085, 0.09)
	for x: float in [-1.2, 1.2]:
		for z: float in [0.05, 0.4]:
			k.cyl("steel", steel, Vector3(x, 0, z), Vector3(x, 1.7, z), 0.018, -1.0, 8)
	var hues := [Color(0.35, 0.03, 0.03), Color(0.03, 0.08, 0.28), Color(0.03, 0.03, 0.03), Color(0.5, 0.33, 0.03)]
	for row in 3:
		var y := 0.42 + row * 0.56
		for z: float in [0.05, 0.4]:
			k.cyl("steel", steel, Vector3(-1.2, y, z), Vector3(1.2, y, z), 0.014, -1.0, 8)
		for i in 6:
			k.cyl("steel", steel, Vector3(-1.0 + i * 0.4, y, 0.05), Vector3(-1.0 + i * 0.4, y, 0.4), 0.007, -1.0, 6)
		for i in 5:
			if (row * 3 + i) % 7 == 5:
				continue                                 # someone has taken a pair
			for g in 2:
				_glove(k, Vector3(-0.98 + i * 0.47 + g * 0.17, y + 0.015, 0.3), hues[(row + i) % 4], 0.12 * (i % 3) - 0.1)


## One boxing glove lying knuckles forward: padded fist, thumb, a cuff with a white strap.
static func _glove(k: PartKit, at: Vector3, col: Color, yaw: float) -> void:
	var f := Basis(Vector3.UP, yaw) * Vector3.BACK
	var side := Basis(Vector3.UP, yaw) * Vector3.RIGHT
	var up := Vector3(0, 0.07, 0)
	k.lathe("leather", col, at + up - f * 0.06, f, PackedVector2Array([Vector2(0.045, 0), Vector2(0.058, 0.04),
		Vector2(0.072, 0.09), Vector2(0.07, 0.135), Vector2(0.05, 0.17), Vector2(0.0, 0.182)]), 14)
	k.lathe("leather", col.darkened(0.15), at + up + side * 0.055 + f * 0.0, f, PackedVector2Array([Vector2(0.0, 0),
		Vector2(0.024, 0.015), Vector2(0.028, 0.06), Vector2(0.018, 0.1), Vector2(0.0, 0.11)]), 8)
	k.lathe("leather", col, at + up - f * 0.16, f, PackedVector2Array([Vector2(0.0, 0.004), Vector2(0.036, 0.004), Vector2(0.05, 0.0), Vector2(0.045, 0.1)]), 12)
	k.cyl("fabric", Color(0.7, 0.7, 0.68), at + up - f * 0.14, at + up - f * 0.1, 0.0505, -1.0, 12, false)


## The night's bracket in chalk on a blackboard, 2.6 × 1.5 m (back on z = 0, facing +z, centred at the origin).
static func bracket_board(k: PartKit) -> void:
	k.box("wood", Color(0.16, 0.09, 0.045), Vector3(0, 0, 0.015), Vector3(2.7, 1.6, 0.03))
	k.box("plastic", Color(0.012, 0.022, 0.018), Vector3(0, 0, 0.032), Vector3(2.56, 1.46, 0.008))
	var chalk := Color(0.62, 0.62, 0.58)
	for side: float in [-1.0, 1.0]:
		for r in 3:                                       # eight, four, two
			var n := 4 >> r
			var x := side * (1.12 - r * 0.36)
			for i in n:
				var y := (i - (n - 1) * 0.5) * (0.32 * (1 << r)) - 0.06
				k.box("plastic", chalk, Vector3(x - side * 0.14, y, 0.037), Vector3(0.28, 0.009, 0.002))
				if n > 1 and i % 2 == 0:
					k.box("plastic", chalk, Vector3(x - side * 0.28, y + 0.16 * (1 << r), 0.037), Vector3(0.009, 0.32 * (1 << r), 0.002))
				for w in 3:                               # names, too smudged to read
					k.box("plastic", chalk.darkened(0.25), Vector3(x - side * (0.06 + w * 0.075), y + 0.045, 0.037), Vector3(0.045 + 0.012 * ((i + w) % 3), 0.04, 0.002),
						Basis(Vector3.BACK, 0.12 * ((w + i) % 3 - 1)))
	k.box("wood", Color(0.16, 0.09, 0.045), Vector3(0, -0.8, 0.06), Vector3(2.6, 0.025, 0.09))
	for i in 3:
		k.cyl("plastic", chalk, Vector3(-0.4 + i * 0.16, -0.78, 0.06), Vector3(-0.32 + i * 0.16, -0.78, 0.065), 0.006, -1.0, 6)


## A cloth fight-night banner hung from a pole, 1.0 × 1.9 m, top at the origin, seen from both sides.
static func banner(k: PartKit, col: Color, trim: Color) -> void:
	k.cyl("wood", Color(0.14, 0.08, 0.04), Vector3(-0.58, 0, 0), Vector3(0.58, 0, 0), 0.016, -1.0, 8)
	for i in 10:                                          # the cloth hangs in soft folds
		var x := -0.45 + i * 0.1
		var yaw := 0.3 * (1.0 if i % 2 == 0 else -1.0)
		k.box("fabric", col, Vector3(x, -0.93, 0), Vector3(0.106, 1.84, 0.006), Basis(Vector3.UP, yaw))
		var tip := 0.05 + 0.028 * absf(i - 4.5)
		k.box("fabric", trim, Vector3(x, -1.84 - 0.1 + tip, 0), Vector3(0.104, 0.09, 0.009), Basis(Vector3.UP, yaw))
	for s: float in [-1.0, 1.0]:                          # a plain diamond, no emblem of anyone's
		k.box("fabric", trim, Vector3(0, -0.8, s * 0.03), Vector3(0.4, 0.4, 0.006), Basis(Vector3.BACK, PI * 0.25))
		k.box("fabric", col.darkened(0.3), Vector3(0, -0.8, s * 0.035), Vector3(0.27, 0.27, 0.006), Basis(Vector3.BACK, PI * 0.25))
