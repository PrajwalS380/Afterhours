class_name ShopRows
extends RefCounted
## Rows of shop-houses along the Harbour's roads (D-1196 confirmed by the owner, D-1280). Each row is 3–5 narrow
## houses sharing their side walls: a shop on the ground floor you can walk into through its rolled-up shutter (and
## sometimes out of the back), and one or two floors of home above it that are closed (solid, with windows, AC
## units and washing drawn on). Rows leave alleys between them so the sectors can still be reached from the road,
## and keep clear of everything already built (buildings, props, ladders, loot, vaults, phones, parked vehicles).
##
## Gameplay: the rows are real walls on the server too (cover, shorter sightlines along the roads) and the shops
## hold a little loot. Same seed → same rows on the server and every phone.

const FRONT := 11.0            ## front wall's centre line, metres from the road's centre (7 m of road + 4 m of pavement)
const DEPTH := 9.0             ## front wall to back wall
const CROSS_CLEAR := 24.0      ## no row this close (along the road) to a crossing: a small open corner plaza
const KEEP := 1.5              ## clearance from anything already built
const OPEN_SHARE := 0.35      ## houses whose shop is open (you can walk in); the rest are shuttered for the night
const LOOT_SHARE := 0.5       ## open shops with something worth taking
const MATS := ["shop_a", "shop_b", "wall", "shop_a", "shop_b"]   ## no new facade kinds: each is a draw (and shadow draws) per 100 m chunk

## The road runs: [orientation, road coordinate, along start, along end]. "ns" = road along z at x; "ew" along x at z.
const RUNS := [["ns", -100.0, -297.0, 256.0], ["ns", 100.0, -297.0, 256.0],
	["ew", -100.0, -297.0, 297.0], ["ew", 100.0, -297.0, 297.0]]

var map: HarbourMap
var batch: GreyboxBatch
var rng: RandomNumberGenerator
var _blocked: Array[Rect2] = []
var _bike_rng := RandomNumberGenerator.new()   ## its own seed: the rows come out the same with or without bikes
var _lamps: Array[Vector3] = []
var bikes := 0
var bike_spots: Array = []                     ## {pos, along: unit vector along the road} for tests
## Parked motorbikes: one paint per 100 m group (each paint is its own instanced draw), on the side stand.
const BIKE_PAINTS := ["car_tez_red", "car_tez_blue", "car_tez_grey", "car_tez_white"]
const BIKE_LEAN := 0.12                        ## radians onto the side stand (to the bike's left)
var rows: Array = []           ## {run, side, a0, a1, units} for tests and tools
var units := 0
var open_units := 0


## Adds every row to `map` (its batch and rng) and returns the builder (rows, units) for checks.
static func add(m: HarbourMap, b: GreyboxBatch, r: RandomNumberGenerator, avoid_points: Array) -> ShopRows:
	var s := ShopRows.new()
	s.map = m
	s.batch = b
	s.rng = r
	s._bike_rng.seed = 4242
	for spot: Array in HarbourMap.street_lamp_spots():
		s._lamps.append(spot[0])
	for f: Dictionary in b.footprints:
		if f.chunk != "ground":
			s._blocked.append(f.rect)
	for p: Vector3 in avoid_points:
		s._blocked.append(Rect2(p.x - 1.0, p.z - 1.0, 2.0, 2.0))
	for run: Array in RUNS:
		for side: float in [-1.0, 1.0]:
			s._run(run, side)
	return s


func _run(run: Array, side: float) -> void:
	var a := float(run[2])
	var end := float(run[3])
	while a < end:
		# Skip the crossings (roads at ±100 the other way).
		var cross := _near_crossing(a, a + 0.01)
		if cross > a:
			a = cross
			continue
		var n := rng.randi_range(3, 5)
		var widths: Array[float] = []
		for i in n:
			widths.append(snappedf(rng.randf_range(6.0, 8.5), 0.5))
		var placed := false
		while widths.size() >= 2:
			var length := 0.0
			for w in widths:
				length += w
			if a + length <= end and _near_crossing(a, a + length) <= a and _free(run, side, a, a + length):
				_row(run, side, a, widths)
				a += length + snappedf(rng.randf_range(6.0, 12.0), 0.5)   # an alley to the next row
				placed = true
				break
			widths.pop_back()
		if not placed:
			a += 4.0


## The first along-coordinate past a crossing's clear zone if [a0, a1] touches one, else a0 - 1.
func _near_crossing(a0: float, a1: float) -> float:
	for cross: float in [-100.0, 100.0]:
		if a1 > cross - CROSS_CLEAR and a0 < cross + CROSS_CLEAR:
			return cross + CROSS_CLEAR
	return a0 - 1.0


func _free(run: Array, side: float, a0: float, a1: float) -> bool:
	var r := _rect(run, side, a0 - KEEP, a1 + KEEP, FRONT - 2.5, FRONT + DEPTH + KEEP)
	for b in _blocked:
		if r.intersects(b):
			return false
	return true


## World rectangle (x, z) for along [a0, a1] and distance from the road [e0, e1] on `side`.
## D-1324: every row's ground footprint (x, z) for the minimap.
func footprints() -> Array[Rect2]:
	var out: Array[Rect2] = []
	for r: Dictionary in rows:
		for run: Array in RUNS:
			if str(run[0]) + str(int(run[1])) == str(r.run):
				out.append(_rect(run, float(r.side), float(r.a0), float(r.a1), FRONT, FRONT + DEPTH))
	return out


func _rect(run: Array, side: float, a0: float, a1: float, e0: float, e1: float) -> Rect2:
	var p := _at(run, side, a0, e0, 0.0)
	var q := _at(run, side, a1, e1, 0.0)
	return Rect2(minf(p.x, q.x), minf(p.z, q.z), absf(q.x - p.x), absf(q.z - p.z))


static func _at(run: Array, side: float, along: float, e: float, y: float) -> Vector3:
	var road: float = run[1]
	if run[0] == "ns":
		return Vector3(road + side * e, y, along)
	return Vector3(along, y, road + side * e)


## Box size in world axes from (along, height, across).
static func _size(run: Array, along: float, h: float, across: float) -> Vector3:
	return Vector3(across, h, along) if run[0] == "ns" else Vector3(along, h, across)


## Yaw of a face whose outward normal points at the road (front) or away from it (back).
static func _yaw(run: Array, side: float, toward_road: bool) -> float:
	var s := -side if toward_road else side
	var n := Vector3(s, 0, 0) if run[0] == "ns" else Vector3(0, 0, s)
	return atan2(n.x, n.z)


func _row(run: Array, side: float, a0: float, widths: Array[float]) -> void:
	var a := a0
	var mat: String = MATS[rng.randi_range(0, MATS.size() - 1)]
	var end_floors: Array[int] = []
	for i in widths.size():
		var w: float = widths[i]
		if i > 0 and rng.randf() < 0.45:   # neighbours repaint: not every house in a row shares a colour
			mat = MATS[rng.randi_range(0, MATS.size() - 1)]
		var floors := _house(run, side, a, w, i, mat, i == 0)
		if i == 0:
			end_floors.append(floors)
		if i == widths.size() - 1:
			end_floors.append(floors)
		a += w
	_end_windows(run, side, a0, -1.0, end_floors[0], a0 + widths[0] * 0.5)
	_end_windows(run, side, a, 1.0, end_floors[end_floors.size() - 1], a - widths[widths.size() - 1] * 0.5)
	_blocked.append(_rect(run, side, a0, a, FRONT, FRONT + DEPTH))
	rows.append({"run": run[0] + str(int(run[1])), "side": side, "a0": a0, "a1": a, "units": widths.size()})


## The two outer side walls of a row (D-1311): upstairs, two windows across the depth on each floor, so the end of a
## row facing an alley or a crossing isn't a blank slab (the windows bring their AC units and grilles with them).
## `out` is −1 at the row's start and +1 at its end. Looks only; draws no rng, so the rows are unchanged.
func _end_windows(run: Array, side: float, edge: float, out: float, floors: int, house_mid: float) -> void:
	var fh := HarbourMap.FLOOR_H
	var n := Vector3(0, 0, out) if run[0] == "ns" else Vector3(out, 0, 0)
	var yaw := atan2(n.x, n.z)
	var along := edge - out * HarbourMap.WALL * 0.5
	var centre := _at(run, side, house_mid, FRONT + DEPTH * 0.5, 0.0)   # the house's own sector and draw group
	var sector := HarbourMap.sector_at(centre)
	var group := "shops_%s_%d_%d" % [sector, floori(centre.x / 100.0), floori(centre.z / 100.0)]
	for f in range(1, floors):
		for e: float in [FRONT + DEPTH * 0.28, FRONT + DEPTH * 0.72]:
			map.blinds.append({"sector": sector, "group": group, "floor": f, "yaw": yaw, "pos": _at(run, side, along, e, f * fh + 1.0)})


func _house(run: Array, side: float, a0: float, u: float, index: int, mat: String, first: bool) -> int:
	var wall := HarbourMap.WALL
	var fh := HarbourMap.FLOOR_H
	var ac := a0 + u * 0.5
	var mid_e := FRONT + DEPTH * 0.5
	var centre := _at(run, side, ac, mid_e, 0.0)
	var sector := HarbourMap.sector_at(centre)
	var floors := 2 if rng.randf() < 0.55 else 3
	if rng.randf() < 0.12:
		floors = 1
	var height := floors * fh
	# The parts drawn on it (shutters, windows, bands) go in 100 m groups: a whole sector's batch is hidden by the
	# distance to its middle, and these rows are on the sector's edge.
	var group := "shops_%s_%d_%d" % [sector, floori(centre.x / 100.0), floori(centre.z / 100.0)]
	units += 1
	var open := rng.randf() < OPEN_SHARE
	var spots: Array = [ac] if u < 7.0 else [ac - u * 0.24, ac + u * 0.24]
	if open:
		open_units += 1
		_open_house(run, side, sector, a0, u, index, mat, first, floors, group)
	else:
		# Shut for the night: one solid block, the shutters pulled down over the shop front (looks only).
		batch.box(sector, _at(run, side, ac, mid_e, height * 0.5), _size(run, u, height, DEPTH + wall), mat)
		var fronts: Array = [ac] if u < 7.5 else [ac - u * 0.2, ac + u * 0.24]
		for along: float in fronts:
			map.openings.append({"sector": sector, "pos": _at(run, side, along, FRONT, 0.0), "yaw": _yaw(run, side, true),
				"door": true, "floor": 0, "style": "shop_shut", "group": group})
	# Windows drawn on the closed floors upstairs, front and back (looks only).
	var balcony := ShopFace.balcony_floor(centre, floors)
	for f in range(1, floors):
		for along: float in spots:
			map.blinds.append({"sector": sector, "group": group, "floor": f, "yaw": _yaw(run, side, true), "balcony": f == balcony,
				"pos": _at(run, side, along, FRONT, f * fh + 1.0)})
			map.blinds.append({"sector": sector, "group": group, "floor": f, "yaw": _yaw(run, side, false),
				"pos": _at(run, side, along, FRONT + DEPTH, f * fh + 1.0)})
	var size := _size(run, u, height, DEPTH)
	map.buildings.append({"sector": sector, "c": centre, "w": size.x, "d": size.z, "height": height,
		"roof_access": false, "rooms": 1 if open else 0, "shop": true, "group": group, "mat": mat,
		"along": Vector3(0, 0, 1) if run[0] == "ns" else Vector3(1, 0, 0),
		"front": Vector3(-side, 0, 0) if run[0] == "ns" else Vector3(0, 0, -side)})
	_bikes(run, side, sector, group, a0, u)
	# A little loot in some of the open shops; the till in some of those.
	if open and rng.randf() < LOOT_SHARE:
		var spot := _at(run, side, ac + rng.randf_range(-u * 0.2, u * 0.2), FRONT + DEPTH * 0.62, 0.0)
		map.loot_points.append({"pos": spot, "tier": HarbourMap.RISK[sector], "kind": "register" if index % 2 == 0 else "floor"})
	return floors


## A shop you can walk into: walls with a shutter door (and a window on wider houses), the closed floors above.
func _open_house(run: Array, side: float, sector: String, a0: float, u: float, index: int, mat: String, _first: bool,
		floors: int, group: String) -> void:
	var wall := HarbourMap.WALL
	var fh := HarbourMap.FLOOR_H
	var ac := a0 + u * 0.5
	var mid_e := FRONT + DEPTH * 0.5
	var height := floors * fh
	# Side walls, ground floor only (above it the block is solid). A neighbour that is shut is solid already, but
	# the wall is kept so the rows look the same from inside either way.
	for pa: float in [a0, a0 + u]:
		batch.box(sector, _at(run, side, pa, mid_e, fh * 0.5), _size(run, wall, fh, DEPTH), mat)
	var gaps := []   # [along centre, width, bottom, top, door]
	if u >= 7.5:
		gaps = [[ac - u * 0.2, 2.2, 0.0, 2.4, true], [ac + u * 0.24, 1.6, 1.0, 2.2, false]]
	else:
		gaps = [[ac, 2.2, 0.0, 2.4, true]]
	_wall_with_gaps(run, side, sector, a0, u, FRONT, gaps, mat, _yaw(run, side, true), "shop", group)
	# Back: a plain door out to the alley behind on about one open shop in two.
	var back := [] if index % 2 == 1 else [[ac, 2.2, 0.0, 2.4, true]]
	_wall_with_gaps(run, side, sector, a0, u, FRONT + DEPTH, back, mat, _yaw(run, side, false), "shop_back", group)
	_fittings(run, side, sector, a0, u, mid_e)
	if floors == 1:
		batch.box(sector, _at(run, side, ac, mid_e, fh - 0.125), _size(run, u, 0.25, DEPTH + wall), mat)
	else:
		var y0 := fh - 0.25
		batch.box(sector, _at(run, side, ac, mid_e, (y0 + height) * 0.5), _size(run, u, height - y0, DEPTH + wall), mat)


## The shop's racks down both side walls and its counter by the door (D-1285): invisible boxes here (on the server
## too) so nobody walks through them; RoomParts draws them at the same places.
func _fittings(run: Array, side: float, sector: String, a0: float, u: float, mid_e: float) -> void:
	var in_wall := HarbourMap.WALL * 0.5
	var bays: Array = RoomParts.RACK_BAYS
	var rack_mid := (float(bays[0]) + float(bays[-1])) * 0.5          # toward the road from the room's middle
	var rack_long := absf(float(bays[0]) - float(bays[-1])) + RoomParts.RACK_BAY
	for along: float in [a0 + in_wall + RoomParts.RACK_DEEP * 0.5, a0 + u - in_wall - RoomParts.RACK_DEEP * 0.5]:
		batch.box(sector, _at(run, side, along, mid_e - rack_mid, RoomParts.RACK_H * 0.5),
			_size(run, RoomParts.RACK_DEEP, RoomParts.RACK_H, rack_long), GreyboxBatch.INVISIBLE)
	batch.box(sector, _at(run, side, a0 + u - in_wall - RoomParts.COUNTER_DEEP * 0.5, mid_e - RoomParts.COUNTER_AT,
		RoomParts.COUNTER_H * 0.5), _size(run, RoomParts.COUNTER_DEEP, RoomParts.COUNTER_H, RoomParts.COUNTER_LONG),
		GreyboxBatch.INVISIBLE)


## Motorbikes parked nose to the road at the house's right-hand end, clear of its door (D-1282): a thin box each so
## nobody walks through them (on the server too), and the Tez look on screens.
func _bikes(run: Array, side: float, sector: String, group: String, a0: float, u: float) -> void:
	var roll := _bike_rng.randf()
	var n := 0 if roll < 0.62 else (1 if roll < 0.9 or u < 7.0 else 2)
	var paint: String = BIKE_PAINTS[absi(hash(group)) % BIKE_PAINTS.size()]
	var e := FRONT - HarbourMap.WALL * 0.5 - 0.35 - 0.99          # its back wheel a little off the wall
	var nose := _yaw(run, side, true) + PI                         # the bike's front (−z) toward the road
	for k in n:
		var along := a0 + u - 0.9 - k * 1.0 + _bike_rng.randf_range(-0.1, 0.1)
		var at := _at(run, side, along, e, 0.0)
		var near_lamp := false
		for lamp in _lamps:
			if Vector2(lamp.x - at.x, lamp.z - at.z).length() < 1.6:
				near_lamp = true
		if near_lamp:
			continue
		bikes += 1
		bike_spots.append({"pos": at, "along": Vector3(0, 0, 1) if run[0] == "ns" else Vector3(1, 0, 0)})
		var turn := nose + _bike_rng.randf_range(-0.12, 0.12)
		batch.box(sector, at + Vector3(0, 0.55, 0), Vector3(0.8, 1.1, 2.0), GreyboxBatch.INVISIBLE, Vector3(0, rad_to_deg(turn), 0))
		if map.palette.realistic:
			var basis := Basis(Vector3.UP, turn) * Basis(Vector3.BACK, BIKE_LEAN)
			map.models.append({"sector": sector, "group": group, "id": paint, "xf": Transform3D(basis, at)})


## One wall along the row at distance `e`, with openings. Records the openings for BuildingParts.
func _wall_with_gaps(run: Array, side: float, sector: String, a0: float, u: float, e: float, gaps: Array,
		mat: String, yaw: float, style: String, group: String) -> void:
	var wall := HarbourMap.WALL
	var fh := HarbourMap.FLOOR_H
	var cursor := a0
	for g: Array in gaps:
		var g0: float = g[0] - g[1] * 0.5
		var g1: float = g[0] + g[1] * 0.5
		if g0 > cursor:
			batch.box(sector, _at(run, side, (cursor + g0) * 0.5, e, fh * 0.5), _size(run, g0 - cursor, fh, wall), mat)
		if g[2] > 0.0:
			batch.box(sector, _at(run, side, g[0], e, g[2] * 0.5), _size(run, g[1], g[2], wall), mat)
		var lintel: float = fh - g[3]
		batch.box(sector, _at(run, side, g[0], e, g[3] + lintel * 0.5), _size(run, g[1], lintel, wall), mat)
		map.openings.append({"sector": sector, "pos": _at(run, side, g[0], e, g[2]), "yaw": yaw, "door": g[4],
			"floor": 0, "style": style, "group": group})
		cursor = g1
	if a0 + u > cursor:
		batch.box(sector, _at(run, side, (cursor + a0 + u) * 0.5, e, fh * 0.5), _size(run, a0 + u - cursor, fh, wall), mat)
