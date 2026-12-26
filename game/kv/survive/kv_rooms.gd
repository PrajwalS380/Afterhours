class_name KvRooms
extends RefCounted
## Where one can walk on the ground floor of the lane: a fine grid, measured once from the real walls and furniture
## (tests/tools/kv_rooms_bake.tscn) and kept in rooms.json. Computers go round a table with it and out by the door.
##   KvRooms.way(from, to)           # points (x, −z), both ends included; empty: there is none

const FILE := "res://game/kv/survive/rooms.json"
const STEP := 0.25                       ## m
const FROM := Vector2(-1.0, -13.0)
const SIZE := Vector2i(424, 124)

const BESIDE := 0.12                     ## m, half a cell: along a wall is fine

static var _grid: AStarGrid2D


static func grid() -> AStarGrid2D:
	if _grid == null:
		_grid = of_bits(Marshalls.base64_to_raw(str(JSON.parse_string(FileAccess.get_file_as_string(FILE)).free)))
	return _grid


static func of_bits(bits: PackedByteArray) -> AStarGrid2D:
	var g := AStarGrid2D.new()
	g.region = Rect2i(Vector2i.ZERO, SIZE)
	g.cell_size = Vector2.ONE * STEP
	g.offset = FROM
	g.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	g.update()
	for y in SIZE.y:
		for x in SIZE.x:
			var i := y * SIZE.x + x
			if not bits[i >> 3] & (1 << (i & 7)):
				g.set_point_solid(Vector2i(x, y))
	return g


static func cell(p: Vector2) -> Vector2i:
	return Vector2i(((p - FROM) / STEP).round())


static func open(p: Vector2) -> bool:
	var c := cell(p)
	return grid().is_in_boundsv(c) and not grid().is_point_solid(c)


## The nearest cell one can stand in, not further than `far` cells. (-1, -1): none.
static func beside(p: Vector2, far := 4) -> Vector2i:
	var c := cell(p)
	var best := Vector2i(-1, -1)
	var least := INF
	for y in range(-far, far + 1):
		for x in range(-far, far + 1):
			var q := c + Vector2i(x, y)
			if grid().is_in_boundsv(q) and not grid().is_point_solid(q):
				var d := (FROM + Vector2(q) * STEP).distance_squared_to(p)
				if d < least:
					least = d
					best = q
	return best


static func way(from: Vector2, to: Vector2) -> PackedVector2Array:
	var a := beside(from)
	var b := beside(to)
	if a.x < 0 or b.x < 0:
		return PackedVector2Array()
	var raw := grid().get_point_path(a, b)
	if raw.is_empty():
		return raw
	var out := PackedVector2Array([from])     # only the corners
	if not open(from):
		out.append(raw[0])
	var i := 0
	while i < raw.size() - 1:
		var j := mini(i + 24, raw.size() - 1)
		while j > i + 1 and not straight(raw[i], raw[j], BESIDE):
			j -= 1
		out.append(raw[j])
		i = j
	if out[-1].distance_to(to) > 0.05:
		out.append(to)
	return out


## Can one walk straight from one place to the other? `wide`: m that must be free on both sides too, or a corner is cut and
## somebody walks into the side of a stair.
static func straight(a: Vector2, b: Vector2, wide := 0.0) -> bool:
	var n := ceili(a.distance_to(b) / (STEP * 0.5))
	var side := (b - a).normalized().orthogonal() * wide
	for i in range(n + 1):
		var p := a.lerp(b, float(i) / maxi(n, 1))
		if not open(p) or wide > 0.0 and i > 0 and i < n and not (open(p + side) and open(p - side)):
			return false
	return true
