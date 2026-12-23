class_name HeistBuilding
extends NavigationRegion3D
## A heist target built from its layout (DR-055 AC3, D-1088). The room graph is laid out on a 10 m grid: every door
## in the graph becomes a gap in a wall the two rooms really share (rooms with many doors get 2 or 3 cells), so what the
## server proved about the layout (DR-056) holds in the building. Entries get a door in an outside wall (sealed ones a
## steel shutter). The vault door and the staff door are steel blocks the rules open. Rooms have a ceiling, a light
## that fits the room (red in the vault, monitor blue in the security room) and a sign. Built from code, baked into a
## navigation mesh like the other maps.

const CELL := 10.0
const WALL_H := 4.0
const WALL_T := 0.3
const DOOR_W := 2.4                     ## commercial double doors: wide enough for a crew with bags
const DOOR_H := 2.5
const MAX_SEARCH := 40000

var layout: HeistLayout
var cells := {}                        ## room → Rect2i (in cells)
var door_units := {}                   ## "a-b" → [Vector2i cell of a, Vector2i side dir]
var exits := {}                        ## entry room → [Vector2i cell, Vector2i side dir]
var doors := {}                        ## "vault" | "staff" | "sealed_<room>" → StaticBody3D (null once open)
var palette: Greybox
var with_lights := true
var getaway_entry := -1                 ## the street door the getaway car waits by
var _batch: GreyboxBatch
var _owner := {}                       ## Vector2i cell → room
var _search := 0


## Lays the rooms out; false if no layout fits (never seen for the shipped templates; tests check every one).
func place(h: HeistLayout) -> bool:
	layout = h
	cells.clear()
	_owner.clear()
	_search = 0
	if not _dfs(_order(), 0):
		return false
	_choose_doors()
	return true


var _frame_xfs: Array[Transform3D] = []
var furniture := {}                     ## room → what stands in it (HeistRooms.plan, D-1593)


## Rooms are drawn furnished on every screen, Low included (the furniture collides, so it must be seen), and are plain
## boxes on servers.
func _dressed() -> bool:
	return DisplayServer.get_name() != "headless"


func build(h: HeistLayout, with_nav := true, lights := true) -> bool:
	with_lights = lights
	if not place(h):
		return false
	palette = Greybox.new(self)
	_batch = GreyboxBatch.new(self, palette)
	_batch.cell_size = 40.0
	_ground()
	furniture.clear()
	for r in cells:
		_room(r)
		furniture[r] = HeistRooms.plan(self, r)
		HeistRooms.add_solids(_batch, furniture[r])
	_batch.finish()
	NightKit.roofs(self, roofs())
	if _dressed():
		for r in cells:
			HeistRooms.dress(self, r, furniture[r])
		HeistFront.dress(self)
	_frames()
	if with_nav:
		_bake()          # before the locked doors: the map knows every doorway, the steel doors only block bodies
	_lock_doors()
	if with_lights:
		_lights()
	return true


# ---------------------------------------------------------------- placement

func _size_options(r: int) -> Array:
	var deg := layout.neighbours(r).size() + (1 if layout.entries.has(r) else 0)
	if r == layout.vault_room:
		return [Vector2i(1, 1), Vector2i(2, 1), Vector2i(1, 2)]
	if deg >= 6:
		return [Vector2i(3, 1), Vector2i(2, 2), Vector2i(1, 3), Vector2i(2, 1), Vector2i(1, 2)]
	if deg >= 5:
		return [Vector2i(2, 1), Vector2i(1, 2), Vector2i(3, 1), Vector2i(1, 3), Vector2i(2, 2)]
	if deg >= 3:
		return [Vector2i(1, 1), Vector2i(2, 1), Vector2i(1, 2), Vector2i(3, 1), Vector2i(1, 3)]
	return [Vector2i(1, 1), Vector2i(2, 1), Vector2i(1, 2)]


## Breadth-first from the first entry; busier rooms first so the hubs get placed early.
func _order() -> Array[int]:
	var out: Array[int] = [layout.entries[0]]
	var i := 0
	while i < out.size():
		var nb := layout.neighbours(out[i])
		nb.sort_custom(func(a: int, b: int) -> bool:
			var da := layout.neighbours(a).size()
			var db := layout.neighbours(b).size()
			return da > db if da != db else a < b)
		for x in nb:
			if not out.has(x):
				out.append(x)
		i += 1
	for r in layout.rooms.size():   # unreachable rooms (shouldn't happen) still get a place
		if not out.has(r):
			out.append(r)
	return out


static func _touch(a: Rect2i, b: Rect2i) -> bool:
	var ov_y := mini(a.end.y, b.end.y) - maxi(a.position.y, b.position.y)
	var ov_x := mini(a.end.x, b.end.x) - maxi(a.position.x, b.position.x)
	return ((a.end.x == b.position.x or b.end.x == a.position.x) and ov_y >= 1) or \
		((a.end.y == b.position.y or b.end.y == a.position.y) and ov_x >= 1)


func _free(rect: Rect2i) -> bool:
	for x in range(rect.position.x, rect.end.x):
		for y in range(rect.position.y, rect.end.y):
			if _owner.has(Vector2i(x, y)):
				return false
	return true


func _dfs(order: Array[int], k: int) -> bool:
	if k == order.size():
		return _entries_outside()
	_search += 1
	if _search > MAX_SEARCH:
		return false
	var r := _hub() if k == 0 else _next_room()
	var placed_nb: Array[int] = []
	for n in layout.neighbours(r):
		if cells.has(n):
			placed_nb.append(n)
	var cands: Array = []
	if k == 0:
		for s in _size_options(r):
			cands.append(Rect2i(Vector2i.ZERO, s))
	else:
		var seen := {}
		var anchor: Rect2i = cells[placed_nb[0]]
		for s in _size_options(r):
			for x in range(anchor.position.x - s.x, anchor.end.x + 1):
				for y in range(anchor.position.y - s.y, anchor.end.y + 1):
					var rect := Rect2i(Vector2i(x, y), s)
					if seen.has(rect) or not _free(rect):
						continue
					seen[rect] = true
					var ok := true
					for n in placed_nb:
						if not _touch(rect, cells[n]):
							ok = false
							break
					if ok:
						cands.append(rect)
		cands.sort_custom(func(a: Rect2i, b: Rect2i) -> bool:
			var sa := _bbox_with(a) + a.get_area() * 1000
			var sb := _bbox_with(b) + b.get_area() * 1000
			if sa != sb:
				return sa < sb
			return a.position.x < b.position.x if a.position.x != b.position.x else a.position.y < b.position.y)
	for rect in cands:
		_put(r, rect)
		if _still_possible() and _dfs(order, k + 1):
			return true
		_take(r, rect)
	return false


## The room with the most doors goes first: everything else is arranged around it.
func _hub() -> int:
	var best := 0
	for r in layout.rooms.size():
		if layout.neighbours(r).size() > layout.neighbours(best).size():
			best = r
	return best


## The unplaced room with the most placed neighbours (the most constrained), then the busiest, then the lowest id.
func _next_room() -> int:
	var best := -1
	var best_key := Vector2i(-1, -1)
	for r in layout.rooms.size():
		if cells.has(r):
			continue
		var placed := 0
		for n in layout.neighbours(r):
			if cells.has(n):
				placed += 1
		var key := Vector2i(placed, layout.neighbours(r).size())
		if placed > 0 and (key.x > best_key.x or (key.x == best_key.x and key.y > best_key.y)):
			best = r
			best_key = key
	return best


func _put(r: int, rect: Rect2i) -> void:
	cells[r] = rect
	for x in range(rect.position.x, rect.end.x):
		for y in range(rect.position.y, rect.end.y):
			_owner[Vector2i(x, y)] = r


func _take(r: int, rect: Rect2i) -> void:
	cells.erase(r)
	for x in range(rect.position.x, rect.end.x):
		for y in range(rect.position.y, rect.end.y):
			_owner.erase(Vector2i(x, y))


## Prune: a placed entry needs an empty cell beside it (its street door), and a placed room whose doors lead to
## rooms not placed yet needs empty cells beside it for them.
func _still_possible() -> bool:
	for r in cells:
		var waiting := 0
		for n in layout.neighbours(r):
			if not cells.has(n):
				waiting += 1
		if layout.entries.has(r):
			waiting += 1
		if waiting > 0 and _free_beside(r) == 0:
			return false
	return true


func _free_beside(r: int) -> int:
	var count := 0
	var rect: Rect2i = cells[r]
	for x in range(rect.position.x, rect.end.x):
		for y in range(rect.position.y, rect.end.y):
			for d in DIRS:
				if not _owner.has(Vector2i(x, y) + d):
					count += 1
	return count


func _touches_any(rect: Rect2i) -> bool:
	for r in cells:
		if _touch(rect, cells[r]):
			return true
	return false


func _bbox_with(rect: Rect2i) -> int:
	var b := rect
	for r in cells:
		b = b.merge(cells[r])
	return b.size.x * b.size.y * 10 + absi(b.size.x - b.size.y)


const DIRS := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]


## Every entry needs an outside wall for its door.
func _entries_outside() -> bool:
	for e in layout.entries:
		if _outside_units(e).is_empty():
			return false
	return true


func _outside_units(r: int) -> Array:
	var out := []
	var rect: Rect2i = cells[r]
	for x in range(rect.position.x, rect.end.x):
		for y in range(rect.position.y, rect.end.y):
			for d in DIRS:
				if not _owner.has(Vector2i(x, y) + d):
					out.append([Vector2i(x, y), d])
	return out


## One wall unit per graph door (the first shared one, so it's the same every time), one outside unit per entry.
func _choose_doors() -> void:
	door_units.clear()
	exits.clear()
	for e in layout.edges:
		var a: int = e[0]
		var b: int = e[1]
		var rect: Rect2i = cells[a]
		var found := false
		for x in range(rect.position.x, rect.end.x):
			for y in range(rect.position.y, rect.end.y):
				for d in DIRS:
					if not found and _owner.get(Vector2i(x, y) + d, -1) == b:
						door_units[HeistLayout.door_key(a, b)] = [Vector2i(x, y), d]
						found = true
	for e in layout.entries:
		var units := _outside_units(e)
		units.sort_custom(func(p: Array, q: Array) -> bool:   # prefer the street side (+Z), then the left
			return p[1].y > q[1].y if p[1].y != q[1].y else p[0].x < q[0].x)
		exits[e] = units[0]


# ---------------------------------------------------------------- where things are

func cell_center(c: Vector2i) -> Vector3:
	return Vector3((c.x + 0.5) * CELL, 0, (c.y + 0.5) * CELL)


func room_center(r: int) -> Vector3:
	var rect: Rect2i = cells[r]
	return Vector3((rect.position.x + rect.size.x * 0.5) * CELL, 0, (rect.position.y + rect.size.y * 0.5) * CELL)


## The room a point is in, or -1 outside.
func room_at(p: Vector3) -> int:
	return _owner.get(Vector2i(floori(p.x / CELL), floori(p.z / CELL)), -1)


## Every room with a roof, for the rain. A yard or a deck has the sky over it (D-1593).
func roofs() -> Array:
	var out := []
	for r in cells:
		if not HeistRooms.is_open(layout.rooms[r]):
			out.append({"c": room_center(r), "w": cells[r].size.x * CELL, "d": cells[r].size.y * CELL, "top": WALL_H + 0.3})
	return out


func is_indoors(p: Vector3) -> bool:
	return room_at(p) >= 0 and p.y < WALL_H


## The middle of the doorway between two rooms (on the floor).
func door_pos(a: int, b: int) -> Vector3:
	var u: Array = door_units.get(HeistLayout.door_key(a, b), [])
	if u.is_empty():
		return room_center(b)
	return cell_center(u[0]) + Vector3(u[1].x, 0, u[1].y) * CELL * 0.5


## Just outside an entry's street door.
func entry_outside(r: int) -> Vector3:
	var u: Array = exits[r]
	return cell_center(u[0]) + Vector3(u[1].x, 0, u[1].y) * (CELL * 0.5 + 2.5)


func entry_door(r: int) -> Vector3:
	var u: Array = exits[r]
	return cell_center(u[0]) + Vector3(u[1].x, 0, u[1].y) * CELL * 0.5


## Where a locked door ("vault", "staff", "sealed_<room>") stands, or Vector3.INF.
func lock_pos(id: String) -> Vector3:
	if id.begins_with("sealed_"):
		var e := int(id.trim_prefix("sealed_"))
		return entry_door(e) if exits.has(e) else Vector3.INF
	var key := layout.vault_door if id == "vault" else (layout.staff_door if id == "staff" else "")
	var u: Array = door_units.get(key, [])
	return Vector3.INF if u.is_empty() else cell_center(u[0]) + Vector3(u[1].x, 0, u[1].y) * CELL * 0.5


## Where the getaway car waits: a little way out from the street door the crew came in by (`getaway_entry`, set by
## the match), else the first open one.
func getaway_pos() -> Vector3:
	if exits.has(getaway_entry) and not layout.sealed.has(getaway_entry):
		var g: Array = exits[getaway_entry]
		return cell_center(g[0]) + Vector3(g[1].x, 0, g[1].y) * (CELL * 0.5 + 9.0)
	for e in layout.entries:
		if not layout.sealed.has(e) and exits.has(e):
			var u: Array = exits[e]
			return cell_center(u[0]) + Vector3(u[1].x, 0, u[1].y) * (CELL * 0.5 + 9.0)
	return Vector3.ZERO


## The safe inside the vault room and the staff locker (the disguise).
func safe_pos() -> Vector3:
	return room_center(layout.vault_room)


func locker_pos() -> Vector3:
	return room_center(layout.disguise) if layout.disguise >= 0 else Vector3.INF


func bounds() -> Rect2i:
	var b := Rect2i()
	var first := true
	for r in cells:
		b = cells[r] if first else b.merge(cells[r])
		first = false
	return b


func open_door(id: String) -> void:
	var d: StaticBody3D = doors.get(id)
	if d == null:
		return
	doors[id] = null
	d.get_parent().remove_child(d)
	d.queue_free()


func is_open(id: String) -> bool:
	return doors.get(id) == null


# ---------------------------------------------------------------- geometry

func _ground() -> void:
	var b := bounds()
	var c := Vector3((b.position.x + b.size.x * 0.5) * CELL, 0, (b.position.y + b.size.y * 0.5) * CELL)
	var size := Vector3(b.size.x * CELL + 60.0, 1.0, b.size.y * CELL + 60.0)
	_batch.box("ground", c + Vector3(0, -0.5, 0), size, (GreyboxBatch.HIDDEN if _dressed() and palette.realistic else "") + "road")   # drawn in tiles by HeistFront
	for side in [-1, 1]:   # a low fence around the lot keeps everyone on the map
		_batch.box("ground", c + Vector3(side * (size.x * 0.5 + 0.5), 2, 0), Vector3(1, 4, size.z), GreyboxBatch.HIDDEN + "wall")
		_batch.box("ground", c + Vector3(0, 2, side * (size.z * 0.5 + 0.5)), Vector3(size.x, 4, 1), GreyboxBatch.HIDDEN + "wall")
	# D-1432: drawn as precast bays with wire on top, facing in, in one MultiMesh.
	var xfs: Array[Transform3D] = []
	for side in 4:
		var basis := Basis(Vector3.UP, side * PI * 0.5)
		var l := size.x if side % 2 == 0 else size.z
		var half_other := size.z * 0.5 if side % 2 == 0 else size.x * 0.5
		var n := ceili(l / 5.0)
		var bay := l / n
		for i in n:
			xfs.append(Transform3D(basis.scaled(Vector3(bay / 5.0, 4.0 / 6.0, 1)), c + basis * Vector3(-l * 0.5 + (i + 0.5) * bay, 0, -half_other - 0.5)))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = BuildingParts.unit_mesh("perimeter_wall")
	mm.instance_count = xfs.size()
	for i in xfs.size():
		mm.set_instance_transform(i, xfs[i])
	var mi := MultiMeshInstance3D.new()
	mi.name = "LotWall"
	mi.multimesh = mm
	add_child(mi)


func _room_material(r: int) -> String:
	if r == layout.vault_room:
		return "safe"
	return "plaster"


func _room(r: int) -> void:
	var rect: Rect2i = cells[r]
	var c := room_center(r)
	var size := Vector3(rect.size.x * CELL, 0.2, rect.size.y * CELL)
	_batch.box("floor", c + Vector3(0, 0.1, 0), size, (GreyboxBatch.HIDDEN if _dressed() else "") + ("safe" if r == layout.vault_room else "tile"))
	var open := _dressed() and HeistRooms.is_open(layout.rooms[r])   # a yard or a deck has the sky over it (D-1593)
	_batch.box("roof", c + Vector3(0, WALL_H + 0.15, 0), size + Vector3(0, 0.1, 0), (GreyboxBatch.HIDDEN if open else "") + "wall")
	for x in range(rect.position.x, rect.end.x):
		for y in range(rect.position.y, rect.end.y):
			var cell := Vector2i(x, y)
			for d in DIRS:
				var other: int = _owner.get(cell + d, -1)
				if other == r:
					continue
				if other >= 0 and other < r:
					continue   # shared walls are built once, from the lower room
				var gap := false
				if other >= 0:
					var u: Array = door_units.get(HeistLayout.door_key(r, other), [])
					gap = not u.is_empty() and _same_unit(u, cell, d, r)
				else:
					var ex: Array = exits.get(r, [])
					gap = not ex.is_empty() and ex[0] == cell and ex[1] == d
				_wall(cell, d, gap, "tower" if other < 0 else _room_material(r))   # outside: the block facade


## The door unit [cell, dir] is stored from room a's side; this checks it from either side.
func _same_unit(u: Array, cell: Vector2i, d: Vector2i, _r: int) -> bool:
	return (u[0] == cell and u[1] == d) or (u[0] == cell + d and u[1] == -d)


func _wall(cell: Vector2i, d: Vector2i, gap: bool, mat: String) -> void:
	var mid := cell_center(cell) + Vector3(d.x, 0, d.y) * CELL * 0.5
	var along := Vector3(absf(d.y), 0, absf(d.x))       # the wall runs across the direction
	var thick := Vector3(absf(d.x), 0, absf(d.y)) * WALL_T
	if not gap:
		_batch.box("walls", mid + Vector3(0, WALL_H * 0.5, 0), along * CELL + thick + Vector3(0, WALL_H, 0), mat)
		return
	var piece := (CELL - DOOR_W) * 0.5
	for s in [-1.0, 1.0]:
		_batch.box("walls", mid + along * s * (DOOR_W * 0.5 + piece * 0.5) + Vector3(0, WALL_H * 0.5, 0),
			along * piece + thick + Vector3(0, WALL_H, 0), mat)
	_batch.box("walls", mid + Vector3(0, DOOR_H + (WALL_H - DOOR_H) * 0.5, 0), along * DOOR_W + thick + Vector3(0, WALL_H - DOOR_H, 0), mat)
	_frame_xfs.append(Transform3D(Basis(Vector3.UP, 0.0 if along.x > 0.5 else PI * 0.5), mid))


## Pressed-steel frames in every doorway, one MultiMesh (D-1431).
func _frames() -> void:
	if _frame_xfs.is_empty():
		return
	var k := PartKit.new(false)
	PrisonParts.door_frame(k, DOOR_W, DOOR_H, WALL_T)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = k.mesh()
	mm.instance_count = _frame_xfs.size()
	for i in _frame_xfs.size():
		mm.set_instance_transform(i, _frame_xfs[i])
	var mi := MultiMeshInstance3D.new()
	mi.name = "DoorFrames"
	mi.multimesh = mm
	add_child(mi)


func _door_block(node_name: String, at: Vector3, d: Vector2i) -> StaticBody3D:
	var along := Vector3(absf(d.y), 0, absf(d.x))
	var thick := Vector3(absf(d.x), 0, absf(d.y)) * 0.5
	var body := palette.box(node_name, at + Vector3(0, DOOR_H * 0.5, 0), along * DOOR_W + thick + Vector3(0, DOOR_H, 0), "safe")
	_door_look(body, node_name, 0.0 if d.x == 0 else PI * 0.5)
	return body


## The door's look rides on its block, so it goes when the block is removed (D-1412): the round vault door, steel
## staff doors, or a locked roller shutter over a sealed exit.
func _door_look(body: StaticBody3D, node_name: String, yaw: float) -> void:
	for c in body.get_children():
		if c is MeshInstance3D:
			c.visible = false
	var n := Node3D.new()
	n.name = "Look"
	n.position = Vector3(0, -DOOR_H * 0.5, 0)
	n.rotation.y = yaw
	body.add_child(n)
	var key := "heist_door_vault" if node_name == "VaultDoor" else ("heist_door_staff" if node_name == "StaffDoor" else "heist_door_shutter")
	var k := PartKit.new()
	if not PartKit.cached(key):
		if key == "heist_door_vault":
			k.push(Transform3D(Basis.from_scale(Vector3(0.82, 0.82, 0.55)), Vector3.ZERO))   # the bank's door, sized to this opening
			BankParts.vault_door(k, DOOR_W / 0.82, DOOR_H / 0.82)
			k.pop()
			HeistModeParts.vault_back(k, DOOR_W, DOOR_H)
		elif key == "heist_door_staff":
			HeistModeParts.security_doors(k, DOOR_W, DOOR_H)
		else:
			HeistModeParts.closed_shutter(k, DOOR_W, DOOR_H)
	k.commit(n, "Look", 60.0, key)


func _lock_doors() -> void:
	doors.clear()
	for id in ["vault", "staff"]:
		var key := layout.vault_door if id == "vault" else layout.staff_door
		var u: Array = door_units.get(key, [])
		if key != "" and not u.is_empty():
			var mid := cell_center(u[0]) + Vector3(u[1].x, 0, u[1].y) * CELL * 0.5
			doors[id] = _door_block(id.capitalize() + "Door", mid, u[1])
	for e in layout.sealed:
		if exits.has(e):
			doors["sealed_%d" % e] = _door_block("Shutter%d" % e, entry_door(e), exits[e][1])


## A ceiling light over every cell of a room, in the colour of its lamps (D-1593: the vault is lit cold white, not red).
func _lights() -> void:
	for r in cells:
		var st := HeistRooms.style(layout.rooms[r])
		var rect: Rect2i = cells[r]
		for x in rect.size.x:
			for y in rect.size.y:
				var at := cell_center(rect.position + Vector2i(x, y)) + Vector3(0, WALL_H - 0.9, 0)
				var l := OmniLight3D.new()
				l.light_color = Color(st.light)
				l.light_energy = 2.1 if st.ceil != "open" else 1.5
				l.omni_range = CELL * 0.9
				l.light_cull_mask = 0xFFFFF & ~HeistRooms.ROOM_LAYERS | HeistRooms.room_layer(r)
				l.position = at
				add_child(l)
		if not _dressed():
			var panel := BoxMesh.new()
			panel.size = Vector3(2.4, 0.06, 0.45)
			NightKit.mesh(self, panel, NightKit.glow_mat(Color(st.light), 2.2), room_center(r) + Vector3(0, WALL_H - 0.05, 0))
	for e in layout.entries:
		var lamp_at := entry_outside(e) + Vector3(0, 0, 0)
		var lamp := NightKit.street_lamp(self, lamp_at + Vector3(absf(exits[e][1].y), 0, absf(exits[e][1].x)) * 3.4, Color(1.0, 0.78, 0.5), 5.0, 1.0)
		(lamp.light as Light3D).light_cull_mask = 0xFFFFF & ~HeistRooms.ROOM_LAYERS   # not through the walls


func _bake() -> void:
	var nm := NavigationMesh.new()
	nm.cell_size = 0.5                      # the project's navigation map cell (2.4 m doorways stay open for a 0.5 m agent)
	nm.cell_height = 0.25
	nm.agent_radius = 0.5
	nm.agent_height = 2.0
	nm.agent_max_climb = 0.5
	nm.agent_max_slope = 46.0
	nm.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	navigation_mesh = nm
	bake_navigation_mesh(false)
