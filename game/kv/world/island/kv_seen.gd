class_name KvSeen
extends RefCounted
## What can be seen from where in the lane and the port (K-64). Between houses it is little, and the engine's own hiding boxes are
## too coarse to notice. seen.bin tells for each spot of SPOT metres, at two heights over its ground, outside and inside a house of the lane, which plots of plants and which
## houses are in sight of it or of the spots around it. Higher up and elsewhere everything counts as seen. Made by
## tools/kv/island/seen.py from what tests/tools/kv_growth_seen.tscn writes.
##   var row := KvSeen.from(eye, ground)          # ground: (x, z) → m, KvLanePlan.level
##   if KvSeen.has(row, "house B1"): …

const FILE := "res://game/kv/world/island/seen.bin"
const IN := Rect2(-27, -45, 198, 285)
const SPOT := 3.0                        ## m
const BANDS := [0.2, 3.8, 7.6]           ## m over the ground

static var rooms: Array[Rect2] = []      ## (x, z) of the lane's houses: who stands in one sees other things than who stands before it
static var _table := {}                  ## {names: {name: number}, rows: [PackedByteArray], of: PackedInt32Array}


## The number of the spot at `eye`, -1 where all is seen.
static func spot(eye: Vector3, ground: Callable) -> int:
	var p := Vector2(eye.x, eye.z)
	if not ground.is_valid() or not IN.has_point(p) or table().rows.is_empty():
		return -1
	var up: float = eye.y - float(ground.call(eye.x, eye.z))
	if up < BANDS[0] or up >= BANDS[2]:
		return -1
	var wide := int(IN.size.x / SPOT)
	var inside := false
	for r in rooms:
		inside = inside or r.has_point(p)
	return (floori((p.y - IN.position.y) / SPOT) * wide + floori((p.x - IN.position.x) / SPOT)) * 4 + int(up >= BANDS[1]) * 2 + int(inside)


## Empty: everything is seen.
static func row(spot_: int) -> PackedByteArray:
	return PackedByteArray() if spot_ < 0 else _table.rows[_table.of[spot_]] as PackedByteArray


static func from(eye: Vector3, ground: Callable) -> PackedByteArray:
	return row(spot(eye, ground))


static func number(name_: String) -> int:
	return table().names.get(name_, -1)


static func is_in(row_: PackedByteArray, n: int) -> bool:
	return row_.is_empty() or n < 0 or (row_[n >> 3] & 1 << (n & 7)) != 0


static func has(row_: PackedByteArray, name_: String) -> bool:
	return row_.is_empty() or is_in(row_, number(name_))


static func table() -> Dictionary:
	if _table.is_empty():
		_table = {"names": {}, "rows": [], "of": PackedInt32Array()}
		var f := FileAccess.open(FILE, FileAccess.READ)
		if f == null:
			return _table
		var b := f.get_buffer(f.get_length())
		b = b.slice(4).decompress(b.decode_u32(0), FileAccess.COMPRESSION_GZIP)
		var at := b.decode_u16(0)
		for n in b.slice(2, 2 + at).get_string_from_ascii().split("|"):
			_table.names[n] = _table.names.size()
		at += 2
		var rows := b.decode_u16(at)
		var long: int = (_table.names.size() + 7) >> 3
		for i in rows:
			_table.rows.append(b.slice(at + 2 + i * long, at + 2 + (i + 1) * long))
		at += 2 + rows * long
		for i in (b.size() - at) / 2:
			_table.of.append(b.decode_u16(at + i * 2))
	return _table
