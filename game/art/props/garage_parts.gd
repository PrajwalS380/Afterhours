class_name GarageParts
extends RefCounted
## The first night's garage and lane, filled in (D-1575), part by part: a tyre rack, a tool board, an engine on its
## hoist, a parts shelf, welding cylinders on a trolley; and for the lane, a monsoon tarpaulin, a bicycle against the wall
## and a goods lift door with its lamp. Origin on the floor (or wall face), +z out from the wall. Fictional names only.

const STEEL := Color(0.4, 0.41, 0.42)
const DARK := Color(0.06, 0.06, 0.065)
const RUBBER := Color(0.022, 0.022, 0.024)
const WOOD := Color(0.24, 0.15, 0.08)
const CLOTHS := [Color(0.55, 0.52, 0.44), Color(0.08, 0.22, 0.38), Color(0.5, 0.3, 0.05), Color(0.1, 0.3, 0.2), Color(0.32, 0.12, 0.28), Color(0.4, 0.42, 0.45)]


## Two tiers of tyres on an angle-iron rack, 2.4 m wide, 0.7 deep.
static func tyre_rack(k: PartKit) -> void:
	for x: float in [-1.2, 1.2]:
		for z: float in [0.08, 0.62]:
			k.box("metal_dark", Color(0.12, 0.2, 0.26), Vector3(x, 0.95, z), Vector3(0.05, 1.9, 0.05))
	for y: float in [0.22, 1.12]:
		for z: float in [0.14, 0.56]:
			k.cyl("metal_dark", Color(0.12, 0.2, 0.26), Vector3(-1.2, y, z), Vector3(1.2, y, z), 0.025, -1.0, 7)
		for i in 9:
			var c := Vector3(-0.98 + i * 0.245, y + 0.3, 0.35)
			var ax := Vector3(1, 0, 0.05 * sin(i * 2.1 + y)).normalized()
			k.lathe("rubber", RUBBER, c - ax * 0.095, ax, PackedVector2Array([Vector2(0.19, 0.03), Vector2(0.27, 0.0), Vector2(0.315, 0.03), Vector2(0.32, 0.06),
				Vector2(0.31, 0.065), Vector2(0.31, 0.08), Vector2(0.32, 0.085), Vector2(0.32, 0.105), Vector2(0.31, 0.11), Vector2(0.31, 0.125), Vector2(0.32, 0.13),
				Vector2(0.315, 0.16), Vector2(0.27, 0.19), Vector2(0.19, 0.16)]), 22)
			if (i + int(y * 3.0)) % 4 == 0:                                     # some still on their rims
				k.lathe("metal", STEEL, c - ax * 0.04, ax, PackedVector2Array([Vector2(0.0, 0.02), Vector2(0.06, 0.03), Vector2(0.15, 0.0), Vector2(0.19, 0.06)]), 14)


## A painted board of tools, 2.6 × 1.3 m, origin at its middle on the wall: spanners by size, hammers, pliers, saws.
static func tool_board(k: PartKit) -> void:
	k.box("wood", Color(0.12, 0.2, 0.22), Vector3(0, 0, 0.012), Vector3(2.6, 1.3, 0.024))
	for s: float in [-1.0, 1.0]:
		k.box("wood", WOOD, Vector3(0, s * 0.65, 0.02), Vector3(2.68, 0.05, 0.05))
		k.box("wood", WOOD, Vector3(s * 1.31, 0, 0.02), Vector3(0.05, 1.3, 0.05))
	for i in 11:                                                              # combination spanners, small to big
		var l := 0.14 + i * 0.024
		var x := -1.14 + i * 0.125
		k.box("chrome", STEEL.lightened(0.15), Vector3(x, 0.5 - l * 0.5, 0.04), Vector3(0.012 + i * 0.0012, l, 0.008))
		k.torus("chrome", STEEL.lightened(0.15), Vector3(x, 0.5, 0.04), Vector3.BACK, 0.014 + i * 0.0013, 0.005, 10, 5)
		for f: float in [-1.0, 1.0]:
			k.box("chrome", STEEL.lightened(0.15), Vector3(x + f * (0.009 + i * 0.001), 0.5 - l - 0.012, 0.04), Vector3(0.008, 0.028, 0.008), Basis(Vector3.BACK, f * 0.25))
		k.bolt(Vector3(x, 0.522 + i * 0.001, 0.03), Vector3.BACK, 0.006)
	for i in 3:                                                               # hammers
		var x := 0.42 + i * 0.22
		k.cyl("wood", Color(0.42, 0.28, 0.13), Vector3(x, 0.16, 0.05), Vector3(x, 0.5, 0.05), 0.014, 0.012, 8)
		k.box("metal_dark", DARK.lightened(0.1), Vector3(x, 0.5, 0.05), Vector3(0.11 + i * 0.02, 0.035 + i * 0.008, 0.04))
	for i in 6:                                                               # screwdrivers
		var x := -1.12 + i * 0.11
		k.cyl("plastic_gloss", CLOTHS[(i + 1) % 6], Vector3(x, -0.08, 0.05), Vector3(x, 0.03, 0.05), 0.016, 0.013, 8)
		k.cyl("chrome", STEEL, Vector3(x, -0.08, 0.05), Vector3(x, -0.24 - 0.02 * i, 0.05), 0.0045, -1.0, 5)
	for i in 4:                                                               # pliers
		var x := -0.32 + i * 0.17
		for f: float in [-1.0, 1.0]:
			k.tube("plastic_gloss", Color(0.42, 0.06, 0.04) if i % 2 == 0 else Color(0.06, 0.2, 0.4), PackedVector3Array([Vector3(x, -0.08, 0.045), Vector3(x + f * 0.03, -0.14, 0.045), Vector3(x + f * 0.02, -0.24, 0.045)]), 0.008, 6)
		k.box("metal_dark", STEEL.darkened(0.4), Vector3(x, -0.04, 0.045), Vector3(0.026, 0.085, 0.016))
	k.box("metal", STEEL, Vector3(0.7, -0.14, 0.045), Vector3(0.62, 0.09, 0.003))                                   # a saw
	k.box("wood", Color(0.35, 0.2, 0.08), Vector3(1.06, -0.13, 0.045), Vector3(0.12, 0.13, 0.024))
	for i in 3:                                                               # belts and a coil of cable on pegs
		k.torus("rubber", RUBBER, Vector3(-0.95 + i * 0.3, -0.44, 0.05 + i * 0.004), Vector3.BACK, 0.12, 0.009, 22, 5)
	for i in 5:
		k.torus("rubber", Color(0.45, 0.2, 0.03), Vector3(0.25, -0.44 + i * 0.004, 0.04 + i * 0.012), Vector3.BACK, 0.13, 0.007, 22, 5)
	k.push(Transform3D(Basis.IDENTITY, Vector3(0.52, -0.5, 0.026)))
	FixtureParts.write(k, "paint_matte", Color(0.7, 0.66, 0.5), "PUT IT BACK", Vector3(0, 0, 0), 0.0105, 1.3)
	k.pop()


## An engine crane with a four-cylinder engine hanging from its chain. 1.0 wide, 1.5 deep, arm out along +z.
static func hoist(k: PartKit) -> void:
	var paint := Color(0.5, 0.3, 0.03)
	for x: float in [-0.42, 0.42]:
		k.box("paint", paint, Vector3(x, 0.12, 0.1), Vector3(0.08, 0.09, 1.5))
		for z: float in [-0.58, 0.8]:
			k.cyl("rubber", RUBBER, Vector3(x - 0.025, 0.045, z), Vector3(x + 0.025, 0.045, z), 0.045, -1.0, 12)
	k.box("paint", paint, Vector3(0, 0.12, -0.55), Vector3(0.9, 0.09, 0.09))
	k.box("paint", paint, Vector3(0, 0.95, -0.55), Vector3(0.1, 1.6, 0.1))
	k.box("paint", paint, Vector3(0, 1.8, -0.05), Vector3(0.09, 0.1, 1.2), Basis(Vector3.RIGHT, -0.1))
	k.cyl("chrome", STEEL.lightened(0.2), Vector3(0, 1.2, -0.42), Vector3(0, 1.72, -0.1), 0.022, -1.0, 10)
	k.cyl("metal_dark", DARK, Vector3(0, 0.75, -0.5), Vector3(0, 1.25, -0.39), 0.042, -1.0, 12)
	for i in 7:
		k.torus("metal", STEEL, Vector3(0, 1.76 - i * 0.05, 0.5), Vector3.RIGHT if i % 2 == 0 else Vector3.BACK, 0.02, 0.006, 8, 5)
	for s: float in [-1.0, 1.0]:
		k.cyl("metal", STEEL, Vector3(0, 1.42, 0.5), Vector3(0, 1.1, 0.5 + s * 0.22), 0.008, -1.0, 5)
	# the engine: block, sump, head, cover, inlet and exhaust, pulleys, belt, filter, starter
	var e := Vector3(0, 0.85, 0.5)
	var iron := Color(0.16, 0.16, 0.165)
	k.chamfer = 0.015
	k.box("cast", iron, e, Vector3(0.3, 0.3, 0.52))
	k.box("metal_dark", DARK, e + Vector3(0, -0.21, 0), Vector3(0.24, 0.13, 0.46))
	k.box("cast", Color(0.36, 0.37, 0.38), e + Vector3(0, 0.2, 0), Vector3(0.24, 0.12, 0.5))
	k.box("paint", Color(0.06, 0.16, 0.3), e + Vector3(0, 0.285, 0), Vector3(0.17, 0.06, 0.48))
	k.chamfer = 0.0
	for i in 4:
		var z := -0.18 + i * 0.12
		k.tube("metal", Color(0.33, 0.24, 0.17), PackedVector3Array([e + Vector3(0.12, 0.2, z), e + Vector3(0.22, 0.18, z), e + Vector3(0.24, 0.05, z * 0.5)]), 0.022, 8)
		k.tube("cast", Color(0.42, 0.43, 0.44), PackedVector3Array([e + Vector3(-0.12, 0.2, z), e + Vector3(-0.22, 0.24, z), e + Vector3(-0.26, 0.16, z)]), 0.022, 8)
		k.cyl("plastic_gloss", DARK, e + Vector3(0, 0.31, z), e + Vector3(0, 0.36, z), 0.014, -1.0, 7)
		k.tube("rubber", Color(0.02, 0.05, 0.14), PackedVector3Array([e + Vector3(0, 0.36, z), e + Vector3(-0.07, 0.4, z * 0.8), e + Vector3(-0.1, 0.3, -0.26)]), 0.006, 5)
		for s: float in [-1.0, 1.0]:
			k.bolt(e + Vector3(s * 0.151, 0.1 - 0.2 * (i % 2), z), Vector3(s, 0, 0), 0.01)
	for p: Vector3 in [Vector3(0, -0.06, 0.09), Vector3(0.11, 0.1, 0.06), Vector3(-0.1, 0.13, 0.055)]:
		k.lathe("metal", STEEL, e + Vector3(p.x, p.y, 0.26), Vector3.BACK, PackedVector2Array([Vector2(p.z, 0.0), Vector2(p.z * 0.85, 0.018), Vector2(p.z, 0.036), Vector2(p.z * 0.3, 0.036), Vector2(0.0, 0.045)]), 16)
	k.tube("rubber", RUBBER, PackedVector3Array([e + Vector3(-0.08, -0.1, 0.28), e + Vector3(-0.155, 0.12, 0.28), e + Vector3(-0.1, 0.19, 0.28), e + Vector3(0.11, 0.165, 0.28), e + Vector3(0.17, 0.08, 0.28), e + Vector3(0.08, -0.1, 0.28), e + Vector3(0, -0.15, 0.28), e + Vector3(-0.08, -0.1, 0.28)]), 0.008, 5)
	k.cyl("plastic_gloss", Color(0.5, 0.42, 0.3), e + Vector3(-0.15, -0.05, 0.05), e + Vector3(-0.27, -0.09, 0.05), 0.045, -1.0, 12)
	k.cyl("metal_dark", DARK, e + Vector3(0.19, -0.1, -0.2), e + Vector3(0.19, -0.1, 0.02), 0.045, -1.0, 10)


## Steel shelving, 2.4 wide, 0.5 deep, 2.2 high: oil cans, cartons, filters, a battery, bumpers and hub caps.
static func parts_shelf(k: PartKit) -> void:
	for x: float in [-1.18, 0.0, 1.18]:
		for z: float in [0.03, 0.47]:
			k.box("metal_dark", Color(0.2, 0.22, 0.22), Vector3(x, 1.1, z), Vector3(0.04, 2.2, 0.03))
	for y: float in [0.15, 0.7, 1.25, 1.8]:
		k.box("metal", STEEL.darkened(0.35), Vector3(0, y, 0.25), Vector3(2.4, 0.025, 0.5))
	for i in 7:                                                                # oil cans
		var x := -1.06 + i * 0.15
		var c: Color = CLOTHS[(i * 2 + 2) % 6]
		k.box("paint", c, Vector3(x, 1.38, 0.28), Vector3(0.12, 0.23, 0.17))
		k.cyl("metal", STEEL, Vector3(x + 0.03, 1.495, 0.3), Vector3(x + 0.03, 1.525, 0.3), 0.017, -1.0, 8)
		k.box("paint_matte", Color(0.65, 0.6, 0.45), Vector3(x, 1.39, 0.367), Vector3(0.08, 0.09, 0.003))
	for i in 6:                                                                # filters
		k.cyl("paint", Color(0.5, 0.36, 0.06) if i % 2 == 0 else Color(0.08, 0.24, 0.38), Vector3(0.18 + i * 0.16, 1.27, 0.26), Vector3(0.18 + i * 0.16, 1.41, 0.26), 0.055, -1.0, 12)
	for i in 5:                                                                # cartons
		var h := 0.24 + 0.05 * (i % 3)
		k.box("wood", Color(0.34, 0.23, 0.12).darkened(0.08 * (i % 2)), Vector3(-0.98 + i * 0.4, 0.72 + h * 0.5, 0.26 + 0.02 * sin(i * 3.0)), Vector3(0.33, h, 0.36), Basis(Vector3.UP, 0.08 * sin(i * 2.0)))
		k.box("plastic_gloss", Color(0.42, 0.32, 0.2), Vector3(-0.98 + i * 0.4, 0.722 + h, 0.26), Vector3(0.05, 0.003, 0.36))
	for i in 3:                                                                # batteries
		k.box("polymer", DARK, Vector3(-0.95 + i * 0.32, 0.27, 0.26), Vector3(0.26, 0.2, 0.18))
		for s: float in [-1.0, 1.0]:
			k.cyl("metal", STEEL, Vector3(-0.95 + i * 0.32 + s * 0.09, 0.37, 0.28), Vector3(-0.95 + i * 0.32 + s * 0.09, 0.4, 0.28), 0.012, -1.0, 7)
	for i in 4:                                                                # hub caps leaning
		k.lathe("chrome", STEEL.lightened(0.2), Vector3(0.2 + i * 0.27, 0.34, 0.22), Vector3(0, 0.25, 1).normalized(), PackedVector2Array([Vector2(0.17, 0.0), Vector2(0.165, 0.02), Vector2(0.09, 0.035), Vector2(0.05, 0.055), Vector2(0.0, 0.06)]), 18)
	k.tube("chrome", STEEL.lightened(0.15), PackedVector3Array([Vector3(-1.1, 1.86, 0.1), Vector3(-1.0, 1.87, 0.3), Vector3(0.5, 1.87, 0.36), Vector3(0.62, 1.86, 0.15)]), 0.05, 8)   # a bumper
	k.box("wood", Color(0.32, 0.22, 0.12), Vector3(0.95, 1.94, 0.25), Vector3(0.4, 0.26, 0.38))


## Two welding cylinders chained on their trolley, hoses and torch hung over it. 0.7 wide, 0.5 deep.
static func gas_trolley(k: PartKit) -> void:
	for i in 2:
		var x := -0.14 + i * 0.29
		var c := Color(0.03, 0.03, 0.035) if i == 0 else Color(0.3, 0.06, 0.05)
		var h := 1.35 if i == 0 else 1.1
		k.lathe("paint", c, Vector3(x, 0.09, 0.22), Vector3.UP, PackedVector2Array([Vector2(0.12, 0.0), Vector2(0.125, 0.02), Vector2(0.125, h - 0.12), Vector2(0.09, h - 0.03), Vector2(0.04, h), Vector2(0.035, h + 0.05)]), 16)
		k.box("metal", Color(0.5, 0.4, 0.2), Vector3(x, h + 0.17, 0.22), Vector3(0.05, 0.07, 0.05))
		for g: float in [-1.0, 1.0]:
			k.cyl("chrome", STEEL, Vector3(x + g * 0.045, h + 0.19, 0.27), Vector3(x + g * 0.045, h + 0.19, 0.3), 0.035, -1.0, 12)
			k.cyl("paint_matte", Color(0.75, 0.73, 0.66), Vector3(x + g * 0.045, h + 0.19, 0.3), Vector3(x + g * 0.045, h + 0.19, 0.302), 0.03, -1.0, 12)
		k.tube("rubber", Color(0.04, 0.09, 0.2) if i == 0 else Color(0.32, 0.05, 0.04), PackedVector3Array([Vector3(x, h + 0.12, 0.25), Vector3(x + 0.1, h - 0.3, 0.4), Vector3(0.3, 0.45, 0.38), Vector3(0.36, 0.75, 0.3), Vector3(0.33, 1.05, 0.24)]), 0.01, 6)
		k.torus("metal", STEEL, Vector3(x, 0.8, 0.22), Vector3.UP, 0.13, 0.008, 16, 4)
	k.box("metal_dark", DARK, Vector3(0, 0.07, 0.22), Vector3(0.64, 0.03, 0.36))
	for s: float in [-1.0, 1.0]:
		k.cyl("metal_dark", DARK, Vector3(s * 0.3, 0.07, 0.07), Vector3(s * 0.3, 1.2, 0.05), 0.016, -1.0, 7)
		k.lathe("rubber", RUBBER, Vector3(s * 0.34 - 0.025, 0.12, 0.08), Vector3.RIGHT, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.12, 0.0), Vector2(0.12, 0.05), Vector2(0.0, 0.05)]), 14)
	k.cyl("metal_dark", DARK, Vector3(-0.3, 1.2, 0.05), Vector3(0.3, 1.2, 0.05), 0.016, -1.0, 7)


## A monsoon tarpaulin strung across the lane, `l` m on x and 2.6 on z, origin at its middle: sagging where the rain
## collects, eyelets and ropes at the corners, a patch, light folds.
static func tarp(k: PartKit, l: float, col: Color) -> void:
	var rows := []
	for v in 9:
		var row := []
		for u in 17:
			var a := u / 16.0 * 2.0 - 1.0
			var b := v / 8.0 * 2.0 - 1.0
			row.append(Vector3(a * l * 0.44, -0.42 * (1.0 - a * a) * (1.0 - 0.45 * b * b) + 0.02 * sin(u * 2.3 + v) - 0.05 * b, b * 1.3))
		rows.append(row)
	k.grid("polymer", col, rows, false)
	k.grid("polymer", col.darkened(0.3), rows, false, true)
	for a: int in [0, 4, 8, 12, 16]:
		for v: int in [0, 8]:
			var p: Vector3 = rows[v][a]
			k.torus("metal", STEEL, p, Vector3.UP, 0.02, 0.005, 8, 4)
			if a == 0 or a == 16:
				k.cyl("fabric", Color(0.5, 0.42, 0.1), p, Vector3(signf(p.x) * l * 0.5, p.y + 0.12, p.z * 1.05), 0.007, -1.0, 4)


## A black roadster bicycle leaning on the wall behind it: along x, about 1.75 m long.
static func bicycle(k: PartKit) -> void:
	k.push(Transform3D(Basis(Vector3.RIGHT, -0.16), Vector3(0, 0, 0.22)))
	var frame := Color(0.03, 0.05, 0.04)
	for x: float in [-0.56, 0.56]:
		k.torus("rubber", RUBBER, Vector3(x, 0.35, 0), Vector3.BACK, 0.325, 0.019, 30, 6)
		k.torus("chrome", STEEL, Vector3(x, 0.35, 0), Vector3.BACK, 0.303, 0.009, 30, 5)
		k.cyl("chrome", STEEL, Vector3(x, 0.35, -0.045), Vector3(x, 0.35, 0.045), 0.024, -1.0, 9)
		for i in 18:
			var a := i * TAU / 18.0
			k.cyl("chrome", STEEL, Vector3(x, 0.35, 0.03 if i % 2 == 0 else -0.03), Vector3(x + cos(a) * 0.3, 0.35 + sin(a) * 0.3, 0), 0.0016, -1.0, 3, false)
		var guard := PackedVector3Array()
		for i in 11:
			var a := lerpf(-0.15, PI + 0.3, i / 10.0)
			guard.append(Vector3(x + cos(a) * 0.365, 0.35 + sin(a) * 0.365, 0))
		k.tube("paint", frame, guard, 0.02, 5)
	var bb := Vector3(0.08, 0.3, 0)
	var seat := Vector3(0.24, 0.85, 0)
	var head := Vector3(-0.38, 0.92, 0)
	for ab: Array in [[bb, seat], [seat + Vector3(-0.02, -0.06, 0), head], [bb, head + Vector3(0.03, -0.16, 0)], [head, Vector3(-0.42, 0.72, 0)]]:
		k.cyl("paint", frame, ab[0], ab[1], 0.016, -1.0, 9)
	for s: float in [-0.05, 0.05]:
		k.cyl("paint", frame, bb + Vector3(0, 0, s * 0.4), Vector3(0.56, 0.35, s), 0.009, -1.0, 6)
		k.cyl("paint", frame, seat + Vector3(-0.01, -0.06, s * 0.4), Vector3(0.56, 0.35, s), 0.008, -1.0, 6)
		k.cyl("paint", frame, Vector3(-0.42, 0.74, s), Vector3(-0.56, 0.35, s), 0.011, -1.0, 6)
		k.cyl("metal_dark", DARK, Vector3(0.4, 0.8, s * 1.4), Vector3(0.82, 0.8, s * 1.4), 0.006, -1.0, 5)     # carrier
		k.cyl("metal_dark", DARK, Vector3(0.8, 0.8, s * 1.4), Vector3(0.56, 0.35, s), 0.005, -1.0, 5)
	k.cyl("chrome", STEEL, seat, seat + Vector3(0.03, 0.1, 0), 0.012, -1.0, 7)
	k.blob("fabric", Color(0.12, 0.06, 0.03), seat + Vector3(0.04, 0.12, 0), Vector3(0.15, 0.035, 0.085), Basis.IDENTITY, 0.6, 12, 6)
	k.cyl("chrome", STEEL, head, head + Vector3(0.02, 0.13, 0), 0.012, -1.0, 7)
	k.tube("chrome", STEEL, PackedVector3Array([head + Vector3(0.24, 0.1, -0.24), head + Vector3(0.02, 0.13, -0.2), head + Vector3(-0.02, 0.13, 0), head + Vector3(0.02, 0.13, 0.2), head + Vector3(0.24, 0.1, 0.24)]), 0.01, 7)
	for s: float in [-0.24, 0.24]:
		k.cyl("rubber", DARK, head + Vector3(0.14, 0.113, s * 0.95), head + Vector3(0.26, 0.098, s), 0.016, -1.0, 8)
	k.lathe("chrome", Color(0.75, 0.75, 0.7), head + Vector3(-0.08, 0.02, 0), Vector3.LEFT, PackedVector2Array([Vector2(0.03, -0.05), Vector2(0.06, 0.0), Vector2(0.05, 0.01), Vector2(0.0, 0.015)]), 12)
	k.torus("metal", STEEL, bb + Vector3(0, 0, 0.045), Vector3.BACK, 0.09, 0.006, 18, 4)
	k.tube("metal_dark", DARK, PackedVector3Array([bb + Vector3(0, 0.09, 0.045), Vector3(0.56, 0.39, 0.045)]), 0.005, 4)
	for s: float in [-1.0, 1.0]:
		k.cyl("metal", STEEL, bb + Vector3(0, 0, s * 0.06), bb + Vector3(s * 0.12, -s * 0.11, s * 0.075), 0.009, -1.0, 6)
		k.box("rubber", DARK, bb + Vector3(s * 0.12, -s * 0.11, s * 0.12), Vector3(0.09, 0.022, 0.08))
	k.pop()


## A godown's goods door in the brick, 2.6 × 2.7 m, origin on the wall face at the ground: stone frame, sliding plank
## leaf on its rail with rollers, iron straps, hasp and lock, a faded painted number and a bracket lamp above.
static func goods_door(k: PartKit, number: String) -> void:
	var paint := Color(0.1, 0.24, 0.25)
	for s: float in [-1.0, 1.0]:
		k.box("plaster", Color(0.33, 0.31, 0.28), Vector3(s * 1.38, 1.35, 0.03), Vector3(0.18, 2.7, 0.06))
	k.box("plaster", Color(0.33, 0.31, 0.28), Vector3(0, 2.8, 0.04), Vector3(3.1, 0.22, 0.08))
	k.cyl("metal_dark", DARK, Vector3(-1.5, 2.64, 0.13), Vector3(1.9, 2.64, 0.13), 0.022, -1.0, 7)
	for i in 13:
		k.box("wood", paint.darkened(0.1 * ((i * 5) % 3)), Vector3(-1.2 + i * 0.2, 1.3, 0.07), Vector3(0.19, 2.52, 0.04))
	for y: float in [0.35, 1.3, 2.25]:
		k.box("metal_dark", Color(0.15, 0.1, 0.07), Vector3(0, y, 0.096), Vector3(2.5, 0.09, 0.012))
		for i in 7:
			k.bolt(Vector3(-1.2 + i * 0.4, y, 0.1), Vector3.BACK, 0.014, Color(0.2, 0.15, 0.11))
	for x: float in [-0.9, 0.9]:
		k.box("metal_dark", DARK, Vector3(x, 2.56, 0.11), Vector3(0.06, 0.24, 0.02))
		k.cyl("metal", STEEL, Vector3(x, 2.66, 0.1), Vector3(x, 2.66, 0.16), 0.05, -1.0, 12)
	k.box("metal", STEEL, Vector3(1.12, 1.15, 0.12), Vector3(0.2, 0.05, 0.015))
	k.box("metal", Color(0.5, 0.4, 0.16), Vector3(1.15, 1.07, 0.13), Vector3(0.07, 0.08, 0.03))
	k.push(Transform3D(Basis.IDENTITY, Vector3(-0.75, 1.5, 0.093)))
	FixtureParts.write(k, "paint_matte", Color(0.62, 0.58, 0.44), number, Vector3(0, 0, 0), 0.05, 1.5)
	k.pop()
	k.tube("metal_dark", DARK, PackedVector3Array([Vector3(0, 3.1, 0.0), Vector3(0, 3.25, 0.2), Vector3(0, 3.2, 0.45)]), 0.014, 7)
	k.lathe("paint", Color(0.08, 0.2, 0.16), Vector3(0, 3.2, 0.45), Vector3.DOWN, PackedVector2Array([Vector2(0.03, -0.02), Vector2(0.05, 0.03), Vector2(0.19, 0.12), Vector2(0.2, 0.13), Vector2(0.17, 0.12), Vector2(0.03, 0.05)]), 18)
	k.custom_mats["bulb"] = FixtureParts._glow("bazaar_bulb", Color(1.0, 0.78, 0.45), 4.0)
	k.blob("bulb", Color.WHITE, Vector3(0, 3.1, 0.45), Vector3(0.045, 0.055, 0.045), Basis.IDENTITY, 1.0, 8, 6)
