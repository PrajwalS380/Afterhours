class_name KvSeen
extends RefCounted
## What can be seen from where in the lane and the port (K-64). Between houses it is little, and the engine's own hiding boxes are
## too coarse to notice. seen.bin tells for each spot of SPOT metres, at two heights over its ground, outside and inside a house of the lane, which plots of plants and which
## houses are in sight of it or of the spots around it. Higher up and elsewhere everything counts as seen. Made by
## tools/kv/island/seen.py from what tests/tools/kv_growth_seen.tscn writes.
##   var spot := KvSeen.from(eye, ground)         # ground: (x, z) → m, KvLanePlan.level. −1: all is seen
##   if KvSeen.has(spot, "house B1"): …

const FILE := "res://game/kv/world/island/seen.bin"
const IN := Rect2(-27, -45, 198, 285)
const SPOT := 3.0                        ## m
const BANDS := [0.2, 3.8, 7.6]           ## m over the ground
const WIDE := 66                         ## spots from west to east, and from north to south
const DEEP := 95
const ASK := -2
const MAP := (WIDE * DEEP + 7) >> 3      ## bytes: a sign for each spot, whether one thing is in sight of it

static var level := Callable()           ## KvLanePlan.level of the lane that stands, for those who have no plan
static var rooms: Array[Rect2] = []      ## (x, z) of the lane's houses: who stands in one sees other things than who stands before it
static var spaces: Array = []            ## [name, AABB]: the storeys of the lane's houses
static var off := false                  ## only for films that compare: everything is drawn
static var _eye := Vector3.INF
static var _spot := -1
static var _table := {}                  ## {names: {name: number}, maps: for each thing four maps (low outside, low inside, high outside, high inside), made}


## Where somebody at `eye` stands in the table, −1 where all counts as seen.
static func spot(eye: Vector3, ground: Callable) -> int:
	var p := Vector2(eye.x, eye.z)
	if off or not ground.is_valid() or not IN.has_point(p) or table().maps.is_empty():
		return -1
	var up: float = eye.y - float(ground.call(eye.x, eye.z))
	if up < BANDS[0] or up >= BANDS[2]:
		return -1
	var inside := false
	for r in rooms:
		inside = inside or r.has_point(p)
	return (int(up >= BANDS[1]) * 2 + int(inside)) * MAP * 8 + floori((p.y - IN.position.y) / SPOT) * WIDE + floori((p.x - IN.position.x) / SPOT)


static func from(eye: Vector3, ground: Callable) -> int:
	if not ground.is_valid():
		return -1
	if eye != _eye:                         # many ask in the same picture
		_eye = eye
		_spot = spot(eye, ground)
	return _spot


## Out on the island the table knows nothing. But from a river bed one doesn't see what lies behind its bank: does the land itself hide all of
## `box` from here? Asked anew only when the eye has moved, and for a few things in each picture; until then it counts as seen. `who`: a name for it.
static func behind_land(who: String, eye: Vector3, box: AABB) -> bool:
	if off or not KvGroundPlan.wanted or IN.has_point(Vector2(eye.x, eye.z)) or eye.distance_to(eye.clamp(box.position, box.end)) < LAND_FROM:
		return false
	var k: Array = _land.get(who, [])
	if k.is_empty() or (k[0] as Vector3).distance_squared_to(eye) > 2.25:
		var now := Engine.get_process_frames()
		if now != _asked_at:
			_asked_at = now
			_asked = 0
		if _asked >= 4:
			return not k.is_empty() and k[1] and (k[0] as Vector3).distance_squared_to(eye) < 9.0
		_asked += 1
		k = [eye, _hidden(eye, box)]
		_land[who] = k
	return k[1]


const LAND_FROM := 90.0                  ## m: nearer things are always drawn
static var _land := {}                   ## who → [the eye when it was asked, hidden?]
static var _asked := 0
static var _asked_at := -1


## Every line from a little over the eye to the upper rim of the box, a point each 10 m, runs into the ground.
static func _hidden(eye: Vector3, box: AABB) -> bool:
	var from := eye + Vector3.UP * 0.8
	var a := box.position
	var b := box.end
	var nx := maxi(1, ceili(box.size.x / 10.0))
	var nz := maxi(1, ceili(box.size.z / 10.0))
	for i in nx + 1:
		for z: float in [a.z, b.z]:
			if not _ground_between(from, Vector3(lerpf(a.x, b.x, float(i) / nx), b.y + 0.5, z)):
				return false
	for i in range(1, nz):
		for x: float in [a.x, b.x]:
			if not _ground_between(from, Vector3(x, b.y + 0.5, lerpf(a.z, b.z, float(i) / nz))):
				return false
	return true


static func _ground_between(from: Vector3, to: Vector3) -> bool:
	var high := KvGroundPlan.the().high
	var n := KvGroundPlan.N
	var far := Vector2(to.x - from.x, to.z - from.z).length()
	var step := (to - from) * (2.0 / far)
	var p := from + step * 2.0
	for i in int(far / 2.0) - 6:                          # not the last metres, where it stands itself
		p += step
		var u := int((p.x - KvGroundPlan.X0) / KvGroundPlan.STEP)
		var v := int((p.z - KvGroundPlan.Z0) / KvGroundPlan.STEP)
		if u < 0 or v < 0 or u >= n - 1 or v >= n - 1:
			continue
		var k := v * n + u
		if high[k] > p.y and high[k + 1] > p.y and high[k + n] > p.y and high[k + n + 1] > p.y:      # the whole square stands over the line
			return true
	return false


## For something small that stands at `p`: the number of the room, the port's house or the town it is in, −1 in the open. Ask is_in() with it. Not before the
## lane stands: until then keep ASK.
static func space_of(p: Vector3) -> int:
	for q: Array in spaces:
		if q[1].has_point(p):
			return number(q[0])
	var town := KvTowns.of(p.x, p.z)
	if not town.is_empty():
		return number("town " + str(town.id))
	for h: Dictionary in KvQuarterPlan.data().plots:
		if h.kind == "house" and p.x > h.x0 and p.x < h.x1 and p.z > h.z0 and p.z < h.z1:
			return number("house " + str(h.id))
	return -1


static func number(name_: String) -> int:
	return table().names.get(name_, -1)


static func is_in(spot_: int, n: int) -> bool:
	return spot_ < 0 or n < 0 or (_table.maps[n * MAP * 4 + (spot_ >> 3)] & 1 << (spot_ & 7)) != 0


static func has(spot_: int, name_: String) -> bool:
	return spot_ < 0 or is_in(spot_, number(name_))


## What the table was made from, in 16 signs: walls, plants, towns, houses and what stands in them. If it isn't what the file says
## (table().made), something has moved and the table must be made anew, or things may be missing in the picture.
static func fingerprint(plan: KvLanePlan) -> String:
	var all := [IN, SPOT, BANDS]
	for b in plan.blocks:
		if b.group != "cover":
			all.append([b.name, b.group, (b.lo * 100.0).round(), (b.hi * 100.0).round()])
	all.append(FileAccess.get_md5("res://game/kv/world/island/grows.json"))
	all.append(FileAccess.get_md5("res://game/kv/world/island/ground.bin"))
	for t: Dictionary in KvTowns.all():
		all.append([t.id, t.rect])
	for dir: String in [KvLanePlan.HOUSES, KvQuarterLook.HOUSES]:
		for id: String in DirAccess.get_directories_at(dir):
			for f: String in DirAccess.get_files_at(dir + id):
				var n := f.trim_suffix(".remap").trim_suffix(".import")
				if KvHouse.kind_of(n) in ["furniture", "small", "outside", "far.res", "house.json"]:
					all.append([id, n, FileAccess.get_md5(dir + id + "/" + n)])
	return str(all).md5_text().left(16)


static func table() -> Dictionary:
	if _table.is_empty():
		_table = {"names": {}, "maps": PackedByteArray(), "made": ""}
		var f := FileAccess.open(FILE, FileAccess.READ)
		if f == null:
			return _table
		var b := f.get_buffer(f.get_length())
		b = b.slice(4).decompress(b.decode_u32(0), FileAccess.COMPRESSION_GZIP)
		_table.made = b.slice(0, 16).get_string_from_ascii()
		var long := b.decode_u16(16)
		for n in b.slice(18, 18 + long).get_string_from_ascii().split("|"):
			_table.names[n] = _table.names.size()
		_table.maps = b.slice(18 + long)
	return _table
