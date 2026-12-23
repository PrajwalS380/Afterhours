class_name PrisonDressing
extends RefCounted
## What time and people have left on Kalapur Central (C-14, D-3018): the front of the block with its piers, pipes, lamps
## and washing behind the bars; weeds and litter along the yard's edges; and per room the things that say what it is.
## Each is one PartKit mesh in the prison's own coordinates (x right, z towards the yard). Looks only: nothing here
## collides, so everything hangs on a wall or ceiling, lies flat, or stands no deeper than a hand off the wall.

const LIME := Color(0.42, 0.39, 0.31)          ## old limewash, as on the walls
const GREEN := Color(0.075, 0.12, 0.085)       ## the prison's gloss paint
const PIPE := Color(0.13, 0.15, 0.13)
const DARK := Color(0.035, 0.036, 0.038)
const PAPER := Color(0.62, 0.59, 0.5)
const INK := Color(0.05, 0.05, 0.06)


static func _glow(k: PartKit) -> void:
	k.custom_mats["cage_glow"] = NightKit.glow_mat(Color("ffd9a0"), 2.2)


## A bulkhead lamp in a wire cage; `at` on the wall, facing +z.
static func _cage_lamp(k: PartKit, at: Vector3) -> void:
	k.blob("metal_dark", Color(0.08, 0.085, 0.08), at + Vector3(0, 0, 0.02), Vector3(0.15, 0.1, 0.04), Basis(), 0.6, 14, 6)
	k.blob("cage_glow", Color.WHITE, at + Vector3(0, 0, 0.06), Vector3(0.11, 0.065, 0.045), Basis(), 0.8, 12, 6)
	for i in 3:
		var x := -0.07 + i * 0.07
		k.tube("metal_dark", DARK, PackedVector3Array([at + Vector3(x, -0.09, 0.04), at + Vector3(x, -0.05, 0.12), at + Vector3(x, 0.05, 0.12),
			at + Vector3(x, 0.09, 0.04)]), 0.005, 4, false)
	k.torus("metal_dark", DARK, at + Vector3(0, 0, 0.085), Vector3.BACK, 0.105, 0.005, 14, 4)
	k.tube("polymer", DARK, PackedVector3Array([at + Vector3(0, 0.09, 0.02), at + Vector3(0, 0.55, 0.02)]), 0.011, 5, false)


## A cast-iron rainwater pipe on the wall from `top` down to its shoe, with collars, a hopper and the rust it has bled.
static func _downpipe(k: PartKit, x: float, z: float, top: float) -> void:
	k.cyl("paint_matte", PIPE, Vector3(x, 0.25, z + 0.09), Vector3(x, top, z + 0.09), 0.055, -1.0, 10, false)
	k.loft("paint_matte", PIPE, PackedVector3Array([Vector3(x, top - 0.02, z + 0.09), Vector3(x, top + 0.12, z + 0.11), Vector3(x, top + 0.3, z + 0.12)]),
		[Vector4(0.06, 0.06, 0.6, 0), Vector4(0.15, 0.1, 0.35, 0), Vector4(0.17, 0.12, 0.3, 0)], Vector3.RIGHT, 12)
	k.tube("paint_matte", PIPE, PackedVector3Array([Vector3(x, 0.3, z + 0.09), Vector3(x, 0.17, z + 0.11), Vector3(x, 0.08, z + 0.2)]), 0.057, 10)
	var y := 0.9
	while y < top:
		k.cyl("paint_matte", PIPE.darkened(0.2), Vector3(x, y - 0.035, z + 0.09), Vector3(x, y + 0.035, z + 0.09), 0.068, -1.0, 10)
		k.box("metal_dark", PIPE.darkened(0.3), Vector3(x, y, z + 0.02), Vector3(0.2, 0.05, 0.03))
		k.box("raw", LIME * 0.52, Vector3(x + 0.07, y - 0.22, z + 0.003), Vector3(0.035, 0.38, 0.004))
		y += 1.55


## A piece of washing over a line: `w` wide, hanging `drop`, its folds deeper towards the hem. `at` = middle of the line.
static func _washing(k: PartKit, at: Vector3, w: float, drop: float, col: Color, seed_v: float) -> void:
	var rows := []
	for j in 6:
		var v := j / 5.0
		var row := []
		for i in 11:
			var u := i / 10.0 - 0.5
			var fold := sin(u * 21.0 + seed_v) * 0.028 * (0.25 + v) + sin(u * 9.0 + seed_v * 2.0) * 0.02 * v
			row.append(at + Vector3(u * w * (1.0 - 0.09 * v), -v * drop + sin(u * 13.0 + seed_v) * 0.02 * v, fold))
		rows.append(row)
	k.grid("cloth", col, rows, false, false, func(_p: Vector3) -> Vector3: return Vector3.BACK)
	rows.reverse()
	k.grid("cloth", col * 0.7, rows, false, false, func(_p: Vector3) -> Vector3: return Vector3.FORWARD)


## A grass tuft at a wall's foot.
static func _tuft(k: PartKit, p: Vector3, rng: RandomNumberGenerator, big := 1.0) -> void:
	var col := Color(0.05, 0.085, 0.03).lerp(Color(0.16, 0.14, 0.06), rng.randf() * 0.8)
	for i in rng.randi_range(4, 8):
		var a := rng.randf_range(0, TAU)
		var h := rng.randf_range(0.08, 0.27) * big
		var tip := p + Vector3(cos(a) * h * 0.45, h, sin(a) * h * 0.45)
		k.cyl("raw", col.darkened(rng.randf() * 0.4), p + Vector3(cos(a), 0, sin(a)) * 0.02, tip, 0.007, 0.0008, 3, false)


## The block's front, seen from the yard. `z` = the wall's face, `tall` = with the two floors of cells above.
static func front(k: PartKit, z: float, tall: bool) -> void:
	_glow(k)
	var eave := 10.0 if tall else 3.75
	for x: float in [-11.8, -7.1, -2.7, 2.7, 7.1, 11.8]:     # shallow piers, green to shoulder height like the wall
		k.box("plaster", LIME * 0.92, Vector3(x, 2.2, z + 0.05), Vector3(0.5, 2.0, 0.14))
		k.box("paint", GREEN, Vector3(x, 0.66, z + 0.055), Vector3(0.52, 1.1, 0.15))
		k.box("raw", Color(0.1, 0.095, 0.085), Vector3(x, 0.06, z + 0.07), Vector3(0.62, 0.12, 0.2))
		k.loft("plaster", LIME, PackedVector3Array([Vector3(x, 3.2, z + 0.05), Vector3(x, 3.4, z + 0.02)]),
			[Vector4(0.27, 0.09, 0.02, 0), Vector4(0.25, 0.02, 0.02, 0)], Vector3.RIGHT, 4)
	# The door's concrete hood on two brackets, its drip stains, and a lamp each side.
	k.box("plaster", LIME * 0.8, Vector3(0, 3.02, z + 0.45), Vector3(4.1, 0.12, 0.9))
	k.box("raw", LIME * 0.4, Vector3(0, 2.955, z + 0.86), Vector3(4.0, 0.012, 0.05))
	for s: float in [-1.0, 1.0]:
		k.plate("plaster", LIME * 0.7, Vector3(s * 1.8, 2.96, z), Vector3.BACK, Vector3.DOWN,
			PackedVector2Array([Vector2(0, 0), Vector2(0.75, 0), Vector2(0.62, 0.08), Vector2(0.12, 0.5), Vector2(0, 0.5)]), 0.09)
		_cage_lamp(k, Vector3(s * 2.15, 2.25, z))
	for x: float in [-9.0, 9.1]:
		_cage_lamp(k, Vector3(x, 2.75, z))
	# Painted straight on the wall: whose place this is, and which wing.
	FixtureParts.write(k, "paint_matte", Color(0.05, 0.065, 0.055), "KALAPUR CENTRAL JAIL", Vector3(-3.55, 3.66, z + 0.356), 0.0595, 1.0)
	k.cyl("paint_matte", Color(0.5, 0.48, 0.4), Vector3(4.9, 2.25, z), Vector3(4.9, 2.25, z + 0.004), 0.62, -1.0, 40)
	k.annulus("paint_matte", GREEN * 0.8, Vector3(4.9, 2.25, z + 0.006), Vector3.BACK, 0.55, 0.62, 0.004)
	FixtureParts.write(k, "paint_matte", GREEN * 0.8, "B", Vector3(4.9 - 0.3, 2.25, z + 0.008), 0.125, 1.0)
	# The rules board by the door.
	k.box("wood", Color(0.12, 0.07, 0.04), Vector3(-4.6, 1.85, z + 0.02), Vector3(1.3, 0.95, 0.04))
	k.box("paint", Color(0.02, 0.045, 0.05), Vector3(-4.6, 1.85, z + 0.043), Vector3(1.2, 0.85, 0.006))
	k.words("paint_matte", PAPER, "VISITING HOURS", Vector3(-4.6, 2.17, z + 0.048), Vector3.RIGHT, Vector3.UP, 0.085)
	for i in 5:
		k.box("paint_matte", PAPER, Vector3(-4.6 - 0.06 * (i % 3), 2.02 - i * 0.12, z + 0.047), Vector3(0.95 - 0.12 * (i % 3), 0.032, 0.002))
	# Downpipes, conduit, a loudspeaker horn and the alarm bell.
	for x: float in [-10.0, 10.0, 6.0]:
		_downpipe(k, x, z + (0.15 if tall else 0.0), eave - 0.3)
	k.tube("metal_dark", Color(0.2, 0.2, 0.19), PackedVector3Array([Vector3(-9.9, 2.95 + 0.32, z + 0.02), Vector3(-2.2, 3.27, z + 0.02)]), 0.012, 5, false)
	k.lathe("paint", Color(0.3, 0.31, 0.29), Vector3(-6.2, 3.1, z + 0.12), Vector3(0.1, -0.25, 1).normalized(),
		PackedVector2Array([Vector2(0.05, 0.0), Vector2(0.06, 0.12), Vector2(0.1, 0.24), Vector2(0.2, 0.36), Vector2(0.21, 0.37), Vector2(0.09, 0.22), Vector2(0.0, 0.2)]), 18, 0.0, false)
	k.box("metal_dark", DARK, Vector3(-6.2, 3.1, z + 0.07), Vector3(0.06, 0.2, 0.14))
	k.lathe("paint", Color(0.2, 0.03, 0.02), Vector3(3.4, 3.05, z), Vector3.BACK, PackedVector2Array([Vector2(0.03, 0.0), Vector2(0.03, 0.05), Vector2(0.14, 0.05), Vector2(0.12, 0.1), Vector2(0.0, 0.12)]), 20)
	var rng := RandomNumberGenerator.new()
	rng.seed = 14
	for i in 34:                                            # weeds along the foot of the wall, none in the doorway
		var x := rng.randf_range(-11.9, 11.9)
		if absf(x) > 2.0:
			_tuft(k, Vector3(x, 0, z + rng.randf_range(0.03, 0.14)), rng)
	if not tall:
		return
	# Washing pushed out through the bars of a few cells, and what stands on the roof.
	var cols := [Color(0.42, 0.4, 0.34), Color(0.12, 0.17, 0.26), Color(0.3, 0.32, 0.3), Color(0.34, 0.25, 0.14), Color(0.16, 0.24, 0.2)]
	var n := 0
	for c: Array in [[1, 0], [2, 1], [4, 0], [6, 1], [8, 0], [9, 1]]:
		var at := Vector3(-10.8 + c[0] * 2.4, 3.9 + 1.7 + c[1] * 3.2 - 0.38, 8.56)
		_washing(k, at + Vector3(-0.18, 0, 0), 0.42, 0.5 + 0.1 * (n % 3), cols[n % 5], n * 1.7)
		if n % 2 == 0:
			_washing(k, at + Vector3(0.3, 0.02, 0.01), 0.24, 0.42, cols[(n + 2) % 5], n * 2.3)
		n += 1
	for x: float in [-6.5, -4.4, 7.2]:                      # black water tanks on a low stand
		k.box("raw", LIME * 0.5, Vector3(x, 10.75, 5.5), Vector3(1.5, 0.25, 1.5))
		k.lathe("polymer", Color(0.02, 0.021, 0.022), Vector3(x, 10.88, 5.5), Vector3.UP, PackedVector2Array([Vector2(0.62, 0.0), Vector2(0.65, 0.05), Vector2(0.65, 0.3), Vector2(0.62, 0.33),
			Vector2(0.65, 0.36), Vector2(0.65, 0.7), Vector2(0.62, 0.73), Vector2(0.65, 0.76), Vector2(0.65, 1.05), Vector2(0.45, 1.25), Vector2(0.2, 1.3), Vector2(0.2, 1.38), Vector2(0.0, 1.38)]), 20)
	k.cyl("metal", Color(0.2, 0.2, 0.2), Vector3(1.0, 10.6, 6.5), Vector3(1.0, 14.2, 6.5), 0.035, 0.012, 6)
	for i in 5:
		k.cyl("metal", Color(0.2, 0.2, 0.2), Vector3(0.55 + i * 0.03, 12.6 + i * 0.28, 6.5), Vector3(1.45 - i * 0.03, 12.6 + i * 0.28, 6.5), 0.01, -1.0, 4)


## The yard's edges: a concrete kerb under the fence, weeds, leaves and scraps the wind has pushed against the mesh.
## `gate`: x from … to of the gate, kept clear.
static func yard_edge(k: PartKit, hx: float, z0: float, z1: float, gate: Vector2) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 61
	var con := Color(0.2, 0.195, 0.18)
	for s: float in [-1.0, 1.0]:
		k.box("raw", con, Vector3(s * hx, 0.05, (z0 + z1) * 0.5), Vector3(0.24, 0.1, z1 - z0))
	k.box("raw", con, Vector3((-hx + gate.x) * 0.5, 0.05, z1), Vector3(gate.x + hx, 0.1, 0.24))
	k.box("raw", con, Vector3((gate.y + hx) * 0.5, 0.05, z1), Vector3(hx - gate.y, 0.1, 0.24))
	for i in 95:
		var side := rng.randi() % 3
		var p := Vector3(rng.randf_range(-hx, hx), 0, z1 - 0.17) if side == 0 else Vector3((hx - 0.17) * (1.0 if side == 1 else -1.0), 0, rng.randf_range(z0 + 0.6, z1))
		if side == 0 and p.x > gate.x - 0.3 and p.x < gate.y + 0.3:
			continue
		if i % 4 < 3:
			_tuft(k, p, rng, 1.25)
		else:                                               # a leaf, a torn wrapper or a crushed paper cup
			var b := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.4, 0.4))
			var c: Color = [Color(0.2, 0.14, 0.06), Color(0.42, 0.4, 0.34), Color(0.1, 0.16, 0.2)][rng.randi() % 3]
			k.blob("raw", c, p + Vector3(0, 0.02, 0), Vector3(rng.randf_range(0.03, 0.07), 0.008, rng.randf_range(0.02, 0.05)), b, 0.8, 8, 4)


# ---------------------------------------------------------------- inside

## A batten holding every tube in `tubes` (their middles on the ceiling line `y`): white channel, end caps, conduit.
static func battens(k: PartKit, tubes: Array, y: float) -> void:
	for p: Vector3 in tubes:
		var c := Vector3(p.x, y - 0.025, p.z)
		k.box("paint", Color(0.5, 0.51, 0.49), c, Vector3(1.34, 0.05, 0.13))
		for s: float in [-1.0, 1.0]:
			k.box("polymer", Color(0.4, 0.4, 0.37), c + Vector3(s * 0.635, -0.05, 0), Vector3(0.04, 0.09, 0.08))
		k.tube("polymer", Color(0.3, 0.3, 0.28), PackedVector3Array([c + Vector3(0.67, 0, 0), c + Vector3(1.6, 0.01, 0)]), 0.011, 5, false)


## Turns what follows so that +z looks along `out` (a wall's way into the room) and the origin is `at`.
static func _on(k: PartKit, at: Vector3, out: Vector3) -> void:
	k.push(Transform3D(Basis(Vector3.UP, atan2(out.x, out.z)), at))


## A framed or pinned sheet with a heading and lines of print; origin its middle on the wall.
static func _sheet(k: PartKit, w: float, h: float, paper: Color, head: String, lines: int, seed_v := 1) -> void:
	k.box("paint_matte", paper, Vector3(0, 0, 0.004), Vector3(w, h, 0.003))
	if head != "":
		k.words("paint_matte", INK, head, Vector3(0, h * 0.5 - 0.09, 0.0065), Vector3.RIGHT, Vector3.UP, minf(0.07, w / head.length() * 1.15))
	for i in lines:
		var l := w * (0.78 - 0.1 * ((i * 5 + seed_v) % 4))
		k.box("paint_matte", INK.lightened(0.12), Vector3(-w * 0.41 + l * 0.5, h * 0.5 - 0.2 - i * (h - 0.28) / lines, 0.006), Vector3(l, 0.012, 0.001))


static func _fire_bucket(k: PartKit, at: Vector3) -> void:
	k.box("metal_dark", DARK, at + Vector3(0, 0.3, 0.02), Vector3(0.04, 0.06, 0.04))
	k.tube("metal", Color(0.3, 0.3, 0.3), PackedVector3Array([at + Vector3(-0.11, 0.1, 0.13), at + Vector3(-0.07, 0.25, 0.09), at + Vector3(0, 0.3, 0.05), at + Vector3(0.07, 0.25, 0.09), at + Vector3(0.11, 0.1, 0.13)]), 0.004, 4)
	k.lathe("paint", Color(0.34, 0.03, 0.02), at + Vector3(0, -0.14, 0.13), Vector3.UP, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.075, 0.0), Vector2(0.115, 0.25), Vector2(0.12, 0.25), Vector2(0.105, 0.23), Vector2(0.0, 0.2)]), 16)
	k.words("paint", Color(0.6, 0.6, 0.55), "FIRE", at + Vector3(0, 0.0, 0.232), Vector3.RIGHT, Vector3.UP, 0.05)


## The corridor (walls at x ±1.31): fire buckets, the notice board, the guards' key cabinet, orders on the wall.
static func corridor(k: PartKit) -> void:
	for i in 3:
		_on(k, Vector3(1.31, 1.35, 0.6 + i * 0.36), Vector3.LEFT)
		_fire_bucket(k, Vector3.ZERO)
		k.pop()
	_on(k, Vector3(-1.32, 1.75, 0.6), Vector3.RIGHT)
	HeistRoomParts.notice_board(k, 5)
	k.pop()
	_on(k, Vector3(1.32, 1.65, -1.2), Vector3.LEFT)       # the key cabinet: a glass front, hooks, keys, two missing
	k.box("paint", Color(0.16, 0.2, 0.17), Vector3(0, 0, 0.04), Vector3(0.62, 0.7, 0.08))
	k.box("paint_matte", Color(0.3, 0.29, 0.25), Vector3(0, 0, 0.082), Vector3(0.54, 0.62, 0.002))
	for i in 15:
		var p := Vector3(-0.2 + (i % 5) * 0.1, 0.2 - (i / 5) * 0.19, 0.088)
		k.cyl("metal", Color(0.4, 0.38, 0.3), p, p + Vector3(0, 0, 0.015), 0.004, -1.0, 5)
		if i != 4 and i != 11:
			k.torus("metal", Color(0.42, 0.36, 0.2), p + Vector3(0, -0.025, 0.008), Vector3.BACK, 0.02, 0.0035, 10, 4)
			k.box("metal", Color(0.42, 0.36, 0.2), p + Vector3(0.004 * (i % 3), -0.08, 0.008), Vector3(0.008, 0.07, 0.003))
	k.pop()
	for s: float in [-1.0, 1.0]:                            # stencilled on both walls: how to walk here
		_on(k, Vector3(s * 1.352, 2.15, -5.6 if s > 0.0 else 5.6), Vector3(-s, 0, 0))
		FixtureParts.write(k, "paint_matte", Color(0.09, 0.075, 0.06), "SINGLE FILE", Vector3(-1.05, 0, 0), 0.032, 1.05)
		k.pop()
	_on(k, Vector3(0, 2.72, 7.84), Vector3.FORWARD)          # the clock over the yard door, always read from inside
	k.push(Transform3D(Basis(), Vector3(0, -2.25 + 0.25, 0)))
	RoomParts._clock(k)
	k.pop()
	k.pop()


## The cell hall (x −12 … −1.5, z −8 … 0): a number over each cell, orders and a fan on this side.
static func cell_hall(k: PartKit, cells: int, cell_w: float, z_front: float) -> void:
	for i in cells:
		var x := -12.0 + cell_w * (i + 0.5)
		k.box("paint_matte", Color(0.02, 0.05, 0.11), Vector3(x, 2.62, z_front + 0.05), Vector3(0.36, 0.26, 0.012))
		k.words("paint_matte", Color(0.62, 0.62, 0.58), "B %d" % (i + 1), Vector3(x, 2.62, z_front + 0.0575), Vector3.RIGHT, Vector3.UP, 0.15)
	_on(k, Vector3(-9.6, 1.9, -0.152), Vector3.FORWARD)
	FixtureParts.write(k, "paint_matte", Color(0.09, 0.075, 0.06), "ROLL CALL SIX AM", Vector3(-1.95, 0.45, 0), 0.041, 1.05)
	k.pop()
	_on(k, Vector3(-3.2, 1.75, -0.152), Vector3.FORWARD)
	_sheet(k, 0.5, 0.7, PAPER, "PRISON RULES", 11)
	k.pop()
	_on(k, Vector3(-4.0, 1.72, -0.152), Vector3.FORWARD)
	_sheet(k, 0.42, 0.6, Color(0.5, 0.48, 0.3), "LEGAL AID", 7, 3)
	k.pop()
	for i in 4:                                             # names and strokes scratched into the paint
		var p := Vector3(-11.2 + i * 1.7, 1.0 - 0.1 * (i % 2), -0.176)
		for j in 5 + i:
			k.box("raw", Color(0.3, 0.31, 0.27), p + Vector3(j * 0.035, 0, 0), Vector3(0.005, 0.1, 0.002), Basis(Vector3.BACK, 0.12 * sin(j * 3.0 + i)))


## What one prisoner has: a second bunk above, blankets folded square, a calendar with the days crossed off, strokes
## on the wall, a drawing, books, a towel, sandals. In a cell's own space (PrisonParts.cell).
static func cell_life(k: PartKit, w: float, d: float) -> void:
	var steel := PrisonParts.STEEL
	for s: float in [0.105, w - 0.105]:                     # green to shoulder height on the cell's side walls too
		k.box("paint", GREEN * 1.5, Vector3(s, 0.62, d * 0.5 - 0.02), Vector3(0.012, 1.24, d - 0.12))
		k.box("paint_matte", DARK, Vector3(s, 1.25, d * 0.5 - 0.02), Vector3(0.016, 0.03, d - 0.12))
	var bc := Vector3(w * 0.5, 1.42, 0.5)                    # the upper bunk on its chains
	k.box("paint", steel * 0.8, bc, Vector3(w - 0.24, 0.045, 0.72))
	k.box("paint", steel * 0.8, bc + Vector3(0, 0.03, 0.36), Vector3(w - 0.24, 0.1, 0.02))
	k.blob("fabric", Color(0.3, 0.31, 0.33), bc + Vector3(0, 0.07, -0.01), Vector3(w * 0.5 - 0.16, 0.05, 0.34), Basis(), 0.22, 14, 6)
	for s: float in [-1.0, 1.0]:
		k.tube("metal", Color(0.3, 0.3, 0.3), PackedVector3Array([bc + Vector3(s * (w * 0.5 - 0.16), 0.05, 0.34), Vector3(w * 0.5 + s * (w * 0.5 - 0.14), 2.35, 0.03)]), 0.009, 5, false)
	for i in 3:                                             # blankets folded square, edges showing
		var c: Color = [Color(0.13, 0.125, 0.1), Color(0.2, 0.17, 0.11), Color(0.13, 0.125, 0.1)][i]
		k.box("fabric", c, bc + Vector3(w * 0.27, 0.145 + i * 0.05, 0), Vector3(0.42, 0.046, 0.5 - 0.02 * i), Basis(Vector3.UP, 0.04 * (i - 1)))
		k.box("fabric", c.lightened(0.2), bc + Vector3(w * 0.27, 0.145 + i * 0.05, 0.25 - 0.01 * i), Vector3(0.4, 0.01, 0.004), Basis(Vector3.UP, 0.04 * (i - 1)))
	_on(k, Vector3(w - 0.1, 1.72, 1.35), Vector3.LEFT)      # the calendar: this month, crossed off so far
	k.box("paint_matte", PAPER * 1.1, Vector3(0, 0, 0.004), Vector3(0.3, 0.38, 0.003))
	k.box("paint_matte", Color(0.05, 0.14, 0.2), Vector3(0, 0.15, 0.006), Vector3(0.3, 0.08, 0.002))
	for i in 31:
		var p := Vector3(-0.12 + (i % 7) * 0.04, 0.07 - (i / 7) * 0.05, 0.0062)
		k.box("paint_matte", INK.lightened(0.15), p, Vector3(0.014, 0.018, 0.001))
		if i < 19:
			for s: float in [-1.0, 1.0]:
				k.box("paint_matte", Color(0.04, 0.07, 0.3), p + Vector3(0, 0, 0.001), Vector3(0.042, 0.005, 0.001), Basis(Vector3.BACK, s * 0.8))
	k.pop()
	_on(k, Vector3(0.1, 1.55, 1.3), Vector3.RIGHT)          # weeks counted in fives, scratched through the limewash
	for i in 9:
		var p := Vector3(-0.32 + (i % 3) * 0.24, 0.24 - (i / 3) * 0.17, 0.002)
		for j in 4:
			k.box("raw", Color(0.13, 0.125, 0.11), p + Vector3(j * 0.035, 0.004 * ((i + j) % 3), 0), Vector3(0.006, 0.11, 0.002), Basis(Vector3.BACK, 0.05 * sin(i * 2.0 + j)))
		if i < 8:
			k.box("raw", Color(0.13, 0.125, 0.11), p + Vector3(0.052, 0, 0), Vector3(0.006, 0.17, 0.002), Basis(Vector3.BACK, 1.0))
	k.pop()
	_on(k, Vector3(w - 0.1, 1.68, 0.95), Vector3.LEFT)      # a child's drawing: a house, the sea, a sun
	k.box("paint_matte", Color(0.6, 0.6, 0.56), Vector3(0, 0, 0.004), Vector3(0.24, 0.18, 0.002))
	k.box("paint_matte", Color(0.07, 0.2, 0.36), Vector3(0, -0.06, 0.0056), Vector3(0.22, 0.04, 0.001))
	k.box("paint_matte", Color(0.4, 0.2, 0.08), Vector3(-0.04, -0.01, 0.006), Vector3(0.07, 0.06, 0.001))
	k.box("paint_matte", Color(0.3, 0.06, 0.04), Vector3(-0.04, 0.03, 0.0062), Vector3(0.052, 0.052, 0.001), Basis(Vector3.BACK, PI * 0.25))
	k.cyl("paint_matte", Color(0.6, 0.42, 0.08), Vector3(0.07, 0.05, 0.005), Vector3(0.07, 0.05, 0.0065), 0.02, -1.0, 12)
	k.pop()
	for i in 4:                                             # books and a steel plate at the foot of the lower bunk
		k.box("cloth", [Color(0.1, 0.03, 0.03), Color(0.03, 0.07, 0.14), Color(0.2, 0.15, 0.06), Color(0.05, 0.1, 0.05)][i],
			Vector3(w - 0.32, 0.02 + i * 0.03, 1.12), Vector3(0.15, 0.027, 0.21), Basis(Vector3.UP, 0.2 * sin(i * 2.4)))
	k.lathe("metal", Color(0.45, 0.46, 0.47), Vector3(w - 0.34, 0.0, 1.45), Vector3.UP, PackedVector2Array([Vector2(0.0, 0.004), Vector2(0.11, 0.004), Vector2(0.125, 0.025), Vector2(0.13, 0.025), Vector2(0.115, 0.0)]), 20)
	for s: float in [0.0, 0.13]:                            # rubber sandals, left where they were stepped out of
		k.blob("rubber", Color(0.03, 0.06, 0.13), Vector3(w * 0.5 + s, 0.012, 1.12 + s * 0.4), Vector3(0.045, 0.011, 0.13), Basis(Vector3.UP, 0.15 - s), 0.5, 12, 4)
		k.tube("rubber", Color(0.02, 0.02, 0.02), PackedVector3Array([Vector3(w * 0.5 + s - 0.038, 0.02, 1.13 + s * 0.4), Vector3(w * 0.5 + s, 0.055, 1.07 + s * 0.4), Vector3(w * 0.5 + s + 0.038, 0.02, 1.13 + s * 0.4)]), 0.006, 5)
	_washing(k, Vector3(w * 0.32, 1.415, 0.88), 0.34, 0.6, Color(0.3, 0.27, 0.2), 1.3)   # a towel over the bunk's lip


## The mess hall (x 1.5 … 12, z −8 … 0): today's food on a blackboard, the drinking-water tank, big pots, fans.
static func mess(k: PartKit) -> void:
	_on(k, Vector3(11.83, 1.95, -3.0), Vector3.LEFT)
	k.box("wood", Color(0.16, 0.09, 0.05), Vector3(0, 0, 0.015), Vector3(1.7, 1.15, 0.03))
	k.box("raw", Color(0.03, 0.036, 0.034), Vector3(0, 0, 0.032), Vector3(1.6, 1.05, 0.004))
	var y := 0.4
	for t: String in ["TODAY", "RICE  DAL", "ROTI  4", "SABZI", "TEA AT 6"]:
		k.words("raw", Color(0.5, 0.5, 0.47), t, Vector3(0, y, 0.036), Vector3.RIGHT, Vector3.UP, 0.13 if y > 0.35 else 0.1)
		y -= 0.2
	k.box("wood", Color(0.16, 0.09, 0.05), Vector3(0, -0.6, 0.05), Vector3(1.6, 0.02, 0.08))
	k.pop()
	_on(k, Vector3(11.82, 0, -5.3), Vector3.LEFT)            # the steel water tank on its bracket, three taps, chained mugs
	k.box("metal", Color(0.42, 0.44, 0.45), Vector3(0, 1.25, 0.15), Vector3(1.0, 0.55, 0.28))
	k.box("metal", Color(0.3, 0.31, 0.32), Vector3(0, 0.78, 0.15), Vector3(1.1, 0.05, 0.3))
	for i in 3:
		var p := Vector3(-0.3 + i * 0.3, 1.05, 0.3)
		k.tube("chrome", Color(0.5, 0.5, 0.5), PackedVector3Array([p, p + Vector3(0, 0, 0.05), p + Vector3(0, -0.05, 0.06)]), 0.01, 6)
		k.box("chrome", Color(0.5, 0.5, 0.5), p + Vector3(0, 0.03, 0.03), Vector3(0.05, 0.012, 0.012))
	k.words("paint_matte", Color(0.03, 0.1, 0.2), "DRINKING WATER", Vector3(0, 1.4, 0.292), Vector3.RIGHT, Vector3.UP, 0.075)
	k.pop()
	for i in 3:                                             # the kitchen's big pots on the counter by the hatch
		var c := Vector3(8.75 + i * 0.52, 1.03, -7.12)
		var r := 0.22 - 0.02 * i
		k.lathe("metal", Color(0.5, 0.51, 0.52) * (0.9 - 0.12 * i), c, Vector3.UP, PackedVector2Array([Vector2(0.0, 0.0), Vector2(r * 0.85, 0.0), Vector2(r, 0.05), Vector2(r, 0.3), Vector2(r + 0.02, 0.31), Vector2(r + 0.02, 0.325), Vector2(r * 0.8, 0.35), Vector2(0.03, 0.37), Vector2(0.03, 0.4), Vector2(0.0, 0.4)]), 22)
	_on(k, Vector3(4.0, 2.2, -0.152), Vector3.FORWARD)
	FixtureParts.write(k, "paint_matte", Color(0.09, 0.075, 0.06), "DO NOT WASTE FOOD", Vector3(-2.05, 0, 0), 0.041, 1.05)
	k.pop()


## The workshop (x −12 … −1.5, z 0 … 8): every tool on its painted outline, aprons, safety orders, the finished sets.
static func workshop(k: PartKit) -> void:
	_on(k, Vector3(-7.6, 1.75, 0.152), Vector3.BACK)
	k.box("wood", Color(0.2, 0.2, 0.17), Vector3(0, 0, 0.012), Vector3(3.2, 1.0, 0.024))
	for i in 12:
		var p := Vector3(-1.42 + i * 0.258, 0.18 if i % 2 else 0.05, 0.026)
		var l := 0.34 + 0.05 * (i % 3)
		k.box("paint_matte", Color(0.04, 0.045, 0.045), p, Vector3(0.075, l + 0.05, 0.002))     # its outline
		if i == 4 or i == 9:
			continue                                          # not everything came back
		k.box("metal", Color(0.36, 0.37, 0.38), p + Vector3(0, -0.06, 0.012), Vector3(0.018, l * 0.6, 0.012))
		match i % 4:
			0:
				k.box("metal", Color(0.25, 0.25, 0.26), p + Vector3(0, l * 0.36, 0.018), Vector3(0.13, 0.045, 0.035))
				k.cyl("wood", Color(0.3, 0.18, 0.08), p + Vector3(0, -l * 0.5, 0.015), p + Vector3(0, l * 0.3, 0.015), 0.013, -1.0, 8)
			1:
				k.torus("metal", Color(0.4, 0.4, 0.42), p + Vector3(0, l * 0.32, 0.014), Vector3.BACK, 0.026, 0.009, 12, 5)
			2:
				k.cyl("plastic_gloss", Color(0.35, 0.2, 0.03), p + Vector3(0, l * 0.12, 0.016), p + Vector3(0, l * 0.45, 0.016), 0.017, -1.0, 10)
			3:
				k.box("plastic_gloss", Color(0.3, 0.03, 0.02), p + Vector3(0.012, l * 0.3, 0.014), Vector3(0.022, l * 0.4, 0.018), Basis(Vector3.BACK, 0.12))
				k.box("plastic_gloss", Color(0.3, 0.03, 0.02), p + Vector3(-0.012, l * 0.3, 0.014), Vector3(0.022, l * 0.4, 0.018), Basis(Vector3.BACK, -0.12))
	k.pop()
	_on(k, Vector3(-4.6, 0, 0.152), Vector3.BACK)             # aprons on their hooks
	k.box("wood", Color(0.16, 0.09, 0.05), Vector3(0, 1.75, 0.02), Vector3(1.5, 0.09, 0.025))
	for i in 4:
		k.cyl("metal", Color(0.35, 0.35, 0.35), Vector3(-0.54 + i * 0.36, 1.75, 0.03), Vector3(-0.54 + i * 0.36, 1.77, 0.09), 0.006, -1.0, 6)
		if i != 2:
			_washing(k, Vector3(-0.54 + i * 0.36, 1.74, 0.08), 0.24, 0.85, Color(0.07, 0.1, 0.16) if i else Color(0.2, 0.15, 0.09), i * 2.1)
	k.pop()
	_on(k, Vector3(-11.83, 2.35, 3.4), Vector3.RIGHT)
	FixtureParts.write(k, "paint_matte", Color(0.09, 0.075, 0.06), "COUNT YOUR TOOLS", Vector3(-1.95, 0, 0), 0.041, 1.05)
	k.pop()
	_on(k, Vector3(-1.69, 0, 6.2), Vector3.LEFT)              # the shelf of finished sets, ready to go out
	for y: float in [1.35, 1.85]:
		k.box("wood", Color(0.2, 0.13, 0.07), Vector3(0, y, 0.15), Vector3(2.2, 0.03, 0.3))
		for s: float in [-0.9, 0.9]:
			k.plate("metal_dark", DARK, Vector3(s, y - 0.015, 0), Vector3.BACK, Vector3.DOWN, PackedVector2Array([Vector2(0, 0), Vector2(0.26, 0), Vector2(0.02, 0.2), Vector2(0, 0.2)]), 0.012)
	for i in 5:
		var c := Vector3(-0.85 + i * 0.42, 1.47, 0.15)          # radios
		k.box("wood", Color(0.22, 0.12, 0.06), c, Vector3(0.32, 0.2, 0.16))
		k.box("cloth", Color(0.3, 0.25, 0.15), c + Vector3(-0.06, 0, 0.081), Vector3(0.16, 0.15, 0.003))
		k.cyl("plastic_gloss", Color(0.5, 0.47, 0.38), c + Vector3(0.09, 0.03, 0.08), c + Vector3(0.09, 0.03, 0.09), 0.035, -1.0, 14)
		if i < 4:                                               # table fans
			var f := Vector3(-0.7 + i * 0.46, 1.865, 0.14)
			k.lathe("paint", Color(0.12, 0.2, 0.2), f, Vector3.UP, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.09, 0.0), Vector2(0.08, 0.03), Vector2(0.015, 0.05), Vector2(0.015, 0.16)]), 14)
			for q: float in [0.05, 0.1, 0.14]:
				k.torus("chrome", Color(0.45, 0.45, 0.45), f + Vector3(0, 0.27, 0.05), Vector3.BACK, q, 0.003, 18, 3)
			for b in 3:
				k.box("paint", Color(0.12, 0.2, 0.2), f + Vector3(0, 0.27, 0.03) + Basis(Vector3.BACK, b * TAU / 3.0) * Vector3(0.06, 0, 0), Vector3(0.1, 0.05, 0.003), Basis(Vector3.BACK, b * TAU / 3.0) * Basis(Vector3.RIGHT, 0.4))
	k.pop()


## The library (x 1.5 … 12, z 0 … 8): silence, a map of the city's river, the alphabet, pictures, papers on sticks.
static func library(k: PartKit) -> void:
	_on(k, Vector3(6.2, 2.45, 7.83), Vector3.FORWARD)
	FixtureParts.write(k, "paint_matte", Color(0.09, 0.075, 0.06), "SILENCE", Vector3(-1.0, 0, 0), 0.05, 1.05)
	k.pop()
	_on(k, Vector3(5.2, 1.85, 0.152), Vector3.BACK)           # the letters chart for those who start with those
	k.box("paint_matte", Color(0.55, 0.52, 0.42), Vector3(0, 0, 0.004), Vector3(1.0, 0.75, 0.003))
	k.words("paint_matte", INK, "READ A LITTLE EVERY DAY", Vector3(0, 0.3, 0.0065), Vector3.RIGHT, Vector3.UP, 0.05)
	var cols := [Color(0.07, 0.18, 0.3), Color(0.3, 0.12, 0.04), Color(0.05, 0.2, 0.08), Color(0.3, 0.22, 0.04)]
	for i in 24:
		var p := Vector3(-0.4 + (i % 6) * 0.16, 0.18 - (i / 6) * 0.15, 0.006)
		k.box("paint_matte", cols[(i * 3 + i / 6) % 4], p, Vector3(0.13, 0.12, 0.001))
		k.words("paint_matte", Color(0.65, 0.63, 0.55), "ABCDEFGHIJKLMNOPQRSTUVWXYZ"[i], p + Vector3(0, 0, 0.0015), Vector3.RIGHT, Vector3.UP, 0.075)
	k.pop()
	_on(k, Vector3(8.4, 1.8, 0.152), Vector3.BACK)             # framed: the harbour, drawn by somebody inside
	k.box("wood", Color(0.18, 0.1, 0.05), Vector3(0, 0, 0.015), Vector3(1.15, 0.75, 0.03))
	k.box("paint_matte", Color(0.24, 0.2, 0.2), Vector3(0, 0.12, 0.032), Vector3(1.05, 0.4, 0.003))
	k.box("paint_matte", Color(0.05, 0.1, 0.14), Vector3(0, -0.2, 0.032), Vector3(1.05, 0.25, 0.003))
	k.cyl("paint_matte", Color(0.6, 0.36, 0.12), Vector3(0.2, 0.05, 0.033), Vector3(0.2, 0.05, 0.035), 0.09, -1.0, 20)
	for i in 3:
		var b := Vector3(-0.32 + i * 0.26, -0.12 - 0.04 * i, 0.036)
		k.box("paint_matte", INK, b, Vector3(0.16, 0.03, 0.001))
		k.plate("paint_matte", Color(0.4, 0.36, 0.28), b + Vector3(0, 0.02, 0), Vector3.RIGHT, Vector3.UP, PackedVector2Array([Vector2(-0.06, 0), Vector2(0.05, 0), Vector2(0.0, 0.14)]), 0.001)
	k.pop()
	_on(k, Vector3(1.7, 1.2, 6.4), Vector3.RIGHT)              # today's papers on sticks
	for i in 4:
		k.cyl("wood", Color(0.25, 0.15, 0.08), Vector3(-0.42, 0.45 - i * 0.24, 0.05 + 0.03 * i), Vector3(0.42, 0.45 - i * 0.24, 0.05 + 0.03 * i), 0.011, -1.0, 6)
		_washing(k, Vector3(0, 0.45 - i * 0.24, 0.05 + 0.03 * i), 0.62, 0.34, Color(0.5, 0.48, 0.42), i * 1.3)
	for s: float in [-0.44, 0.44]:
		k.box("wood", Color(0.2, 0.12, 0.06), Vector3(s, 0.05, 0.05), Vector3(0.03, 1.0, 0.09))
	k.pop()
