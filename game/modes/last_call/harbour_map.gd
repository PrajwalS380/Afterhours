class_name HarbourMap
extends NavigationRegion3D
## Harbour District greybox for LAST CALL (LC-001). Built entirely from code (phone-editable), merged
## into ~50 draw calls (GreyboxBatch), and baked into a navigation mesh so bots can find their way.
##
## 600 × 600 m, north = -Z. Nine 200 m sectors separated by 14 m roads:
##   Warehouses | Metro       | Rooftops
##   Apartments | Market Sq.  | Nightclub
##   Containers | Fish Market | Docks      ← water and the pier to the south
## Buildings have doors, windows and switchback ramps between floors; some have roof access.

const HALF := 300.0
const SECTOR := 200.0
const FLOOR_H := 3.0
const WALL := 0.3
const RAMP_RUN := 4.8          ## horizontal length of a ramp between floors (≈32°)
const RAMP_W := 2.4
const WATER_Z := 270.0         ## the shoreline (south)

const SECTOR_IDS := [["warehouses", "metro", "rooftops"], ["apartments", "market", "nightclub"],
	["containers", "fish_market", "docks"]]
const SECTOR_NAMES := {"warehouses": "Warehouses", "metro": "Metro", "rooftops": "Rooftops",
	"apartments": "Apartments", "market": "Market Square", "nightclub": "Nightclub",
	"containers": "Container Yard", "fish_market": "Fish Market", "docks": "Docks"}
## Loot risk tier per sector (LC-004): the centre and extraction areas are riskier and richer.
const RISK := {"warehouses": "low", "metro": "high", "rooftops": "medium", "apartments": "medium",
	"market": "high", "nightclub": "high", "containers": "low", "fish_market": "medium", "docks": "medium"}

## Duo insertion points on the roads, spread around the map (LC-003).
const INSERTIONS := [Vector3(-100, 0, -250), Vector3(100, 0, -250), Vector3(-262, 0, 100),
	Vector3(262, 0, -100), Vector3(-100, 0, 240), Vector3(100, 0, 200)]

var loot_points: Array = []          ## {pos: Vector3, tier: String, kind: "floor"|"register"|"safe"}
var extraction_points := {}          ## "boat" | "heli" | "metro" → Vector3
var sector_lights := {}              ## sector id → Array[Light3D]
var sector_neon := {}                ## sector id → StandardMaterial3D (switched off by power cuts)
var sector_glows := {}               ## sector id → Array[StandardMaterial3D]: other lit signs a power cut switches off
var metro_train: Node3D              ## shown when a metro window is open
var vaults: Array = []               ## {id, sector, name, door: StaticBody3D, front: Vector3, terminals: [Vector3, Vector3]}
var payphones: Array[Vector3] = []
## Cash courier loop along the inner roads (LC-004).
var courier_route: Array[Vector3] = [Vector3(-100, 0, -100), Vector3(100, 0, -100), Vector3(100, 0, 100), Vector3(-100, 0, 100)]
var palette: Greybox

var _batch: GreyboxBatch
var vehicles: Array[Vehicle] = []     ## parked at the road edges near the insertions (SYS-W12), same on server and phones
var streamer: CellLoader              ## streams the realistic props around the camera (SYS-W3); null on Low/servers
var buildings: Array = []             ## {sector, c, w, d, height, roof_access}: for the look-only detail pass (D-1196)
var openings: Array = []             ## {sector, pos, yaw, door, floor, style}: doors and windows for BuildingParts (D-1218)
var ramps: Array = []                ## {sector, pos, side}: the foot of every ramp, for the stairs laid over it (D-1218)
var market_strings: Array = []       ## festoon strings from the fountain to each stall's roof (MarketLights, D-1292)
var market_top := Vector3.ZERO
var parking_cars: Array = []         ## the nightclub's car park: its cars' feet (ParkingPaint, D-1291)
var parking_lane := Vector3.ZERO
var parking_entrance := Vector3.ZERO
var models: Array = []               ## {sector, id, xf}: detailed models over collision-only boxes (stalls D-1233, cargo D-1234)
var blinds: Array = []               ## {sector, pos, yaw, floor}: windows on solid stretches of wall, looks only (D-1232)
var lamp_feet: Array[Vector3] = []    ## street lamp poles in the order placed (overhead wires, D-1196)
var _rng := RandomNumberGenerator.new()


static func sector_at(pos: Vector3) -> String:
	var col := clampi(int(floor((pos.x + HALF) / SECTOR)), 0, 2)
	var row := clampi(int(floor((pos.z + HALF) / SECTOR)), 0, 2)
	return SECTOR_IDS[row][col]


static func sector_center(id: String) -> Vector3:
	for row in 3:
		for col in 3:
			if SECTOR_IDS[row][col] == id:
				return Vector3(-SECTOR + col * SECTOR, 0, -SECTOR + row * SECTOR)
	return Vector3.ZERO


## Builds the whole district and bakes the navigation mesh. Same seed → same map.
func build(seed_value: int) -> void:
	_rng.seed = seed_value
	palette = Greybox.new(self)
	palette.sea_dir = Vector2(0, 1)   # the shore is to the south (+Z): the sky is darker out over the sea (D-1271)
	_batch = GreyboxBatch.new(self, palette)
	_batch.cell_size = 100.0   # draw in 100 m pieces so far pieces can be skipped/faded (GFX-005)
	for id in RISK:
		sector_neon[id] = _batch.chunk_material(id, "neon_pink")
		sector_glows[id] = []
		sector_lights[id] = []
	_ground_and_bounds()
	_roads()
	_warehouses(sector_center("warehouses"))
	_metro(sector_center("metro"))
	_rooftops(sector_center("rooftops"))
	_apartments(sector_center("apartments"))
	_market(sector_center("market"))
	_nightclub(sector_center("nightclub"))
	_containers(sector_center("containers"))
	_fish_market(sector_center("fish_market"))
	_docks(sector_center("docks"))
	_vault("market", sector_center("market") + Vector3(30, 0, 66), "Market Square")
	_vault("nightclub", sector_center("nightclub") + Vector3(10, 0, 28), "Nightclub")
	_vault("metro", sector_center("metro") + Vector3(0, 0, 25), "Metro")
	for p in [Vector3(-92, 0, -160), Vector3(108, 0, -40), Vector3(-160, 0, 108), Vector3(40, 0, -92),
			Vector3(92, 0, 160), Vector3(-108, 0, 40)]:
		_payphone(p)
	_shop_rows()
	_bazaar()
	_yard_fill()
	_port()
	if DisplayServer.get_name() != "headless":   # no rain and dry floors under roofs (D-1237), on Low too (C-09)
		var roofs := []
		for bd: Dictionary in buildings:
			roofs.append({"c": bd.c, "w": bd.w, "d": bd.d, "top": bd.height})
		RainCover.build(roofs)
	if palette.realistic:   # realism pass beside the Docks (D-1136): photoscanned materials and props, screens only
		HarbourDressing.materials(_batch)
		HarbourDressing.dress(self, WATER_Z)
		SectorLamps.add_all(self, sector_lights)   # light pools inside the sectors (D-1157)
		HarbourDetail.add(self, buildings, lamp_feet)   # tanks, AC units, hoardings, wires: looks only (D-1196)
		BuildingParts.add(self, openings, ramps, buildings, blinds, models)
		ShopFace.add(self, buildings, openings, _tube_glow)   # cornices, parapets, balconies, awnings, tube lights, roofs (L-518)
		HallLining.add(self)   # the insides of the main buildings: walls, floors, ceilings, beams, tube lights (D-3012)
		RoofDrips.build(self, buildings)   # water dripping off the roof edges in the rain (D-1253)   # frames, doors, shutters, sunshades, stairs, pipes (D-1218)
		StreetSurface.add(self, WATER_Z)   # kerbs, road markings, patches, manholes, drain grates (D-1220)
		_lane_paths()
		_yards()   # slab joints, dry patches, oil, tyre tracks and weeds inside the sectors (D-1334)
		ParkingPaint.add(self, parking_cars, PI * 0.5, parking_lane, parking_entrance)   # bays, stains, arrows, sign (D-1291)
		MarketLights.add(self, market_top, market_strings)   # bulbs and bunting over the square (D-1292)
		streamer = _stream_props()
	var t0 := Time.get_ticks_msec()
	_batch.finish()
	var t1 := Time.get_ticks_msec()
	_bake()
	_park_vehicles()
	if OS.is_debug_build() and OS.get_cmdline_user_args().has("--map-timing"):
		print("MAP timing: merge %d ms, bake %d ms" % [t1 - t0, Time.get_ticks_msec() - t1])


## The footways in front of the lanes' houses (L-518): 2 m of slabs, flush, so nobody trips.
func _lane_paths() -> void:
	for r: Dictionary in shop_rows.rows:
		if not r.lane:
			continue
		var rect: Rect2 = r.rect
		var out := rect.grow(ShopRows.LANE_PATH)
		var c := out.get_center()
		_batch.box(sector_at(Vector3(c.x, 0, c.y)), Vector3(c.x, 0.0065, c.y), Vector3(out.size.x, 0.013, out.size.y), "pavement", Vector3.ZERO, false)


## D-1334: the open ground inside the sectors (YardSurface), kept off every building and shop row.
func _yards() -> void:
	var walls := []
	for bd: Dictionary in buildings:
		walls.append(Rect2(bd.c.x - bd.w * 0.5, bd.c.z - bd.d * 0.5, bd.w, bd.d))
	var blocked := walls.duplicate()
	if shop_rows:
		blocked.append_array(shop_rows.footprints())
	var centres := {}
	for row: Array in SECTOR_IDS:
		for id: String in row:
			centres[id] = sector_center(id)
	YardSurface.add(self, centres, blocked, walls)


## Shop-house rows along the roads (D-1196, D-1280), last so nothing above changes; clear of what is built.
var shop_rows: ShopRows


func _shop_rows() -> void:
	var avoid: Array = []
	for lp: Dictionary in loot_points:
		avoid.append(lp.pos)
	avoid.append_array(payphones)
	for l in ladders:
		avoid.append(l.position)
	avoid.append_array(extraction_points.values())
	for v: Dictionary in vaults:
		avoid.append(v.front)
		avoid.append((v.door as Node3D).position)
	for spot: Array in VEHICLE_SPOTS:
		avoid.append(spot[1])
	shop_rows = ShopRows.add(self, _batch, _rng, avoid)


## The working yards (L-518): lorries, container trucks, forklifts and floodlight masts in the Docks, Containers and
## Warehouses, [sector, PortParts id, offset from the sector's middle, yaw in degrees]. Real cover, the same on the
## server and every phone; one that would stand in something already built, on loot, or near a ladder or a landing
## point tries a few steps to either side and is left out if there is no room.
const PORT := [
	["containers", "flood_mast", Vector3(-37, 0, -40), 0.0], ["containers", "flood_mast", Vector3(38, 0, -20), 0.0], ["containers", "flood_mast", Vector3(-22, 0, 40), 0.0],
	["containers", "box_truck", Vector3(-30, 0, -60), 88.0], ["containers", "box_truck", Vector3(20, 0, -40), -93.0], ["containers", "box_truck", Vector3(-55, 0, 0), 90.0],
	["containers", "box_truck", Vector3(30, 0, 20), 86.0], ["containers", "lorry_a", Vector3(58, 0, 40), -88.0], ["containers", "lorry_b", Vector3(-8, 0, 60), 94.0],
	["containers", "forklift", Vector3(6, 0, -20), 40.0], ["containers", "forklift", Vector3(-46, 0, 40), 200.0], ["containers", "forklift", Vector3(52, 0, -1), 120.0],
	["warehouses", "flood_mast", Vector3(-8, 0, -34), 0.0], ["warehouses", "flood_mast", Vector3(8, 0, 34), 0.0], ["warehouses", "flood_mast", Vector3(-22, 0, 4), 0.0],
	["warehouses", "lorry_a", Vector3(-48, 0, -23), 180.0], ["warehouses", "lorry_b", Vector3(-38, 0, -22), 176.0], ["warehouses", "lorry_b", Vector3(46, 0, -28), 183.0],
	["warehouses", "lorry_a", Vector3(-34, 0, 62), 178.0], ["warehouses", "box_truck", Vector3(12, 0, -6), 62.0], ["warehouses", "lorry_a", Vector3(-14, 0, 12), 25.0],
	["warehouses", "forklift", Vector3(-22, 0, -20), 70.0], ["warehouses", "forklift", Vector3(28, 0, 24), 250.0],
	["docks", "flood_mast", Vector3(-10, 0, -22), 0.0], ["docks", "flood_mast", Vector3(12, 0, 46), 0.0],
	["docks", "lorry_b", Vector3(-52, 0, -24), 182.0], ["docks", "lorry_a", Vector3(-38, 0, -22), 177.0], ["docks", "box_truck", Vector3(16, 0, -8), 115.0],
	["docks", "box_truck", Vector3(-34, 0, 22), 80.0], ["docks", "lorry_a", Vector3(56, 0, 14), 12.0], ["docks", "forklift", Vector3(-18, 0, -30), 300.0], ["docks", "forklift", Vector3(28, 0, 34), 140.0]]
## Container blocks in the other two yards: [sector, middle, long side along x?, how many end to end].
const CARGO := [["docks", Vector3(-60, 0, 8), true, 3], ["docks", Vector3(-12, 0, 6), true, 2], ["docks", Vector3(42, 0, -16), false, 2], ["docks", Vector3(-56, 0, 40), true, 3],
	["docks", Vector3(-8, 0, 32), false, 2], ["docks", Vector3(60, 0, 40), true, 2], ["docks", Vector3(4, 0, -40), false, 2],
	["docks", Vector3(-30, 0, -6), false, 2], ["docks", Vector3(-66, 0, -12), true, 2], ["docks", Vector3(24, 0, 12), true, 3], ["docks", Vector3(-34, 0, 44), true, 2],
	["warehouses", Vector3(-6, 0, -12), true, 2], ["warehouses", Vector3(-58, 0, 6), true, 3], ["warehouses", Vector3(36, 0, 4), true, 3], ["warehouses", Vector3(2, 0, 52), false, 2],
	["warehouses", Vector3(4, 0, -58), false, 2], ["warehouses", Vector3(-36, 0, -8), true, 2], ["warehouses", Vector3(-24, 0, 24), true, 2],
	["warehouses", Vector3(-62, 0, -26), false, 2], ["warehouses", Vector3(24, 0, -24), false, 2], ["warehouses", Vector3(58, 0, 14), true, 2], ["warehouses", Vector3(62, 0, -8), false, 2]]
const CARGO_COLOURS := ["container_red", "container_blue", "container_green"]
var cargo: Array = []                ## the added containers: {sector, pos, turned, high}
var port: Array = []                 ## what was placed: {sector, id, pos, yaw}


## Market Square's bazaar (D-1572): double rows of stalls round the square with ways through at the middle of every
## side and at the corners, more between the carts and the old ring, and the banyan. Real cover, the same everywhere.
var bazaar: Array = []               ## what was placed: {id, pos, yaw}
const BANYAN := Vector3(-17.0, 0, -17.0)


func _bazaar() -> void:
	var c := sector_center("market")
	var points := _keep_clear()
	var before := _batch.footprints.duplicate()          # the rows' own spacing is fixed below
	_bazaar_put("banyan", c + BANYAN, 0.0, points, before)
	before = _batch.footprints.duplicate()
	var n := 0
	for side in 4:
		var b := Basis(Vector3.UP, side * PI * 0.5)
		for t: float in [-21.2, -16.8, -12.4, -8.0, 8.0, 12.4, 16.8, 21.2]:
			for out: float in [0.0, 1.0]:                # back to back: one faces the square, one the street
				n += 1
				_bazaar_put(BazaarParts.STALLS[(n * 3 + side + n / 5) % 4], c + b * Vector3(t, 0, 33.6 + out * 2.3), side * PI * 0.5 + (0.0 if out > 0.0 else PI), points, before)
		if palette.realistic:                            # one warm pool over each half row
			for t: float in [-14.6, 14.6]:
				var l := SpotLight3D.new()
				l.position = c + b * Vector3(t, 6.5, 34.8)
				l.rotation_degrees.x = -90.0
				l.light_color = Color(1.0, 0.74, 0.42)
				l.light_energy = 26.0
				l.set_meta("shine", 2.0)
				l.spot_range = 13.0
				l.spot_angle = 62.0
				add_child(l)
				sector_lights["market"].append(l)
	if palette.realistic:
		for ix: float in [-1.0, 1.0]:                    # the square is paved, not tarmac: worn stone flags, flush
			for iz: float in [-1.0, 1.0]:
				_batch.box("market", c + Vector3(ix * 19.0, 0.008, iz * 19.0), Vector3(38, 0.016, 38), "plaza", Vector3.ZERO, false)
		for spot: Array in [[BANYAN + Vector3(3.4, 5.2, 3.4), 24.0], [Vector3(11, 7.0, 11), 30.0], [Vector3(-11, 7.0, 13), 30.0], [Vector3(13, 7.0, -11), 30.0]]:
			var l := SpotLight3D.new()                   # under the tree, and from the festoons over the middle
			l.position = c + (spot[0] as Vector3)
			l.rotation_degrees.x = -90.0
			l.light_color = Color(1.0, 0.8, 0.52)
			l.light_energy = spot[1]
			l.set_meta("shine", 0.6)
			l.spot_range = 14.0
			l.spot_angle = 66.0
			add_child(l)
			sector_lights["market"].append(l)
	for i in 12:                                         # an inner ring between the carts and the old stalls
		var a := (i + 0.5) * TAU / 12.0
		_bazaar_put(BazaarParts.STALLS[(i * 5 + 1) % 4], c + Vector3(cos(a) * 25.5, 0, sin(a) * 25.5), -a - PI * 0.5, points, before)


func _bazaar_put(id: String, at: Vector3, yaw: float, points: Array, solid: Array) -> void:
	var basis := Basis(Vector3.UP, yaw)
	if not _room_for(BazaarParts.BODIES[id], at, basis, points, solid):
		return
	for b: Array in BazaarParts.BODIES[id]:
		_batch.box("market", at + basis * (b[0] as Vector3), b[1], GreyboxBatch.INVISIBLE if palette.realistic else "stall", Vector3(0, rad_to_deg(yaw), 0))
	bazaar.append({"id": id, "pos": at, "yaw": yaw})
	if palette.realistic:
		models.append({"sector": "market", "id": id, "xf": Transform3D(basis, at)})


## The other four yards (D-1573): buses and shelters outside the Metro, a queue and food vans at the Nightclub, crates,
## tubs and nets at the Fish Market, trees and scooters round the Rooftops. [sector, id, place, turn in degrees]
const YARDS := [
	["metro", "city_bus", Vector3(-20, 0, -4), 90.0], ["metro", "city_bus", Vector3(-6, 0, -4), 90.0], ["metro", "city_bus", Vector3(22, 0, 14), 90.0],
	["metro", "bus_shelter", Vector3(-20, 0, 1.5), 0.0], ["metro", "bus_shelter", Vector3(-6, 0, 1.5), 0.0], ["metro", "bus_shelter", Vector3(22, 0, 19.5), 0.0],
	["metro", "planter_tree", Vector3(-26, 0, -20), 0.0], ["metro", "planter_tree", Vector3(-14, 0, -20), 0.0], ["metro", "planter_tree", Vector3(14, 0, -20), 0.0], ["metro", "planter_tree", Vector3(26, 0, -20), 0.0],
	["metro", "scooter_row", Vector3(18, 0, -12), 0.0], ["metro", "scooter_row", Vector3(24, 0, -12), 0.0], ["metro", "scooter_row", Vector3(-30, 0, 14), 90.0],
	["metro", "food_van", Vector3(8, 0, 4), 78.0], ["metro", "food_van", Vector3(-16, 0, 20), 265.0], ["metro", "planter_tree", Vector3(4, 0, 22), 0.0], ["metro", "planter_tree", Vector3(-4, 0, 22), 0.0],
	["nightclub", "queue_line", Vector3(-5.5, 0, 4.2), 0.0], ["nightclub", "queue_line", Vector3(-5.5, 0, 6.6), 0.0], ["nightclub", "queue_line", Vector3(-12, 0, 4.2), 0.0], ["nightclub", "queue_line", Vector3(-12, 0, 6.6), 0.0],
	["nightclub", "planter_tree", Vector3(-17, 0, 4), 0.0], ["nightclub", "planter_tree", Vector3(15, 0, 4), 0.0], ["nightclub", "planter_tree", Vector3(-24, 0, 24), 0.0], ["nightclub", "planter_tree", Vector3(-8, 0, 24), 0.0], ["nightclub", "planter_tree", Vector3(8, 0, 24), 0.0], ["nightclub", "planter_tree", Vector3(24, 0, 24), 0.0],
	["nightclub", "food_van", Vector3(-26, 0, 12), 100.0], ["nightclub", "food_van", Vector3(24, 0, 14), 70.0], ["nightclub", "food_van", Vector3(4, 0, 31), 262.0],
	["nightclub", "scooter_row", Vector3(14, 0, 12), 0.0], ["nightclub", "scooter_row", Vector3(20, 0, 34), 0.0], ["nightclub", "scooter_row", Vector3(-14, 0, 32), 0.0], ["nightclub", "scooter_row", Vector3(-27, 0, -14), 90.0],
	["fish_market", "fish_crates", Vector3(-26, 0, 9), 0.0], ["fish_market", "fish_crates", Vector3(-16, 0, 10), 8.0], ["fish_market", "fish_crates", Vector3(12, 0, 9), -6.0], ["fish_market", "fish_crates", Vector3(27, 0, 10), 4.0], ["fish_market", "fish_crates", Vector3(-8, 0, 20), 90.0], ["fish_market", "fish_crates", Vector3(18, 0, 22), 84.0], ["fish_market", "fish_crates", Vector3(-20, 0, 26), 0.0],
	["fish_market", "fish_tubs", Vector3(-21, 0, 13), 0.0], ["fish_market", "fish_tubs", Vector3(-12, 0, 14), 90.0], ["fish_market", "fish_tubs", Vector3(8, 0, 14), 0.0], ["fish_market", "fish_tubs", Vector3(21, 0, 15), 12.0], ["fish_market", "fish_tubs", Vector3(-26, 0, 20), 90.0], ["fish_market", "fish_tubs", Vector3(10, 0, 26), 0.0],
	["fish_market", "net_rack", Vector3(-15, 0, 20), 0.0], ["fish_market", "net_rack", Vector3(14, 0, 18), 20.0], ["fish_market", "net_rack", Vector3(26, 0, 25), 90.0], ["fish_market", "net_rack", Vector3(-4, 0, 28), -12.0], ["fish_market", "net_rack", Vector3(-31, 0, 28), 90.0],
	["rooftops", "planter_tree", Vector3(-8, 0, 8), 0.0], ["rooftops", "planter_tree", Vector3(8, 0, 8), 0.0], ["rooftops", "planter_tree", Vector3(-20, 0, 12), 0.0], ["rooftops", "planter_tree", Vector3(20, 0, 12), 0.0], ["rooftops", "planter_tree", Vector3(-8, 0, 28), 0.0], ["rooftops", "planter_tree", Vector3(10, 0, 28), 0.0], ["rooftops", "planter_tree", Vector3(-26, 0, -8), 0.0], ["rooftops", "planter_tree", Vector3(26, 0, -8), 0.0],
	["rooftops", "scooter_row", Vector3(0, 0, 7), 0.0], ["rooftops", "scooter_row", Vector3(-18, 0, -16), 90.0], ["rooftops", "scooter_row", Vector3(17, 0, -4), 90.0], ["rooftops", "scooter_row", Vector3(26, 0, 24), 0.0],
	["rooftops", "food_van", Vector3(16, 0, 20), 60.0], ["rooftops", "food_van", Vector3(-26, 0, 22), 115.0], ["rooftops", "bus_shelter", Vector3(0, 0, 33), 0.0], ["rooftops", "city_bus", Vector3(0, 0, 27), 90.0]]
## Warm pools over them: [sector, place, height, energy].
const YARD_POOLS := [["metro", Vector3(-13, 0, -10), 9.0, 38.0], ["metro", Vector3(15, 0, -12), 9.0, 38.0], ["metro", Vector3(-10, 0, 14), 9.0, 34.0], ["metro", Vector3(16, 0, 10), 9.0, 34.0],
	["nightclub", Vector3(-10, 0, 7), 8.0, 32.0], ["nightclub", Vector3(12, 0, 9), 8.0, 32.0], ["nightclub", Vector3(-18, 0, 22), 9.0, 34.0], ["nightclub", Vector3(12, 0, 27), 9.0, 34.0],
	["fish_market", Vector3(-20, 0, 14), 8.0, 32.0], ["fish_market", Vector3(12, 0, 15), 8.0, 32.0], ["fish_market", Vector3(-10, 0, 27), 9.0, 30.0], ["fish_market", Vector3(24, 0, 24), 9.0, 30.0],
	["rooftops", Vector3(-13, 0, 12), 9.0, 34.0], ["rooftops", Vector3(13, 0, 14), 9.0, 34.0], ["rooftops", Vector3(0, 0, 27), 9.0, 34.0], ["rooftops", Vector3(-22, 0, -8), 8.0, 28.0]]
## Paved forecourts, flush with the ground: [sector, middle, size, material].
const YARD_PAVING := [["metro", Vector3(0, 0, -15), Vector2(66, 25), "pavement"], ["nightclub", Vector3(0, 0, 13.5), Vector2(50, 26), "plaza"],
	["rooftops", Vector3(0, 0, 14), Vector2(50, 25), "pavement"]]
var yard_props: Array = []           ## what was placed: {sector, id, pos, yaw}


func _yard_fill() -> void:
	var points := _keep_clear()
	for spot: Array in YARDS:
		var basis := Basis(Vector3.UP, deg_to_rad(spot[3]))
		for step: Vector2 in [Vector2.ZERO, Vector2(2.5, 0), Vector2(-2.5, 0), Vector2(0, 2.5), Vector2(0, -2.5), Vector2(5, 0), Vector2(-5, 0), Vector2(0, 5), Vector2(0, -5)]:
			var at := sector_center(spot[0]) + (spot[2] as Vector3) + Vector3(step.x, 0, step.y)
			if not _room_for(YardParts.BODIES[spot[1]], at, basis, points, _batch.footprints):
				continue
			for b: Array in YardParts.BODIES[spot[1]]:
				_batch.box(spot[0], at + basis * (b[0] as Vector3), b[1], GreyboxBatch.INVISIBLE if palette.realistic else "stall", Vector3(0, spot[3], 0))
			yard_props.append({"sector": spot[0], "id": spot[1], "pos": at, "yaw": deg_to_rad(spot[3])})
			if palette.realistic:
				models.append({"sector": spot[0], "id": spot[1], "xf": Transform3D(basis, at)})
			break
	if not palette.realistic:
		return
	for p: Array in YARD_PAVING:
		_batch.box(p[0], sector_center(p[0]) + (p[1] as Vector3) + Vector3(0, 0.008, 0), Vector3(p[2].x, 0.016, p[2].y), p[3], Vector3.ZERO, false)
	for pool: Array in YARD_POOLS:
		var l := SpotLight3D.new()
		l.position = sector_center(pool[0]) + (pool[1] as Vector3) + Vector3(0, pool[2], 0)
		l.rotation_degrees.x = -90.0
		l.light_color = Color(1.0, 0.8, 0.54)
		l.light_energy = pool[3]
		l.set_meta("shine", 1.2)
		l.spot_range = 16.0
		l.spot_angle = 62.0
		add_child(l)
		sector_lights[pool[0]].append(l)


## Where nothing solid may be put: landing and extraction points, phones, loot, ladders, vaults.
func _keep_clear() -> Array:
	var points: Array = extraction_points.values() + payphones + INSERTIONS
	for lp: Dictionary in loot_points:
		points.append(lp.pos)
	for l in ladders:
		points.append(l.position)
	for v: Dictionary in vaults:
		points.append(v.front)
	return points


func _port() -> void:
	var points := _keep_clear()
	_cargo(points)
	for spot: Array in PORT:
		var basis := Basis(Vector3.UP, deg_to_rad(spot[3]))
		for step: Vector2 in [Vector2.ZERO, Vector2(3, 0), Vector2(-3, 0), Vector2(0, 2.5), Vector2(0, -2.5), Vector2(6, 0), Vector2(-6, 0), Vector2(0, 5), Vector2(0, -5)]:
			var at := sector_center(spot[0]) + (spot[2] as Vector3) + Vector3(step.x, 0, step.y)
			if not _port_room(spot[1], at, basis, points):
				continue
			for b: Array in PortParts.BODIES[spot[1]]:
				_batch.box(spot[0], at + basis * (b[0] as Vector3), b[1], GreyboxBatch.HIDDEN + "crate" if palette.realistic else "car", Vector3(0, spot[3], 0))
			port.append({"sector": spot[0], "id": spot[1], "pos": at, "yaw": deg_to_rad(spot[3])})
			if palette.realistic:
				models.append({"sector": spot[0], "id": spot[1], "xf": Transform3D(basis, at)})
				if spot[1] == "flood_mast":
					_flood_light(spot[0], at)
			break


## More containers (L-518): the yard's loose ones grow into proper blocks, end to end and two deep, some two high, and
## the Docks and Warehouses get blocks of their own. The lanes between the rows stay open for trucks and people.
func _cargo(points: Array) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = _rng.seed ^ 0x5C4A
	var c := sector_center("containers")
	var first: Array = []
	for f: Dictionary in _batch.footprints:
		var r: Rect2 = f.rect
		if f.chunk == "containers" and absf(r.size.x - 6.0) < 0.1 and absf(r.size.y - 2.4) < 0.1 and f.top < 3.0:
			first.append(Vector3(r.get_center().x, 0, r.get_center().y))
	for p: Vector3 in first:
		if rng.randf() < 0.75:                                     # behind it, back to back (loot and ladders are in front)
			_container("containers", p + Vector3(0, 0, -2.46), false, rng, points)
		if rng.randf() < 0.7 and absf(p.x + 6.06 - c.x) < 84.0:   # end to end
			_container("containers", p + Vector3(6.06, 0, 0), false, rng, points)
			if rng.randf() < 0.7:
				_container("containers", p + Vector3(6.06, 0, -2.46), false, rng, points)
	for b: Array in CARGO:
		var along := Vector3(6.06, 0, 0) if b[2] else Vector3(0, 0, 6.06)
		var across := Vector3(0, 0, 2.46) if b[2] else Vector3(2.46, 0, 0)
		for i in int(b[3]):
			for j in 2:
				_container(b[0], sector_center(b[0]) + (b[1] as Vector3) + along * (i - (int(b[3]) - 1) * 0.5) + across * (j - 0.5), not b[2], rng, points)


func _container(sector: String, at: Vector3, turned: bool, rng: RandomNumberGenerator, points: Array) -> void:
	var size := Vector3(2.4, 2.6, 6.0) if turned else Vector3(6.0, 2.6, 2.4)
	var k := rng.randi()
	var two := rng.randf() < 0.35
	var r := Rect2(at.x - size.x * 0.5, at.z - size.z * 0.5, size.x, size.z)
	for f: Dictionary in _batch.footprints:
		if f.chunk == "ground" or f.top <= 0.2:
			continue
		var box: Rect2 = f.rect                                     # flush with other containers, clear of all else
		var other := absf(maxf(box.size.x, box.size.y) - 6.0) < 0.1 and absf(minf(box.size.x, box.size.y) - 2.4) < 0.1
		if r.grow(0.02 if other else 1.4).intersects(box):
			return
	for p: Vector3 in points:
		if r.grow(0.9).has_point(Vector2(p.x, p.z)):
			return
	for level in (2 if two else 1):
		var paint: String = CARGO_COLOURS[(k + level) % 3]
		var p := at + Vector3(0, 1.3 + 2.6 * level, 0)
		_batch.box(sector, p, size, paint)
		if palette.realistic:
			_container_frame(p, turned, paint, (k + level) % 4, sector)
	cargo.append({"sector": sector, "pos": at, "turned": turned, "high": 2 if two else 1})


## Room for `id` at `at`: 1.2 m clear of every solid box, 1.6 m of loot, ladders and the like.
func _port_room(id: String, at: Vector3, basis: Basis, points: Array) -> bool:
	return _room_for(PortParts.BODIES[id], at, basis, points, _batch.footprints)


func _room_for(parts: Array, at: Vector3, basis: Basis, points: Array, solid: Array) -> bool:
	for b: Array in parts:
		var ab := Transform3D(basis, at + basis * (b[0] as Vector3)) * AABB((b[1] as Vector3) * -0.5, b[1])
		var r := Rect2(ab.position.x, ab.position.z, ab.size.x, ab.size.z)
		for f: Dictionary in solid:
			if f.chunk != "ground" and f.top > 0.2 and r.grow(1.2).intersects(f.rect):
				return false
		for p: Vector3 in points:
			if r.grow(1.6).has_point(Vector2(p.x, p.z)):
				return false
	return true


## The mast's light: one wide spot straight down (spots have their own slots on the phone, so no street lamp is lost).
func _flood_light(sector: String, at: Vector3) -> void:
	var l := SpotLight3D.new()
	l.position = at + Vector3(0, PortParts.MAST_H - 0.6, 0)
	l.rotation_degrees.x = -90.0
	l.light_color = Color(1.0, 0.94, 0.82)
	l.light_energy = 42.0
	l.set_meta("shine", 5.0)                   # what the puddles mirror: a lamp, not a searchlight
	l.spot_range = 34.0
	l.spot_angle = 58.0
	l.spot_attenuation = 0.8
	add_child(l)
	sector_lights[sector].append(l)


## Vehicles (SYS-W12 part 2, D-1161): one of each model parked at a road edge a short run from an insertion point,
## between the street lamps. Added after the navigation bake: they move, so bots path around them live.
const VEHICLE_SPOTS := [["pikoo", Vector3(-94.5, 0.05, -235), 0.0], ["tez", Vector3(105.5, 0.05, -232), PI],
	["saranga", Vector3(-245, 0.05, 105.5), PI * 0.5], ["dabba", Vector3(245, 0.05, -94.5), -PI * 0.5],
	["tuk", Vector3(94.5, 0.05, 160), 0.0],
	# Boats (SYS-D3) moored either side of the Docks pier, bows out to sea; y = the waterline less their draft.
	["doonga", Vector3(224.5, Waves.SEA_Y - 0.32, 284.0), PI], ["bijli", Vector3(235.8, Waves.SEA_Y - 0.42, 286.0), PI]]
const PIER := Rect2(226.5, 271.0, 7.0, 28.0)   ## the Docks pier's deck (x, z) inside its railings


func _park_vehicles() -> void:
	Vehicle.shore = shore_point
	Waves.areas = [Rect2(-HALF, WATER_Z + 0.6, HALF * 2.0, 60.0)]   # the harbour: swimmable (SYS-D3)
	_water_bounds()
	_water_ladders()
	for spot: Array in VEHICLE_SPOTS:
		var v := Vehicle.create(load("res://game/data/vehicles/%s.tres" % spot[0]))
		v.position = spot[1]
		v.rotation.y = spot[2]
		add_child(v)
		vehicles.append(v)


## Where people from a sunk boat stand (no swimming yet, SYS-D3): on the pier when it's near, else the quay.
static func shore_point(p: Vector3) -> Vector3:
	if absf(p.x - PIER.get_center().x) < 18.0 and p.z < PIER.end.y + 12.0:
		return Vector3(clampf(p.x, PIER.position.x, PIER.end.x), 0.05, clampf(p.z, PIER.position.y, PIER.end.y))
	return Vector3(clampf(p.x, -HALF + 2.0, HALF - 2.0), 0.05, WATER_Z - 1.5)


## Boats and swimmers stay in the harbour: low walls under the water at the map's edges, and the quay's face
## under the water (so nobody swims in under the land).
func _water_bounds() -> void:
	for spec in [[Vector3(0, -1.5, WATER_Z + 58.0), Vector3(HALF * 2.0, 3.0, 1.0)],
			[Vector3(0, -2.6, WATER_Z + 0.3), Vector3(HALF * 2.0, 4.0, 0.6)],
			[Vector3(-HALF + 0.5, -1.5, WATER_Z + 30.0), Vector3(1.0, 3.0, 60.0)],
			[Vector3(HALF - 0.5, -1.5, WATER_Z + 30.0), Vector3(1.0, 3.0, 60.0)]]:
		var body := StaticBody3D.new()
		body.name = "WaterBound"
		body.position = spec[0]
		var cs := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = spec[1]
		cs.shape = box
		body.add_child(cs)
		add_child(body)


## Ladders out of the water (SYS-D3): up the quay wall every 100 m or so, and up the pier's sides and end.
func _water_ladders() -> void:
	for x in [-230.0, -130.0, -30.0, 70.0, 170.0, 265.0]:
		_ladder(Vector3(x, Waves.SEA_Y - 1.5, WATER_Z + 0.6), 1.2 - (Waves.SEA_Y - 1.5), Vector3(0, 0, 1))
	var pier_top := 1.0                                       # over the railing
	_ladder(Vector3(PIER.position.x - 0.85, Waves.SEA_Y - 1.5, 292.0), pier_top - (Waves.SEA_Y - 1.5), Vector3(-1, 0, 0))
	_ladder(Vector3(PIER.end.x + 0.85, Waves.SEA_Y - 1.5, 278.0), pier_top - (Waves.SEA_Y - 1.5), Vector3(1, 0, 0))
	_ladder(Vector3(PIER.get_center().x, Waves.SEA_Y - 1.5, PIER.end.y + 1.35), pier_top - (Waves.SEA_Y - 1.5), Vector3(0, 0, 1))


func _exit_tree() -> void:
	Waves.areas = []
	RainCover.clear()


## World streaming (SYS-W3, D-1159): the props of every dressing go into 100 m cells and load around the camera.
func _stream_props() -> CellLoader:
	var loader := CellLoader.new()
	loader.name = "CellLoader"
	var ml := Engine.get_main_loop() as SceneTree
	var g: Node = ml.root.get_node_or_null("Graphics") if ml else null
	loader.tier = int(g.get("tier")) if g else 1
	for root_name in ["DocksDressing", "HarbourDressing", "SectorLamps"]:
		var root := get_node_or_null(root_name)
		if root:
			loader.adopt(root)
	add_child(loader)
	return loader


func _bake() -> void:
	var nm := NavigationMesh.new()
	nm.cell_size = 0.5
	nm.cell_height = 0.25
	nm.agent_radius = 0.5
	nm.agent_height = 2.0
	nm.agent_max_climb = 0.5
	nm.agent_max_slope = 46.0
	nm.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	navigation_mesh = nm
	bake_navigation_mesh(false)


# ---------------------------------------------------------------- ground, water, roads

func _ground_and_bounds() -> void:
	var land_depth := WATER_Z + HALF
	# In 50 m tiles: each piece of ground gets its own nearby lamps (see GreyboxBatch.split_chunks).
	var tiles_z := ceili(land_depth / 50.0)
	for ix in 12:
		for iz in tiles_z:
			var z0 := -HALF + iz * 50.0
			var depth := minf(50.0, WATER_Z - z0)
			_batch.box("ground", Vector3(-HALF + ix * 50.0 + 25.0, -0.5, z0 + depth * 0.5), Vector3(50, 1, depth), "floor")
	_batch.box("ground", Vector3(0, -1.4, WATER_Z + 30), Vector3(HALF * 2, 0.2, 60), "water", Vector3.ZERO, false)
	# Fences around the land; the shoreline is blocked except for the pier.
	var edge := GreyboxBatch.INVISIBLE if palette.realistic else "wall"
	_batch.box("ground", Vector3(0, 3, -HALF - 0.5), Vector3(HALF * 2, 6, 1), edge)
	_batch.box("ground", Vector3(-HALF - 0.5, 3, 0), Vector3(1, 6, HALF * 2), edge)
	_batch.box("ground", Vector3(HALF + 0.5, 3, 0), Vector3(1, 6, HALF * 2), edge)
	if palette.realistic:   # the boundary wall in 5 m precast bays, its face toward the map (D-1247)
		for i in 120:
			var along := -HALF + 2.5 + i * 5.0
			var id := "perimeter_wall_b" if i % 7 == 3 else "perimeter_wall"
			models.append({"sector": sector_at(Vector3(along, 0, -HALF + 1.0)), "id": id,
				"xf": Transform3D(Basis.IDENTITY, Vector3(along, 0, -HALF - 0.5))})
			if along < WATER_Z:   # the side walls stop at the shore
				models.append({"sector": sector_at(Vector3(-HALF + 1.0, 0, along)), "id": id,
					"xf": Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-HALF - 0.5, 0, along))})
				models.append({"sector": sector_at(Vector3(HALF - 1.0, 0, along)), "id": id,
					"xf": Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(HALF + 0.5, 0, along))})
	var quay := GreyboxBatch.INVISIBLE if palette.realistic else "wall"
	_batch.box("ground", Vector3(-35, 0.6, WATER_Z + 0.3), Vector3(530, 1.2, 0.6), quay)   # sea wall
	_batch.box("ground", Vector3(268, 0.6, WATER_Z + 0.3), Vector3(56, 1.2, 0.6), quay)
	if palette.realistic:   # the sea wall in 5 m bays, part by part (D-1246)
		for run: Array in [[-300.0, 530.0], [240.0, 56.0]]:
			var bays := int(round(run[1] / 5.0))
			var len_x: float = run[1] / bays
			for i in bays:
				var x: float = run[0] + len_x * (i + 0.5)
				models.append({"sector": sector_at(Vector3(x, 0, WATER_Z - 1.0)), "id": "quay_wall_ring" if i % 6 == 3 else "quay_wall",
					"xf": Transform3D(Basis.IDENTITY.scaled(Vector3(len_x / 5.0, 1, 1)), Vector3(x, 0, WATER_Z + 0.3))})


func _roads() -> void:
	for x in [-100.0, 100.0]:
		for i in 12:   # 570 m in 47.5 m pieces, from z = -300 to 270
			_batch.box("ground", Vector3(x, 0.01, -300.0 + 47.5 * (i + 0.5)), Vector3(14, 0.02, 47.5), "road", Vector3.ZERO, false)
	for z in [-100.0, 100.0]:
		for i in 12:
			_batch.box("ground", Vector3(-300.0 + 50.0 * (i + 0.5), 0.01, z), Vector3(50, 0.02, 14), "road", Vector3.ZERO, false)
	if palette.realistic:
		_street_lamps()
		_skyline()
	for x in [-100.0, 100.0]:
		for z in [-100.0, 100.0]:
			_lamp(Vector3(x + 9, 0, z + 9), Color("ffd27a"), sector_at(Vector3(x + 9, 0, z + 9)))


## Sodium lamps down both sides of every road, staggered every 40 m (LC-002, D-1055): pole, arm, glowing head, halo
## and lit rain, from NightKit like the intro's street. Screens only (palette.realistic); they go dark with their
## sector in a power cut. Never on servers or in tests, so gameplay and navigation are unchanged.
var street_lamps: Array = []                 ## NightKit lamp dictionaries, with "sector"


func _street_lamps() -> void:
	for spot: Array in street_lamp_spots():
		_street_lamp(spot[0], spot[1])


## Where the street lamps stand, [foot, yaw] in the order placed. The same on servers (which draw no lamps) so things
## on the pavement can keep clear of the poles (D-1282).
static func street_lamp_spots() -> Array:
	var out := []
	for road in [-100.0, 100.0]:
		for i in 20:
			var along := -285.0 + i * 30.0
			var side := 1.0 if i % 2 == 0 else -1.0
			if absf(absf(along) - 100.0) < 14.0 or along > WATER_Z - 6.0:
				continue                         # leave the crossings to their big lamps; none in the sea
			out.append([Vector3(road + side * 8.2, 0, along), PI * 0.5 * -side])        # along a north–south road
			out.append([Vector3(along, 0, road + side * 8.2), PI * 0.5 + PI * 0.5 * side])   # along an east–west road
	return out


## The rest of Kalapur behind the fences (screens only, no collision). Seeded, so every match sees the same city.
func _skyline() -> void:
	add_child(SkylineBlocks.build(HALF))


## A ladder against a wall: `out` points away from the wall, where the climber stands (CBT-001).
func _ladder(at: Vector3, height: float, out: Vector3) -> void:
	var l := Ladder.new()
	l.height = height
	add_child(l)
	l.position = at
	l.basis = Basis.looking_at(-out, Vector3.UP)   # +Z of the ladder = out
	ladders.append(l)


var ladders: Array[Ladder] = []


const LAMP_DETAIL_M := 90.0   ## street lamp poles, arms and rain shafts are drawn up to this far (GFX-005)


func _street_lamp(pos: Vector3, yaw: float) -> void:
	lamp_feet.append(pos)
	var lamp := NightKit.street_lamp(self, pos, NightKit.SODIUM, 7.0, 1.0, 0.6)
	(lamp.light as OmniLight3D).omni_range = 19.0            # a wide pool on the road and the pavement
	(lamp.light as OmniLight3D).light_energy = 3.2
	(lamp.light as OmniLight3D).omni_attenuation = 0.9      # a soft falloff: the pool reaches the kerb
	(lamp.root as Node3D).rotation.y = yaw
	# GFX-005: five drawables a lamp add up fast (≈70 lamps). No shadows from them; pole, arm and rain shaft only
	# up close; the glowing head and halo out to the tier's far distance, so rows of lamps still read far away.
	for g in (lamp.root as Node3D).get_children():
		if g is GeometryInstance3D:
			var gi := g as GeometryInstance3D
			gi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if gi == lamp.halo or (gi is MeshInstance3D and (gi as MeshInstance3D).material_override == lamp.head):
				gi.set_meta("far_fade", true)
			else:
				gi.visibility_range_end = LAMP_DETAIL_M
				gi.visibility_range_end_margin = 10.0
				gi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	var sector := sector_at(pos)
	lamp["sector"] = sector
	street_lamps.append(lamp)
	sector_lights[sector].append(lamp.light)


func _lamp(pos: Vector3, color: Color, sector: String) -> void:
	_batch.box(sector, pos + Vector3(0, 3, 0), Vector3(0.25, 6, 0.25), GreyboxBatch.INVISIBLE if palette.realistic else "wall")
	if palette.realistic:   # a cast-iron lamp post with a lantern lit in the light's colour (D-1245)
		models.append({"sector": sector, "id": FixtureParts.lamp_id(color), "xf": Transform3D(Basis.IDENTITY, pos)})
	var l := OmniLight3D.new()
	l.position = pos + Vector3(0, 6, 0)
	l.light_color = color
	l.light_energy = 2.5
	l.omni_range = 22.0
	add_child(l)
	sector_lights[sector].append(l)


## A lit-sign material for `sector` that a power cut switches off (D-1481).
func sector_glow(sector: String, color: Color, energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = color
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = energy
	sector_glows[sector].append(m)
	return m


## The shop tubes' light on the walls of `sector`: one material a sector, dark in a power cut (last_call_rules.gd).
var tube_glows := {}


func _tube_glow(sector: String) -> ShaderMaterial:
	if not tube_glows.has(sector):
		var m := ShaderMaterial.new()
		m.shader = ShopFace.WASH
		tube_glows[sector] = m
	return tube_glows[sector]


## D-1508: a 2 m footway of concrete slabs round a building at street level, so the buildings stand on pavements and
## not straight out of one endless sheet of wet tarmac. Looks only and flush with the ground (top 13 mm, under a
## road's 20 mm), so nobody trips on it and a road crossing it stays on top. One material in the building's sector
## (one draw call per sector; a separate kerb material, or the ground's cells, broke the medium draw-call budget).
const FOOTWAY := 2.0

func _footway(sector: String, c: Vector3, w: float, d: float) -> void:
	_batch.box(sector, Vector3(c.x, 0.0065, c.z), Vector3(w + FOOTWAY * 2.0, 0.013, d + FOOTWAY * 2.0), "pavement", Vector3.ZERO, false)


func _neon_strip(sector: String, pos: Vector3, size: Vector3) -> void:
	_batch.box(sector, pos, size, "neon_pink", Vector3.ZERO, false)


# ---------------------------------------------------------------- building generator

## A building with doors, windows, floors linked by switchback ramps, optional roof access.
## Returns the roof height. Adds loot points on every floor (and a safe on the top floor if asked).
func _building(sector: String, c: Vector3, w: float, d: float, floors: int, doors: Array,
		roof_access := false, safe := false, material := "wall") -> float:
	var height := floors * FLOOR_H
	var tier: String = RISK[sector]
	buildings.append({"sector": sector, "c": c, "w": w, "d": d, "height": height, "roof_access": roof_access})
	if palette.realistic and absf(c.y) < 0.5:
		_footway(sector, c, w, d)
	for side in ["n", "s", "e", "w"]:
		_facade(sector, c, w, d, floors, side, doors.has(side), material)
	# Floors: slab at each level, with a hole where the ramp from below arrives.
	for level in range(1, floors + 1):
		var arriving_side := 1.0 if (level - 1) % 2 == 0 else -1.0
		var top_floor := level == floors
		var has_hole := not top_floor or roof_access
		_slab(sector, c, w, d, level * FLOOR_H, arriving_side if has_hole else 0.0)
	# Ramps: from level k to k+1, alternating sides (switchback).
	for k in floors:
		if k + 1 == floors and not roof_access:
			break
		var side := 1.0 if k % 2 == 0 else -1.0
		var x := c.x + side * (w * 0.5 - WALL - RAMP_W * 0.5 - 0.1)
		var z_low := c.z + d * 0.5 - WALL - 0.3
		var length := sqrt(RAMP_RUN * RAMP_RUN + FLOOR_H * FLOOR_H)
		var angle := rad_to_deg(atan2(FLOOR_H, RAMP_RUN))
		var centre := Vector3(x, k * FLOOR_H + FLOOR_H * 0.5 - 0.106, z_low - RAMP_RUN * 0.5)
		ramps.append({"sector": sector, "pos": Vector3(x, k * FLOOR_H, z_low + 0.066), "side": side})
		_batch.box(sector, centre, Vector3(RAMP_W, 0.25, length), "crate", Vector3(angle, 0, 0))
	if roof_access:
		for s in [[Vector3(0, 0.5, -d * 0.5), Vector3(w, 1, 0.3)], [Vector3(0, 0.5, d * 0.5), Vector3(w, 1, 0.3)],
				[Vector3(-w * 0.5, 0.5, 0), Vector3(0.3, 1, d)], [Vector3(w * 0.5, 0.5, 0), Vector3(0.3, 1, d)]]:
			_batch.box(sector, c + Vector3(0, height, 0) + s[0], s[1], material)
	# Loot on each floor (away from the ramp holes), plus the roof when reachable.
	var levels := floors + (1 if roof_access else 0)
	for level in levels:
		for i in 2:
			var p := c + Vector3(_rng.randf_range(-w * 0.3, w * 0.15), level * FLOOR_H, _rng.randf_range(-d * 0.35, d * 0.05))
			if level == 1 and _void_north > 0.0:   # not over the void
				p.z = maxf(p.z, c.z - d * 0.5 + _void_north + 1.0)
			loot_points.append({"pos": p, "tier": tier, "kind": "floor"})
	if safe:
		var top := (floors - 1) * FLOOR_H
		var safe_pos := c + Vector3(-w * 0.5 + 1.2, top, -d * 0.5 + 1.2)
		_batch.box(sector, safe_pos + Vector3(0, 0.6, 0), Vector3(0.9, 1.2, 0.7), "safe")
		loot_points.append({"pos": safe_pos + Vector3(0.9, 0, 0.6), "tier": tier, "kind": "safe"})
	return height


## One outside wall, with a door on the ground floor (if asked) and a window on every floor.
func _facade(sector: String, c: Vector3, w: float, d: float, floors: int, side: String, door: bool, material: String) -> void:
	var along_x := side == "n" or side == "s"
	var length := w if along_x else d
	var offset := Vector3(0, 0, (-d if side == "n" else d) * 0.5) if along_x else Vector3((-w if side == "w" else w) * 0.5, 0, 0)
	for f in floors:
		var y0 := f * FLOOR_H
		var gap := 2.2 if (door and f == 0) else 1.6          # door or window width
		var gap_bottom := 0.0 if (door and f == 0) else 1.0
		var gap_top := 2.4 if (door and f == 0) else 2.2
		var seg := (length - gap) * 0.5
		for sgn in [-1.0, 1.0]:
			var along: float = sgn * (gap * 0.5 + seg * 0.5)
			var pos := c + offset + (Vector3(along, 0, 0) if along_x else Vector3(0, 0, along)) + Vector3(0, y0 + FLOOR_H * 0.5, 0)
			var size := Vector3(seg, FLOOR_H, WALL) if along_x else Vector3(WALL, FLOOR_H, seg)
			_batch.box(sector, pos, size, material)
		if gap_bottom > 0.0:
			var sill := c + offset + Vector3(0, y0 + gap_bottom * 0.5, 0)
			_batch.box(sector, sill, Vector3(gap, gap_bottom, WALL) if along_x else Vector3(WALL, gap_bottom, gap), material)
		var yaw: float = {"s": 0.0, "n": PI, "e": PI * 0.5, "w": -PI * 0.5}[side]
		openings.append({"sector": sector, "pos": c + offset + Vector3(0, y0 + gap_bottom, 0), "yaw": yaw,
			"door": door and f == 0, "floor": f, "style": material})
		# Windows on the solid stretches either side (looks only: the wall stays solid), every ~3.2 m, clear of the
		# opening and the corners. Not on industrial ground floors.
		if not (f == 0 and material in ["warehouse", "station"]):
			var inner := gap * 0.5 + 1.7                       # nearest a window's centre may be to the opening
			var outer := length * 0.5 - 1.25                   # and to the corner
			var room := outer - inner
			if room >= 0.0:
				var count := int(floor(room / 3.2)) + 1
				var step := room / maxf(1.0, float(count - 1)) if count > 1 else 0.0
				for sgn in [-1.0, 1.0]:
					for i in count:
						var along: float = sgn * (inner + (step * i if count > 1 else room * 0.5))
						blinds.append({"sector": sector, "yaw": yaw, "floor": f,
							"pos": c + offset + (Vector3(along, 0, 0) if along_x else Vector3(0, 0, along)) + Vector3(0, y0 + 1.0, 0)})
		var lintel_h := FLOOR_H - gap_top
		var lintel := c + offset + Vector3(0, y0 + gap_top + lintel_h * 0.5, 0)
		_batch.box(sector, lintel, Vector3(gap, lintel_h, WALL) if along_x else Vector3(WALL, lintel_h, gap), material)


## Floor slab at height y. hole_side ±1 = leave a ramp hole near the +Z wall on that x side; 0 = solid.
## Metres along a building's north side left open in its first-floor slab (the metro hall's void over the tracks,
## D-1239); 0 for every other building.
var _void_north := 0.0


func _slab(sector: String, c: Vector3, w: float, d: float, y: float, hole_side: float) -> void:
	var t := 0.25
	if hole_side == 0.0:
		_batch.box(sector, c + Vector3(0, y - t * 0.5, 0), Vector3(w, t, d), "floor")
		return
	var hole_d := RAMP_RUN + 0.6
	var hole_w := RAMP_W + 0.6
	var main_d := d - hole_d - WALL - _void_north
	_batch.box(sector, c + Vector3(0, y - t * 0.5, -d * 0.5 + _void_north + main_d * 0.5), Vector3(w, t, main_d), "floor")
	if _void_north > 0.0:   # the mezzanine's edge over the void: a glass balustrade on a steel kerb (D-1239)
		var edge := c + Vector3(0, y, -d * 0.5 + _void_north + 0.1)
		_batch.box(sector, edge + Vector3(0, 0.08, 0), Vector3(w - WALL * 2.0, 0.16, 0.2), "rail")
		_batch.box(sector, edge + Vector3(0, 0.6, 0), Vector3(w - WALL * 2.0, 0.9, 0.04), "glass")
	var strip_w := w - hole_w - WALL
	var strip_x := -hole_side * (w * 0.5 - strip_w * 0.5)
	_batch.box(sector, c + Vector3(strip_x, y - t * 0.5, d * 0.5 - (hole_d + WALL) * 0.5), Vector3(strip_w, t, hole_d + WALL), "floor")


func _props(sector: String, c: Vector3, count: int, area: float, material := "crate") -> void:
	for i in count:
		var p := c + Vector3(_rng.randf_range(-area, area), 0, _rng.randf_range(-area, area))
		var s := Vector3(_rng.randf_range(1, 2.5), _rng.randf_range(0.8, 1.6), _rng.randf_range(1, 2.5))
		# Realism pass: a loaded pallet stretched to the box, which is then collision only (D-1234).
		var detailed := palette.realistic and material == "crate"
		_batch.box(sector, p + Vector3(0, s.y * 0.5, 0), s, GreyboxBatch.INVISIBLE if detailed else material)
		if detailed:
			# D-1476: real-sized pallets (about 1.2 x 1.1 m) side by side over the box, a little apart and each a
			# slightly different height, instead of one pallet stretched to 2.5 m. Varied by index, not by _rng, so
			# the rest of the map is laid out exactly as before.
			var nx := maxi(1, roundi(s.x / 1.2))
			var nz := maxi(1, roundi(s.z / 1.1))
			for ix in nx:
				for iz in nz:
					var j := i * 7 + ix * 3 + iz
					var cell := Vector3(s.x / nx * 0.96, s.y * (1.0 - 0.12 * float((j * 5) % 3) / 2.0), s.z / nz * 0.96)
					var off := Vector3(-s.x * 0.5 + (ix + 0.5) * s.x / nx, 0.0, -s.z * 0.5 + (iz + 0.5) * s.z / nz)
					var turn := 0.0 if j % 2 == 0 else PI
					models.append({"sector": sector, "id": CargoParts.IDS[(j + sector.length()) % CargoParts.IDS.size()],
						"xf": Transform3D(Basis(Vector3.UP, turn).scaled(cell), p + off)})
		if i % 3 == 0:
			loot_points.append({"pos": p + Vector3(s.x * 0.5 + 0.8, 0, 0), "tier": RISK[sector], "kind": "floor"})


func _car(sector: String, p: Vector3, rot := 0.0) -> void:
	# Realism pass: a parked part-built car over the two boxes, which are then collision only (D-1235).
	var mat := GreyboxBatch.INVISIBLE if palette.realistic else "car"
	_batch.box(sector, p + Vector3(0, 0.6, 0), Vector3(1.9, 1.2, 4.4), mat, Vector3(0, rot, 0))
	_batch.box(sector, p + Vector3(0, 1.45, 0), Vector3(1.7, 0.6, 2.4), mat, Vector3(0, rot, 0))
	if palette.realistic:
		var n := 0
		for m: Dictionary in models:
			n += int(m.sector == sector and ParkedCars.is_car(m.id))
		models.append({"sector": sector, "id": ParkedCars.pick(sector, n),
			"xf": Transform3D(Basis(Vector3.UP, deg_to_rad(rot)), p)})


# ---------------------------------------------------------------- sectors

func _warehouses(c: Vector3) -> void:
	for p in [Vector3(-45, 0, -40), Vector3(40, 0, -45), Vector3(-40, 0, 45), Vector3(45, 0, 40)]:
		var h := _building("warehouses", c + p, 34, 18, 2, ["s", "n", "e"], false, p.x > 0 and p.z > 0, "warehouse")
		if palette.realistic:   # a corrugated gable roof with ventilators, gutters and downpipes (D-1489)
			var roof := Node3D.new()
			roof.name = "WarehouseRoof"
			roof.position = c + p + Vector3(0, h, 0)
			add_child(roof)
			var k := PartKit.new()
			if not PartKit.cached("warehouse_roof"):
				WarehouseRoof.build(k, 34.0, 18.0, h)
			for mi: MeshInstance3D in k.commit(roof, "Look", 240.0, "warehouse_roof"):
				if mi:
					mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_props("warehouses", c, 14, 80)
	_lamp(c + Vector3(0, 0, 0), Color("9fb4ff"), "warehouses")


func _metro(c: Vector3) -> void:
	# Station hall (open to the south) with the platform and tracks along its north side.
	var hall := c + Vector3(0, 0, -45)
	_void_north = 7.6   # the first floor stops short of the tracks: a mezzanine over the train (D-1239)
	_building("metro", hall, 64, 34, 2, ["s", "e", "w"], false, false, "station")
	_void_north = 0.0
	_batch.box("metro", hall + Vector3(0, -0.4, -13), Vector3(60, 0.2, 4), "rail", Vector3.ZERO, false)
	extraction_points["metro"] = hall + Vector3(0, 0, -8)
	metro_train = Node3D.new()
	if palette.realistic:   # the train and its track part by part (D-1238)
		var cars := MetroTrain.build()
		cars.position = hall + Vector3(0, 0.04, -13.0)      # on the rail heads
		metro_train.add_child(cars)
		var track := MetroTrain.track(60.0)
		track.position = hall + Vector3(0, -0.14, -13.0)    # rails set into the floor
		add_child(track)
		# The platform (D-1239): its edge along the track, tube lights along the back wall on both levels, and two
		# lamps over the platform so the waiting train and the edge can be seen.
		var x := -28.0
		while x <= 28.0:
			models.append({"sector": "metro", "id": "platform_edge", "xf": Transform3D(Basis(Vector3.UP, PI), hall + Vector3(x, 0, -11.15))})
			x += 4.0
		for tx: float in [-24.0, -12.0, 0.0, 12.0, 24.0]:
			for y0: float in [0.0, FLOOR_H]:
				models.append({"sector": "metro", "id": "tube_on", "xf": Transform3D(Basis(), hall + Vector3(tx, y0, -16.85))})
		for lx: float in [-14.0, 14.0]:
			var lamp := OmniLight3D.new()
			lamp.light_color = Color(0.9, 0.95, 1.0)
			lamp.light_energy = 1.6
			lamp.omni_range = 16.0
			lamp.shadow_enabled = false
			lamp.position = hall + Vector3(lx, 2.6, -10.5)
			add_child(lamp)
	else:
		var train := MeshInstance3D.new()
		var tm := BoxMesh.new()
		tm.size = Vector3(56, 3.2, 3.2)
		train.mesh = tm
		train.material_override = palette.material_for("train")
		train.position = hall + Vector3(0, 1.6, -13.5)
		metro_train.add_child(train)
	metro_train.visible = false
	add_child(metro_train)
	if palette.realistic:   # D-1518: the concourse under the mezzanine lit by recessed panels, their light on the floor
		_metro_concourse_lights(hall)
	if palette.realistic:   # a backlit station-name box and a glass canopy over the door (D-1481)
		var front := Node3D.new()
		front.name = "MetroFront"
		front.position = hall + Vector3(0, 0, 17)
		add_child(front)
		var k := PartKit.new()
		MetroFront.build(k, sector_glow("metro", Color(0.92, 0.96, 1.0), 1.6))
		for mi: MeshInstance3D in k.commit(front, "MetroFront", 220.0):
			if mi:
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	else:
		_neon_strip("metro", hall + Vector3(0, 5.6, 17.2), Vector3(30, 0.3, 0.1))
	for x in [-20.0, 0.0, 20.0]:
		_batch.box("metro", hall + Vector3(x, 1.0, 4), Vector3(4, 2, 1.2), GreyboxBatch.INVISIBLE if palette.realistic else "crate")   # kiosks
		if palette.realistic:   # ticket and drinks machines over the box (D-1244)
			models.append({"sector": "metro", "id": "metro_kiosk", "xf": Transform3D(Basis(Vector3.UP, PI), hall + Vector3(x, 0, 4))})
		loot_points.append({"pos": hall + Vector3(x + 3, 0, 4), "tier": "high", "kind": "register"})
	_props("metro", c + Vector3(0, 0, 45), 8, 60)
	_lamp(hall + Vector3(0, 0, 25), Color("3de0ff"), "metro")


## D-1518: recessed LED panels in the mezzanine's underside over the concourse (the ground floor south of the
## void) and a soft pool of their light on the floor under each, since the phone has no light slots left there and
## the concourse was pitch black. Both go dark in the Metro's power cut (sector_glows).
func _metro_concourse_lights(hall: Vector3) -> void:
	var k := PartKit.new()
	k.custom_mats["lamp"] = sector_glow("metro", Color(0.9, 0.95, 1.0), 1.5)
	var spots: Array[Vector3] = []
	for px: float in [-25.0, -15.0, -5.0, 5.0, 15.0, 25.0]:
		for pz: float in [-4.5, 2.0, 8.5]:   # clear of the ramp's hole by the south wall
			var p := Vector3(px, FLOOR_H - 0.25 - 0.012, pz)   # under the slab (0.25 thick)
			k.box("paint_matte", Color(0.7, 0.7, 0.68), p + Vector3(0, 0.005, 0), Vector3(1.3, 0.02, 0.7))   # the trim
			k.box("lamp", Color.WHITE, p - Vector3(0, 0.008, 0), Vector3(1.2, 0.01, 0.6))
			spots.append(Vector3(px, 0.03, pz))
	var node := Node3D.new()
	node.name = "MetroConcourseLights"
	node.position = hall
	add_child(node)
	for mi: MeshInstance3D in k.commit(node, "panels", 120.0):
		if mi:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pool := StandardMaterial3D.new()
	pool.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pool.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	pool.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	pool.disable_fog = true
	pool.albedo_color = Color(0.3, 0.32, 0.34)
	var g := GradientTexture2D.new()
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0.5, 0.5)
	g.fill_to = Vector2(1.0, 0.5)
	var grad := Gradient.new()
	grad.set_color(0, Color(1, 1, 1))
	grad.set_color(1, Color(0, 0, 0))
	grad.add_point(0.5, Color(0.3, 0.3, 0.3))   # a broad, soft spill that overlaps its neighbours
	g.gradient = grad
	g.width = 128
	g.height = 128
	pool.albedo_texture = g
	sector_glows["metro"].append(pool)     # a power cut turns it to a faint grey: as good as dark
	var pools := AlleyParts.light_pools(spots, 7.0, 5.5, pool)
	pools.visibility_range_end = 90.0
	node.add_child(pools)


func _rooftops(c: Vector3) -> void:
	var roof := _building("rooftops", c + Vector3(0, 0, -10), 22, 22, 4, ["s", "w"], true, true, "tower")
	extraction_points["heli"] = c + Vector3(-3, roof, -14)
	if palette.realistic:   # a real helipad: deck, markings, perimeter lights, floodlights, windsock (D-1480)
		var pad := Node3D.new()
		pad.name = "HeliPad"
		pad.position = c + Vector3(-3, roof, -14)
		add_child(pad)
		var k := PartKit.new()
		HeliPad.build(k)
		k.commit(pad, "HeliPad", 260.0)
		for corner: Vector3 in [Vector3(-4.7, 0.5, 4.7), Vector3(4.7, 0.5, -4.7)]:   # the floodlights' light
			var flood := SpotLight3D.new()
			flood.light_color = Color(1.0, 0.95, 0.85)
			flood.light_energy = 3.0
			flood.spot_range = 13.0
			flood.spot_angle = 42.0
			flood.transform = Transform3D(Basis.looking_at((Vector3(0, -1.5, 0) - corner).normalized(), Vector3.UP), corner)
			pad.add_child(flood)
			sector_lights["rooftops"].append(flood)
	else:
		_batch.box("rooftops", c + Vector3(-3, roof + 0.03, -14), Vector3(10, 0.06, 10), "neon_cyan", Vector3.ZERO, false)
	_building("rooftops", c + Vector3(-55, 0, 40), 18, 20, 3, ["e", "s"], true)
	_building("rooftops", c + Vector3(55, 0, 45), 20, 16, 2, ["w", "n"], true)
	_building("rooftops", c + Vector3(50, 0, -55), 16, 16, 3, ["s"], false, true)
	_props("rooftops", c, 8, 80)
	_lamp(c + Vector3(-20, 0, 20), Color("9a7bff"), "rooftops")


func _apartments(c: Vector3) -> void:
	var i := 0
	for x in [-50.0, 0.0, 50.0]:
		for z in [-45.0, 40.0]:
			_building("apartments", c + Vector3(x, 0, z), 20, 18, 2 + (i % 2), ["s", "n"], i % 3 == 0, i == 1 or i == 4)
			i += 1
	for p in [Vector3(-25, 0, 0), Vector3(25, 0, -5), Vector3(-75, 0, 80)]:
		_car("apartments", c + p, _rng.randf_range(0, 180))
	_lamp(c + Vector3(0, 0, 0), Color("ffd27a"), "apartments")


func _market(c: Vector3) -> void:
	if palette.realistic:   # the fountain part by part over the box (D-1244)
		for side in 4:   # the basin wall, its floor under the water and the column: you can wade in it
			var bs := Basis(Vector3.UP, side * PI * 0.5)
			_batch.box("market", c + bs * Vector3(0, 0.6, 3.7), Vector3(8, 1.2, 0.6) if side % 2 == 0 else Vector3(0.6, 1.2, 8), GreyboxBatch.INVISIBLE)
		_batch.box("market", c + Vector3(0, 0.15, 0), Vector3(7.4, 0.3, 7.4), GreyboxBatch.INVISIBLE)
		_batch.box("market", c + Vector3(0, 1.6, 0), Vector3(0.9, 3.2, 0.9), GreyboxBatch.INVISIBLE)
		models.append({"sector": "market", "id": "fountain", "xf": Transform3D(Basis.IDENTITY, c)})
	else:
		_batch.box("market", c + Vector3(0, 0.6, 0), Vector3(8, 1.2, 8), "wall")   # fountain block in the square
		_neon_strip("market", c + Vector3(0, 1.25, 0), Vector3(8.2, 0.06, 8.2))
	market_strings.clear()
	market_top = c + Vector3(0, 3.1, 0)
	for i in 12:   # stalls in a ring: counter + roof
		var a := i * TAU / 12.0
		var p := c + Vector3(cos(a) * 32, 0, sin(a) * 32)
		market_strings.append(p + Vector3(0, 2.65, 0))
		# Realism pass: a detailed stall stands over the same counter (D-1233); the box is then collision only.
		var detailed := palette.realistic
		_batch.box("market", p + Vector3(0, 0.55, 0), Vector3(3, 1.1, 1.2), GreyboxBatch.INVISIBLE if detailed else "stall",
			Vector3(0, -rad_to_deg(a), 0))
		if detailed:
			models.append({"sector": "market", "id": "stall_fruit" if i % 2 == 0 else "stall_veg",
				"xf": Transform3D(Basis(Vector3.UP, -a), p)})
			# The bulb lights the produce and the ground in front (D-1482): a small spot, no shadow (the square's
			# ground pieces are full of omni lights; spots have their own slots), dark in a power cut.
			var bulb := SpotLight3D.new()
			bulb.light_color = Color(1.0, 0.72, 0.4)
			bulb.light_energy = 2.2
			bulb.spot_range = 4.5
			bulb.spot_angle = 70.0
			bulb.spot_attenuation = 1.4
			bulb.transform = Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), p + Basis(Vector3.UP, -a) * (MarketParts.bulb_point() + Vector3(0, -0.08, 0)))
			add_child(bulb)
			sector_lights["market"].append(bulb)
		else:
			_batch.box("market", p + Vector3(0, 2.6, 0), Vector3(3.6, 0.15, 2.6), "awning", Vector3(0, -rad_to_deg(a), 0), false)
		if i % 2 == 0:
			loot_points.append({"pos": p + Vector3(cos(a) * -1.6, 0, sin(a) * -1.6), "tier": "high", "kind": "register"})
	# An inner ring of vendors' handcarts between the stalls and the fountain (D-1304): real cover, long side along
	# the ring so the paths in from the stalls stay open (14 m between carts).
	for i in 8:
		var a := (i + 0.5) * TAU / 8.0
		var p := c + Vector3(cos(a) * 18.0, 0, sin(a) * 18.0)
		var yaw := -a - PI * 0.5
		_batch.box("market", p + Vector3(0, 0.5, 0), Vector3(1.9, 1.0, 0.95), GreyboxBatch.INVISIBLE if palette.realistic else "stall",
			Vector3(0, rad_to_deg(yaw), 0))
		if palette.realistic:
			models.append({"sector": "market", "id": "handcart", "xf": Transform3D(Basis(Vector3.UP, yaw), p)})
	_building("market", c + Vector3(-60, 0, -60), 24, 18, 3, ["s", "e"], true, true)
	_building("market", c + Vector3(62, 0, 58), 22, 18, 2, ["n", "w"])
	_props("market", c + Vector3(0, 0, 60), 6, 40)
	_lamp(c + Vector3(20, 0, -20), Color("9a7bff"), "market")
	_lamp(c + Vector3(-20, 0, 20), Color("3de0ff"), "market")


func _nightclub(c: Vector3) -> void:
	_building("nightclub", c + Vector3(0, 0, -15), 40, 30, 2, ["w", "s"], true, true, "club")
	if palette.realistic:   # a rooftop neon name sign, an entrance canopy and thin outline tubes (D-1478)
		var front := Node3D.new()
		front.name = "ClubFront"
		front.position = c
		add_child(front)
		var k := PartKit.new()
		ClubFront.build(k, sector_neon["nightclub"])
		for mi: MeshInstance3D in k.commit(front, "ClubFront", 220.0):
			if mi:
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	else:
		_neon_strip("nightclub", c + Vector3(-20.2, 4.0, -15), Vector3(0.1, 0.4, 26))
		_neon_strip("nightclub", c + Vector3(0, 6.2, 0.2), Vector3(36, 0.3, 0.1))
	_batch.box("nightclub", c + Vector3(10, 0.6, -24), Vector3(12, 1.2, 1.5), GreyboxBatch.INVISIBLE if palette.realistic else "stall")   # bar counter
	if palette.realistic:   # panels, taps, bottles and stools (D-1244); customers on the dance-floor side
		models.append({"sector": "nightclub", "id": "bar_counter", "xf": Transform3D(Basis(Vector3.UP, PI), c + Vector3(10, 0, -24))})
	loot_points.append({"pos": c + Vector3(10, 0, -22.5), "tier": "high", "kind": "register"})
	parking_cars.clear()
	for i in 8:   # parking lot
		var at := c + Vector3(-40 + (i % 4) * 7, 0, 45 + int(i / 4) * 10)
		_car("nightclub", at, 90.0)
		parking_cars.append(at)
	parking_lane = c + Vector3(-29.5, 0, 50)
	parking_entrance = c + Vector3(-46.5, 0, 50 + 4.2)
	_props("nightclub", c + Vector3(50, 0, 40), 6, 30)
	_lamp(c + Vector3(-30, 0, 10), Color("9a7bff"), "nightclub")
	_lamp(c + Vector3(30, 0, 30), Color("3de0ff"), "nightclub")


func _containers(c: Vector3) -> void:
	var colors := ["container_red", "container_blue", "container_green"]
	var k := 0
	for row in range(-70, 71, 20):
		for col in range(-75, 76, 15):
			if _rng.randf() < 0.3:
				continue
			var turned := _rng.randf() < 0.3
			var size := Vector3(2.4, 2.6, 6.0) if turned else Vector3(6.0, 2.6, 2.4)
			var p := c + Vector3(col, 1.3, row)
			_batch.box("containers", p, size, colors[k % 3])
			if palette.realistic:   # the frame, castings and doors over the box (D-1241)
				_container_frame(p, turned, colors[k % 3], k)
			if _rng.randf() < 0.25:
				_batch.box("containers", p + Vector3(0, 2.6, 0), size, colors[(k + 1) % 3])
				if palette.realistic:
					_container_frame(p + Vector3(0, 2.6, 0), turned, colors[(k + 1) % 3], k + 1)
				# A ladder up the long side of every stack (CBT-001): a 5.2 m lookout over the yard.
				var face := Vector3(1.2, 0, 0) if turned else Vector3(0, 0, 1.2)
				_ladder(p - Vector3(0, 1.3, 0) + face, 5.2, face.normalized())
			if k % 4 == 0:
				loot_points.append({"pos": p + Vector3(0, -1.3, 2.5), "tier": "low", "kind": "floor"})
			k += 1
	for leg in [Vector3(-6, 0, -4), Vector3(6, 0, -4), Vector3(-6, 0, 4), Vector3(6, 0, 4)]:   # crane
		_batch.box("containers", c + Vector3(40, 9, -80) + leg, Vector3(0.8, 18, 0.8), "crane")
	_batch.box("containers", c + Vector3(40, 18.5, -80), Vector3(30, 1.2, 10), "crane")
	_ladder(c + Vector3(52, 0, -75), 19.1, Vector3(0, 0, 1))   # up to the crane deck: the yard's sniper perch
	if palette.realistic:   # the crane's bracing, bogies, rails, cab, hoist and lamps (D-1242)
		var crane := GantryCrane.build()
		crane.position = c + Vector3(40, 0, -80)
		add_child(crane)
	_lamp(c + Vector3(0, 0, 0), Color("ffd27a"), "containers")


func _container_frame(p: Vector3, turned: bool, material: String, k: int, sector := "containers") -> void:
	var yaw := (PI * 0.5 if turned else 0.0) + (PI if k % 2 == 1 else 0.0)   # doors face either way
	models.append({"sector": sector, "id": "container_frame_" + material.trim_prefix("container_"),
		"xf": Transform3D(Basis(Vector3.UP, yaw), p)})


func _fish_market(c: Vector3) -> void:
	_building("fish_market", c + Vector3(0, 0, -10), 70, 26, 1, ["n", "s", "e", "w"], false, false, "market_hall")
	_batch.box("fish_market", c + Vector3(0, 3.1, -10), Vector3(70, 0.25, 26), GreyboxBatch.HIDDEN + "floor" if palette.realistic else "floor")   # hall roof
	if palette.realistic:   # a steel deck on I-beams under it, ribbed sheets and roof lights on top (D-1441)
		var k := PartKit.new()
		AlleyParts.hall_roof(k, 70.0, 26.0, 2.975)
		var roof := Node3D.new()
		roof.name = "FishHallRoof"
		roof.position = c + Vector3(0, 0, -10)
		add_child(roof)
		k.commit(roof, "fish_hall_roof", 260.0)
		roof.add_child(AlleyParts.hall_light_pools(70.0, 26.0))   # the battens' light on the floor (D-1512)
		# D-1491: small wet tiles over the hall's floor (looks only, 1 cm up) and drains along the counters.
		_batch.box("fish_market", c + Vector3(0, 0.006, -10), Vector3(69.4, 0.012, 25.4), "wet_tile", Vector3.ZERO, false)
		var dk := PartKit.new()
		var xs := []
		for i in 6:
			xs.append(-28.0 + i * 11.0)
		AlleyParts.fish_drains(dk, 66.0, 1.9, xs)
		var drains := Node3D.new()
		drains.name = "FishHallDrains"
		drains.position = c + Vector3(0, 0.012, -10)
		add_child(drains)
		for mi: MeshInstance3D in dk.commit(drains, "fish_hall_drains", 120.0):
			if mi:
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in 6:   # fish counters
		var p := c + Vector3(-28 + i * 11, 0, -10)
		_batch.box("fish_market", p + Vector3(0, 0.5, 0), Vector3(6, 1.0, 2), GreyboxBatch.INVISIBLE if palette.realistic else "stall")
		if palette.realistic:   # a detailed fish counter over the same box (D-1236)
			models.append({"sector": "fish_market", "id": "fish_counter", "xf": Transform3D(Basis(), p)})
		loot_points.append({"pos": p + Vector3(0, 0, 2.2), "tier": "medium", "kind": "register" if i % 2 == 0 else "floor"})
	for i in 3:
		_car("fish_market", c + Vector3(-30 + i * 25, 0, 40), 0.0)   # delivery trucks
	_props("fish_market", c + Vector3(0, 0, 45), 8, 50)
	_lamp(c + Vector3(0, 0, 25), Color("9fb4ff"), "fish_market")


func _docks(c: Vector3) -> void:
	_building("docks", c + Vector3(-45, 0, -40), 30, 16, 2, ["s", "e"], false, true, "warehouse")
	_building("docks", c + Vector3(40, 0, -50), 26, 16, 1, ["s", "w"])
	_props("docks", c + Vector3(0, 0, 30), 14, 60)
	# Pier into the water at the east end; the boat extraction waits at its tip.
	var pier := Vector3(c.x + 30, 0, WATER_Z + 15)
	_batch.box("docks", pier + Vector3(0, -0.15, 0), Vector3(8, 0.3, 30), "pier")
	var rail := GreyboxBatch.INVISIBLE if palette.realistic else "wall"
	_batch.box("docks", pier + Vector3(-4.2, 0.5, 0), Vector3(0.3, 1.0, 30), rail)
	_batch.box("docks", pier + Vector3(4.2, 0.5, 0), Vector3(0.3, 1.0, 30), rail)
	_batch.box("docks", pier + Vector3(0, 0.5, 15.2), Vector3(8, 1.0, 0.3), rail)
	if palette.realistic:   # galvanised railings on timber piles (D-1246)
		for side: float in [-1.0, 1.0]:
			for i in 15:
				models.append({"sector": "docks", "id": "pier_rail_pile" if i % 2 == 0 else "pier_rail",
					"xf": Transform3D(Basis(Vector3.UP, PI * 0.5 * side), pier + Vector3(4.2 * side, 0, -14.0 + i * 2.0))})
		for i in 4:
			models.append({"sector": "docks", "id": "pier_rail_pile" if i % 2 == 0 else "pier_rail",
				"xf": Transform3D(Basis.IDENTITY, pier + Vector3(-3.0 + i * 2.0, 0, 15.2))})
	if palette.realistic:   # the trawler that waits for the boat extraction, part by part (D-1240)
		var boat := Trawler.build()
		boat.position = Vector3(pier.x, Waves.SEA_Y, pier.z + 22.0)
		add_child(boat)
	else:
		_batch.box("docks", pier + Vector3(0, -0.3, 22), Vector3(4, 1.2, 9), "boat", Vector3.ZERO, false)
	extraction_points["boat"] = pier + Vector3(0, 0, 10)
	# The pier opening in the sea wall.
	_lamp(pier + Vector3(3, 0, -10), Color("3de0ff"), "docks")
	if palette.realistic:   # realism pass: photoscanned materials and props, screens on Medium/High only
		DocksDressing.materials(_batch)
		DocksDressing.dress(self, c, pier, WATER_Z)


# ---------------------------------------------------------------- vaults & payphones (LC-005, LC-009)

## A Two-Key Vault: a steel door with two terminals 15 m apart (both partners must hold them).
func _vault(sector: String, door_pos: Vector3, title: String) -> void:
	var door := StaticBody3D.new()
	door.collision_layer = 1
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(4, 3, 1)
	cs.shape = shape
	door.add_child(cs)
	var mesh := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = shape.size
	mesh.mesh = bm
	mesh.material_override = palette.material_for("safe")
	door.add_child(mesh)
	if palette.realistic:   # the round vault door part by part; it goes with the body when the vault opens (D-1243)
		mesh.visible = false
		var look := MeshInstance3D.new()
		look.name = "Look"
		look.mesh = BuildingParts.unit_mesh("vault_door")
		look.position = Vector3(0, -1.5, 0)
		look.visibility_range_end = BuildingParts.FAR_M
		door.add_child(look)
		var wash := SpotLight3D.new()   # the hood's LEDs light the door below them (D-1479); off in a power cut
		wash.light_color = Color(0.55, 0.9, 1.0)
		wash.light_energy = 4.0
		wash.spot_range = 5.0
		wash.spot_angle = 55.0
		wash.position = door_pos + Vector3(0, 3.0, -0.9)
		wash.rotation = Vector3(deg_to_rad(-70.0), PI, 0)
		add_child(wash)
		sector_lights[sector].append(wash)
	door.position = door_pos + Vector3(0, 1.5, 0)
	add_child(door)
	if not palette.realistic:   # the hood and its LED strips are part of the door when realistic (D-1479)
		_batch.box(sector, door_pos + Vector3(0, 3.2, 0), Vector3(4.4, 0.2, 1.2), "neon_cyan", Vector3.ZERO, false)
	var t1 := door_pos + Vector3(-7.5, 0, -6)
	var t2 := door_pos + Vector3(7.5, 0, -6)
	for t in [t1, t2]:
		_batch.box(sector, t + Vector3(0, 0.6, 0), Vector3(0.6, 1.2, 0.4), GreyboxBatch.INVISIBLE if palette.realistic else "safe")
		if palette.realistic:
			models.append({"sector": sector, "id": "vault_terminal", "xf": Transform3D(Basis(), t)})
		if not palette.realistic:
			_batch.box(sector, t + Vector3(0, 1.25, 0), Vector3(0.6, 0.1, 0.4), "neon_cyan", Vector3.ZERO, false)
	vaults.append({"id": sector, "sector": sector, "name": title, "door": door,
		"front": door_pos + Vector3(0, 0, -2.0), "terminals": [t1, t2]})


func _payphone(pos: Vector3) -> void:
	var sector := sector_at(pos)
	_batch.box(sector, pos + Vector3(0, 1.0, 0), Vector3(0.8, 2.0, 0.6), GreyboxBatch.INVISIBLE if palette.realistic else "station")
	if palette.realistic:   # a street phone booth part by part (D-1243)
		models.append({"sector": sector, "id": "payphone", "xf": Transform3D(Basis(), pos)})
	if not palette.realistic:   # the booth's lit sign strip does this when realistic (D-1479)
		_batch.box(sector, pos + Vector3(0, 2.05, 0), Vector3(0.9, 0.1, 0.7), "neon_cyan", Vector3.ZERO, false)
	payphones.append(pos + Vector3(0, 0, -1.0))
