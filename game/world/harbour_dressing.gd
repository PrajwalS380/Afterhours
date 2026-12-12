class_name HarbourDressing
extends RefCounted
## Realism pass for the Harbour sectors (LC-002): the Containers yard and the Fish Market beside the Docks (D-1136),
## then the north and west: Warehouses, Apartments and Metro (D-1137), then the centre and east: Market Square,
## Nightclub and Rooftops (D-1138). They get the same photoscanned CC0 materials and
## props the Docks proved out (DocksDressing, D-1135). Same rules:
##   • Medium/High on a real screen only (Greybox.realistic); Low, servers, tests and sims keep the plain look.
##   • Nothing collides or changes the nav mesh: props stand against walls, on the quay edge or beside crane legs,
##     never in open play space, so phones and the game server still agree on every wall.
##   • A missing asset file is skipped, never an error.

const CONTAINER_PAINT := {"container_red": Color("8c3b2e"), "container_blue": Color("27384f"), "container_green": Color("2f5f5c")}

var _d := DocksDressing.new()


## Per-sector materials. Call before GreyboxBatch.finish().
static func materials(batch: GreyboxBatch) -> void:
	var h := HarbourDressing.new()
	h._d._rng.seed = 911
	var put := func(chunk: String, kind: String, m: Material) -> void:
		if m:
			batch.set_chunk_material(chunk, kind, m)
	# The yard: every box is a shipping container in its own paint over the photoscanned steel; the crane is old rusty
	# green steel; the ground pieces between stacks stay the procedural wet road (it mirrors the lamps).
	for kind in CONTAINER_PAINT:
		put.call("containers", kind, h._d.surface("container_side", 0.4, {"wetness": 0.6, "metal": 0.45,
			"tint": CONTAINER_PAINT[kind], "tint_amount": 0.7, "brightness": 1.8}))
	put.call("containers", "crane", h._d.surface("green_metal_rust", 0.25, {"wetness": 0.6, "metal": 0.7,
		"tint": Color("b8862b"), "tint_amount": 0.55}))
	# The Fish Market hall: stained concrete walls under its cold lamp. (Its roof is a "floor" box, so the floor
	# material stays plain: a cracked floor texture read as a cracked ceiling, checked in shots 2026-12-10.)
	put.call("fish_market", "market_hall", h._d.surface("dirty_concrete", 0.3, {"wetness": 0.6, "porosity": 0.7,
		"tint": Color("8a7a5c"), "tint_amount": 0.45, "brightness": 0.9, "weathering": 0.8}))
	# The apartment blocks: weathered concrete. (The warehouses keep their procedural brick with lit windows, like the
	# Docks' warehouse; the metro keeps its tiled station.)
	put.call("apartments", "wall", h._d.surface("concrete_wall_008", 0.3, {"wetness": 0.6, "porosity": 0.7,
		"tint": Color("8f8a80"), "tint_amount": 0.3, "weathering": 1.0}))
	# Market Square's shops and the fountain block: old painted plaster gone grey.
	put.call("market", "wall", h._d.surface("dirty_concrete", 0.3, {"wetness": 0.65, "porosity": 0.6,
		"tint": Color("9a8b70"), "tint_amount": 0.35, "weathering": 1.0}))
	put.call("rooftops", "wall", h._d.surface("concrete_wall_008", 0.3, {"wetness": 0.6, "porosity": 0.7, "weathering": 1.0}))


## Props for both sectors. `water_z` is the shoreline.
static func dress(map: Node3D, water_z: float) -> Node3D:
	var h := HarbourDressing.new()
	h._d._rng.seed = 911
	var root := Node3D.new()
	root.name = "HarbourDressing"
	map.add_child(root)
	h._containers(root, HarbourMap.sector_center("containers"), water_z)
	h._fish_market(root, HarbourMap.sector_center("fish_market"))
	h._warehouses(root, HarbourMap.sector_center("warehouses"))
	h._apartments(root, HarbourMap.sector_center("apartments"))
	h._metro(root, HarbourMap.sector_center("metro"))
	h._market(root, HarbourMap.sector_center("market"))
	h._nightclub(root, HarbourMap.sector_center("nightclub"))
	h._rooftops(root, HarbourMap.sector_center("rooftops"))
	return root


## The yard: barriers and a covered car along the quay, oil drums and a propane tank against the crane's legs.
func _containers(root: Node3D, c: Vector3, water_z: float) -> void:
	var quay := water_z - 1.2
	for x in [-82.0, -52.5, -22.5, 22.5, 52.5, 82.0]:   # between the container columns (every 15 m from −75)
		_d._model(root, "concrete_road_barrier", Vector3(c.x + x, 0, quay), _d._rng.randf_range(-0.1, 0.1))
	var crane := c + Vector3(40, 0, -80)
	for leg in [Vector3(-6, 0, -4), Vector3(6, 0, -4), Vector3(-6, 0, 4), Vector3(6, 0, 4)]:
		var out := Vector3(signf(leg.x) * 0.9, 0, 0)
		_d._model(root, "barrel_03", crane + leg + out, _d._rng.randf_range(-PI, PI))
	_d._model(root, "propane_tank", crane + Vector3(6.9, 0, 4.0), 0.3)
	_d._model(root, "utility_box_01", crane + Vector3(-6.0, 0, -4.9), 0.0)


## The Fish Market: what a wet market leaves against its walls at night: stacked fish crates, bins, sacks, a hand
## truck and the porters' plastic chairs, along the hall's south and north faces (clear of the doors).
func _fish_market(root: Node3D, c: Vector3) -> void:
	var hall := c + Vector3(0, 0, -10)          # 70 × 26, doors in the middle of every side
	var faces := [[hall.z + 13.0 + 0.6, 0.0], [hall.z - 13.0 - 0.6, PI]]
	var along: Array = [["plastic_crate_01", -30.0], ["plastic_crate_01", -29.2], ["trashbag", -24.0], ["metal_trash_can", -20.5],
		["plastic_monobloc_chair_01", -12.0], ["plastic_monobloc_chair_01", -10.8], ["wooden_crate_02", 9.0],
		["hand_truck", 14.0], ["trashbag", 22.0], ["trashbag", 22.8], ["plastic_crate_01", 28.5]]
	for f in faces:
		for a in along:
			_d._model(root, a[0], Vector3(hall.x + a[1] + _d._rng.randf_range(-0.3, 0.3), 0, f[0]), f[1] + _d._rng.randf_range(-0.5, 0.5))


## Props in a row just outside one face of a building (`b` its centre, `w` × `d` its size; side n/s/e/w), at the given
## offsets along the face. Offsets within 2 m of the face's middle are skipped: every door is there.
func _along(root: Node3D, b: Vector3, w: float, d: float, side: String, items: Array) -> void:
	var along_x := side == "n" or side == "s"
	var out := (d * 0.5 + 0.6) * (-1.0 if side in ["n", "w"] else 1.0) if along_x else (w * 0.5 + 0.6) * (-1.0 if side == "w" else 1.0)
	var face_yaw := (0.0 if side == "s" else PI) if along_x else (PI * 0.5 if side == "e" else -PI * 0.5)
	if not along_x:
		out = (w * 0.5 + 0.6) * (-1.0 if side == "w" else 1.0)
	for it in items:
		var t: float = it[1]
		if absf(t) < 2.0:
			continue
		var p := b + (Vector3(t, 0, out) if along_x else Vector3(out, 0, t))
		var jitter := 0.0 if StreetProps.is_wall(it[0]) or it[0] == "food_cart" else _d._rng.randf_range(-0.5, 0.5)
		_d._model(root, it[0], p, face_yaw + jitter)


## The warehouses (34 × 18, doors north, south and east): drums, pallets of crates, tyres and a utility box on the
## yard side of each.
func _warehouses(root: Node3D, c: Vector3) -> void:
	var row := [["barrel_03", -14.0], ["barrel_03", -13.1], ["wooden_crate_02", -9.0], ["old_tyre", -5.5], ["propane_tank", 6.0],
		["plastic_crate_01", 10.0], ["metal_trash_can", 14.0]]
	for p in [Vector3(-45, 0, -40), Vector3(40, 0, -45), Vector3(-40, 0, 45), Vector3(45, 0, 40)]:
		_along(root, c + p, 34, 18, "s", row)
		_along(root, c + p, 34, 18, "w", [["utility_box_01", -4.0], ["trashbag", 5.0]])


## The apartment blocks (20 × 18, doors north and south): bins, bags, a plastic chair or two by each front door.
func _apartments(root: Node3D, c: Vector3) -> void:
	for x in [-50.0, 0.0, 50.0]:
		for z in [-45.0, 40.0]:
			_along(root, c + Vector3(x, 0, z), 20, 18, "s", [["metal_trash_can", -6.5], ["trashbag", -5.6],
				["plastic_monobloc_chair_01", 4.0], ["plastic_monobloc_chair_01", 5.1]])
			_along(root, c + Vector3(x, 0, z), 20, 18, "n", [["trashbag", 6.0], ["old_tyre", -7.0]])
			# what Indian apartment walls carry: AC units by the flats, the meter box by the door, a gas cylinder
			_along(root, c + Vector3(x, 0, z), 20, 18, "s", [["ac_unit", -8.0], ["ac_unit", 7.5], ["meter_box", 2.6],
				["lpg_cylinder", 3.4]])
			_along(root, c + Vector3(x, 0, z), 20, 18, "e", [["ac_unit", -4.0], ["ac_unit", 4.5]])


## The metro hall (64 × 34, open to the south): barriers and bins along its blank north-facing walls outside.
func _metro(root: Node3D, c: Vector3) -> void:
	var hall := c + Vector3(0, 0, -45)
	_along(root, hall, 64, 34, "s", [["concrete_road_barrier", -24.0], ["metal_trash_can", -12.0], ["metal_trash_can", 12.0],
		["concrete_road_barrier", 24.0]])


## Market Square: crates of stock behind every other stall in the ring (against its back, on the vendor's side),
## bins and chairs along the two shop blocks.
func _market(root: Node3D, c: Vector3) -> void:
	for i in 12:
		if i % 2 == 1:
			continue
		var a := i * TAU / 12.0
		var back := c + Vector3(cos(a), 0, sin(a)) * 33.0
		_d._model(root, "plastic_crate_01", back, -a + _d._rng.randf_range(-0.3, 0.3))
		_d._model(root, "wooden_crate_02" if i % 4 == 0 else "trashbag", back + Vector3(-sin(a), 0, cos(a)) * 0.9, -a)
	_along(root, c + Vector3(-60, 0, -60), 24, 18, "n", [["metal_trash_can", -6.0], ["trashbag", -5.2], ["utility_box_01", 7.0],
		["shop_sign_a", -7.5], ["shop_sign_b", 5.5], ["food_cart", 9.5]])
	_along(root, c + Vector3(-60, 0, -60), 24, 18, "e", [["ac_unit", -5.0], ["meter_box", 4.0]])
	_along(root, c + Vector3(62, 0, 58), 22, 18, "s", [["plastic_monobloc_chair_01", -6.0], ["plastic_monobloc_chair_01", -4.9],
		["metal_trash_can", 6.5], ["shop_sign_b", -6.0], ["shop_sign_a", 6.0], ["food_cart", -8.8]])


## The Nightclub (40 × 30, doors west and south): the back of a club: bins, bags, empty crates and the generator box
## along its blank north and east walls; two chairs by the south door where the bouncers sit.
func _nightclub(root: Node3D, c: Vector3) -> void:
	var club := c + Vector3(0, 0, -15)
	_along(root, club, 40, 30, "n", [["metal_trash_can", -14.0], ["metal_trash_can", -12.9], ["trashbag", -11.5], ["trashbag", -10.8],
		["plastic_crate_01", 6.0], ["plastic_crate_01", 6.8], ["utility_box_01", 14.0], ["ac_unit", -6.0], ["ac_unit", 3.0],
		["meter_box", 12.0]])
	_along(root, club, 40, 30, "e", [["propane_tank", -8.0], ["barrel_03", 5.0], ["trashbag", 9.0]])
	_along(root, club, 40, 30, "s", [["plastic_monobloc_chair_01", 3.4], ["plastic_monobloc_chair_01", 4.5]])


## The Rooftops' tower (22 × 22, doors south and west) and its neighbours: bins and a utility box at street level.
func _rooftops(root: Node3D, c: Vector3) -> void:
	_along(root, c + Vector3(0, 0, -10), 22, 22, "n", [["utility_box_01", -6.0], ["metal_trash_can", 5.0], ["trashbag", 5.9]])
	_along(root, c + Vector3(0, 0, -10), 22, 22, "e", [["old_tyre", -4.0], ["barrel_03", 6.0], ["ac_unit", 3.0], ["lpg_cylinder", -6.5]])
	_along(root, c + Vector3(-55, 0, 40), 18, 20, "w", [["metal_trash_can", 4.0], ["trashbag", -5.0]])
