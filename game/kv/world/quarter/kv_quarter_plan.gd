class_name KvQuarterPlan
extends RefCounted
## The port quarter (chapter 63) as plain blocks beside the first lane, worked out from port_quarter.json. Rules, bodies,
## rain and bullets use these; whoever makes the looks covers them. The lane itself stays as it is.

const FILE := "res://game/kv/world/quarter/port_quarter.json"
const WALL := 0.23
const DOOR := Vector2(1.3, 2.2)
const STOREY := 3.0
const SHIP_UP := 0.95                    ## m from the quay to the floor of the ship's hold: above the flood

static var _data := {}


static func data() -> Dictionary:
	if _data.is_empty():
		_data = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	return _data


## The ground: flat on the quay, then up the hill as the lane does.
static func height(plan: KvLanePlan, x: float) -> float:
	return plan.data.foot + plan.data.slope * maxf(x, 0.0)


static func add(plan: KvLanePlan) -> void:
	var d := data()
	plan.blocks = plan.blocks.filter(func(b: KvLanePlan.Block) -> bool:      # what closed the lane on its south side
		return not (b.lo.z > KvLanePlan.SOUTH_END - 0.2 and b.name in ["neighbour", "harbour wall"]))
	for b: KvLanePlan.Block in plan.blocks.filter(func(q: KvLanePlan.Block) -> bool: return q.name == "yard wall" and q.lo.z > KvLanePlan.SOUTH_END - 1.0):
		plan.blocks.erase(b)                                                  # the same wall with openings
		plan._group = b.group
		var x := b.lo.x
		for o: Array in d.openings:
			if o[1] > b.lo.x and o[0] < b.hi.x:
				plan.block(b.name, x, maxf(o[0], x), b.lo.y, b.top(x, b.lo.z), b.lo.z, b.hi.z, b.dx)
				x = minf(o[1], b.hi.x)
		plan.block(b.name, x, b.hi.x, b.lo.y, b.top(x, b.lo.z), b.lo.z, b.hi.z, b.dx)
	plan._group = "quarter ground"
	var far: Array = d.far
	var foot: float = plan.data.foot
	var south := KvLanePlan.SOUTH_END
	plan.block("quarter ground", 0, far[0], 0, foot, south, far[1], plan.data.slope)
	plan.block("quay", -18, 0, -1, foot, south, far[1])
	plan.block("mud", -60, -18, -1, 0, south, far[1])
	plan.block("quarter wall", far[0], far[0] + 0.4, 0, 12, south, far[1])
	plan.block("quarter wall", -18, far[0], 0, 12, far[1], far[1] + 0.4)
	for p: Dictionary in d.plots:
		plan._group = p.id
		_plot(plan, p)
	plan._group = "boxes"
	for b: Array in d.boxes:
		var y := height(plan, b[0] + d.box[0]) - 0.02
		plan.block("steel box", b[0], b[0] + d.box[0], y - 0.3 if b[2] == 0 else y + d.box[1], y + d.box[1] * (b[2] + 1), b[1], b[1] + d.box[2])
	for c: Array in d.climbs:                 # a ladder at the end of every stack (K-38)
		var out: Vector2 = OUT[c[2]]
		var y := height(plan, c[0])
		var top: float = height(plan, c[0] + (0.0 if out.x > 0.0 else float(d.box[0]))) - 0.02 + float(d.box[1]) * c[3]
		plan.climbs.append([Vector3(c[0], y, c[1]), Vector3(c[0], top, c[1]), Vector3(out.x, 0, out.y), "ladder"])
	plan._group = "yard things"
	for b: Array in d.yard:
		plan.block(b[0], b[1], b[2], height(plan, b[1]) + b[3] - 0.2, height(plan, b[2]) + b[4], b[5], b[6])
	plan._group = "corners"
	for c: Dictionary in d.corners:
		_corner(plan, c)
	plan._group = "quay things"                                               # cranes, bollards, nets (K-37)
	for b: Array in d.quay:
		plan.block(b[0], b[1], b[2], foot + b[3] - (0.2 if b[3] == 0 else 0.0), foot + b[4], b[5], b[6])
	plan._group = "ship"
	_ship(plan, d.ship)


static func floor_of(plan: KvLanePlan, p: Dictionary) -> float:
	return height(plan, p.x1) + 0.02 + float(p.get("plinth", 0.0))


## What stops a body in a workshop or a hall: [x, x, from and to above its floor, z, z, its name in a hall] (K-37, K-38).
static func _furnish(plan: KvLanePlan, p: Dictionary, y: float) -> void:
	for b: Array in data().furniture.get(p.id, []):
		plan.block("furniture" if b.size() < 7 else b[6], b[0], b[1], y + b[2], y + b[3], b[4], b[5])


## The doors and open windows in this wall of a house one can enter: [from, to, sill, lintel], along x or z, the last two above the floor.
static func gaps(p: Dictionary, side: String) -> Array:
	var along_x := side.ends_with("z")
	var from: float = p.x0 if along_x else p.z0
	var to: float = p.x1 if along_x else p.z1
	var holes := []
	for d: Array in p.doors:
		if d[0] == side:
			holes.append([from + d[1] - DOOR.x * 0.5, from + d[1] + DOOR.x * 0.5, 0.0, DOOR.y])
	if holes and to - from > 8.0:                                 # a window beside the door
		var w: float = holes[0][1] + 1.0 if holes[0][1] + 2.6 < to - 0.4 else holes[0][0] - 2.6
		holes.append([w, w + 1.6, 0.9, 2.1])
	holes.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	return holes


static func _plot(plan: KvLanePlan, p: Dictionary) -> void:
	var y := floor_of(plan, p)
	var top: float = y + p.floors * STOREY
	if p.kind == "open_hall":
		plan.block("hall floor", p.x0, p.x1, 0, y, p.z0, p.z1)
		_steps(plan, p, ["-x", (p.z1 - p.z0) * 0.5], y, (p.z1 - p.z0) * 0.5)      # stone steps along three sides
		for side: String in ["-z", "+z"]:
			_steps(plan, p, [side, (p.x1 - p.x0) * 0.5], y, (p.x1 - p.x0) * 0.5)
		for x: float in [p.x0 + 0.4, (p.x0 + p.x1) * 0.5, p.x1 - 0.4]:
			for i in 6:
				var z := lerpf(p.z0 + 0.4, p.z1 - 0.4, i / 5.0)
				plan.block("iron post", x - 0.13, x + 0.13, y, top, z - 0.13, z + 0.13)
		plan.block("tin roof", p.x0 - 0.6, p.x1 + 0.6, top, top + 0.15, p.z0 - 0.6, p.z1 + 0.6)
		_furnish(plan, p, y)
		return
	if p.doors.is_empty():
		plan.block("house", p.x0, p.x1, 0, top, p.z0, p.z1)
		return
	plan.block("floor", p.x0, p.x1, 0, y, p.z0, p.z1)
	for d: Array in p.doors:
		_steps(plan, p, d, y)
	_furnish(plan, p, y)
	plan.block("ceiling", p.x0, p.x1, y + STOREY - 0.2 if p.kind == "house" else top - 0.2, top, p.z0, p.z1)
	var high: float = y + STOREY - 0.2 if p.kind == "house" else top - 0.2
	for side: String in ["-z", "+z", "-x", "+x"]:
		var along_x := side.ends_with("z")
		var from: float = p.x0 if along_x else p.z0
		var to: float = p.x1 if along_x else p.z1
		var at: float = {"-z": p.z0, "+z": p.z1 - WALL, "-x": p.x0, "+x": p.x1 - WALL}[side]
		var holes := gaps(p, side)
		var u := from
		for h: Array in holes + [[to, to, 0.0, 0.0]]:
			_piece(plan, along_x, at, u, h[0], y, high)
			if h[1] > h[0]:
				_piece(plan, along_x, at, h[0], h[1], y, y + h[2])
				_piece(plan, along_x, at, h[0], h[1], y + h[3], high)
			u = h[1]


## From the street up to a floor that lies higher.
static func _steps(plan: KvLanePlan, p: Dictionary, d: Array, y: float, half := DOOR.x * 0.5 + 0.15) -> void:
	var o := door(p, d, 0.0)
	var rise := y - height(plan, o.x if half < 2.0 else float(p.x0))
	if rise < 0.03:
		return
	var n := ceili(rise / 0.16)              # the highest lies level with the floor: without it a sill of 12 cm stops a foot
	var out: Vector2 = OUT[d[0]]
	var wide := Vector2(absf(out.y), absf(out.x)) * half
	for i in range(n, 0, -1):
		var a := o + out * 0.3 * (i - 1) - wide
		var b := o + out * 0.3 * i + wide
		plan.block("door step", a.x, b.x, 0, y - rise * (i - 1) / n, a.y, b.y)


const OUT := {"-z": Vector2(0, -1), "+z": Vector2(0, 1), "-x": Vector2(-1, 0), "+x": Vector2(1, 0)}


## (x, z) in the middle of a door, `out` metres before the house (less than 0: inside).
static func door(p: Dictionary, d: Array, out: float) -> Vector2:
	var on := {"-z": Vector2(p.x0 + d[1], p.z0), "+z": Vector2(p.x0 + d[1], p.z1), "-x": Vector2(p.x0, p.z0 + d[1]), "+x": Vector2(p.x1, p.z0 + d[1])}
	return on[d[0]] + OUT[d[0]] * out


## The house, hall, corner or ship at this point: {id, kind, x0, x1, z0, z1, doors, shelter}. {} = in the open.
static func inside(x: float, z: float) -> Dictionary:
	if _near.is_empty():
		for p: Dictionary in insides():
			for i in range(floori(p.x0 / SQUARE), floori(p.x1 / SQUARE) + 1):
				for j in range(floori(p.z0 / SQUARE), floori(p.z1 / SQUARE) + 1):
					var k := Vector2i(i, j)
					if not _near.has(k):
						_near[k] = []
					_near[k].append(p)
	for p: Dictionary in _near.get(Vector2i(floori(x / SQUARE), floori(z / SQUARE)), []):
		if x > p.x0 and x < p.x1 and z > p.z0 and z < p.z1:
			return p
	return {}


## Is this point inside a house that nobody enters?
static func closed(x: float, z: float) -> bool:
	for p: Dictionary in data().plots:
		if p.doors.is_empty() and x > p.x0 and x < p.x1 and z > p.z0 and z < p.z1:
			return true
	return false


const SQUARE := 16.0
static var _near := {}
static var _insides := []

## Everything that somebody can go into.
static func insides() -> Array:
	if _insides.is_empty():
		var d := data()
		_insides = d.plots.filter(func(p: Dictionary) -> bool: return not p.doors.is_empty())
		for c: Dictionary in d.corners:
			_insides.append({"id": c.id, "kind": "corner", "x0": c.x - 1.2, "x1": c.x + 1.2, "z0": c.z - 1.2, "z1": c.z + 1.2, "doors": [[c.open, 1.2]], "shelter": ["corner", c.holds]})
		var s: Dictionary = d.ship
		_insides.append({"id": "ship", "kind": "ship", "x0": s.x0, "x1": -18.3, "z0": s.z0 + 10.0, "z1": s.z1 - 10.0, "doors": [["+x", (s.torn[0] + s.torn[1]) * 0.5 - s.z0 - 10.0]], "shelter": s.shelter, "stand": s.stand})
	return _insides


static func level(plan: KvLanePlan, x: float, z: float) -> float:
	if plan.rock > -1.0:
		if KvRockPlan.on_it(x, z):
			return plan.data.foot + plan.rock + KvRockPlan.height(x, z)
		if KvRockPlan.on_slab(x, z):
			return plan.data.foot + maxf(plan.rock, 0.0) * (KvRockPlan.HINGE - x) / KvRockPlan.SLAB.x
	var p := inside(x, z)
	if p.is_empty() or p.kind == "corner":
		return height(plan, x)
	return plan.data.foot + SHIP_UP if p.kind == "ship" else floor_of(plan, p)


## The shelters as KvShelters has them: [id, kind, holds, from x, to x, (x, −z) where people stand].
static func shelters() -> Array:
	return insides().filter(func(p: Dictionary) -> bool: return p.has("shelter")).map(func(p: Dictionary) -> Array:
		var s: Array = p.get("stand", [(p.x0 + p.x1) * 0.5, (p.z0 + p.z1) * 0.5])
		return [p.id, p.shelter[0], int(p.shelter[1]), float(p.x0), float(p.x1), Vector2(s[0], -s[1])])


static func _piece(plan: KvLanePlan, along_x: bool, at: float, a: float, b: float, y0: float, y1: float) -> void:
	if b - a < 0.01 or y1 - y0 < 0.01:
		return
	if along_x:
		plan.block("house wall", a, b, y0, y1, at, at + WALL)
	else:
		plan.block("house wall", at, at + WALL, y0, y1, a, b)


static func _corner(plan: KvLanePlan, c: Dictionary) -> void:
	var y := height(plan, c.x - 1.2) - 0.1
	var r := 1.2
	for side: String in ["-z", "+z", "-x", "+x"]:
		if side == c.open:
			continue
		match side:
			"-z": plan.block("tin wall", c.x - r, c.x + r, y, y + 2.3, c.z - r, c.z - r + 0.05)
			"+z": plan.block("tin wall", c.x - r, c.x + r, y, y + 2.3, c.z + r - 0.05, c.z + r)
			"-x": plan.block("tin wall", c.x - r, c.x - r + 0.05, y, y + 2.3, c.z - r, c.z + r)
			"+x": plan.block("tin wall", c.x + r - 0.05, c.x + r, y, y + 2.3, c.z - r, c.z + r)
	plan.block("tin cover", c.x - r - 0.2, c.x + r + 0.2, y + 2.3, y + 2.36, c.z - r - 0.2, c.z + r + 0.2)


static func _ship(plan: KvLanePlan, s: Dictionary) -> void:
	var y: float = plan.data.foot + SHIP_UP
	var t: Array = s.torn
	var hold: Dictionary = insides()[-1]
	_steps(plan, hold, hold.doors[0], y, 1.4)
	plan.block("hold floor", s.x0, -18.3, -1, y, s.z0 + 10, s.z1 - 10)
	plan.block("hull", s.x0, s.x0 + 0.3, -1, s.deck, s.z0, s.z1)
	plan.block("hull", s.x1 - 0.3, s.x1, -1, s.deck, s.z0, t[0])
	plan.block("hull", s.x1 - 0.3, s.x1, -1, s.deck, t[1], s.z1)
	plan.block("hull", s.x1 - 0.3, s.x1, y + 2.4, s.deck, t[0], t[1])
	plan.block("bow", s.x0, s.x1, -1, s.deck, s.z0, s.z0 + 10)
	plan.block("stern", s.x0, s.x1, -1, s.deck + 6.0, s.z1 - 10, s.z1)
	plan.block("deck", s.x0, s.x1, s.deck - 0.2, s.deck, s.z0 + 10, s.z1 - 10)
