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
##   • clock: a wall clock: frame ring, dial, twelve marks, hands;
##   • rack_a / rack_b: one bay of a shop's slotted-angle steel rack against a side wall (D-1285): angle uprights with
##     their punched slots, five sheet shelves with folded lips, corner bolts, and the stock: printed cartons, tins
##     with lids and labels, bottles, leaning packets, sacks of rice and flour on the bottom shelf;
##   • counter: the shop's counter by the door: plywood carcass, laminate top with an edge strip, a glass display
##     front with jars inside, a weighing scale, a steel till box and a call bell.
## Wall parts are built with the wall's inside face at z = 0 and the room toward +z; heights are built in.
## Fans and tubes are drawn instanced; the small wall parts are merged with the building's pipes (BuildingParts).

const IDS := ["fan", "tube_on", "tube_off", "switch", "shelf", "calendar", "clock", "rack_a", "rack_b", "counter"]
const MERGED := ["switch", "shelf", "calendar", "clock", "rack_a", "rack_b", "counter"]
## Shop fittings (D-1285), in the shop's own frame: offsets toward the road from the room's middle. ShopRows puts
## the matching invisible boxes on the server so nobody walks through them.
const RACK_BAY := 1.82                         ## one bay's length along the wall
const RACK_DEEP := 0.42
const RACK_H := 2.1
const RACK_BAYS := [0.0, -1.85]                ## bay centres, metres toward the road from the room's middle
const COUNTER_LONG := 1.8
const COUNTER_DEEP := 0.6
const COUNTER_H := 0.95
const COUNTER_AT := 2.1                        ## its centre, toward the road from the room's middle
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
		"rack_a":
			_rack(k, 1)
		"rack_b":
			_rack(k, 2)
		"counter":
			_counter(k)
		_:
			_clock(k)


## The parts of one building, floor by floor. `put(sector, id, xf)` places a unit.
static func place(put: Callable, bd: Dictionary) -> void:
	var c: Vector3 = bd.c
	var w: float = bd.w
	var d: float = bd.d
	if bd.get("shop", false):
		if int(bd.get("rooms", 0)) > 0:
			_shop(put, bd)
		return
	var floors := int(round(float(bd.height) / 3.0))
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


## An open shop (D-1285): racks of stock down both side walls, the counter by the door on the right, the fan, a lit
## tube, the switchboard, clock and calendar on the back wall.
static func _shop(put: Callable, bd: Dictionary) -> void:
	var c: Vector3 = bd.c
	var along: Vector3 = bd.along
	var front: Vector3 = bd.front
	var u: float = bd.d if absf(along.z) > 0.5 else bd.w
	var deep: float = bd.w if absf(along.z) > 0.5 else bd.d
	var inner := 0.15
	var sector: String = bd.group
	var h := absi(int(floor(c.x * 0.31)) * 11 + int(floor(c.z * 0.23)) * 17)
	var on_wall := func(n: Vector3, at: Vector3) -> Transform3D:   # local z = n (into the room), y up
		return Transform3D(Basis(Vector3.UP.cross(n), Vector3.UP, n), at)
	put.call(sector, "fan", Transform3D(Basis(), c + Vector3(0, 2.6, 0)))
	for s: float in [-1.0, 1.0]:
		var wall_at := c + along * s * (u * 0.5 - inner)
		for i in RACK_BAYS.size():
			var id := "rack_a" if (h + i + int(s > 0.0)) % 2 == 0 else "rack_b"
			put.call(sector, id, on_wall.call(-along * s, wall_at + front * float(RACK_BAYS[i])))
	put.call(sector, "counter", on_wall.call(-along, c + along * (u * 0.5 - inner) + front * COUNTER_AT))
	var back := c - front * (deep * 0.5 - inner)
	var back_wall: Transform3D = on_wall.call(front, back)
	var side := front.cross(Vector3.UP)   # along the back wall
	put.call(sector, "tube_on", Transform3D(back_wall.basis, back + side * 1.4))
	put.call(sector, "switch", Transform3D(back_wall.basis, back - side * 1.6))
	if h % 2 == 0:
		put.call(sector, "clock", Transform3D(back_wall.basis, back - side * 0.4))
	if h % 5 != 2:
		put.call(sector, "calendar", Transform3D(back_wall.basis, back + side * 0.2 + Vector3(0, -0.3, 0)))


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


# ---------------------------------------------------------------- shop fittings (D-1285)
const CARTON_INKS := [Color(0.72, 0.16, 0.12), Color(0.12, 0.35, 0.62), Color(0.9, 0.7, 0.12), Color(0.15, 0.5, 0.25),
	Color(0.85, 0.42, 0.1), Color(0.55, 0.2, 0.5), Color(0.9, 0.88, 0.82)]
const KRAFT := Color(0.62, 0.47, 0.3)


## One rack bay: wall face at z = 0, the room toward +z, centred on x = 0. `seed_n` picks the stock.
static func _rack(k: PartKit, seed_n: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9100 + seed_n
	var hw := RACK_BAY * 0.5
	var steel := Color(0.36, 0.42, 0.4)          # the usual grey-green enamel
	var dark := Color(0.08, 0.08, 0.08)
	for sx: float in [-1.0, 1.0]:                 # four slotted angles: two flanges each, a row of dark slots
		for z: float in [0.02, RACK_DEEP - 0.02]:
			var p := Vector3(sx * (hw - 0.02), RACK_H * 0.5, z)
			var into := 1.0 if z < 0.1 else -1.0      # the side flange points into the bay
			k.box("paint", steel, p, Vector3(0.04, RACK_H, 0.003))
			k.box("paint", steel, p + Vector3(sx * 0.0185, 0, into * 0.02), Vector3(0.003, RACK_H, 0.04))
			k.box("metal_dark", dark, p + Vector3(0, 0, -into * 0.0018), Vector3(0.012, RACK_H - 0.08, 0.001))   # slots
			k.box("rubber", dark, Vector3(p.x, 0.005, z), Vector3(0.045, 0.01, 0.045))   # foot
	var levels := [0.1, 0.58, 1.06, 1.54, 2.02]
	for y: float in levels:
		k.box("paint", steel, Vector3(0, y, RACK_DEEP * 0.5), Vector3(RACK_BAY, 0.008, RACK_DEEP))
		k.box("paint", steel.darkened(0.08), Vector3(0, y - 0.017, RACK_DEEP - 0.002), Vector3(RACK_BAY, 0.034, 0.004))   # lip
		k.box("paint", steel.darkened(0.08), Vector3(0, y - 0.017, 0.002), Vector3(RACK_BAY, 0.034, 0.004))
		for sx: float in [-1.0, 1.0]:
			for z: float in [0.0, RACK_DEEP]:
				var out := -1.0 if z < 0.1 else 1.0   # bolt heads on the outer face of the angle
				k.cyl("metal_bright", Color(0.7, 0.7, 0.68), Vector3(sx * (hw - 0.02), y - 0.012, z + out * 0.001),
					Vector3(sx * (hw - 0.02), y - 0.012, z + out * 0.006), 0.006, -1.0, 6)
	# Stock, shelf by shelf: sacks at the bottom, cartons and tins in the middle, light packets on top.
	for li in levels.size() - 1:
		var y0: float = levels[li] + 0.004
		var room: float = levels[li + 1] - y0 - 0.03
		var x := -hw + 0.05
		while x < hw - 0.12:
			var roll := rng.randf()
			var w := 0.0
			if li == 0:
				w = rng.randf_range(0.36, 0.48)
				if x + w > hw - 0.04:
					break
				_sack(k, rng, Vector3(x + w * 0.5, y0, 0.2), w, minf(room, 0.34))
			elif roll < 0.42 or li == 3:
				w = rng.randf_range(0.18, 0.32)
				if x + w > hw - 0.04:
					break
				_carton(k, rng, Vector3(x + w * 0.5, y0, 0.0), w, minf(room, rng.randf_range(0.16, 0.36)), li == 3)
			elif roll < 0.75:
				w = _tins(k, rng, Vector3(x, y0, 0.0), hw - 0.04 - x)
			else:
				w = _bottles(k, rng, Vector3(x, y0, 0.0), hw - 0.04 - x)
			if w <= 0.0:
				break
			x += w + rng.randf_range(0.01, 0.05)


static func _sack(k: PartKit, rng: RandomNumberGenerator, at: Vector3, w: float, h: float) -> void:
	var cloth := Color(0.82, 0.78, 0.66) if rng.randf() < 0.6 else Color(0.85, 0.85, 0.83)
	k.chamfer = 0.05
	k.box("fabric", cloth, at + Vector3(0, h * 0.45, 0.0), Vector3(w * 0.95, h * 0.9, 0.34), Basis(Vector3.UP, rng.randf_range(-0.08, 0.08)))
	k.chamfer = 0.0
	k.box("fabric", cloth.darkened(0.1), at + Vector3(0, h * 0.93, 0.0), Vector3(w * 0.4, 0.05, 0.05))   # tied neck
	var ink: Color = CARTON_INKS[rng.randi_range(0, 3)]
	k.box("paint_matte", ink, at + Vector3(0, h * 0.5, 0.171), Vector3(w * 0.5, h * 0.3, 0.002))   # printed mark


## A carton (or a stack of packets on the top shelf) facing the room.
static func _carton(k: PartKit, rng: RandomNumberGenerator, at: Vector3, w: float, h: float, packets: bool) -> void:
	var ink: Color = CARTON_INKS[rng.randi_range(0, CARTON_INKS.size() - 1)]
	var deep := rng.randf_range(0.22, 0.34)
	var z := RACK_DEEP - 0.03 - deep * 0.5
	if packets:   # light packets standing on end, leaning on each other
		var n := maxi(2, int(w / 0.06))
		for i in n:
			var lean := rng.randf_range(-0.12, 0.12)
			k.box("plastic_gloss", ink.lightened(rng.randf_range(0.0, 0.25)), at + Vector3(-w * 0.5 + (i + 0.5) * w / n, h * 0.45, z),
				Vector3(w / n * 0.9, h * 0.9, deep * 0.7), Basis(Vector3.BACK, lean))
		return
	var b := Basis(Vector3.UP, rng.randf_range(-0.05, 0.05))
	k.box("paint_matte", KRAFT, at + Vector3(0, h * 0.5, z), Vector3(w, h, deep), b)
	k.box("paint_matte", ink, at + Vector3(0, h * 0.55, z) + b * Vector3(0, 0, deep * 0.5 + 0.001), Vector3(w * 0.8, h * 0.45, 0.002), b)
	k.box("paint_matte", Color(0.92, 0.9, 0.85), at + Vector3(-w * 0.2, h * 0.62, z) + b * Vector3(0, 0, deep * 0.5 + 0.002),
		Vector3(w * 0.3, h * 0.08, 0.002), b)   # the name panel (no words)
	k.box("plastic_gloss", Color(0.75, 0.6, 0.4, 1.0), at + Vector3(0, h + 0.001, z), Vector3(0.05, 0.002, deep), b)   # tape


static func _tins(k: PartKit, rng: RandomNumberGenerator, at: Vector3, room: float) -> float:
	var r := rng.randf_range(0.035, 0.05)
	var h := rng.randf_range(0.09, 0.15)
	var label: Color = CARTON_INKS[rng.randi_range(0, CARTON_INKS.size() - 1)]
	var cols := mini(int(room / (r * 2.0 + 0.004)), rng.randi_range(2, 4))
	if cols <= 0:
		return 0.0
	var stack := 2 if h < 0.12 else 1
	for i in cols:
		for row in 2:   # two deep
			for st in stack:
				var p := at + Vector3(r + i * (r * 2.0 + 0.004), st * h, RACK_DEEP - 0.05 - r - row * (r * 2.0 + 0.01))
				k.cyl("metal_bright", Color(0.75, 0.76, 0.77), p, p + Vector3(0, h, 0), r, -1.0, 10)
				k.cyl("paint", label, p + Vector3(0, h * 0.15, 0), p + Vector3(0, h * 0.85, 0), r + 0.0015, -1.0, 10, false)
	return cols * (r * 2.0 + 0.004)


static func _bottles(k: PartKit, rng: RandomNumberGenerator, at: Vector3, room: float) -> float:
	var r := rng.randf_range(0.03, 0.04)
	var h := rng.randf_range(0.2, 0.26)
	var glass := rng.randf() < 0.5
	var col := Color(0.3, 0.5, 0.3, 0.6) if glass else Color(0.85, 0.75, 0.2)
	var cap: Color = CARTON_INKS[rng.randi_range(0, CARTON_INKS.size() - 1)]
	var cols := mini(int(room / (r * 2.0 + 0.006)), rng.randi_range(2, 5))
	if cols <= 0:
		return 0.0
	var prof := PackedVector2Array([Vector2(r, 0.0), Vector2(r, h * 0.62), Vector2(r * 0.4, h * 0.85), Vector2(r * 0.35, h),
		Vector2(0.0, h)])
	for i in cols:
		var p := at + Vector3(r + i * (r * 2.0 + 0.006), 0, RACK_DEEP - 0.05 - r)
		k.lathe("glass" if glass else "plastic_gloss", col, p, Vector3.UP, prof, 10)
		k.cyl("plastic_gloss", cap, p + Vector3(0, h, 0), p + Vector3(0, h + 0.018, 0), r * 0.38, -1.0, 8)
		k.cyl("paint_matte", Color(0.92, 0.9, 0.85), p + Vector3(0, h * 0.2, 0), p + Vector3(0, h * 0.5, 0), r + 0.001, -1.0, 10, false)
	return cols * (r * 2.0 + 0.006)


## The counter: wall face at z = 0, the room toward +z, centred on x = 0 (along the wall).
static func _counter(k: PartKit) -> void:
	var hl := COUNTER_LONG * 0.5
	var ply := Color(0.5, 0.33, 0.18)
	var top := Color(0.78, 0.74, 0.66)
	var z1 := COUNTER_DEEP
	k.box("wood", ply, Vector3(0, 0.05, z1 * 0.5), Vector3(COUNTER_LONG, 0.1, z1 - 0.04))   # plinth
	k.box("wood", ply, Vector3(-hl + 0.01, COUNTER_H * 0.5, z1 * 0.5), Vector3(0.02, COUNTER_H, z1))   # ends
	k.box("wood", ply, Vector3(hl - 0.01, COUNTER_H * 0.5, z1 * 0.5), Vector3(0.02, COUNTER_H, z1))
	k.box("wood", ply, Vector3(-hl * 0.5, COUNTER_H * 0.5, z1 - 0.01), Vector3(hl, COUNTER_H - 0.02, 0.02))   # solid half
	k.box("wood", ply.darkened(0.15), Vector3(-hl * 0.5, 0.5, z1 + 0.001), Vector3(hl - 0.1, 0.006, 0.004))  # panel joint
	# The glass display half: a frame, glass front and top, a shelf, jars of sweets inside.
	k.box("metal", Color(0.7, 0.7, 0.7), Vector3(hl * 0.5, 0.35, z1 * 0.5), Vector3(hl - 0.04, 0.012, z1 - 0.06))
	k.box("glass", Color(0.7, 0.8, 0.8, 0.25), Vector3(hl * 0.5, 0.55, z1 - 0.01), Vector3(hl - 0.04, 0.8, 0.006))
	for x: float in [0.02, hl - 0.02]:
		k.box("metal", Color(0.7, 0.7, 0.7), Vector3(x, 0.55, z1 - 0.012), Vector3(0.02, 0.8, 0.02))
	for i in 4:
		var p := Vector3(0.12 + i * 0.19, 0.356, z1 * 0.5)
		var sweet: Color = CARTON_INKS[(i * 3 + 1) % CARTON_INKS.size()]
		k.cyl("paint", sweet, p, p + Vector3(0, 0.13, 0), 0.055, -1.0, 10)
		k.lathe("glass", Color(0.8, 0.85, 0.85, 0.3), p, Vector3.UP,
			PackedVector2Array([Vector2(0.065, 0.0), Vector2(0.065, 0.18), Vector2(0.045, 0.2), Vector2(0.0, 0.2)]), 12)
		k.cyl("plastic_gloss", Color(0.8, 0.15, 0.1), p + Vector3(0, 0.2, 0), p + Vector3(0, 0.225, 0), 0.05, -1.0, 10)
	# Top: laminate with an aluminium edge strip.
	k.box("plastic_gloss", top, Vector3(0, COUNTER_H + 0.012, z1 * 0.5 + 0.02), Vector3(COUNTER_LONG + 0.04, 0.024, z1 + 0.04))
	k.box("metal", Color(0.72, 0.72, 0.72), Vector3(0, COUNTER_H + 0.012, z1 + 0.042), Vector3(COUNTER_LONG + 0.04, 0.026, 0.004))
	var y := COUNTER_H + 0.024
	# A weighing scale: grey body, a small green display, a steel pan.
	k.box("plastic_gloss", Color(0.82, 0.82, 0.8), Vector3(-0.45, y + 0.04, 0.32), Vector3(0.3, 0.08, 0.32))
	k.box("plastic_gloss", Color(0.1, 0.1, 0.1), Vector3(-0.45, y + 0.06, 0.481), Vector3(0.14, 0.035, 0.004))
	k.box("paint", Color(0.3, 0.9, 0.4), Vector3(-0.45, y + 0.06, 0.4835), Vector3(0.1, 0.02, 0.002))
	k.box("metal_bright", Color(0.8, 0.8, 0.8), Vector3(-0.45, y + 0.085, 0.31), Vector3(0.26, 0.006, 0.24))
	# The till: a steel cash box, a notebook and a call bell.
	k.box("metal", Color(0.3, 0.35, 0.4), Vector3(0.45, y + 0.05, 0.2), Vector3(0.34, 0.1, 0.26))
	k.box("metal_dark", Color(0.15, 0.15, 0.15), Vector3(0.45, y + 0.06, 0.331), Vector3(0.06, 0.02, 0.004))   # handle
	k.box("paint_matte", Color(0.9, 0.88, 0.8), Vector3(0.05, y + 0.006, 0.38), Vector3(0.15, 0.012, 0.21), Basis(Vector3.UP, 0.2))
	k.box("paint_matte", Color(0.2, 0.25, 0.55), Vector3(0.05, y + 0.0125, 0.38), Vector3(0.15, 0.001, 0.21), Basis(Vector3.UP, 0.2))
	k.lathe("metal_bright", Color(0.82, 0.8, 0.7), Vector3(0.25, y, 0.45), Vector3.UP,
		PackedVector2Array([Vector2(0.04, 0.0), Vector2(0.04, 0.008), Vector2(0.038, 0.03), Vector2(0.025, 0.05), Vector2(0.006, 0.058),
		Vector2(0.006, 0.066), Vector2(0.0, 0.068)]), 12)
