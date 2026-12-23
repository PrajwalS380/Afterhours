class_name HeistRooms
extends RefCounted
## Furnishes a heist target room by room (D-1593). A room's name says what it is, so it gets that room's floor, walls,
## ceiling, light and furniture: a teller hall has counters and rope queues, a galley has a kitchen line, a gallery
## has pictures. `plan` only decides where things stand (the same on the server and on every phone, from the layout's
## seed) and is what collides; `dress` draws it and is skipped on servers. Doorways, the walk from each door to the
## room's middle, the middle itself and the keycard desk's spot stay clear.

const WALL_IN := 0.15                       ## half a wall
const DOOR_CLEAR := Vector2(1.45, 1.9)      ## half-width and depth kept free inside a doorway

## Furniture: id → [width along the wall, depth, height, wood?]. Height 0 = hangs on the wall or is too small to bump into.
const SIZES := {
	"atm": [0.85, 0.7, 1.9, false], "sofa": [1.75, 0.85, 0.75, true], "palm": [0.6, 0.6, 0.55, false], "cooler": [0.45, 0.4, 1.3, false],
	"filing": [1.45, 0.6, 1.4, false], "racks": [1.9, 0.9, 2.1, false], "monitors": [2.85, 1.0, 2.2, true], "jewels": [1.55, 0.7, 1.1, true],
	"statue": [0.95, 0.95, 2.0, false], "gems": [1.85, 0.8, 0.95, true], "easel": [1.95, 0.95, 0.9, true], "air": [1.45, 0.8, 1.35, false],
	"bunks": [2.05, 0.95, 1.8, false], "helm": [2.65, 0.85, 1.3, false], "engine": [2.6, 1.15, 1.5, false], "bench": [1.65, 0.5, 0.5, true],
	"lifeboat": [3.5, 1.45, 1.8, false], "winch": [1.55, 1.1, 0.85, false], "drums": [1.3, 1.3, 0.9, false], "exec": [1.9, 1.7, 0.8, true],
	"teller": [6.0, 2.3, 1.1, true], "counter": [2.85, 0.85, 1.06, true], "deposit": [3.6, 0.45, 3.0, false], "cash_cart": [2.55, 1.05, 1.0, false],
	"bookcase": [1.65, 0.4, 2.0, true], "locker": [0.95, 0.62, 2.0, false], "kitchen": [6.0, 0.85, 0.9, false], "work": [4.95, 0.75, 0.9, true],
	"shelf": [1.85, 0.55, 2.4, false], "racking": [7.7, 0.95, 3.2, false], "desk": [1.45, 0.75, 0.9, true], "crate": [1.2, 1.0, 1.0, true],
	"cartons": [1.3, 1.2, 1.5, true], "sacks": [1.3, 1.2, 1.2, true], "tarp": [1.7, 1.3, 1.4, true], "clothes": [1.9, 0.65, 1.6, false],
	"machine": [1.5, 1.1, 1.5, false], "mess": [3.25, 1.9, 0.75, false], "guns": [2.05, 0.35, 2.2, true], "medicine": [0.95, 0.5, 1.8, false],
	"rope": [1.75, 0.35, 0.0, false], "ladder": [0.6, 0.3, 0.0, false], "lift": [2.4, 0.12, 0.0, false], "cold_door": [1.9, 0.15, 0.0, false],
	"painting": [1.9, 0.08, 0.0, false], "small_painting": [1.0, 0.08, 0.0, false], "notices": [1.55, 0.06, 0.0, false], "extinguisher": [0.35, 0.2, 0.0, false],
	"porthole": [0.8, 0.1, 0.0, false],
}

## Room looks: floor [shader kind, colour], wall colour, "lined" for the bank's marble and panels, ceiling ("tiles",
## "steel", "open" = no roof is drawn), light colour, then the furniture in order of importance: `wall` against the
## walls, `isle` standing free. "a|b" = b if a doesn't fit.
const OFFICE := {"floor": [1, "6c747b"], "wall": "9c9a8c", "ceil": "tiles", "light": "ffe9cc"}
const SERVICE := {"floor": [4, "5d605e"], "wall": "7f867f", "band": "35504a", "ceil": "steel", "light": "e8f0f0"}
const GRAND := {"floor": [0, "8a7f6c"], "wall": "a89b80", "lined": true, "ceil": "tiles", "light": "ffe2b8"}
const SHIP := {"floor": [3, "3c4744"], "wall": "a3a89e", "band": "3a5560", "ceil": "steel", "light": "ffe6c4"}
const DECK := {"floor": [3, "35443f"], "wall": "a3a89e", "band": "3a5560", "ceil": "open", "light": "ffc98a"}
const YARD := {"floor": [4, "4c4d4b"], "wall": "77766e", "ceil": "open", "light": "ffb469"}
const STYLES := {
	# the bank
	"street_door": [GRAND, ["atm", "atm", "notices", "palm", "bench", "painting", "extinguisher"], []],
	"lobby": [GRAND, ["counter", "sofa", "sofa", "palm", "painting", "cooler", "palm", "notices", "extinguisher"], ["rope"]],
	"teller_hall": [GRAND, ["teller|counter", "sofa", "palm", "painting", "palm", "extinguisher"], ["rope", "rope", "rope"]],
	"manager_office": [GRAND, ["exec", "bookcase", "bookcase", "sofa", "filing", "painting", "palm", "small_painting"], []],
	"staff_room": [OFFICE, ["kitchen|cooler", "locker", "locker", "sofa", "notices", "cooler", "filing", "extinguisher"], ["mess"]],
	"security_room": [OFFICE, ["monitors", "racks", "guns", "filing", "locker", "notices", "cooler"], []],
	"corridor": [OFFICE, ["bench", "palm", "painting", "extinguisher", "bench", "notices", "small_painting", "cooler", "palm", "filing", "small_painting"], []],
	"antechamber": [GRAND, ["desk", "bench", "palm", "filing", "painting", "extinguisher"], ["rope"]],
	"vault": [{"floor": [4, "4a4e52"], "wall": "6f767b", "ceil": "steel", "light": "e6f1ff"}, ["deposit", "deposit", "deposit", "cash_cart", "shelf", "deposit"], ["cash_cart"]],
	"roof_hatch": [SERVICE, ["ladder", "air", "air", "crate", "drums", "extinguisher"], []],
	"server_room": [{"floor": [6, "6d7478"], "wall": "8d9496", "ceil": "tiles", "light": "cfe6ff"}, ["racks", "racks", "racks", "air", "desk", "racks", "extinguisher"], []],
	# the depot
	"loading_dock": [SERVICE, ["lift", "cartons", "sacks", "cartons", "tarp", "drums", "extinguisher", "notices"], ["cartons"]],
	"yard": [YARD, ["tarp", "drums", "crate", "crate", "sacks", "tarp", "drums"], ["tarp", "crate", "drums"]],
	"office": [OFFICE, ["desk", "filing", "bookcase", "desk", "cooler", "notices", "palm", "small_painting"], ["desk"]],
	"storage_a": [SERVICE, ["racking|shelf", "shelf", "cartons", "shelf", "cartons", "sacks", "shelf", "extinguisher"], ["cartons", "sacks"]],
	"storage_b": [SERVICE, ["racking|shelf", "shelf", "tarp", "shelf", "crate", "drums", "shelf", "extinguisher"], ["crate", "tarp"]],
	"guard_hut": [OFFICE, ["monitors|desk", "locker", "locker", "guns", "bench", "cooler", "notices"], []],
	"locker_room": [SERVICE, ["locker", "locker", "locker", "locker", "bench", "locker", "locker", "medicine", "notices"], ["bench", "bench"]],
	"cold_room": [{"floor": [4, "7d8486"], "wall": "b2b8b8", "ceil": "steel", "light": "d8ecff"}, ["cold_door", "shelf", "shelf", "shelf", "cartons", "sacks", "cartons"], ["cartons"]],
	"strong_room": [{"floor": [4, "4a4e52"], "wall": "6f767b", "ceil": "steel", "light": "e6f1ff"}, ["deposit", "shelf", "cash_cart", "deposit", "shelf", "crate"], ["cash_cart"]],
	"side_gate": [YARD, ["drums", "crate", "tarp", "crate", "notices"], []],
	# the jeweller
	"front": [GRAND, ["sofa", "jewels", "palm", "painting", "palm", "small_painting"], ["rope"]],
	"showroom": [GRAND, ["jewels", "jewels", "jewels", "counter", "painting", "jewels", "palm", "sofa", "small_painting"], ["jewels", "jewels", "jewels"]],
	"gem_lab": [{"floor": [6, "7f8482"], "wall": "a7aca8", "ceil": "tiles", "light": "eaf4ff"}, ["gems", "gems", "machine", "shelf", "gems", "filing", "cooler", "extinguisher"], ["gems"]],
	"back_office": [OFFICE, ["desk", "filing", "bookcase", "desk", "cooler", "notices", "filing"], ["desk"]],
	"cloakroom": [OFFICE, ["clothes", "clothes", "clothes", "bench", "locker", "locker", "painting"], ["bench"]],
	"cctv_room": [OFFICE, ["monitors", "racks", "desk", "filing", "locker", "notices"], []],
	"strong_gate": [GRAND, ["desk", "bench", "filing", "painting", "extinguisher"], ["rope"]],
	"service_lift": [SERVICE, ["lift", "cartons", "crate", "air", "shelf", "extinguisher"], []],
	# the ship
	"gangway": [DECK, ["winch", "crate", "tarp", "extinguisher"], []],
	"deck": [DECK, ["winch", "crate", "tarp", "lifeboat", "crate", "drums", "winch"], ["crate", "tarp"]],
	"bridge": [SHIP, ["helm", "racks", "desk", "porthole", "porthole", "filing", "porthole", "notices"], []],
	"crew_quarters": [SHIP, ["bunks", "bunks", "bunks", "locker", "locker", "bunks", "porthole", "porthole", "notices"], ["mess"]],
	"galley": [SHIP, ["kitchen|cooler", "shelf", "sacks", "cold_door", "porthole", "shelf", "extinguisher"], ["mess"]],
	"cargo_hold": [SHIP, ["cartons", "crate", "tarp", "sacks", "crate", "cartons", "drums", "tarp"], ["cartons", "crate", "tarp"]],
	"engine_room": [SHIP, ["engine", "engine", "air", "work|machine", "drums", "extinguisher"], ["engine"]],
	"captain_cabin": [{"floor": [2, "57432e"], "wall": "8f8468", "ceil": "steel", "light": "ffd9a6"}, ["exec", "bookcase", "sofa", "bookcase", "porthole", "painting", "porthole", "palm"], []],
	"ship_safe": [{"floor": [3, "3f474c"], "wall": "78828a", "ceil": "steel", "light": "e6f1ff"}, ["deposit", "shelf", "cash_cart", "crate", "deposit"], []],
	"lifeboat": [DECK, ["lifeboat", "crate", "winch", "extinguisher"], []],
	# the museum
	"main_hall": [GRAND, ["statue", "statue", "bench", "painting", "painting", "palm", "statue", "bench", "painting"], ["statue", "statue"]],
	"gallery_east": [{"floor": [2, "5c4630"], "wall": "4a5a55", "ceil": "tiles", "light": "ffdfb4"}, ["painting", "painting", "painting", "statue", "painting", "bench", "statue", "small_painting", "small_painting"], ["bench", "bench"]],
	"gallery_west": [{"floor": [2, "5c4630"], "wall": "48536a", "ceil": "tiles", "light": "ffdfb4"}, ["painting", "painting", "statue", "painting", "jewels", "statue", "painting", "bench", "small_painting"], ["jewels", "bench"]],
	"archive": [OFFICE, ["bookcase", "bookcase", "filing", "bookcase", "filing", "bookcase", "shelf", "desk", "bookcase"], ["desk"]],
	"control_room": [OFFICE, ["monitors", "racks", "racks", "desk", "filing", "notices", "cooler"], []],
	"restoration_lab": [{"floor": [6, "7f8482"], "wall": "a7aca8", "ceil": "tiles", "light": "f2f4ff"}, ["easel", "easel", "shelf", "statue", "filing", "gems", "extinguisher"], ["easel"]],
	"exhibit_gate": [GRAND, ["desk", "statue", "bench", "painting", "extinguisher"], ["rope"]],
	"skylight": [SERVICE, ["ladder", "air", "crate", "tarp", "shelf", "extinguisher"], []],
}

## Each room's own mesh sits on a render layer that only its own lamps light (D-1593): a phone lights a mesh with at
## most 8 lamps, so the neighbours' lamps pushed a room's own out, and light came through the walls.
const ROOM_LAYERS := 0xFF << 9

static var _parts := {}                     ## furniture meshes already built this run


static func room_layer(r: int) -> int:
	return 1 << (9 + r % 8)


static func style(room_name: String) -> Dictionary:
	var s: Array = STYLES.get(room_name, STYLES["corridor"])
	var out: Dictionary = (s[0] as Dictionary).duplicate()
	out["wall_items"] = s[1]
	out["isle_items"] = s[2]
	return out


static func is_open(room_name: String) -> bool:
	return style(room_name).ceil == "open"


## The doorways of room `r`: [{at (on the wall's middle line), dir (outward), other (room, or -1 for the street)}].
static func doors_of(b: HeistBuilding, r: int) -> Array:
	var out := []
	for key: String in b.door_units:
		var ids := key.split("-")
		if int(ids[0]) != r and int(ids[1]) != r:
			continue
		var u: Array = b.door_units[key]
		var dir: Vector2i = u[1]
		if b.room_at(b.cell_center(u[0])) != r:
			dir = -dir
		out.append({"at": b.cell_center(u[0]) + Vector3(u[1].x, 0, u[1].y) * HeistBuilding.CELL * 0.5, "dir": dir,
			"other": int(ids[1]) if int(ids[0]) == r else int(ids[0])})
	if b.exits.has(r):
		out.append({"at": b.entry_door(r), "dir": b.exits[r][1], "other": -1})
	return out


## Where everything in room `r` stands: [{id, xf (floor middle of its footprint, +z into the room), size, seed}].
static func plan(b: HeistBuilding, r: int) -> Array:
	var st := style(b.layout.rooms[r])
	var rect: Rect2i = b.cells[r]
	var c := b.room_center(r)
	var half := Vector2(rect.size.x, rect.size.y) * HeistBuilding.CELL * 0.5 - Vector2.ONE * WALL_IN
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([b.layout.seed_value, b.layout.template, r])
	var clear: Array[Rect2] = [Rect2(1.2, 1.4, 1.6, 1.2)]        # the keycard desk
	var hung: Array[Rect2] = []
	var paths: Array[Vector2] = []
	for d in doors_of(b, r):
		var at := Vector2(d.at.x - c.x, d.at.z - c.z)
		var inward := -Vector2(d.dir)
		var side := Vector2(absf(inward.y), absf(inward.x))
		var a := at - side * DOOR_CLEAR.x
		clear.append(Rect2(a, side * DOOR_CLEAR.x * 2.0 + inward * DOOR_CLEAR.y).abs())
		hung.append(Rect2(a, side * DOOR_CLEAR.x * 2.0 + inward * 0.5).abs())
		for i in 40:
			paths.append(at.lerp(Vector2.ZERO, i / 39.0))
	var out := []
	var walls := [[Vector2(0, 1), half.y, half.x], [Vector2(0, -1), half.y, half.x], [Vector2(1, 0), half.x, half.y], [Vector2(-1, 0), half.x, half.y]]
	for want: String in st.wall_items:
		for id in want.split("|"):
			var s: Array = SIZES[id]
			var spots := []
			for w in 4:                                          # every half metre of every wall
				var free: float = walls[w][2] - s[0] * 0.5 - 0.06
				var n := int(free * 4.0)
				for i in range(-n, n + 1):
					spots.append([w, i * 0.25])
			_shuffle(spots, rng)
			var done := false
			for sp in spots:
				var inward: Vector2 = -(walls[sp[0]][0] as Vector2)
				var along := Vector2(absf(inward.y), absf(inward.x))
				var mid: Vector2 = -inward * (walls[sp[0]][1] - s[1] * 0.5 - 0.03) + along * sp[1]
				var foot := Rect2(mid - (along * s[0] + inward.abs() * s[1]) * 0.5, along * s[0] + inward.abs() * s[1])
				if (s[2] > 0.0 or s[1] > 0.25) and _hits(foot.grow(0.05), clear):
					continue
				if (s[2] == 0.0 or s[2] > 1.15) and _hits(foot.grow(0.12), hung):
					continue
				if s[2] > 0.0:
					clear.append(foot)
				if s[2] == 0.0 or s[2] > 1.15:
					hung.append(foot)
				out.append({"id": id, "xf": Transform3D(Basis(Vector3.UP, atan2(inward.x, inward.y)), c + Vector3(mid.x, 0, mid.y)), "size": s, "seed": rng.randi() % 7})
				done = true
				break
			if done:
				break
	for id: String in st.isle_items:
		var s: Array = SIZES[id]
		for t in 60:
			var turned := rng.randf() < 0.5
			var sz := Vector2(s[1], s[0]) if turned else Vector2(s[0], s[1])
			var room := half - sz * 0.5 - Vector2.ONE * 1.0
			if room.x <= 0.0 or room.y <= 0.0:
				continue
			var mid := Vector2(snappedf(rng.randf_range(-room.x, room.x), 0.25), snappedf(rng.randf_range(-room.y, room.y), 0.25))
			var foot := Rect2(mid - sz * 0.5, sz)
			if _hits(foot.grow(0.9), clear) or foot.grow(2.1).has_point(Vector2.ZERO):
				continue
			var blocked := false
			for p in paths:
				if foot.grow(1.15).has_point(p):
					blocked = true
					break
			if blocked:
				continue
			clear.append(foot)
			out.append({"id": id, "xf": Transform3D(Basis(Vector3.UP, PI * 0.5 if turned else 0.0), c + Vector3(mid.x, 0, mid.y)), "size": s, "seed": rng.randi() % 7})
			break
	return out


static func _hits(foot: Rect2, others: Array[Rect2]) -> bool:
	for o in others:
		if o.intersects(foot):
			return true
	return false


static func _shuffle(a: Array, rng: RandomNumberGenerator) -> void:
	for i in range(a.size() - 1, 0, -1):
		var j := rng.randi() % (i + 1)
		var t = a[i]
		a[i] = a[j]
		a[j] = t


## The boxes that collide, into the building's batch.
static func add_solids(batch: GreyboxBatch, items: Array) -> void:
	for it in items:
		var s: Array = it.size
		if s[2] <= 0.0:
			continue
		var xf: Transform3D = it.xf
		var size := Vector3(s[0] - 0.08, s[2], s[1] - 0.08)
		var at := Vector3(0, s[2] * 0.5, 0)
		if it.id == "teller":                                    # the counter; the clerks' side stays open
			size = Vector3(6.0, 1.1, 1.0)
			at = Vector3(0, 0.55, 0.65)
		if absf(xf.basis.z.x) > 0.5:
			size = Vector3(size.z, size.y, size.x)
		batch.box("furniture", xf * at + Vector3(0, 0.2, 0), size, GreyboxBatch.HIDDEN + ("crate" if s[3] else "safe"))


# ---------------------------------------------------------------- looks

## Draws room `r`: floor, walls, ceiling and furniture as one mesh, and a plate over every door naming the room beyond.
static func dress(b: HeistBuilding, r: int, items: Array) -> void:
	var st := style(b.layout.rooms[r])
	var rect: Rect2i = b.cells[r]
	var c := b.room_center(r)
	var full := Vector2(rect.size.x, rect.size.y) * HeistBuilding.CELL
	var tools := {}
	var mats := {}
	var doors := doors_of(b, r)
	var shell := PartKit.new(false)
	_walls(shell, st, full, doors, c)
	_ceiling(shell, st, rect)
	_take(shell.mesh(), Transform3D(), tools, mats)
	var floor_mesh := PlaneMesh.new()
	floor_mesh.size = full
	_take_mesh("floor", floor_mesh, 0, Transform3D(Basis(), Vector3(0, 0.205, 0)), indoor(st.floor[0], Color(st.floor[1])), tools, mats)
	for it in items:
		var xf := Transform3D(Basis(), -c + Vector3(0, 0.2, 0)) * (it.xf as Transform3D)
		if st.get("lined", false) and it.size[2] == 0.0 and it.id != "rope":
			xf = xf.translated_local(Vector3(0, 0, 0.055))       # hangs clear of the pilasters
		var part := _part(it.id, it.seed)
		_take(part, xf, tools, mats)
	var extra := PartKit.new(false)
	extra.main_words = true
	_decorate(extra, b.layout.rooms[r], st, full, doors, c, items, hash([b.layout.seed_value, r]), tools, mats)
	_take(extra.mesh(), Transform3D(), tools, mats)
	var am := ArrayMesh.new()
	for key: String in tools:
		var s: SurfaceTool = tools[key]
		s.commit(am)
		am.surface_set_material(am.get_surface_count() - 1, mats[key])
	var mi := MeshInstance3D.new()
	mi.name = "Room%d" % r
	mi.mesh = am
	mi.position = c
	mi.visibility_range_end = 45.0
	mi.layers = room_layer(r)
	if not is_open(b.layout.rooms[r]):                           # no moonlight in there to cast shadows with
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b.add_child(mi)
	for d in doors:
		_plate(b, d, c)


## What hangs between the furniture, lies on the floor and sits under the ceiling (HeistDressing, C-15).
static func _decorate(k: PartKit, room: String, st: Dictionary, full: Vector2, doors: Array, c: Vector3, items: Array, seed_v: int, tools: Dictionary, mats: Dictionary) -> void:
	var d: Array = HeistDressing.ROOMS.get(room, HeistDressing.ROOMS["corridor"])
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	var glow: String = "lamp" + st.light
	if not _parts.has(glow):
		_parts[glow] = NightKit.glow_mat(Color(st.light), 2.2)
	k.custom_mats[glow] = _parts[glow]
	var ways := []
	for w in 4:
		var out: Vector2i = HeistBuilding.DIRS[w]
		var inward := Vector3(-out.x, 0, -out.y)
		var dist := (full.x if out.x != 0 else full.y) * 0.5 - WALL_IN
		var l := (full.y if out.x != 0 else full.x) - WALL_IN * 2.0
		var xf := Transform3D(Basis(Vector3.UP, atan2(inward.x, inward.z)), -inward * dist)
		var busy := []
		for door in doors:
			if door.dir == out:
				var at: Vector3 = xf.affine_inverse() * (door.at - c)
				busy.append([at.x - 1.4, at.x + 1.4, 3.2])
				ways.append([xf * Vector3(at.x, 0, 0), inward])
		for it in items:
			var at: Vector3 = xf.affine_inverse() * ((it.xf as Transform3D).origin - c)
			var turned := absf((xf.basis.inverse() * (it.xf as Transform3D).basis).x.x) < 0.5
			var wide: float = it.size[1] if turned else it.size[0]
			var deep: float = it.size[0] if turned else it.size[1]
			if at.z - deep * 0.5 < 0.45:
				var top: float = it.size[2]
				if top == 0.0:
					top = 0.0 if it.id == "rope" else 4.0
				busy.append([at.x - wide * 0.5, at.x + wide * 0.5, 4.0 if it.id in ["air", "racking", "palm"] else top])
		for p in HeistDressing.hang(d[0], l, busy, rng):
			var at := xf * Transform3D(Basis(), Vector3(p.x, 0.2, 0.06 if st.get("lined", false) else 0.013))
			_take(_wall_part(p.id, rng.randi() % 6, glow), at, tools, mats)
	k.push(Transform3D(Basis(), Vector3(0, 0.205, 0)))
	HeistDressing.on_floor(k, d[1], full - Vector2.ONE * WALL_IN * 2.0, ways, rng.randi() % 7)
	k.pop()
	HeistDressing.on_ceiling(k, d[2], full, HeistBuilding.WALL_H, glow, rng.randi() % 7)


## A wall piece, built once and used by every room that hangs it.
static func _wall_part(id: String, v: int, glow: String) -> ArrayMesh:
	v = v if id in ["number", "poster"] else v % 3 if id in ["window", "drape", "canvas", "bills", "coats"] else 0
	var key := "wall_%s#%d%s" % [id, v, glow if id in ["window", "sconce", "cage", "bunklamp"] else ""]
	if not _parts.has(key):
		var k := PartKit.new(false)
		k.main_words = true
		k.custom_mats[glow] = _parts[glow]
		HeistDressing.wall_piece(k, id, v, glow)
		_parts[key] = k.mesh()
	return _parts[key]


static func _take(m: ArrayMesh, xf: Transform3D, tools: Dictionary, mats: Dictionary) -> void:
	if m == null:
		return
	for i in m.get_surface_count():
		_take_mesh(m.surface_get_name(i), m, i, xf, m.surface_get_material(i), tools, mats)


static func _take_mesh(key: String, m: Mesh, surface: int, xf: Transform3D, mat: Material, tools: Dictionary, mats: Dictionary) -> void:
	if not tools.has(key):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		tools[key] = st
		mats[key] = mat
	(tools[key] as SurfaceTool).append_from(m, surface, xf)


## A dry indoor surface (indoor_floor.gdshader), shared by every room that uses the same one.
static func indoor(kind: int, color: Color) -> ShaderMaterial:
	var key := "indoor%d%s" % [kind, color.to_html()]
	if not _parts.has(key):
		var m := ShaderMaterial.new()
		m.shader = preload("res://game/art/shaders/indoor_floor.gdshader")
		m.set_shader_parameter("kind", kind)
		m.set_shader_parameter("color", color)
		m.set_shader_parameter("grain_noise", NightKit.noise(0.05, 256))
		_parts[key] = m
	return _parts[key]


static func _paint(color: Color, clean: bool) -> ShaderMaterial:
	var key := "paint%s%s" % [color.to_html(), clean]
	if not _parts.has(key):
		var m := NightKit.plaster(color, 0.2, -1.0 if clean else 0.0)
		m.set_shader_parameter("room_h", 40.0 if clean else HeistBuilding.WALL_H - 0.2)   # damp under the ceiling only in the rough rooms
		_parts[key] = m
	return _parts[key]


## The inside faces of the four walls with their doorways cut out: paint (with a darker band below in service rooms)
## or the bank's marble and panels, a skirting board, a cornice.
static func _walls(k: PartKit, st: Dictionary, full: Vector2, doors: Array, c: Vector3) -> void:
	k.custom_mats["wallpaint"] = _paint(Color(st.wall), not st.has("band"))
	var h := HeistBuilding.WALL_H - 0.2
	var half_door := HeistBuilding.DOOR_W * 0.5 + 0.1
	for w in 4:
		var out: Vector2i = HeistBuilding.DIRS[w]
		var inward := Vector3(-out.x, 0, -out.y)
		var b := Basis(Vector3.UP, atan2(inward.x, inward.z))
		var dist := (full.x if out.x != 0 else full.y) * 0.5 - WALL_IN
		var l := (full.y if out.x != 0 else full.x) - WALL_IN * 2.0
		var gaps: Array[float] = []
		for d in doors:
			if d.dir == out:
				gaps.append((b.inverse() * (d.at - c)).x)
		gaps.sort()
		k.push(Transform3D(b, -inward * dist + Vector3(0, 0.2, 0)))
		var x := -l * 0.5
		for g in gaps + [INF]:
			var to: float = minf(g - half_door, l * 0.5)
			var len := to - x
			if len > 0.05:
				var mid := (x + to) * 0.5
				if st.get("lined", false):
					k.push(Transform3D(Basis(), Vector3(x, 0, 0.0)))   # the lining starts at its left end
					BankParts.lining(k, len, h)
					k.pop()
				else:
					k.box("wallpaint", Color.WHITE, Vector3(mid, h * 0.5, 0.0), Vector3(len, h, 0.024))
					if st.has("band"):
						k.box("paint", Color(st.band).srgb_to_linear(), Vector3(mid, 0.6, 0.008), Vector3(len, 1.2, 0.014))
						k.box("paint", Color(st.band).srgb_to_linear() * 0.4, Vector3(mid, 1.215, 0.01), Vector3(len, 0.03, 0.016))
					k.box("wood", Color(0.15, 0.115, 0.085), Vector3(mid, 0.06, 0.018), Vector3(len, 0.12, 0.022))
					if st.ceil == "tiles":
						k.box("paint_matte", Color(0.45, 0.44, 0.4), Vector3(mid, h - 0.05, 0.03), Vector3(len, 0.09, 0.06))
			if g < INF:                                          # over the door
				k.box("paint_matte" if st.get("lined", false) else "wallpaint", BankParts.PLASTER if st.get("lined", false) else Color.WHITE, Vector3(g, (HeistBuilding.DOOR_H - 0.1 + h) * 0.5, 0.0), Vector3(half_door * 2.0, h - HeistBuilding.DOOR_H + 0.1, 0.024))
			x = g + half_door
		k.pop()


## Ceiling and lamps: tiles on a grid with flush light panels, or a steel deck on beams with pipes, a cable tray and
## hanging battens. Rooms without a roof get a lamp on a wall bracket instead.
static func _ceiling(k: PartKit, st: Dictionary, rect: Rect2i) -> void:
	var lamp := Color(st.light)
	k.custom_mats["lamp" + st.light] = NightKit.glow_mat(lamp, 2.2)
	var glow: String = "lamp" + st.light
	var w := rect.size.x * HeistBuilding.CELL
	var d := rect.size.y * HeistBuilding.CELL
	var top := HeistBuilding.WALL_H
	if st.ceil == "open":
		for sx: float in [-1.0, 1.0]:
			k.push(Transform3D(Basis(Vector3.UP, -sx * PI * 0.5), Vector3(sx * (w * 0.5 - WALL_IN), 3.3, d * 0.5 - 1.2)))
			k.box("metal_dark", Color(0.04, 0.04, 0.045), Vector3(0, 0, 0.06), Vector3(0.12, 0.2, 0.12))
			k.lathe("metal", Color(0.3, 0.3, 0.3), Vector3(0, 0.05, 0.3), Vector3(0, -1, 0.35).normalized(), PackedVector2Array([Vector2(0.03, -0.1), Vector2(0.06, 0.0), Vector2(0.2, 0.12)]), 20)
			k.cyl(glow, Color.WHITE, Vector3(0, -0.04, 0.33), Vector3(0, -0.055, 0.336), 0.14, -1.0, 18)
			k.pop()
		return
	if st.ceil == "tiles":
		k.custom_mats["ceil"] = indoor(5, Color("b9b7ae"))
		k.box("ceil", Color.WHITE, Vector3(0, top - 0.01, 0), Vector3(w, 0.02, d))
		for x in rect.size.x * 3:
			for z in rect.size.y * 3:
				if (x + z) % 2 == 0:
					var at := Vector3(-w * 0.5 + (x + 0.5) * w / (rect.size.x * 3), top - 0.024, -d * 0.5 + (z + 0.5) * d / (rect.size.y * 3))
					k.box("paint", Color(0.55, 0.55, 0.53), at + Vector3(0, 0.004, 0), Vector3(1.24, 0.012, 0.64))
					k.box(glow, Color.WHITE, at - Vector3(0, 0.003, 0), Vector3(1.16, 0.01, 0.56))
		return
	k.box("raw", Color(0.1, 0.105, 0.105), Vector3(0, top - 0.01, 0), Vector3(w, 0.02, d))
	var beam := Color(0.07, 0.085, 0.09)
	for i in int(w / 2.5) + 1:
		var x := -w * 0.5 + 0.2 + i * (w - 0.4) / int(w / 2.5)
		k.box("paint", beam, Vector3(x, top - 0.13, 0), Vector3(0.02, 0.22, d))
		k.box("paint", beam, Vector3(x, top - 0.245, 0), Vector3(0.14, 0.014, d))
	for i in 3:
		var z := -d * 0.5 + 0.55 + i * 0.16
		k.cyl("paint", [Color(0.3, 0.31, 0.3), Color(0.05, 0.13, 0.17), Color(0.3, 0.2, 0.03)][i], Vector3(-w * 0.5, top - 0.32, z), Vector3(w * 0.5, top - 0.32, z), [0.055, 0.035, 0.025][i], -1.0, 10)
	k.box("metal", Color(0.2, 0.21, 0.21), Vector3(0, top - 0.32, d * 0.5 - 0.7), Vector3(w, 0.05, 0.3))
	for x in rect.size.x * 2:
		for z in rect.size.y * 2:
			var at := Vector3(-w * 0.5 + (x + 0.5) * 5.0, top - 0.55, -d * 0.5 + (z + 0.5) * 5.0)
			k.box("paint", Color(0.3, 0.31, 0.3), at, Vector3(1.5, 0.05, 0.16))
			k.box(glow, Color.WHITE, at - Vector3(0, 0.035, 0), Vector3(1.4, 0.03, 0.1))
			for s: float in [-0.6, 0.6]:
				k.cyl("metal", Color(0.3, 0.3, 0.3), at + Vector3(s, 0, 0), at + Vector3(s, 0.3, 0), 0.005, -1.0, 5)


## The plate over a doorway, inside the room, naming where it leads ("EXIT" for the street).
static func _plate(b: HeistBuilding, d: Dictionary, c: Vector3) -> void:
	var inward := Vector3(-d.dir.x, 0, -d.dir.y)
	var n := Node3D.new()
	n.name = "DoorPlate"
	n.transform = Transform3D(Basis(Vector3.UP, atan2(inward.x, inward.z)), (d.at as Vector3) + inward * (WALL_IN + 0.05) + Vector3(0, HeistBuilding.DOOR_H + 0.42, 0))
	b.add_child(n)
	var street: bool = d.other < 0
	var text: String = "EXIT" if street else b.layout.rooms[d.other].replace("_", " ").to_upper()
	var box := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.24 + text.length() * 0.085, 0.24, 0.03)
	box.mesh = bm
	box.material_override = NightKit.glow_mat(Color(0.02, 0.24, 0.12), 0.8) if street else _plate_mat()
	box.visibility_range_end = 16.0
	n.add_child(box)
	var l := Label3D.new()
	l.text = text
	l.font_size = 48
	l.pixel_size = 0.0028
	l.outline_size = 0
	l.modulate = Color(0.9, 0.92, 0.88)
	l.position.z = 0.018
	l.visibility_range_end = 16.0
	n.add_child(l)


static func _plate_mat() -> StandardMaterial3D:
	if not _parts.has("plate"):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color("1b2430")
		m.roughness = 0.45
		_parts["plate"] = m
	return _parts["plate"]


## One piece of furniture's mesh (built once a run for each look), standing in the frame `plan` uses.
static func _part(id: String, seed_v: int) -> ArrayMesh:
	var v := 0   # which of its looks
	if id in ["painting", "small_painting", "statue", "bookcase", "filing", "shelf", "clothes", "drums", "monitors", "racks", "machine"]:
		v = seed_v % 3
	var key := "%s#%d" % [id, v]
	if not _parts.has(key):
		var k := PartKit.new(false)
		_build(k, id, v)
		_parts[key] = k.mesh()
	return _parts[key]


static func _build(k: PartKit, id: String, v: int) -> void:
	var s: Array = SIZES[id]
	var back := -float(s[1]) * 0.5                                # the wall behind it
	match id:
		"atm": HeistRoomParts.atm(k)
		"sofa": HeistRoomParts.sofa(k, Color(0.05, 0.075, 0.08))
		"palm": HeistRoomParts.palm(k, 3)
		"cooler": HeistRoomParts.water_cooler(k)
		"filing": HeistRoomParts.filing(k, v)
		"racks": HeistRoomParts.server_racks(k, v)
		"monitors": HeistRoomParts.monitor_wall(k, v * 9)
		"jewels": HeistRoomParts.jewel_case(k, 2)
		"statue": HeistRoomParts.statue(k, v)
		"gems": HeistRoomParts.gem_bench(k)
		"easel": HeistRoomParts.easel_bench(k)
		"air": HeistRoomParts.air_handler(k)
		"bunks": HeistRoomParts.bunks(k)
		"helm": HeistRoomParts.helm(k)
		"engine": HeistRoomParts.ship_engine(k)
		"bench": HeistRoomParts.plain_bench(k)
		"lifeboat": HeistRoomParts.lifeboat(k)
		"winch": HeistRoomParts.winch(k)
		"drums": HeistRoomParts.drums(k, v)
		"exec": _at(k, Vector3(0, 0, 0.35), func() -> void: HeistRoomParts.exec_desk(k))
		"rope": HeistRoomParts.queue_rope(k)
		"ladder": _at(k, Vector3(0, 0, back), func() -> void: HeistRoomParts.hatch_ladder(k, HeistBuilding.WALL_H - 0.2))
		"lift": _at(k, Vector3(0, 0, back), func() -> void: HeistRoomParts.lift_doors(k))
		"painting": _at(k, Vector3(0, 1.75, back), func() -> void: HeistRoomParts.painting(k, 1.5, 1.0, v))
		"small_painting": _at(k, Vector3(0, 1.7, back), func() -> void: HeistRoomParts.painting(k, 0.7, 0.55, v + 5))
		"notices": _at(k, Vector3(0, 1.6, back), func() -> void: HeistRoomParts.notice_board(k, 4))
		"extinguisher": _at(k, Vector3(0, 0, back), func() -> void: HeistRoomParts.extinguisher(k))
		"porthole": _at(k, Vector3(0, 1.75, back), func() -> void: BusinessParts.porthole(k))
		"cold_door": _at(k, Vector3(0, 0, back), func() -> void: BusinessParts.cold_door(k))
		"teller": _at(k, Vector3(0, 0, 0.65), func() -> void: BankParts.teller_counter(k))
		"counter": BusinessParts.counter(k, true)
		"deposit":
			k.push(Transform3D(Basis(Vector3.UP, -PI * 0.5).scaled(Vector3(1, 1, 0.3)), Vector3.ZERO))
			BankParts.deposit_wall(k, 3.6)
			k.pop()
		"cash_cart":
			k.push(Transform3D(Basis().scaled(Vector3(0.5, 1, 0.5)), Vector3.ZERO))
			BankParts.cash_cart(k)
			k.pop()
		"bookcase": PrisonParts.bookcase(k, v + 20)
		"locker": HeistModeParts.staff_locker(k)
		"kitchen": BusinessParts.kitchen_line(k)
		"work": BusinessParts.garage_bench(k)
		"shelf": BusinessParts.parcel_shelf(k, v + 3)
		"racking":
			BusinessParts.pallet_racking(k)
			for i in 4:
				for lvl: float in [0.0, 1.72, 3.02]:
					if lvl < 3.0 or i % 2 == 0:
						k.push(Transform3D(Basis().scaled(Vector3(1.25, 1.05 if lvl < 3.0 else 0.6, 0.85)), Vector3(-2.75 + i * 1.83, lvl, 0)))
						CargoParts.build(k, ["cargo_cartons", "cargo_sacks"][(i + int(lvl)) % 2])
						k.pop()
		"desk": HeistModeParts.office_desk(k)
		"crate": PrisonParts.crate(k, Vector3(1.1, 0.95, 0.9))
		"cartons", "sacks", "tarp":
			k.push(Transform3D(Basis().scaled(Vector3(s[0], s[2], s[1])), Vector3.ZERO))
			CargoParts.build(k, "cargo_" + id)
			k.pop()
		"clothes": _turn(k, func() -> void: BusinessParts.clothes_rack(k, v))
		"machine": BusinessParts.machine(k, ["lathe", "drill", "press"][v])
		"mess": PrisonParts.mess_table(k, true)
		"guns":
			k.push(Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(0, 0, 0)))
			BusinessParts.gun_rack(k)
			k.pop()
		"medicine": PrisonParts.med_cabinet(k)


static func _at(k: PartKit, at: Vector3, f: Callable) -> void:
	k.push(Transform3D(Basis(), at))
	f.call()
	k.pop()


static func _turn(k: PartKit, f: Callable) -> void:
	k.push(Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3.ZERO))
	f.call()
	k.pop()
