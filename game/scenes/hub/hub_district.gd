class_name HubDistrict
extends RefCounted
## The Night Market district, the social hub between matches (HUB-003, D-1069). A wide market lane after midnight:
## food stalls along both sides (four still open and lit: chai, momos, kulfi, sugarcane juice), hanging bulb
## strands, a round plaza with a lit fountain and an AFTERHOURS neon arch at each end, benches to sit on, shop
## houses behind the stalls. Built in code (a phone can change it). Boxes that share a material are merged into
## one mesh (few draw calls on phones) and the district stays under 8 real lights.
## The game server uses only the walkable area (HALF, FOUNTAIN_R) to check where people are.

const HALF := Vector2(11.0, 24.0)        ## walkable lane: x ±11, z ±24
const FOUNTAIN_R := 2.6                  ## nobody stands in the fountain (the server checks this too)
const FOUNTAIN_WATER := preload("res://game/art/shaders/fountain_water.gdshader")
const STALL_X := 12.6
const LAMP_X := 6.0                      ## the real lamps' distance from the middle of the lane
const STALLS := 9                        ## per side
const OPEN := {"chai": [1.0, 3], "momos": [-1.0, 1], "kulfi": [1.0, 6], "sugarcane": [-1.0, 7]}   ## side, slot
const SIGNS := {"chai": "CHAI", "momos": "MOMOS", "kulfi": "KULFI", "sugarcane": "GANNA JUICE"}


const CART_LAMP := Vector3(0, HubParts.CART_TOP - 0.5, 0.1)      ## the bulb under a food cart's canopy, in the cart's metres
const LINE_UP := ["stall_fruit", "bz_flower", "bz_steel", "stall_veg", "bz_cloth", "bz_snack", "bz_steel"]


## The lane's worn stone flags (D-1578), as in LAST CALL's Market Square; it was black tarmac under wide puddles.
static func _flags() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = Greybox.WALL_CONCRETE
	m.set_shader_parameter("base_color", Color("5f5a52"))
	m.set_shader_parameter("grime", 0.35)
	m.set_shader_parameter("grain_noise", NightKit.noise(0.1, 256))
	m.set_shader_parameter("panel", Vector2(1.1, 0.75))
	return m


## Where the trees stand: just off the lane, in the gaps between stalls.
static func tree_spots() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for side: float in [-1.0, 1.0]:
		for i: int in [0, 2, 5, 7]:
			out.append(Vector3(side * (HALF.x + 0.75), 0, (slot_z(i) + slot_z(i + 1)) * 0.5))
	return out


## Keeps a point inside the lane and outside the fountain.
static func clamp_walkable(p: Vector3) -> Vector3:
	var out := Vector3(clampf(p.x, -HALF.x, HALF.x), clampf(p.y, -0.5, 3.0), clampf(p.z, -HALF.y, HALF.y))
	var flat := Vector2(out.x, out.z)
	if flat.length() < FOUNTAIN_R:
		flat = (flat.normalized() if flat.length() > 0.01 else Vector2(0, 1)) * FOUNTAIN_R
		out = Vector3(flat.x, out.y, flat.y)
	return out


static func slot_z(i: int) -> float:
	return -HALF.y + 3.0 + i * ((HALF.y * 2.0 - 6.0) / (STALLS - 1))


static func build(root: Node3D) -> void:
	var real := DisplayServer.get_name() != "headless"
	var we := WorldEnvironment.new()
	we.environment = NightKit.environment("humid haze", Graphics.profile()) if real else Environment.new()
	if real:   # D-1360: a social space: people's looks must read (it measured a median of 2/255 on screen)
		we.environment.ambient_light_energy = 2.8
		we.environment.tonemap_exposure = 1.5
		we.environment.adjustment_contrast = 1.0   # D-1551: keeps detail in the dark parts
	root.add_child(we)
	var moon := DirectionalLight3D.new()
	moon.light_color = Color(0.62, 0.7, 0.95)
	moon.light_energy = 0.3
	moon.rotation_degrees = Vector3(-40, 150, 0)
	moon.shadow_enabled = false
	root.add_child(moon)
	var b := _Batch.new(root)
	var road: Material = _flags() if real else StandardMaterial3D.new()
	var stone := NightKit.paint(Color(0.3, 0.29, 0.28), 0.8)
	var wood := NightKit.paint(Color(0.33, 0.21, 0.12), 0.75)
	var steel := NightKit.paint(Color(0.3, 0.31, 0.33), 0.45, 0.6)
	# Ground: the lane (in 4 pieces so each is lit by the lamps near it) and a stone plaza ring.
	for i in 4:
		var z0 := -HALF.y - 4.0 + i * (HALF.y * 2.0 + 8.0) / 4.0
		b.box(road, Vector3(0, -0.2, z0 + (HALF.y * 2.0 + 8.0) / 8.0), Vector3(HALF.x * 2.0 + 16.0, 0.4, (HALF.y * 2.0 + 8.0) / 4.0))
	if real:   # D-1338: laid granite setts in rings round the fountain, not a flat grey disc
		_setts(root, 6.5)
	else:
		_ring(root, 6.5, 0.02, stone)
	# Edges: invisible walls keep people in the lane (the stalls and arches make it look closed).
	_walls(root)
	# Stalls part by part (MarketParts, D-1388): plank counter, bamboo frame lashed with rope, a sagging tarp, baskets
	# of produce, a pan balance, a price slate, a bare bulb; customers' side to the lane. Behind them the shop houses'
	# fronts: shutters pulled down under lit name boards, floor bands, AC boxes, pipes, roof tanks.
	var parts := BuildingParts.Batch.new()
	var lamps: Array[Color] = []             # D-3008: what each stall and shop throws on the ground, left side first
	var boards: Array[Color] = []
	var doors := []
	var pans := []
	for side in [-1.0, 1.0]:
		for i in STALLS:
			var z := slot_z(i)
			var x: float = side * STALL_X
			b.box(wood, Vector3(x, 0.5, z), Vector3(2.4, 1.0, 3.4), true, Vector3.ZERO, false)       # counter (collides)
			lamps.append(MarketGlow.COOL if _open_at(side, i) == "kulfi" else MarketGlow.WARM)
			if _open_at(side, i) != "":
				continue                                    # an open stall is a food cart (below)
			var face: float = side * (HALF.x + 0.4)
			# D-1578: fruit and vegetables between cloth, steel, flowers and hot snacks, no two alike side by side.
			var what: String = LINE_UP[(i * 5 + (3 if side > 0.0 else 0)) % LINE_UP.size()]
			parts.put("hub", what, Transform3D(Basis(Vector3.UP, -side * PI / 2.0),
				Vector3(face + side * (0.55 if what.begins_with("bz_") else MarketParts.HALF.z), 0, z)))
			if what == "bz_snack":
				pans.append([Vector3(face + side * 0.5, 1.02, z - side * 0.8), 1.3])   # the frying pan
		# Shop houses behind the stalls: long blocks per side with lit windows (one brick material each).
		var brick_a: Material = NightKit.brick(Color("5a3328"), 0.55) if real else StandardMaterial3D.new()
		var brick_b: Material = NightKit.brick(Color("565049"), 0.5) if real else StandardMaterial3D.new()
		for k in 4:
			var bz := -HALF.y + 6.0 + k * 12.0
			var bh := 13.0 + (k % 3) * 2.0
			b.box(brick_a if k % 2 == 0 else brick_b, Vector3(side * (STALL_X + 5.5), bh * 0.5, bz), Vector3(7.0, bh, 11.6), false)
			for f in 3:
				var n := k * 6 + f * 2 + int(side > 0)
				var at := Vector3(side * (STALL_X + 2.0), 0, bz + (f - 1) * 3.86)
				var open := (k * 3 + f + int(side > 0)) % 2 == 0      # every other shop is still open
				BuildingParts.shop_front(parts, "hub", at, Basis(Vector3.UP, -side * PI / 2.0), 3.8, n, bh, open)
				var sign_n := (n * 7 + int(n / 3.0) + 3) % FixtureParts.SIGNS.size()      # as shop_front() picks it
				sign_n = sign_n if sign_n > 0 else 4
				if open:
					doors.append([Transform3D(Basis(Vector3.UP, -side * PI / 2.0), at + Vector3(0, 0, -0.4)), sign_n])
				var board: Color = FixtureParts.SIGNS[sign_n][1]
				board.a = 1.0 if open else 0.0
				boards.append(board)
	MarketGlow.light_stalls(parts.finish(root))
	# The open stalls are street-food carts part by part (HubParts.food_cart, D-1389): wheels, a canopy, the name
	# board the sign sits on, and what they sell. A bulb under the canopy, a bench for two in front.
	var warm_bulb := NightKit.glow_mat(Color(1.0, 0.66, 0.34), 3.0)      # shared: two draws, not one per cart
	var cold_bulb := NightKit.glow_mat(Color(0.6, 0.85, 1.0), 2.4)
	for id in OPEN:
		var side: float = OPEN[id][0]
		var z := slot_z(int(OPEN[id][1]))
		var x := side * STALL_X
		var warm := Color(1.0, 0.55, 0.22) if id != "kulfi" else Color(0.6, 0.85, 1.0)
		if id in ["chai", "momos"]:
			pans.append([Vector3(side * (HALF.x + 0.95), 1.15, z + 0.3 * side), 1.5])
		_look(root, "hub_cart_" + id, Transform3D(Basis(Vector3.UP, -side * PI / 2.0), Vector3(side * (HALF.x + 0.95), 0, z)),
			func(k: PartKit) -> void:
				k.solid_mat = MarketGlow.stall_material(CART_LAMP, CART_LAMP, MarketGlow.COOL if id == "kulfi" else MarketGlow.WARM, 0.9)
				HubParts.food_cart(k, id))
		b.box(cold_bulb if id == "kulfi" else warm_bulb, Vector3(side * (HALF.x + 0.95 - CART_LAMP.z), CART_LAMP.y, z), Vector3(0.06, 0.09, 0.06), false)
		var sign := Label3D.new()
		sign.name = "Sign_" + id
		sign.text = SIGNS[id]
		sign.font_size = 96
		sign.pixel_size = 0.0026
		sign.modulate = warm.lightened(0.35)
		sign.outline_size = 0
		sign.position = Vector3(side * (HALF.x + 0.49), HubParts.CART_TOP - 0.15, z)   # on the cart's name board
		sign.rotation.y = -side * PI / 2
		root.add_child(sign)
		_bench(root, b, wood, Vector3(x - side * 2.6, 0, z), side)
	# D-1578: young trees in stone planters in the gaps between stalls, and paper lanterns over the lane.
	var trees := []
	for at: Vector3 in tree_spots():
		trees.append(Transform3D(Basis(Vector3.UP, at.z * 1.3).scaled(Vector3.ONE * 0.86), at))
		b.box(stone, at + Vector3(0, 0.3, 0), Vector3(1.6, 0.6, 1.6), true, Vector3.ZERO, false)
	_instances(root, "Trees", "", trees, func(k: PartKit) -> void: YardParts.build(k, "planter_tree"))
	var strings := []
	for z: float in [-20.0, -14.0, -8.0, 8.0, 14.0, 20.0]:
		strings.append(Transform3D(Basis(Vector3.UP, 0.06 * signf(z)), Vector3(0, 5.2, z)))
	_instances(root, "Lanterns", "", strings, func(k: PartKit) -> void: BazaarParts.lantern_string(k, HALF.x * 2.0 + 2.6))
	# Benches around the plaza, facing the fountain.
	for k in 6:
		var a := k * TAU / 6.0 + PI / 6.0
		var at := Vector3(sin(a), 0, cos(a)) * 5.2
		_bench_round(root, b, wood, at, a)
	# The fountain: a stone basin with lit water and a pillar.
	_fountain(root, b, stone)
	# Arches at both ends with the neon name.
	for end in [-1.0, 1.0]:
		var z: float = end * (HALF.y + 1.2)
		b.box(steel, Vector3(-HALF.x - 0.4, 3.0, z), Vector3(0.5, 6.0, 0.5), true, Vector3.ZERO, false)
		b.box(steel, Vector3(HALF.x + 0.4, 3.0, z), Vector3(0.5, 6.0, 0.5), true, Vector3.ZERO, false)
		# The gateway part by part (HubParts.gateway, D-1388): round columns on bolted plates, a box-truss sign frame.
		_look(root, "hub_gateway", Transform3D(Basis(), Vector3(0, 0, z)), func(k: PartKit) -> void: HubParts.gateway(k, HALF.x * 2.0 + 0.8, 6.1))
		var neon := Label3D.new()
		neon.name = "Arch%d" % int(end)
		neon.text = "AFTERHOURS · NIGHT MARKET"
		neon.font_size = 160
		neon.pixel_size = 0.0055   # D-1339: ~0.6 m capitals that fit the 1.1 m board (1.9 m letters spilled past it)
		neon.modulate = Color(1.0, 0.24, 0.5) * 1.6
		neon.outline_modulate = Color(1.0, 0.24, 0.5, 0.35)
		neon.outline_size = 18
		neon.position = Vector3(0, 6.1, z - end * 0.2)
		neon.rotation.y = PI if end > 0 else 0.0   # readable from inside the lane
		root.add_child(neon)
	b.finish()
	# Bulbs: every strand across the lane in ONE MultiMesh (one draw call).
	var strands := []
	for i in 12:
		var z0 := -HALF.y + 1.0 + i * 4.0
		strands.append([Vector3(-HALF.x - 1.0, 3.1, z0), Vector3(HALF.x + 1.0, 3.1, z0 + 2.0)])
	_bulbs(root, strands, 13, 0.4, Color(1.0, 0.8, 0.5))
	if real:
		MarketGlow.open_shops(root, doors, BuildingParts.DOOR_W, 2.3)
		MarketGlow.ground(root, lamps, boards, Vector2(STALL_X + 1.95, HALF.y + 4.0))
		MarketGlow.steam(root, pans)
	# 7 real lights (D-3008): six warm ones in a zigzag down both sides, where people walk and stop, so that no face on the
	# lane is more than about 6 m from one; and the fountain. The stalls and shops light themselves (MarketGlow).
	for i in 6:
		_light(root, Vector3(-LAMP_X if i % 2 == 0 else LAMP_X, 3.0, -20.0 + i * 8.0), Color(1.0, 0.76, 0.5), 3.0, 13.0)
	_light(root, Vector3(0, 1.6, 0), Color(0.35, 0.8, 1.0), 2.0, 8.0)
	# The whole street's glow coming back from walls and canopies: weak, warm, from the front and above, no shadows.
	var bounce := DirectionalLight3D.new()
	bounce.name = "Bounce"
	bounce.light_color = Color(1.0, 0.74, 0.5)
	bounce.light_energy = 0.2
	bounce.light_specular = 0.0
	bounce.rotation_degrees = Vector3(-35, -25, 0)
	bounce.shadow_enabled = false
	root.add_child(bounce)


## Ambient shoppers in the lane (SYS-W11, D-1164): browsing the open stalls, never in the fountain, leaving and
## coming back through the arches. Screens only; the server never knows about them.
static func add_crowd(root: Node3D, people: Callable) -> Crowd:
	var c := Crowd.new()
	c.name = "Crowd"
	c.area = Rect2(-HALF.x + 0.8, -HALF.y + 1.0, HALF.x * 2.0 - 1.6, HALF.y * 2.0 - 2.0)
	c.exits = [Vector3(0, 0, -HALF.y - 0.2), Vector3(0, 0, HALF.y + 0.2)]
	c.keep_clear = [[Vector3.ZERO, FOUNTAIN_R + 0.3]]
	for id in OPEN:
		var side: float = OPEN[id][0]
		c.browse_spots.append([Vector3(side * (STALL_X - 2.3), 0, slot_z(int(OPEN[id][1]))), -side * PI * 0.5])
	c.avoid = people
	root.add_child(c)
	c.populate(6031)
	return c


## The street beyond the north arch (SYS-W11, D-1165): a two-lane road, pavements, a row of shop houses with lit
## windows and one sodium lamp (the district stays at 8 real lights), with traffic passing both ways (on the left,
## as in India). Seen through the arch; nobody can walk out to it (the lane's walls). Screens only.
const STREET_Z := -(HALF.y + 9.0)


static func add_street(root: Node3D) -> Traffic:
	var b := _Batch.new(root)
	var road: Material = NightKit.wet_road(0.6)
	var kerb := NightKit.paint(Color(0.32, 0.31, 0.3), 0.7)
	var walk := NightKit.paint(Color(0.24, 0.23, 0.22), 0.35)
	b.box(road, Vector3(0, -0.2, STREET_Z), Vector3(140, 0.4, 9.0), false)
	for side in [-1.0, 1.0]:
		b.box(kerb, Vector3(0, 0.07, STREET_Z + side * 4.6), Vector3(140, 0.15, 0.2), false)
		b.box(walk, Vector3(0, 0.06, STREET_Z + side * 6.2), Vector3(140, 0.12, 3.0), false)
	var line := NightKit.paint(Color(0.7, 0.68, 0.6), 0.6)
	for i in 23:                                    # dashed centre line
		b.box(line, Vector3(-66 + i * 6.0, 0.005, STREET_Z), Vector3(3.0, 0.01, 0.12), false)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4410
	var bricks := [NightKit.brick(Color("5a3328"), 0.45), NightKit.brick(Color("4a4f5a"), 0.35),
			NightKit.brick(Color("6a5a44"), 0.5)]                 # shared: one draw call per material, not per house
	var warm := NightKit.glow_mat(Color(1.0, 0.68, 0.38), 0.45)
	var cool := NightKit.glow_mat(Color(0.55, 0.8, 1.0), 0.45)
	var parts := BuildingParts.Batch.new()
	var i := 0
	var x := -70.0
	while x < 70.0:                                 # the far side: shop houses of different widths and heights
		var w := rng.randf_range(7.0, 12.0)
		var h := rng.randf_range(10.0, 18.0)
		b.box(bricks[rng.randi() % bricks.size()],
				Vector3(x + w * 0.5, h * 0.5, STREET_Z - 13.5), Vector3(w - 0.3, h, 8.0), false)
		var open := rng.randf() < 0.55
		if open:                                    # some shops still open: the shutter rolled up, a glow inside
			b.box(warm if rng.randf() < 0.7 else cool, Vector3(x + w * 0.5, 1.25, STREET_Z - 9.47),
					Vector3(BuildingParts.DOOR_W - 0.1, 2.3, 0.04), false)
		# The front part by part (D-1390): shutter and name board, floor bands, AC boxes, a pipe, a roof tank.
		BuildingParts.shop_front(parts, "street", Vector3(x + w * 0.5, 0, STREET_Z - 9.5), Basis(), w - 0.3, i, h, open)
		x += w
		i += 1
	b.finish()
	parts.finish(root)
	NightKit.street_lamp(root, Vector3(4.0, 0, STREET_Z - 7.4), NightKit.SODIUM, 7.0, 1.0)
	var t := Traffic.new()
	t.name = "Traffic"
	t.lanes = [{"from": Vector3(-72, 0.05, STREET_Z - 2.2), "to": Vector3(72, 0.05, STREET_Z - 2.2)},
			{"from": Vector3(72, 0.05, STREET_Z + 2.2), "to": Vector3(-72, 0.05, STREET_Z + 2.2)}]
	root.add_child(t)
	t.start(4410)
	return t


## The elevated local-train line over the far side of the street (SYS-W11, D-1166): concrete piers, a deck with
## parapets, two tracks and overhead wire masts; trains keep left like the traffic below. Screens only.
const RAIL_Z := STREET_Z - 6.2
const RAIL_TOP := 8.55


static func add_train(root: Node3D) -> Train:
	var b := _Batch.new(root)
	var concrete: Material = NightKit.concrete(Color(0.42, 0.41, 0.39))
	var steel := NightKit.paint(Color(0.18, 0.19, 0.2), 0.4, 0.7)
	b.box(concrete, Vector3(0, 8.0, RAIL_Z), Vector3(320, 0.8, 6.4), false)                   # the deck
	for side in [-1.0, 1.0]:
		b.box(concrete, Vector3(0, 8.85, RAIL_Z + side * 3.05), Vector3(320, 0.9, 0.3), false) # parapets
		for rz in [-0.75, 0.75]:                                                               # two rails per track
			b.box(steel, Vector3(0, 8.47, RAIL_Z + side * 1.5 + rz), Vector3(320, 0.14, 0.08), false)
	# Piers and wire masts part by part (HubParts.pier / mast, D-1391), each one mesh drawn instanced.
	var piers := []
	var x := -153.0
	while x <= 153.0:
		piers.append(Transform3D(Basis(), Vector3(x, 0, RAIL_Z)))
		x += 18.0
	_instances(root, "Piers", "hub_pier", piers, func(k: PartKit) -> void: HubParts.pier(k))
	var masts := []
	x = -144.0
	while x <= 144.0:
		masts.append(Transform3D(Basis(), Vector3(x, 8.4, RAIL_Z - 3.0)))
		x += 36.0
	_instances(root, "Masts", "hub_mast", masts, func(k: PartKit) -> void: HubParts.mast(k, 6.0, 4.8))
	for side in [-1.0, 1.0]:                                                                   # contact wires
		b.box(steel, Vector3(0, 13.6, RAIL_Z + side * 1.5), Vector3(320, 0.03, 0.03), false)
	_station(root, b, concrete, steel)
	b.finish()
	var t := Train.new()
	t.name = "Train"
	t.tracks = {1: Vector3(0, RAIL_TOP, RAIL_Z - 1.5), -1: Vector3(0, RAIL_TOP, RAIL_Z + 1.5)}
	t.station_x = STATION_X
	root.add_child(t)
	return t


## Sodium Bay station (SYS-W11, D-1185): two side platforms on the deck in front of the north arch, a long tin
## canopy on steel posts, yellow edge lines, tube-light strips, the station boards and a stair down to the street.
## Batched like the rest (no real lights).
const STATION_X := 0.0
const STATION_NAME := "SODIUM BAY"
const PLATFORM_LEN := 90.0


static func _station(root: Node3D, b: _Batch, concrete: Material, steel: Material) -> void:
	var deck_top := 8.4
	var plat_y := RAIL_TOP + 1.05                                  # the coach floor, so people step straight in
	var tin := NightKit.paint(Color(0.3, 0.33, 0.32), 0.45, 0.6)
	var yellow := NightKit.glow_mat(Color(1.0, 0.82, 0.1), 0.35)
	var plate := NightKit.paint(Color(0.92, 0.86, 0.2), 0.6)       # all six boards: one draw (it was one each)
	var posts := []
	var tube := NightKit.glow_mat(Color(0.85, 0.95, 0.9), 2.2)
	for side in [-1.0, 1.0]:
		var z: float = RAIL_Z + side * 4.6
		b.box(concrete, Vector3(STATION_X, (deck_top + plat_y) * 0.5 - 0.2, z), Vector3(PLATFORM_LEN, plat_y - deck_top + 0.4, 3.0), false)
		# D-1390: the platform's outer edge is a fascia beam and a parapet, not a wall down to the ground (the near
		# one stood in the middle of the street and hid it from the whole lane).
		b.box(concrete, Vector3(STATION_X, (deck_top - 0.7 + plat_y) * 0.5, z + side * 1.4), Vector3(PLATFORM_LEN, plat_y - deck_top + 0.7, 0.25), false)
		b.box(concrete, Vector3(STATION_X, plat_y + 0.5, z + side * 1.42), Vector3(PLATFORM_LEN, 1.0, 0.2), false)
		b.box(yellow, Vector3(STATION_X, plat_y + 0.01, z - side * 1.35), Vector3(PLATFORM_LEN, 0.02, 0.18), false)
		var x := STATION_X - PLATFORM_LEN * 0.5 + 4.0
		while x <= STATION_X + PLATFORM_LEN * 0.5 - 4.0:
			posts.append(Transform3D(Basis(Vector3.UP, 0.0 if side > 0 else PI), Vector3(x, plat_y, z + side * 0.9)))
			b.box(tube, Vector3(x + 4.0, plat_y + 3.2, z), Vector3(1.6, 0.06, 0.1), false)                      # tube light
			x += 8.0
		b.box(tin, Vector3(STATION_X, plat_y + 3.5, z + side * 0.2), Vector3(PLATFORM_LEN, 0.08, 4.4), false, Vector3(side * 6.0, 0, 0))
		for bx in [-24.0, 0.0, 24.0]:                                   # station boards, both ways along the platform
			b.box(plate, Vector3(STATION_X + bx, plat_y + 2.6, z + side * 0.9), Vector3(4.2, 0.8, 0.08), false)
			# D-1487: a dark steel frame round the board and two hanger rods up to the canopy (it hung on nothing).
			b.box(steel, Vector3(STATION_X + bx, plat_y + 2.6, z + side * 0.9 + side * 0.02), Vector3(4.32, 0.92, 0.06), false)
			for hx: float in [-1.5, 1.5]:
				b.box(steel, Vector3(STATION_X + bx + hx, plat_y + 3.2, z + side * 0.9), Vector3(0.035, 0.42, 0.035), false)
				b.box(steel, Vector3(STATION_X + bx + hx, plat_y + 3.01, z + side * 0.9), Vector3(0.1, 0.03, 0.1), false)
			var board := Label3D.new()
			board.name = "Board_%d_%d" % [int(side), int(bx)]
			board.text = STATION_NAME
			board.font_size = 96
			board.pixel_size = 0.0042
			board.modulate = Color(0.08, 0.08, 0.1)
			board.outline_size = 0
			board.position = Vector3(STATION_X + bx, plat_y + 2.6, z + side * 0.9 - side * 0.06)
			board.rotation.y = 0.0 if side < 0 else PI
			root.add_child(board)
	_instances(root, "CanopyPosts", "hub_canopy_post", posts, func(k: PartKit) -> void: HubParts.canopy_post(k, 3.4, -0.7))   # D-1391
	# The stair down to the street on the near side, and the entrance sign over it.
	# D-1392: a steel stair up the pavement and a covered foot-over-bridge across the street to the platform (it was a
	# stack of 0.8 m concrete blocks).
	var foot := Vector3(STATION_X + 14.0, 0, STREET_Z + 6.2)
	var platform_edge := RAIL_Z + 4.6 + 1.5
	HubDistrict._look(root, "hub_station_stair", Transform3D(Basis(), foot),
		func(k: PartKit) -> void: HubParts.station_stair(k, plat_y, foot.z - platform_edge - 0.8))
	# D-1487: a backlit name box on legs over the canopy's street edge, with the line's badge (it was glowing text
	# floating in the air).
	var sign_glow := NightKit.glow_mat(Color(0.96, 0.97, 1.0), 1.1)
	HubDistrict._look(root, "hub_station_sign", Transform3D(Basis(), Vector3(STATION_X, plat_y + 3.38 + StationSign.LEG + StationSign.H * 0.5, RAIL_Z + 6.3)),
		func(k: PartKit) -> void: StationSign.build(k, sign_glow))


static func _walls(root: Node3D) -> void:
	for spec in [[Vector3(0.4, 3.0, HALF.y * 2.0 + 4.0), Vector3(-HALF.x - 0.6, 1.5, 0)], [Vector3(0.4, 3.0, HALF.y * 2.0 + 4.0), Vector3(HALF.x + 0.6, 1.5, 0)],
			[Vector3(HALF.x * 2.0 + 2.0, 3.0, 0.4), Vector3(0, 1.5, -HALF.y - 0.6)], [Vector3(HALF.x * 2.0 + 2.0, 3.0, 0.4), Vector3(0, 1.5, HALF.y + 0.6)]]:
		var body := StaticBody3D.new()
		body.position = spec[1]
		var cs := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = spec[0]
		cs.shape = box
		body.add_child(cs)
		root.add_child(body)


## D-1338: the plaza round the fountain in granite setts: rings of ~30 cm blocks, each a slightly different shade and
## a hair lower at its edges, dark wet joints between, and a kerb ring of long dark stones round the outside. One
## merged mesh (one draw call); looks only, the ground's collision is unchanged.
static func _setts(root: Node3D, r: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	var joint := 0.012
	var y := 0.02
	var add := func(pts: Array, col: Color, rough: float, h: float) -> void:
		for i in [0, 2, 1, 0, 3, 2]:
			var q: Vector3 = pts[i]
			st.set_color(col)
			st.set_uv(Vector2(0.0, 0.4))
			st.set_uv2(Vector2(0.0, rough))
			st.set_normal(Vector3.UP)
			st.add_vertex(Vector3(q.x, h, q.z))
	# the joints: one dark disc under the blocks
	var under := PackedVector3Array()
	for i in 48:
		var a := TAU * i / 48.0
		under.append(Vector3(cos(a), 0, sin(a)) * (r - 0.3))
	for i in 48:
		add.call([Vector3.ZERO, under[i], under[(i + 1) % 48], Vector3.ZERO], Color(0.03, 0.03, 0.032), 0.15, y - 0.006)
	var r0 := FOUNTAIN_R + 0.05
	while r0 < r - 0.32:
		var r1 := minf(r0 + 0.3, r - 0.3)
		var n := maxi(8, int(TAU * (r0 + r1) * 0.5 / 0.3))
		var off := rng.randf()
		for i in n:
			var a0 := TAU * (i + off) / n
			var a1 := TAU * (i + 1 + off) / n
			var g0 := joint / maxf(r0, 0.5) * 0.5
			var pts := [Vector3(cos(a0 + g0), 0, sin(a0 + g0)) * (r0 + joint * 0.5),
				Vector3(cos(a1 - g0), 0, sin(a1 - g0)) * (r0 + joint * 0.5),
				Vector3(cos(a1 - g0), 0, sin(a1 - g0)) * (r1 - joint * 0.5),
				Vector3(cos(a0 + g0), 0, sin(a0 + g0)) * (r1 - joint * 0.5)]
			var shade := rng.randf_range(0.8, 1.15)
			var col := Color(0.17, 0.165, 0.16) * shade
			if rng.randf() < 0.08:
				col = Color(0.22, 0.2, 0.175) * shade   # now and then a warmer stone from another quarry
			col.a = 1.0
			add.call(pts, col, rng.randf_range(0.2, 0.4), y + rng.randf_range(-0.002, 0.002))   # damp: some sheen
		r0 = r1
	# the kerb ring: long dark stones, a little proud
	var kn := 28
	for i in kn:
		var a0 := TAU * i / kn + 0.004
		var a1 := TAU * (i + 1) / kn - 0.004
		var pts := [Vector3(cos(a0), 0, sin(a0)) * (r - 0.3), Vector3(cos(a1), 0, sin(a1)) * (r - 0.3),
			Vector3(cos(a1), 0, sin(a1)) * r, Vector3(cos(a0), 0, sin(a0)) * r]
		add.call(pts, Color(0.12, 0.12, 0.125) * rng.randf_range(0.85, 1.1), 0.4, y + 0.015)
	var mi := MeshInstance3D.new()
	mi.name = "PlazaSetts"
	mi.mesh = st.commit()
	mi.material_override = PartKit.shared("solid")
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)


static func _ring(root: Node3D, r: float, h: float, mat: Material) -> void:
	var disc := CylinderMesh.new()
	disc.top_radius = r
	disc.bottom_radius = r
	disc.height = h
	disc.radial_segments = 40
	NightKit.mesh(root, disc, mat, Vector3(0, h * 0.5, 0))


static func _fountain(root: Node3D, b: _Batch, stone: Material) -> void:
	# Basin, coping, tiered bowls, spouts and coins part by part (HubParts.fountain, D-1388); the lit water surface
	# stays its own mesh (D-1503: its own water shader; the glowing globe on top became a bell of water).
	_look(root, "hub_fountain", Transform3D(), func(k: PartKit) -> void: HubParts.fountain(k, FOUNTAIN_R))
	var water := CylinderMesh.new()
	water.top_radius = FOUNTAIN_R - 0.35
	water.bottom_radius = FOUNTAIN_R - 0.35
	water.height = 0.04
	water.radial_segments = 32
	# D-1503: real water (ripples, splash rings, the sky by Fresnel, lamps in the basin wall), not a glowing cyan lid.
	var wm := ShaderMaterial.new()
	wm.shader = FOUNTAIN_WATER
	wm.set_shader_parameter("ripple_noise", NightKit.noise(0.04, 256))
	wm.set_shader_parameter("radius", FOUNTAIN_R - 0.35)
	NightKit.mesh(root, water, wm, Vector3(0, 0.5, 0))
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = FOUNTAIN_R
	cyl.height = 1.0
	cs.shape = cyl
	cs.position = Vector3(0, 0.5, 0)
	body.add_child(cs)
	root.add_child(body)


## A bench for two facing across the lane, with two seats.
static func _bench(root: Node3D, b: _Batch, wood: Material, at: Vector3, side: float) -> void:
	b.box(wood, at + Vector3(0, 0.42, 0), Vector3(0.5, 0.08, 2.0), true, Vector3.ZERO, false)
	b.box(wood, at + Vector3(side * 0.25, 0.75, 0), Vector3(0.06, 0.5, 2.0), true, Vector3.ZERO, false)
	_look(root, "hub_bench", Transform3D(Basis(Vector3.UP, -side * PI / 2.0), at), ChaiParts.bench)   # D-1388
	for k in [-0.6, 0.6]:
		_seat(root, at + Vector3(-side * 0.2, 0, k), -side * PI / 2)


## A plaza bench facing the fountain.
static func _bench_round(root: Node3D, b: _Batch, wood: Material, at: Vector3, angle: float) -> void:
	var rot := Vector3(0, rad_to_deg(angle), 0)
	var out := Vector3(sin(angle), 0, cos(angle))
	var along := Vector3(cos(angle), 0, -sin(angle))
	b.box(wood, at + Vector3(0, 0.42, 0), Vector3(2.0, 0.08, 0.5), true, rot, false)
	b.box(wood, at + out * 0.25 + Vector3(0, 0.75, 0), Vector3(2.0, 0.5, 0.06), true, rot, false)
	_look(root, "hub_bench", Transform3D(Basis(Vector3.UP, angle + PI), at), ChaiParts.bench)
	for k in [-0.6, 0.6]:
		_seat(root, at - out * 0.2 + along * k, angle)


static func _seat(root: Node3D, pos: Vector3, yaw: float) -> void:
	var seat := Node3D.new()
	seat.add_to_group(PlayerBody.SEAT_GROUP)
	root.add_child(seat)
	seat.position = pos
	seat.rotation.y = yaw          # a seated person faces the seat's −Z


static func _light(root: Node3D, pos: Vector3, color: Color, energy: float, reach: float) -> void:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = color
	l.light_energy = energy
	l.omni_range = reach
	l.omni_attenuation = 1.4
	l.shadow_enabled = false
	root.add_child(l)


static func _bulbs(root: Node3D, strands: Array, per: int, sag: float, color: Color) -> void:
	var bulb := SphereMesh.new()
	bulb.radius = 0.032   # D-1337: a 6 cm festoon bulb (10 cm read as a lamp globe up close)
	bulb.height = 0.07
	bulb.radial_segments = 8
	bulb.rings = 4
	bulb.material = NightKit.glow_mat(color, 2.0)   # D-1337: at 5 the near bulbs bloomed into white discs
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = bulb
	mm.instance_count = strands.size() * per
	var n := 0
	for s in strands:
		for i in per:
			var t := (i + 0.5) / per
			mm.set_instance_transform(n, Transform3D(Basis(), (s[0] as Vector3).lerp(s[1], t) - Vector3(0, sin(t * PI) * sag, 0)))
			n += 1
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "Bulbs"
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mmi)


## One cached PartKit mesh drawn at every transform in `xfs` (one draw call), no shadows.
static func _instances(root: Node3D, name: String, _key: String, xfs: Array, build: Callable) -> void:
	var k := PartKit.new(false)
	build.call(k)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = k.mesh()
	mm.instance_count = xfs.size()
	for i in xfs.size():
		mm.set_instance_transform(i, xfs[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.name = name
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mmi)


## The open stall's id at slot `i` on `side`, or "".
static func _open_at(side: float, i: int) -> String:
	for id in OPEN:
		if float(OPEN[id][0]) == side and int(OPEN[id][1]) == i:
			return id
	return ""


## A cached PartKit look at `xf` (D-1388).
static func _look(root: Node3D, key: String, xf: Transform3D, build: Callable) -> void:
	var node := Node3D.new()
	node.name = key.to_pascal_case()
	node.transform = xf
	root.add_child(node)
	var k := PartKit.new(DisplayServer.get_name() != "headless")
	if not PartKit.cached(key):
		build.call(k)
	k.commit(node, "Look", 120.0, key)


## Boxes merged into one mesh per material, plus collision for the solid ones.
class _Batch:
	var root: Node3D
	var tools := {}                      ## material → SurfaceTool
	var body: StaticBody3D

	func _init(r: Node3D) -> void:
		root = r
		body = StaticBody3D.new()
		body.name = "DistrictCollision"
		root.add_child(body)

	func box(mat: Material, pos: Vector3, size: Vector3, solid := true, rot_deg := Vector3.ZERO, draw := true) -> void:
		var xform := Transform3D(Basis.from_euler(rot_deg * (PI / 180.0)), pos)
		if draw:
			var mesh := BoxMesh.new()
			mesh.size = size
			if not tools.has(mat):
				var st := SurfaceTool.new()
				st.begin(Mesh.PRIMITIVE_TRIANGLES)
				tools[mat] = st
			(tools[mat] as SurfaceTool).append_from(mesh, 0, xform)
		if solid:
			var cs := CollisionShape3D.new()
			var shape := BoxShape3D.new()
			shape.size = size
			cs.shape = shape
			cs.transform = xform
			body.add_child(cs)

	func finish() -> void:
		for mat in tools:
			var st: SurfaceTool = tools[mat]
			var mi := MeshInstance3D.new()
			mi.mesh = st.commit()
			mi.material_override = mat
			root.add_child(mi)
