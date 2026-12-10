class_name HarbourDressing
extends RefCounted
## Realism pass for the Harbour sectors beside the Docks (LC-002, D-1136): the Containers yard and the Fish Market get
## the same photoscanned CC0 materials and props the Docks proved out (DocksDressing, D-1135). Same rules:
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
		"tint": Color("8a7a5c"), "tint_amount": 0.45, "brightness": 0.9}))


## Props for both sectors. `water_z` is the shoreline.
static func dress(map: Node3D, water_z: float) -> Node3D:
	var h := HarbourDressing.new()
	h._d._rng.seed = 911
	var root := Node3D.new()
	root.name = "HarbourDressing"
	map.add_child(root)
	h._containers(root, HarbourMap.sector_center("containers"), water_z)
	h._fish_market(root, HarbourMap.sector_center("fish_market"))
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
