class_name RoomParts
extends RefCounted
## What hangs inside every Harbour room (realism pass, D-1219): only things on ceilings and walls, so nothing blocks
## movement, cover or loot.
##   • fan: a ceiling fan: canopy, down-rod, motor housing with its seam, three tilted blades on steel arms;
##   • tube_on / tube_off: a tube light on its batten with end caps and the wire up to the ceiling, lit (it glows
##     through the windows at night) or off;
##   • switch: a switchboard: plate, four rocker switches, a socket with its own switch, a red pilot lamp, and the
##     surface conduit running up to the ceiling;
##   • shelf: a wooden wall shelf on two steel brackets with steel jars, a box and a glass bottle;
##   • calendar: a hanging paper calendar on a nail: a painted picture (abstract) and a grid of dates as marks;
##   • clock: a wall clock: frame ring, dial, twelve marks, hands.
## Wall parts are built with the wall's inside face at z = 0 and the room toward +z; heights are built in.
## Fans and tubes are drawn instanced; the small wall parts are merged with the building's pipes (BuildingParts).

const IDS := ["fan", "tube_on", "tube_off", "switch", "shelf", "calendar", "clock"]
const MERGED := ["switch", "shelf", "calendar", "clock"]
const STEEL := Color(0.55, 0.56, 0.57)
const WHITE := Color(0.88, 0.88, 0.85)
const WOOD := Color(0.4, 0.25, 0.13)

static var _tube_mat: ShaderMaterial
static var _fan_mat: ShaderMaterial


## The turning material for fans (part_finish with `spin`, D-1222); set on the fan mesh's solid surface.
static func fan_material() -> ShaderMaterial:
	if _fan_mat == null:
		_fan_mat = (PartKit.shared("solid") as ShaderMaterial).duplicate()
		_fan_mat.set_shader_parameter("spin", 7.0)
	return _fan_mat


static func build(k: PartKit, id: String) -> void:
	match id:
		"fan":
			_fan(k)
		"tube_on":
			_tube(k, true)
		"tube_off":
			_tube(k, false)
		"switch":
			_switch(k)
		"shelf":
			_shelf(k)
		"calendar":
			_calendar(k)
		_:
			_clock(k)


## The parts of one building, floor by floor. `put(sector, id, xf)` places a unit.
static func place(put: Callable, bd: Dictionary) -> void:
	var c: Vector3 = bd.c
	var w: float = bd.w
	var d: float = bd.d
	var floors := int(bd.get("rooms", int(round(float(bd.height) / 3.0))))   # shop-houses: only the shop (D-1280)
	var inner := 0.15                                         # half the wall
	for f in floors:
		var y0 := f * 3.0
		var h := absi(int(floor(c.x * 0.31)) * 11 + int(floor(c.z * 0.23)) * 17 + f * 7)
		var sector: String = bd.get("group", bd.sector)   # shop rows draw in 100 m groups (D-1280)
		put.call(sector, "fan", Transform3D(Basis(), c + Vector3(0, y0 + 2.75, -d * 0.15)))
		if w > 20.0:                                          # big halls get a second fan
			put.call(sector, "fan", Transform3D(Basis(), c + Vector3(-w * 0.25, y0 + 2.75, -d * 0.15)))
		var n_wall := Transform3D(Basis(), c + Vector3(0, y0, -d * 0.5 + inner))
		var tube := "tube_on" if h % 5 < 3 else "tube_off"
		put.call(sector, tube, n_wall * Transform3D(Basis(), Vector3(1.7, 0, 0)))
		if h % 2 == 0:
			put.call(sector, "clock", n_wall * Transform3D(Basis(), Vector3(-1.7, 0, 0)))
		var w_wall := Transform3D(Basis(Vector3.UP, PI * 0.5), c + Vector3(-w * 0.5 + inner, y0, 0))
		put.call(sector, "switch", w_wall * Transform3D(Basis(), Vector3(1.5, 0, 0)))   # local +x = world −z
		if h % 3 != 1:
			var e_wall := Transform3D(Basis(Vector3.UP, -PI * 0.5), c + Vector3(w * 0.5 - inner, y0, 0))
			put.call(sector, "shelf", e_wall * Transform3D(Basis(), Vector3(-1.7, 0, 0)))   # local −x = world −z
		if h % 5 != 2:
			var s_wall := Transform3D(Basis(Vector3.UP, PI), c + Vector3(0, y0, d * 0.5 - inner))
			put.call(sector, "calendar", s_wall * Transform3D(Basis(), Vector3(-1.7, 0, 0)))


static func _fan(k: PartKit) -> void:
	k.lathe("paint", WHITE, Vector3.ZERO, Vector3.DOWN, PackedVector2Array([Vector2(0.06, 0.0), Vector2(0.055, 0.06), Vector2(0.02, 0.08)]), 14)
	k.cyl("metal", STEEL, Vector3(0, -0.06, 0), Vector3(0, -0.3, 0), 0.012, -1.0, 8)
	var m := Vector3(0, -0.34, 0)
	k.lathe("paint", WHITE.darkened(0.05), m + Vector3(0, 0.06, 0), Vector3.DOWN,
		PackedVector2Array([Vector2(0.03, 0.0), Vector2(0.1, 0.03), Vector2(0.11, 0.07), Vector2(0.1, 0.1), Vector2(0.04, 0.13), Vector2(0.0, 0.14)]), 20)
	k.torus("metal_dark", Color(0.3, 0.3, 0.3), m + Vector3(0, -0.005, 0), Vector3.UP, 0.108, 0.006, 20, 4)
	for i in 3:
		var a := TAU * i / 3.0
		var dir := Vector3(cos(a), 0, sin(a))
		k.box("metal", STEEL, m + dir * 0.16 + Vector3(0, -0.02, 0), Vector3(0.18, 0.008, 0.035), Basis(Vector3.UP, -a))
		k.box("paint_matte", WHITE.darkened(0.08), m + dir * 0.45 + Vector3(0, -0.025, 0), Vector3(0.52, 0.006, 0.11),
			Basis(dir, 0.18) * Basis(Vector3.UP, -a))   # a little pitch


static func _tube(k: PartKit, on: bool) -> void:
	var y := 2.45
	k.box("paint", WHITE, Vector3(0, y, 0.025), Vector3(1.24, 0.05, 0.05))
	for sx: float in [-0.6, 0.6]:
		k.box("polymer", WHITE.darkened(0.1), Vector3(sx, y - 0.01, 0.06), Vector3(0.04, 0.05, 0.04))
	if on:
		if _tube_mat == null:
			_tube_mat = ShaderMaterial.new()
			_tube_mat.shader = preload("res://game/art/shaders/tube_lamp.gdshader")
		k.custom_mats["tube_lamp"] = _tube_mat
		k.cyl("tube_lamp", Color.WHITE, Vector3(-0.58, y - 0.01, 0.065), Vector3(0.58, y - 0.01, 0.065), 0.014, -1.0, 8)
	else:
		k.cyl("plastic_gloss", Color(0.82, 0.84, 0.86), Vector3(-0.58, y - 0.01, 0.065), Vector3(0.58, y - 0.01, 0.065), 0.014, -1.0, 8)
	k.tube("polymer", Color(0.1, 0.1, 0.1), PackedVector3Array([Vector3(0.62, y + 0.01, 0.02), Vector3(0.7, y + 0.06, 0.01),
		Vector3(0.7, 2.75, 0.01)]), 0.004, 4)


static func _switch(k: PartKit) -> void:
	var y := 1.3
	k.box("plastic_gloss", WHITE, Vector3(0, y, 0.008), Vector3(0.3, 0.14, 0.016))
	for i in 4:
		var x := -0.1 + i * 0.045
		k.box("plastic_gloss", WHITE.darkened(0.12), Vector3(x, y + 0.012, 0.019), Vector3(0.025, 0.04, 0.008),
			Basis(Vector3.RIGHT, 0.15 if i % 2 == 0 else -0.15))
	k.cyl("plastic_gloss", WHITE.darkened(0.1), Vector3(0.09, y - 0.005, 0.016), Vector3(0.09, y - 0.005, 0.02), 0.03, -1.0, 14)
	for p in [Vector2(0.09, 0.008), Vector2(0.08, -0.012), Vector2(0.1, -0.012)]:
		k.cyl("polymer", Color(0.05, 0.05, 0.05), Vector3(p.x, y + p.y, 0.019), Vector3(p.x, y + p.y, 0.0205), 0.004, -1.0, 6)
	k.cyl("plastic_gloss", Color(0.9, 0.15, 0.1), Vector3(-0.125, y + 0.04, 0.016), Vector3(-0.125, y + 0.04, 0.021), 0.005, -1.0, 8)
	k.box("polymer", WHITE.darkened(0.05), Vector3(0.0, (y + 0.07 + 2.75) * 0.5, 0.012), Vector3(0.025, 2.75 - y - 0.07, 0.02))   # conduit


static func _shelf(k: PartKit) -> void:
	var y := 1.7
	k.box("wood", WOOD, Vector3(0, y, 0.12), Vector3(0.9, 0.025, 0.24))
	for sx: float in [-0.3, 0.3]:
		k.plate("metal_dark", Color(0.2, 0.2, 0.2), Vector3(sx, y - 0.0125, 0.0), Vector3.BACK, Vector3.UP,
			PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.2, 0.0), Vector2(0.0, -0.18)]), 0.012)
	for i in 3:
		var p := Vector3(-0.3 + i * 0.11, y + 0.0125, 0.12)
		k.lathe("metal_bright", Color(0.78, 0.79, 0.8), p, Vector3.UP,
			PackedVector2Array([Vector2(0.045, 0.0), Vector2(0.045, 0.12 - i * 0.02), Vector2(0.03, 0.13 - i * 0.02), Vector2(0.0, 0.135 - i * 0.02)]), 12)
	k.box("paint_matte", Color(0.75, 0.55, 0.2), Vector3(0.12, y + 0.1, 0.12), Vector3(0.14, 0.18, 0.1))
	k.lathe("glass", Color(0.25, 0.45, 0.3, 0.6), Vector3(0.3, y + 0.0125, 0.12), Vector3.UP,
		PackedVector2Array([Vector2(0.035, 0.0), Vector2(0.035, 0.17), Vector2(0.012, 0.21), Vector2(0.012, 0.25), Vector2(0.0, 0.25)]), 10)


static func _calendar(k: PartKit) -> void:
	var y := 1.85
	k.cyl("metal", STEEL, Vector3(0, y + 0.02, 0), Vector3(0, y + 0.02, 0.012), 0.003, -1.0, 4)   # nail
	k.box("paint_matte", Color(0.93, 0.92, 0.88), Vector3(0, y - 0.25, 0.004), Vector3(0.32, 0.48, 0.003), Basis(Vector3.RIGHT, -0.02))
	k.box("paint_matte", Color(0.75, 0.2, 0.15), Vector3(0, y - 0.02, 0.006), Vector3(0.32, 0.03, 0.002))
	k.box("paint_matte", Color(0.2, 0.45, 0.55), Vector3(0, y - 0.14, 0.006), Vector3(0.28, 0.16, 0.002))   # picture
	k.box("paint_matte", Color(0.85, 0.6, 0.2), Vector3(0.04, y - 0.17, 0.0075), Vector3(0.1, 0.08, 0.002))
	for r in 5:
		for cidx in 7:
			k.box("paint_matte", Color(0.25, 0.25, 0.25) if cidx > 0 else Color(0.75, 0.15, 0.12),
				Vector3(-0.12 + cidx * 0.04, y - 0.26 - r * 0.04, 0.0065), Vector3(0.016, 0.012, 0.001))


static func _clock(k: PartKit) -> void:
	var c := Vector3(0, 2.25, 0.025)
	k.torus("plastic_gloss", Color(0.15, 0.1, 0.08), c, Vector3.BACK, 0.15, 0.022, 28, 8)
	k.cyl("paint_matte", Color(0.95, 0.94, 0.9), c - Vector3(0, 0, 0.02), c + Vector3(0, 0, 0.004), 0.15, -1.0, 28)
	for i in 12:
		var a := TAU * i / 12.0
		var r := 0.125
		k.box("paint_matte", Color(0.1, 0.1, 0.1), c + Vector3(sin(a) * r, cos(a) * r, 0.006),
			Vector3(0.006, 0.02 if i % 3 == 0 else 0.012, 0.002), Basis(Vector3.BACK, -a))
	k.box("metal_dark", Color(0.05, 0.05, 0.05), c + Vector3(0.03, 0.035, 0.01), Vector3(0.008, 0.09, 0.002), Basis(Vector3.BACK, -0.7))
	k.box("metal_dark", Color(0.05, 0.05, 0.05), c + Vector3(-0.045, -0.02, 0.012), Vector3(0.006, 0.12, 0.002), Basis(Vector3.BACK, 2.0))
	k.cyl("metal_dark", Color(0.6, 0.1, 0.1), c + Vector3(0, 0, 0.012), c + Vector3(0, 0, 0.016), 0.008, -1.0, 8)
	k.lathe("glass", Color(0.8, 0.85, 0.9, 0.18), c + Vector3(0, 0, 0.004), Vector3.BACK,
		PackedVector2Array([Vector2(0.15, 0.0), Vector2(0.12, 0.02), Vector2(0.0, 0.025)]), 28)
