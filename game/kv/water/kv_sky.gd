class_name KvSky
extends RefCounted
## The height picture of chapter 49: what the rain meets first, seen from above, one point for each 25 cm. Below it, it's dry.
##   var sky := KvSky.of(plan)
##   sky.dry(point)          # a roof, awning or stair is above it
##   sky.lands(x, z)         # height where a drop ends
## Channels: r the highest thing in the cell (so no drop is ever seen below an edge), g the height in the middle of the
## cell, b and a how it leans along x and z.

const CELL := 0.25
const OPEN := -100.0
const RIM := 0.04                       ## covers grow by this much, so the width of a streak never shows below an edge
enum Kind { STONE, MUD, WATER, TIN }
const KINDS := {"mud": Kind.MUD, "drain": Kind.WATER, "awning": Kind.TIN, "tin cover": Kind.TIN, "wing roof": Kind.TIN}

var from := Vector2.ZERO               ## x and z of the picture's corner
var size := Vector2i.ZERO
var cover := PackedFloat32Array()
var middle := PackedFloat32Array()
var lean := PackedVector2Array()
var kind := PackedByteArray()
var _near := {}                        ## blocks by squares of 2 m
var _tex: ImageTexture
var _kinds: ImageTexture


static func of(plan: KvLanePlan) -> KvSky:
	var s := KvSky.new()
	var lo := Vector2.INF
	var hi := -Vector2.INF
	for b in plan.blocks:
		lo = lo.min(Vector2(b.lo.x, b.lo.z))
		hi = hi.max(Vector2(b.hi.x, b.hi.z))
	s.from = (lo / CELL).floor() * CELL
	s.size = Vector2i(((hi - s.from) / CELL).ceil())
	var n := s.size.x * s.size.y
	s.cover.resize(n)
	s.cover.fill(OPEN)
	s.middle.resize(n)
	s.middle.fill(OPEN)
	s.lean.resize(n)
	s.kind.resize(n)
	var order := plan.blocks.duplicate()           # highest first: most cells are then written only once
	order.sort_custom(func(a: KvLanePlan.Block, b: KvLanePlan.Block) -> bool: return a.hi.y > b.hi.y)
	for b: KvLanePlan.Block in order:
		s._add(b)
	return s


func _add(b: KvLanePlan.Block) -> void:
	var c0 := Vector2i(maxi(floori((b.lo.x - RIM - from.x) / CELL), 0), maxi(floori((b.lo.z - RIM - from.y) / CELL), 0))
	var c1 := Vector2i(mini(ceili((b.hi.x + RIM - from.x) / CELL), size.x), mini(ceili((b.hi.z + RIM - from.y) / CELL), size.y))
	var leans := b.leans()
	var what: int = KINDS.get(b.name, Kind.STONE)
	for j in range(c0.y, c1.y):
		var z := from.y + j * CELL
		var row := j * size.x
		for i in range(c0.x, c1.x):
			var k := row + i
			var x := from.x + i * CELL
			var most := b.hi.y
			if leans:
				most = maxf(maxf(b.top(x, z), b.top(x + CELL, z)), maxf(b.top(x, z + CELL), b.top(x + CELL, z + CELL)))
			if most > cover[k]:
				cover[k] = most
			var mx := x + CELL * 0.5
			var mz := z + CELL * 0.5
			if mx >= b.lo.x and mx <= b.hi.x and mz >= b.lo.z and mz <= b.hi.z:
				var y := b.top(mx, mz) if leans else b.hi.y
				if y > middle[k]:
					middle[k] = y
					lean[k] = Vector2(b.dx, b.dz)
					kind[k] = what
	for i in range(floori(b.lo.x / 2.0), floori(b.hi.x / 2.0) + 1):
		for j in range(floori(b.lo.z / 2.0), floori(b.hi.z / 2.0) + 1):
			var at := Vector2i(i, j)
			if not _near.has(at):
				_near[at] = []
			_near[at].append(b)


func _cell(x: float, z: float) -> int:
	var i := floori((x - from.x) / CELL)
	var j := floori((z - from.y) / CELL)
	return j * size.x + i if i >= 0 and j >= 0 and i < size.x and j < size.y else -1


## Is something above this point? Exactly the question the drops ask themselves in kv_rain.gdshaderinc.
func dry(p: Vector3) -> bool:
	var k := _cell(p.x, p.z)
	return k >= 0 and p.y < cover[k]


func lands(x: float, z: float) -> float:
	var k := _cell(x, z)
	return middle[k] if k >= 0 else OPEN


## All blocks above and below one point of the plan.
func stack(x: float, z: float) -> Array:
	return _near.get(Vector2i(floori(x / 2.0), floori(z / 2.0)), []).filter(func(b: KvLanePlan.Block) -> bool:
		return x >= b.lo.x and x <= b.hi.x and z >= b.lo.z and z <= b.hi.z)


## Gives a material what the include file needs. Cloth uses the same picture (chapter 49).
func give_to(m: ShaderMaterial) -> void:
	if _tex == null:
		var data := PackedFloat32Array()
		data.resize(cover.size() * 4)
		for k in cover.size():
			data[k * 4] = cover[k] + 0.01                  # half numbers are rounded by up to 8 mm
			data[k * 4 + 1] = middle[k]
			data[k * 4 + 2] = lean[k].x
			data[k * 4 + 3] = lean[k].y
		var img := Image.create_from_data(size.x, size.y, false, Image.FORMAT_RGBAF, data.to_byte_array())
		img.convert(Image.FORMAT_RGBAH)
		_tex = ImageTexture.create_from_image(img)
		_kinds = ImageTexture.create_from_image(Image.create_from_data(size.x, size.y, false, Image.FORMAT_R8, kind))
	m.set_shader_parameter("sky_tex", _tex)
	m.set_shader_parameter("sky_kind", _kinds)
	m.set_shader_parameter("sky_from", from)
