class_name CrewParts
## The crew HQ's stations part by part (D-1453). Each builder takes a PartKit with the origin where the station's
## old boxes were centred on the floor (noted per builder); +z is towards the room, unless noted.

const WOOD := Color(0.35, 0.25, 0.16)
const STEEL := Color(0.22, 0.24, 0.26)


## The planning table (origin on the floor under its middle, 2.0 × 1.2, top at 0.85): a welded angle-steel frame
## with cross rails, a scarred plank top, a printed city map with its river, roads and blocks, pins with coloured
## heads (`pin` is the crew colour), a chai glass, a torch, a notebook and a pencil.
static func planning_table(k: PartKit, pin: Color) -> void:
	k.custom_mats["pin"] = NightKit.glow_mat(pin, 0.6)
	for sx: float in [-0.92, 0.92]:
		for sz: float in [-0.52, 0.52]:
			k.box("paint", STEEL, Vector3(sx, 0.4, sz), Vector3(0.05, 0.8, 0.05))
			k.box("metal_dark", Color(0.08, 0.08, 0.08), Vector3(sx, 0.01, sz), Vector3(0.07, 0.02, 0.07))
		k.box("paint", STEEL, Vector3(sx, 0.18, 0), Vector3(0.04, 0.04, 1.04))
	for sz: float in [-0.52, 0.52]:
		k.box("paint", STEEL, Vector3(0, 0.78, sz), Vector3(1.84, 0.05, 0.04))
	for i in 6:   # planks with gaps
		var z := -0.5 + i * 0.2
		k.box("wood", WOOD.darkened(0.06 * float(i % 3)), Vector3(0, 0.82, z), Vector3(2.0, 0.05, 0.19))
	# the map: paper, river, roads and blocks
	var paper := Color(0.84, 0.8, 0.66)
	k.box("paint_matte", paper, Vector3(0, 0.8475, 0), Vector3(1.6, 0.002, 0.95))
	k.tube("paint_matte", Color(0.45, 0.6, 0.7), PackedVector3Array([Vector3(-0.8, 0.849, 0.3), Vector3(-0.3, 0.849, 0.2),
		Vector3(0.1, 0.849, 0.35), Vector3(0.8, 0.849, 0.25)]), 0.025, 4)
	for x: float in [-0.55, -0.15, 0.25, 0.6]:
		k.box("paint_matte", Color(0.95, 0.93, 0.85), Vector3(x, 0.8495, -0.05), Vector3(0.025, 0.001, 0.85))
	for z: float in [-0.35, -0.05]:
		k.box("paint_matte", Color(0.95, 0.93, 0.85), Vector3(0, 0.8495, z), Vector3(1.55, 0.001, 0.025))
	var rng := RandomNumberGenerator.new()
	rng.seed = 13
	for i in 14:
		var c := Vector3(rng.randf_range(-0.72, 0.72), 0.849, rng.randf_range(-0.42, 0.1))
		k.box("paint_matte", paper.darkened(0.15 + rng.randf() * 0.1), c, Vector3(rng.randf_range(0.08, 0.15), 0.001, rng.randf_range(0.06, 0.12)))
	for p: Vector3 in [Vector3(-0.4, 0.85, -0.2), Vector3(0.3, 0.85, 0.15), Vector3(0.55, 0.85, -0.3)]:
		k.cyl("metal_bright", Color(0.7, 0.7, 0.7), p, p + Vector3(0, 0.025, 0), 0.0015, -1.0, 4)
		k.blob("pin", Color.WHITE, p + Vector3(0, 0.03, 0), Vector3(0.009, 0.009, 0.009), Basis.IDENTITY, 1.0, 8, 6)
	# chai glass, torch, notebook and pencil
	k.lathe("glass", Color(0.85, 0.7, 0.45, 0.7), Vector3(0.75, 0.845, 0.35), Vector3.UP, PackedVector2Array([Vector2(0, 0),
		Vector2(0.024, 0.0), Vector2(0.03, 0.08), Vector2(0.0, 0.08)]), 12)
	k.cyl("metal", Color(0.12, 0.12, 0.13), Vector3(0.45, 0.865, 0.42), Vector3(0.65, 0.865, 0.45), 0.018, 0.022, 12)
	k.cyl("glass", Color(0.9, 0.9, 0.8, 0.6), Vector3(0.65, 0.865, 0.45), Vector3(0.652, 0.865, 0.45), 0.02, -1.0, 12)
	k.box("paint_matte", Color(0.15, 0.2, 0.35), Vector3(-0.7, 0.852, 0.4), Vector3(0.15, 0.012, 0.21), Basis(Vector3.UP, 0.2))
	k.cyl("wood", Color(0.85, 0.65, 0.15), Vector3(-0.6, 0.853, 0.35), Vector3(-0.45, 0.853, 0.42), 0.004, -1.0, 6)


## The evidence board (origin at its middle on the wall, 2.4 × 1.4, +z off the wall): cork in an aluminium frame on
## two screws, photo prints with white borders, index cards with ruled lines, push pins, and red thread between
## `cards` (board-space centres).
static func evidence_board(k: PartKit, cards: Array, links: Array) -> void:
	k.box("raw", Color(0.55, 0.4, 0.25), Vector3(0, 0, 0), Vector3(2.4, 1.4, 0.03))
	for sy: float in [-1.0, 1.0]:
		k.box("metal", Color(0.6, 0.61, 0.6), Vector3(0, sy * 0.71, 0.01), Vector3(2.44, 0.03, 0.04))
	for sx: float in [-1.0, 1.0]:
		k.box("metal", Color(0.6, 0.61, 0.6), Vector3(sx * 1.21, 0, 0.01), Vector3(0.03, 1.44, 0.04))
	for i in cards.size():
		var c: Vector3 = cards[i] + Vector3(0, 0, 0.018)
		var tilt := Basis(Vector3.BACK, (float(i % 3) - 1.0) * 0.06)
		if i % 2 == 0:   # a photo: white border, grey picture
			k.box("paint_matte", Color(0.92, 0.9, 0.86), c, Vector3(0.3, 0.22, 0.002), tilt)
			k.box("paint_matte", Color(0.25, 0.27, 0.3).lightened(0.1 * float(i % 3)), c + tilt * Vector3(0, 0.01, 0.0015), Vector3(0.26, 0.16, 0.001), tilt)
		else:            # an index card with ruled lines
			k.box("paint_matte", Color(0.95, 0.93, 0.82), c, Vector3(0.3, 0.2, 0.002), tilt)
			for l in 4:
				k.box("paint_matte", Color(0.4, 0.5, 0.7), c + tilt * Vector3(0, 0.05 - l * 0.035, 0.0015), Vector3(0.26, 0.004, 0.001), tilt)
		k.blob("plastic_gloss", Color(0.8, 0.1, 0.1) if i % 2 == 0 else Color(0.95, 0.8, 0.1), c + tilt * Vector3(0, 0.08, 0.012),
			Vector3(0.01, 0.01, 0.01), Basis.IDENTITY, 1.0, 8, 6)
	for l: Array in links:
		var a: Vector3 = cards[l[0]] + Vector3(0, 0.08, 0.03)
		var b: Vector3 = cards[l[1]] + Vector3(0, 0.08, 0.03)
		k.cyl("fabric", Color(0.8, 0.1, 0.1), a, b, 0.0025, -1.0, 4)


## A steel locker (origin on the floor under its middle, 0.6 × 1.9 × 0.5, door to +z): the body on feet, a door with
## a pressed recess, two rows of vent louvres, three hinges, a handle, a hasp with a brass padlock and a number plate.
static func locker(k: PartKit, num_seed: int) -> void:
	var green := Color(0.32, 0.38, 0.36)
	k.box("paint", green, Vector3(0, 0.98, 0), Vector3(0.6, 1.86, 0.5))
	for sx: float in [-0.27, 0.27]:
		k.box("metal_dark", Color(0.1, 0.1, 0.1), Vector3(sx, 0.025, 0), Vector3(0.05, 0.05, 0.45))
	k.box("paint", green.darkened(0.12), Vector3(0, 0.98, 0.252), Vector3(0.54, 1.78, 0.004))   # door seam shadow
	k.box("paint", green.lightened(0.03), Vector3(0, 0.98, 0.256), Vector3(0.52, 1.76, 0.006))
	k.box("paint", green.darkened(0.05), Vector3(0, 0.9, 0.259), Vector3(0.38, 1.2, 0.002))      # pressed recess
	for row: float in [1.72, 0.25]:
		for i in 6:
			k.box("metal_dark", Color(0.06, 0.06, 0.06), Vector3(0, row + i * 0.025 - 0.06, 0.26), Vector3(0.3, 0.008, 0.004))
	for y: float in [0.3, 0.98, 1.66]:
		k.cyl("metal", Color(0.4, 0.42, 0.42), Vector3(-0.265, y - 0.04, 0.258), Vector3(-0.265, y + 0.04, 0.258), 0.008, -1.0, 6)
	k.box("metal_bright", Color(0.6, 0.6, 0.6), Vector3(0.21, 1.0, 0.268), Vector3(0.025, 0.14, 0.02))   # handle
	k.box("metal", Color(0.4, 0.4, 0.4), Vector3(0.22, 1.18, 0.262), Vector3(0.05, 0.03, 0.012))      # hasp
	k.box("metal_bright", Color(0.72, 0.58, 0.28), Vector3(0.22, 1.13, 0.275), Vector3(0.045, 0.05, 0.018))   # padlock
	k.torus("metal_bright", Color(0.75, 0.75, 0.73), Vector3(0.22, 1.165, 0.275), Vector3.FORWARD, 0.015, 0.004, 10, 4)
	k.box("paint_matte", Color(0.85, 0.85, 0.82), Vector3(0, 1.62, 0.262), Vector3(0.1, 0.05, 0.002))   # number plate
	k.box("paint_matte", Color(0.1, 0.1, 0.1), Vector3(-0.012 + 0.008 * float(num_seed % 3), 1.62, 0.2635), Vector3(0.012, 0.03, 0.001))


## The workbench against the left wall (origin on the floor at the bench's middle; the wall at −x, the room at +x):
## a steel cabinet with drawers and handles, a thick plank top, a pegboard of holes with hooks and tools hanging (two
## spanners, a hammer, three screwdrivers, a hacksaw), a vice bolted to the corner, a blue toolbox, a cleaning mat
## with a field-stripped rifle (receiver, barrel, bolt carrier, magazine), and an angle lamp.
static func workbench(k: PartKit) -> void:
	k.custom_mats["lamp"] = NightKit.glow_mat(Color(1.0, 0.85, 0.65), 2.5)
	k.box("paint", STEEL, Vector3(0, 0.43, 0), Vector3(0.75, 0.85, 1.9))
	for i in 3:
		for z: float in [-0.48, 0.48]:
			var c := Vector3(0.378, 0.7 - i * 0.24, z)
			k.box("paint", STEEL.lightened(0.04), c, Vector3(0.004, 0.2, 0.85))
			k.box("metal_bright", Color(0.6, 0.6, 0.6), c + Vector3(0.015, 0.04, 0), Vector3(0.02, 0.02, 0.18))
	k.box("wood", WOOD, Vector3(0, 0.9, 0), Vector3(0.8, 0.08, 2.0))
	# pegboard and its tools
	var board := Color(0.6, 0.5, 0.35)
	k.box("raw", board, Vector3(-0.36, 1.6, 0), Vector3(0.02, 1.0, 1.8))
	k.fine = true
	for iy in 9:
		for iz in 17:
			k.box("metal_dark", Color(0.12, 0.09, 0.06), Vector3(-0.349, 1.16 + iy * 0.1, -0.8 + iz * 0.1), Vector3(0.002, 0.01, 0.01))
	k.fine = false
	var tool := Color(0.55, 0.55, 0.58)
	for z: float in [-0.75, -0.6]:   # spanners
		k.box("metal_bright", tool, Vector3(-0.335, 1.75, z), Vector3(0.008, 0.26, 0.022))
		k.torus("metal_bright", tool, Vector3(-0.335, 1.89, z), Vector3.RIGHT, 0.02, 0.006, 10, 4)
	k.box("wood", Color(0.5, 0.33, 0.18), Vector3(-0.33, 1.68, -0.35), Vector3(0.02, 0.3, 0.03))   # hammer
	k.box("metal_dark", Color(0.15, 0.15, 0.16), Vector3(-0.33, 1.84, -0.35), Vector3(0.03, 0.04, 0.13))
	for i in 3:   # screwdrivers
		var z := -0.1 + i * 0.08
		k.cyl("plastic_gloss", [Color(0.8, 0.15, 0.1), Color(0.9, 0.7, 0.1), Color(0.1, 0.3, 0.7)][i], Vector3(-0.33, 1.85, z),
			Vector3(-0.33, 1.75, z), 0.012, -1.0, 8)
		k.cyl("metal_bright", tool, Vector3(-0.33, 1.75, z), Vector3(-0.33, 1.6, z), 0.003, -1.0, 6)
	k.box("metal_bright", tool, Vector3(-0.335, 1.7, 0.45), Vector3(0.004, 0.1, 0.4))   # hacksaw
	k.box("paint", Color(0.2, 0.2, 0.22), Vector3(-0.335, 1.75, 0.45), Vector3(0.012, 0.02, 0.45))
	k.box("paint", Color(0.2, 0.2, 0.22), Vector3(-0.335, 1.7, 0.66), Vector3(0.012, 0.12, 0.02))
	# vice at the near corner
	var v := Vector3(0.25, 0.94, 0.8)
	k.box("paint", Color(0.15, 0.3, 0.45), v + Vector3(0, 0.03, 0), Vector3(0.16, 0.06, 0.12))
	k.box("paint", Color(0.15, 0.3, 0.45), v + Vector3(0, 0.1, -0.03), Vector3(0.14, 0.09, 0.03))
	k.box("paint", Color(0.15, 0.3, 0.45), v + Vector3(0, 0.1, 0.05), Vector3(0.14, 0.09, 0.03))
	k.cyl("metal_bright", tool, v + Vector3(0, 0.09, 0.07), v + Vector3(0, 0.09, 0.2), 0.008, -1.0, 6)
	k.cyl("metal_bright", tool, v + Vector3(-0.08, 0.09, 0.2), v + Vector3(0.08, 0.09, 0.2), 0.006, -1.0, 6)
	# toolbox
	var tb := Vector3(0.1, 0.94, -0.6)
	k.box("paint", Color(0.2, 0.3, 0.5), tb + Vector3(0, 0.06, 0), Vector3(0.18, 0.12, 0.25))
	k.box("paint", Color(0.18, 0.27, 0.45), tb + Vector3(0, 0.125, 0), Vector3(0.185, 0.012, 0.255))
	k.box("metal_bright", tool, tb + Vector3(0, 0.15, 0), Vector3(0.02, 0.02, 0.12))
	# cleaning mat with a stripped rifle
	k.box("rubber", Color(0.05, 0.06, 0.05), Vector3(0.1, 0.942, 0.3), Vector3(0.36, 0.004, 0.7))
	k.box("metal_dark", Color(0.08, 0.08, 0.09), Vector3(0.1, 0.965, 0.2), Vector3(0.06, 0.045, 0.24))   # receiver
	k.cyl("metal_dark", Color(0.1, 0.1, 0.11), Vector3(0.18, 0.955, 0.05), Vector3(0.18, 0.955, 0.6), 0.009, -1.0, 10)   # barrel
	k.cyl("metal_bright", Color(0.5, 0.5, 0.48), Vector3(0.03, 0.955, 0.35), Vector3(0.03, 0.955, 0.5), 0.012, -1.0, 10)   # bolt carrier
	k.box("polymer", Color(0.06, 0.06, 0.06), Vector3(0.15, 0.955, 0.6), Vector3(0.03, 0.02, 0.16), Basis(Vector3.UP, 0.3))   # magazine
	# angle lamp
	var lb := Vector3(-0.25, 0.94, 0.2)
	k.cyl("metal_dark", Color(0.1, 0.1, 0.1), lb, lb + Vector3(0, 0.02, 0), 0.07, -1.0, 14)
	k.cyl("metal", Color(0.3, 0.3, 0.3), lb + Vector3(0, 0.02, 0), lb + Vector3(0.05, 0.4, 0), 0.008, -1.0, 6)
	k.cyl("metal", Color(0.3, 0.3, 0.3), lb + Vector3(0.05, 0.4, 0), lb + Vector3(0.3, 0.55, 0), 0.008, -1.0, 6)
	k.cyl("metal_dark", Color(0.15, 0.15, 0.15), lb + Vector3(0.3, 0.57, 0), lb + Vector3(0.36, 0.46, 0), 0.03, 0.07, 14)
	k.cyl("lamp", Color.WHITE, lb + Vector3(0.36, 0.46, 0), lb + Vector3(0.362, 0.455, 0), 0.065, -1.0, 14)


## The trophy shelf (origin at the lower shelf's middle on the wall, 1.3 wide, two boards 0.45 apart, +z out): planks
## on steel brackets screwed to the wall, and the one trophy earned so far, a small cup on a plinth.
static func trophy_shelf(k: PartKit) -> void:
	for y: float in [0.0, 0.45]:
		k.box("wood", WOOD, Vector3(0, y, 0.05), Vector3(1.3, 0.035, 0.3))
		for x: float in [-0.5, 0.5]:
			k.box("metal_dark", Color(0.1, 0.1, 0.1), Vector3(x, y - 0.08, -0.095), Vector3(0.03, 0.16, 0.01))
			k.box("metal_dark", Color(0.1, 0.1, 0.1), Vector3(x, y - 0.025, 0.02), Vector3(0.03, 0.01, 0.24))
			k.box("metal_dark", Color(0.1, 0.1, 0.1), Vector3(x, y - 0.06, -0.04), Vector3(0.02, 0.01, 0.14), Basis(Vector3.RIGHT, 0.7))
	var g := Color(0.75, 0.6, 0.25)
	var c := Vector3(-0.35, 0.0175, 0.05)
	k.box("wood", Color(0.12, 0.08, 0.05), c + Vector3(0, 0.025, 0), Vector3(0.08, 0.05, 0.08))
	k.lathe("metal_bright", g, c + Vector3(0, 0.05, 0), Vector3.UP, PackedVector2Array([Vector2(0, 0), Vector2(0.02, 0.0),
		Vector2(0.008, 0.02), Vector2(0.008, 0.06), Vector2(0.035, 0.09), Vector2(0.045, 0.15), Vector2(0.0, 0.15)]), 14)
	for sx: float in [-1.0, 1.0]:
		k.torus("metal_bright", g, c + Vector3(sx * 0.05, 0.17, 0), Vector3.BACK, 0.02, 0.004, 10, 4)


## The roller shutter in the front wall (origin on the floor at the opening's middle, `w` wide, rolled up to 1.25 m,
## +z outside): ribbed slats from 1.25 m to the head, the bottom rail with its handle and lock lugs, steel guide
## channels down both sides, and the drum box over the head. `rust` for the level-1 garage.
static func roller_shutter(k: PartKit, w: float, rust: bool) -> void:
	var col := Color(0.45, 0.26, 0.16) if rust else Color(0.55, 0.58, 0.6)
	for i in 14:
		var y := 1.25 + i * 0.085 + 0.0425
		k.box("paint", col.darkened(0.05 * float(i % 2)), Vector3(0, y, 0), Vector3(w, 0.08, 0.025))
		k.box("paint", col.lightened(0.06), Vector3(0, y + 0.02, 0.016), Vector3(w, 0.02, 0.008))
	k.box("metal_dark", col.darkened(0.3), Vector3(0, 1.235, 0), Vector3(w, 0.05, 0.05))   # bottom rail
	k.box("metal_bright", Color(0.5, 0.5, 0.5), Vector3(0, 1.2, -0.04), Vector3(0.2, 0.025, 0.03))   # handle
	for sx: float in [-1.0, 1.0]:
		k.box("metal_dark", Color(0.2, 0.2, 0.2), Vector3(sx * (w * 0.5 - 0.15), 1.21, -0.03), Vector3(0.05, 0.05, 0.02))   # lock lug
		k.box("metal_dark", Color(0.18, 0.18, 0.18), Vector3(sx * (w * 0.5 + 0.03), 1.225, 0), Vector3(0.06, 2.45, 0.09))   # guide
	k.box("paint", col.darkened(0.2), Vector3(0, 2.6, -0.12), Vector3(w + 0.1, 0.32, 0.3))   # drum box
	if rust:
		k.fine = true
		for i in 6:
			k.box("paint_matte", Color(0.3, 0.14, 0.07), Vector3(-w * 0.4 + i * w * 0.16, 1.6 + float(i % 3) * 0.2, -0.014),
				Vector3(0.05, 0.25, 0.002))
		k.fine = false


## A bare bulb on its flex (origin at the bulb): a ceiling rose, the twisted flex, a bakelite lampholder and the bulb.
static func bare_bulb(k: PartKit) -> void:
	k.custom_mats["bulb"] = NightKit.glow_mat(Color(1.0, 0.78, 0.45), 4.0)
	k.cyl("plastic_gloss", Color(0.85, 0.85, 0.82), Vector3(0, 0.62, 0), Vector3(0, 0.66, 0), 0.05, -1.0, 12)
	k.cyl("rubber", Color(0.08, 0.08, 0.08), Vector3(0, 0.62, 0), Vector3(0, 0.1, 0), 0.004, -1.0, 6)
	k.cyl("plastic_gloss", Color(0.1, 0.08, 0.06), Vector3(0, 0.1, 0), Vector3(0, 0.04, 0), 0.018, 0.02, 12)
	k.lathe("bulb", Color.WHITE, Vector3(0, 0.04, 0), Vector3.DOWN, PackedVector2Array([Vector2(0.012, 0.0), Vector2(0.03, 0.03),
		Vector2(0.034, 0.06), Vector2(0.025, 0.085), Vector2(0.0, 0.092)]), 12)


## An LED work light batten (origin at its middle): a steel body, an opal diffuser lit along its length, two hanging
## chains and the flex.
static func led_batten(k: PartKit) -> void:
	k.custom_mats["led"] = NightKit.glow_mat(NightKit.LED, 3.0)
	k.box("paint", Color(0.85, 0.86, 0.85), Vector3(0, 0.02, 0), Vector3(1.24, 0.05, 0.12))
	k.box("led", Color.WHITE, Vector3(0, -0.015, 0), Vector3(1.18, 0.02, 0.1))
	for sx: float in [-0.5, 0.5]:
		k.cyl("metal", Color(0.4, 0.4, 0.4), Vector3(sx, 0.045, 0), Vector3(sx, 0.4, 0), 0.004, -1.0, 4)
