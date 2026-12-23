class_name LootParts
extends RefCounted
## C-11: what you pick up or throw, seen from 30 cm. LootLook lays these on the ground.
## Everything is made up: calibres are plain sizes, the bank and the makers don't exist, notes copy no real money.
## Colours here are linear (as the shaders use them), so they look darker as numbers than on screen.

const BRASS := Color(0.5, 0.3, 0.09)
const COPPER := Color(0.42, 0.16, 0.06)
const STEEL := Color(0.3, 0.31, 0.32)
const DARK := Color(0.018, 0.018, 0.02)
const BOARD := Color(0.36, 0.27, 0.17)        ## grey-brown card, the inside of a box
const PAPER := Color(0.68, 0.65, 0.56)
const OLIVE := Color(0.07, 0.085, 0.035)
const GREEN := Color(0.02, 0.2, 0.08)
const WHITE := Color(0.72, 0.72, 0.69)
const YELLOW := Color(0.62, 0.42, 0.03)
const RIGHT := Vector3.RIGHT
const UP := Vector3.UP
const BACK := Vector3.BACK


# ---------------------------------------------------------------- ammo

## A box of card with its lid folded open: four walls you can see are board, the lid with its tuck flap standing behind,
## print on the front and the lid. `size` is outside; open at the top.
static func open_carton(k: PartKit, size: Vector3, ink: Color, name: String, count: String) -> void:
	var t := 0.0016
	var h := size * 0.5
	k.chamfer = 0.0007
	k.box("card", BOARD, Vector3(0, t * 0.5, 0), Vector3(size.x, t, size.z))
	for s: float in [-1.0, 1.0]:
		k.box("card", ink, Vector3(s * (h.x - t * 0.5), h.y, 0), Vector3(t, size.y, size.z))
		k.box("card", ink, Vector3(0, h.y, s * (h.z - t * 0.5)), Vector3(size.x - t * 2.0, size.y, t))
	# the lid, bent a little past upright, and its tuck flap folding forward again
	var lean := Basis(RIGHT, -0.32)
	var hinge := Vector3(0, size.y, -h.z)
	k.box("card", ink, hinge + lean * Vector3(0, h.z, 0), Vector3(size.x - 0.001, size.z, t), lean)
	k.box("card", BOARD, hinge + lean * Vector3(0, h.z, t), Vector3(size.x - 0.003, size.z - 0.002, t * 0.6), lean)
	var fold := lean * Basis(RIGHT, 1.1)
	k.box("card", BOARD, hinge + lean * Vector3(0, size.z, 0) + fold * Vector3(0, 0.007, 0), Vector3(size.x * 0.92, 0.014, t), fold)
	for s: float in [-1.0, 1.0]:            # dust flaps at the ends, bent outwards
		var flap := Basis(BACK, -s * 1.2)
		k.box("card", BOARD, Vector3(s * h.x, size.y, 0) + flap * Vector3(0, 0.009, 0), Vector3(t, 0.018, size.z * 0.8), flap)
	k.chamfer = 0.0
	k.fine = true
	var f := h.z + 0.0004
	k.box("card", PAPER, Vector3(0, size.y * 0.2, f - 0.0003), Vector3(size.x, size.y * 0.3, 0.0004))
	k.words("card", PAPER, name, Vector3(0, size.y * 0.66, f + 0.0002), RIGHT, UP, minf(size.y * 0.3, size.x * 1.15 / name.length()))
	k.words("card", DARK, count, Vector3(0, size.y * 0.2, f + 0.0003), RIGHT, UP, minf(size.y * 0.17, size.x * 1.15 / count.length()))
	k.fine = false


## A round standing in its tray, seen from above: the base with its rim groove and primer, or the bullet.
static func stood(k: PartKit, p: Vector3, r: float, bullet: bool) -> void:
	if bullet:
		k.lathe("metal", COPPER, p, UP, PackedVector2Array([Vector2(r * 0.96, -0.004), Vector2(r * 0.96, 0.0), Vector2(r * 0.86, r * 1.6),
			Vector2(r * 0.4, r * 3.4), Vector2(0.0, r * 4.0)]), 10)
		return
	k.lathe("metal", BRASS, p, UP, PackedVector2Array([Vector2(r, -0.003), Vector2(r, -0.0003), Vector2(r * 0.9, 0.0), Vector2(r * 0.42, 0.0),
		Vector2(r * 0.4, -0.0004)]), 12, 0.0, false)
	k.annulus("metal", Color(0.5, 0.42, 0.26), p - Vector3(0, 0.0004, 0), UP, 0.0, r * 0.38, 0.0004, 8)


static func tray(k: PartKit, inside: Vector3, top: float, across: int, deep: int, r: float, bullet: bool, missing: Array) -> void:
	k.box("polymer", Color(0.05, 0.05, 0.055), Vector3(0, top * 0.5, 0), Vector3(inside.x, top, inside.z))
	for i in across:
		for j in deep:
			var p := Vector3((i + 0.5 - across * 0.5) * inside.x / across, top + 0.0008, (j + 0.5 - deep * 0.5) * inside.z / deep)
			if [i, j] in missing:                  # an empty hole
				k.annulus("polymer", Color(0.004, 0.004, 0.004), p - Vector3(0, 0.0004, 0), UP, 0.0, r, 0.0003, 10)
			else:
				stood(k, p + Vector3(0, 0.0015, 0), r, bullet)


## A steel ammunition can, its lid thrown back on the long hinge: chipped olive paint, pressed panels, rubber seal in
## the lid, the latch hanging, and cartridges on their card inside.
static func ammo_can(k: PartKit, round_: Callable) -> void:
	var w := 0.28
	var d := 0.11
	var h := 0.15
	var t := 0.0025
	k.chamfer = 0.0025
	for s: float in [-1.0, 1.0]:
		k.box("paint_steel", OLIVE, Vector3(0, h * 0.5, s * (d - t) * 0.5), Vector3(w, h, t))
		k.box("paint_steel", OLIVE, Vector3(s * (w - t) * 0.5, h * 0.5, 0), Vector3(t, h, d))
		k.box("paint_steel", OLIVE * 1.15, Vector3(0, h - 0.004, s * (d * 0.5 + 0.0015)), Vector3(w + 0.006, 0.008, 0.004))   # rolled rim
		k.box("paint_steel", OLIVE * 1.15, Vector3(s * (w * 0.5 + 0.0015), h - 0.004, 0), Vector3(0.004, 0.008, d + 0.006))
		k.box("paint_steel", OLIVE * 0.8, Vector3(0, 0.006, s * (d * 0.5 + 0.001)), Vector3(w + 0.004, 0.012, 0.003))        # foot
		for p in 2:                                                                                                         # pressed frames
			var y := 0.03 + p * 0.09
			k.box("paint_steel", OLIVE * 1.1, Vector3(0, y, s * (d * 0.5 + 0.0008)), Vector3(w - 0.05, 0.005, 0.0024))
		for e: float in [-1.0, 1.0]:
			k.box("paint_steel", OLIVE * 1.1, Vector3(e * (w * 0.5 - 0.0275), 0.075, s * (d * 0.5 + 0.0008)), Vector3(0.005, 0.085, 0.0024))
	k.box("paint_steel", OLIVE * 0.8, Vector3(0, 0.002, 0), Vector3(w, 0.004, d))
	# the lid
	var hinge := Vector3(0, h + 0.004, -d * 0.5 - 0.004)
	var open := Basis(RIGHT, -1.92)
	var lid := func(v: Vector3) -> Vector3: return hinge + open * v
	k.box("paint_steel", OLIVE, lid.call(Vector3(0, 0.004, d * 0.5 + 0.004)), Vector3(w + 0.008, 0.004, d + 0.012), open)
	for s: float in [-1.0, 1.0]:
		k.box("paint_steel", OLIVE, lid.call(Vector3(s * (w * 0.5 + 0.004), -0.003, d * 0.5 + 0.004)), Vector3(0.003, 0.014, d + 0.012), open)
	k.box("paint_steel", OLIVE, lid.call(Vector3(0, -0.003, d + 0.009)), Vector3(w + 0.008, 0.014, 0.003), open)
	k.chamfer = 0.0
	var seal := PackedVector3Array()
	for c: Vector2 in PartKit.window(-w * 0.5, w * 0.5, 0.006, d + 0.004, 0.012, 3):
		seal.append(lid.call(Vector3(c.x, 0.0, c.y)))
	seal.append(seal[0])
	k.tube("rubber", DARK, seal, 0.0032, 6, false)
	var handle := PackedVector3Array()
	for v: Vector3 in [Vector3(-0.055, 0.007, 0.058), Vector3(-0.05, 0.02, 0.058), Vector3(-0.036, 0.026, 0.058), Vector3(0.036, 0.026, 0.058),
			Vector3(0.05, 0.02, 0.058), Vector3(0.055, 0.007, 0.058)]:
		handle.append(lid.call(v))
	k.tube("metal_dark", DARK, PartKit.smooth(handle, 3), 0.004, 8)
	for i in 3:                                                                       # hinge knuckles
		k.cyl("paint_steel", OLIVE * 0.8, hinge + Vector3(-0.1 + i * 0.1 - 0.02, 0, 0), hinge + Vector3(-0.1 + i * 0.1 + 0.02, 0, 0), 0.0045, -1.0, 10)
	# the latch, hanging from the front rim
	k.plate("metal_dark", Color(0.05, 0.055, 0.04), Vector3(0.0, h - 0.02, d * 0.5 + 0.007), RIGHT, UP, PackedVector2Array([Vector2(-0.024, 0.014),
		Vector2(-0.024, -0.024), Vector2(-0.014, -0.036), Vector2(0.014, -0.036), Vector2(0.024, -0.024), Vector2(0.024, 0.014)]), 0.0025)
	k.cyl("metal", STEEL, Vector3(-0.03, h - 0.005, d * 0.5 + 0.008), Vector3(0.03, h - 0.005, d * 0.5 + 0.008), 0.0026, -1.0, 8)
	# what is in it: rounds in two rows on their card, the top ones slid about
	k.box("card", BOARD, Vector3(0, h - 0.045, 0), Vector3(w - 0.008, 0.002, d - 0.008))
	for i in 17:
		var x := -0.125 + i * 0.0155
		var slip := sin(i * 2.3) * 0.004
		var turn := sin(i * 1.7) * 0.05
		round_.call(k, Vector3(x, h - 0.038, -0.034 + slip), Vector3(turn, 0, 1))
	for i in 5:
		round_.call(k, Vector3(-0.1 + i * 0.05, h - 0.0285, -0.03 + sin(i * 3.1) * 0.012), Vector3(sin(i * 4.0) * 0.5, 0, 1))
	k.fine = true
	var front := d * 0.5 + 0.0006
	k.words("paint_matte", YELLOW, "5.6 mm  BALL", Vector3(-0.068, 0.098, front), RIGHT, UP, 0.009)
	k.words("paint_matte", YELLOW, "240 CARTRIDGES", Vector3(-0.068, 0.082, front), RIGHT, UP, 0.0072)
	k.words("paint_matte", YELLOW, "LOT KH-11-26", Vector3(-0.068, 0.067, front), RIGHT, UP, 0.0075)
	k.box("card", PAPER, Vector3(0.075, 0.075, front), Vector3(0.05, 0.034, 0.0005))                                       # the packing slip, glued on
	for i in 4:
		k.box("card", DARK, Vector3(0.073 - (i % 2) * 0.004, 0.086 - i * 0.007, front + 0.0004), Vector3(0.036 - (i % 2) * 0.008, 0.0015, 0.0002))
	k.fine = false


# ---------------------------------------------------------------- first aid

## A roll of gauze: the wound edge spirals in at both ends, the last turn a little loose.
static func roll(k: PartKit, c: Vector3, ax: Vector3, r: float, half: float) -> void:
	k.lathe("gauze", WHITE, c - ax * half, ax, PackedVector2Array([Vector2(r * 0.2, 0.0025), Vector2(r * 0.9, 0.001), Vector2(r * 0.985, 0.0), Vector2(r, half * 0.3),
		Vector2(r * 0.975, half * 0.8), Vector2(r * 1.01, half * 1.4), Vector2(r * 0.985, half * 2.0), Vector2(r * 0.9, half * 2.0 - 0.001),
		Vector2(r * 0.2, half * 2.0 - 0.0025)]), 24)
	k.fine = true
	var f := PartKit.frame_for(ax)
	for s: float in [-1.0, 1.0]:
		var spiral := PackedVector3Array()
		for i in 60:
			var a := i * 0.62
			var rr := lerpf(r * 0.2, r * 0.95, i / 59.0)
			spiral.append(c + ax * s * (half + 0.0002 - 0.0012 * (1.0 - i / 59.0)) + (f[0] as Vector3) * cos(a) * rr + (f[1] as Vector3) * sin(a) * rr)
		k.tube("gauze", WHITE * 0.72, spiral, 0.0006, 3, false)
	k.fine = false


## Cloth or paper lying over a line of heights: `path` runs along it, `half` its half width along `side`.
static func strip(k: PartKit, finish: String, col: Color, path: PackedVector3Array, side: Vector3, half: float, thick := 0.0008) -> void:
	var secs := []
	for i in path.size():
		secs.append(Vector4(half, thick, 0.25, 0.0))
	k.loft(finish, col, path, secs, side, 8)


## White cross on a green field, flat on a face.
static func cross(k: PartKit, at: Vector3, u: Vector3, v: Vector3, size: float) -> void:
	var b := Basis(u, v, u.cross(v))
	k.box("plastic_gloss", GREEN, at, Vector3(size, size, 0.0008), b)
	k.box("plastic_gloss", WHITE, at + b.z * 0.0005, Vector3(size * 0.7, size * 0.22, 0.0008), b)
	k.box("plastic_gloss", WHITE, at + b.z * 0.0005, Vector3(size * 0.22, size * 0.7, 0.0008), b)


static func bandage(k: PartKit) -> void:
	var c := Vector3(-0.045, 0.03, -0.005)
	roll(k, c, RIGHT, 0.03, 0.034)
	# the loose end runs down the front of its roll and out over the ground in two soft waves
	var tail := PackedVector3Array()
	for v: Vector3 in [Vector3(0, 0.052, 0.024), Vector3(0, 0.036, 0.0315), Vector3(0, 0.014, 0.035), Vector3(0, 0.0016, 0.046), Vector3(0.002, 0.005, 0.062), Vector3(0.004, 0.0016, 0.08),
			Vector3(0.007, 0.0045, 0.096), Vector3(0.012, 0.0014, 0.112)]:
		tail.append(Vector3(c.x, 0, c.z) + v)
	strip(k, "gauze", WHITE, PartKit.smooth(tail, 3), RIGHT, 0.033)
	for i in 2:                                             # two elastic clips lying on the end
		k.box("metal", STEEL, Vector3(-0.043 + i * 0.024, 0.0055, 0.099 - i * 0.005), Vector3(0.017, 0.0012, 0.005), Basis(UP, 0.2 + i * 0.3))
	# the second one still in its paper wrapper
	var ax := Vector3(cos(0.5), 0, sin(0.5))
	var d := Vector3(0.05, 0.031, 0.015)
	roll(k, d, ax, 0.0285, 0.034)
	k.cyl("card", WHITE, d - ax * 0.024, d + ax * 0.024, 0.0296, -1.0, 24, false)
	for s: float in [-1.0, 1.0]:
		k.cyl("card", GREEN, d + ax * (s * 0.021 - 0.002), d + ax * (s * 0.021 + 0.002), 0.0299, -1.0, 24, false)
	k.fine = true
	var up := (UP * 0.85 + ax.cross(UP).normalized() * -0.53).normalized()
	if up.z < 0.0:
		up = (UP * 0.85 + ax.cross(UP).normalized() * 0.53).normalized()
	var v2 := up.cross(ax).normalized()
	cross(k, d + up * 0.0302, ax, v2, 0.015)
	k.fine = false


## A hard first-aid case: two ribbed shells round a rubber seal, sprung latches, a folding handle on lugs, a net pouch
## with a rolled dressing strapped to its side.
static func medkit(k: PartKit) -> void:
	var shell := Color(0.6, 0.6, 0.56)
	var out := []
	for p: Vector2 in PartKit.window(-0.145, 0.145, -0.095, 0.095, 0.022, 3):
		out.append(Vector3(p.x, p.y, 0.007))
	k.slab("polymer", shell, Vector3(0, 0.0215, 0), RIGHT, BACK, out, 0.0205)
	k.slab("polymer", shell, Vector3(0, 0.0675, 0), RIGHT, BACK, out, 0.0225)
	var seam := []
	for p: Vector2 in PartKit.window(-0.142, 0.142, -0.092, 0.092, 0.02, 3):
		seam.append(Vector3(p.x, p.y, 0.002))
	k.slab("rubber", Color(0.012, 0.09, 0.04), Vector3(0, 0.0435, 0), RIGHT, BACK, seam, 0.004)
	for x: float in [-0.115, 0.115]:                                    # stiffening ribs over the lid and down its front
		for i in 2:
			var rx := x + (i - 0.5) * 0.018
			k.blob("polymer", shell, Vector3(rx, 0.0895, 0), Vector3(0.0045, 0.0022, 0.078), Basis(), 0.4, 8, 6)
	for s: float in [-1.0, 1.0]:                                        # latches: keeper, sprung lever with a finger lip, its pin
		var x := s * 0.082
		k.chamfer = 0.0012
		k.box("polymer", GREEN * 0.8, Vector3(x, 0.056, 0.0975), Vector3(0.034, 0.012, 0.007))
		k.box("polymer", GREEN, Vector3(x, 0.041, 0.1), Vector3(0.028, 0.032, 0.0055), Basis(RIGHT, 0.06))
		k.box("polymer", GREEN * 1.2, Vector3(x, 0.026, 0.1035), Vector3(0.028, 0.004, 0.007))
		k.chamfer = 0.0
		k.cyl("metal", STEEL, Vector3(x - 0.018, 0.054, 0.102), Vector3(x + 0.018, 0.054, 0.102), 0.0018, -1.0, 8)
		k.box("polymer", GREEN * 0.7, Vector3(s * 0.045, 0.034, 0.099), Vector3(0.014, 0.016, 0.01))                       # handle lug
		k.cyl("metal", STEEL, Vector3(s * 0.05 - s * 0.0145, 0.034, 0.104), Vector3(s * 0.054, 0.034, 0.104), 0.0022, -1.0, 8)
	var grip := PackedVector3Array([Vector3(-0.045, 0.034, 0.104), Vector3(-0.044, 0.026, 0.122), Vector3(-0.034, 0.02, 0.134), Vector3(0.0, 0.0185, 0.137),
		Vector3(0.034, 0.02, 0.134), Vector3(0.044, 0.026, 0.122), Vector3(0.045, 0.034, 0.104)])
	var radii := PackedFloat32Array()
	var smooth := PartKit.smooth(grip, 3)
	for i in smooth.size():
		radii.append(0.0048 + 0.003 * sin(PI * i / (smooth.size() - 1)))
	k.tube("polymer", GREEN * 0.7, smooth, radii, 10)
	# side pouch: nylon, a flap with binding, the strap that holds it
	k.blob("cordura", GREEN * 0.55, Vector3(0.164, 0.041, 0.0), Vector3(0.022, 0.034, 0.06), Basis(), 0.3, 16, 10)
	k.blob("cordura", GREEN * 0.7, Vector3(0.166, 0.066, 0.0), Vector3(0.024, 0.0105, 0.062), Basis(), 0.35, 16, 8)
	k.box("cordura", DARK, Vector3(0.1875, 0.045, 0.0), Vector3(0.003, 0.05, 0.02))
	k.box("polymer", DARK, Vector3(0.1895, 0.05, 0.0), Vector3(0.005, 0.02, 0.026))                                         # buckle
	k.fine = true
	for s: float in [-1.0, 1.0]:                                        # hinges, rubber feet
		k.cyl("polymer", shell * 0.7, Vector3(s * 0.08 - 0.02, 0.0435, -0.097), Vector3(s * 0.08 + 0.02, 0.0435, -0.097), 0.0045, -1.0, 10)
	cross(k, Vector3(0, 0.0906, -0.008), RIGHT, Vector3.FORWARD, 0.078)
	k.words("plastic_gloss", GREEN, "FIRST AID", Vector3(0, 0.0905, 0.052), RIGHT, Vector3.FORWARD, 0.017)
	k.words("plastic_gloss", WHITE * 0.9, "PULL", Vector3(-0.082, 0.042, 0.1032), RIGHT, UP, 0.007)
	k.words("plastic_gloss", WHITE * 0.9, "PULL", Vector3(0.082, 0.042, 0.1032), RIGHT, UP, 0.007)
	cross(k, Vector3(0.1905, 0.062, -0.035), Vector3.FORWARD, UP, 0.018)
	k.fine = false


## An auto-injector: stepped body, ribbed grip, a window on the dose, blue safety cap, orange needle end, how-to arrows.
static func pen(k: PartKit) -> void:
	var a := Vector3(1, 0, 0.35).normalized()
	var c := Vector3(0, 0.0135, 0)
	var at := func(x: float) -> Vector3: return c + a * x
	k.lathe("plastic_gloss", YELLOW, at.call(-0.06), a, PackedVector2Array([Vector2(0.0108, 0.0), Vector2(0.0122, 0.0015), Vector2(0.0122, 0.02), Vector2(0.0114, 0.0215),
		Vector2(0.0114, 0.088), Vector2(0.0122, 0.0895), Vector2(0.0122, 0.109), Vector2(0.0112, 0.11)]), 24)
	k.lathe("plastic_gloss", Color(0.02, 0.09, 0.42), at.call(0.05), a, PackedVector2Array([Vector2(0.0128, 0.0), Vector2(0.0133, 0.0015), Vector2(0.0133, 0.015),
		Vector2(0.0118, 0.0175), Vector2(0.0118, 0.0245), Vector2(0.0095, 0.027), Vector2(0.0, 0.0272)]), 24)
	k.lathe("plastic_gloss", Color(0.7, 0.13, 0.015), at.call(-0.06), -a, PackedVector2Array([Vector2(0.0106, 0.0), Vector2(0.0106, 0.012), Vector2(0.0085, 0.0165),
		Vector2(0.0035, 0.0175), Vector2(0.003, 0.0145), Vector2(0.0, 0.0145)]), 24)
	k.cyl("card", WHITE, at.call(-0.036), at.call(0.026), 0.01165, -1.0, 28, false)
	k.fine = true
	for i in 6:                                                        # ribs on the cap and the grip end
		k.torus("plastic_gloss", Color(0.02, 0.09, 0.42) * 0.7, at.call(0.053 + i * 0.002), a, 0.0133, 0.0005, 24, 4)
		k.torus("plastic_gloss", YELLOW * 0.7, at.call(-0.057 + i * 0.0025), a, 0.0122, 0.0005, 24, 4)
	var side := a.cross(UP).normalized()                               # towards the viewer, half up
	if side.z < 0.0:
		side = -side
	var up := (UP * 0.8 + side * 0.6).normalized()
	var v := up.cross(a).normalized()
	if v.y < 0.0:
		v = -v
	k.words("card", DARK, "ADRENALINE", at.call(0.003) + up * 0.0119, v.cross(up).normalized(), v, 0.0062)
	var top := (UP * 0.98 - side * 0.2).normalized()
	var tv := top.cross(a).normalized()
	var tu := tv.cross(top).normalized()
	k.box("glass", Color(0.55, 0.75, 0.9, 0.55), at.call(-0.018) + top * 0.0117, Vector3(0.022, 0.0012, 0.006), Basis(a, top, a.cross(top)))
	k.words("card", Color(0.6, 0.02, 0.02), "0.3 mg", at.call(0.01) + top * 0.0119, tu, tv, 0.005)
	for i in 3:
		k.plate("card", Color(0.7, 0.13, 0.015), at.call(-0.033 + i * 0.0032) + up * 0.0119, -a, v, PackedVector2Array([Vector2(0.0025, 0.0), Vector2(0.0, 0.003), Vector2(0.0, -0.003)]), 0.0002)
	k.fine = false


# ---------------------------------------------------------------- things you throw

## Fuze head, safety lever over the top and down the outside, split pin and pull ring. Upright: the body's top is at `top`,
## the lever hugs `outline` (radius by height, from the top down).
static func fuze(k: PartKit, top: float, outline: PackedVector2Array, lever: Color) -> void:
	k.lathe("cast", STEEL * 0.8, Vector3(0, top - 0.004, 0), UP, PackedVector2Array([Vector2(0.0125, 0.0), Vector2(0.0125, 0.005), Vector2(0.0095, 0.006), Vector2(0.0095, 0.0085),
		Vector2(0.0108, 0.0095), Vector2(0.0108, 0.017), Vector2(0.0085, 0.0195), Vector2(0.0, 0.0195)]), 20)
	k.lathe("metal", STEEL, Vector3(0, top - 0.0015, 0), UP, PackedVector2Array([Vector2(0.0135, 0.0), Vector2(0.0135, 0.0045)]), 6)          # hex collar
	for s: float in [-1.0, 1.0]:                                                                                                              # ears the pin goes through
		k.plate("metal_dark", STEEL * 0.5, Vector3(-0.005, top + 0.0125, s * 0.0085), RIGHT, UP, PackedVector2Array([Vector2(-0.006, -0.006), Vector2(0.007, -0.006),
			Vector2(0.007, 0.004), Vector2(0.002, 0.0075), Vector2(-0.004, 0.0065), Vector2(-0.006, 0.003)]), 0.0014)
	var path := PackedVector3Array([Vector3(-0.0115, top + 0.0145, 0), Vector3(-0.009, top + 0.018, 0), Vector3(0.002, top + 0.0185, 0), Vector3(0.0125, top + 0.0165, 0)])
	for p in outline:
		path.append(Vector3(p.x + 0.0028, p.y, 0))
	var last := outline[outline.size() - 1]
	path.append(Vector3(last.x + 0.0065, last.y - 0.006, 0))                    # it kicks out at the end
	path = PartKit.smooth(path, 3)
	var secs := []
	var ridge := []
	for i in path.size():
		var t := float(i) / (path.size() - 1)
		secs.append(Vector4(lerpf(0.0075, 0.0062, t), 0.0009, 0.3, 0.0))
		ridge.append(Vector4(0.0022, 0.0009, 0.6, 0.0011))
	k.loft("paint_steel", lever, path, secs, BACK, 10)
	k.loft("paint_steel", lever, path.slice(4, path.size() - 2), ridge.slice(4, path.size() - 2), BACK, 8)
	var y := top + 0.013
	k.cyl("metal", STEEL * 1.3, Vector3(-0.004, y, -0.0125), Vector3(-0.004, y, 0.0125), 0.0011, -1.0, 8)                                       # split pin…
	for s: float in [-1.0, 1.0]:
		k.tube("metal", STEEL * 1.3, PackedVector3Array([Vector3(-0.004, y, -0.0125), Vector3(-0.004 + s * 0.002, y + s * 0.0005, -0.0155), Vector3(-0.004 + s * 0.0055, y + s * 0.001, -0.017)]), 0.0007, 5)
	k.torus("metal", STEEL * 1.3, Vector3(-0.004, y, 0.0142), RIGHT, 0.0021, 0.0008, 12, 5)                                                     # …its eye…
	var tilt := Vector3(0.35, 0.25, 0.9).normalized()
	k.torus("metal", STEEL * 1.3, Vector3(-0.0065, y - 0.0125, 0.0172), tilt, 0.0135, 0.0011, 28, 6)                                            # …and the pull ring


## Radius of the frag's body at height y: an egg.
static func _egg(y: float) -> float:
	var t := clampf((y - 0.036) / 0.0385, -1.0, 1.0)
	return 0.0318 * pow(1.0 - pow(absf(t), 2.5), 0.5) + 0.0004


static func frag(k: PartKit) -> void:
	# cast iron, cut into squares that show as deep grooves all round
	var rows := []
	var n := 72
	for j in 25:
		var y := 0.0012 + 0.0715 * j / 24.0
		var r := maxf(_egg(y), 0.011 if j > 12 else 0.002)
		if j == 0:
			y = 0.0002
			r = 0.0085
		var row := []
		var gy := absf(fposmod(y - 0.0065, 0.0125) / 0.0125 - 0.5) * 2.0           # 1 at a groove
		var dy := smoothstep(0.62, 0.95, gy) if y > 0.007 and y < 0.067 else 0.0
		for i in n:
			var a := TAU * i / n
			var ga := absf(fposmod(a * 8.0 / TAU, 1.0) - 0.5) * 2.0
			var da := smoothstep(0.6, 0.95, ga) if y > 0.007 and y < 0.067 else 0.0
			row.append(Vector3(cos(a), 0, sin(a)) * (r - 0.0034 * maxf(dy, da)) + Vector3(0, y, 0))
		rows.append(row)
	k.grid("paint_steel", OLIVE, rows, true)
	k.fan("paint_steel", OLIVE, PackedVector3Array(rows[0]), Vector3(0, 0.03, 0))
	k.fan("paint_steel", OLIVE, PackedVector3Array(rows[24]), Vector3(0, 0.03, 0))
	k.cyl("paint_steel", OLIVE, Vector3(0, 0.066, 0), Vector3(0, 0.0735, 0), 0.0165, 0.0135, 24)                                               # neck
	k.cyl("paint_matte", YELLOW, Vector3(0, 0.0676, 0), Vector3(0, 0.0706, 0), 0.0162, 0.0149, 24, false)                                       # live round: a yellow band
	var hug := PackedVector2Array()
	for y: float in [0.068, 0.06, 0.05, 0.04, 0.031]:
		hug.append(Vector2(_egg(y), y))
	hug[0].x = 0.0225
	fuze(k, 0.0735, hug, OLIVE * 1.3)


## A sheet-steel can with rolled seams at both ends, a band in its colour and its name along the body.
static func canister(k: PartKit, body: Color, band: Color, name: String, code: String, h: float, r: float) -> void:
	k.lathe("paint_steel", body, Vector3.ZERO, UP, PackedVector2Array([Vector2(r * 0.86, 0.0025), Vector2(r * 0.93, 0.0), Vector2(r + 0.0012, 0.0004), Vector2(r + 0.0014, 0.003), Vector2(r, 0.0044),
		Vector2(r, h * 0.3), Vector2(r - 0.0007, h * 0.3 + 0.001), Vector2(r - 0.0007, h * 0.3 + 0.0025), Vector2(r, h * 0.3 + 0.0035),
		Vector2(r, h - 0.0044), Vector2(r + 0.0014, h - 0.003), Vector2(r + 0.0012, h - 0.0004), Vector2(r * 0.93, h), Vector2(r * 0.86, h - 0.0025)]), 36)
	k.cyl("paint_matte", band, Vector3(0, h * 0.74, 0), Vector3(0, h * 0.88, 0), r + 0.0003, -1.0, 36, false)
	k.fine = true
	for s: float in [-1.0, 1.0]:                       # stencilled on two sides, so one always shows
		var n := Vector3(0.75, 0, s * 0.66).normalized()
		var across := n.cross(UP).normalized()
		var at := n * (r + 0.0005) + Vector3(0, h * 0.5, 0)
		k.words("paint_matte", band, name, at, Vector3.DOWN, -across, 0.0115)
		k.words("paint_matte", band, code, at + across * 0.0095 - n * 0.001, Vector3.DOWN, -across, 0.0042)
	k.fine = false


static func smoke(k: PartKit) -> void:
	var h := 0.112
	var r := 0.03
	canister(k, Color(0.075, 0.095, 0.075), Color(0.55, 0.57, 0.55), "SMOKE", "GREY  LOT 26-07", h, r)
	for i in 4:                                         # taped vent holes round the fuze
		var a := TAU * i / 4.0 + 0.6
		var p := Vector3(cos(a) * 0.0195, h - 0.0024, sin(a) * 0.0195)
		k.annulus("metal", STEEL, p, UP, 0.0026, 0.0045, 0.001, 14)
		k.annulus("card", Color(0.5, 0.4, 0.2), p, UP, 0.0, 0.0026, 0.0006, 10)
	fuze(k, h - 0.003, PackedVector2Array([Vector2(0.0255, h - 0.001), Vector2(r + 0.0004, h - 0.011), Vector2(r, h - 0.028), Vector2(r, h - 0.05)]), Color(0.1, 0.12, 0.1))


static func flash(k: PartKit) -> void:
	var h := 0.105
	var r := 0.0235
	var skin := Color(0.03, 0.032, 0.035)
	k.cyl("metal", Color(0.24, 0.24, 0.23), Vector3(0, 0.008, 0), Vector3(0, h - 0.008, 0), r - 0.0035, -1.0, 24, false)                         # the charge inside its sleeve
	for y: float in [0.0, h - 0.011]:                                                                                                          # hexagon ends, so it doesn't roll
		k.lathe("paint_steel", skin, Vector3(0, y, 0), UP, PackedVector2Array([Vector2(r * 0.98, 0.0), Vector2(r * 1.17, 0.0016), Vector2(r * 1.17, 0.0094), Vector2(r * 0.98, 0.011)]), 6, PI / 6.0)
	# the sleeve: a tube with real holes, three rows of six
	var n := 48
	var rows := [[0.011, 0.0], [0.0165, 0.0], [0.0385, 0.0], [0.044, 0.5], [0.066, 0.5], [0.0715, 0.0], [0.0875, 0.0], [0.094, 0.0]]
	for j in rows.size() - 1:
		var y0: float = rows[j][0]
		var y1: float = rows[j + 1][0]
		var windows: bool = j == 1 or j == 3 or j == 5
		if not windows:
			k.cyl("paint_steel", skin, Vector3(0, y0, 0), Vector3(0, y1, 0), r, -1.0, n, false)
			continue
		for i in 6:
			var mid := TAU * (i + (0.5 if j == 3 else 0.0)) / 6.0
			var hh := (y1 - y0) * 0.5
			var hw := TAU / 12.0
			var outer := []                                # square of sleeve round the hole, sewn to its rim
			var rim := []
			var well := []
			for q in 24:
				var a := TAU * q / 24.0
				var d := Vector2(cos(a), sin(a))
				var m := maxf(absf(d.x), absf(d.y))
				var sq := Vector2(d.x / m * hw, d.y / m * hh)
				var ci := Vector2(d.x * 0.0072 / r, d.y * 0.0072)
				outer.append(_on_tube(r, mid + sq.x, (y0 + y1) * 0.5 + sq.y))
				rim.append(_on_tube(r, mid + ci.x, (y0 + y1) * 0.5 + ci.y))
				well.append(_on_tube(r - 0.0032, mid + ci.x, (y0 + y1) * 0.5 + ci.y))
			var away := Vector3(cos(mid), 0, sin(mid))
			var centre := away * r + Vector3(0, (y0 + y1) * 0.5, 0)
			k.grid("paint_steel", skin, [outer, rim], true, false, func(_p: Vector3) -> Vector3: return away)
			k.grid("metal", STEEL * 0.6, [rim, well], true, false, func(p: Vector3) -> Vector3: return centre - p)
	k.cyl("paint_matte", Color(0.05, 0.2, 0.5), Vector3(0, 0.0885, 0), Vector3(0, 0.0925, 0), r + 0.0003, -1.0, 36, false)
	k.fine = true
	k.words("paint_matte", WHITE, "FLASH", Vector3(0, -0.0003, 0), BACK * -1.0, RIGHT, 0.0095)      # on its foot
	k.words("paint_matte", WHITE, "LOT 26-11", Vector3(-0.0085, -0.0003, 0), BACK * -1.0, RIGHT, 0.004)
	k.fine = false
	fuze(k, h - 0.001, PackedVector2Array([Vector2(0.0225, h), Vector2(r * 1.17 + 0.0004, h - 0.012), Vector2(r + 0.0024, h - 0.03), Vector2(r + 0.001, h - 0.052)]), Color(0.05, 0.052, 0.055))


static func _on_tube(r: float, a: float, y: float) -> Vector3:
	return Vector3(cos(a) * r, y, sin(a) * r)


# ---------------------------------------------------------------- money

const INK := Color(0.05, 0.12, 0.1)
const NOTE := Color(0.36, 0.45, 0.33)


## A banknote of the Bank of Kalapur (it doesn't exist): frame, lighthouse, rosette, number, thread and serial. `lift` bends
## its ends up. Printed things lie on the same bend.
static func note(k: PartKit, c: Vector3, yaw: float, lift: float, tone := 1.0, covered := false) -> void:
	var b := Basis(UP, yaw)
	var at := func(x: float, z: float, up: float) -> Vector3:
		var e := maxf(absf(x) - 0.03, 0.0) / 0.045
		return c + b * Vector3(x, up + lift * e * e * (1.0 + 0.4 * signf(x) * signf(z) * absf(z) / 0.033), z)
	var rows := []
	for i in 11:
		var x := -0.075 + 0.015 * i
		rows.append([at.call(x, -0.033, 0.0), at.call(x, 0.0, 0.0), at.call(x, 0.033, 0.0)])
	k.grid("card", NOTE * tone, rows, false, false, func(_p: Vector3) -> Vector3: return UP)
	k.grid("card", NOTE * tone * 0.8, rows, false, false, func(_p: Vector3) -> Vector3: return Vector3.DOWN)
	k.fine = true
	var line := func(col: Color, pts: Array, wide: float) -> void:            # a printed line, lying on the paper
		for i in pts.size() - 1:
			var p: Vector2 = pts[i]
			var q: Vector2 = pts[i + 1]
			var n := (q - p).orthogonal().normalized() * wide * 0.5
			k.grid("card", col, [[at.call(p.x + n.x, p.y + n.y, 0.0003), at.call(p.x - n.x, p.y - n.y, 0.0003)], [at.call(q.x + n.x, q.y + n.y, 0.0003), at.call(q.x - n.x, q.y - n.y, 0.0003)]],
				false, false, func(_p: Vector3) -> Vector3: return UP)
	for m: Array in [[0.0025, 0.0012], [0.0045, 0.0005]]:
		var e: float = m[0]
		for s: float in [-1.0, 1.0]:
			line.call(INK, [Vector2(-0.075 + e, s * (0.033 - e)), Vector2(-0.0375, s * (0.033 - e)), Vector2(0, s * (0.033 - e)), Vector2(0.0375, s * (0.033 - e)), Vector2(0.075 - e, s * (0.033 - e))], m[1])
			line.call(INK, [Vector2(s * (0.075 - e), -0.033 + e), Vector2(s * (0.075 - e), 0.033 - e)], m[1])
	for turn in 2:                                                           # rosette
		var pts := []
		for i in 49:
			var a := TAU * i / 48.0
			var r := 0.0125 + 0.0042 * cos(a * 6.0 + turn * PI)
			pts.append(Vector2(0.004 + cos(a) * r, sin(a) * r))
		line.call(Color(0.3, 0.08, 0.05) if turn == 0 else INK, pts, 0.0006)
	line.call(INK, [Vector2(-0.047, 0.021), Vector2(-0.0455, -0.006)], 0.011)   # lighthouse on its rock, with its beams
	line.call(NOTE * tone, [Vector2(-0.0525, 0.011), Vector2(-0.04, 0.009)], 0.003)
	line.call(NOTE * tone, [Vector2(-0.052, 0.002), Vector2(-0.04, 0.0)], 0.003)
	line.call(INK, [Vector2(-0.0455, -0.007), Vector2(-0.0455, -0.0125)], 0.007)
	line.call(INK, [Vector2(-0.0415, -0.01), Vector2(-0.025, -0.017)], 0.0012)
	line.call(INK, [Vector2(-0.0415, -0.01), Vector2(-0.024, -0.009)], 0.0012)
	line.call(INK, [Vector2(-0.0495, -0.01), Vector2(-0.066, -0.017)], 0.0012)
	line.call(INK * 0.8, [Vector2(-0.063, 0.0235), Vector2(-0.047, 0.0205), Vector2(-0.03, 0.0235)], 0.005)
	line.call(Color(0.45, 0.47, 0.42), [Vector2(0.03, -0.0325), Vector2(0.03, 0.0325)], 0.0014)                       # thread
	k.fine = false
	if covered:                                 # another note lies on it: its words would show through
		return
	for w: Array in [["500", Vector2(0.052, 0.0195), 0.0125, INK], ["500", Vector2(0.004, 0.0), 0.0085, Color(0.3, 0.08, 0.05)], ["BANK OF KALAPUR", Vector2(0.0, -0.0235), 0.0048, INK],
			["KP 402817", Vector2(0.051, -0.0205), 0.004, Color(0.3, 0.03, 0.02)]]:
		var p: Vector2 = w[1]
		var o: Vector3 = at.call(p.x, p.y, 0.002)
		var u: Vector3 = (at.call(p.x + 0.004, p.y, 0.002) - at.call(p.x - 0.004, p.y, 0.002)).normalized()
		k.words("card", w[3], w[0], o, u, b * Vector3.FORWARD, w[2])


## A bank's bundle: a hundred notes as ragged leaves, a printed paper band with its stamp, the top note bent.
static func bundle(k: PartKit, c: Vector3, yaw: float) -> void:
	var b := Basis(UP, yaw)
	var n := 9
	for i in n:                                         # slivers that don't quite line up, light and dark
		var off := Vector3(sin(i * 2.9) * 0.0011, 0, cos(i * 4.1) * 0.0009)
		k.box("card", NOTE * (0.75 + 0.35 * absf(sin(i * 1.9))), c + b * (off + Vector3(0, (i + 0.5) * 0.0215 / n, 0)), Vector3(0.15, 0.0215 / n, 0.066), b * Basis(UP, sin(i * 5.3) * 0.006))
	note(k, c + Vector3(0, 0.0219, 0), yaw, 0.005)
	k.chamfer = 0.0008
	k.box("card", PAPER, c + Vector3(0, 0.0113, 0) + b * Vector3(-0.018, 0, 0), Vector3(0.026, 0.0237, 0.0685), b)
	k.chamfer = 0.0
	k.fine = true
	for s: float in [-1.0, 1.0]:
		k.box("card", Color(0.35, 0.04, 0.03), c + Vector3(0, 0.0113, 0) + b * Vector3(-0.018 + s * 0.0105, 0, 0), Vector3(0.0022, 0.0239, 0.0688), b)
	k.fine = false
	var top := c + Vector3(0, 0.0234, 0) + b * Vector3(-0.018, 0, 0)
	k.words("card", INK, "50,000", top, b * BACK, b * RIGHT, 0.0095)
	k.words("card", INK, "100 x 500", c + b * Vector3(-0.018, 0.0115, 0.0347), b * RIGHT, UP, 0.0042)


# ---------------------------------------------------------------- helmets (levels 2 and 3; the hard hat is GearLook's)

## A spot on the shell: `a` round it (0 = right, a quarter turn = back, front is -z), `e` from the rim (0) to the crown (1).
static func dome(a: float, e: float, cut: float, lift := 0.0) -> Vector3:
	var s := absf(cos(a))
	var y0 := 0.006 + cut * smoothstep(0.35, 0.85, s) + 0.012 * smoothstep(0.75, 1.0, -sin(a))
	var r := pow(cos(e * PI * 0.5), 0.72)
	return Vector3(cos(a) * (0.113 + lift) * r, y0 + (0.151 + lift - y0) * sin(e * PI * 0.5), sin(a) * (0.131 + lift) * r)


## A piece of cloth or tape following the shell between two angles and two heights.
static func on_dome(k: PartKit, finish: String, col: Color, a0: float, a1: float, e0: float, e1: float, cut: float, lift: float) -> void:
	var rows := []
	for j in 6:
		var row := []
		for i in 9:
			row.append(dome(lerpf(a0, a1, i / 8.0), lerpf(e0, e1, j / 5.0), cut, lift))
		rows.append(row)
	k.grid(finish, col, rows, false, false, func(p: Vector3) -> Vector3: return p)


static func _line(k: PartKit, finish: String, col: Color, pts: Array, cut: float, lift: float, r: float) -> void:
	var path := PackedVector3Array()
	for p: Vector2 in pts:
		path.append(dome(p.x, p.y, cut, lift))
	k.tube(finish, col, path, r, 6)


static func helmet(k: PartKit, level: int, col: Color) -> void:
	var cut := 0.03 if level < 3 else 0.056
	var skin := "cordura" if level < 3 else "paint_matte"
	var rows := []
	for j in 15:
		var row := []
		for i in 44:
			row.append(dome(TAU * i / 44.0, minf(j / 14.0, 0.985), cut))
		rows.append(row)
	k.grid(skin, col, rows, true, false, func(p: Vector3) -> Vector3: return p)
	k.fan(skin, col, PackedVector3Array(rows[14]), Vector3.ZERO)
	var rim := PackedVector3Array()
	for i in 45:
		rim.append(dome(TAU * i / 44.0, 0.0, cut) + Vector3(0, 0.001, 0))
	k.tube("rubber", DARK, rim, 0.0042, 6, false)
	# the foam and the band you see from below
	var pad := PackedVector3Array()
	for i in 25:
		pad.append(dome(TAU * i / 24.0, 0.05, cut) * Vector3(0.87, 1.0, 0.87))
	k.tube("cordura", DARK * 1.6, pad, 0.011, 6, false)
	for s: float in [-1.0, 1.0]:
		var side := 0.0 if s > 0.0 else PI
		var az := func(d: float) -> float: return side - d * s      # towards the back when positive… the same on both sides
		# accessory rail: a channelled bar bent along the shell, held by two screws
		var rail := PackedVector3Array()
		var secs := []
		for i in 9:
			var t := i / 8.0
			rail.append(dome(az.call(lerpf(0.62, -0.5, t)), 0.2 + 0.05 * sin(t * PI), cut, 0.004))
			secs.append(Vector4(0.0035, 0.0105 - 0.004 * absf(t - 0.5), 0.3, 0.0))
		k.loft("polymer", col * 0.6 + DARK * 0.4, rail, secs, Vector3(s, 0, 0), 10)
		k.fine = true
		for i in 7:
			var q: Vector3 = dome(az.call(lerpf(0.5, -0.4, i / 6.0)), 0.235, cut, 0.0083)
			k.box("polymer", DARK, q, Vector3(0.0012, 0.009, 0.007), Basis(UP, -float(az.call(lerpf(0.5, -0.4, i / 6.0)))))
		for d: float in [0.66, -0.55]:
			var at: Vector3 = dome(az.call(d), 0.34, cut, 0.0)
			k.bolt(at, at * Vector3(1, 0.6, 1), 0.0036)
		k.fine = false
		# straps: from two anchors to the buckle, then loose on the ground
		var a: Vector3 = dome(az.call(0.75), 0.06, cut) * Vector3(0.94, 1, 0.94)
		var b: Vector3 = dome(az.call(-0.75), 0.06, cut) * Vector3(0.94, 1, 0.94)
		var meet := Vector3(s * 0.112, 0.004, 0.035)
		for from: Vector3 in [a, b]:
			strip(k, "cordura", DARK * 1.8, PartKit.smooth(PackedVector3Array([from, from.lerp(meet, 0.5) + Vector3(s * 0.006, 0, 0), meet]), 3), BACK, 0.0075)
		strip(k, "cordura", DARK * 1.8, PartKit.smooth(PackedVector3Array([meet, Vector3(s * 0.12, 0.0012, 0.085), Vector3(s * 0.09, 0.002, 0.14), Vector3(s * 0.035, 0.0025, 0.166)]), 4), UP.cross(BACK) * s, 0.0075)
		k.box("polymer", DARK, meet + Vector3(0, 0.002, 0), Vector3(0.018, 0.005, 0.02))
	k.blob("cordura", DARK * 1.6, Vector3(0, 0.006, 0.168), Vector3(0.036, 0.006, 0.014), Basis(), 0.5, 14, 6)                 # chin cup
	# the night-vision shroud: a plate with a slot, three screws
	var front := dome(-PI * 0.5, 0.46, cut, 0.003)
	var lean := Basis(RIGHT, 0.62)
	k.chamfer = 0.0015
	k.box("polymer", DARK, front, Vector3(0.046, 0.044, 0.007), lean)
	k.box("metal_dark", DARK * 2.0, front + lean * Vector3(0, 0.002, -0.004), Vector3(0.02, 0.03, 0.004), lean)
	k.chamfer = 0.0
	k.fine = true
	for p: Vector2 in [Vector2(-0.017, -0.015), Vector2(0.017, -0.015), Vector2(0.0, 0.019)]:
		k.bolt(front + lean * Vector3(p.x, p.y, -0.0036), lean * Vector3.FORWARD, 0.0028)
	k.fine = false
	if level < 3:
		# a cloth cover: its seams, a rubber band with two loops of tape, a tab at the back
		for off: float in [-0.42, 0.42]:
			var seam := []
			for i in 13:
				var t := i / 12.0
				seam.append(Vector2(-PI * 0.5 + off * (1.0 - t), t * 0.97))
			_line(k, "cordura", col * 0.7, seam, cut, 0.0008, 0.0014)
			var back := []
			for i in 13:
				var t := i / 12.0
				back.append(Vector2(PI * 0.5 + off * (1.0 - t), t * 0.97))
			_line(k, "cordura", col * 0.7, back, cut, 0.0008, 0.0014)
		var band := []
		for i in 37:
			band.append(Vector2(TAU * i / 36.0, 0.105))
		_line(k, "rubber", col * 0.45, band, cut, 0.0005, 0.003)
		on_dome(k, "cordura", col * 0.55, PI * 0.5 - 0.22, PI * 0.5 + 0.22, 0.02, 0.2, cut, 0.0035)
		k.fine = true
		k.words("cordura", col * 2.2, "KP-2", dome(PI * 0.5, 0.115, cut, 0.0046), RIGHT, Vector3(0, 0.98, -0.18), 0.013)
		k.fine = false
	else:
		# bare shell: hook-and-loop fields, bungee over the crown, a battery pack on the back with its cable
		for f: Array in [[-PI * 0.5 - 0.3, -PI * 0.5 + 0.3, 0.62, 0.86], [0.35, 1.15, 0.36, 0.72], [PI - 1.15, PI - 0.35, 0.36, 0.72], [PI * 0.5 - 0.3, PI * 0.5 + 0.3, 0.6, 0.86]]:
			on_dome(k, "cordura", Color(0.03, 0.031, 0.034), f[0], f[1], f[2], f[3], cut, 0.0014)
		for s: float in [-1.0, 1.0]:
			var cord := []
			for i in 11:
				var t := i / 10.0
				cord.append(Vector2((0.62 if s > 0.0 else PI - 0.62) if t < 0.5 else (-0.62 if s > 0.0 else PI + 0.62), 0.26 + 0.66 * (1.0 - absf(t - 0.5) * 2.0)))
			_line(k, "rubber", DARK, cord, cut, 0.003, 0.0018)
		var at := dome(PI * 0.5, 0.3, cut, 0.013)
		var tip := Basis(RIGHT, -0.42)
		k.blob("cordura", Color(0.03, 0.031, 0.034), at, Vector3(0.042, 0.027, 0.014), tip, 0.28, 16, 8)
		k.blob("cordura", Color(0.04, 0.041, 0.044), at + tip * Vector3(0, 0.02, 0.002), Vector3(0.044, 0.01, 0.0145), tip, 0.3, 16, 6)
		k.tube("rubber", DARK, PartKit.smooth(PackedVector3Array([at + Vector3(0.035, 0.012, 0), dome(PI * 0.5 - 0.6, 0.6, cut, 0.004), dome(0.3, 0.85, cut, 0.004), dome(-PI * 0.5 + 0.25, 0.72, cut, 0.004), front + Vector3(0.012, 0.024, 0.0)]), 5), 0.0016, 6)
		k.fine = true
		k.words("card", Color(0.35, 0.36, 0.34), "KP-3", at + tip * Vector3(0, 0.0, 0.0146), RIGHT, tip * UP, 0.01)
		k.fine = false


# ---------------------------------------------------------------- clues

const PEN := Color(0.02, 0.035, 0.2)


## Lines of handwriting or type: words of different lengths, not bars.
static func script(k: PartKit, col: Color, at: Transform3D, rows: int, wide: float, pitch: float, seed_: int, hand: bool) -> void:
	k.fine = true
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	for r in rows:
		var x := -wide * 0.5
		var end := wide * 0.5 - (rng.randf() * wide * 0.45 if r % 4 == 3 else rng.randf() * wide * 0.08)
		while x < end:
			var w := minf(rng.randf_range(0.004, 0.013), end - x)
			if hand:
				var pts := PackedVector3Array()
				var n := maxi(3, int(w / 0.0012))
				for i in n + 1:
					pts.append(at * Vector3(x + w * i / n, 0.0003, r * pitch + (0.0009 if i % 2 == 0 else -0.0009) * rng.randf_range(0.5, 1.4)))
				k.tube("card", col, pts, 0.00022, 3, false)
			else:
				k.box("card", col, at * Vector3(x + w * 0.5, 0.0002, r * pitch), Vector3(w, 0.0002, pitch * 0.34), at.basis)
			x += w + 0.0022
	k.fine = false


## A sheet lying nearly flat with a curled corner; `tear` leaves its lower edge ragged.
static func sheet(k: PartKit, col: Color, at: Transform3D, w: float, l: float, curl: float, tear: float, seed_: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var ends := []
	for i in 13:
		ends.append(l * 0.5 - (rng.randf() * tear if tear > 0.0 else 0.0))
	var rows := []
	for j in 7:
		var row := []
		for i in 13:
			var x := -w * 0.5 + w * i / 12.0
			var z := lerpf(-l * 0.5, ends[i], j / 6.0)
			var c := maxf(x / (w * 0.5) - z / (l * 0.5) - 1.0, 0.0)            # the far right corner
			row.append(at * Vector3(x, curl * c * c + 0.0006 * sin(z * 60.0 + x * 25.0), z))
		rows.append(row)
	k.grid("card", col, rows, false, false, func(_p: Vector3) -> Vector3: return UP)
	k.grid("card", col * 0.8, rows, false, false, func(_p: Vector3) -> Vector3: return Vector3.DOWN)


static func document(k: PartKit) -> void:
	for i in 3:
		var at := Transform3D(Basis(UP, -0.4 + i * 0.35), Vector3(i * 0.02, 0.0012 + i * 0.0022, i * 0.012))
		sheet(k, PAPER * (0.82 + i * 0.09), at, 0.14, 0.17, 0.018, 0.022, 7 + i)
		if i < 2:
			continue
		var on := at * Transform3D(Basis(), Vector3(0, 0.0008, 0))
		script(k, DARK, on * Transform3D(Basis(), Vector3(-0.004, 0, -0.045)), 14, 0.112, 0.0072, 3, false)
		k.words("card", DARK, "HARBOUR MASTER", on * Vector3(-0.012, 0.0004, -0.066), at.basis * RIGHT, at.basis * Vector3.FORWARD, 0.0075)
		k.fine = true
		var seal := on * Vector3(0.038, 0.0006, 0.035)                             # a round office stamp, half inked
		for r: float in [0.014, 0.0115]:
			k.annulus("card", Color(0.35, 0.02, 0.03), seal, UP, r - 0.0009, r, 0.0002, 28)
		k.fine = false
		k.words("card", Color(0.35, 0.02, 0.03), "COPY", seal + UP * 0.0003, at.basis * Vector3(0.96, 0, -0.28), at.basis * Vector3(-0.28, 0, -0.96), 0.0062)
		var clip := PackedVector3Array()                                            # paper clip over the top edge
		for p: Vector2 in [Vector2(-0.004, 0.012), Vector2(-0.004, -0.008), Vector2(0.0, -0.011), Vector2(0.004, -0.008), Vector2(0.004, 0.016), Vector2(0.0005, 0.019), Vector2(-0.0025, 0.016), Vector2(-0.0025, -0.004)]:
			clip.append(on * Vector3(-0.04 + p.x, 0.0012, -0.08 + p.y))
		k.tube("metal", STEEL * 1.4, PartKit.smooth(clip, 3), 0.0006, 5)


static func footage(k: PartKit) -> void:
	# a hinged plastic case, open, with the card in its bed
	var clear := Color(0.4, 0.45, 0.5)
	k.chamfer = 0.0012
	k.box("polymer", clear * 0.35, Vector3(0, 0.0025, 0), Vector3(0.054, 0.005, 0.046))
	for s: float in [-1.0, 1.0]:
		k.box("polymer", clear * 0.35, Vector3(s * 0.0262, 0.005, 0), Vector3(0.0016, 0.006, 0.046))
		k.box("polymer", clear * 0.35, Vector3(0, 0.005, s * 0.0222), Vector3(0.054, 0.006, 0.0016))
	k.chamfer = 0.0
	var lean := Basis(RIGHT, -0.5)
	var hinge := Vector3(0, 0.007, -0.0235)
	k.box("glass", Color(0.6, 0.68, 0.75, 0.3), hinge + lean * Vector3(0, 0.022, 0), Vector3(0.054, 0.044, 0.0014), lean)
	for x: float in [-0.017, 0.017]:
		k.cyl("polymer", clear * 0.35, hinge + Vector3(x - 0.004, 0, 0), hinge + Vector3(x + 0.004, 0, 0), 0.0018, -1.0, 8)
	k.plate("polymer", DARK, Vector3(-0.012, 0.0062, -0.016), RIGHT, BACK, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.02, 0.0), Vector2(0.024, 0.004),
		Vector2(0.024, 0.013), Vector2(0.0232, 0.0138), Vector2(0.0232, 0.0165), Vector2(0.024, 0.0172), Vector2(0.024, 0.032), Vector2(0.0, 0.032)]), 0.0021)
	k.fine = true
	for i in 9:
		k.box("polymer", DARK * 3.0, Vector3(-0.0095 + i * 0.0022, 0.0075, -0.0135), Vector3(0.0012, 0.0004, 0.0035))
	k.box("card", Color(0.5, 0.06, 0.03), Vector3(0.0, 0.0074, 0.0005), Vector3(0.021, 0.0004, 0.007))
	k.box("card", PAPER, Vector3(0.0, 0.0074, 0.0095), Vector3(0.021, 0.0004, 0.0105))
	k.words("card", WHITE, "128", Vector3(0.0, 0.0078, 0.0005), RIGHT, Vector3.FORWARD, 0.005)
	k.words("card", PEN, "CAM 4", Vector3(0.0, 0.0078, 0.0078), RIGHT, Vector3.FORWARD, 0.0036)
	k.words("card", PEN, "02:14", Vector3(0.0, 0.0078, 0.0123), RIGHT, Vector3.FORWARD, 0.0036)
	k.fine = false


## A note folded once, standing as a low tent, written by hand on ruled paper.
static func witness(k: PartKit) -> void:
	for s: float in [-1.0, 1.0]:
		var at := Transform3D(Basis(BACK, -s * 0.32), Vector3(s * 0.0285, 0.0098, 0))
		var rows := []
		for j in 5:
			rows.append([at * Vector3(-0.03, 0, -0.045 + j * 0.0225), at * Vector3(0.0, 0.0012 * sin(j * 1.9), -0.045 + j * 0.0225), at * Vector3(0.03, 0.0008 * cos(j * 2.7), -0.045 + j * 0.0225)])
		k.grid("card", PAPER * 1.05, rows, false, false, func(_p: Vector3) -> Vector3: return UP)
		k.grid("card", PAPER * 0.7, rows, false, false, func(_p: Vector3) -> Vector3: return Vector3.DOWN)
		k.fine = true
		for i in 11:
			k.box("card", Color(0.35, 0.42, 0.6), at * Vector3(0, 0.0013, -0.038 + i * 0.0076), Vector3(0.058, 0.0001, 0.0003), at.basis)
		k.fine = false
		script(k, PEN, at * Transform3D(Basis(), Vector3(0, 0.0014, -0.031)), 9 if s > 0.0 else 6, 0.05, 0.0076, 11 + int(s), true)


static func phone(k: PartKit) -> void:
	var b := Basis(UP, 0.3)
	var edge := []
	var face := PackedVector2Array()
	for p: Vector2 in PartKit.window(-0.037, 0.037, -0.077, 0.077, 0.009, 4):
		edge.append(Vector3(p.x, p.y, 0.0014))
	for p: Vector2 in PartKit.window(-0.0348, 0.0348, -0.0748, 0.0748, 0.0075, 4):
		face.append(p)
	k.slab("metal", Color(0.09, 0.095, 0.11), Vector3(0, 0.0042, 0), b * RIGHT, b * BACK, edge, 0.004)
	k.plate("plastic_gloss", Color(0.004, 0.005, 0.009), Vector3(0, 0.0083, 0), b * RIGHT, b * BACK, face, 0.0003)
	k.box("metal", Color(0.12, 0.125, 0.14), b * Vector3(0.0375, 0.0045, -0.02), Vector3(0.0012, 0.003, 0.012), b)
	k.box("metal", Color(0.12, 0.125, 0.14), b * Vector3(0.0375, 0.0045, -0.042), Vector3(0.0012, 0.003, 0.022), b)
	k.fine = true
	var rng := RandomNumberGenerator.new()                 # the glass broke at one corner: rays, and rings between them
	rng.seed = 5
	var hit := Vector2(0.021, 0.052)
	var rays := []
	for i in 13:
		var a := TAU * i / 13.0 + rng.randf_range(-0.15, 0.15)
		var pts := [hit]
		var p := hit
		for j in 6:
			a += rng.randf_range(-0.22, 0.22)
			var q := p + Vector2(cos(a), sin(a)) * rng.randf_range(0.006, 0.02)
			q = q.clamp(Vector2(-0.0345, -0.0745), Vector2(0.0345, 0.0745))
			pts.append(q)
			p = q
		rays.append(pts)
	var crack := func(p: Vector2, q: Vector2, r: float) -> void:
		if p.distance_to(q) > 0.0005:
			k.tube("plastic_gloss", Color(0.3, 0.33, 0.36), PackedVector3Array([b * Vector3(p.x, 0.0084, p.y), b * Vector3(q.x, 0.0084, q.y)]), r, 3, false)
	for i in rays.size():
		for j in 6:
			crack.call(rays[i][j], rays[i][j + 1], 0.0002 if j < 3 else 0.00012)
			if j in [1, 2]:
				crack.call(rays[i][j], rays[(i + 1) % rays.size()][j], 0.00013)
	k.annulus("plastic_gloss", Color(0.02, 0.025, 0.04), b * Vector3(0, 0.0085, -0.068), UP, 0.0, 0.0022, 0.0002, 12)      # front camera
	k.fine = false
