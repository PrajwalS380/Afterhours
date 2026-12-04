class_name CircuitPuzzle
extends HackPuzzle
## Circuit route (DR-057): a grid of wire tiles; tap a tile to turn it a quarter. Power enters at the left edge on the
## source row and must reach the right edge on the target row. Burnt-out nodes (blocks) carry nothing and can't turn.
## The grid is made around a real path, so it can always be solved; the other tiles are random and scrambled.
## Tiles are drawn as wire shapes, so nothing depends on colour (AC4).

## Openings as bits: 1 up, 2 right, 4 down, 8 left.
const UP := 1
const RIGHT := 2
const DOWN := 4
const LEFT := 8
const BLOCK := -1

var size := 5
var tiles: Array[int] = []            ## openings per cell (row-major), or BLOCK
var source_row := 0
var target_row := 0
var _solution: Array[int] = []        ## the path's tiles as made (tests and hints)
var _path: Array[int] = []


func _generate(rng: RandomNumberGenerator) -> void:
	size = 5 + mini(level, 2)
	source_row = rng.randi() % size
	target_row = rng.randi() % size
	_path = _random_path(rng)
	tiles.resize(size * size)
	var on_path := {}
	for i in _path.size():
		on_path[_path[i]] = i
	for c in size * size:
		if on_path.has(c):
			var i: int = on_path[c]
			var from := LEFT if i == 0 else _dir_between(_path[i], _path[i - 1])
			var to := RIGHT if i == _path.size() - 1 else _dir_between(_path[i], _path[i + 1])
			tiles[c] = from | to
		elif rng.randf() < 0.12 + 0.04 * level:
			tiles[c] = BLOCK
		else:
			tiles[c] = [UP | DOWN, LEFT | RIGHT, UP | RIGHT, RIGHT | DOWN, DOWN | LEFT, LEFT | UP, UP | RIGHT | DOWN][rng.randi() % 7]
	_solution = tiles.duplicate()
	for c in size * size:   # scramble every turnable tile
		if tiles[c] != BLOCK:
			for k in rng.randi() % 4:
				tiles[c] = _turn(tiles[c])
	if solved():
		var c := _path[0]
		tiles[c] = _turn(tiles[c])
		if tiles[c] == _solution[c]:
			tiles[c] = _turn(tiles[c])


## A wandering path from the source row on the left column to the target row on the right column (no revisits).
func _random_path(rng: RandomNumberGenerator) -> Array[int]:
	for attempt in 200:
		var path: Array[int] = [source_row * size]
		var seen := {path[0]: true}
		var r := source_row
		var col := 0
		var ok := true
		while col < size - 1 or r != target_row:
			var options: Array[Vector2i] = []
			if col < size - 1:
				options.append(Vector2i(r, col + 1))
				options.append(Vector2i(r, col + 1))   # forward is likelier
			if r > 0:
				options.append(Vector2i(r - 1, col))
			if r < size - 1:
				options.append(Vector2i(r + 1, col))
			options = options.filter(func(o: Vector2i) -> bool: return not seen.has(o.x * size + o.y))
			if col == size - 1:   # on the last column, head straight for the target row
				options = options.filter(func(o: Vector2i) -> bool: return o.y == col and absi(o.x - target_row) < absi(r - target_row))
			if options.is_empty():
				ok = false
				break
			var o: Vector2i = options[rng.randi() % options.size()]
			r = o.x
			col = o.y
			path.append(r * size + col)
			seen[r * size + col] = true
			if path.size() > size * size:
				ok = false
				break
		if ok:
			return path
	var straight: Array[int] = []   # never reached in practice: a plain route
	for col in size:
		straight.append(source_row * size + col)
	var r2 := source_row
	while r2 != target_row:
		r2 += signi(target_row - r2)
		straight.append(r2 * size + size - 1)
	return straight


func _dir_between(a: int, b: int) -> int:
	if b == a - size:
		return UP
	if b == a + size:
		return DOWN
	if b == a + 1:
		return RIGHT
	return LEFT


static func _turn(t: int) -> int:
	if t == BLOCK:
		return t
	return ((t << 1) | (t >> 3)) & 15   # a quarter turn clockwise


func move(m: Dictionary) -> bool:
	var c = m.get("cell")
	if not (c is int or c is float) or int(c) < 0 or int(c) >= tiles.size() or tiles[int(c)] == BLOCK:
		return false
	tiles[int(c)] = _turn(tiles[int(c)])
	moves += 1
	return true


## Power flows from the left edge at the source row through matching openings; solved when it leaves the right edge
## at the target row.
func solved() -> bool:
	return powered().has(target_row * size + size - 1) and tiles[target_row * size + size - 1] & RIGHT != 0


## Every cell the power reaches (the phone lights these).
func powered() -> Dictionary:
	var start := source_row * size
	var out := {}
	if tiles[start] == BLOCK or tiles[start] & LEFT == 0:
		return out
	var todo: Array[int] = [start]
	out[start] = true
	while not todo.is_empty():
		var c: int = todo.pop_back()
		var t := tiles[c]
		for d in [UP, RIGHT, DOWN, LEFT]:
			if t & d == 0:
				continue
			var n := _neighbour(c, d)
			if n < 0 or out.has(n) or tiles[n] == BLOCK:
				continue
			var back := {UP: DOWN, DOWN: UP, LEFT: RIGHT, RIGHT: LEFT}[d] as int
			if tiles[n] & back != 0:
				out[n] = true
				todo.append(n)
	return out


func _neighbour(c: int, d: int) -> int:
	var r := c / size
	var col := c % size
	match d:
		UP: return c - size if r > 0 else -1
		DOWN: return c + size if r < size - 1 else -1
		LEFT: return c - 1 if col > 0 else -1
		RIGHT: return c + 1 if col < size - 1 else -1
	return -1


func time_limit() -> float:
	return 40.0 - 4.0 * level


func public_view() -> Dictionary:
	return {"kind": kind, "size": size, "tiles": tiles.duplicate(), "source_row": source_row, "target_row": target_row,
		"powered": powered().keys()}


## One path tile that is turned wrong, and how many turns it needs.
func hint() -> Dictionary:
	for c in _path:
		if tiles[c] != _solution[c]:
			var t := tiles[c]
			var n := 0
			while t != _solution[c] and n < 4:
				t = _turn(t)
				n += 1
			return {"cell": c, "turns": n}
	return {}


## Tests and the headless bot hacker: the moves that solve it.
func solution_moves() -> Array:
	var out := []
	for c in _path:
		var t := tiles[c]
		var n := 0
		while t != _solution[c] and n < 4:
			t = _turn(t)
			out.append({"cell": c})
			n += 1
	return out
