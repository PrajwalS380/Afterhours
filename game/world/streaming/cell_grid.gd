class_name CellGrid
extends RefCounted
## World streaming (SYS-W3): the city in square cells and which detail level each cell needs around the player.
##   Level FULL (2): every prop. REDUCED (1): only the big props. IMPOSTOR (0): a baked low-poly stand-in (or nothing).
## Rings are in cells around the player's cell (a square: the cell and its 8 neighbours is radius 1). Ring sizes come
## from the quality tier; fast travel (vehicles) also loads around the point the player will reach in a few seconds.

const CELL := 100.0                 ## m; the same grid as the map's draw pieces (GreyboxBatch.cell_size)
const IMPOSTOR := 0
const REDUCED := 1
const FULL := 2
## tier → [full radius, reduced radius] (D-65: budget phones get smaller rings and impostors earlier).
const RINGS := {0: [1, 1], 1: [1, 2], 2: [1, 3]}
const LOOK_AHEAD_S := 3.0           ## seconds of travel to load ahead
const FAST := 10.0                  ## m/s; slower than this (on foot) needs no look-ahead


static func cell_of(p: Vector3) -> Vector2i:
	return Vector2i(floori(p.x / CELL), floori(p.z / CELL))


static func cell_key(c: Vector2i) -> String:
	return "%d_%d" % [c.x, c.y]


static func cell_centre(c: Vector2i) -> Vector3:
	return Vector3((c.x + 0.5) * CELL, 0, (c.y + 0.5) * CELL)


static func rings_for(tier: int) -> Array:
	return RINGS.get(clampi(tier, 0, 2), RINGS[1])


## The level a cell needs for a player at `pos` moving at `vel`. `full_r` / `reduced_r`: ring radii in cells.
static func level_for(cell: Vector2i, pos: Vector3, vel: Vector3, full_r: int, reduced_r: int) -> int:
	var best := _level_around(cell, cell_of(pos), full_r, reduced_r)
	if Vector2(vel.x, vel.z).length() > FAST:
		best = maxi(best, _level_around(cell, cell_of(pos + vel * LOOK_AHEAD_S), full_r, reduced_r))
	return best


static func _level_around(cell: Vector2i, centre: Vector2i, full_r: int, reduced_r: int) -> int:
	var d := maxi(absi(cell.x - centre.x), absi(cell.y - centre.y))
	if d <= full_r:
		return FULL
	if d <= reduced_r:
		return REDUCED
	return IMPOSTOR
