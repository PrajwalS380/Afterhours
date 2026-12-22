class_name BusinessParts
extends RefCounted
## Business fit-out pieces as real things (D-1380), built with PartKit and cached.


## A stack of `n` used car tyres (origin on the floor at the stack's centre): tread blocks, sidewall bulge, a bead
## rim round the hole, each a little off-centre and turned from the one below, worn grey on the shoulders.
static func tyre_stack(k: PartKit, n: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5150
	var rubber := Color(0.035, 0.035, 0.037)
	var y := 0.0
	for i in n:
		var off := Vector3(rng.randf_range(-0.04, 0.04), 0, rng.randf_range(-0.04, 0.04))
		var h := 0.21
		var prof := PackedVector2Array([Vector2(0.21, 0.0), Vector2(0.27, 0.005), Vector2(0.305, 0.03), Vector2(0.315, 0.06),
			Vector2(0.315, h - 0.06), Vector2(0.305, h - 0.03), Vector2(0.27, h - 0.005), Vector2(0.21, h),
			Vector2(0.2, h - 0.03), Vector2(0.2, 0.03)])
		k.lathe("rubber", rubber.lightened(rng.randf_range(0.0, 0.05)), off + Vector3(0, y, 0), Vector3.UP, prof, 32, rng.randf() * TAU, true)
		for g in 32:   # tread grooves across the crown
			var a := TAU * g / 32.0 + i
			var p := off + Vector3(cos(a) * 0.316, y + h * 0.5, sin(a) * 0.316)
			k.box("rubber", Color(0.015, 0.015, 0.016), p, Vector3(0.006, h - 0.1, 0.018), Basis(Vector3.UP, -a))
		k.torus("rubber", Color(0.09, 0.09, 0.09), off + Vector3(0, y + h, 0), Vector3.UP, 0.29, 0.006, 32, 4)   # worn shoulder
		y += h + 0.005


## The counter where the day's work is picked (origin on the floor at its centre, front toward +z; 2.8 × 1.06 × 0.8,
## customers' side +z): `wood` = a varnished shop counter with framed panels, else a grey steel trade counter with a
## kick plate; a top with a bull-nose edge, a cash register (keys, a little green display, the drawer), a ledger, a
## pen and a desk phone.
static func counter(k: PartKit, wood: bool) -> void:
	var body := Color(0.2, 0.12, 0.06) if wood else Color(0.2, 0.21, 0.22)
	var fin := "wood" if wood else "paint_matte"
	k.box(fin, body, Vector3(0, 0.52, -0.02), Vector3(2.6, 0.96, 0.66))
	k.box(fin, body.darkened(0.4), Vector3(0, 0.05, 0.3), Vector3(2.6, 0.1, 0.04))   # kick plate / plinth
	for i in 3:   # framed panels on the front
		var x := -0.87 + i * 0.87
		var pc := Vector3(x, 0.58, 0.322)
		k.box(fin, body.lightened(0.06), pc, Vector3(0.78, 0.7, 0.012))
		for e in [Vector3(0, 0.35, 0), Vector3(0, -0.35, 0)]:
			k.box(fin, body.darkened(0.25), pc + e + Vector3(0, 0, 0.008), Vector3(0.8, 0.03, 0.012))
		for e in [Vector3(0.39, 0, 0), Vector3(-0.39, 0, 0)]:
			k.box(fin, body.darkened(0.25), pc + e + Vector3(0, 0, 0.008), Vector3(0.03, 0.72, 0.012))
	var top := Color(0.26, 0.16, 0.08) if wood else Color(0.32, 0.33, 0.34)
	k.box("wood" if wood else "paint", top, Vector3(0, 1.03, 0), Vector3(2.8, 0.05, 0.8))
	k.cyl("wood" if wood else "paint", top.darkened(0.1), Vector3(-1.4, 1.03, 0.4), Vector3(1.4, 1.03, 0.4), 0.025, -1.0, 8)
	# the till on the left of the work spot (where the old box was)
	var t := Vector3(0.7, 1.055, -0.05)
	k.box("plastic_gloss", Color(0.08, 0.08, 0.085), t + Vector3(0, 0.05, 0), Vector3(0.4, 0.1, 0.36))       # drawer
	k.box("plastic_gloss", Color(0.1, 0.1, 0.105), t + Vector3(0, 0.14, -0.04), Vector3(0.36, 0.1, 0.26), Basis(Vector3.RIGHT, -0.35))
	for r in 4:
		for c in 4:
			k.box("polymer", Color(0.6, 0.6, 0.58) if c < 3 else Color(0.5, 0.2, 0.15),
				t + Vector3(-0.1 + c * 0.05, 0.17 + r * 0.012, 0.03 - r * 0.04), Vector3(0.035, 0.012, 0.03), Basis(Vector3.RIGHT, -0.35))
	k.box("polymer", Color(0.04, 0.04, 0.04), t + Vector3(0, 0.26, -0.16), Vector3(0.2, 0.08, 0.03))
	k.box("polymer", Color(0.2, 0.55, 0.3), t + Vector3(0, 0.26, -0.144), Vector3(0.16, 0.04, 0.004))       # display
	# the ledger and a pen, the phone
	k.box("fabric", Color(0.25, 0.08, 0.06), Vector3(-0.3, 1.07, 0.05), Vector3(0.3, 0.03, 0.22), Basis(Vector3.UP, 0.12))
	k.box("fabric", Color(0.8, 0.77, 0.68), Vector3(-0.3, 1.071, 0.05), Vector3(0.29, 0.026, 0.215), Basis(Vector3.UP, 0.12))
	k.cyl("polymer", Color(0.1, 0.15, 0.5), Vector3(-0.1, 1.06, 0.12), Vector3(-0.02, 1.06, 0.2), 0.004, -1.0, 6)
	var ph := Vector3(-1.0, 1.055, -0.1)
	k.blob("plastic_gloss", Color(0.06, 0.06, 0.065), ph + Vector3(0, 0.035, 0), Vector3(0.11, 0.035, 0.1), Basis(), 0.4, 12, 6)
	k.blob("plastic_gloss", Color(0.06, 0.06, 0.065), ph + Vector3(0, 0.085, -0.02), Vector3(0.11, 0.02, 0.03), Basis(), 0.35, 12, 4)
	k.tube("rubber", Color(0.03, 0.03, 0.03), PackedVector3Array([ph + Vector3(0.1, 0.06, -0.03), ph + Vector3(0.18, 0.02, 0.0),
		ph + Vector3(0.16, 0.0, 0.08), ph + Vector3(0.1, 0.0, 0.1)]), 0.004, 4, false)


## The garage's work wall (origin on the floor at the bench's centre, against a wall toward −z; 5 m wide): a steel
## bench with drawer banks and a thick ply top, a pegboard above with painted tool outlines and the tools hung on
## them (spanners, a hammer, screwdrivers, a saw), a strip light under a shelf, a vice at one end.
static func garage_bench(k: PartKit) -> void:
	var steel := Color(0.12, 0.2, 0.3)
	k.box("paint", steel, Vector3(0, 0.42, 0), Vector3(4.9, 0.84, 0.7))
	for bank: float in [-1.8, 1.8]:   # drawer banks with pulls
		for d in 4:
			var y := 0.12 + d * 0.18
			k.box("paint", steel.lightened(0.08), Vector3(bank, y + 0.08, 0.352), Vector3(1.1, 0.16, 0.01))
			k.box("metal_bright", Color(0.6, 0.6, 0.62), Vector3(bank, y + 0.13, 0.362), Vector3(0.3, 0.02, 0.015))
	k.box("paint_matte", Color(0.03, 0.03, 0.035), Vector3(0, 0.45, 0.33), Vector3(2.2, 0.6, 0.02))   # the open knee space
	k.box("wood", Color(0.3, 0.2, 0.1), Vector3(0, 0.87, 0), Vector3(5.0, 0.06, 0.8))
	k.box("wood", Color(0.36, 0.25, 0.13), Vector3(0, 2.0, -0.34), Vector3(5.0, 1.4, 0.02))   # pegboard
	for r in 12:   # its holes
		k.box("paint_matte", Color(0.12, 0.08, 0.04), Vector3(0, 1.35 + r * 0.11, -0.328), Vector3(4.9, 0.006, 0.002))
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var x := -2.2
	while x < 2.2:   # a row of spanners by size, then a run of other tools, each on a white outline
		var kind := rng.randi() % 4
		var p := Vector3(x, 2.15 + rng.randf_range(-0.25, 0.25), -0.322)
		if kind == 0:
			for s in 5:
				var l := 0.14 + s * 0.03
				k.box("paint_matte", Color(0.85, 0.85, 0.8), p + Vector3(s * 0.05, 0, 0), Vector3(0.03, l + 0.01, 0.001))
				k.box("metal_bright", Color(0.6, 0.6, 0.62), p + Vector3(s * 0.05, 0, 0.008), Vector3(0.018, l, 0.006))
			x += 0.35
		elif kind == 1:   # a hammer
			k.box("paint_matte", Color(0.85, 0.85, 0.8), p, Vector3(0.04, 0.32, 0.001))
			k.cyl("wood", Color(0.5, 0.33, 0.15), p + Vector3(0, -0.15, 0.012), p + Vector3(0, 0.12, 0.012), 0.012, -1.0, 8)
			k.box("metal_dark", Color(0.15, 0.15, 0.16), p + Vector3(0, 0.14, 0.012), Vector3(0.12, 0.035, 0.03))
			x += 0.22
		elif kind == 2:   # screwdrivers
			for s in 4:
				var q := p + Vector3(s * 0.04, 0, 0.012)
				k.cyl("polymer", [Color(0.7, 0.1, 0.05), Color(0.9, 0.7, 0.1)][s % 2], q + Vector3(0, 0.02, 0), q + Vector3(0, 0.12, 0), 0.012, -1.0, 8)
				k.cyl("metal_bright", Color(0.6, 0.6, 0.62), q + Vector3(0, -0.1, 0), q + Vector3(0, 0.02, 0), 0.003, -1.0, 6)
			x += 0.25
		else:   # a hacksaw
			k.box("metal", Color(0.3, 0.3, 0.32), p + Vector3(0.12, 0, 0.01), Vector3(0.3, 0.012, 0.008))
			k.box("metal", Color(0.3, 0.3, 0.32), p + Vector3(0.12, -0.08, 0.01), Vector3(0.3, 0.004, 0.004))
			k.box("polymer", Color(0.1, 0.3, 0.6), p + Vector3(-0.05, -0.05, 0.01), Vector3(0.04, 0.1, 0.02))
			x += 0.42
	k.box("paint", steel, Vector3(0, 2.75, -0.2), Vector3(5.0, 0.03, 0.3))   # shelf over the board
	k.box("plastic_gloss", Color(0.85, 0.85, 0.82), Vector3(0, 2.72, -0.15), Vector3(1.4, 0.03, 0.05))
	for i in 6:   # tins and boxes on the shelf
		k.cyl("paint", [Color(0.5, 0.1, 0.05), Color(0.1, 0.3, 0.15), Color(0.7, 0.55, 0.1)][i % 3],
			Vector3(-2.0 + i * 0.7, 2.765, -0.22), Vector3(-2.0 + i * 0.7, 2.765 + 0.1 + (i % 2) * 0.05, -0.22), 0.05, -1.0, 12)
	var v := Vector3(2.25, 0.9, 0.15)   # the vice
	k.box("cast", Color(0.15, 0.25, 0.4), v + Vector3(0, 0.06, 0), Vector3(0.18, 0.12, 0.2))
	k.box("cast", Color(0.15, 0.25, 0.4), v + Vector3(0, 0.1, 0.14), Vector3(0.16, 0.1, 0.08))
	k.cyl("metal", Color(0.55, 0.55, 0.55), v + Vector3(0, 0.08, 0.18), v + Vector3(0, 0.08, 0.38), 0.01, -1.0, 8)
	k.cyl("metal", Color(0.55, 0.55, 0.55), v + Vector3(-0.1, 0.08, 0.36), v + Vector3(0.1, 0.08, 0.36), 0.006, -1.0, 6)


## The food kitchen line along the back wall (origin on the floor at its centre, wall toward −z; 6 × 0.9 × 0.8):
## steel cabinet doors and a worn steel top, four ring burners with a kettle, a dented aluminium pot, a tea pan and a
## pressure cooker on them, two tall steel urns with brass taps at the right end, a rack of glasses and a gas pipe.
static func kitchen_line(k: PartKit) -> void:
	var steel := Color(0.4, 0.41, 0.42)
	k.box("paint", steel.darkened(0.2), Vector3(0, 0.44, 0), Vector3(6.0, 0.88, 0.78))
	for i in 8:   # cabinet doors with a recessed pull
		var x := -2.62 + i * 0.75
		k.box("paint", steel.darkened(0.1), Vector3(x, 0.45, 0.392), Vector3(0.71, 0.74, 0.008))
		k.box("paint_matte", Color(0.05, 0.05, 0.05), Vector3(x + 0.28, 0.7, 0.397), Vector3(0.03, 0.12, 0.004))
	k.box("paint", steel, Vector3(0, 0.895, 0), Vector3(6.04, 0.03, 0.82))
	k.box("paint", steel, Vector3(0, 0.95, -0.4), Vector3(6.04, 0.1, 0.02))   # up-stand at the wall
	var on := [Vector3(-2.4, 0, 0), Vector3(-1.4, 0, 0), Vector3(-0.4, 0, 0), Vector3(0.6, 0, 0)]
	for i in 4:   # ring burners: a cast trivet and the brass ring
		var c: Vector3 = on[i] + Vector3(0, 0.91, 0.05)
		k.torus("cast", Color(0.12, 0.12, 0.12), c + Vector3(0, 0.03, 0), Vector3.UP, 0.13, 0.012, 20, 6)
		for j in 4:
			var a := TAU * j / 4.0 + 0.4
			k.box("cast", Color(0.1, 0.1, 0.1), c + Vector3(cos(a) * 0.11, 0.04, sin(a) * 0.11), Vector3(0.1, 0.02, 0.02), Basis(Vector3.UP, -a))
		k.torus("metal", Color(0.5, 0.38, 0.15), c + Vector3(0, 0.01, 0), Vector3.UP, 0.06, 0.012, 16, 6)
		k.box("paint_matte", Color(0.06, 0.06, 0.06), c + Vector3(0, 0.0, 0.32), Vector3(0.05, 0.05, 0.03))   # knob
	var pot := Color(0.55, 0.55, 0.56)
	# a kettle (burner 1), a big pot (2), a tea pan with a long handle (3), a pressure cooker (4)
	var b: Vector3 = on[0] + Vector3(0, 0.96, 0.05)
	k.lathe("paint", pot, b, Vector3.UP, PackedVector2Array([Vector2(0.1, 0), Vector2(0.12, 0.05), Vector2(0.11, 0.15),
		Vector2(0.06, 0.2), Vector2(0.03, 0.21)]), 18, 0.0, true)
	k.tube("paint", pot, PackedVector3Array([b + Vector3(0.08, 0.06, 0), b + Vector3(0.16, 0.12, 0), b + Vector3(0.19, 0.17, 0)]), 0.012, 6)
	k.tube("paint_matte", Color(0.05, 0.05, 0.05), PackedVector3Array([b + Vector3(-0.07, 0.19, 0), b + Vector3(-0.04, 0.27, 0),
		b + Vector3(0.04, 0.27, 0), b + Vector3(0.07, 0.19, 0)]), 0.009, 6, false)
	b = on[1] + Vector3(0, 0.96, 0.05)
	k.lathe("paint", pot.darkened(0.1), b, Vector3.UP, PackedVector2Array([Vector2(0.15, 0), Vector2(0.16, 0.02),
		Vector2(0.16, 0.22), Vector2(0.165, 0.23), Vector2(0.155, 0.23)]), 22, 0.0, true)
	k.blob("paint", pot, b + Vector3(0.12, 0.13, 0.08), Vector3(0.03, 0.04, 0.008), Basis(Vector3.UP, 0.6), 0.6, 6, 4)   # a dent
	b = on[2] + Vector3(0, 0.96, 0.05)
	k.lathe("paint", Color(0.3, 0.2, 0.12), b, Vector3.UP, PackedVector2Array([Vector2(0.11, 0), Vector2(0.13, 0.08),
		Vector2(0.125, 0.08), Vector2(0.105, 0.005)]), 18, 0.0, true)
	k.cyl("paint", Color(0.55, 0.32, 0.12), b + Vector3(0, 0.06, 0), b + Vector3(0, 0.062, 0), 0.12, -1.0, 18)   # tea in it
	k.cyl("wood", Color(0.2, 0.12, 0.06), b + Vector3(0.12, 0.07, 0.04), b + Vector3(0.32, 0.09, 0.12), 0.012, -1.0, 6)
	b = on[3] + Vector3(0, 0.96, 0.05)
	k.lathe("paint", pot.lightened(0.1), b, Vector3.UP, PackedVector2Array([Vector2(0.12, 0), Vector2(0.13, 0.02),
		Vector2(0.13, 0.2), Vector2(0.115, 0.21)]), 20, 0.0, true)
	k.blob("plastic_gloss", Color(0.05, 0.05, 0.05), b + Vector3(0.0, 0.225, 0), Vector3(0.12, 0.02, 0.12), Basis(), 0.5, 14, 4)
	k.cyl("plastic_gloss", Color(0.05, 0.05, 0.05), b + Vector3(0.12, 0.2, 0), b + Vector3(0.3, 0.2, 0), 0.016, -1.0, 6)
	k.cyl("paint", Color(0.3, 0.3, 0.3), b + Vector3(0, 0.24, 0), b + Vector3(0, 0.29, 0), 0.012, 0.006, 8)   # whistle
	# the urns at the right end (stand on the counter where the old box was, x 0.8 … 2.0)
	for i in 2:
		var u := Vector3(1.05 + i * 0.5, 0.91, -0.05)
		k.lathe("paint", Color(0.6, 0.61, 0.62), u, Vector3.UP, PackedVector2Array([Vector2(0.13, 0), Vector2(0.17, 0.04),
			Vector2(0.18, 0.55), Vector2(0.15, 0.6), Vector2(0.06, 0.62), Vector2(0.04, 0.68), Vector2(0.0, 0.69)]), 22, 0.0, true)
		k.torus("paint", Color(0.5, 0.5, 0.51), u + Vector3(0, 0.3, 0), Vector3.UP, 0.18, 0.006, 22, 4)
		k.cyl("metal", Color(0.6, 0.45, 0.15), u + Vector3(0, 0.1, 0.17), u + Vector3(0, 0.1, 0.27), 0.012, -1.0, 8)   # brass tap
		k.cyl("metal", Color(0.6, 0.45, 0.15), u + Vector3(0, 0.13, 0.25), u + Vector3(0, 0.07, 0.25), 0.008, -1.0, 6)
	# glasses upside down on a rack, and the gas pipe along the wall
	for i in 8:
		var g := Vector3(-2.7 + i * 0.07, 0.91, -0.28)
		k.lathe("plastic_gloss", Color(0.55, 0.6, 0.6), g, Vector3.UP, PackedVector2Array([Vector2(0.03, 0), Vector2(0.026, 0.09),
			Vector2(0.022, 0.09)]), 10, 0.0, false)
	k.cyl("paint", Color(0.6, 0.5, 0.1), Vector3(-3.0, 1.05, -0.38), Vector3(0.9, 1.05, -0.38), 0.012, -1.0, 8)


## A café table (origin on the floor at its centre; 1 m square, 0.77 high): a laminate top with an aluminium edge,
## a cast pedestal with four feet, a sugar pot and a napkin holder on top.
static func cafe_table(k: PartKit) -> void:
	k.box("wood", Color(0.35, 0.22, 0.12), Vector3(0, 0.75, 0), Vector3(0.98, 0.03, 0.98))
	k.box("metal", Color(0.45, 0.45, 0.46), Vector3(0, 0.75, 0), Vector3(1.0, 0.025, 1.0))
	k.cyl("metal_dark", Color(0.08, 0.08, 0.085), Vector3(0, 0.03, 0), Vector3(0, 0.735, 0), 0.035, -1.0, 12)
	for i in 4:
		var a := TAU * i / 4.0 + PI * 0.25
		k.box("metal_dark", Color(0.08, 0.08, 0.085), Vector3(cos(a) * 0.2, 0.02, sin(a) * 0.2), Vector3(0.42, 0.04, 0.06), Basis(Vector3.UP, -a))
	k.lathe("plastic_gloss", Color(0.85, 0.84, 0.8), Vector3(0.15, 0.765, -0.1), Vector3.UP, PackedVector2Array([Vector2(0.03, 0),
		Vector2(0.04, 0.05), Vector2(0.03, 0.08), Vector2(0.01, 0.09)]), 12, 0.0, true)
	k.box("metal", Color(0.5, 0.5, 0.52), Vector3(-0.1, 0.81, 0.05), Vector3(0.1, 0.09, 0.05))
	k.box("fabric", Color(0.9, 0.9, 0.88), Vector3(-0.1, 0.82, 0.05), Vector3(0.09, 0.1, 0.03))


## A long tea-stall table (origin on the floor at its centre; 1.6 × 0.6, 0.77 high): a scrubbed plank top on steel
## legs with a stretcher, two small steel glasses and a saucer of biscuits on it.
static func stall_table(k: PartKit) -> void:
	k.box("wood", Color(0.34, 0.24, 0.14), Vector3(0, 0.75, 0), Vector3(1.6, 0.04, 0.6))
	for x: float in [-0.72, 0.72]:
		for z: float in [-0.24, 0.24]:
			k.box("paint", Color(0.2, 0.25, 0.22), Vector3(x, 0.365, z), Vector3(0.035, 0.73, 0.035))
		k.box("paint", Color(0.2, 0.25, 0.22), Vector3(x, 0.15, 0), Vector3(0.03, 0.03, 0.5))
	k.box("paint", Color(0.2, 0.25, 0.22), Vector3(0, 0.15, 0), Vector3(1.44, 0.03, 0.03))
	for x: float in [-0.4, 0.25]:
		k.lathe("paint", Color(0.55, 0.56, 0.57), Vector3(x, 0.77, 0.05), Vector3.UP, PackedVector2Array([Vector2(0.025, 0),
			Vector2(0.033, 0.09), Vector2(0.03, 0.09), Vector2(0.022, 0.004)]), 12, 0.0, true)
		k.cyl("paint", Color(0.5, 0.3, 0.12), Vector3(x, 0.84, 0.05), Vector3(x, 0.842, 0.05), 0.029, -1.0, 12)   # chai
	k.cyl("plastic_gloss", Color(0.85, 0.84, 0.8), Vector3(0.0, 0.77, -0.12), Vector3(0.0, 0.78, -0.12), 0.07, -1.0, 16)
	for i in 4:
		k.cyl("wood", Color(0.6, 0.42, 0.18), Vector3(-0.03 + (i % 2) * 0.05, 0.782 + i * 0.006, -0.13 + (i / 2) * 0.03),
			Vector3(-0.03 + (i % 2) * 0.05, 0.788 + i * 0.006, -0.13 + (i / 2) * 0.03), 0.025, -1.0, 12)


## A moulded plastic chair (origin on the floor, seat 0.45 high, front toward +z), the kind every tea stall stacks:
## a dished seat, a slatted back, four flared legs.
static func plastic_chair(k: PartKit, col: Color) -> void:
	k.blob("plastic_gloss", col, Vector3(0, 0.44, 0.02), Vector3(0.22, 0.025, 0.21), Basis(), 0.35, 14, 4)
	for x: float in [-0.19, 0.19]:
		for z: float in [-0.17, 0.19]:
			k.cyl("plastic_gloss", col, Vector3(x * 1.12, 0, z * 1.15), Vector3(x, 0.43, z), 0.02, 0.03, 8)
	var back := Basis(Vector3.RIGHT, -0.18)
	for i in 4:   # slats with gaps
		k.box("plastic_gloss", col, Vector3(0, 0.6 + i * 0.09, -0.2 - i * 0.017), Vector3(0.4, 0.06, 0.02), back)
	for x: float in [-0.21, 0.21]:
		k.cyl("plastic_gloss", col, Vector3(x, 0.44, -0.18), Vector3(x, 0.88, -0.26), 0.018, -1.0, 8)


## A bentwood café chair (origin on the floor, seat 0.46 high, front toward +z).
static func cafe_chair(k: PartKit) -> void:
	var wood := Color(0.22, 0.12, 0.06)
	k.cyl("wood", wood, Vector3(0, 0.44, 0.02), Vector3(0, 0.47, 0.02), 0.2, -1.0, 18)
	for x: float in [-0.15, 0.15]:
		for z: float in [-0.12, 0.16]:
			k.cyl("wood", wood, Vector3(x * 1.15, 0, z * 1.15), Vector3(x, 0.44, z), 0.016, -1.0, 8)
	k.torus("wood", wood, Vector3(0, 0.2, 0.02), Vector3.UP, 0.15, 0.01, 18, 6)
	k.tube("wood", wood, PackedVector3Array([Vector3(-0.16, 0.46, -0.12), Vector3(-0.17, 0.75, -0.18), Vector3(-0.1, 0.9, -0.2),
		Vector3(0.1, 0.9, -0.2), Vector3(0.17, 0.75, -0.18), Vector3(0.16, 0.46, -0.12)]), 0.016, 8)
	k.tube("wood", wood, PackedVector3Array([Vector3(-0.15, 0.62, -0.16), Vector3(0, 0.6, -0.19), Vector3(0.15, 0.62, -0.16)]), 0.012, 6)


## The café's pastry case (origin on the floor at its centre, customers' side +z; 1.6 × 1.15): a panelled base,
## a lit glass case with a curved front, two shelves of pastries and cakes on plates.
static func pastry_case(k: PartKit) -> void:
	k.box("wood", Color(0.2, 0.12, 0.06), Vector3(0, 0.33, 0), Vector3(1.6, 0.66, 0.8))
	k.box("wood", Color(0.14, 0.08, 0.04), Vector3(0, 0.05, 0.38), Vector3(1.6, 0.1, 0.06))
	k.box("metal", Color(0.5, 0.5, 0.52), Vector3(0, 0.67, 0), Vector3(1.62, 0.02, 0.82))
	k.box("plastic_gloss", Color(0.85, 0.84, 0.8), Vector3(0, 0.69, -0.02), Vector3(1.54, 0.02, 0.74))   # white base tray
	k.box("plastic_gloss", Color(0.85, 0.84, 0.8), Vector3(0, 0.92, -0.12), Vector3(1.54, 0.015, 0.45))  # upper shelf
	var rng := RandomNumberGenerator.new()
	rng.seed = 31
	for shelf: Vector2 in [Vector2(0.7, 0.15), Vector2(0.93, -0.12)]:
		for i in 6:
			var p := Vector3(-0.62 + i * 0.25, shelf.x, shelf.y)
			k.cyl("plastic_gloss", Color(0.92, 0.92, 0.9), p, p + Vector3(0, 0.008, 0), 0.09, -1.0, 14)
			var kind := rng.randi() % 3
			if kind == 0:   # a cake slice
				k.box("cloth", Color(0.45, 0.25, 0.12), p + Vector3(0, 0.05, 0), Vector3(0.1, 0.08, 0.08), Basis(Vector3.UP, rng.randf()))
				k.box("cloth", Color(0.9, 0.85, 0.75), p + Vector3(0, 0.095, 0), Vector3(0.1, 0.012, 0.08), Basis(Vector3.UP, rng.randf()))
			elif kind == 1:   # puffs
				for j in 3:
					k.blob("cloth", Color(0.75, 0.5, 0.2), p + Vector3(-0.04 + j * 0.04, 0.03, 0.01 * j), Vector3(0.035, 0.022, 0.03), Basis(), 0.6, 8, 5)
			else:   # a round cake
				k.cyl("cloth", Color(0.35, 0.18, 0.1), p + Vector3(0, 0.008, 0), p + Vector3(0, 0.07, 0), 0.075, -1.0, 16)
				k.cyl("cloth", Color(0.95, 0.9, 0.85), p + Vector3(0, 0.07, 0), p + Vector3(0, 0.08, 0), 0.075, -1.0, 16)
	# the glass itself is left clear (PartKit has no glass): only its curved frame, end ribs and top edge show
	for x: float in [-0.8, 0.8]:
		var path := PackedVector3Array()
		for j in 7:
			var a := PI * 0.5 * j / 6.0
			path.append(Vector3(x, 0.68 + sin(a) * 0.45, 0.4 - (1.0 - cos(a)) * 0.45))
		path.append(Vector3(x, 1.13, -0.4))
		k.tube("metal", Color(0.5, 0.5, 0.52), path, 0.01, 6, false)
	k.cyl("metal", Color(0.5, 0.5, 0.52), Vector3(-0.8, 1.13, -0.05), Vector3(0.8, 1.13, -0.05), 0.01, -1.0, 6)
	k.cyl("metal", Color(0.5, 0.5, 0.52), Vector3(-0.8, 0.68, 0.4), Vector3(0.8, 0.68, 0.4), 0.01, -1.0, 6)
	k.box("metal", Color(0.5, 0.5, 0.52), Vector3(0, 1.13, -0.22), Vector3(1.6, 0.01, 0.35))   # the top
	k.box("plastic_gloss", Color(0.95, 0.92, 0.8), Vector3(0, 1.12, -0.2), Vector3(1.4, 0.015, 0.04))   # strip light


## A chalk menu board (origin at its centre, facing +z; 2.4 × 1.0): a dark board in a wooden frame with lines of
## chalk "writing" and prices, a chalk cup drawn in the corner.
static func menu_board(k: PartKit) -> void:
	k.box("paint_matte", Color(0.035, 0.04, 0.038), Vector3.ZERO, Vector3(2.3, 0.92, 0.02))
	for e in [Vector3(0, 0.48, 0), Vector3(0, -0.48, 0)]:
		k.box("wood", Color(0.3, 0.18, 0.08), e, Vector3(2.4, 0.06, 0.04))
	for e in [Vector3(1.18, 0, 0), Vector3(-1.18, 0, 0)]:
		k.box("wood", Color(0.3, 0.18, 0.08), e, Vector3(0.06, 1.0, 0.04))
	var rng := RandomNumberGenerator.new()
	rng.seed = 404
	k.box("paint_matte", Color(0.75, 0.74, 0.68), Vector3(-0.2, 0.33, 0.012), Vector3(0.9, 0.06, 0.002))   # the heading
	for r in 6:
		var y := 0.16 - r * 0.1
		var x := -1.0
		while x < 0.4:   # words: short chalk dashes
			var w := rng.randf_range(0.06, 0.2)
			k.box("paint_matte", Color(0.65, 0.64, 0.6), Vector3(x + w * 0.5, y, 0.012), Vector3(w, 0.03, 0.002))
			x += w + 0.04
		k.box("paint_matte", Color(0.85, 0.75, 0.4), Vector3(0.85, y, 0.012), Vector3(0.14, 0.03, 0.002))   # price
	k.torus("paint_matte", Color(0.65, 0.64, 0.6), Vector3(0.75, 0.28, 0.012), Vector3(0, 0, 1), 0.08, 0.006, 16, 4)


## A clothes rail (origin on the floor at its centre, rail along z, 1.8 m): two chrome uprights on H feet with
## castors, the rail, and seven garments on wire hangers (kurtas and shirts, each a soft hanging panel with sleeves).
static func clothes_rack(k: PartKit, seed_i: int) -> void:
	var chrome := Color(0.55, 0.56, 0.58)
	for z: float in [-0.85, 0.85]:
		k.cyl("paint", chrome, Vector3(0, 0.06, z), Vector3(0, 1.58, z), 0.016, -1.0, 8)
		k.cyl("paint", chrome, Vector3(-0.28, 0.06, z), Vector3(0.28, 0.06, z), 0.014, -1.0, 8)
		for x: float in [-0.26, 0.26]:
			k.cyl("rubber", Color(0.04, 0.04, 0.04), Vector3(x, 0.03, z - 0.02), Vector3(x, 0.03, z + 0.02), 0.03, -1.0, 10)
	k.cyl("paint", chrome, Vector3(0, 1.58, -0.88), Vector3(0, 1.58, 0.88), 0.014, -1.0, 8)
	var cols := [Color(0.08, 0.12, 0.3), Color(0.45, 0.06, 0.05), Color(0.35, 0.3, 0.12), Color(0.06, 0.22, 0.12),
		Color(0.55, 0.5, 0.42), Color(0.25, 0.08, 0.2), Color(0.1, 0.1, 0.1)]
	var rng := RandomNumberGenerator.new()
	rng.seed = 900 + seed_i
	for i in 7:
		var z := -0.75 + i * 0.25
		var col: Color = cols[(i + seed_i) % cols.size()]
		var long := rng.randf() < 0.5   # a kurta to the knee or a shirt
		var h := 1.0 if long else 0.7
		var tilt := Basis(Vector3.UP, rng.randf_range(-0.12, 0.12))
		k.tube("metal", chrome, PackedVector3Array([Vector3(0, 1.58, z), Vector3(0, 1.52, z)]), 0.003, 4, false)   # hook
		k.tube("metal", chrome, PackedVector3Array([Vector3(-0.21, 1.44, z), Vector3(0, 1.52, z), Vector3(0.21, 1.44, z)]), 0.004, 4, false)
		k.blob("fabric", col, Vector3(0, 1.44 - h * 0.5, z), Vector3(0.22, h * 0.5, 0.03), tilt, 0.25, 12, 8)
		for sx: float in [-1.0, 1.0]:   # sleeves hanging at the sides
			k.blob("fabric", col.darkened(0.08), Vector3(sx * 0.23, 1.2, z), Vector3(0.05, 0.24, 0.025), tilt * Basis(Vector3.BACK, sx * 0.12), 0.4, 8, 6)
		k.box("fabric", col.lightened(0.15), Vector3(0, 1.4, z + 0.03), Vector3(0.012, 0.25, 0.004), tilt)   # placket


## A dress form (origin on the floor): a tripod base, a turned stand, and a female torso form wearing a kurta in
## `col` with a dupatta over one shoulder.
static func mannequin(k: PartKit, col: Color) -> void:
	var dark := Color(0.08, 0.06, 0.05)
	for i in 3:
		var a := TAU * i / 3.0
		k.cyl("wood", dark, Vector3(0, 0.08, 0), Vector3(cos(a) * 0.28, 0.02, sin(a) * 0.28), 0.015, -1.0, 6)
	k.cyl("wood", dark, Vector3(0, 0.08, 0), Vector3(0, 0.82, 0), 0.015, -1.0, 8)
	k.lathe("fabric", col, Vector3(0, 0.8, 0), Vector3.UP, PackedVector2Array([Vector2(0.2, 0), Vector2(0.19, 0.12),
		Vector2(0.15, 0.32), Vector2(0.14, 0.4), Vector2(0.16, 0.5), Vector2(0.17, 0.6), Vector2(0.15, 0.7), Vector2(0.09, 0.76),
		Vector2(0.05, 0.78)]), 20, 0.0, true)
	k.cyl("wood", dark, Vector3(0, 1.58, 0), Vector3(0, 1.66, 0), 0.04, 0.03, 10)   # neck cap
	k.tube("fabric", col.lightened(0.25), PackedVector3Array([Vector3(-0.12, 1.5, 0.12), Vector3(0.02, 1.58, 0.06),
		Vector3(0.12, 1.55, -0.06), Vector3(0.17, 1.3, -0.1), Vector3(0.2, 1.0, -0.08)]), [0.02, 0.025, 0.03, 0.035, 0.04], 8)
	k.box("fabric", Color(0.8, 0.65, 0.2), Vector3(0, 1.45, 0.155), Vector3(0.08, 0.14, 0.004))   # neck embroidery


## The tailor's cutting table (origin on the floor at its centre, 2.0 × 1.0): a heavy top with a measuring rule
## along the edge, a bolt of indigo cloth half unrolled, big shears, chalk and a pin cushion.
static func cutting_table(k: PartKit) -> void:
	k.box("wood", Color(0.3, 0.2, 0.11), Vector3(0, 0.42, 0), Vector3(1.9, 0.84, 0.9))
	k.box("wood", Color(0.38, 0.26, 0.14), Vector3(0, 0.865, 0), Vector3(2.0, 0.05, 1.0))
	k.box("paint", Color(0.8, 0.7, 0.3), Vector3(0, 0.891, 0.47), Vector3(1.9, 0.002, 0.04))   # brass rule
	for i in 19:
		k.box("paint_matte", Color(0.1, 0.08, 0.04), Vector3(-0.9 + i * 0.1, 0.893, 0.475), Vector3(0.004, 0.001, 0.025))
	k.cyl("fabric", Color(0.06, 0.08, 0.2), Vector3(-0.7, 0.96, -0.2), Vector3(-0.7, 0.96, 0.25), 0.07, -1.0, 16)
	k.box("fabric", Color(0.07, 0.09, 0.22), Vector3(0.0, 0.893, 0.0), Vector3(1.3, 0.004, 0.7))
	k.tube("metal_dark", Color(0.08, 0.08, 0.08), PackedVector3Array([Vector3(0.35, 0.9, 0.2), Vector3(0.55, 0.9, 0.1)]), 0.008, 6)
	k.tube("metal_dark", Color(0.08, 0.08, 0.08), PackedVector3Array([Vector3(0.35, 0.9, 0.2), Vector3(0.55, 0.9, 0.28)]), 0.008, 6)
	k.box("metal", Color(0.6, 0.6, 0.62), Vector3(0.25, 0.9, 0.2), Vector3(0.18, 0.006, 0.03), Basis(Vector3.UP, 0.3))
	k.box("paint_matte", Color(0.85, 0.85, 0.82), Vector3(0.6, 0.9, -0.3), Vector3(0.05, 0.01, 0.03))   # tailor's chalk
	k.blob("fabric", Color(0.6, 0.1, 0.1), Vector3(-0.3, 0.92, 0.35), Vector3(0.05, 0.03, 0.05), Basis(), 0.6, 10, 6)


## Pallet racking for the warehouse (origin on the floor at the run's centre, along x; 7.6 long, 0.9 deep):
## punched blue uprights with braced frames and base plates, orange box beams at 1.6 and 2.9 m with safety pins, a
## mesh deck on each level, and a yellow end guard.
static func pallet_racking(k: PartKit) -> void:
	var blue := Color(0.04, 0.12, 0.32)
	var orange := Color(0.55, 0.2, 0.03)
	for x: float in [-3.7, 0.0, 3.7]:
		for z: float in [-0.42, 0.42]:
			k.box("paint", blue, Vector3(x, 1.7, z), Vector3(0.08, 3.4, 0.06))
			for h in 32:   # the punched holes down the front face
				k.box("paint_matte", Color(0.01, 0.01, 0.02), Vector3(x, 0.15 + h * 0.1, z + signf(z) * 0.031), Vector3(0.02, 0.04, 0.002))
			k.box("metal_dark", Color(0.2, 0.2, 0.2), Vector3(x, 0.005, z), Vector3(0.14, 0.01, 0.12))
		for b in 7:   # the frame's zig-zag bracing
			var y0 := 0.2 + b * 0.45
			k.cyl("paint", blue, Vector3(x, y0, -0.39), Vector3(x, y0 + 0.45, 0.39), 0.012, -1.0, 6)
	for y: float in [1.6, 2.9]:
		for z: float in [-0.45, 0.45]:
			k.box("paint", orange, Vector3(0, y - 0.05, z), Vector3(7.4, 0.11, 0.05))
		k.box("metal", Color(0.3, 0.3, 0.32), Vector3(0, y + 0.015, 0), Vector3(7.4, 0.01, 0.86))   # deck
	k.box("paint", Color(0.8, 0.6, 0.05), Vector3(-3.95, 0.2, 0), Vector3(0.1, 0.4, 0.95))   # end guard
	for i in 8:
		k.box("paint_matte", Color(0.05, 0.05, 0.05), Vector3(-3.999, 0.06 + i * 0.05, 0), Vector3(0.002, 0.02, 0.95), Basis(Vector3.RIGHT, 0.6))


## A loaded pallet with a hand pallet truck under it (origin on the floor at the pallet's centre; 1.2 × 1.0).
static func pallet_truck(k: PartKit) -> void:
	var wood := Color(0.42, 0.32, 0.18)
	for z: float in [-0.45, 0.0, 0.45]:
		k.box("raw", wood.darkened(0.1), Vector3(0, 0.05, z), Vector3(1.2, 0.1, 0.1))
	for i in 7:
		k.box("raw", wood, Vector3(-0.55 + i * 0.183, 0.12, 0), Vector3(0.12, 0.03, 1.0))
	for i in 6:   # sacks stacked on it
		k.blob("cloth", Color(0.55, 0.5, 0.38), Vector3(-0.3 + (i % 2) * 0.6, 0.22 + (i / 2) * 0.17, -0.1 + ((i / 2) % 2) * 0.2),
			Vector3(0.28, 0.08, 0.4), Basis(Vector3.UP, (i % 3) * 0.05), 0.4, 12, 6)
	# the truck: forks under the pallet, a red body and a long handle
	var red := Color(0.5, 0.05, 0.03)
	for z: float in [-0.28, 0.28]:
		k.box("paint", red, Vector3(-0.1, 0.05, z), Vector3(1.15, 0.06, 0.16))
	k.box("paint", red, Vector3(0.6, 0.2, 0), Vector3(0.2, 0.3, 0.6))
	k.cyl("paint", red, Vector3(0.65, 0.35, 0), Vector3(1.05, 1.1, 0), 0.02, -1.0, 8)
	k.torus("rubber", Color(0.04, 0.04, 0.04), Vector3(1.07, 1.16, 0), Vector3(1, 0, 0), 0.08, 0.018, 14, 6)
	k.cyl("rubber", Color(0.05, 0.05, 0.05), Vector3(0.65, 0.08, -0.08), Vector3(0.65, 0.08, 0.08), 0.08, -1.0, 14)


## One of the workshop's machines (origin on the floor at its centre, operator side +z), filling the box the fix
## spot uses: "press" a C-frame power press with flywheel and guard, "lathe" a bed lathe with headstock, chuck,
## carriage and tailstock on a cabinet stand, "saw" a table saw with fence and blade guard, "drill" a pillar drill
## with its feed handles and belt cover. Machine green with yellow-black safety edges.
static func machine(k: PartKit, id: String) -> void:
	var green := Color(0.1, 0.2, 0.14)
	var grey := Color(0.25, 0.26, 0.27)
	var steel := Color(0.55, 0.56, 0.58)
	match id:
		"press":
			k.box("paint", green, Vector3(0, 0.35, 0), Vector3(1.0, 0.7, 0.9))
			k.box("paint", green, Vector3(0, 1.15, -0.3), Vector3(0.7, 1.3, 0.3))       # the C frame's back
			k.box("paint", green, Vector3(0, 1.62, 0.0), Vector3(0.7, 0.35, 0.8))        # its head
			k.box("metal", steel, Vector3(0, 0.74, 0.1), Vector3(0.6, 0.08, 0.5))        # bolster
			k.box("metal", steel, Vector3(0, 1.32, 0.1), Vector3(0.3, 0.25, 0.3))         # ram
			k.cyl("paint", grey, Vector3(0.42, 1.55, -0.1), Vector3(0.52, 1.55, -0.1), 0.38, -1.0, 24)   # flywheel
			k.cyl("metal", steel, Vector3(0.4, 1.55, -0.1), Vector3(0.56, 1.55, -0.1), 0.06, -1.0, 12)
			k.box("paint", Color(0.7, 0.55, 0.05), Vector3(0, 1.05, 0.42), Vector3(0.7, 0.5, 0.02))   # guard
			k.box("paint", Color(0.5, 0.06, 0.04), Vector3(0.38, 1.0, 0.43), Vector3(0.08, 0.08, 0.04))   # stop button
		"lathe":
			k.box("paint", green, Vector3(0, 0.4, 0), Vector3(1.7, 0.8, 0.6))
			k.box("paint", grey, Vector3(0, 0.84, 0), Vector3(1.75, 0.08, 0.32))                 # the bed
			k.box("paint", green, Vector3(-0.65, 0.98, 0), Vector3(0.4, 0.3, 0.45))            # headstock
			k.cyl("metal", steel, Vector3(-0.45, 1.0, 0), Vector3(-0.35, 1.0, 0), 0.11, -1.0, 16)   # chuck
			for i in 3:
				var a := TAU * i / 3.0
				k.box("metal_dark", Color(0.2, 0.2, 0.2), Vector3(-0.33, 1.0 + sin(a) * 0.07, cos(a) * 0.07), Vector3(0.03, 0.03, 0.03))
			k.cyl("metal_bright", steel, Vector3(-0.33, 1.0, 0), Vector3(0.2, 1.0, 0), 0.025, -1.0, 10)   # a bar in work
			k.box("paint", grey, Vector3(0.05, 0.95, 0.05), Vector3(0.25, 0.12, 0.4))          # carriage
			k.box("metal_dark", Color(0.12, 0.12, 0.12), Vector3(0.05, 1.03, 0.0), Vector3(0.08, 0.06, 0.12))
			k.cyl("metal", steel, Vector3(0.05, 0.92, 0.26), Vector3(0.05, 0.92, 0.32), 0.05, -1.0, 12)  # handwheel
			k.box("paint", green, Vector3(0.7, 0.98, 0), Vector3(0.22, 0.22, 0.25))            # tailstock
			k.cyl("metal", steel, Vector3(0.59, 1.0, 0), Vector3(0.5, 1.0, 0), 0.025, 0.005, 10)
			k.box("paint", Color(0.7, 0.55, 0.05), Vector3(-0.65, 1.14, 0), Vector3(0.38, 0.02, 0.4))
		"saw":
			k.box("paint", green, Vector3(0, 0.42, 0), Vector3(0.9, 0.84, 0.8))
			k.box("metal", steel, Vector3(0, 0.87, 0), Vector3(1.2, 0.05, 1.0))                 # cast table
			k.box("paint_matte", Color(0.03, 0.03, 0.03), Vector3(0, 0.896, 0), Vector3(0.02, 0.002, 0.4))   # blade slot
			k.cyl("metal_bright", steel.lightened(0.1), Vector3(-0.005, 0.85, 0.0), Vector3(0.005, 0.85, 0.0), 0.15, -1.0, 28)
			k.box("plastic_gloss", Color(0.6, 0.55, 0.1), Vector3(0, 1.05, 0), Vector3(0.12, 0.08, 0.38))   # blade guard
			k.cyl("metal", steel, Vector3(0, 1.09, -0.2), Vector3(0, 1.5, -0.45), 0.02, -1.0, 8)
			k.box("metal", grey, Vector3(0.35, 0.93, 0), Vector3(0.05, 0.07, 0.95))              # rip fence
			k.box("paint", Color(0.5, 0.06, 0.04), Vector3(-0.3, 0.7, 0.41), Vector3(0.1, 0.06, 0.03))
		"drill":
			k.box("paint", green, Vector3(0, 0.04, 0), Vector3(0.6, 0.08, 0.6))                  # base
			k.cyl("metal_bright", steel, Vector3(0, 0.08, -0.15), Vector3(0, 1.6, -0.15), 0.045, -1.0, 12)   # pillar
			k.box("metal", grey, Vector3(0, 0.75, 0.05), Vector3(0.35, 0.04, 0.35))              # table
			k.box("paint", green, Vector3(0, 1.55, 0.0), Vector3(0.32, 0.35, 0.5))              # head
			k.box("paint", green, Vector3(0, 1.8, -0.05), Vector3(0.36, 0.18, 0.6))              # belt cover
			k.cyl("paint", grey, Vector3(0, 1.62, -0.34), Vector3(0, 1.88, -0.34), 0.1, -1.0, 14)   # motor
			k.cyl("metal_bright", steel, Vector3(0, 1.37, 0.08), Vector3(0, 1.12, 0.08), 0.02, -1.0, 8)   # quill
			k.cyl("metal_dark", Color(0.15, 0.15, 0.15), Vector3(0, 1.12, 0.08), Vector3(0, 1.03, 0.08), 0.025, 0.01, 8)   # chuck
			for i in 3:   # the feed handles
				var a := TAU * i / 3.0 + 0.3
				var hub := Vector3(0.17, 1.5, 0.05)
				var tip := hub + Vector3(0.12, sin(a) * 0.2, cos(a) * 0.2)
				k.cyl("metal", steel, hub, tip, 0.008, -1.0, 6)
				k.blob("polymer", Color(0.05, 0.05, 0.05), tip, Vector3(0.022, 0.022, 0.022), Basis(), 0.8, 8, 6)


## The security shutter (origin on the floor at the doorway's centre on the wall face, street toward +z; `w` wide,
## `top` = the housing's centre height): a rounded steel drum housing with end caps and bolts, two channel guide
## rails, and a hand's width of ribbed curtain showing under the housing with its bottom bar and lock lugs.
static func shutter(k: PartKit, w: float, top: float) -> void:
	var steel := Color(0.3, 0.32, 0.34)
	k.blob("paint", steel, Vector3(0, top, 0.35), Vector3(w * 0.5 + 0.15, 0.22, 0.22), Basis(), 0.25, 24, 8)
	for sx: float in [-1.0, 1.0]:
		k.box("paint", steel.darkened(0.15), Vector3(sx * (w * 0.5 + 0.13), top, 0.35), Vector3(0.04, 0.46, 0.46))
		for b in 4:
			var a := TAU * b / 4.0 + 0.4
			k.bolt(Vector3(sx * (w * 0.5 + 0.155), top + sin(a) * 0.15, 0.35 + cos(a) * 0.15), Vector3(sx, 0, 0), 0.01, Color(0.5, 0.5, 0.52))
		var x := sx * (w * 0.5)   # channel rails: back, two flanges
		k.box("paint", steel, Vector3(x, (top - 0.2) * 0.5, 0.2), Vector3(0.09, top - 0.2, 0.02))
		for f: float in [0.15, 0.25]:
			k.box("paint", steel, Vector3(x, (top - 0.2) * 0.5, f), Vector3(0.09, top - 0.2, 0.012), Basis(Vector3.UP, 0.0))
	for i in 6:   # the curtain's ribs
		k.box("paint", steel.lightened(0.08 * (i % 2)), Vector3(0, top - 0.25 - i * 0.04, 0.2), Vector3(w, 0.035, 0.025))
	k.box("paint", steel.darkened(0.25), Vector3(0, top - 0.5, 0.2), Vector3(w, 0.05, 0.05))
	for sx: float in [-0.3, 0.3]:
		k.box("metal", Color(0.5, 0.5, 0.5), Vector3(sx * w, top - 0.55, 0.22), Vector3(0.06, 0.06, 0.04))


## A hidden-room bookcase door (origin on the floor at its centre, room side toward −x; 1.6 wide, 2.3 high): a
## framed shelf unit of box files, ledgers and paint tins, standing a finger proud of the wall.
static func false_shelf(k: PartKit) -> void:
	var wood := Color(0.24, 0.16, 0.1)
	k.box("wood", wood.darkened(0.2), Vector3(0.15, 1.15, 0), Vector3(0.06, 2.3, 1.6))
	for sz: float in [-0.78, 0.78]:
		k.box("wood", wood, Vector3(0, 1.15, sz), Vector3(0.4, 2.3, 0.04))
	var rng := RandomNumberGenerator.new()
	rng.seed = 66
	for s in 5:
		var y := 0.05 + s * 0.52
		k.box("wood", wood, Vector3(0, y, 0), Vector3(0.4, 0.04, 1.56))
		if s == 4:
			continue
		var z := -0.72
		while z < 0.7:
			var kind := rng.randi() % 3
			if kind < 2:   # box files and ledgers standing up
				var t := rng.randf_range(0.05, 0.09)
				var h := rng.randf_range(0.28, 0.36)
				var col: Color = [Color(0.1, 0.2, 0.4), Color(0.45, 0.08, 0.06), Color(0.15, 0.15, 0.14), Color(0.55, 0.45, 0.2)][rng.randi() % 4]
				k.box("fabric", col, Vector3(-0.02, y + 0.02 + h * 0.5, z + t * 0.5), Vector3(0.3, h, t - 0.006),
					Basis(Vector3.RIGHT, rng.randf_range(-0.03, 0.03)))
				k.box("paint_matte", Color(0.85, 0.82, 0.75), Vector3(-0.172, y + 0.02 + h * 0.6, z + t * 0.5), Vector3(0.002, 0.06, t * 0.6))
				z += t
			else:   # a paint tin
				k.cyl("paint", Color(0.5, 0.5, 0.52), Vector3(-0.02, y + 0.02, z + 0.1), Vector3(-0.02, y + 0.2, z + 0.1), 0.09, -1.0, 14)
				z += 0.22


## The escape exit (origin on the floor at the door's centre, room side toward +x; 1.1 wide, 2.2 high): a steel
## fire door in a pressed frame with a push bar, closer arm and hinges.
static func exit_door(k: PartKit) -> void:
	var grey := Color(0.2, 0.23, 0.26)
	k.box("paint", grey, Vector3(0, 1.1, 0), Vector3(0.05, 2.2, 1.06))
	for sz: float in [-0.58, 0.58]:
		k.box("paint", grey.darkened(0.3), Vector3(0.02, 1.12, sz), Vector3(0.1, 2.24, 0.06))
	k.box("paint", grey.darkened(0.3), Vector3(0.02, 2.24, 0), Vector3(0.1, 0.06, 1.22))
	for y: float in [0.3, 1.1, 1.9]:
		k.cyl("metal", Color(0.4, 0.4, 0.42), Vector3(0.04, y - 0.07, -0.53), Vector3(0.04, y + 0.07, -0.53), 0.015, -1.0, 8)
	k.box("paint", Color(0.7, 0.7, 0.72), Vector3(0.1, 1.0, 0.0), Vector3(0.05, 0.06, 0.86))   # push bar
	for sz: float in [-0.4, 0.4]:
		k.box("paint", Color(0.3, 0.3, 0.32), Vector3(0.06, 1.0, sz), Vector3(0.07, 0.12, 0.08))
	k.box("paint", Color(0.3, 0.3, 0.32), Vector3(0.06, 2.12, -0.3), Vector3(0.08, 0.08, 0.35))   # closer
	k.cyl("paint", Color(0.3, 0.3, 0.32), Vector3(0.08, 2.12, -0.15), Vector3(0.12, 2.18, 0.1), 0.012, -1.0, 6)


## The business safe (origin on the floor at its centre, door toward +z; 0.8 × 1.0 × 0.7): a heavy body with
## rounded edges on a plinth, an inset door with hinges, a brass plate, a dial and a three-spoke handle.
static func floor_safe(k: PartKit) -> void:
	var body := Color(0.08, 0.1, 0.09)
	k.chamfer = 0.02
	k.box("paint", body, Vector3(0, 0.53, 0), Vector3(0.8, 0.94, 0.7))
	k.chamfer = 0.0
	k.box("paint", Color(0.05, 0.05, 0.05), Vector3(0, 0.03, 0), Vector3(0.74, 0.06, 0.64))
	k.box("paint", body.lightened(0.04), Vector3(0, 0.53, 0.352), Vector3(0.66, 0.8, 0.012))
	for y: float in [0.3, 0.76]:
		k.cyl("paint", Color(0.05, 0.05, 0.05), Vector3(0.36, y - 0.06, 0.36), Vector3(0.36, y + 0.06, 0.36), 0.02, -1.0, 8)
	k.box("paint", Color(0.7, 0.55, 0.2), Vector3(0, 0.85, 0.36), Vector3(0.22, 0.06, 0.004))
	k.cyl("paint", Color(0.7, 0.68, 0.6), Vector3(-0.08, 0.6, 0.358), Vector3(-0.08, 0.6, 0.39), 0.07, 0.065, 20)
	k.cyl("paint", Color(0.15, 0.15, 0.15), Vector3(-0.08, 0.6, 0.39), Vector3(-0.08, 0.6, 0.41), 0.025, -1.0, 10)
	for i in 12:
		var a := TAU * i / 12.0
		k.box("paint_matte", Color(0.1, 0.1, 0.1), Vector3(-0.08 + cos(a) * 0.058, 0.6 + sin(a) * 0.058, 0.391), Vector3(0.004, 0.012, 0.002))
	var hc := Vector3(0.15, 0.45, 0.36)
	k.cyl("paint", Color(0.6, 0.6, 0.62), hc, hc + Vector3(0, 0, 0.05), 0.025, -1.0, 10)
	for i in 3:
		var a := TAU * i / 3.0 + 0.5
		k.cyl("paint", Color(0.6, 0.6, 0.62), hc + Vector3(0, 0, 0.05), hc + Vector3(cos(a) * 0.1, sin(a) * 0.1, 0.05), 0.008, -1.0, 6)
		k.blob("paint", Color(0.1, 0.1, 0.1), hc + Vector3(cos(a) * 0.11, sin(a) * 0.11, 0.05), Vector3(0.016, 0.016, 0.016), Basis(), 0.8, 8, 6)


## A wall gun rack (origin at the rack's centre on the floor line against the wall, room side toward +x; 2.0 m along
## z): a dark plank backboard, a felt-lined butt tray below and a notched holding bar above, a padlocked chain.
static func gun_rack(k: PartKit) -> void:
	var wood := Color(0.16, 0.1, 0.06)
	k.box("wood", wood, Vector3(-0.12, 1.3, 0), Vector3(0.04, 1.8, 2.0))
	for sz: float in [-1.0, 1.0]:
		k.box("wood", wood.darkened(0.2), Vector3(0, 1.3, sz * 0.98), Vector3(0.28, 1.8, 0.04))
	k.box("wood", wood, Vector3(0.02, 0.5, 0), Vector3(0.24, 0.06, 1.96))
	k.box("fabric", Color(0.08, 0.18, 0.1), Vector3(0.02, 0.535, 0), Vector3(0.22, 0.01, 1.94))   # green felt
	k.box("wood", wood, Vector3(0.02, 1.75, 0), Vector3(0.22, 0.05, 1.96))
	for i in 4:   # notches in the holding bar
		k.box("paint_matte", Color(0.03, 0.02, 0.01), Vector3(0.1, 1.776, -0.68 + i * 0.45), Vector3(0.08, 0.004, 0.06))
	var chain := PackedVector3Array()
	for i in 11:
		var t := i / 10.0
		chain.append(Vector3(0.14, 1.35 - sin(PI * t) * 0.12, -0.95 + 1.9 * t))
	k.tube("metal", Color(0.4, 0.4, 0.42), chain, 0.008, 6, false)
	k.box("paint", Color(0.6, 0.45, 0.15), Vector3(0.15, 1.2, 0.0), Vector3(0.03, 0.08, 0.06))


## A folding army cot (origin on the floor at its centre, 1.9 along x): steel X legs, side rails, a sagging olive
## canvas bed, a rolled grey blanket and a pillow.
static func army_cot(k: PartKit) -> void:
	var steel := Color(0.12, 0.14, 0.1)
	var canvas := Color(0.18, 0.2, 0.12)
	for sz: float in [-0.36, 0.36]:
		k.cyl("paint", steel, Vector3(-0.95, 0.4, sz), Vector3(0.95, 0.4, sz), 0.016, -1.0, 8)
	for x: float in [-0.8, 0.0, 0.8]:   # X legs
		k.cyl("paint", steel, Vector3(x - 0.12, 0.02, -0.36), Vector3(x + 0.12, 0.4, 0.36), 0.012, -1.0, 6)
		k.cyl("paint", steel, Vector3(x - 0.12, 0.02, 0.36), Vector3(x + 0.12, 0.4, -0.36), 0.012, -1.0, 6)
	var rows := []
	for j in 7:
		var z := lerpf(-0.36, 0.36, j / 6.0)
		var row := []
		for i in 9:
			var x := lerpf(-0.92, 0.92, i / 8.0)
			var sag := 0.06 * sin(PI * j / 6.0) * sin(PI * i / 8.0)
			row.append(Vector3(x, 0.41 - sag, z))
		rows.append(row)
	k.grid("fabric", canvas, rows, false, false, func(_p: Vector3) -> Vector3: return Vector3.UP)
	k.cyl("fabric", Color(0.3, 0.3, 0.3), Vector3(0.65, 0.43, -0.3), Vector3(0.65, 0.43, 0.3), 0.09, -1.0, 14)   # rolled blanket
	k.blob("fabric", Color(0.55, 0.53, 0.48), Vector3(-0.72, 0.43, 0), Vector3(0.16, 0.05, 0.25), Basis(), 0.45, 12, 6)


## The two-key vault door (origin on the floor at its centre on the wall face, room side +z; 1.6 × 2.2): a thick
## stepped frame, a heavy door with a handwheel, two key cylinders (their glow is the room's), riveted plates and
## the locking bolts showing at the edge.
static func vault_door(k: PartKit) -> void:
	var steel := Color(0.16, 0.17, 0.18)
	k.box("paint", steel.darkened(0.3), Vector3(0, 1.1, 0.0), Vector3(1.7, 2.24, 0.2))
	for e in [[Vector3(0, 2.15, 0.11), Vector3(1.7, 0.12, 0.04)], [Vector3(0, 0.05, 0.11), Vector3(1.7, 0.1, 0.04)],
			[Vector3(-0.79, 1.1, 0.11), Vector3(0.12, 2.2, 0.04)], [Vector3(0.79, 1.1, 0.11), Vector3(0.12, 2.2, 0.04)]]:
		k.box("paint", steel.lightened(0.05), e[0], e[1])
	k.box("paint", steel, Vector3(0, 1.1, 0.12), Vector3(1.42, 1.98, 0.04))
	for r in 3:
		for c in 2:
			k.box("paint", steel.lightened(0.03), Vector3(-0.35 + c * 0.7, 0.45 + r * 0.65, 0.145), Vector3(0.62, 0.58, 0.01))
	for y: float in [0.4, 1.1, 1.8]:   # the locking bolts showing at the right edge
		k.cyl("metal", Color(0.5, 0.5, 0.52), Vector3(0.68, y, 0.13), Vector3(0.79, y, 0.13), 0.035, -1.0, 12)
	var wc := Vector3(0, 1.45, 0.16)
	k.torus("paint", Color(0.5, 0.5, 0.52), wc + Vector3(0, 0, 0.08), Vector3(0, 0, 1), 0.22, 0.018, 24, 8)
	k.cyl("paint", Color(0.5, 0.5, 0.52), wc, wc + Vector3(0, 0, 0.09), 0.05, -1.0, 12)
	for i in 5:
		var a := TAU * i / 5.0
		k.cyl("paint", Color(0.5, 0.5, 0.52), wc + Vector3(0, 0, 0.08), wc + Vector3(cos(a) * 0.22, sin(a) * 0.22, 0.08), 0.01, -1.0, 6)
	for dx: float in [-0.35, 0.35]:   # the key cylinders round each glowing slot
		k.torus("metal", Color(0.6, 0.5, 0.25), Vector3(dx, 1.2, 0.145), Vector3(0, 0, 1), 0.1, 0.015, 18, 6)


# ---------------------------------------------------------------- courier and warehouse stock (D-1411)

const CARD := Color(0.36, 0.22, 0.1)


## One cardboard parcel (centre of its base at `at`, `s` its size): a box with taped seams, a white shipping label
## with a barcode block, a printed handling mark on some.
static func parcel(k: PartKit, at: Vector3, s: Vector3, yaw: float, seed_i: int) -> void:
	var b := Basis(Vector3.UP, yaw)
	var tone := CARD.lightened(0.08 * float(seed_i % 3)).darkened(0.06 * float(seed_i % 2))
	k.box("cloth", tone, at + Vector3(0, s.y * 0.5, 0), s, b)
	k.box("plastic_gloss", Color(0.42, 0.3, 0.15), at + Vector3(0, s.y + 0.001, 0), Vector3(0.05, 0.002, s.z + 0.004), b)   # tape
	k.box("plastic_gloss", Color(0.42, 0.3, 0.15), at + b * Vector3(0, s.y - 0.04, s.z * 0.5 + 0.001), Vector3(0.05, 0.08, 0.002), b)
	if seed_i % 3 != 2:
		var lab := at + b * Vector3(s.x * 0.15, s.y * 0.5, s.z * 0.5 + 0.002)
		k.box("paint", Color(0.85, 0.85, 0.82), lab, Vector3(minf(0.12, s.x * 0.5), minf(0.08, s.y * 0.5), 0.002), b)
		k.box("paint_matte", Color(0.03, 0.03, 0.03), lab + b * Vector3(0, -0.015, 0.001), Vector3(minf(0.08, s.x * 0.35), 0.015, 0.001), b)
	if seed_i % 4 == 1:
		k.box("paint_matte", Color(0.06, 0.06, 0.06), at + b * Vector3(-s.x * 0.25, s.y * 0.6, s.z * 0.5 + 0.002), Vector3(0.05, 0.05, 0.001), b)


## A steel boltless shelving bay 1.8 × 2.4 × 0.5 (foot centre, the open front +z): slotted angle uprights with feet,
## four particle-board shelves on beams, loaded with parcels of all sizes, a few grey poly mailers, a bay tag.
static func parcel_shelf(k: PartKit, seed_i: int) -> void:
	var steel := Color(0.12, 0.13, 0.14)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_i
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			k.box("paint", steel, Vector3(sx * 0.88, 1.2, sz * 0.23), Vector3(0.04, 2.4, 0.04))
			for h in 24:
				k.box("paint_matte", Color(0.02, 0.02, 0.02), Vector3(sx * 0.88, 0.1 + h * 0.095, sz * 0.23 + sz * 0.0205), Vector3(0.012, 0.03, 0.001))
			k.box("rubber", Color(0.03, 0.03, 0.03), Vector3(sx * 0.88, 0.005, sz * 0.23), Vector3(0.06, 0.01, 0.06))
	for s in 4:
		var y := 0.12 + s * 0.68
		for sz: float in [-1.0, 1.0]:
			k.box("paint", steel, Vector3(0, y - 0.03, sz * 0.23), Vector3(1.72, 0.05, 0.02))
		k.box("wood", Color(0.4, 0.33, 0.24), Vector3(0, y, 0), Vector3(1.72, 0.018, 0.46))
		if s == 3:
			continue
		var x := -0.82
		var i := 0
		while x < 0.78:
			var w := rng.randf_range(0.22, 0.48)
			if x + w > 0.84:
				break
			var h := rng.randf_range(0.15, 0.45)
			if rng.randf() < 0.18:   # a poly mailer lying flat
				k.blob("plastic_gloss", Color(0.28, 0.29, 0.3), Vector3(x + w * 0.5, y + 0.03, 0.02), Vector3(w * 0.5, 0.02, 0.17), Basis(), 0.35, 8, 4)
			else:
				parcel(k, Vector3(x + w * 0.5, y + 0.009, 0.0), Vector3(w - 0.02, h, rng.randf_range(0.25, 0.42)), rng.randf_range(-0.06, 0.06), seed_i + i)
				if h < 0.25 and rng.randf() < 0.5:
					parcel(k, Vector3(x + w * 0.5, y + 0.009 + h, 0.0), Vector3(w * 0.7, rng.randf_range(0.1, 0.2), 0.25), rng.randf_range(-0.2, 0.2), seed_i + i + 7)
			x += w + 0.02
			i += 1
	k.box("paint", Color(0.85, 0.7, 0.05), Vector3(-0.6, 2.2, 0.25), Vector3(0.15, 0.08, 0.004))   # bay tag


## The sorting table 3.0 × 1.2 (foot centre, the packer's side +z): a steel frame with a lower shelf, a thick ply
## top worn pale in the middle, parcels waiting, a handheld scanner in its cradle, a label printer, a tape gun and
## a roll of bubble wrap.
static func sorting_table(k: PartKit) -> void:
	var steel := Color(0.25, 0.27, 0.28)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			k.box("paint", steel, Vector3(sx * 1.42, 0.43, sz * 0.54), Vector3(0.05, 0.86, 0.05))
		k.box("paint", steel, Vector3(sx * 1.42, 0.2, 0), Vector3(0.04, 0.04, 1.08))
	k.box("paint", steel, Vector3(0, 0.82, 0.54), Vector3(2.84, 0.06, 0.04))
	k.box("paint", steel, Vector3(0, 0.82, -0.54), Vector3(2.84, 0.06, 0.04))
	k.box("wood", Color(0.38, 0.28, 0.16), Vector3(0, 0.87, 0), Vector3(3.0, 0.04, 1.2))
	k.box("wood", Color(0.45, 0.35, 0.22), Vector3(0.2, 0.8905, 0.1), Vector3(1.4, 0.001, 0.6))   # worn patch
	k.box("wood", Color(0.3, 0.22, 0.12), Vector3(0, 0.22, 0), Vector3(2.84, 0.025, 1.04))   # lower shelf
	for i in 5:
		parcel(k, Vector3(-1.1 + i * 0.55, 0.89, -0.05 + 0.08 * float(i % 2)), Vector3(0.4, 0.3 - 0.04 * float(i % 3), 0.35), 0.1 * (i - 2), 40 + i)
	for i in 3:
		parcel(k, Vector3(-0.9 + i * 0.7, 0.2325, 0.0), Vector3(0.55, 0.35, 0.5), 0.05 * i, 60 + i)
	k.box("polymer", Color(0.08, 0.08, 0.09), Vector3(1.2, 0.94, 0.4), Vector3(0.22, 0.1, 0.25))   # label printer
	k.box("paint", Color(0.85, 0.85, 0.82), Vector3(1.2, 0.97, 0.53), Vector3(0.1, 0.002, 0.06))
	k.box("polymer", Color(0.85, 0.6, 0.05), Vector3(0.7, 0.9, 0.42), Vector3(0.08, 0.04, 0.16))   # scanner cradle
	k.box("polymer", Color(0.1, 0.1, 0.1), Vector3(0.7, 0.95, 0.42), Vector3(0.06, 0.08, 0.14), Basis(Vector3.RIGHT, 0.4))
	k.cyl("polymer", Color(0.6, 0.1, 0.05), Vector3(-0.4, 0.89, 0.45), Vector3(-0.4, 0.98, 0.45), 0.05, -1.0, 10)   # tape gun roll
	k.box("polymer", Color(0.6, 0.1, 0.05), Vector3(-0.4, 0.93, 0.36), Vector3(0.04, 0.03, 0.18))
	k.cyl("plastic_gloss", Color(0.6, 0.62, 0.62), Vector3(-1.4, 0.95, -0.2), Vector3(-1.4, 0.95, 0.3), 0.06, -1.0, 12)   # bubble wrap


## A stack of blue plastic totes (foot centre, `s` the stack's size): ribbed walls, hand holes in the ends, lids
## nested, a stock card on the front one.
static func tote_stack(k: PartKit, s: Vector3) -> void:
	var blue := Color(0.03, 0.1, 0.3)
	var n := maxi(1, int(round(s.y / 0.32)))
	var h := s.y / float(n)
	for i in n:
		var y := i * h
		k.box("plastic_gloss", blue, Vector3(0, y + h * 0.5, 0), Vector3(s.x - 0.02 * float(i % 2 == 0), h - 0.01, s.z))
		for r in 5:
			k.box("plastic_gloss", blue.darkened(0.15), Vector3(-s.x * 0.4 + r * s.x * 0.2, y + h * 0.5, s.z * 0.5 + 0.005), Vector3(0.02, h - 0.05, 0.01))
		k.box("plastic_gloss", blue.lightened(0.05), Vector3(0, y + h - 0.012, 0), Vector3(s.x + 0.02, 0.024, s.z + 0.02))   # rim
		for sx: float in [-1.0, 1.0]:
			k.box("paint_matte", Color(0.01, 0.01, 0.02), Vector3(sx * (s.x * 0.5 + 0.001), y + h * 0.7, 0), Vector3(0.002, 0.05, 0.14))
	k.box("paint", Color(0.85, 0.84, 0.8), Vector3(-s.x * 0.25, h * 0.6, s.z * 0.5 + 0.012), Vector3(0.12, 0.08, 0.002))


## The shop window's frame (D-1415; origin at the sill's middle, the 3.6 × 2.0 glass above it, the street +z): an
## aluminium frame with a centre mullion and a transom, a sloped sill with a drip, a strip of vinyl lettering and
## the corner sticker of a card-payment sign, grime in the bottom corners.
static func window_frame(k: PartKit) -> void:
	var alu := Color(0.36, 0.37, 0.38)
	for sx: float in [-1.0, 1.0]:
		k.box("metal", alu, Vector3(sx * 1.78, 1.0, 0), Vector3(0.06, 2.0, 0.1))
	k.box("metal", alu, Vector3(0, 1.98, 0), Vector3(3.62, 0.06, 0.1))
	k.box("metal", alu, Vector3(0, 0.03, 0), Vector3(3.62, 0.06, 0.1))
	k.box("metal", alu, Vector3(0, 1.0, 0), Vector3(0.05, 1.94, 0.09))
	k.box("metal", alu, Vector3(0, 1.6, 0), Vector3(3.5, 0.04, 0.08))
	k.box("paint_matte", Color(0.22, 0.21, 0.2), Vector3(0, -0.03, 0.12), Vector3(3.8, 0.05, 0.22), Basis(Vector3.RIGHT, 0.12))   # sill
	k.box("paint", Color(0.82, 0.8, 0.72), Vector3(-0.9, 1.3, 0.03), Vector3(1.3, 0.05, 0.002))   # vinyl lettering
	k.box("paint", Color(0.82, 0.8, 0.72), Vector3(-0.9, 1.22, 0.03), Vector3(0.9, 0.03, 0.002))
	k.box("paint", Color(0.1, 0.25, 0.55), Vector3(1.55, 0.2, 0.03), Vector3(0.14, 0.1, 0.002))
	for sx: float in [-1.0, 1.0]:
		k.box("paint_matte", Color(0.08, 0.07, 0.06), Vector3(sx * 1.6, 0.1, 0.03), Vector3(0.25, 0.1, 0.002))


## A drive-on car ramp, lowered (D-1425; origin at its foot centre, 2.6 × 5.0 along z, 0.16 high, the car's tail at
## +z): two chequer-plate runways with turned-up lips, cross beams between them, hinged approach plates at the tail,
## wheel stops at the nose, yellow-and-black edges, a hydraulic pump unit on its hose, oil drips under.
static func car_ramp(k: PartKit) -> void:
	var steel := Color(0.16, 0.16, 0.155)
	var yel := Color(0.55, 0.38, 0.0)
	for s: float in [-1.0, 1.0]:
		var x := s * 0.72
		k.box("metal", steel, Vector3(x, 0.08, 0), Vector3(0.62, 0.16, 5.0))
		for i in 22:
			for j in 3:
				k.box("metal", steel.lightened(0.06), Vector3(x - 0.2 + j * 0.2, 0.162, -2.4 + i * 0.228), Vector3(0.06, 0.006, 0.016),
					Basis(Vector3.UP, PI * 0.25 * (1.0 if (i + j) % 2 == 0 else -1.0)))
		for e: float in [-1.0, 1.0]:
			k.box("metal", steel.darkened(0.2), Vector3(x + e * 0.32, 0.12, 0), Vector3(0.03, 0.24, 5.0))   # the lips
			for t in 20:
				k.box("paint", yel if t % 2 == 0 else Color(0.02, 0.02, 0.02), Vector3(x + e * 0.336, 0.12, -2.375 + t * 0.25), Vector3(0.004, 0.2, 0.25))
		k.box("metal", steel.darkened(0.1), Vector3(x, 0.08, 2.8), Vector3(0.6, 0.02, 0.62), Basis(Vector3.RIGHT, 0.26))   # approach plate
		k.cyl("metal", steel.darkened(0.3), Vector3(x - 0.3, 0.155, 2.5), Vector3(x + 0.3, 0.155, 2.5), 0.02, -1.0, 6)   # its hinge
		k.box("paint", yel, Vector3(x, 0.24, -2.42), Vector3(0.56, 0.16, 0.12))   # wheel stop
	for z: float in [-2.0, -0.6, 0.8, 2.2]:
		k.box("metal", steel.darkened(0.25), Vector3(0, 0.06, z), Vector3(0.84, 0.1, 0.14))
	# The pump unit by the tail, its hose snaking in.
	k.box("paint", Color(0.08, 0.2, 0.45), Vector3(1.45, 0.25, 2.2), Vector3(0.3, 0.5, 0.35))
	k.box("metal", Color(0.3, 0.3, 0.3), Vector3(1.45, 0.52, 2.2), Vector3(0.2, 0.04, 0.25))
	k.cyl("metal", Color(0.3, 0.3, 0.3), Vector3(1.45, 0.4, 2.02), Vector3(1.45, 0.4, 1.97), 0.03, -1.0, 8)   # gauge
	k.tube("rubber", Color(0.02, 0.02, 0.02), PackedVector3Array([Vector3(1.3, 0.05, 2.2), Vector3(1.15, 0.03, 1.8),
		Vector3(1.1, 0.03, 1.2), Vector3(1.02, 0.05, 0.6)]), 0.015, 6, false)
	for i in 4:
		k.blob("paint_matte", Color(0.015, 0.015, 0.012), Vector3(-0.2 + i * 0.15, 0.003, -1.0 + i * 0.4), Vector3(0.1 + i * 0.02, 0.002, 0.08), Basis(), 0.9, 8, 3)


## A tiled splashback (D-1425; origin at its middle on the wall, `w` × `h`, facing +z): white glazed tiles with grout
## lines, a row of blue border tiles, grease darkening near the burners, a steel trim along the top.
static func splashback(k: PartKit, w: float, h: float) -> void:
	k.box("plastic_gloss", Color(0.62, 0.63, 0.6), Vector3(0, 0, 0.004), Vector3(w, h, 0.008))
	var grout := Color(0.3, 0.3, 0.28)
	var t := 0.15
	for i in int(h / t):
		k.box("paint_matte", grout, Vector3(0, -h * 0.5 + (i + 1) * t, 0.009), Vector3(w, 0.006, 0.002))
	for i in int(w / t):
		k.box("paint_matte", grout, Vector3(-w * 0.5 + (i + 1) * t, 0, 0.009), Vector3(0.006, h, 0.002))
	k.box("plastic_gloss", Color(0.08, 0.2, 0.4), Vector3(0, h * 0.5 - 0.375, 0.01), Vector3(w, 0.14, 0.003))
	for x: float in [-1.8, -0.6]:
		k.blob("paint_matte", Color(0.2, 0.15, 0.08), Vector3(x, -h * 0.25, 0.0105), Vector3(0.5, 0.35, 0.001), Basis(), 0.9, 10, 3)
	k.box("metal", Color(0.4, 0.4, 0.4), Vector3(0, h * 0.5 + 0.01, 0.01), Vector3(w + 0.02, 0.02, 0.02))


## A street awning (D-1425; origin at its middle, `w` along x by `d` deep along z, tilt applied by the caller):
## striped canvas on a tube frame with folding arms back to the wall, a scalloped valance with a hem, sag between
## the arms, a tear patched with tape.
static func awning(k: PartKit, w: float, d: float) -> void:
	var a := Color(0.5, 0.06, 0.04)
	var b := Color(0.6, 0.58, 0.5)
	var n := int(w / 0.5)
	for i in n:
		var x := -w * 0.5 + (i + 0.5) * w / n
		k.box("cloth", a if i % 2 == 0 else b, Vector3(x, -0.02 * sin(PI * (i + 0.5) / n), 0), Vector3(w / n, 0.01, d))
		k.box("cloth", a if i % 2 == 0 else b, Vector3(x, -0.12, d * 0.5 + 0.005), Vector3(w / n, 0.2, 0.01))
		k.blob("cloth", a if i % 2 == 0 else b, Vector3(x, -0.22, d * 0.5 + 0.005), Vector3(w / n * 0.5, 0.06, 0.005), Basis(), 0.9, 8, 3)
	var frame := Color(0.18, 0.18, 0.18)
	k.cyl("metal", frame, Vector3(-w * 0.5, -0.02, d * 0.5), Vector3(w * 0.5, -0.02, d * 0.5), 0.02, -1.0, 8)
	k.cyl("metal", frame, Vector3(-w * 0.5, 0.0, -d * 0.5), Vector3(w * 0.5, 0.0, -d * 0.5), 0.025, -1.0, 8)
	for x: float in [-w * 0.45, 0.0, w * 0.45]:
		k.cyl("metal", frame, Vector3(x, -0.03, -d * 0.5), Vector3(x, -0.03, d * 0.5), 0.012, -1.0, 6)
		k.cyl("metal", frame, Vector3(x, -0.7, -d * 0.5), Vector3(x, -0.04, d * 0.35), 0.014, -1.0, 6)   # folding arm
		k.box("metal", frame, Vector3(x, -0.7, -d * 0.5 + 0.02), Vector3(0.08, 0.12, 0.04))
	k.box("cloth", Color(0.55, 0.5, 0.35), Vector3(w * 0.2, 0.008, 0.1), Vector3(0.22, 0.002, 0.06), Basis(Vector3.UP, 0.4))   # taped patch


## A full-length shop mirror (D-1425; origin at its foot centre on the wall, facing +z): a mirror sheet in a dark
## timber frame with mitred corners, clips, a size chart sticker and a scuffed foot rail.
static func shop_mirror(k: PartKit) -> void:
	var wood := Color(0.12, 0.07, 0.035)
	k.box("plastic_gloss", Color(0.36, 0.4, 0.42), Vector3(0, 1.3, 0.02), Vector3(0.9, 1.9, 0.006))
	k.box("plastic_gloss", Color(0.5, 0.54, 0.56), Vector3(-0.15, 1.6, 0.024), Vector3(0.08, 1.0, 0.001), Basis(Vector3.BACK, 0.5))   # a sheen streak
	for s: float in [-1.0, 1.0]:
		k.box("wood", wood, Vector3(s * 0.47, 1.3, 0.025), Vector3(0.06, 2.0, 0.04))
		k.box("wood", wood, Vector3(0, 1.3 + s * 0.97, 0.025), Vector3(1.0, 0.06, 0.04))
		for e: float in [-1.0, 1.0]:
			k.box("metal", Color(0.4, 0.4, 0.38), Vector3(s * 0.43, 1.3 + e * 0.92, 0.026), Vector3(0.03, 0.03, 0.006))
	k.box("paint", Color(0.7, 0.7, 0.66), Vector3(0.3, 1.9, 0.024), Vector3(0.12, 0.16, 0.002))   # size chart
	k.box("wood", wood.darkened(0.2), Vector3(0, 0.2, 0.04), Vector3(1.0, 0.08, 0.06))


## A cold-room door (D-1425; origin at its foot centre on the wall, facing +z): a white insulated leaf in an
## aluminium frame, heavy chrome hinges, a lever latch with a safety release, a steel kick plate, a strip curtain
## glimpsed at the edge, and the temperature controller above with its green readout.
static func cold_door(k: PartKit) -> void:
	var white := Color(0.66, 0.68, 0.66)
	var alu := Color(0.42, 0.43, 0.44)
	k.box("paint", white, Vector3(0, 1.2, 0.05), Vector3(1.7, 2.35, 0.1))
	for s: float in [-1.0, 1.0]:
		k.box("paint", alu, Vector3(s * 0.88, 1.22, 0.03), Vector3(0.06, 2.44, 0.06))
	k.box("paint", alu, Vector3(0, 2.42, 0.03), Vector3(1.82, 0.06, 0.06))
	k.box("paint", white.darkened(0.08), Vector3(0, 1.2, 0.101), Vector3(1.5, 2.1, 0.002))   # panel seam
	for y: float in [0.45, 1.95]:
		k.box("paint", Color(0.55, 0.55, 0.55), Vector3(-0.8, y, 0.11), Vector3(0.12, 0.22, 0.04))
	k.box("paint", Color(0.55, 0.55, 0.55), Vector3(0.7, 1.1, 0.11), Vector3(0.1, 0.32, 0.04))
	k.box("paint", Color(0.55, 0.55, 0.55), Vector3(0.62, 1.2, 0.15), Vector3(0.22, 0.04, 0.04))   # lever
	k.box("paint", Color(0.42, 0.42, 0.4), Vector3(0, 0.15, 0.102), Vector3(1.6, 0.28, 0.004))
	k.box("plastic_gloss", Color(0.08, 0.1, 0.12), Vector3(0, 1.3, -0.02), Vector3(1.6, 2.2, 0.01))   # the strip curtain behind
	k.box("plastic_gloss", Color(0.75, 0.75, 0.72), Vector3(0, 2.6, 0.04), Vector3(0.6, 0.2, 0.08))   # controller
	k.box("plastic_gloss", Color(0.02, 0.02, 0.02), Vector3(-0.12, 2.6, 0.081), Vector3(0.18, 0.07, 0.002))
	k.custom_mats["readout"] = NightKit.glow_mat(Color(0.2, 1.0, 0.4), 2.0)
	k.box("readout", Color.WHITE, Vector3(-0.12, 2.6, 0.083), Vector3(0.14, 0.04, 0.001))


## A delivery bike's top box (D-1426; origin at its base centre, 0.45 × 0.4 × 0.42): a moulded insulated box with a
## hinged lid and lip, a strap buckle, a red brand panel with a white stripe, a reflective band, scuffed corners.
static func bike_box(k: PartKit) -> void:
	var shell := Color(0.1, 0.1, 0.1)
	k.blob("plastic_gloss", shell, Vector3(0, 0.17, 0), Vector3(0.225, 0.17, 0.21), Basis(), 0.18, 10, 6)
	k.blob("plastic_gloss", shell.lightened(0.04), Vector3(0, 0.36, 0), Vector3(0.232, 0.05, 0.218), Basis(), 0.2, 10, 4)   # lid
	k.box("plastic_gloss", Color(0.02, 0.02, 0.02), Vector3(0, 0.31, 0), Vector3(0.46, 0.008, 0.43))   # the lid line
	for s: float in [-1.0, 1.0]:
		k.box("paint", Color(0.55, 0.06, 0.04), Vector3(s * 0.227, 0.17, 0), Vector3(0.004, 0.2, 0.3))
		k.box("paint", Color(0.8, 0.8, 0.76), Vector3(s * 0.229, 0.17, 0), Vector3(0.002, 0.03, 0.3))
		k.box("paint", Color(0.7, 0.68, 0.5), Vector3(0, 0.05, s * 0.212), Vector3(0.4, 0.02, 0.003))   # reflective band
	k.box("plastic_gloss", Color(0.2, 0.2, 0.2), Vector3(0, 0.29, 0.215), Vector3(0.08, 0.05, 0.02))   # buckle
	k.box("rubber", Color(0.03, 0.03, 0.03), Vector3(0, 0.005, 0), Vector3(0.3, 0.01, 0.3))   # rack pad


## An anti-fatigue mat by a machine (D-1426; origin at its middle, `w` × `d`): ribbed black rubber with a yellow
## bevelled border, worn grey where the operator stands, swarf and a spanner on it.
static func safety_mat(k: PartKit, w: float, d: float) -> void:
	k.box("rubber", Color(0.025, 0.025, 0.025), Vector3(0, 0.008, 0), Vector3(w - 0.12, 0.016, d - 0.12))
	for i in int((w - 0.16) / 0.05):
		k.box("rubber", Color(0.035, 0.035, 0.035), Vector3(-w * 0.5 + 0.1 + i * 0.05, 0.018, 0), Vector3(0.018, 0.006, d - 0.16))
	for s: float in [-1.0, 1.0]:
		k.box("rubber", Color(0.5, 0.36, 0.0), Vector3(0, 0.006, s * (d * 0.5 - 0.03)), Vector3(w, 0.012, 0.06), Basis(Vector3.RIGHT, s * -0.2))
		k.box("rubber", Color(0.5, 0.36, 0.0), Vector3(s * (w * 0.5 - 0.03), 0.006, 0), Vector3(0.06, 0.012, d - 0.12), Basis(Vector3.BACK, s * 0.2))
	k.blob("rubber", Color(0.08, 0.08, 0.075), Vector3(0, 0.0205, 0.05), Vector3(0.35, 0.001, 0.22), Basis(), 0.9, 10, 3)   # the wear
	for i in 6:
		k.box("metal", Color(0.4, 0.4, 0.38), Vector3(-0.4 + i * 0.13, 0.024, -0.15 + 0.07 * sin(i * 2.0)), Vector3(0.03, 0.003, 0.006), Basis(Vector3.UP, i * 1.1))
	k.box("metal", Color(0.3, 0.3, 0.3), Vector3(0.5, 0.025, 0.2), Vector3(0.2, 0.008, 0.025), Basis(Vector3.UP, 0.7))   # spanner


## A city map on the table (D-1426; origin at its middle on the tabletop, 1.6 × 0.6): a creased paper sheet with a
## river, districts in muted fills, the main roads, red marker rings, pushpins, a coffee ring and two weights.
static func city_map(k: PartKit) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	k.box("paint_matte", Color(0.62, 0.6, 0.52), Vector3(0, 0.002, 0), Vector3(1.6, 0.002, 0.6))
	for i in 18:
		var c := Vector3(rng.randf_range(-0.7, 0.7), 0.0034, rng.randf_range(-0.24, 0.24))
		k.box("paint_matte", [Color(0.5, 0.52, 0.42), Color(0.56, 0.5, 0.44), Color(0.45, 0.47, 0.48)][i % 3], c,
			Vector3(rng.randf_range(0.1, 0.25), 0.001, rng.randf_range(0.06, 0.16)), Basis(Vector3.UP, rng.randf_range(-0.3, 0.3)))
	var river := PackedVector3Array()
	for i in 12:
		river.append(Vector3(-0.8 + i * 0.145, 0.004, 0.1 * sin(i * 0.8) + 0.05))
	k.tube("paint_matte", Color(0.25, 0.35, 0.45), river, 0.018, 4, false)
	for i in 7:   # main roads
		k.box("paint_matte", Color(0.75, 0.72, 0.6), Vector3(-0.7 + i * 0.23, 0.0045, 0), Vector3(0.008, 0.001, 0.58), Basis(Vector3.UP, rng.randf_range(-0.2, 0.2)))
	for i in 3:
		k.box("paint_matte", Color(0.75, 0.72, 0.6), Vector3(0, 0.0045, -0.2 + i * 0.2), Vector3(1.58, 0.001, 0.008))
	for i in 3:   # marker rings and pins
		var c := Vector3(-0.5 + i * 0.45, 0.005, rng.randf_range(-0.15, 0.15))
		k.torus("paint_matte", Color(0.6, 0.04, 0.03), c, Vector3.UP, 0.05, 0.004, 16, 3)
		k.cyl("plastic_gloss", Color(0.7, 0.05, 0.04), c + Vector3(0.02, 0, 0), c + Vector3(0.02, 0.025, 0), 0.008, -1.0, 6)
	for x: float in [-0.4, 0.4]:
		k.box("paint_matte", Color(0.5, 0.48, 0.4), Vector3(x, 0.003, 0), Vector3(0.006, 0.0005, 0.6))   # creases
	k.torus("paint_matte", Color(0.3, 0.2, 0.1), Vector3(0.6, 0.0048, -0.18), Vector3.UP, 0.04, 0.003, 16, 3)   # coffee ring
	for c: Vector3 in [Vector3(-0.76, 0, -0.26), Vector3(0.76, 0, 0.26)]:
		k.cyl("metal", Color(0.2, 0.2, 0.2), c, c + Vector3(0, 0.04, 0), 0.03, -1.0, 10)   # weights


## A houseboat's side rail with a canvas screen (D-1426; origin at its foot centre, `l` along x, 2 m high): a 1 m
## guard rail with stanchions carried on up to a top wire, weathered canvas panels laced between them above it.
static func boat_rail(k: PartKit, l: float) -> void:
	FortParts.rail_run(k, l)
	var n := maxi(1, int(round(l / 1.5)))
	for i in n + 1:
		var x := -l * 0.5 + i * l / float(n)
		k.cyl("metal", Color(0.3, 0.3, 0.3), Vector3(x, 1.0, 0), Vector3(x, 2.0, 0), 0.016, -1.0, 6)
	k.cyl("metal", Color(0.3, 0.3, 0.3), Vector3(-l * 0.5, 1.98, 0), Vector3(l * 0.5, 1.98, 0), 0.006, -1.0, 4)
	for i in n:
		var x := -l * 0.5 + (i + 0.5) * l / float(n)
		var c := Color(0.3, 0.33, 0.3).darkened(0.1 * float(i % 2))
		k.box("cloth", c, Vector3(x, 1.5, 0.02), Vector3(l / float(n) - 0.12, 0.9 - 0.04 * float(i % 3), 0.006))
		k.box("cloth", c.darkened(0.3), Vector3(x, 1.05, 0.022), Vector3(l / float(n) - 0.12, 0.03, 0.006))   # the hem


## A timber mooring post (D-1426; origin at its foot, 0.3 square, 1 m): a weathered post with a chamfered top, an
## iron cap band, a mooring line wrapped in figure-eights and trailing off, green slime at the foot.
static func mooring_post(k: PartKit) -> void:
	var wood := Color(0.2, 0.14, 0.09)
	k.box("wood", wood, Vector3(0, 0.48, 0), Vector3(0.28, 0.96, 0.28))
	k.box("wood", wood.lightened(0.05), Vector3(0, 0.98, 0), Vector3(0.22, 0.05, 0.22))
	k.box("metal", Color(0.1, 0.08, 0.06), Vector3(0, 0.88, 0), Vector3(0.3, 0.06, 0.3))
	for i in 4:
		k.torus("cloth", Color(0.5, 0.45, 0.32), Vector3(0, 0.6 + i * 0.045, 0), Vector3.UP, 0.165, 0.016, 12, 5)
	k.tube("cloth", Color(0.5, 0.45, 0.32), PackedVector3Array([Vector3(0.16, 0.6, 0), Vector3(0.3, 0.3, -0.1),
		Vector3(0.4, 0.02, -0.3), Vector3(0.7, 0.02, -0.5)]), 0.016, 5, false)
	k.box("paint_matte", Color(0.04, 0.07, 0.03), Vector3(0, 0.08, 0), Vector3(0.29, 0.16, 0.29))


## A houseboat's hull band (D-1426; origin at its foot centre, `l` along x, 0.8 high, facing +z): white-painted
## planks with shadow gaps, a black rubbing strake along the top, rust weeping from the fixings, a name board, and
## old tyres hung as fenders on rope.
static func hull_band(k: PartKit, l: float) -> void:
	var white := Color(0.6, 0.6, 0.57)
	for i in 4:
		k.box("paint", white.darkened(0.04 * float(i % 2)), Vector3(0, 0.1 + i * 0.2, 0.0), Vector3(l, 0.19, 0.1))
	k.box("rubber", Color(0.03, 0.03, 0.03), Vector3(0, 0.8, 0.02), Vector3(l + 0.04, 0.08, 0.12))
	var x := -l * 0.5 + 0.4
	while x < l * 0.5:
		k.box("paint_matte", Color(0.25, 0.1, 0.04), Vector3(x, 0.62, 0.052), Vector3(0.025, 0.25, 0.002))
		x += 1.1
	k.box("wood", Color(0.12, 0.08, 0.04), Vector3(-l * 0.25, 0.45, 0.06), Vector3(1.2, 0.22, 0.02))   # name board
	for i in 8:
		k.box("paint", Color(0.7, 0.6, 0.3), Vector3(-l * 0.25 - 0.42 + i * 0.12, 0.45, 0.071), Vector3(0.07, 0.1, 0.002))
	for fx: float in [l * 0.1, l * 0.35]:
		k.torus("rubber", Color(0.02, 0.02, 0.02), Vector3(fx, 0.35, 0.17), Vector3.BACK, 0.2, 0.07, 16, 8)
		k.cyl("cloth", Color(0.5, 0.45, 0.32), Vector3(fx, 0.55, 0.15), Vector3(fx, 0.84, 0.04), 0.01, -1.0, 4)


## The shop's name board over the door, `w` wide (D-1448; origin at the board's centre on the wall face, +z out):
## a painted sheet-metal fascia in an aluminium frame with corner caps, two angle brackets into the wall, a row of
## gooseneck lamps along the top shining down on it, the cable conduit between them, and rust streaks under the bolts.
static func signboard(k: PartKit, w: float) -> void:
	k.custom_mats["lamp"] = NightKit.glow_mat(Color(1.0, 0.86, 0.62), 2.0)
	var h := 0.7
	k.box("paint", Color(0.08, 0.08, 0.1), Vector3(0, 0, 0.08), Vector3(w - 0.08, h - 0.08, 0.04))
	var frame := Color(0.55, 0.56, 0.55)
	for sy: float in [-1.0, 1.0]:
		k.box("metal", frame, Vector3(0, sy * (h * 0.5 - 0.02), 0.09), Vector3(w, 0.04, 0.06))
	for sx: float in [-1.0, 1.0]:
		k.box("metal", frame, Vector3(sx * (w * 0.5 - 0.02), 0, 0.09), Vector3(0.04, h, 0.06))
		for sy: float in [-1.0, 1.0]:
			k.box("metal", frame.lightened(0.1), Vector3(sx * (w * 0.5 - 0.02), sy * (h * 0.5 - 0.02), 0.1), Vector3(0.06, 0.06, 0.07))
	for sx: float in [-0.3, 0.3]:   # angle brackets
		k.box("metal_dark", Color(0.1, 0.1, 0.1), Vector3(sx * w, -h * 0.5 - 0.03, 0.04), Vector3(0.04, 0.02, 0.1))
		k.box("metal_dark", Color(0.1, 0.1, 0.1), Vector3(sx * w, -h * 0.5 + 0.04, 0.005), Vector3(0.04, 0.14, 0.01))
	var lamps := 3
	k.cyl("metal_dark", Color(0.15, 0.15, 0.15), Vector3(-w * 0.4, h * 0.5 + 0.08, 0.01), Vector3(w * 0.4, h * 0.5 + 0.08, 0.01), 0.012, -1.0, 6)
	for i in lamps:
		var x := -w * 0.33 + i * w * 0.33
		k.tube("metal_dark", Color(0.12, 0.12, 0.12), PackedVector3Array([Vector3(x, h * 0.5 + 0.08, 0.01), Vector3(x, h * 0.5 + 0.22, 0.08),
			Vector3(x, h * 0.5 + 0.2, 0.26)]), 0.012, 6)
		k.cyl("metal_dark", Color(0.12, 0.12, 0.12), Vector3(x, h * 0.5 + 0.2, 0.26), Vector3(x, h * 0.5 + 0.1, 0.3), 0.03, 0.07, 12)
		k.cyl("lamp", Color.WHITE, Vector3(x, h * 0.5 + 0.1, 0.3), Vector3(x, h * 0.5 + 0.095, 0.3), 0.065, -1.0, 12)
	k.fine = true
	for sx: float in [-0.3, 0.3]:
		k.box("paint_matte", Color(0.3, 0.17, 0.08), Vector3(sx * w + 0.03, -h * 0.5 - 0.15, 0.002), Vector3(0.025, 0.2, 0.002))
	k.fine = false


## A brass porthole on the hull (D-1448; origin at its centre on the hull face, +z out): a cast ring with eight
## bolts, a hinged glass frame with two wing-nut dogs, and the lit cabin glass behind.
static func porthole(k: PartKit) -> void:
	k.custom_mats["cabin"] = NightKit.glow_mat(Color(0.3, 0.45, 0.7), 0.6)
	var brass := Color(0.6, 0.45, 0.2)
	k.cyl("cabin", Color.WHITE, Vector3(0, 0, 0.0), Vector3(0, 0, 0.01), 0.22, -1.0, 24)
	k.torus("metal", brass, Vector3(0, 0, 0.03), Vector3.BACK, 0.27, 0.04, 28, 8)
	k.torus("metal", brass.lightened(0.1), Vector3(0, 0, 0.06), Vector3.BACK, 0.22, 0.02, 28, 6)
	for i in 8:
		var a := TAU * i / 8.0
		k.cyl("metal", brass.darkened(0.2), Vector3(cos(a) * 0.31, sin(a) * 0.31, 0.03), Vector3(cos(a) * 0.31, sin(a) * 0.31, 0.06), 0.012, -1.0, 6)
	k.box("metal", brass, Vector3(0.0, 0.25, 0.06), Vector3(0.1, 0.03, 0.03))   # hinge
	for sx: float in [-1.0, 1.0]:   # dogs
		k.box("metal", brass, Vector3(sx * 0.27, -0.12, 0.07), Vector3(0.03, 0.08, 0.03))
		k.box("metal", brass.lightened(0.15), Vector3(sx * 0.27, -0.17, 0.08), Vector3(0.08, 0.02, 0.015))


## The emergency exit sign over the back door (D-1448; origin at its centre, +z out): a green lit box with a white
## running figure and an arrow, a white frame and a hanging bracket.
static func exit_sign(k: PartKit) -> void:
	k.custom_mats["green"] = NightKit.glow_mat(Color(0.1, 1.0, 0.4), 3.0)
	k.custom_mats["white"] = NightKit.glow_mat(Color(0.95, 1.0, 0.95), 2.0)
	k.box("plastic_gloss", Color(0.85, 0.86, 0.84), Vector3(0, 0, -0.01), Vector3(0.06, 0.24, 0.52))
	for sd: float in [-1.0, 1.0]:
		k.box("green", Color.WHITE, Vector3(sd * 0.032, 0, 0), Vector3(0.004, 0.2, 0.48))
		var x := sd * 0.035
		# the running figure: head, body, arms and legs in strokes
		k.blob("white", Color.WHITE, Vector3(x, 0.06, -0.12), Vector3(0.002, 0.018, 0.018), Basis.IDENTITY, 1.0)
		k.box("white", Color.WHITE, Vector3(x, 0.005, -0.11), Vector3(0.002, 0.07, 0.02), Basis(Vector3.RIGHT, 0.3))
		k.box("white", Color.WHITE, Vector3(x, -0.05, -0.135), Vector3(0.002, 0.06, 0.015), Basis(Vector3.RIGHT, -0.6))
		k.box("white", Color.WHITE, Vector3(x, -0.05, -0.085), Vector3(0.002, 0.06, 0.015), Basis(Vector3.RIGHT, 0.7))
		k.box("white", Color.WHITE, Vector3(x, 0.02, -0.1), Vector3(0.002, 0.012, 0.07), Basis(Vector3.RIGHT, 0.4))
		k.box("white", Color.WHITE, Vector3(x, 0.0, 0.03), Vector3(0.002, 0.05, 0.05))   # the door
		k.box("white", Color.WHITE, Vector3(x, 0.0, 0.14), Vector3(0.002, 0.02, 0.1))     # arrow shaft
		k.box("white", Color.WHITE, Vector3(x, 0.02, 0.18), Vector3(0.002, 0.016, 0.05), Basis(Vector3.RIGHT, -0.7))
		k.box("white", Color.WHITE, Vector3(x, -0.02, 0.18), Vector3(0.002, 0.016, 0.05), Basis(Vector3.RIGHT, 0.7))
	k.box("metal", Color(0.6, 0.6, 0.6), Vector3(0, 0.16, 0), Vector3(0.02, 0.08, 0.02))


## The tripwire's warning plate (D-1448; origin at its centre, +z out): a yellow enamel plate with a black border
## and a black triangle with an exclamation mark, on two screws.
static func warning_plate(k: PartKit) -> void:
	k.custom_mats["glow"] = NightKit.glow_mat(Color(1.0, 0.8, 0.1), 0.8)
	k.box("glow", Color.WHITE, Vector3(0, 0, 0), Vector3(0.5, 0.35, 0.02))
	var black := Color(0.03, 0.03, 0.03)
	for sy: float in [-1.0, 1.0]:
		k.box("paint", black, Vector3(0, sy * 0.155, 0.011), Vector3(0.46, 0.012, 0.002))
	for sx: float in [-1.0, 1.0]:
		k.box("paint", black, Vector3(sx * 0.23, 0, 0.011), Vector3(0.012, 0.32, 0.002))
		k.box("paint", black, Vector3(sx * 0.055, 0.0, 0.012), Vector3(0.018, 0.2, 0.002), Basis(Vector3.BACK, sx * 0.52))
		k.cyl("metal_bright", Color(0.7, 0.7, 0.7), Vector3(sx * 0.21, 0.13, 0.011), Vector3(sx * 0.21, 0.13, 0.016), 0.008, -1.0, 8)
	k.box("paint", black, Vector3(0, -0.09, 0.012), Vector3(0.2, 0.018, 0.002))
	k.box("paint", black, Vector3(0, 0.0, 0.013), Vector3(0.022, 0.08, 0.002))
	k.box("paint", black, Vector3(0, -0.06, 0.013), Vector3(0.022, 0.02, 0.002))


## The room's ceiling lights (D-1468), all six in one mesh, hung from a ceiling at height `ceil` (origin on the floor).
## Warm rooms: enamel pendant shades on cloth cords from a ceiling rose, the white inside of each shade lit by its
## bulb. Others: bare tube battens screwed to the slab, a white steel channel with end caps and the glowing tube.
static func ceiling_lights(k: PartKit, spots: Array, ceil: float, warm: bool) -> void:
	k.custom_mats["glow"] = NightKit.glow_mat(Color("ffd9a0") if warm else Color("eef6ff"), 2.2 if warm else 3.0)
	var enamel := Color(0.12, 0.2, 0.17)
	var white := Color(0.66, 0.66, 0.63)
	for p: Vector3 in spots:
		var top := p + Vector3(0, ceil, 0)
		if warm:
			k.lathe("plastic_gloss", white, top, Vector3.DOWN, PackedVector2Array([Vector2(0.05, 0.0), Vector2(0.05, 0.015),
				Vector2(0.035, 0.03), Vector2(0.008, 0.035)]), 12)                                    # ceiling rose
			k.cyl("fabric", Color(0.1, 0.09, 0.08), top - Vector3(0, 0.03, 0), top - Vector3(0, 0.3, 0), 0.004, -1.0, 5)
			var s := top - Vector3(0, 0.3, 0)
			k.lathe("metal_dark", Color(0.2, 0.2, 0.19), s, Vector3.DOWN, PackedVector2Array([Vector2(0.014, 0.0),
				Vector2(0.018, 0.04)]), 10)                                                                 # lamp holder
			k.lathe("paint", enamel, s, Vector3.DOWN, PackedVector2Array([Vector2(0.03, 0.03), Vector2(0.045, 0.045),
				Vector2(0.12, 0.1), Vector2(0.2, 0.17), Vector2(0.23, 0.2)]), 20, 0.0, false)              # the shade
			k.torus("paint", enamel.darkened(0.1), s - Vector3(0, 0.2, 0), Vector3.UP, 0.23, 0.006, 20)  # rolled rim
			k.lathe("glow", Color.WHITE, s - Vector3(0, 0.035, 0), Vector3.DOWN, PackedVector2Array([Vector2(0.0, 0.0),
				Vector2(0.03, 0.01), Vector2(0.21, 0.15), Vector2(0.0, 0.15)]), 20, 0.0, false)            # lit inside
			k.lathe("glow", Color.WHITE, s - Vector3(0, 0.05, 0), Vector3.DOWN, PackedVector2Array([Vector2(0.0, 0.0),
				Vector2(0.028, 0.02), Vector2(0.03, 0.045), Vector2(0.018, 0.07), Vector2(0.0, 0.075)]), 12)   # bulb
		else:
			var l := 1.25
			k.box("paint", white, top - Vector3(0, 0.022, 0), Vector3(l, 0.044, 0.09))
			for sx: float in [-1.0, 1.0]:
				k.box("plastic_gloss", white.lightened(0.15), top + Vector3(sx * (l * 0.5 - 0.02), -0.055, 0), Vector3(0.035, 0.025, 0.05))
				k.box("plastic_gloss", white.lightened(0.15), top + Vector3(sx * (l * 0.5 - 0.16), -0.052, 0), Vector3(0.02, 0.02, 0.04))
				k.bolt(top + Vector3(sx * 0.3, -0.045, 0), Vector3.DOWN, 0.005, Color(0.5, 0.5, 0.5))
			k.cyl("glow", Color.WHITE, top + Vector3(-l * 0.5 + 0.04, -0.06, 0), top + Vector3(l * 0.5 - 0.04, -0.06, 0), 0.013, -1.0, 8)
			k.cyl("rubber", Color(0.08, 0.08, 0.08), top + Vector3(-l * 0.5 - 0.01, -0.01, 0), top + Vector3(-l * 0.5 - 0.5, -0.01, 0), 0.004, -1.0, 4)
