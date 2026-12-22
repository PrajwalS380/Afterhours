class_name BusinessDressing
extends RefCounted
## The things that make each business a working place (D-1584): painted walls with a dado, wiring and switchboards, the
## stock, tools and paperwork of that trade. Everything here is merged into one mesh per business (about five draw
## calls). Nearly all of it hangs on walls or stands against them; FLOOR lists the few floor pieces as boxes, and the
## venue makes those solid on the server too, so nothing here is walked through.
## Wall frame (see `_on`): x along the wall, y up from the floor, z out into the room.

const HX := 6.85                          ## inside faces of the side walls
const HZ := 4.85                          ## …and of the back and front walls
const STEEL := Color(0.42, 0.44, 0.45)
const WOOD := Color(0.34, 0.2, 0.1)
const PAPER := Color(0.78, 0.76, 0.68)
const DADO := {"garage": Color(0.1, 0.2, 0.3), "tea_stall": Color(0.1, 0.33, 0.3), "cafe": Color(0.13, 0.22, 0.17),
	"shop": Color(0.13, 0.15, 0.33), "courier": Color(0.36, 0.24, 0.07), "workshop": Color(0.16, 0.27, 0.2),
	"warehouse": Color(0.2, 0.22, 0.25), "loft": Color(0.25, 0.2, 0.16)}
## Floor pieces per business: [centre, size]. All stand against a wall, clear of every work spot and the guard round.
const FLOOR := {
	"garage": [[Vector3(6.45, 0.45, -0.6), Vector3(0.7, 0.9, 1.4)], [Vector3(-6.55, 1.0, -1.2), Vector3(0.5, 2.0, 2.4)]],
	"tea_stall": [[Vector3(-6.5, 0.9, -1.4), Vector3(0.62, 1.8, 0.7)], [Vector3(6.5, 0.45, -2.2), Vector3(0.6, 0.9, 1.3)]],
	"cafe": [[Vector3(-6.45, 0.45, 0.1), Vector3(0.7, 0.9, 3.9)]],
	"shop": [[Vector3(6.6, 0.95, 0.9), Vector3(0.45, 1.9, 2.6)]],
	"courier": [[Vector3(-6.6, 0.9, 0.2), Vector3(0.45, 1.8, 2.6)], [Vector3(2.4, 0.8, -4.45), Vector3(1.0, 1.6, 0.7)]],
	"workshop": [[Vector3(6.5, 0.8, 0.6), Vector3(0.6, 1.6, 0.9)]],
	"warehouse": [[Vector3(6.5, 0.6, 1.4), Vector3(0.6, 1.2, 0.9)]],
}


## Puts the floor pieces' collision and the merged look into the venue.
static func dress(v: BusinessVenue, batch: GreyboxBatch) -> void:
	for f: Array in FLOOR.get(v.kind, []):
		batch.box("dressing", f[0], f[1], GreyboxBatch.HIDDEN + "timber")
	if not v.is_safehouse():   # the front wall is brick outside only
		var g: Array = v._door_gap()
		var spans := [[-HX, g[0]], [g[1], HX]] if v.kind == "garage" else [[-HX, g[0]], [g[1], 2.4], [6.0, HX]]
		for s: Array in spans:
			batch.box("shell", Vector3((s[0] + s[1]) * 0.5, v.C.CEIL * 0.5, HZ - 0.01), Vector3(s[1] - s[0], v.C.CEIL, 0.03), "plaster", Vector3.ZERO, false)
		if v.kind != "garage":
			batch.box("shell", Vector3(4.2, 0.45, HZ - 0.01), Vector3(3.6, 0.9, 0.03), "plaster", Vector3.ZERO, false)
			batch.box("shell", Vector3(4.2, 3.25, HZ - 0.01), Vector3(3.6, 0.7, 0.03), "plaster", Vector3.ZERO, false)
	var back_door: bool = v.fortify.get("escape_exit", false)
	v._look("biz_dress_%s%s" % [v.kind, "_exit" if back_door else ""], Vector3.ZERO, 0.0, func(k: PartKit) -> void: build(k, v.kind, back_door))


static func build(k: PartKit, kind: String, back_door: bool) -> void:
	if DADO.has(kind) and kind != "loft":
		_dado(k, DADO[kind], back_door, kind == "garage")
	_wiring(k, kind)
	match kind:
		"garage": _garage(k)
		"tea_stall": _tea(k)
		"cafe": _cafe(k)
		"shop": _shop(k)
		"courier": _courier(k)
		"workshop": _workshop(k)
		"warehouse": _warehouse(k)
		_: _safehouse(k)


## Work on a wall: "n" back, "s" front, "w" west, "e" east; `along` is the world x (n, s) or z (w, e).
static func _on(k: PartKit, wall: String, along: float, y: float, build_it: Callable) -> void:
	var xf: Transform3D
	match wall:
		"n": xf = Transform3D(Basis(), Vector3(along, y, -HZ))
		"s": xf = Transform3D(Basis(Vector3.UP, PI), Vector3(along, y, HZ - 0.03))
		"w": xf = Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-HX, y, along))
		_: xf = Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(HX, y, along))
	k.push(xf)
	build_it.call()
	k.pop()


# ---------------------------------------------------------------- shared

## Gloss paint to chest height with a darker line on top (what every shop wall in the city has).
static func _dado(k: PartKit, col: Color, back_door: bool, garage: bool) -> void:
	var runs := [["n", -HX, HX], ["e", -HZ, HZ]]
	if back_door:
		runs.append_array([["w", -HZ, 2.0], ["w", 3.2, HZ]])
	else:
		runs.append(["w", -HZ, HZ])
	runs.append_array([["s", -HX, -3.6], ["s", 1.2, HX]] if garage else [["s", -HX, -1.4], ["s", 1.4, 2.4], ["s", 6.0, HX]])
	for r: Array in runs:
		var w: float = r[2] - r[1]
		_on(k, r[0], (r[1] + r[2]) * 0.5, 0.0, func() -> void:
			k.box("paint", col, Vector3(0, 0.62, 0.004), Vector3(w, 1.0, 0.006))
			k.box("paint", col.darkened(0.5), Vector3(0, 1.14, 0.005), Vector3(w, 0.035, 0.008))
			k.box("wood", WOOD.darkened(0.5), Vector3(0, 0.06, 0.012), Vector3(w, 0.12, 0.022)))


## Surface conduit round the room, a switchboard by the door, an extinguisher and a fuse box.
static func _wiring(k: PartKit, kind: String) -> void:
	var grey := Color(0.55, 0.55, 0.52)
	for w: Array in [["n", HX], ["e", HZ], ["w", HZ]]:
		_on(k, w[0], 0.0, 3.3, func() -> void:
			var h: float = w[1]
			k.cyl("plastic", grey, Vector3(-h, 0, 0.02), Vector3(h, 0, 0.02), 0.012, -1.0, 8, false)
			for i in int(h * 2.0 / 0.9):
				k.box("metal", STEEL, Vector3(-h + 0.4 + i * 0.9, 0, 0.018), Vector3(0.03, 0.05, 0.03)))
	_on(k, "s", 1.95 if kind != "garage" else 1.7, 0.0, func() -> void: RoomParts.build(k, "switch"))
	_on(k, "e", 4.2, 1.7, func() -> void:   # the fuse box
		k.box("paint_matte", Color(0.4, 0.42, 0.42), Vector3(0, 0, 0.06), Vector3(0.36, 0.5, 0.12))
		k.box("paint_matte", Color(0.34, 0.36, 0.36), Vector3(0, 0, 0.122), Vector3(0.31, 0.45, 0.006))
		k.cyl("metal", STEEL, Vector3(0.12, 0, 0.125), Vector3(0.12, 0, 0.145), 0.014, -1.0, 10)
		k.box("paint_matte", Color(0.75, 0.6, 0.06), Vector3(0, 0.12, 0.127), Vector3(0.09, 0.09, 0.003), Basis(Vector3.BACK, PI * 0.25))
		k.cyl("plastic", grey, Vector3(0, 0.25, 0.03), Vector3(0, 1.6, 0.03), 0.014, -1.0, 8, false))
	_on(k, "s", -1.75 if kind != "garage" else -3.95, 0.95, func() -> void:   # the extinguisher and its sign
		k.cyl("paint", Color(0.5, 0.04, 0.03), Vector3(0, 0, 0.1), Vector3(0, 0.42, 0.1), 0.075, -1.0, 16)
		k.cyl("paint", Color(0.5, 0.04, 0.03), Vector3(0, 0.42, 0.1), Vector3(0, 0.49, 0.1), 0.075, 0.03, 16)
		k.box("metal", Color(0.07, 0.07, 0.07), Vector3(0, 0.53, 0.12), Vector3(0.03, 0.07, 0.13))
		k.box("paint_matte", PAPER, Vector3(0, 0.2, 0.176), Vector3(0.09, 0.13, 0.004))
		k.box("paint_matte", Color(0.5, 0.05, 0.04), Vector3(0, 0.85, 0.008), Vector3(0.18, 0.18, 0.01)))


## A framed picture: a plain painted scene (hills, a sun, water), never a person or a brand.
static func _picture(k: PartKit, w: float, h: float, seed_v: int) -> void:
	var sky := Color.from_hsv(fposmod(seed_v * 0.31, 1.0), 0.35, 0.6)
	k.box("wood", WOOD.darkened(0.3), Vector3(0, 0, 0.012), Vector3(w + 0.07, h + 0.07, 0.024))
	k.box("paint_matte", PAPER, Vector3(0, 0, 0.025), Vector3(w, h, 0.004))
	k.box("paint_matte", sky, Vector3(0, 0, 0.028), Vector3(w - 0.08, h - 0.08, 0.003))
	k.cyl("paint_matte", Color(0.85, 0.65, 0.3), Vector3(w * 0.15, h * 0.16, 0.029), Vector3(w * 0.15, h * 0.16, 0.032), h * 0.09, -1.0, 16)
	for i in 3:
		k.box("paint_matte", sky.darkened(0.35 + i * 0.18), Vector3(0, -h * (0.08 + i * 0.12), 0.031 + i * 0.001), Vector3(w - 0.08, h * 0.12, 0.002))


## A paper notice with ruled lines, pinned or taped.
static func _notice(k: PartKit, at: Vector3, w: float, h: float, col := PAPER) -> void:
	k.box("paint_matte", col, at, Vector3(w, h, 0.003), Basis(Vector3.BACK, sin(at.x * 9.0) * 0.03))
	for i in int(h / 0.045) - 1:
		k.box("paint_matte", Color(0.16, 0.17, 0.2), at + Vector3(-w * 0.05, h * 0.5 - 0.045 * (i + 1), 0.002), Vector3(w * (0.75 - 0.2 * float(i % 3 == 2)), 0.008, 0.002))


## A wall shelf of `n` tiers with things on it: `fill.call(tier, x)` draws one thing at x on the shelf's top.
static func _shelves(k: PartKit, w: float, n: int, gap: float, deep: float, step: float, metal: bool, fill: Callable) -> void:
	for t in n:
		var y := t * gap
		k.box("metal" if metal else "wood", STEEL if metal else WOOD, Vector3(0, y, deep * 0.5), Vector3(w, 0.025, deep))
		k.box("metal" if metal else "wood", (STEEL if metal else WOOD).darkened(0.3), Vector3(0, y - 0.012, deep), Vector3(w, 0.04, 0.012))
		for x: float in [-w * 0.42, w * 0.42]:
			k.box("metal", STEEL.darkened(0.3), Vector3(x, y - 0.09, 0.012), Vector3(0.025, 0.18, 0.012))
			k.box("metal", STEEL.darkened(0.3), Vector3(x, y - 0.1, deep * 0.45), Vector3(0.018, 0.018, deep), Basis(Vector3.RIGHT, -0.55))
		var i := 0
		var x := -w * 0.5 + step * 0.6
		while x < w * 0.5 - step * 0.4:
			k.push(Transform3D(Basis(), Vector3(x, y + 0.013, deep * 0.5)))
			fill.call(t, i)
			k.pop()
			x += step
			i += 1


static func _jar(k: PartKit, r: float, h: float, inside: Color, lid := Color(0.45, 0.06, 0.05)) -> void:
	k.cyl("paint", inside, Vector3.ZERO, Vector3(0, h * 0.86, 0), r, -1.0, 14)
	k.cyl("plastic", lid, Vector3(0, h * 0.86, 0), Vector3(0, h, 0), r * 0.92, -1.0, 14)


static func _carton(k: PartKit, s: Vector3, col: Color) -> void:
	k.box("paint_matte", col, Vector3(0, s.y * 0.5, 0), s)
	k.box("paint_matte", PAPER, Vector3(0, s.y * 0.55, s.z * 0.5 + 0.001), Vector3(s.x * 0.7, s.y * 0.4, 0.002))
	k.box("paint_matte", col.darkened(0.5), Vector3(0, s.y * 0.6, s.z * 0.5 + 0.003), Vector3(s.x * 0.5, s.y * 0.1, 0.002))


## A gas cylinder: a welded body on a foot ring, a collar and a valve.
static func _gas(k: PartKit, at: Vector3, col: Color, h := 0.62, r := 0.16) -> void:
	k.cyl("paint", col.darkened(0.4), at, at + Vector3(0, 0.06, 0), r * 0.85, -1.0, 16, false)
	k.cyl("paint", col, at + Vector3(0, 0.05, 0), at + Vector3(0, 0.12, 0), r * 0.8, r, 18)
	k.cyl("paint", col, at + Vector3(0, 0.12, 0), at + Vector3(0, h - 0.1, 0), r, -1.0, 18, false)
	k.cyl("paint", col, at + Vector3(0, h - 0.1, 0), at + Vector3(0, h, 0), r, r * 0.35, 18)
	k.cyl("metal", Color(0.4, 0.32, 0.12), at + Vector3(0, h, 0), at + Vector3(0, h + 0.09, 0), 0.025, -1.0, 8)
	k.torus("paint", col.darkened(0.2), at + Vector3(0, h + 0.05, 0), Vector3.UP, r * 0.55, 0.012, 16, 6)


## A round air duct along x with joints and hangers, `z` across, at height `y`.
static func _duct(k: PartKit, x0: float, x1: float, y: float, z: float, r: float) -> void:
	k.cyl("metal", Color(0.42, 0.44, 0.45), Vector3(x0, y, z), Vector3(x1, y, z), r, -1.0, 20)
	var x := x0
	while x <= x1:
		k.cyl("metal", Color(0.36, 0.38, 0.39), Vector3(x - 0.02, y, z), Vector3(x + 0.02, y, z), r * 1.05, -1.0, 20)
		k.box("metal", STEEL.darkened(0.4), Vector3(x + 0.3, (y + 3.6) * 0.5 + r * 0.5, z), Vector3(0.02, 3.6 - y - r, 0.004))
		x += 1.4


## Painted lines on the floor (a bay, a walkway).
static func _line(k: PartKit, a: Vector3, b: Vector3, w := 0.08, col := Color(0.6, 0.45, 0.05)) -> void:
	var mid := (a + b) * 0.5 + Vector3(0, 0.004, 0)
	k.box("paint_matte", col, mid, Vector3(absf(b.x - a.x) + w, 0.003, absf(b.z - a.z) + w))


# ---------------------------------------------------------------- the trades

static func _garage(k: PartKit) -> void:
	for z: float in [-2.2, 3.4]:                                    # the bay
		_line(k, Vector3(-3.7, 0, z), Vector3(-0.3, 0, z))
	for x: float in [-3.7, -0.3]:
		_line(k, Vector3(x, 0, -2.2), Vector3(x, 0, 3.4))
	_on(k, "w", -1.2, 0.0, func() -> void:                          # the parts rack: bins and boxed spares
		for x: float in [-1.18, 0.0, 1.18]:
			for z: float in [0.06, 0.48]:
				k.box("metal", STEEL, Vector3(x, 1.0, z), Vector3(0.04, 2.0, 0.04))
		for t in 5:
			k.box("metal", STEEL.darkened(0.15), Vector3(0, 0.14 + t * 0.44, 0.27), Vector3(2.4, 0.025, 0.46))
			for i in 7:
				k.push(Transform3D(Basis(), Vector3(-1.02 + i * 0.34, 0.155 + t * 0.44, 0.28)))
				if (t + i) % 3 == 0:
					_carton(k, Vector3(0.28, 0.2 + 0.03 * (i % 3), 0.32), [Color(0.1, 0.18, 0.35), Color(0.45, 0.3, 0.08), Color(0.32, 0.23, 0.14)][(t + i * 2) % 3])
				elif (t + i) % 3 == 1:                               # an open parts bin with bolts in it
					k.box("plastic", Color(0.08, 0.2, 0.42), Vector3(0, 0.07, 0), Vector3(0.28, 0.14, 0.34))
					k.box("metal", STEEL.darkened(0.45), Vector3(0, 0.142, 0.0), Vector3(0.24, 0.006, 0.3))
				else:                                                # oil cans
					for c: float in [-0.07, 0.07]:
						k.cyl("paint", Color(0.55, 0.42, 0.06) if t % 2 else Color(0.08, 0.26, 0.16), Vector3(c, 0, 0.02), Vector3(c, 0.24, 0.02), 0.06, -1.0, 14)
						k.cyl("metal_bright", STEEL, Vector3(c, 0.24, 0.02), Vector3(c, 0.25, 0.02), 0.058, -1.0, 14)
				k.pop())
	for i in 4:                                                     # spare tyres on pegs, high on the west wall
		_on(k, "w", -3.9 if i == 0 else 0.9 + i * 0.8, 2.3, func() -> void:
			k.torus("rubber", Color(0.03, 0.03, 0.032), Vector3(0, 0, 0.12), Vector3.BACK, 0.24, 0.085, 28, 10)
			k.cyl("metal", STEEL, Vector3(0, 0.14, 0), Vector3(0, 0.14, 0.24), 0.016, -1.0, 8))
	_on(k, "n", -0.9, 0.0, func() -> void:                          # fan belts, hoses and exhaust pipes on hooks
		k.box("wood", WOOD, Vector3(0, 2.35, 0.02), Vector3(2.2, 0.09, 0.04))
		for i in 8:
			var x := -0.98 + i * 0.28
			k.cyl("metal", STEEL, Vector3(x, 2.35, 0.03), Vector3(x, 2.35, 0.12), 0.007, -1.0, 6)
			var r := 0.1 + 0.018 * (i % 4)
			k.torus("rubber", Color(0.03, 0.03, 0.03), Vector3(x, 2.35 - r * 1.35, 0.07), Vector3.BACK, r, 0.009, 22, 6))
	_on(k, "s", 4.2, 0.0, func() -> void: RoomParts.build(k, "clock"))
	_on(k, "n", -4.6, 0.0, func() -> void:
		RoomParts.build(k, "calendar")
		_notice(k, Vector3(0.7, 1.75, 0.01), 0.3, 0.42)
		_notice(k, Vector3(1.05, 1.7, 0.01), 0.24, 0.32, Color(0.7, 0.66, 0.4)))
	_on(k, "e", -0.6, 0.0, func() -> void:                          # the air compressor with its reel above
		k.cyl("paint", Color(0.1, 0.22, 0.36), Vector3(-0.55, 0.36, 0.36), Vector3(0.55, 0.36, 0.36), 0.22, -1.0, 22)
		for e: float in [-1.0, 1.0]:
			k.cyl("paint", Color(0.1, 0.22, 0.36), Vector3(e * 0.55, 0.36, 0.36), Vector3(e * 0.63, 0.36, 0.36), 0.22, 0.12, 22)
			k.cyl("rubber", Color(0.04, 0.04, 0.04), Vector3(e * 0.4, 0.09, 0.12), Vector3(e * 0.4, 0.09, 0.18), 0.09, -1.0, 16)
			k.box("metal", STEEL.darkened(0.4), Vector3(e * 0.4, 0.1, 0.52), Vector3(0.05, 0.2, 0.04))
		k.box("metal", STEEL.darkened(0.35), Vector3(0, 0.6, 0.36), Vector3(0.95, 0.03, 0.3))
		k.cyl("metal", STEEL.darkened(0.2), Vector3(-0.35, 0.74, 0.36), Vector3(0.0, 0.74, 0.36), 0.11, -1.0, 18)   # motor
		for i in 7:
			k.box("metal", STEEL.darkened(0.1), Vector3(0.28, 0.64 + i * 0.03, 0.36), Vector3(0.2, 0.012, 0.2))      # finned head
		k.torus("rubber", Color(0.03, 0.03, 0.03), Vector3(0.08, 0.74, 0.36), Vector3.RIGHT, 0.12, 0.012, 20, 6)
		k.cyl("paint_matte", PAPER, Vector3(0.45, 0.66, 0.5), Vector3(0.45, 0.66, 0.53), 0.04, -1.0, 14)
		k.cyl("paint", Color(0.55, 0.3, 0.05), Vector3(0, 1.9, 0.02), Vector3(0, 1.9, 0.2), 0.05, -1.0, 12)          # hose reel
		for i in 4:
			k.torus("rubber", Color(0.5, 0.3, 0.04), Vector3(0, 1.9, 0.06 + i * 0.035), Vector3.BACK, 0.2 + 0.01 * (i % 2), 0.018, 26, 8)
		k.cyl("rubber", Color(0.5, 0.3, 0.04), Vector3(0.2, 1.9, 0.1), Vector3(0.24, 0.8, 0.2), 0.014, -1.0, 8, false))
	_on(k, "e", 1.9, 1.75, func() -> void:                          # plain practice plates and a price board
		k.box("paint_matte", Color(0.05, 0.1, 0.09), Vector3(0, 0.2, 0.015), Vector3(1.3, 0.9, 0.03))
		k.box("wood", WOOD, Vector3(0, 0.67, 0.02), Vector3(1.38, 0.05, 0.05))
		k.box("wood", WOOD, Vector3(0, -0.27, 0.03), Vector3(1.38, 0.05, 0.08))
		for i in 6:
			k.box("paint_matte", PAPER.darkened(0.15), Vector3(-0.22, 0.52 - i * 0.13, 0.032), Vector3(0.55 - 0.12 * (i % 3), 0.03, 0.002))
			k.box("paint_matte", Color(0.7, 0.62, 0.3), Vector3(0.42, 0.52 - i * 0.13, 0.032), Vector3(0.2, 0.03, 0.002)))
	k.cyl("metal", STEEL.darkened(0.2), Vector3(-3.6, 3.1, 4.55), Vector3(1.2, 3.1, 4.55), 0.2, -1.0, 24)                 # the rolled door
	for e: float in [-3.64, 1.24]:
		k.box("metal", STEEL.darkened(0.4), Vector3(e, 3.1, 4.6), Vector3(0.05, 0.5, 0.5))


static func _tea(k: PartKit) -> void:
	_on(k, "w", -1.4, 0.0, func() -> void:                          # the cold-drinks fridge, glass door and rows of bottles
		k.box("paint", Color(0.09, 0.3, 0.3), Vector3(0, 0.9, 0.29), Vector3(0.68, 1.8, 0.56))
		k.box("paint_matte", Color(0.5, 0.56, 0.56), Vector3(0, 0.86, 0.575), Vector3(0.58, 1.34, 0.01))
		for t in 5:
			k.box("metal", STEEL, Vector3(0, 0.26 + t * 0.26, 0.59), Vector3(0.58, 0.012, 0.03))
			for i in 7:
				var c: Color = [Color(0.45, 0.2, 0.03), Color(0.1, 0.35, 0.12), Color(0.5, 0.36, 0.05), Color(0.2, 0.32, 0.4)][(t + i / 3) % 4]
				k.cyl("paint", c, Vector3(-0.24 + i * 0.08, 0.27 + t * 0.26, 0.6), Vector3(-0.24 + i * 0.08, 0.41 + t * 0.26, 0.6), 0.028, -1.0, 10)
				k.cyl("paint", c, Vector3(-0.24 + i * 0.08, 0.41 + t * 0.26, 0.6), Vector3(-0.24 + i * 0.08, 0.47 + t * 0.26, 0.6), 0.026, 0.012, 10)
		k.box("paint_matte", PAPER, Vector3(0, 1.66, 0.576), Vector3(0.58, 0.18, 0.01))
		k.cyl("metal_bright", STEEL, Vector3(0.3, 0.7, 0.62), Vector3(0.3, 1.1, 0.62), 0.012, -1.0, 8))
	_on(k, "n", 3.9, 1.55, func() -> void:                          # biscuit and tea jars
		_shelves(k, 2.6, 3, 0.42, 0.24, 0.21, false, func(t: int, i: int) -> void:
			_jar(k, 0.075, 0.24, [Color(0.35, 0.2, 0.08), Color(0.5, 0.36, 0.16), Color(0.14, 0.06, 0.03), Color(0.55, 0.45, 0.2)][(t * 2 + i) % 4],
				[Color(0.45, 0.06, 0.05), Color(0.08, 0.2, 0.4)][t % 2])))
	_on(k, "e", -2.2, 0.0, func() -> void:                          # bottle crates and gas for the burners
		for c in 3:
			var o := Vector3(-0.35, c * 0.28, 0.3)
			var col: Color = [Color(0.5, 0.3, 0.04), Color(0.08, 0.2, 0.4), Color(0.1, 0.3, 0.14)][c]
			for s: float in [-1.0, 1.0]:
				k.box("plastic", col, o + Vector3(s * 0.22, 0.13, 0), Vector3(0.02, 0.26, 0.46))
				k.box("plastic", col, o + Vector3(0, 0.07, s * 0.22), Vector3(0.44, 0.1, 0.02))
				k.box("plastic", col, o + Vector3(0, 0.235, s * 0.22), Vector3(0.44, 0.05, 0.02))
			for i in 9:
				k.cyl("paint", Color(0.09, 0.16, 0.08), o + Vector3(-0.13 + (i % 3) * 0.13, 0, -0.13 + (i / 3) * 0.13), o + Vector3(-0.13 + (i % 3) * 0.13, 0.24, -0.13 + (i / 3) * 0.13), 0.034, 0.014, 8)
		_gas(k, Vector3(0.12, 0, 0.26), Color(0.42, 0.13, 0.06))
		_gas(k, Vector3(0.48, 0, 0.26), Color(0.42, 0.13, 0.06)))
	for p: Array in [["w", 0.2, 1], ["w", 1.5, 2], ["e", 0.4, 3], ["e", 1.7, 4]]:
		_on(k, p[0], p[1], 2.05, func() -> void: _picture(k, 0.8 if p[2] % 2 else 0.6, 0.55, p[2]))
	_on(k, "e", 3.0, 0.0, func() -> void: RoomParts.build(k, "calendar"))
	_on(k, "s", -4.2, 1.9, func() -> void:                           # the price list by the door
		k.box("paint_matte", Color(0.05, 0.12, 0.1), Vector3(0, 0, 0.015), Vector3(1.7, 1.1, 0.03))
		for i in 7:
			k.box("paint_matte", Color(0.72, 0.65, 0.4), Vector3(-0.25, 0.42 - i * 0.14, 0.032), Vector3(0.8 - 0.14 * (i % 3), 0.04, 0.002))
			k.box("paint_matte", PAPER, Vector3(0.6, 0.42 - i * 0.14, 0.032), Vector3(0.22, 0.04, 0.002)))
	for at: Vector3 in [Vector3(-3.0, 2.95, 0.3), Vector3(2.0, 2.95, 0.3)]:
		k.push(Transform3D(Basis(), at + Vector3(0, 0.3, 0)))
		RoomParts.build(k, "fan")
		k.pop()


static func _cafe(k: PartKit) -> void:
	_on(k, "w", 0.1, 0.0, func() -> void:                           # a long padded bench with buttons
		k.box("wood", WOOD.darkened(0.35), Vector3(0, 0.2, 0.33), Vector3(3.9, 0.4, 0.6))
		for i in 6:
			var x := -1.625 + i * 0.65
			k.box("fabric", Color(0.09, 0.2, 0.16), Vector3(x, 0.45, 0.35), Vector3(0.63, 0.11, 0.62))
			k.box("fabric", Color(0.1, 0.22, 0.17), Vector3(x, 0.74, 0.1), Vector3(0.63, 0.46, 0.12))
			for b: Vector2 in [Vector2(-0.15, 0.1), Vector2(0.15, 0.1), Vector2(0.0, -0.04)]:
				k.blob("metal", Color(0.45, 0.34, 0.14), Vector3(x + b.x, 0.74 + b.y, 0.162), Vector3(0.014, 0.014, 0.006), Basis(), 0.5, 8, 4)
		k.box("wood", WOOD, Vector3(0, 0.99, 0.1), Vector3(3.95, 0.04, 0.2)))
	for i in 5:                                                      # pictures over the bench
		_on(k, "w", -1.7 + i * 0.88, 1.95 + 0.12 * (i % 2), func() -> void: _picture(k, 0.62 - 0.16 * (i % 2), 0.5 + 0.14 * (i % 3), i + 5))
	_on(k, "n", 6.0, 1.5, func() -> void:                            # cups, beans and plants
		_shelves(k, 1.5, 3, 0.4, 0.26, 0.19, false, func(t: int, i: int) -> void:
			if t == 0:
				for y in 2:                                            # stacked cups
					k.cyl("paint", Color(0.72, 0.7, 0.64), Vector3(0, y * 0.07, 0), Vector3(0, y * 0.07 + 0.08, 0), 0.035, 0.05, 14)
			elif t == 1:
				_jar(k, 0.07, 0.25, Color(0.09, 0.045, 0.02), Color(0.3, 0.2, 0.1))
			elif i % 3 == 1:
				_plant(k, 0.09, 0.32, i)
			else:
				k.box("paint_matte", [Color(0.25, 0.1, 0.06), Color(0.1, 0.18, 0.15), Color(0.4, 0.3, 0.14)][i % 3], Vector3(0, 0.13, 0), Vector3(0.13, 0.26, 0.09))))
	_on(k, "e", -2.6, 1.9, func() -> void: _picture(k, 1.2, 0.8, 12))
	_on(k, "e", 2.6, 0.0, func() -> void: RoomParts.build(k, "clock"))
	for at: Vector3 in [Vector3(-6.4, 0, -4.4), Vector3(-6.4, 0, 4.4)]:   # tall plants in the corners
		k.push(Transform3D(Basis(), at))
		k.cyl("paint_matte", Color(0.35, 0.16, 0.08), Vector3.ZERO, Vector3(0, 0.4, 0), 0.15, 0.21, 18)
		k.torus("paint_matte", Color(0.38, 0.18, 0.09), Vector3(0, 0.4, 0), Vector3.UP, 0.21, 0.02, 18, 6)
		k.push(Transform3D(Basis(), Vector3(0, 0.36, 0)))
		_plant(k, 0.0, 1.25, int(at.z))
		k.pop()
		k.pop()


## Leaves on stalks from a small pot (no pot when `pot` is 0), `h` tall.
static func _plant(k: PartKit, pot: float, h: float, seed_v: int) -> void:
	if pot > 0.0:
		k.cyl("paint_matte", Color(0.36, 0.17, 0.09), Vector3.ZERO, Vector3(0, pot * 1.2, 0), pot * 0.7, pot, 14)
	var n := 14 if h > 0.8 else 9
	for i in n:
		var a := i * 2.4 + seed_v
		var lean := 0.25 + 0.5 * fposmod(i * 0.37, 1.0)
		var top := Vector3(cos(a) * h * lean * 0.42, h * (0.55 + 0.45 * fposmod(i * 0.61, 1.0)), sin(a) * h * lean * 0.42)
		k.cyl("paint_matte", Color(0.08, 0.2, 0.06), Vector3(0, pot, 0), top, h * 0.008, -1.0, 5, false)
		k.blob("paint", Color(0.05, 0.17 + 0.05 * (i % 3), 0.05), top, Vector3(h * 0.045, h * 0.006, h * 0.12), Basis(Vector3.UP, -a + PI * 0.5) * Basis(Vector3.RIGHT, 0.45), 1.0, 8, 4)


static func _shop(k: PartKit) -> void:
	_on(k, "e", 0.9, 0.0, func() -> void:                           # shelves of folded cloth, colour by colour
		k.box("wood", WOOD, Vector3(0, 0.95, 0.02), Vector3(2.6, 1.9, 0.03))
		for x: float in [-1.29, -0.43, 0.43, 1.29]:
			k.box("wood", WOOD.lightened(0.06), Vector3(x, 0.95, 0.22), Vector3(0.03, 1.9, 0.42))
		for t in 6:
			k.box("wood", WOOD.lightened(0.06), Vector3(0, 0.05 + t * 0.365, 0.22), Vector3(2.6, 0.025, 0.42))
			if t == 5:
				continue
			for b in 3:
				for s: float in [-0.2, 0.2]:
					var hue := fposmod((t * 3 + b) * 0.13 + (0.04 if s > 0.0 else 0.0), 1.0)
					for i in 5 + (t + b) % 3:
						k.box("fabric", Color.from_hsv(hue, 0.6, 0.2 + 0.06 * (i % 3)), Vector3(-0.86 + b * 0.86 + s, 0.085 + t * 0.365 + i * 0.038, 0.23 + 0.006 * (i % 2)), Vector3(0.34, 0.034, 0.34)))
	_on(k, "w", 1.9, 0.0, func() -> void:                           # lengths of cloth hung from a high rail
		k.cyl("metal", Color(0.45, 0.34, 0.14), Vector3(-1.3, 2.7, 0.14), Vector3(1.3, 2.7, 0.14), 0.018, -1.0, 10)
		for i in 7:
			var x := -1.08 + i * 0.36
			var col := Color.from_hsv([0.62, 0.08, 0.38, 0.14, 0.78, 0.5, 0.95][i], 0.65, 0.34)
			for f in 5:                                                # folds
				k.cyl("fabric", col.darkened(0.12 * (f % 2)), Vector3(x - 0.12 + f * 0.06, 2.72, 0.14 + 0.014 * (f % 2)), Vector3(x - 0.12 + f * 0.06, 0.75 + 0.1 * (i % 3), 0.14 + 0.014 * (f % 2)), 0.036, 0.04, 8)
			k.box("paint", Color(0.6, 0.45, 0.16), Vector3(x, 0.83 + 0.1 * (i % 3), 0.16), Vector3(0.32, 0.05, 0.085)))
	_on(k, "n", 5.2, 1.4, func() -> void:                            # bolts of cloth standing on a shelf
		_shelves(k, 2.6, 2, 0.75, 0.32, 0.17, false, func(t: int, i: int) -> void:
			var c := Color.from_hsv(fposmod(0.08 + (t * 5 + i) * 0.11, 1.0), 0.6, 0.32)
			k.cyl("fabric", c, Vector3.ZERO, Vector3(0, 0.52, 0), 0.07, -1.0, 14)
			k.cyl("paint_matte", Color(0.4, 0.3, 0.2), Vector3(0, 0.52, 0), Vector3(0, 0.56, 0), 0.022, -1.0, 10)))
	k.box("fabric", Color(0.2, 0.07, 0.1), Vector3(-1.0, 0.008, 1.6), Vector3(2.6, 0.012, 1.8))                                 # a rug
	k.box("fabric", Color(0.5, 0.38, 0.18), Vector3(-1.0, 0.011, 1.6), Vector3(2.36, 0.012, 1.56))
	k.box("fabric", Color(0.14, 0.09, 0.2), Vector3(-1.0, 0.014, 1.6), Vector3(2.24, 0.012, 1.44))
	for i in 7:
		k.box("fabric", Color(0.5, 0.38, 0.18), Vector3(-1.9 + i * 0.3, 0.0175, 1.6), Vector3(0.16, 0.01, 0.16), Basis(Vector3.UP, PI * 0.25))
	_on(k, "s", -4.2, 1.9, func() -> void: _picture(k, 1.4, 0.8, 9))


static func _courier(k: PartKit) -> void:
	_on(k, "w", 0.2, 0.0, func() -> void:                           # pigeonholes with letters and packets
		k.box("wood", WOOD, Vector3(0, 0.9, 0.02), Vector3(2.6, 1.8, 0.03))
		for i in 9:
			k.box("wood", WOOD.lightened(0.08), Vector3(-1.29 + i * 0.3225, 0.9, 0.22), Vector3(0.02, 1.8, 0.42))
		for t in 7:
			k.box("wood", WOOD.lightened(0.08), Vector3(0, 0.02 + t * 0.295, 0.22), Vector3(2.6, 0.02, 0.42))
			for i in 8:
				if t == 6 or (t * 5 + i * 3) % 7 == 0:
					continue
				var c := Vector3(-1.13 + i * 0.3225, 0.03 + t * 0.295, 0.24)
				var h := 0.05 + 0.045 * ((t + i) % 4)
				k.box("paint_matte", [PAPER, Color(0.4, 0.28, 0.15), Color(0.5, 0.42, 0.2)][(t + i) % 3], c + Vector3(0, h * 0.5, 0), Vector3(0.24, h, 0.32))
				k.box("paint_matte", PAPER.darkened(0.1), c + Vector3(0.0, -0.012, 0.193), Vector3(0.1, 0.022, 0.004)))
	_on(k, "w", 0.2, 2.45, func() -> void: _city_map(k, 2.4, 0.95))
	_on(k, "n", 2.4, 0.0, func() -> void:                           # a wire roll cage of parcels
		for x: float in [-0.48, 0.48]:
			for z: float in [0.08, 0.72]:
				k.cyl("metal", STEEL, Vector3(x, 0.12, z), Vector3(x, 1.6, z), 0.016, -1.0, 8)
				k.cyl("rubber", Color(0.05, 0.05, 0.05), Vector3(x, 0.05, z - 0.015), Vector3(x, 0.05, z + 0.015), 0.05, -1.0, 12)
			for i in 7:
				k.cyl("metal", STEEL, Vector3(x, 0.3 + i * 0.2, 0.08), Vector3(x, 0.3 + i * 0.2, 0.72), 0.006, -1.0, 5, false)
		k.box("metal", STEEL, Vector3(0, 0.13, 0.4), Vector3(0.98, 0.03, 0.66))
		for i in 8:
			BusinessParts.parcel(k, Vector3(-0.23 + (i % 2) * 0.46, 0.15 + (i / 2) * 0.33, 0.4), Vector3(0.42, 0.3, 0.5), 0.04 * (i % 3 - 1), i + 3))
	_on(k, "n", 5.0, 1.75, func() -> void:                           # the day's board with slips
		k.box("wood", WOOD, Vector3(0, 0.1, 0.012), Vector3(2.3, 1.2, 0.02))
		k.box("paint_matte", Color(0.75, 0.76, 0.76), Vector3(0, 0.1, 0.024), Vector3(2.2, 1.1, 0.008))
		for i in 5:
			k.box("paint_matte", Color(0.2, 0.22, 0.26), Vector3(-1.1 + i * 0.55, 0.1, 0.03), Vector3(0.008, 1.1, 0.002))
		for i in 13:
			_notice(k, Vector3(-0.82 + (i % 4) * 0.55, 0.48 - (i / 4) * 0.27, 0.032), 0.3, 0.2, [PAPER, Color(0.7, 0.6, 0.25), Color(0.45, 0.6, 0.6)][i % 3]))
	_on(k, "e", -3.0, 1.9, func() -> void:                           # helmets on hooks
		k.box("wood", WOOD, Vector3(0, 0, 0.02), Vector3(1.8, 0.1, 0.04))
		for i in 4:
			var x := -0.66 + i * 0.44
			k.blob("paint", [Color(0.5, 0.3, 0.04), Color(0.07, 0.16, 0.36), Color(0.42, 0.44, 0.44), Color(0.05, 0.05, 0.05)][i], Vector3(x, -0.16, 0.16), Vector3(0.13, 0.13, 0.15), Basis(), 1.0, 18, 10)
			k.box("plastic", Color(0.02, 0.025, 0.03), Vector3(x, -0.18, 0.285), Vector3(0.19, 0.09, 0.05)))
	_line(k, Vector3(5.2, 0, -2.4), Vector3(5.2, 0, 2.4), 0.07)
	for z: float in [-2.4, -0.75, 0.75, 2.4]:
		_line(k, Vector3(5.2, 0, z), Vector3(6.8, 0, z), 0.07)


## A painted plan of made-up streets, a river and pins.
static func _city_map(k: PartKit, w: float, h: float) -> void:
	k.box("wood", WOOD, Vector3(0, 0, 0.012), Vector3(w + 0.08, h + 0.08, 0.024))
	k.box("paint_matte", Color(0.62, 0.62, 0.52), Vector3(0, 0, 0.026), Vector3(w, h, 0.004))
	for i in 9:
		k.box("paint_matte", PAPER.lightened(0.3), Vector3(-w * 0.45 + i * w * 0.11, 0, 0.029), Vector3(0.018 if i % 3 else 0.035, h * 0.96, 0.002))
	for i in 5:
		k.box("paint_matte", PAPER.lightened(0.3), Vector3(0, -h * 0.4 + i * h * 0.2, 0.0295), Vector3(w * 0.97, 0.018 if i % 2 else 0.032, 0.002))
	k.box("paint_matte", Color(0.2, 0.36, 0.45), Vector3(w * 0.12, 0, 0.031), Vector3(0.1, h * 1.02, 0.002), Basis(Vector3.BACK, 0.35))
	k.box("paint_matte", Color(0.25, 0.38, 0.2), Vector3(-w * 0.25, h * 0.2, 0.031), Vector3(w * 0.14, h * 0.24, 0.002))
	for i in 9:
		k.blob("plastic", [Color(0.55, 0.06, 0.05), Color(0.06, 0.2, 0.5), Color(0.6, 0.5, 0.05)][i % 3], Vector3(w * (fposmod(i * 0.37, 0.9) - 0.45), h * (fposmod(i * 0.53, 0.8) - 0.4), 0.04), Vector3.ONE * 0.014, Basis(), 1.0, 8, 6)


static func _workshop(k: PartKit) -> void:
	_duct(k, -6.4, 6.2, 3.1, -3.7, 0.16)
	for x: float in [-4.5, -1.5, 1.5, 4.5]:                          # a hood drop over each machine
		k.cyl("metal", STEEL, Vector3(x, 2.95, -3.85), Vector3(x, 2.55, -4.0), 0.09, -1.0, 16, false)
		k.cyl("metal", STEEL.darkened(0.1), Vector3(x, 2.55, -4.0), Vector3(x, 2.38, -4.06), 0.09, 0.26, 16, false)
	_on(k, "w", 2.2, 1.55, func() -> void:                           # the shadow board: every tool over its painted outline
		k.box("wood", Color(0.3, 0.2, 0.11), Vector3(0, 0.2, 0.012), Vector3(3.0, 1.2, 0.022))
		for i in 9:                                                    # spanners by size
			var x := -1.35 + i * 0.13
			var l := 0.16 + i * 0.022
			k.box("metal_bright", STEEL, Vector3(x, 0.45, 0.035), Vector3(0.02, l, 0.012))
			for e: float in [-1.0, 1.0]:
				k.torus("metal_bright", STEEL, Vector3(x, 0.45 + e * l * 0.5, 0.035), Vector3.BACK, 0.02 + i * 0.0012, 0.007, 12, 6)
		for i in 7:                                                    # screwdrivers
			var x := 0.0 + i * 0.1
			k.cyl("plastic", [Color(0.55, 0.3, 0.03), Color(0.06, 0.16, 0.4)][i % 2], Vector3(x, 0.62, 0.05), Vector3(x, 0.5, 0.05), 0.017, 0.014, 10)
			k.cyl("metal_bright", STEEL, Vector3(x, 0.5, 0.05), Vector3(x, 0.34, 0.05), 0.005, -1.0, 6)
		for i in 4:                                                    # hammers and mallets
			var x := 0.85 + i * 0.17
			k.cyl("wood", Color(0.42, 0.27, 0.13), Vector3(x, 0.24, 0.05), Vector3(x, 0.6, 0.05), 0.014, -1.0, 8)
			k.box("metal", STEEL.darkened(0.3), Vector3(x, 0.62, 0.05), Vector3(0.12, 0.045, 0.045))
		for i in 3:                                                    # hand saws
			k.box("metal_bright", STEEL, Vector3(-0.95 + i * 0.62, -0.06, 0.03), Vector3(0.42, 0.09, 0.003), Basis(Vector3.BACK, 0.06))
			k.box("wood", Color(0.42, 0.24, 0.1), Vector3(-1.2 + i * 0.62, -0.06, 0.035), Vector3(0.1, 0.13, 0.022))
		for i in 3:                                                    # clamps
			k.box("metal", STEEL.darkened(0.25), Vector3(0.95 + i * 0.2, -0.05, 0.04), Vector3(0.02, 0.4, 0.02))
			for y: float in [0.13, -0.15]:
				k.box("paint", Color(0.5, 0.28, 0.03), Vector3(0.99 + i * 0.2, y, 0.05), Vector3(0.1, 0.03, 0.03)))
	_on(k, "e", -1.6, 0.0, func() -> void:                          # bars, tubes and angle on wall arms
		for x: float in [-1.0, 1.0]:
			k.box("paint", Color(0.5, 0.36, 0.05), Vector3(x, 1.85, 0.03), Vector3(0.07, 1.5, 0.05))
			for t in 4:
				k.box("paint", Color(0.5, 0.36, 0.05), Vector3(x, 1.2 + t * 0.42, 0.2), Vector3(0.05, 0.05, 0.34))
		for t in 4:
			for i in 5 + t:
				var y := 1.24 + t * 0.42 + 0.03
				var z := 0.08 + (i % 5) * 0.058
				var up := 0.056 * float(i / 5)
				k.cyl("metal" if i % 2 else "metal_bright", STEEL.darkened(0.12 * (i % 3)), Vector3(-1.5 - 0.06 * (i % 3), y + up, z), Vector3(1.45 + 0.07 * (i % 2), y + up, z), 0.026, -1.0, 10))
	_on(k, "e", 0.6, 0.0, func() -> void:                           # welding gas, chained
		_gas(k, Vector3(-0.2, 0, 0.26), Color(0.08, 0.1, 0.1), 1.45, 0.13)
		_gas(k, Vector3(0.18, 0, 0.26), Color(0.35, 0.1, 0.05), 1.3, 0.14)
		k.cyl("metal", STEEL, Vector3(-0.42, 1.0, 0.03), Vector3(0.0, 1.0, 0.42), 0.008, -1.0, 5)
		k.cyl("metal", STEEL, Vector3(0.0, 1.0, 0.42), Vector3(0.42, 1.0, 0.03), 0.008, -1.0, 5))
	_on(k, "e", 2.6, 1.7, func() -> void:
		_notice(k, Vector3(-0.3, 0.1, 0.01), 0.42, 0.58)
		_notice(k, Vector3(0.25, 0.14, 0.01), 0.36, 0.48, Color(0.65, 0.55, 0.12)))
	_line(k, Vector3(-6.0, 0, -2.75), Vector3(6.0, 0, -2.75), 0.09)
	_on(k, "s", -4.2, 0.0, func() -> void: RoomParts.build(k, "clock"))


static func _warehouse(k: PartKit) -> void:
	for z: float in [-3.4, -0.7, 2.1]:                               # walkways between the racks
		for e: float in [-0.42, 0.42]:
			_line(k, Vector3(-6.4, 0, z + e), Vector3(4.6, 0, z + e), 0.06)
	for x: float in [-5.2, -1.8, 1.6, 5.0]:                          # roof beams
		k.box("paint_matte", Color(0.22, 0.26, 0.3), Vector3(x, 3.42, 0), Vector3(0.16, 0.02, 9.6))
		k.box("paint_matte", Color(0.22, 0.26, 0.3), Vector3(x, 3.5, 0), Vector3(0.02, 0.16, 9.6))
		for i in 12:
			k.cyl("metal", STEEL, Vector3(x - 0.05, 3.434, -4.4 + i * 0.8), Vector3(x - 0.05, 3.408, -4.4 + i * 0.8), 0.018, -1.0, 6)
	_duct(k, -6.4, 6.4, 3.12, 4.2, 0.17)
	_on(k, "e", 1.4, 0.0, func() -> void:                           # a cleaning trolley: bins, mop, cones
		for e: float in [-0.22, 0.22]:
			k.cyl("plastic", Color(0.08, 0.2, 0.36) if e < 0.0 else Color(0.5, 0.36, 0.04), Vector3(e, 0.05, 0.3), Vector3(e, 0.68, 0.3), 0.17, 0.2, 18)
			k.torus("plastic", Color(0.1, 0.1, 0.1), Vector3(e, 0.68, 0.3), Vector3.UP, 0.2, 0.016, 18, 6)
		k.cyl("wood", Color(0.42, 0.28, 0.14), Vector3(0.05, 0.1, 0.12), Vector3(0.15, 1.5, 0.05), 0.013, -1.0, 8))
	_on(k, "e", 3.0, 1.75, func() -> void:
		_notice(k, Vector3(-0.35, 0.1, 0.01), 0.45, 0.6)
		_notice(k, Vector3(0.2, 0.15, 0.01), 0.4, 0.5, Color(0.65, 0.55, 0.12)))
	_on(k, "w", -0.7, 2.5, func() -> void:                           # a round fire point board and aisle plates
		for i in 3:
			k.box("paint", Color(0.08, 0.2, 0.36), Vector3(-2.6 + i * 2.7, 0, 0.012), Vector3(0.62, 0.42, 0.02))
			for j in i + 1:                                            # one, two, three bars: the aisle's number
				k.box("paint_matte", PAPER, Vector3(-2.6 + i * 2.7 - 0.09 * i + j * 0.18, 0, 0.024), Vector3(0.07, 0.26, 0.003)))
	_on(k, "n", 0.0, 2.6, func() -> void: _notice(k, Vector3(0, 0, 0.01), 0.7, 0.5))
	_on(k, "s", -4.2, 1.5, func() -> void: _shelves(k, 2.2, 2, 0.5, 0.3, 0.3, true, func(t: int, i: int) -> void:
		if (t + i) % 2:
			k.torus("paint_matte", Color(0.4, 0.29, 0.14), Vector3(0, 0.08, 0), Vector3.BACK, 0.055, 0.022, 16, 6)   # tape rolls
		else:
			_carton(k, Vector3(0.24, 0.2, 0.22), Color(0.34, 0.24, 0.14))))


static func _safehouse(k: PartKit) -> void:
	_on(k, "e", -0.6, 1.35, func() -> void: _shelves(k, 1.7, 3, 0.4, 0.26, 0.18, false, func(t: int, i: int) -> void:   # tins and water
		if t == 1:
			_jar(k, 0.06, 0.26, Color(0.25, 0.36, 0.42), Color(0.08, 0.2, 0.4))
		else:
			k.cyl("metal", STEEL, Vector3.ZERO, Vector3(0, 0.13, 0), 0.055, -1.0, 14)
			k.cyl("paint_matte", [Color(0.4, 0.1, 0.05), Color(0.1, 0.25, 0.12), Color(0.45, 0.35, 0.1)][(t + i) % 3], Vector3(0, 0.02, 0), Vector3(0, 0.11, 0), 0.0565, -1.0, 14, false)))
	_on(k, "s", -4.2, 1.7, func() -> void: _city_map(k, 1.9, 1.1))
	_on(k, "s", -2.3, 0.0, func() -> void: RoomParts.build(k, "clock"))
	k.box("fabric", Color(0.16, 0.08, 0.07), Vector3(-0.6, 0.008, 0.6), Vector3(3.2, 0.012, 2.2))                               # a worn rug
	k.box("fabric", Color(0.38, 0.29, 0.16), Vector3(-0.6, 0.011, 0.6), Vector3(2.9, 0.012, 1.9))
	k.box("fabric", Color(0.1, 0.12, 0.17), Vector3(-0.6, 0.014, 0.6), Vector3(2.76, 0.012, 1.76))


## The front of a neighbouring shop above its shutters (D-1584): a blank painted name board, a cloth awning rolled
## half out, a bulb on a bent arm, an air conditioner on its bracket with a drip pipe, and wires along the wall.
static func neighbour(k: PartKit) -> void:
	k.custom_mats["glow"] = NightKit.glow_mat(Color(1.0, 0.8, 0.5), 3.0)
	k.box("wood", WOOD.darkened(0.3), Vector3(0, 3.35, 0.05), Vector3(5.9, 0.75, 0.08))
	k.box("paint", Color(0.09, 0.2, 0.28), Vector3(0, 3.35, 0.095), Vector3(5.76, 0.62, 0.012))
	k.box("paint", Color(0.55, 0.42, 0.16), Vector3(0, 3.13, 0.103), Vector3(5.5, 0.025, 0.006))
	k.box("paint", Color(0.55, 0.42, 0.16), Vector3(0, 3.57, 0.103), Vector3(5.5, 0.025, 0.006))
	for i in 12:                                                     # the awning, striped, with a scalloped edge
		var x := -2.75 + i * 0.5
		var col := Color(0.12, 0.3, 0.27) if i % 2 else Color(0.6, 0.57, 0.48)
		k.box("fabric", col, Vector3(x, 2.83, 0.5), Vector3(0.5, 0.012, 1.0), Basis(Vector3.RIGHT, 0.28))
		k.cyl("fabric", col, Vector3(x, 2.68, 0.975), Vector3(x, 2.68, 0.99), 0.25, -1.0, 16)
	for x: float in [-2.9, 2.9]:
		k.cyl("metal", STEEL, Vector3(x, 2.3, 0.03), Vector3(x, 2.68, 0.97), 0.014, -1.0, 8, false)
	k.cyl("metal", STEEL.darkened(0.3), Vector3(0, 3.8, 0.05), Vector3(0, 3.95, 0.5), 0.014, -1.0, 8, false)
	k.cyl("metal", STEEL.darkened(0.3), Vector3(0, 3.95, 0.5), Vector3(0, 3.82, 0.5), 0.05, 0.13, 16, false)
	k.blob("glow", Color(1.0, 0.8, 0.5), Vector3(0, 3.82, 0.5), Vector3.ONE * 0.045, Basis(), 1.0, 10, 8)
	var ac := Vector3(2.1, 4.6, 0.25)
	k.box("paint", Color(0.55, 0.55, 0.52), ac, Vector3(0.85, 0.6, 0.36))
	k.cyl("paint_matte", Color(0.05, 0.05, 0.05), ac + Vector3(-0.12, 0, 0.18), ac + Vector3(-0.12, 0, 0.187), 0.23, -1.0, 24)
	for r: float in [0.07, 0.14, 0.21]:
		k.torus("metal", STEEL, ac + Vector3(-0.12, 0, 0.195), Vector3.BACK, r, 0.005, 22, 4)
	for x: float in [-0.3, 0.3]:
		k.box("metal", STEEL.darkened(0.4), ac + Vector3(x, -0.32, -0.03), Vector3(0.04, 0.04, 0.44))
	k.cyl("plastic", Color(0.5, 0.5, 0.47), ac + Vector3(0.38, -0.3, -0.18), Vector3(2.48, 0.3, 0.07), 0.013, -1.0, 6, false)
	for i in 3:
		k.cyl("rubber", Color(0.03, 0.03, 0.03), Vector3(-3.0, 4.15 + i * 0.05, 0.04), Vector3(3.0, 4.1 + i * 0.07, 0.04), 0.009, -1.0, 6, false)
