class_name KvLanePlan
extends RefCounted
## The first lane (chapter 47) as grey blocks and marks, worked out from first_lane.json. No nodes here: KvLane shows the
## blocks, KvLaneWalk proves that bodies of 1.45 to 1.95 m can use them.
## x runs uphill from the harbour, y is metres above low tide, north is −z. "deep" is the way into a house from the lane.

const FILE := "res://game/kv/world/lane/first_lane.json"
const HOUSES := "res://game/kv/world/lane/houses/"       ## what tools/kv/house/lane.py built and kv_house_pack.tscn packed
const HALF := 1.6                      ## half of the lane's width
const WALL := 0.23
const SLAB := 0.2
const COURT := 3.0                     ## the back court's floor
const NORTH_END := -17.6
const SOUTH_END := 17.6
const RISERS := 17                     ## for each floor
const GOING := 0.25
const FLIGHT := 0.95                   ## width of a stair
const BURNT := 0.46
const HALL_HIGH := 8.0                 ## m, the boat hall in the godown (K-30)
const HALL_DOOR := [4.4, 6.8, 2.6]      ## its two side doors: from, to (metres behind the front), high

## One block. The top may lean: `dx` and `dz` are metres of height for each metre along x and z, measured from `lo`.
## `flat`: the bottom stays level, otherwise it leans with the top.
class Block:
	var name := ""
	var group := ""
	var lo := Vector3.ZERO
	var hi := Vector3.ZERO
	var dx := 0.0
	var dz := 0.0
	var flat := true

	func top(x: float, z: float) -> float:
		return hi.y + dx * (clampf(x, lo.x, hi.x) - lo.x) + dz * (clampf(z, lo.z, hi.z) - lo.z)

	func bottom(x: float, z: float) -> float:
		return lo.y if flat else lo.y + dx * (clampf(x, lo.x, hi.x) - lo.x) + dz * (clampf(z, lo.z, hi.z) - lo.z)

	func leans() -> bool:
		return dx != 0.0 or dz != 0.0

	func corners() -> PackedVector3Array:
		var out := PackedVector3Array()
		for p: Vector2 in [Vector2(lo.x, lo.z), Vector2(hi.x, lo.z), Vector2(hi.x, hi.z), Vector2(lo.x, hi.z)]:
			out.append(Vector3(p.x, bottom(p.x, p.y), p.y))
			out.append(Vector3(p.x, top(p.x, p.y), p.y))
		return out


## Openings of the 14 fronts: [floor, from the house's left (small x) side, width, sill, height]. A sill of 0 is a door.
const FRONTS := {
	"N1": [[0, 0.6, 3.0, 0.0, 2.3], [0, 4.4, 1.6, 0.9, 1.2], [1, 1.0, 1.0, 0.9, 1.2], [1, 4.6, 1.0, 0.9, 1.2]],
	"N2": [[0, 0.6, 1.0, 0.0, 2.1], [0, 2.4, 2.6, 0.9, 1.2], [1, 2.2, 1.6, 0.4, 1.8]],
	"N3": [[0, 2.3, 1.0, 0.0, 2.1], [0, 4.1, 3.2, 0.0, 2.3], [0, 9.2, 1.0, 0.9, 1.2],
		[1, 2.3, 0.9, 0.9, 1.2], [1, 5.2, 1.0, 0.9, 1.2], [1, 9.2, 1.0, 0.9, 1.2],
		[2, 2.3, 0.9, 0.9, 1.2], [2, 5.2, 1.0, 0.9, 1.2], [2, 9.2, 1.0, 0.9, 1.2],
		[3, 2.3, 0.8, 0.9, 0.9], [3, 5.2, 1.0, 0.9, 0.95], [3, 9.2, 1.0, 0.9, 0.95]],
	"N4": [[0, 0.3, 3.1, 0.0, 2.2], [0, 4.0, 1.2, 0.9, 1.2], [1, 0.8, 2.6, 0.0, 2.1], [1, 4.2, 0.9, 0.9, 1.2]],
	"N5": [[0, 0.7, 1.0, 0.0, 2.1], [0, 2.6, 3.2, 0.9, 1.2], [1, 1.0, 1.1, 0.9, 1.2], [1, 4.4, 1.1, 0.9, 1.2], [2, 1.0, 1.1, 0.9, 1.2], [2, 4.4, 1.1, 0.9, 1.2]],
	"N6": [[0, 0.5, 4.0, 0.9, 1.3], [0, 5.6, 0.95, 0.0, 2.1], [1, 1.6, 1.0, 0.9, 1.2], [1, 5.0, 1.0, 0.9, 1.2]],
	"N7": [[0, 0.8, 2.4, 0.0, 2.4], [0, 5.0, 1.4, 0.9, 1.2], [1, 1.2, 1.2, 0.9, 1.2], [1, 5.6, 1.2, 0.9, 1.2], [2, 1.2, 1.2, 0.9, 1.2], [2, 5.6, 1.2, 0.9, 1.2]],
	"N8": [[0, 5.2, 2.2, 0.0, 2.6], [0, 1.4, 1.0, 0.9, 1.2], [0, 9.6, 1.0, 0.9, 1.2], [1, 1.0, 4.6, 0.95, 1.6], [1, 7.2, 4.6, 0.95, 1.6],
		[2, 1.0, 4.6, 0.95, 1.6], [2, 7.2, 4.6, 0.95, 1.6], [3, 1.0, 4.6, 0.95, 1.6], [3, 7.2, 4.6, 0.95, 1.6]],
	"S2": [[0, 1.0, 1.6, 0.0, 2.2], [0, 4.0, 1.4, 0.9, 1.2], [1, 1.4, 1.0, 0.9, 1.2], [1, 6.0, 1.0, 0.9, 1.2], [2, 1.4, 1.0, 0.9, 1.2], [2, 6.0, 1.0, 0.9, 1.2]],
	"S3": [[0, 3.0, 2.4, 0.0, 2.3], [0, 6.3, 1.2, 0.9, 1.2], [1, 1.2, 1.0, 0.9, 1.2], [1, 5.4, 1.0, 0.9, 1.2], [2, 1.2, 1.0, 0.9, 1.2], [2, 5.4, 1.0, 0.9, 1.2]],
	"S4": [[0, 4.0, 1.0, 0.0, 2.1], [0, 6.2, 1.4, 1.2, 0.9], [1, 1.8, 1.0, 0.9, 1.2], [1, 6.2, 1.0, 0.9, 1.2], [2, 1.8, 1.0, 0.9, 1.2], [2, 6.2, 1.0, 0.9, 1.2]],
	"S5": [[0, 1.0, 3.2, 0.0, 2.4], [0, 6.0, 2.0, 0.9, 1.2], [1, 1.6, 1.1, 0.9, 1.2], [1, 6.4, 1.1, 0.9, 1.2], [2, 1.6, 1.1, 0.9, 1.2], [2, 6.4, 1.1, 0.9, 1.2],
		[3, 1.6, 3.4, 0.9, 1.3], [3, 6.4, 1.1, 0.9, 1.2]],
	"S6": [[0, 4.2, 1.0, 0.0, 2.1], [0, 6.2, 2.8, 0.9, 1.3], [1, 1.6, 1.0, 0.9, 1.2], [1, 6.8, 1.0, 0.9, 1.2], [2, 1.6, 1.0, 0.9, 1.2], [2, 6.8, 1.0, 0.9, 1.2]],
}
## Houses you enter have their stair in the back corner on this side: 0 = small x, 1 = large x.
const STAIR_SIDE := {"N4": 1, "N6": 1, "S3": 0, "S4": 0, "S6": 0}

var quarter := false                   ## with the port quarter south of it (KvQuarterPlan)
var last := "boat"                      ## tonight's last shelter, shut until the storm
var ship := "lies"                       ## the stranded ship (K-39): "none", "comes" in this night, or "lies"
var wide: KvGroundPlan                 ## the ground of the big island round them (chapter 70), or none
var rock := -INF                         ## m: how far the rock of level 25 is up now (KvRock sets it)
var data: Dictionary = {}
var told := {}                         ## house → what the house maker says of it: blocks, marks, rooms. Empty blocks: this plan's own
var blocks: Array[Block] = []
var holds: Array[Dictionary] = []      ## things to climb that aren't blocks: {name, a, b, wide}: pipe or ladder from a up to b
var climbs: Array = []                 ## ladders of the port quarter (K-38): [bottom, top where feet stand, out, "ladder"]
var marks: Array[Dictionary] = []      ## {at, out, mark}, as KvMarks.from_json reads them
var route: Array[Dictionary] = []      ## the way over the roofs: {name, how, from, to, a, b}: standing places and the hold between
var rooms: Array[Dictionary] = []      ## places that must be reachable on foot: {name, at}
var _group := ""
var _count := {}


static func make(quarter_ := false, last_ := "boat", ship_ := "lies") -> KvLanePlan:
	var p := KvLanePlan.new()
	p.quarter = quarter_
	p.last = last_
	p.ship = ship_
	if quarter_ and KvGroundPlan.wanted:
		p.wide = KvGroundPlan.the()
	p.data = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	p._ground()
	for h: Dictionary in p.data.plots:
		var file: String = HOUSES + h.id + "/house.json"
		if FileAccess.file_exists(file):
			p.told[h.id] = JSON.parse_string(FileAccess.get_file_as_string(file))
		p._house(h)
	p._souza()
	p._burnt_house()
	p._godown()
	p._rest()
	p._roof_way()
	p._cover()
	KvLaneMarks.add_all(p)
	if quarter_:
		KvQuarterPlan.add(p)
	KvShorePlan.add(p)
	KvCoverPlan.add(p)
	if p.wide:
		KvTowns.add(p)
	return p


## The street's height. In the steps: the tread you stand on.
func street(x: float) -> float:
	var s0: float = data.step0
	if x <= s0:
		return data.foot + data.slope * x
	var y: float = data.foot + data.slope * s0
	for f in 3:                                       # three flights of 8, two landings of 4.3 m
		var from := s0 + f * 7.1
		y += clampi(floori((x - from) / 0.35 + 1e-4) + 1, 0, 8) * float(data.rise) if x >= from else 0.0
	return y


## About how high the floor is: ground floors, alley, back court, street.
func level(x: float, z: float) -> float:
	if wide and KvGroundPlan.beyond(x, z) and not KvQuarterPlan.off_the_quay(self, x, z):
		var town := KvTowns.of(x, z)
		return wide.level(x, z) if town.is_empty() else town.at.origin.y      # its street and floors are level
	if quarter and z > SOUTH_END:
		return KvQuarterPlan.level(self, x, z)
	var side := "N" if z < 0.0 else "S"
	var deep := absf(z) - HALF
	if deep > 0.0:
		if side == "S" and x > 78.0 and x < 96.0 and deep < 13.6:
			return street(87)
		for h: Dictionary in data.plots:
			if h.side == side and x >= h.x0 and x <= h.x1 and deep <= float(h.depth):
				return h.floor
		if side == "N" and x > 13.0 and x < 14.2:
			return lerpf(street(13.6), COURT, clampf(deep / 9.0, 0.0, 1.0))
		if side == "N" and deep > 9.0 and x > 13.0 and x < 42.3:
			return COURT
	return street(x)


func plot(id: String) -> Dictionary:
	for h: Dictionary in data.plots:
		if h.id == id:
			return h
	return {}


## The z of a point `deep` metres into a house.
static func z_of(side: String, deep: float) -> float:
	return -(HALF + deep) if side == "N" else HALF + deep


func block(name_: String, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, dx := 0.0, dz := 0.0, flat := true) -> Block:
	var b := Block.new()
	b.name = name_
	b.group = _group
	b.lo = Vector3(minf(x0, x1), y0, minf(z0, z1))
	b.hi = Vector3(maxf(x0, x1), y1, maxf(z0, z1))
	b.dx = dx
	b.dz = dz
	b.flat = flat
	if b.hi.x - b.lo.x > 0.001 and b.hi.z - b.lo.z > 0.001 and y1 - y0 > 0.001:
		blocks.append(b)
	return b


## The same inside a house: `d0`, `d1` are metres from the front into the depth.
func _in(h: Dictionary, name_: String, x0: float, x1: float, y0: float, y1: float, d0: float, d1: float) -> Block:
	return block(name_, x0, x1, y0, y1, z_of(h.side, d0), z_of(h.side, d1))


## A wall along x with holes [from x, to x, bottom y, top y].
func _wall_x(h: Dictionary, name_: String, x0: float, x1: float, y0: float, y1: float, d0: float, d1: float, holes: Array) -> void:
	var x := x0
	holes.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for o: Array in holes:
		_in(h, name_, x, o[0], y0, y1, d0, d1)
		_in(h, name_, o[0], o[1], y0, o[2], d0, d1)
		_in(h, name_, o[0], o[1], o[3], y1, d0, d1)
		x = o[1]
	_in(h, name_, x, x1, y0, y1, d0, d1)


## A wall into the depth with holes [from d, to d, bottom y, top y].
func _wall_d(h: Dictionary, name_: String, x0: float, x1: float, y0: float, y1: float, d0: float, d1: float, holes: Array) -> void:
	var d := d0
	for o: Array in holes:
		_in(h, name_, x0, x1, y0, y1, d, o[0])
		_in(h, name_, x0, x1, y0, o[2], o[0], o[1])
		_in(h, name_, x0, x1, o[3], y1, o[0], o[1])
		d = o[1]
	_in(h, name_, x0, x1, y0, y1, d, d1)


# --- ground -------------------------------------------------------------------------------------------------------------

func _ground() -> void:
	_group = "ground"
	var s: float = data.slope
	var top: float = data.step0
	block("street", 0, top, 0, data.foot, -HALF, HALF - 0.35, s)
	block("drain", 0, top, 0, data.foot - 0.3, HALF - 0.35, HALF, s)
	for i in 14:                                      # the water steps, down to low tide
		block("water step", -0.3 * (i + 1), -0.3 * i, -1, data.foot * (1.0 - (i + 1) / 14.0) + 0.001, -HALF, HALF)
	block("mud", -20, -4.2, -1, 0, NORTH_END, SOUTH_END)
	block("quay north", -4.2, 0, -1, data.foot, NORTH_END, -HALF)
	block("quay south", -4.2, 0, -1, 0.6, HALF, SOUTH_END)
	# north side
	block("behind N1 and N2", 0, 13, 0, data.foot, NORTH_END, -HALF, s)
	block("Crab Alley", 13, 14.2, 0, COURT, -10.6, -HALF, 0.0, (street(13.6) - COURT) / 9.0)
	block("back court", 13, 42.3, 0, COURT, NORTH_END, -10.6)
	block("below the houses", 14.2, 40, 0, COURT, -10.6, -HALF)
	block("pump court", 40, 52, 0, street(40), -10.6, -HALF, s)
	block("court step", 40, 42.3, COURT, COURT + 0.28, -10.9, -10.6)
	block("court step", 40, 42.3, COURT, COURT + 0.14, -11.2, -10.9)
	block("behind the court", 42.3, 52, 0, street(42.3), NORTH_END, -10.6, s)
	block("behind N6 to N8", 52, top, 0, street(52), NORTH_END, -HALF, s)
	# south side
	block("slipway", 0, 9, 0, 1.75, HALF, 9.6, 0.107)
	block("behind S1", 0, 9, 0, data.foot, 9.6, SOUTH_END, s)
	block("behind the south side", 9, 78, 0, street(9), HALF, SOUTH_END, s)
	block("behind the south side", 78, 96, 0, street(78), HALF + 14, SOUTH_END, s)      # the boat hall has a level floor of its own
	block("behind the south side", 96, top, 0, street(96), HALF, SOUTH_END, s)
	# the hill and the tram street
	var high: float = data.foot + s * top + data.steps * data.rise
	block("hill north", top, 120, 0, high, NORTH_END, -HALF)
	block("hill south", top, 120, 0, high, HALF, SOUTH_END)
	block("tram street", 120, 130, 0, high, NORTH_END, SOUTH_END)
	for f in 3:
		var from := top + f * 7.1
		for i in 8:
			var y := street(from + i * 0.35 + 0.1)
			block("tram step", from + i * 0.35, from + (i + 1) * 0.35 + (4.3 if i == 7 and f < 2 else 0.0), 0, y, -HALF, HALF - 0.35)
		var foot := street(from - 0.01)
		block("bicycle strip", from, from + 2.8, 0, foot, HALF - 0.35, HALF, 8 * data.rise / 2.8)
		if f < 2:
			block("bicycle strip", from + 2.8, from + 7.1, 0, foot + 8 * data.rise, HALF - 0.35, HALF)
	block("rail north", top, 120, high, high + 0.95, -HALF - 0.1, -HALF)
	block("rail south", top, 120, high, high + 0.95, HALF, HALF + 0.1)
	block("bench", 121.4, 122.9, high, high + 0.45, -4.4, -4.0)
	# walls that close the yards
	block("yard wall", 0, 120, 2, 6.6, NORTH_END - 0.23, NORTH_END, s * 0.86)
	block("yard wall", 0, 120, 2, 6.6, SOUTH_END, SOUTH_END + 0.23, s * 0.86)
	block("yard wall", 12.77, 13, 2, 5.4, NORTH_END, -9.6)
	block("court wall", 42.3, 52, 2, 6.4, -10.83, -10.6)
	block("court wall", 42.3, 42.53, 2, 6.0, NORTH_END, -10.6)
	block("chalk wall", 69, 90, 2, street(69) + 4.2, -HALF - 0.46, -HALF, s)
	# the yard of the last shelter (chapter 62): light, a kerb, and the carts so close together in the corner that nobody fits between
	block("cart stand wall", 96, 98.3, 2, street(96) + 0.35, HALF, HALF + 0.3, s)
	block("cart stand wall", 101, 103, 2, street(101) + 0.35, HALF, HALF + 0.3, s)
	for i in 3:
		block("hand cart", 99.6 + i * 1.13, 100.7 + i * 1.13, street(100), street(100) + 0.95, 7.5, 9.5)


# --- houses -------------------------------------------------------------------------------------------------------------

func _house(h: Dictionary) -> void:
	_group = h.id
	if built(h.id):
		_built_house(h)
		return
	if h.id == "S1":
		_boat_shed(h)
		return
	var depth: float = 3.86 if h.id == "N3" else float(h.depth)
	var f: float = h.floor
	var n: int = h.floors
	_in(h, "base", h.x0, h.x1, 1, f, 0, depth)
	for k in n:
		var y: float = f + k * data.storey
		var holes := []
		for o: Array in FRONTS[h.id]:
			if o[0] == k:
				holes.append([h.x0 + o[1], h.x0 + o[1] + o[2], y + o[3], y + o[3] + o[4]])
		_wall_x(h, "front", h.x0, h.x1, y, y + data.storey, 0, WALL, holes)
		if h.enter:
			_floor_inside(h, k, y, depth)
		else:                                         # a front: 2 m behind each opening, the rest is closed
			_in(h, "side", h.x0, h.x0 + WALL, y, y + data.storey, WALL, 2.23)
			_in(h, "side", h.x1 - WALL, h.x1, y, y + data.storey, WALL, 2.23)
			_in(h, "closed", h.x0, h.x1, y, y + data.storey, 2.23, depth)
			_in(h, "floor", h.x0, h.x1, y + data.storey - SLAB, y + data.storey, WALL, 2.23)
	for o: Array in FRONTS[h.id]:
		if o[0] == 0 and o[3] == 0.0:
			_door_steps(h, h.x0 + o[1], h.x0 + o[1] + o[2])


## Does the house maker's house stand here with its own walls? (D'Souza Building and the boat shed keep the walls of this plan.)
func built(id: String) -> bool:
	return told.has(id) and not told[id].blocks.is_empty()


## A point of a built house in the lane. South houses are turned round: their right is the small x.
static func in_lane(h: Dictionary, x: float, y: float, z: float) -> Vector3:
	return Vector3(h.x0 + x, h.floor + y, -HALF + z) if h.side == "N" else Vector3(h.x1 - x, h.floor + y, HALF - z)


## Walls, floors, stairs and furniture as they really stand there. [name, x0, x1, y0, y1, z0, z1, rise along z, rise along x]
func _built_house(h: Dictionary) -> void:
	var s := 1.0 if h.side == "N" else -1.0
	for q: Array in told[h.id].blocks:
		var a := in_lane(h, q[1], q[3], q[5])
		var b := in_lane(h, q[2], q[4], q[6])
		var dz: float = q[7]
		var dx: float = q[8] if q.size() > 8 else 0.0
		var y0 := minf(a.y, b.y)
		var y1 := maxf(a.y, b.y)
		if s < 0.0:                                    # heights are measured from the other corner then
			y0 += dz * (q[6] - q[5]) + dx * (q[2] - q[1])
			y1 += dz * (q[6] - q[5]) + dx * (q[2] - q[1])
		block(q[0], a.x, b.x, y0, y1, a.z, b.z, dx * s, dz * s, dx == 0.0 and dz == 0.0)
	if h.enter:
		for r: Dictionary in told[h.id].rooms:
			rooms.append({"name": "%s floor %d, %s" % [h.id, roundi(r.y / data.storey), r.use], "at": in_lane(h, r.stand[0], r.y, r.stand[1])})


## The highest top of a house at this point: where somebody on its roof stands.
func roof_at(id: String, x: float, z: float) -> float:
	var y := -INF
	for b in blocks:
		if b.group == id and x >= b.lo.x and x <= b.hi.x and z >= b.lo.z and z <= b.hi.z and b.name in ["roof", "wing roof", "parapet"]:
			y = maxf(y, b.top(x, z))
	return y


## Steps from the lane up to a door. The pawn shop's have a landing: there the lane is only 2.1 m wide.
func _door_steps(h: Dictionary, x0: float, x1: float) -> void:
	var low := street(x0)
	var rise: float = h.floor - low
	var n := ceili(rise / 0.19)
	var landing := 0.5 if h.id == "S4" else 0.0
	for i in n - 1 if landing == 0.0 else n:
		var deep := 0.3 if landing > 0.0 else minf(0.25, 1.1 / (n - 1))   # never more than 1.1 m into the lane
		var from := landing + (n - 1 - i) * deep
		var to := from - deep
		if landing > 0.0 and i == n - 1:
			to = 0.0
		_in(h, "door step", x0 - 0.1, x1 + 0.1, low - 0.4, low + rise * (i + 1) / n, -from, -maxf(to, 0.0))


## Walls, floor above and stair of one floor of a house you can enter.
func _floor_inside(h: Dictionary, k: int, y: float, depth: float) -> void:
	var up: float = y + data.storey
	var souza: bool = h.id == "N3"
	var landing := 0.8 if souza else FLIGHT
	var last: bool = k == int(h.floors) - 1
	_in(h, "side", h.x0, h.x0 + WALL, y, up, WALL, depth)
	_in(h, "side", h.x1 - WALL, h.x1, y, up, WALL, depth)
	var side: int = 0 if souza else STAIR_SIDE[h.id]
	var wide := FLIGHT * 2 + 0.1
	var sx: float = h.x0 + WALL if side == 0 else h.x1 - WALL - wide
	var d1 := depth - WALL                            # inside of the back wall
	var d0 := d1 - landing - 8 * GOING                # where the stair begins
	if souza:
		_souza_floor(h, k, y, up)
	else:
		var free: float = h.x1 - WALL - 1.6 if side == 0 else h.x0 + 0.7          # back door on the side without the stair
		var back := [[free, free + 0.9, y + (0.0 if k == 0 else 0.9), y + 2.05]]
		_wall_x(h, "back", h.x0, h.x1, y, up, d1, depth, back)
		var cross: float = d0 - FLIGHT
		if cross > 2.5:
			var door_x: float = h.x0 + 1.2 if side == 1 else h.x1 - 2.2
			_wall_x(h, "inner wall", h.x0 + WALL, h.x1 - WALL, y, up - SLAB, cross - 0.115, cross, [[door_x, door_x + 0.9, y, y + 2.05]])
			rooms.append({"name": "%s floor %d, back" % [h.id, k], "at": Vector3(door_x + 0.45, y, z_of(h.side, cross + 0.5))})
		rooms.append({"name": "%s floor %d, front" % [h.id, k], "at": Vector3((h.x0 + h.x1) * 0.5, y, z_of(h.side, 1.4))})
		if k == 0:
			_back_steps(h, free, free + 0.9, depth)
	# the floor above, with a hole over the stair
	if last:
		if not souza:
			_in(h, "roof", h.x0 + WALL, h.x1 - WALL, up - SLAB, up, WALL, d1)
		return
	_in(h, "floor", h.x0 + WALL, h.x1 - WALL, up - SLAB, up, WALL, d0)
	_in(h, "floor", h.x0 + WALL, sx, up - SLAB, up, d0, d1)
	_in(h, "floor", sx + wide, h.x1 - WALL, up - SLAB, up, d0, d1)
	_stair(h, sx, side, y, d0, d1, landing, k == int(h.floors) - 2)


## 17 steps in two flights with a landing. The way up begins beside the room and ends at the wall.
func _stair(h: Dictionary, sx: float, side: int, y: float, d0: float, d1: float, landing: float, top_floor: bool) -> void:
	var r: float = data.storey / RISERS
	var first := sx + FLIGHT + 0.1 if side == 0 else sx     # flight beside the room
	var second := sx if side == 0 else sx + FLIGHT + 0.1
	for i in 8:
		_in(h, "step", first, first + FLIGHT, y + r * i - (0.0 if i == 0 else 0.1), y + r * (i + 1), d0 + GOING * i, d0 + GOING * (i + 1))
	_in(h, "landing", sx, sx + FLIGHT * 2 + 0.1, y + r * 9 - 0.15, y + r * 9, d1 - landing, d1)
	for i in 7:
		var d := d1 - landing - GOING * i
		_in(h, "step", second, second + FLIGHT, y + r * (9 + i) - 0.1, y + r * (10 + i), d - GOING, d)
	var up: float = y + data.storey
	_in(h, "floor", second, second + FLIGHT, up - SLAB, up, d0, d0 + GOING)
	_in(h, "rail", sx + FLIGHT + 0.03, sx + FLIGHT + 0.07, y + r * 9, up + 0.9, d0 + GOING, d1 - landing)
	var edge := first + FLIGHT if side == 0 else first - 0.05
	_in(h, "rail", edge, edge + 0.05, up, up + 0.9, d0, d1)
	if top_floor:
		_in(h, "rail", first, first + FLIGHT, up, up + 0.9, d0, d0 + 0.05)


func behind(h: Dictionary, x: float) -> float:
	return COURT if h.id in ["N3", "N4", "N5"] else street(x)


func _back_steps(h: Dictionary, x0: float, x1: float, depth: float) -> void:
	var low := behind(h, x0)
	var n := ceili((h.floor - low) / 0.19)
	for i in n - 1:
		var from := (n - 1 - i) * 0.25
		_in(h, "back step", x0 - 0.1, x1 + 0.1, low - 0.4, low + (h.floor - low) * (i + 1) / n, depth + from - 0.25, depth + from)


func _boat_shed(h: Dictionary) -> void:
	for x: float in [0.1, 4.4, 8.7]:
		for d: float in [0.0, 3.9, 7.8]:
			_in(h, "post", x, x + 0.2, 0.5, h.roof - SLAB, d, d + 0.2)
	_in(h, "roof", h.x0, h.x1, h.roof - SLAB, h.roof, 0, h.depth)
	_in(h, "back", h.x0, h.x1, 1, h.roof - SLAB, h.depth - 0.1, h.depth)
	_in(h, "boat", 2.6, 4.2, 2.0, 2.9, 2.6, 6.8)


## Walls of the front part of D'Souza Building on one floor: stair hall, flat A, flat B, on top also the hidden space.
func _souza_floor(h: Dictionary, k: int, y: float, up: float) -> void:
	var t: Array = data.top
	var ceiling := up - SLAB if k < 3 else up
	_wall_d(h, "inner wall", t[0].x1, t[1].x0, y, ceiling, WALL, 3.63, [] if k == 0 else [[1.2, 2.1, y, y + 2.0]])
	if k == 3:
		_wall_d(h, "inner wall", t[1].x1, t[2].x0, y, ceiling, WALL, 3.63, [])
		_in(h, "newer wall", t[2].x1, t[3].x0, y, ceiling, WALL, 3.63)
		_in(h, "outer wall", t[3].x1, h.x1 - WALL, y, ceiling, WALL, 3.63)
	else:
		_wall_d(h, "inner wall", t[1].x1, t[2].x0, y, ceiling, WALL, 3.63, [[1.2, 2.1, y, y + 2.0]] if k == 0 else [])
	# back wall of the front part: hall door to the yard or the gallery, 3-A's window, doors into the wing
	var holes := [[16.68, 17.58, y, y + 2.05]] if k < 3 else [[16.68, 17.48, y + 0.9, y + 2.1]]
	if k == 3:
		holes.append([18.5, 19.4, y + 0.9, y + 2.1])
	else:
		holes.append([19.4, 20.4, y + 0.9, y + 2.1])
	holes.append([22.9, 23.8, y, y + 2.05])
	_wall_x(h, "back", h.x0, h.x1, y, up, 3.63, 3.86, holes)
	rooms.append({"name": "N3 floor %d, stair hall" % k, "at": Vector3(17.1, y, -HALF - 1.6)})
	if k > 0:
		rooms.append({"name": "N3 flat %d-A" % k, "at": Vector3(20.0, y, -HALF - 1.8)})


# --- D'Souza Building: wing, gallery, roof ------------------------------------------------------------------------------

func _souza() -> void:
	_group = "N3"
	var h := plot("N3")
	var f: float = h.floor
	_in(h, "wing base", 22.3, 27, 1, f, 3.86, 9)
	for k in 3:
		var y: float = f + k * data.storey
		var up: float = y + data.storey
		var door := [[4.1, 5.0, y, y + 2.05]] if k > 0 else [[7.2, 8.1, y, y + 2.05]]
		_wall_d(h, "wing side", 22.3, 22.53, y, up, 3.86, 9, door)
		_in(h, "wing side", 26.77, 27, y, up, 3.86, 9)
		_wall_x(h, "wing back", 22.53, 26.77, y, up, 8.77, 9, [[24.0, 25.0, y + 0.9, y + 2.1]])
		rooms.append({"name": "N3 wing, floor %d" % k, "at": Vector3(24.6, y, -HALF - 6.0)})
		if k < 2:
			_in(h, "wing floor", 22.53, 26.77, up - SLAB, up, 3.86, 8.77)
		if k > 0:                                      # a gallery on the yard side leads from the stairs to the wing
			_in(h, "gallery", 16.5, 22.3, y - 0.15, y, 3.86, 4.96)
			for r: Array in [[16.5, 22.3]] if k == 1 else [[16.5, 16.95], [17.85, 22.3]]:   # upstairs it's open where the iron stair begins
				_in(h, "gallery rail", r[0], r[1], y, y + 0.9, 4.9, 4.96)
			_in(h, "gallery rail", 16.5, 16.56, y, y + 0.9, 3.86, 4.9)
	_back_steps(h, 16.68, 17.58, 3.86)
	for i in 1:                                        # the wing's own door to the yard
		block("wing step", 22.05, 22.3, COURT, COURT + (f - COURT) * 0.5, z_of("N", 7.1), z_of("N", 8.2))
	var top: float = data.heights.wing
	block("wing roof", 22.3, 27, top - 0.2 - 4.7 / 12.0, top - 4.7 / 12.0, z_of("N", 9), z_of("N", 3.86), 1.0 / 12.0, 0.0, false)
	block("ledge", 19.8, 22.3, top - 0.2, top, z_of("N", 4.26), z_of("N", 3.86))
	_iron_stair(h, f + 2 * float(data.storey), top)
	for q: Array in [[17.93, 19.88, 0.27, 1.15, 0.45], [17.93, 18.46, 2.62, 3.55, 1.83], [19.95, 20.95, 3.06, 3.63, 0.735], [21.48, 22.04, 3.12, 3.63, 0.6]]:      # 3-A: bed, wardrobe, table, stove (K-13)
		_in(h, "furniture", q[0], q[1], top, top + q[4], q[2], q[3])
	# Farid's tarpaulin behind the wing: from its wall to two bamboo posts
	block("tarpaulin", 22.4, 25.6, 5.62, 5.64, z_of("N", 12.1), z_of("N", 9.0), 0.0, 0.10, false)
	for px: float in [22.5, 25.5]:
		block("bamboo", px - 0.035, px + 0.035, COURT, 5.33, z_of("N", 12.05), z_of("N", 11.98))
	block("mat", 22.8, 25.2, COURT, COURT + 0.02, z_of("N", 10.95), z_of("N", 9.3))
	# tin on rafters: 2.85 m inside at the back, 2.1 m at the lane
	var lean := 0.75 / 3.4
	block("roof", h.x0, h.x1, top + 2.85 + 0.23 * lean, top + 2.95 + 0.23 * lean, z_of("N", 3.86), z_of("N", 0), 0.0, -lean, false)
	for b in blocks:                                   # walls of the top floor end below the leaning roof
		if b.group == "N3" and b.name != "roof" and b.lo.y >= top - 0.01 and b.hi.y > top + 2.0:
			var most := top + 2.85 - lean * (b.hi.z - z_of("N", 3.63))
			if b.hi.z - b.lo.z > 1.0:                  # a wall that runs down with the roof
				b.hi.y = top + 2.85 - lean * (b.lo.z - z_of("N", 3.63))
				b.dz = -lean
				continue
			if b.lo.y >= most - 0.02:
				b.hi.y = b.lo.y + 0.01
			elif b.hi.y > most:
				b.hi.y = most


## The normal way to flat 3-B (finding 28): an iron stair outside the gallery, from the second floor up to the wing's roof.
func _iron_stair(h: Dictionary, low: float, top: float) -> void:
	var a := 4.96
	var b := a + 0.7
	_in(h, "iron landing", 16.9, 17.9, low - 0.08, low, a, b)
	var r := (top - low) / RISERS
	for i in RISERS - 1:
		_in(h, "iron step", 17.9 + i * GOING, 17.9 + (i + 1) * GOING, low + r * (i + 1) - 0.05, low + r * (i + 1), a, b)
	_in(h, "iron landing", 17.9 + (RISERS - 1) * GOING, 22.3, top - 0.08, top, a, b)
	_in(h, "iron rail", 16.9, 17.9, low, low + 0.9, b, b + 0.04)
	_in(h, "iron rail", 16.86, 16.9, low, low + 0.9, a, b)
	for i in 4:                                       # the rail climbs in four pieces
		_in(h, "iron rail", 17.9 + i, 18.9 + i, low + r * 4 * i, low + r * 4 * (i + 1) + 0.9, b, b + 0.04)
	_in(h, "iron rail", 21.9, 22.3, top, top + 0.9, b, b + 0.04)
	_in(h, "gate post", 22.24, 22.3, top, top + 1.1, a - 0.06, a)
	_in(h, "gate", 22.3, 22.96, top - 0.1, top + 1.0, a - 0.06, a - 0.02)          # stands open, along the roof
	rooms.append({"name": "3-B, by the iron stair", "at": Vector3(23.4, top - 0.1, z_of("N", 5.2))})


# --- what isn't a house -------------------------------------------------------------------------------------------------

func _burnt_house() -> void:
	_group = "burnt"
	var top: float = data.heights.burnt
	var g := {"side": "S"}
	var f := street(66)
	_wall_x(g, "burnt wall", 59, 78, 2, top, 0, BURNT, [[62, 63.2, f + 0.9, f + 2.4], [66, 67.6, 2, f + 2.5], [71, 72.2, f + 0.9, f + 2.4]])
	_wall_d(g, "burnt wall", 59, 59 + BURNT, 2, top, BURNT, 11 - BURNT, [])
	_wall_x(g, "burnt wall", 59, 78, 2, 8.2, 11 - BURNT, 11, [[67.6, 68.2, 2, street(68) + 1.7]])
	# a tin awning over the lane, where a bad jump from S6 ends (finding 33): 2.2 m deep instead of 7
	block("awning", 59.2, 65.2, top - 2.5, top - 2.45, HALF - 1.0, HALF, 0.0, 0.25, false)
	block("tree", 63.4, 63.9, 3, 11, HALF + 5, HALF + 5.5)
	# stone stairs along the godown: four flights of 11 steps up to the top of the wall
	var base := street(72)
	var r := (top - base) / 44.0
	for k in 4:
		var y := base + k * 11 * r
		var d0 := 8.3 if k % 2 == 0 else 9.4
		for i in 10:
			var x := 72.3 + i * 0.27 if k % 2 == 0 else 75.0 - (i + 1) * 0.27
			_in(g, "burnt step", x, x + 0.27, y + r * i - (0.0 if k + i == 0 else 0.12), y + r * (i + 1), d0, d0 + 1.1)
		if k % 2 == 0:
			_in(g, "burnt landing", 75.0, 76.4, y + 11 * r - 0.15, y + 11 * r, 8.3, 10.5)
		elif k == 1:
			_in(g, "burnt landing", 71.1, 72.3, y + 11 * r - 0.15, y + 11 * r, 8.3, 10.5)
	# at the top a gangway runs along the back to the godown's iron stair
	_in(g, "gangway", 71.1, 72.3, top - 0.15, top, 7.1, 10.5)
	_in(g, "gangway", 72.3, 78, top - 0.15, top, 7.1, 8.2)
	_in(g, "gangway rail", 71.1, 76.8, top, top + 0.95, 7.05, 7.1)
	var up: float = data.heights.godown
	for i in 20:
		_in(g, "iron step", 76.85, 77.85, top + (up - top) * (i + 1) / 21.0 - 0.06, top + (up - top) * (i + 1) / 21.0, 7.1 - 0.26 * (i + 1), 7.1 - 0.26 * i)
	_in(g, "iron landing", 76.85, 78, up - 0.1, up, 0.9, 1.9)
	_in(g, "iron rail", 76.8, 76.85, up, up + 0.9, 0.9, 1.9)
	rooms.append({"name": "burnt house", "at": Vector3(66.8, street(66.8), HALF + 4)})
	rooms.append({"name": "top of the burnt stairs", "at": Vector3(71.7, top, HALF + 9.0)})


func _godown() -> void:
	_group = "godown"
	var g := {"side": "S"}
	var top: float = data.heights.godown
	var f := street(87)
	_wall_x(g, "godown front", 78, 96, 2, top, 0, 2.2, [[85.4, 88.6, 2, f + 3.2]])
	# Behind the gate lies a hall: the last shelter of the lane (chapter 58). Above it the store floors, closed.
	var c := f + HALL_HIGH
	_in(g, "godown", 78, 96, c, top, 2.2, 14)
	_wall_d(g, "godown", 78, 78.46, 2, c, 2.2, 14, [[HALL_DOOR[0], HALL_DOOR[1], f, f + HALL_DOOR[2]]])      # to the burnt house
	_wall_d(g, "godown", 95.54, 96, 2, c, 2.2, 14, [[HALL_DOOR[0], HALL_DOOR[1], f, f + HALL_DOOR[2]]])      # to the yard
	_in(g, "godown", 78.46, 95.54, 2, c, 13.54, 14)
	_in(g, "godown floor", 78.46, 95.54, 2, f, 2.2, 13.54)
	_in(g, "godown floor", 85.4, 88.6, 2, f, 0, 2.2)
	_in(g, "door step", 77.6, 78, 2, (f + street(77.6)) * 0.5, HALL_DOOR[0], HALL_DOOR[1])
	_in(g, "door step", 95.1, 95.54, f, (f + street(96)) * 0.5, HALL_DOOR[0], HALL_DOOR[1])
	rooms.append({"name": "godown hall", "at": Vector3(87, f, HALF + 7)})
	_in(g, "water tank", 88, 91, top, top + 2.2, 7.6, 10)
	_in(g, "tin cover", 88, 91, top + 2.1, top + 2.2, 10, 12.4)
	_in(g, "side board", 87.95, 88, top, top + 2.1, 10, 12.4)
	_in(g, "mat", 88.35, 90.75, top, top + 0.02, 10.25, 12.15)
	rooms.append({"name": "godown roof", "at": Vector3(83, top, HALF + 4)})
	rooms.append({"name": "dry corner behind the tank", "at": Vector3(89.5, top, HALF + 11)})


## The nearest row of roofs behind the yards: only outlines.
func _rest() -> void:
	_group = "neighbours"
	var x := 0.0
	var i := 0
	while x < 119:
		var w := minf(7.0 + fposmod(i * 3.7, 4.0), 120.0 - x)
		var floors := 2 + int(fposmod(i * 1.618, 3.0))
		block("neighbour", x, x + w - 0.1, 1, street(minf(x, 100)) + floors * 3.0, NORTH_END - 11, NORTH_END - 0.3)
		floors = 2 + int(fposmod(i * 2.236 + 1.0, 3.0))
		block("neighbour", x, x + w - 0.1, 1, street(minf(x, 100)) + floors * 3.0, SOUTH_END + 0.3, SOUTH_END + 11)
		x += w
		i += 1
	var high := street(120)
	for n in 4:                                       # the other side of the tram street, and its two ends
		block("neighbour", 130, 138, 1, high + 6.0 + 3.0 * fposmod(n * 1.618, 2.0), NORTH_END + n * 8.8, NORTH_END + n * 8.8 + 8.7)
	for z: float in [NORTH_END - 0.3, SOUTH_END]:
		block("tram street end", 120, 138, 1, high + 3.0, z, z + 0.3)
	for z: float in [NORTH_END - 0.3, SOUTH_END]:
		block("harbour wall", -20, 0, -1, 4.0, z, z + 0.3)
	block("harbour edge", -20.3, -20, -1, 1.4, NORTH_END, SOUTH_END)
	for p: Array in [["street, foot", 1.0, 0.0], ["street, 50 m", 50.0, 0.0], ["street, dark place", 82.0, 0.0], ["tram street", 122.0, 0.0], ["back court", 24.0, -14.0],
			["Crab Alley", 13.6, -6.0], ["Needle Alley", 18.7, 6.0], ["pump court", 46.0, -6.0], ["Drain Alley", 47.8, 6.0], ["fish hall road", 30.0, 14.5], ["cart stand", 99.6, 4.0]]:
		var y := COURT if p[0] == "back court" else lerpf(street(13.6), COURT, 4.4 / 9.0) if p[0] == "Crab Alley" else street(p[1])
		rooms.append({"name": p[0], "at": Vector3(p[1], y, p[2])})


const COVER := "res://game/kv/world/lane/lane_things.json"      ## by tools/kv/quarter/cover.py --lane


## What one hides behind in the lane itself (O-4, D-1938).
func _cover() -> void:
	_group = "street things"
	for b: Array in JSON.parse_string(FileAccess.get_file_as_string(COVER)):
		block(b[0], b[1], b[2], street((b[1] + b[2]) * 0.5) - 0.2, street((b[1] + b[2]) * 0.5) + b[4], b[5], b[6])


## For the older nights of the lane, where strangers walk close to the walls.
func without_cover() -> KvLanePlan:
	blocks.assign(blocks.filter(func(b: Block) -> bool: return b.group != "street things"))
	return self


## The way over the roofs (chapter 47): where you stand before and after each move, and what your hands and feet use.
func _roof_way() -> void:
	_group = "way"
	var r: Dictionary = data.heights
	var top: float = r.wing
	var on := func(id: String, x: float, z: float) -> float:       # where somebody really stands on that roof
		return roof_at(id, x, z) if built(id) else float(r[id])
	var north: float = on.call("N5", 35.0, -HALF - 0.4)             # the plank lies on both edges, whatever slope the roofs have there
	var south: float = on.call("S4", 35.0, HALF + 0.4)
	block("plank", 34.8, 35.2, minf(north, south) - 0.05, north, -HALF - 0.5, HALF + 0.5, 0.0, (south - north) / 4.2, false)
	var n4: float = r.N4
	var hold := func(name_: String, a: Vector3, b: Vector3, wide: float) -> Dictionary:
		var d := {"name": name_, "a": a, "b": b, "wide": wide}
		holds.append(d)
		return d
	var z9 := z_of("N", 9)
	var h1: Dictionary = hold.call("N4 pipe", Vector3(31.5, COURT, z9 - 0.08), Vector3(31.5, n4, z9 - 0.08), 0.1)
	var h2: Dictionary = hold.call("N5 ladder", Vector3(36.5, COURT, z9 - 0.1), Vector3(36.5, r.N5 + 0.9, z9 - 0.1), 0.45)
	var h3: Dictionary = hold.call("S5 ladder", Vector3(36.9, r.S4, HALF + 4.0), Vector3(36.9, r.S5 + 0.9, HALF + 4.0), 0.45)
	var h4: Dictionary = hold.call("godown pipe", Vector3(77.9, r.burnt, HALF + 0.23), Vector3(77.9, r.godown, HALF + 0.23), 0.1)
	route = [
		{"name": "window of 3-A → ledge", "how": "climb over", "from": Vector3(18.95, top, -HALF - 3.35), "to": Vector3(20.0, top, -HALF - 4.1), "sill": 0.9, "gap": 0.4},
		{"name": "ledge → wing", "how": "ledge", "from": Vector3(20.0, top, -HALF - 4.1), "to": Vector3(22.7, top - 4.3 / 12.0, -HALF - 4.1), "wide": 0.4},
		{"name": "wing → N4", "how": "jump", "from": Vector3(26.8, top, -HALF - 6), "to": Vector3(27.3, on.call("N4", 27.3, -HALF - 6), -HALF - 6), "gap": 0.0},
		{"name": "N4 → back court", "how": "pipe", "from": Vector3(31.5, on.call("N4", 31.5, z9 + 0.3), z9 + 0.3), "to": Vector3(31.5, COURT, z9 - 0.4), "hold": h1},
		{"name": "back court → N5", "how": "ladder", "from": Vector3(36.5, COURT, z9 - 0.4), "to": Vector3(36.5, on.call("N5", 36.5, z9 + 0.3), z9 + 0.3), "hold": h2},
		{"name": "N5 → S4", "how": "plank", "from": Vector3(35.0, r.N5, -HALF - 0.8), "to": Vector3(35.0, r.S4, HALF + 0.8), "gap": 3.2},
		{"name": "S4 → S5", "how": "ladder", "from": Vector3(36.5, on.call("S4", 36.5, HALF + 4.0), HALF + 4.0), "to": Vector3(37.3, on.call("S5", 37.3, HALF + 4.0), HALF + 4.0), "hold": h3},
		{"name": "S5 → S6", "how": "jump", "from": Vector3(46.8, on.call("S5", 46.8, HALF + 3.0), HALF + 3.0), "to": Vector3(48.9, on.call("S6", 48.9, HALF + 3.0), HALF + 3.0), "gap": 1.6},
		{"name": "S6 → burnt wall", "how": "jump", "from": Vector3(58.8, on.call("S6", 58.8, HALF + 0.23), HALF + 0.23), "to": Vector3(59.3, r.burnt, HALF + 0.23), "gap": 0.3},
		{"name": "along the burnt wall", "how": "walk", "from": Vector3(59.3, r.burnt, HALF + 0.23), "to": Vector3(77.5, r.burnt, HALF + 0.23)},
		{"name": "burnt wall → godown", "how": "pipe", "from": Vector3(77.5, r.burnt, HALF + 0.23), "to": Vector3(78.4, r.godown, HALF + 0.23), "hold": h4},
	]
	for m: Dictionary in route.slice(2):
		rooms.append({"name": m.name, "at": m.to, "by_roof": true})
	rooms.append({"name": "3-B, over the wing's roof", "at": Vector3(23.6, top, -HALF - 1.8)})


## Adds a mark. `kind` counts by itself: N4/spot/1, N4/spot/2 …
func mark(owner_: String, kind: String, at: Vector3, out: Vector3, fields: Dictionary) -> String:
	var key := owner_ + "/" + kind
	_count[key] = _count.get(key, 0) + 1
	var id := "%s/%d" % [key, _count[key]]
	var m := {"kind": kind, "id": id}
	m.merge(fields)
	marks.append({"at": [at.x, at.y, at.z], "out": [out.x, out.y, out.z], "mark": m})
	return id


## Takes over a mark that has its name already.
func keep_mark(data: Dictionary, at: Vector3, out: Vector3) -> void:
	var id := str(data.id)
	var key := id.get_slice("/", 0) + "/" + id.get_slice("/", 1)
	_count[key] = maxi(_count.get(key, 0), id.get_slice("/", 2).to_int())
	marks.append({"at": [at.x, at.y, at.z], "out": [out.x, out.y, out.z], "mark": data})
