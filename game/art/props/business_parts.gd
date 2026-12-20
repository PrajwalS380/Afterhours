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
