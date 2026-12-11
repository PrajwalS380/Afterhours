class_name SectorDressing
extends DocksDressing
## Realism pass for the other Harbour sectors (LC-002, after the Docks in DocksDressing): photoscanned CC0
## materials on the sector's boxes, and props that stand against walls, counters and container sides.
## Same rules as the Docks:
##   • Looks only, Medium/High on a real screen (Greybox.realistic). Low, servers, tests and sims keep the plain look.
##   • Nothing collides or changes the nav mesh, so phones and the game server agree on every wall.
##   • The phone lights each 100 m ground piece with at most 8 lamps. The pieces along the roads already have 8, so new
##     real lamps only go where the count stays ≤ 8 (the south halves, away from the east–west road), with a short
##     range so they don't reach the full pieces. Checked by tests/unit/test_sector_dressing.gd. Other fixtures glow.
##   • Props fade out at PROP_RANGE so far sectors cost no draw calls (GFX-005 budget, CI's draw-call check).
## Assets: game/art/third_party/polyhaven (CC0, see each LICENSE.txt). A missing file is skipped, never an error.

const PROP_RANGE := 70.0                 ## m: props further than this aren't drawn
const FLUORESCENT := Color(0.78, 0.9, 1.0)
const WARNING_RED := Color(1.0, 0.12, 0.08)


# ---------------------------------------------------------------- Container Yard

## Photoscanned container steel in the three paint colours, and a rusted crane. Call before GreyboxBatch.finish().
static func container_materials(batch: GreyboxBatch) -> void:
	var d := SectorDressing.new()
	d._rng.seed = 911
	var paints := {"container_red": PAINTS[0], "container_blue": PAINTS[1], "container_green": PAINTS[2]}
	for kind: String in paints:
		var m := d.surface("container_side", 0.4, {"wetness": 0.75, "metal": 0.6, "tint": paints[kind],
			"tint_amount": 0.8})
		if m:
			batch.set_chunk_material("containers", kind, m)
	var crane := d.surface("green_metal_rust", 0.5, {"wetness": 0.6, "metal": 0.5, "tint": Color("b8862b"),
		"tint_amount": 0.7})
	if crane:
		batch.set_chunk_material("containers", "crane", crane)


## Props along container sides and a warning light on the crane. `stacks`: [{pos, size, turned}] of ground-level
## containers (pos is the box centre).
static func dress_containers(map: Node3D, c: Vector3, stacks: Array) -> Node3D:
	var d := SectorDressing.new()
	d._rng.seed = 911
	var root := Node3D.new()
	root.name = "ContainersDressing"
	map.add_child(root)
	var sets: Array = [["barrel_03", "barrel_03", "propane_tank"], ["old_tyre", "old_tyre"],
		["wooden_crate_02", "plastic_crate_01"], ["metal_trash_can"], ["concrete_road_barrier"]]
	var k := 0
	for s: Dictionary in stacks:
		k += 1
		if k % 3 != 0:
			continue
		var size: Vector3 = s.size
		var p: Vector3 = s.pos
		# Against one long side, near an end: the aisles stay clear.
		var along := Vector3(0, 0, 1) if s.turned else Vector3(1, 0, 0)
		var out := Vector3(1, 0, 0) if s.turned else Vector3(0, 0, 1)
		var side := 1.0 if d._rng.randf() < 0.5 else -1.0
		var half_long := maxf(size.x, size.z) * 0.5
		var half_short := minf(size.x, size.z) * 0.5
		var base := Vector3(p.x, 0, p.z) + out * side * (half_short + 0.4) + along * (half_long - 1.2) * (
			1.0 if d._rng.randf() < 0.5 else -1.0)
		var yaw := atan2(along.x, along.z)
		var group: Array = sets[d._rng.randi() % sets.size()]
		for i in group.size():
			var id: String = group[i]
			var at := base - along * 0.75 * i
			if id == "old_tyre":   # tyres lean against the steel
				d._prop(root, id, at + out * side * 0.1, yaw, 1.0, Vector3(0.18 * side, 0, 0))
			else:
				d._prop(root, id, at, yaw + d._rng.randf_range(-0.4, 0.4))
	# A red aircraft-warning light on top of the crane deck (glow only).
	d._glow(root, c + Vector3(40, 19.25, -80) + Vector3(14, 0, 0), Vector3(0.3, 0.3, 0.3), WARNING_RED, 10.0)
	d._glow(root, c + Vector3(40, 19.25, -80) + Vector3(-14, 0, 0), Vector3(0.3, 0.3, 0.3), WARNING_RED, 10.0)
	# Sodium poles in the aisles of the yard's south half, each a real lamp (they go dark in a power cut).
	for at in YARD_LAMPS:
		d._pole(root, c + at, PI * 0.5, map, "containers")
	return root


## Which way from the sector centre each sector's new lamps must stay (their light must not reach the full ground
## pieces on the other side). Checked by tests/unit/test_sector_dressing.gd.
const LAMP_SIDE := {"containers": Vector3(0, 0, 1), "fish_market": Vector3(0, 0, 1), "warehouses": Vector3(0, 0, -1),
	"apartments": Vector3(-1, 0, 0), "metro": Vector3(0, 0, -1), "rooftops": Vector3(1, 0, 0), "nightclub": Vector3(1, 0, 0)}
## Yard lamps (offsets from the sector centre): in aisles, and far enough south that their light stays in the ground
## pieces with spare lamp slots.
const YARD_LAMPS := [Vector3(-67.5, 0, 40), Vector3(-30, 0, 40), Vector3(37.5, 0, 40)]
const MARKET_LAMPS := [Vector3(-30, 0, 20), Vector3(30, 0, 20)]
const LAMP_RANGE := 20.0


# ---------------------------------------------------------------- Fish Market

## Corrugated iron hall, metal roof sheets and timber counters. Call before GreyboxBatch.finish().
static func fish_market_materials(batch: GreyboxBatch) -> void:
	var d := SectorDressing.new()
	d._rng.seed = 523
	var put := func(kind: String, m: Material) -> void:
		if m:
			batch.set_chunk_material("fish_market", kind, m)
	put.call("market_hall", d.surface("corrugated_iron_02", 0.45, {"wetness": 0.7, "metal": 0.4,
		"tint": Color("6f7a76"), "tint_amount": 0.35}))
	put.call("stall", d.surface("weathered_planks", 0.6, {"wetness": 0.85, "porosity": 0.6}))
	put.call("crate", d.surface("weathered_planks", 0.6, {"wetness": 0.6, "porosity": 0.6}))
	put.call("wall", d.surface("dirty_concrete", 0.3, {"wetness": 0.7, "porosity": 0.6}))


## Fish crates and stools at the counters, bins and barrels along the hall walls, rolling shutters on the front,
## a covered car by the trucks and fluorescent tubes under the roof. `c` is the sector centre.
static func dress_fish_market(map: Node3D, c: Vector3) -> Node3D:
	var d := SectorDressing.new()
	d._rng.seed = 523
	var root := Node3D.new()
	root.name = "FishMarketDressing"
	map.add_child(root)
	var hall := c + Vector3(0, 0, -10)            # 70 × 26 hall, doors in the middle of each side
	for i in 6:                                   # counters 6 × 2 at x = -28 + 11 i, z = hall
		var p := c + Vector3(-28 + i * 11, 0, -10)
		# Stacked fish crates at the counter's west end and a stool on its north side.
		for h in 1 + i % 3:
			d._prop(root, "plastic_crate_01", p + Vector3(-3.35, 0.265 * h, 0.3 * (h % 2)), PI * 0.5 + 0.1 * h)
		d._prop(root, "plastic_crate_01", p + Vector3(-3.35, 0, -0.45), PI * 0.5)
		d._prop(root, "plastic_monobloc_chair_01", p + Vector3(1.5 - i % 2 * 3.0, 0, -1.6), d._rng.randf_range(-0.5, 0.5))
	# Bins, barrels and crates along the outside of the south wall, between the door and the corners.
	var south := hall.z + 13.0 + 0.45
	for x in [-30.0, -29.2, -14.0, 12.0, 12.8, 27.5]:
		var id: String = ["metal_trash_can", "barrel_03", "wooden_crate_02"][int(absf(x)) % 3]
		d._prop(root, id, Vector3(hall.x + x, 0, south), d._rng.randf_range(-0.3, 0.3))
	# Rolling shutters on the south facade (closed stalls), flush with the wall, clear of the door.
	for x in [-24.0, -20.0, 18.0, 22.0]:
		d._prop(root, "rollershutter_door", Vector3(hall.x + x, 0, hall.z + 13.15 + 0.02), 0.0, 1.15)   # front faces out
	# Two lamps over the delivery yard, lighting the hall's south front and the trucks.
	for at in MARKET_LAMPS:
		d._pole(root, c + at, -PI * 0.5, map, "fish_market")
	# A covered car parked by the delivery trucks.
	d._prop(root, "covered_car", c + Vector3(45, 0.3, 40), 0.15)
	# Fluorescent tubes under the roof (glow only; the hall is lit by its lamp and the street).
	for i in 6:
		for row in [-6.0, 2.0]:
			d._glow(root, c + Vector3(-28 + i * 11, 2.9, -10 + row), Vector3(2.4, 0.06, 0.12), FLUORESCENT, 6.0)
	return root


# ---------------------------------------------------------------- Warehouses

## Wet timber on the ramps and loading crates; the brick keeps its procedural windows (as at the Docks).
static func warehouse_materials(batch: GreyboxBatch) -> void:
	var d := SectorDressing.new()
	d._rng.seed = 271
	var crate := d.surface("weathered_planks", 0.6, {"wetness": 0.7, "porosity": 0.6})
	if crate:
		batch.set_chunk_material("warehouses", "crate", crate)
	var wall := d.surface("concrete_wall_008", 0.3, {"wetness": 0.6, "porosity": 0.7})
	if wall:
		batch.set_chunk_material("warehouses", "wall", wall)


## Loading-bay clutter along the warehouses' door-less west walls and beside their doors, rolling shutters on the
## west walls, utility boxes, and lamps in the north half. `c` is the sector centre.
static func dress_warehouses(map: Node3D, c: Vector3) -> Node3D:
	var d := SectorDressing.new()
	d._rng.seed = 271
	var root := Node3D.new()
	root.name = "WarehousesDressing"
	map.add_child(root)
	for p: Vector3 in WAREHOUSES:   # 34 × 18, doors s/n/e in the middle of each side
		var b := c + p
		var west: float = b.x - 17.0 - 0.15
		for z in [-5.0, 0.0, 5.0]:
			d._prop(root, "rollershutter_door", Vector3(west - 0.02, 0, b.z + z), -PI * 0.5, 1.4)
		d._prop(root, "utility_box_01", Vector3(west - 0.3, 0, b.z - 7.5), -PI * 0.5)
		d._row(root, Vector3(west - 0.5, 0, b.z + 2.6), Vector3(0, 0, 1), -PI * 0.5,
			["barrel_03", "barrel_03", "propane_tank"])
		# Beside the south door, both sides: pallets and bags waiting for the truck.
		var south: float = b.z + 9.0 + 0.15 + 0.5
		d._row(root, Vector3(b.x - 4.0, 0, south), Vector3(-1, 0, 0), 0.0, ["wooden_crate_02", "plastic_crate_01", "trashbag"])
		d._row(root, Vector3(b.x + 4.0, 0, south), Vector3(1, 0, 0), 0.0, ["hand_truck", "trashbag", "metal_trash_can"])
	for at in WAREHOUSE_LAMPS:
		d._pole(root, c + at, PI * 0.5, map, "warehouses")
	return root


const WAREHOUSES := [Vector3(-45, 0, -40), Vector3(40, 0, -45), Vector3(-40, 0, 45), Vector3(45, 0, 40)]
## North half only: the ground pieces south of the centre already have 8 lamps.
const WAREHOUSE_LAMPS := [Vector3(-70, 0, -22), Vector3(0, 0, -50), Vector3(70, 0, -24)]


# ---------------------------------------------------------------- Apartments

## Painted, rain-stained render on the blocks (Kalapur's old housing) and photoscanned concrete for the low walls.
static func apartment_materials(batch: GreyboxBatch) -> void:
	var d := SectorDressing.new()
	d._rng.seed = 613
	var wall := d.surface("concrete_wall_008", 0.35, {"wetness": 0.65, "porosity": 0.8, "tint": Color("9a8a6c"),
		"tint_amount": 0.45})
	if wall:
		batch.set_chunk_material("apartments", "wall", wall)
	var crate := d.surface("weathered_planks", 0.6, {"wetness": 0.6})
	if crate:
		batch.set_chunk_material("apartments", "crate", crate)


## Life outside the blocks: chairs and crates by the doors, bins and bags at the corners, a covered car against a
## side wall, and lamps in the west half. `c` is the sector centre.
static func dress_apartments(map: Node3D, c: Vector3) -> Node3D:
	var d := SectorDressing.new()
	d._rng.seed = 613
	var root := Node3D.new()
	root.name = "ApartmentsDressing"
	map.add_child(root)
	for p: Vector3 in APARTMENTS:   # 20 × 18, doors n/s in the middle
		var b := c + p
		for sgn in [-1.0, 1.0]:   # both door sides
			var face: float = b.z + sgn * (9.0 + 0.15 + 0.5)
			d._prop(root, "plastic_monobloc_chair_01", Vector3(b.x - 2.4, 0, face), (0.0 if sgn > 0 else PI) + d._rng.randf_range(-0.6, 0.6))
			d._prop(root, "plastic_monobloc_chair_01", Vector3(b.x - 3.3, 0, face), (0.0 if sgn > 0 else PI) + d._rng.randf_range(-0.6, 0.6))
			d._row(root, Vector3(b.x + 6.5, 0, face), Vector3(1, 0, 0), 0.0, ["metal_trash_can", "trashbag", "trashbag"])
		d._prop(root, "plastic_crate_01", Vector3(b.x + 2.6, 0, b.z + 9.65), 0.2)
		d._prop(root, "plastic_crate_01", Vector3(b.x + 2.6, 0.265, b.z + 9.65), -0.1)
	# A covered car parked tight against the west block's side wall.
	d._prop(root, "covered_car", c + APARTMENTS[0] + Vector3(-10.15 - 1.1, 0.3, 0), 0.0)
	for at in APARTMENT_LAMPS:
		d._pole(root, c + at, 0.0, map, "apartments")
	return root


const APARTMENTS := [Vector3(-50, 0, -45), Vector3(-50, 0, 40), Vector3(0, 0, -45), Vector3(0, 0, 40),
	Vector3(50, 0, -45), Vector3(50, 0, 40)]
## West half only: the ground pieces east of the centre already have 8 or more lamps.
const APARTMENT_LAMPS := [Vector3(-28, 0, -45), Vector3(-28, 0, 40), Vector3(-75, 0, 0)]


# ---------------------------------------------------------------- Metro

static func metro_materials(batch: GreyboxBatch) -> void:
	var d := SectorDressing.new()
	d._rng.seed = 733
	var kiosk := d.surface("metal_plate", 0.6, {"wetness": 0.2, "metal": 0.7, "tint": Color("2f5f5c"), "tint_amount": 0.5})
	if kiosk:
		batch.set_chunk_material("metro", "crate", kiosk)
	var rail := d.surface("green_metal_rust", 0.8, {"wetness": 0.4, "metal": 0.8})
	if rail:
		batch.set_chunk_material("metro", "rail", rail)


## Bins by the kiosks, waiting chairs, fluorescent tubes and three real lamps inside the station hall (north half).
static func dress_metro(map: Node3D, c: Vector3) -> Node3D:
	var d := SectorDressing.new()
	d._rng.seed = 733
	var root := Node3D.new()
	root.name = "MetroDressing"
	map.add_child(root)
	var hall := c + Vector3(0, 0, -45)            # 64 × 34, open to the south; kiosks at x = -20, 0, 20, z + 4
	for x in [-20.0, 0.0, 20.0]:
		d._prop(root, "metal_trash_can", hall + Vector3(x - 2.8, 0, 4), d._rng.randf_range(-0.4, 0.4))
		for k in 3:   # waiting chairs in a row behind the kiosk, facing the platform
			d._prop(root, "plastic_monobloc_chair_01", hall + Vector3(x - 1.0 + k * 0.75, 0, 6.2), PI + d._rng.randf_range(-0.15, 0.15))
	for x in [-24.0, -8.0, 8.0, 24.0]:
		for z in [-8.0, 2.0]:
			d._glow(root, hall + Vector3(x, 2.85, z), Vector3(2.4, 0.06, 0.12), FLUORESCENT, 6.0)
	for at in METRO_LAMPS:
		d._light(root, c + at, FLUORESCENT, 14.0, map, "metro", 2.2)   # low ceiling: softer
	return root


## Under the hall's first floor (2.6 m up); all north of the centre (the south pieces have 8+ lamps).
const METRO_LAMPS := [Vector3(-18, 2.6, -45), Vector3(0, 2.6, -45), Vector3(18, 2.6, -45)]


# ---------------------------------------------------------------- Rooftops

static func rooftop_materials(batch: GreyboxBatch) -> void:
	var d := SectorDressing.new()
	d._rng.seed = 419
	var wall := d.surface("concrete_wall_008", 0.35, {"wetness": 0.7, "porosity": 0.8, "tint": Color("7c8590"),
		"tint_amount": 0.35})
	if wall:
		batch.set_chunk_material("rooftops", "wall", wall)
	var crate := d.surface("weathered_planks", 0.6, {"wetness": 0.7})
	if crate:
		batch.set_chunk_material("rooftops", "crate", crate)


## Roof life on every block (gas bottles, crates, chairs, a utility box), red warning lights on the tower and lamps
## in the east half. Roof props sit in the north corners, away from the ramp holes and the helipad.
static func dress_rooftops(map: Node3D, c: Vector3) -> Node3D:
	var d := SectorDressing.new()
	d._rng.seed = 419
	var root := Node3D.new()
	root.name = "RooftopsDressing"
	map.add_child(root)
	for b: Array in ROOF_BLOCKS:   # [offset, w, d, floors]
		var at: Vector3 = c + (b[0] as Vector3)
		var y := float(b[3]) * HarbourMap.FLOOR_H
		var nw := at + Vector3(-float(b[1]) * 0.5 + 1.2, y, -float(b[2]) * 0.5 + 1.0)
		var ne := at + Vector3(float(b[1]) * 0.5 - 1.2, y, -float(b[2]) * 0.5 + 1.0)
		d._row(root, nw, Vector3(1, 0, 0), 0.0, ["propane_tank", "propane_tank", "plastic_crate_01"])
		d._prop(root, "utility_box_01", ne, PI)
		d._prop(root, "plastic_monobloc_chair_01", ne + Vector3(-2.0, 0, 1.2), d._rng.randf_range(2.0, 3.5))
	var tower := c + Vector3(0, 12.0, -10)
	for corner in [Vector3(-10.8, 0, -10.8), Vector3(10.8, 0, -10.8), Vector3(-10.8, 0, 10.8), Vector3(10.8, 0, 10.8)]:
		d._glow(root, tower + corner + Vector3(0, 0.2, 0), Vector3(0.25, 0.25, 0.25), WARNING_RED, 10.0)
	for at in ROOFTOP_LAMPS:
		d._pole(root, c + at, -PI * 0.5, map, "rooftops")
	return root


const ROOF_BLOCKS := [[Vector3(0, 0, -10), 22.0, 22.0, 4], [Vector3(-55, 0, 40), 18.0, 20.0, 3],
	[Vector3(55, 0, 45), 20.0, 16.0, 2], [Vector3(50, 0, -55), 16.0, 16.0, 3]]
## East half only.
const ROOFTOP_LAMPS := [Vector3(25, 0, -30), Vector3(25, 0, 25), Vector3(75, 0, 5)]


# ---------------------------------------------------------------- Market Square

static func market_materials(batch: GreyboxBatch) -> void:
	var d := SectorDressing.new()
	d._rng.seed = 857
	var put := func(kind: String, m: Material) -> void:
		if m:
			batch.set_chunk_material("market", kind, m)
	put.call("stall", d.surface("weathered_planks", 0.6, {"wetness": 0.85, "porosity": 0.6}))
	put.call("crate", d.surface("weathered_planks", 0.6, {"wetness": 0.7}))
	put.call("wall", d.surface("dirty_concrete", 0.3, {"wetness": 0.75, "porosity": 0.6}))


## Behind every stall: crates of goods and a stool; a tube light under each awning; bins around the fountain.
## No new real lamps: every ground piece here already has 8 or more.
static func dress_market(map: Node3D, c: Vector3) -> Node3D:
	var d := SectorDressing.new()
	d._rng.seed = 857
	var root := Node3D.new()
	root.name = "MarketDressing"
	map.add_child(root)
	for i in 12:
		var a := i * TAU / 12.0
		var out := Vector3(cos(a), 0, sin(a))
		var p := c + out * 33.4                                  # just behind the counter (ring radius 32)
		var tangent := Vector3(-sin(a), 0, cos(a))
		var yaw := atan2(out.x, out.z)
		d._prop(root, "plastic_crate_01", p + tangent * 0.9, yaw)
		d._prop(root, "plastic_crate_01", p + tangent * 0.9 + Vector3(0, 0.265, 0), yaw + 0.2)
		d._prop(root, "plastic_monobloc_chair_01", p - tangent * 0.6, yaw + PI + d._rng.randf_range(-0.4, 0.4))
		var tube := d._glow(root, c + out * 32 + Vector3(0, 2.45, 0), Vector3(0.1, 0.05, 2.4), FLUORESCENT, 5.0)
		tube.rotation.y = -a
	for k in 4:
		var a := PI * 0.25 + k * PI * 0.5
		d._prop(root, "metal_trash_can", c + Vector3(cos(a), 0, sin(a)) * 6.4, a)
	return root


# ---------------------------------------------------------------- Nightclub

static func nightclub_materials(batch: GreyboxBatch) -> void:
	var d := SectorDressing.new()
	d._rng.seed = 97
	var bar := d.surface("metal_plate", 0.6, {"wetness": 0.1, "metal": 0.8, "tint": Color("3a2638"), "tint_amount": 0.5})
	if bar:
		batch.set_chunk_material("nightclub", "stall", bar)
	var crate := d.surface("weathered_planks", 0.6, {"wetness": 0.7})
	if crate:
		batch.set_chunk_material("nightclub", "crate", crate)


## Queue barriers beside the front door, bins and bags along the blank east wall, kegs at the back and lamps over
## the east side. `c` is the sector centre; the club is 40 × 30 at c + (0, 0, -15), doors west and south.
static func dress_nightclub(map: Node3D, c: Vector3) -> Node3D:
	var d := SectorDressing.new()
	d._rng.seed = 97
	var root := Node3D.new()
	root.name = "NightclubDressing"
	map.add_child(root)
	var club := c + Vector3(0, 0, -15)
	var south := club.z + 15.15 + 0.6
	for x in [-9.0, -5.5, 5.5, 9.0]:   # queue barriers along the front wall, clear of the door
		d._prop(root, "concrete_road_barrier", Vector3(club.x + x, 0, south), 0.0)
	var east := club.x + 20.15 + 0.5
	d._row(root, Vector3(east, 0, club.z - 10.0), Vector3(0, 0, 1), PI * 0.5,
		["metal_trash_can", "metal_trash_can", "trashbag", "trashbag", "trashbag"])
	d._row(root, Vector3(east, 0, club.z + 4.0), Vector3(0, 0, 1), PI * 0.5, ["barrel_03", "barrel_03", "wooden_crate_02"])
	d._prop(root, "utility_box_01", Vector3(east - 0.2, 0, club.z + 10.0), PI * 0.5)
	for at in NIGHTCLUB_LAMPS:
		d._pole(root, c + at, PI * 0.5, map, "nightclub")
	return root


## East half only.
const NIGHTCLUB_LAMPS := [Vector3(35, 0, -15), Vector3(60, 0, 20), Vector3(30, 0, 50)]


# ---------------------------------------------------------------- helpers

## A model that fades out beyond PROP_RANGE and casts no shadow (cheap on phones). `tilt` leans it (x/z radians).
func _prop(root: Node3D, id: String, pos: Vector3, rot_y := 0.0, scale_f := 1.0, tilt := Vector3.ZERO) -> Node3D:
	var n := _model(root, id, pos, rot_y, scale_f)
	if n == null:
		return null
	n.rotation += tilt
	for g in n.find_children("*", "GeometryInstance3D", true, false):
		var gi := g as GeometryInstance3D
		gi.visibility_range_end = PROP_RANGE
		gi.visibility_range_end_margin = 6.0
		gi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		gi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n


## Models in a line from `start` along `dir`, ~0.8 m apart, turned to `yaw` (small random twists).
func _row(root: Node3D, start: Vector3, dir: Vector3, yaw: float, ids: Array) -> void:
	for i in ids.size():
		_prop(root, ids[i], start + dir * 0.8 * i, yaw + _rng.randf_range(-0.3, 0.3))


## A glowing box (lamp head, tube, warning light): emission only, no light source.
func _glow(root: Node3D, pos: Vector3, size: Vector3, color: Color, energy: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = energy
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = pos
	root.add_child(mi)
	return mi


## A tall sodium pole with a glowing head (as at the Docks' pier) and a real lamp under it, registered with the
## sector so a power cut turns it off.
func _pole(root: Node3D, p: Vector3, rot_y: float, map: Node3D, sector: String) -> void:
	var head := p + Vector3(0.35, 0, 0).rotated(Vector3.UP, rot_y - PI * 0.5) + Vector3(0, 3.78 * 2.3 - 0.35 + 0.12, 0)
	var pole := _prop(root, "street_lamp_01", p, rot_y, 2.3)
	if pole != null:
		for g in pole.find_children("*", "GeometryInstance3D", true, false):
			(g as GeometryInstance3D).visibility_range_end = HarbourMap.LAMP_DETAIL_M   # like the street lamps
		_glow(root, head, Vector3(0.5, 0.06, 0.35), SODIUM, 14.0)
	_light(root, head - Vector3(0, 0.4, 0), SODIUM, LAMP_RANGE, map, sector)


## A real lamp (no shadows), registered with the sector so a power cut turns it off.
func _light(root: Node3D, pos: Vector3, color: Color, light_range: float, map: Node3D, sector: String,
		energy := 5.0) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = color
	l.light_energy = energy
	l.omni_range = light_range
	l.omni_attenuation = 0.9
	l.shadow_enabled = false
	root.add_child(l)
	var lights = map.get("sector_lights")
	if lights is Dictionary and (lights as Dictionary).has(sector):
		(lights[sector] as Array).append(l)
	return l
