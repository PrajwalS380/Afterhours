class_name HallLining
extends Node3D
## The insides of LAST CALL's main buildings (C-08, D-3012): they were huge dark empty boxes under a ceiling like a cloudy
## sky. Every floor now has painted walls, a laid floor, a ceiling with beams on pillars, and tube lights that light it.
## All of it is a skin a few millimetres in front of the real walls (beams hang 20 cm, pillars stand out 7 cm): nothing
## collides, and doors, windows, stairs, loot and cover are where they were. One draw per sector for the skin. The lamps
## are worked out in the shader (hall_light.gdshaderinc), so they cost none of the phone's light slots.

const SHADER := preload("res://game/art/shaders/hall_lining.gdshader")
const FAR_M := 95.0
const CELL := 6.5                    ## about how far apart the tubes hang
const TOP := 2.75                    ## a room's height: a 3 m floor less its 25 cm slab
const SKIN := 0.006
enum Style { GODOWN, HOME, STATION, CLUB, OFFICE, FISH }
enum Face { WALL, CEILING, FLOOR, BEAM, TUBE }

var _map: HarbourMap
var _mats := {}                      ## sector → [ShaderMaterial]
var _dark := {}
var _wait := 0.0


static func style_of(bd: Dictionary) -> int:
	match str(bd.sector):
		"warehouses": return Style.GODOWN
		"docks": return Style.GODOWN if float(bd.height) > 3.5 else Style.OFFICE
		"apartments": return Style.HOME
		"metro": return Style.STATION
		"nightclub": return Style.CLUB
		"fish_market": return Style.FISH
	return Style.OFFICE


## A floor's own number, in 64ths so that it survives the graphics card's rounding.
static func seed_of(c: Vector3, f: int) -> float:
	return roundf(fposmod(c.x * 0.137 + c.z * 0.071 + f * 0.31, 1.0) * 64.0) / 64.0


## Lamps across and along a room.
static func cells(w: float, d: float) -> Vector2i:
	return Vector2i(maxi(2, roundi(w / CELL)), maxi(2, roundi(d / CELL)))


static func add(map: HarbourMap) -> HallLining:
	var me := HallLining.new()
	me.name = "HallLining"
	me._map = map
	map.add_child(me)
	var by := {}
	for bd: Dictionary in map.buildings:
		if not bd.get("shop", false):
			if not by.has(bd.sector):
				by[bd.sector] = []
			by[bd.sector].append(bd)
	for sector: String in by:
		var sk := Faces.new()
		for bd: Dictionary in by[sector]:
			line(sk, bd, map.openings)
		var m := ShaderMaterial.new()
		m.shader = SHADER
		m.set_shader_parameter("grain_tex", PartKit.grain_texture())
		me._mats[sector] = [m]
		var mi := MeshInstance3D.new()
		mi.name = "Hall_" + sector
		mi.mesh = sk.mesh()
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = FAR_M + 60.0        # from the middle of the sector
		me.add_child(mi)
		for bd: Dictionary in by[sector]:             # what hangs on the walls and under the ceiling, building by building
			var fit := HallFit.build(bd)
			if fit:
				if me._mats[sector].size() < 2:             # [the skin's, the fittings', the outside's]
					me._mats[sector].append(HallFit.material())
				fit.material_override = me._mats[sector][1]
				me.add_child(fit)
	HallFront.add(me, map.buildings, map.openings, map._tube_glow, func(sector: String) -> Material:
		var m := HallFront.material()
		me._mats[sector].append(m)
		return m)
	return me


## A power cut puts the lamps out: the rules hide the sector's real lamps, these follow within half a second.
func _process(dt: float) -> void:
	_wait -= dt
	if _wait > 0.0:
		return
	_wait = 0.5
	for sector: String in _mats:
		var lamps: Array = _map.sector_lights.get(sector, [])
		var dark := not lamps.is_empty() and is_instance_valid(lamps[0]) and not (lamps[0] as Light3D).visible
		if dark != _dark.get(sector, false):
			_dark[sector] = dark
			for m: ShaderMaterial in _mats[sector]:
				m.set_shader_parameter("power", 0.0 if dark else 1.0)


## Every floor of one building.
static func line(sk: Faces, bd: Dictionary, openings: Array) -> void:
	var c: Vector3 = bd.c
	var w: float = bd.w
	var d: float = bd.d
	var floors := roundi(float(bd.height) / HarbourMap.FLOOR_H)
	var style := style_of(bd)
	var inner := HarbourMap.WALL * 0.5
	var n := cells(w, d)
	sk.origin = c - Vector3(w * 0.5, 0, d * 0.5)
	sk.cs = Vector2(w / n.x, d / n.y)
	sk.n = n
	sk.style = style
	# the stairs' hole in a slab (HarbourMap._slab): by the south wall, on the side the stairs arrive
	var hole_d := HarbourMap.RAMP_RUN + 0.6 + HarbourMap.WALL
	var hole_w := HarbourMap.RAMP_W + 0.6 + HarbourMap.WALL
	var hole := func(level: int) -> Rect2:
		if level < 1 or (level == floors and not bd.get("roof_access", false)):
			return Rect2()
		return Rect2(w * 0.5 - hole_w if (level - 1) % 2 == 0 else -w * 0.5, d * 0.5 - hole_d, hole_w, hole_d)
	var void_n := 7.6 if style == Style.STATION else 0.0      # the metro's hall is open over the tracks (D-1239)
	for f in floors:
		var y0 := f * HarbourMap.FLOOR_H
		sk.y0 = c.y + y0
		sk.seed = seed_of(c, f)
		for side: String in ["n", "s", "e", "w"]:
			var along_x := side == "n" or side == "s"
			var out := {"n": Vector3.FORWARD, "s": Vector3.BACK, "e": Vector3.RIGHT, "w": Vector3.LEFT}[side] as Vector3
			var u := Vector3.RIGHT if along_x else Vector3.BACK
			var half := (w if along_x else d) * 0.5 - inner
			var at := c + out * ((d if along_x else w) * 0.5 - inner - SKIN) + Vector3(0, y0, 0)
			var gap := _gap(openings, bd, c + out * ((d if along_x else w) * 0.5) + Vector3(0, y0, 0))
			var g := 1.1 if gap == 2 else 0.8
			var lo := 0.0 if gap == 2 else 1.0
			var hi := 2.4 if gap == 2 else 2.2
			for q: Rect2 in [Rect2(-half, 0, half - g, TOP), Rect2(g, 0, half - g, TOP), Rect2(-g, hi, g * 2.0, TOP - hi), Rect2(-g, 0, g * 2.0, lo)]:
				if q.size.x > 0.01 and q.size.y > 0.01:
					sk.quad(at, u, Vector3.UP, q, -out, Face.WALL)
			# pillars where the beams land
			if along_x and style != Style.FISH:
				for i in range(1, n.x):
					var x: float = -w * 0.5 + i * sk.cs.x
					if absf(x) > g + 0.3:
						sk.block(Vector3(c.x + x, c.y + y0 + TOP * 0.5, (at - out * 0.035).z), Vector3(0.36, TOP, 0.075), Face.BEAM)
		if style == Style.FISH:                               # its floor tiles and steel roof are its own (D-1441, D-1491)
			continue
		var room := Rect2(-w * 0.5 + inner, -d * 0.5 + inner, w - inner * 2.0, d - inner * 2.0)
		var ground := room
		if void_n > 0.0:
			var cut := void_n - inner if f > 0 else 5.8 - inner   # downstairs: the platform's edge and the track
			ground = Rect2(room.position + Vector2(0, cut), room.size - Vector2(0, cut))
		for r: Rect2 in minus(ground, hole.call(f)):
			sk.flat(c, r, y0 + (0.018 if f == 0 else SKIN), true)   # the footway's slab runs under the building (13 mm)
		var over := room
		if void_n > 0.0 and f == 0:
			over = Rect2(room.position + Vector2(0, void_n - inner), room.size - Vector2(0, void_n - inner))
		var up: Rect2 = hole.call(f + 1)
		for r: Rect2 in minus(over, up):
			sk.flat(c, r, y0 + TOP - SKIN, false)
		for i in range(1, n.x):                               # beams across, stopping at the stairs
			var x: float = -w * 0.5 + i * sk.cs.x
			var z1 := over.end.y
			if up.has_area() and x > up.position.x - 0.2 and x < up.end.x + 0.2:
				z1 = up.position.y
			var z0 := over.position.y
			sk.block(c + Vector3(x, y0 + TOP - 0.1, (z0 + z1) * 0.5), Vector3(0.26, 0.2, z1 - z0), Face.BEAM)
		for ix in n.x:
			for iz in n.y:
				var p := Vector2(-w * 0.5 + (ix + 0.5) * sk.cs.x, -d * 0.5 + (iz + 0.5) * sk.cs.y)
				if not over.grow(-0.7).has_point(p) or up.grow(0.7).has_point(p):
					continue
				sk.block(c + Vector3(p.x, y0 + TOP - 0.05, p.y), Vector3(1.26, 0.09, 0.09), Face.BEAM)
				sk.block(c + Vector3(p.x, y0 + TOP - 0.115, p.y), Vector3(1.2, 0.035, 0.035), Face.TUBE)


## What is in the middle of a wall: 0 nothing, 1 a window, 2 a door.
static func _gap(openings: Array, bd: Dictionary, at: Vector3) -> int:
	for o: Dictionary in openings:
		var p: Vector3 = o.pos
		if o.sector == bd.sector and absf(p.x - at.x) < 0.3 and absf(p.z - at.z) < 0.3 and p.y - at.y > -0.1 and p.y - at.y < 1.2:
			return 2 if o.door else 1
	return 0


## `r` less `cut` (which lies in a corner or on an edge of it): up to four pieces.
static func minus(r: Rect2, cut: Rect2) -> Array[Rect2]:
	var x := r.intersection(cut)
	if not x.has_area():
		return [r]
	var out: Array[Rect2] = []
	for q: Rect2 in [Rect2(r.position, Vector2(r.size.x, x.position.y - r.position.y)),
			Rect2(r.position.x, x.end.y, r.size.x, r.end.y - x.end.y),
			Rect2(r.position.x, x.position.y, x.position.x - r.position.x, x.size.y),
			Rect2(x.end.x, x.position.y, r.end.x - x.end.x, x.size.y)]:
		if q.size.x > 0.01 and q.size.y > 0.01:
			out.append(q)
	return out


## Gathers the faces of one sector's buildings. See hall_lining.gdshader for what each number means.
class Faces:
	var v := PackedVector3Array()
	var nm := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var col := PackedColorArray()
	var cu := PackedFloat32Array()
	var origin := Vector3.ZERO
	var cs := Vector2.ONE
	var n := Vector2i.ONE
	var style := 0
	var y0 := 0.0
	var seed := 0.0

	func _face(p: Array, normal: Vector3, q: Array, face: int) -> void:
		var order := [0, 1, 2, 0, 2, 3]
		if (p[1] - p[0]).cross(p[2] - p[0]).dot(normal) > 0.0:   # Godot's front faces run clockwise
			order = [0, 2, 1, 0, 3, 2]
		for i: int in order:
			var a: Vector3 = p[i]
			v.append(a)
			nm.append(normal)
			uv.append(q[i])
			uv2.append(Vector2(n))
			col.append(Color(style / 15.0, face / 7.0, cs.x / 16.0, cs.y / 16.0))
			cu.append_array([(a.x - origin.x) / cs.x, (a.z - origin.z) / cs.y, a.y - y0, seed])

	func quad(at: Vector3, u: Vector3, up: Vector3, r: Rect2, normal: Vector3, face: int) -> void:
		var q := [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
		_face(q.map(func(k: Vector2) -> Vector3: return at + u * k.x + up * k.y), normal, q, face)

	func flat(c: Vector3, r: Rect2, y: float, is_floor: bool) -> void:
		var q := [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
		var p := q.map(func(k: Vector2) -> Vector3: return c + Vector3(k.x, y, k.y))
		_face(p, Vector3.UP if is_floor else Vector3.DOWN, p.map(func(a: Vector3) -> Vector2: return Vector2(a.x, a.z)), Face.FLOOR if is_floor else Face.CEILING)

	## A block without its top (nobody looks down on a beam).
	func block(c: Vector3, size: Vector3, face: int) -> void:
		var h := size * 0.5
		for a: Array in [[Vector3.RIGHT, Vector3.BACK, Vector3.UP, h.x, h.z, h.y], [Vector3.LEFT, Vector3.BACK, Vector3.UP, h.x, h.z, h.y],
				[Vector3.BACK, Vector3.RIGHT, Vector3.UP, h.z, h.x, h.y], [Vector3.FORWARD, Vector3.RIGHT, Vector3.UP, h.z, h.x, h.y],
				[Vector3.DOWN, Vector3.RIGHT, Vector3.BACK, h.y, h.x, h.z]]:
			var o: Vector3 = c + (a[0] as Vector3) * (a[3] as float)
			quad(o, a[1], a[2], Rect2(-a[4], -a[5], a[4] * 2.0, a[5] * 2.0), a[0], face)

	func mesh() -> ArrayMesh:
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_NORMAL] = nm
		arr[Mesh.ARRAY_TEX_UV] = uv
		arr[Mesh.ARRAY_TEX_UV2] = uv2
		arr[Mesh.ARRAY_COLOR] = col
		arr[Mesh.ARRAY_CUSTOM0] = cu
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		return m
