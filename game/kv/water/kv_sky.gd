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
const NUDGE := 0.01                     ## half numbers are rounded by up to 8 mm
const RIM := 0.04                       ## covers grow by this much, so the width of a streak never shows below an edge
enum Kind { STONE, MUD, WATER, TIN }
const KINDS := {"mud": Kind.MUD, "drain": Kind.WATER, "awning": Kind.TIN, "tin cover": Kind.TIN, "wing roof": Kind.TIN}

const TILE := 64                        ## cells along one side of a tile: 16 m
const WIDE := 2000.0                    ## m²: blocks larger than this are asked one by one, not by squares
const AWAY := "sea bed"                 ## the water far out: what falls there nobody sees end

var from := Vector2.ZERO               ## x and z of the picture's corner
var tiles := Vector2i.ZERO             ## so many across the land
var many := 0                          ## …and so many of them have something in them: only those are kept (D-1976)
var _slot := PackedInt32Array()        ## tile → its place in the picture, -1: open water
var _data := PackedFloat32Array()      ## four for each cell: the channels above
var _kind := PackedByteArray()
var _near := {}                        ## blocks by squares of 2 m
var _large: Array[KvLanePlan.Block] = []
var _tex: ImageTexture
var _kinds: ImageTexture
var _index: ImageTexture
var _across := 1                       ## tiles side by side in the picture


static func of(plan: KvLanePlan) -> KvSky:
	var s := KvSky.new()
	var lo := Vector2.INF
	var hi := -Vector2.INF
	var order: Array[KvLanePlan.Block] = []
	for b in plan.blocks:
		if b.group == AWAY:
			s._large.append(b)
			continue
		order.append(b)
		lo = lo.min(Vector2(b.lo.x, b.lo.z))
		hi = hi.max(Vector2(b.hi.x, b.hi.z))
	s.from = (lo / CELL).floor() * CELL
	s.tiles = Vector2i(((hi - s.from) / CELL / TILE).ceil())
	s._slot.resize(s.tiles.x * s.tiles.y)
	s._slot.fill(-1)
	for b in order:                                # which tiles there are
		var c := s._cells(b)
		for j in range(c.position.y / TILE, (c.end.y - 1) / TILE + 1):
			for i in range(c.position.x / TILE, (c.end.x - 1) / TILE + 1):
				if s._slot[j * s.tiles.x + i] < 0:
					s._slot[j * s.tiles.x + i] = s.many
					s.many += 1
	s._across = maxi(ceili(sqrt(s.many)), 1)
	var n := s._across * ceili(s.many / float(s._across)) * TILE * TILE
	s._data.resize(n * 4)
	s._data.fill(OPEN)
	for k in n:
		s._data[k * 4 + 2] = 0.0
		s._data[k * 4 + 3] = 0.0
	s._kind.resize(n)
	order.sort_custom(func(a: KvLanePlan.Block, b: KvLanePlan.Block) -> bool: return a.hi.y > b.hi.y)      # highest first: most cells are then written only once
	for b in order:
		s._add(b)
	return s


## The cells it lies on, a little more than itself.
func _cells(b: KvLanePlan.Block) -> Rect2i:
	var c0 := Vector2i(maxi(floori((b.lo.x - RIM - from.x) / CELL), 0), maxi(floori((b.lo.z - RIM - from.y) / CELL), 0))
	var c1 := Vector2i(mini(ceili((b.hi.x + RIM - from.x) / CELL), tiles.x * TILE), mini(ceili((b.hi.z + RIM - from.y) / CELL), tiles.y * TILE))
	return Rect2i(c0, (c1 - c0).max(Vector2i.ONE))


func _add(b: KvLanePlan.Block) -> void:
	var c := _cells(b)
	var leans := b.leans()
	var what: int = KINDS.get(b.name, Kind.STONE)
	var most := b.hi.y + NUDGE
	var in0 := Vector2i(ceili((b.lo.x - from.x) / CELL - 0.5), ceili((b.lo.z - from.y) / CELL - 0.5))      # cells whose middle it covers
	var in1 := Vector2i(floori((b.hi.x - from.x) / CELL - 0.5), floori((b.hi.z - from.y) / CELL - 0.5))
	for j in range(c.position.y, c.end.y):
		var z := from.y + j * CELL
		var inner := j >= in0.y and j <= in1.y
		for ti in range(c.position.x / TILE, (c.end.x - 1) / TILE + 1):
			var row := _first(ti, j)
			for i in range(maxi(c.position.x, ti * TILE), mini(c.end.x, (ti + 1) * TILE)):
				var k := (row + i - ti * TILE) * 4
				if leans:
					var x := from.x + i * CELL
					most = maxf(maxf(b.top(x, z), b.top(x + CELL, z)), maxf(b.top(x, z + CELL), b.top(x + CELL, z + CELL))) + NUDGE
				if most > _data[k]:
					_data[k] = most
				if inner and i >= in0.x and i <= in1.x:
					var y := b.top(from.x + (i + 0.5) * CELL, z + CELL * 0.5) if leans else b.hi.y
					if y > _data[k + 1]:
						_data[k + 1] = y
						_data[k + 2] = b.dx
						_data[k + 3] = b.dz
						_kind[k / 4] = what
	if (b.hi.x - b.lo.x) * (b.hi.z - b.lo.z) > WIDE:
		_large.append(b)
		return
	for i in range(floori(b.lo.x / 2.0), floori(b.hi.x / 2.0) + 1):
		for j in range(floori(b.lo.z / 2.0), floori(b.hi.z / 2.0) + 1):
			var at := Vector2i(i, j)
			if not _near.has(at):
				_near[at] = []
			_near[at].append(b)


## The first cell of row `j` of the land in tile column `ti`. The tile must be there.
func _first(ti: int, j: int) -> int:
	var s := _slot[(j / TILE) * tiles.x + ti]
	return ((s / _across) * TILE + j % TILE) * _across * TILE + (s % _across) * TILE


func _cell(x: float, z: float) -> int:
	var i := floori((x - from.x) / CELL)
	var j := floori((z - from.y) / CELL)
	if i < 0 or j < 0 or i >= tiles.x * TILE or j >= tiles.y * TILE or _slot[(j / TILE) * tiles.x + i / TILE] < 0:
		return -1
	return _first(i / TILE, j) + i % TILE


## Is something above this point? Exactly the question the drops ask themselves in kv_rain.gdshaderinc.
func dry(p: Vector3) -> bool:
	var k := _cell(p.x, p.z)
	return k >= 0 and p.y < _data[k * 4] - NUDGE


func lands(x: float, z: float) -> float:
	var k := _cell(x, z)
	return _data[k * 4 + 1] if k >= 0 else OPEN


## All blocks above and below one point of the plan.
func stack(x: float, z: float) -> Array:
	return (_large + _near.get(Vector2i(floori(x / 2.0), floori(z / 2.0)), [])).filter(func(b: KvLanePlan.Block) -> bool:
		return x >= b.lo.x and x <= b.hi.x and z >= b.lo.z and z <= b.hi.z)


var _pictures: Array[Image] = []

## The pictures for the shaders. Any thread may do this.
func draw() -> void:
	var wide := _across * TILE
	var high := _kind.size() / wide
	var img := Image.create_from_data(wide, high, false, Image.FORMAT_RGBAF, _data.to_byte_array())
	img.convert(Image.FORMAT_RGBAH)
	var where := PackedByteArray()
	for s in _slot:
		where.append_array([255, 255] if s < 0 else [s % _across, s / _across])
	_pictures = [img, Image.create_from_data(wide, high, false, Image.FORMAT_R8, _kind), Image.create_from_data(tiles.x, tiles.y, false, Image.FORMAT_RG8, where)]


## Gives a material what the include file needs. Cloth uses the same picture (chapter 49).
func give_to(m: ShaderMaterial) -> void:
	if _tex == null:
		if _pictures.is_empty():
			draw()
		_tex = ImageTexture.create_from_image(_pictures[0])
		_kinds = ImageTexture.create_from_image(_pictures[1])
		_index = ImageTexture.create_from_image(_pictures[2])
		_pictures.clear()
	m.set_shader_parameter("sky_tiles", _index)
	m.set_shader_parameter("sky_tex", _tex)
	m.set_shader_parameter("sky_kind", _kinds)
	m.set_shader_parameter("sky_from", from)
