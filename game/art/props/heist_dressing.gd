class_name HeistDressing
extends RefCounted
## What makes a heist target's rooms look used (C-15, D-3019): on the walls between the furniture, on the floor and
## under the ceiling. Drawn into the room's own mesh by HeistRooms.dress, on phones only. Looks only: nothing collides, so
## up to head height everything lies flat on the floor or within a hand of the wall. The same room always gets the same things.

const INK := Color(0.045, 0.05, 0.055)
const PAPER := Color(0.6, 0.59, 0.54)
const STEEL := Color(0.3, 0.31, 0.32)
const DARK := Color(0.03, 0.031, 0.034)
const BRASS := Color(0.42, 0.29, 0.09)
const YELLOW := Color(0.5, 0.33, 0.02)

## Wall pieces: id → [width, lowest point, highest point] in metres. Below 2.2 m none is deeper than DEEP.
const DEEP := 0.13
const WALL := {
	"window": [2.4, 0.85, 2.75], "board": [1.9, 0.95, 2.15], "clock": [0.4, 2.15, 2.6], "ac": [1.05, 2.0, 2.85], "frames": [1.5, 1.35, 2.1],
	"poster": [0.62, 1.2, 2.1], "charts": [1.7, 1.2, 2.15], "panel": [0.95, 0.75, 3.7], "hose": [0.8, 0.95, 1.95], "pipes": [0.7, 0.0, 3.75],
	"safety": [1.5, 1.35, 2.05], "number": [1.3, 1.45, 2.65], "bumper": [2.2, 0.25, 0.55], "sconce": [0.45, 1.75, 2.5], "crest": [1.5, 1.4, 3.05],
	"arch": [2.1, 0.02, 3.05], "drape": [1.1, 1.3, 3.2], "clock_big": [1.1, 1.95, 3.05], "valves": [1.5, 0.55, 1.75], "ring": [0.85, 1.25, 2.15],
	"muster": [1.2, 1.4, 2.1], "cable": [2.0, 2.3, 2.75], "axe": [0.6, 1.15, 1.95], "meter": [1.3, 0.9, 3.4], "bills": [1.9, 0.9, 2.3],
	"cage": [0.35, 2.2, 2.6], "coats": [1.7, 0.7, 1.95], "keys": [0.8, 1.2, 1.9], "drawings": [1.8, 1.15, 2.2], "plaque": [1.3, 1.3, 2.05],
	"canvas": [2.6, 1.3, 2.9], "ledge": [1.8, 1.45, 2.1], "bunklamp": [0.4, 1.55, 1.8],
}

## Room → [wall pieces in order, floor, ceiling].
const ROOMS := {
	"street_door": [["arch", "sconce", "crest", "drape", "clock_big"], "medallion", "ring"],
	"lobby": [["arch", "sconce", "clock_big", "drape", "crest", "sconce"], "medallion", "ring"],
	"teller_hall": [["sconce", "crest", "arch", "drape", "clock_big"], "medallion", "ring"],
	"manager_office": [["window", "frames", "sconce", "canvas", "clock"], "rug", "ring"],
	"staff_room": [["window", "poster", "clock", "coats", "ledge", "ac"], "mats", "tiles"],
	"security_room": [["board", "keys", "clock", "panel", "ac", "poster"], "mats", "tiles"],
	"corridor": [["window", "frames", "poster", "clock", "charts", "safety"], "runner", "tiles"],
	"antechamber": [["sconce", "crest", "arch", "clock_big"], "medallion", "ring"],
	"vault": [["number", "panel", "safety", "cage"], "lanes", "duct"],
	"roof_hatch": [["pipes", "panel", "safety", "hose", "number"], "lanes", "duct"],
	"server_room": [["panel", "ac", "clock", "charts", "ac"], "lanes", "tiles"],
	"loading_dock": [["bumper", "number", "hose", "panel", "safety", "clock"], "lanes", "duct"],
	"yard": [["bills", "cage", "meter", "pipes", "number"], "bays", ""],
	"office": [["window", "board", "clock", "charts", "ac", "frames"], "mats", "tiles"],
	"storage_a": [["number", "bumper", "safety", "panel"], "lanes", "duct"],
	"storage_b": [["number", "bumper", "hose", "safety"], "lanes", "duct"],
	"guard_hut": [["window", "keys", "board", "clock", "poster", "ac"], "mats", "tiles"],
	"locker_room": [["poster", "pipes", "clock", "coats"], "mats", "duct"],
	"cold_room": [["number", "pipes", "safety"], "lanes", "duct"],
	"strong_room": [["number", "panel", "cage", "safety"], "lanes", "duct"],
	"side_gate": [["bills", "cage", "meter", "number", "pipes"], "bays", ""],
	"front": [["arch", "sconce", "canvas", "drape", "sconce"], "rug", "ring"],
	"showroom": [["arch", "sconce", "crest", "drape", "canvas"], "rug", "ring"],
	"gem_lab": [["charts", "clock", "panel", "ledge", "ac"], "mats", "tiles"],
	"back_office": [["window", "board", "ac", "clock", "charts", "frames"], "mats", "tiles"],
	"cloakroom": [["coats", "arch", "coats", "clock", "coats"], "rug", "tiles"],
	"cctv_room": [["board", "keys", "clock", "charts", "ac", "panel"], "mats", "tiles"],
	"strong_gate": [["sconce", "crest", "clock_big", "plaque"], "medallion", "ring"],
	"service_lift": [["bumper", "number", "panel", "safety", "pipes"], "lanes", "duct"],
	"gangway": [["ring", "muster", "valves", "cage"], "deck", ""],
	"deck": [["ring", "valves", "muster", "cage", "number"], "deck", ""],
	"bridge": [["window", "charts", "clock", "cable", "panel"], "mats", "duct"],
	"crew_quarters": [["bunklamp", "poster", "coats", "cable", "ring", "clock"], "mats", "duct"],
	"galley": [["ledge", "clock", "valves", "cable", "poster"], "mats", "duct"],
	"cargo_hold": [["number", "cable", "ring", "axe", "valves"], "lanes", "duct"],
	"engine_room": [["valves", "pipes", "panel", "cable", "axe"], "lanes", "duct"],
	"captain_cabin": [["drawings", "clock", "frames", "ledge", "sconce"], "rug", "ring"],
	"ship_safe": [["cable", "panel", "number", "axe"], "lanes", "duct"],
	"lifeboat": [["ring", "muster", "cage", "axe"], "deck", ""],
	"main_hall": [["drape", "crest", "sconce", "clock_big", "drape"], "medallion", "ring"],
	"gallery_east": [["canvas", "plaque", "canvas"], "rug", "track"],
	"gallery_west": [["canvas", "plaque", "canvas"], "rug", "track"],
	"archive": [["ledge", "drawings", "clock", "charts", "ledge"], "runner", "tiles"],
	"control_room": [["board", "keys", "clock", "charts", "ac"], "mats", "tiles"],
	"restoration_lab": [["drawings", "ledge", "clock", "panel", "drawings"], "mats", "tiles"],
	"exhibit_gate": [["plaque", "sconce", "drape", "crest"], "medallion", "ring"],
	"skylight": [["pipes", "number", "panel", "hose", "safety"], "lanes", "duct"],
}


## The wall pieces for one stretch of wall `l` long (local x from −l/2): [{id, x}]. `busy` = [x0, x1, height taken up to]
## for the doors and the furniture standing there.
static func hang(ids: Array, l: float, busy: Array, rng: RandomNumberGenerator) -> Array:
	var out := []
	if ids.is_empty():
		return out
	var i := rng.randi() % ids.size()
	var x := -l * 0.5 + rng.randf_range(0.3, 0.9)
	var misses := 0
	while x < l * 0.5 - 0.3:
		var id: String = ids[i % ids.size()]
		var s: Array = WALL[id]
		var free := x + float(s[0]) < l * 0.5 - 0.25
		for b: Array in busy:
			if x < b[1] + 0.12 and x + s[0] > b[0] - 0.12 and s[1] < b[2] + 0.1:
				free = false
		if free:
			out.append({"id": id, "x": x + float(s[0]) * 0.5})
			x += s[0] + rng.randf_range(0.7, 1.5)
			i += 1
			misses = 0
		else:
			misses += 1
			i += 1
			if misses % ids.size() == 0:
				x += 0.25
	return out


## A flat bar of glowing or painted colour is all most of these are made of.
static func _b(k: PartKit, bucket: String, col: Color, at: Vector3, size: Vector3, turn := 0.0) -> void:
	k.box(bucket, col, at, size, Basis(Vector3.BACK, turn) if turn != 0.0 else Basis())


static func _frame(k: PartKit, bucket: String, col: Color, c: Vector3, w: float, h: float, t: float, d: float) -> void:
	for s: float in [-1.0, 1.0]:
		_b(k, bucket, col, c + Vector3(0, s * (h - t) * 0.5, d * 0.5), Vector3(w, t, d))
		_b(k, bucket, col, c + Vector3(s * (w - t) * 0.5, 0, d * 0.5), Vector3(t, h - t * 2.0, d))


## One wall piece, its middle at x = 0 on the wall's face, the floor at y = 0, +z into the room. `glow` = the room's lamp surface.
static func wall_piece(k: PartKit, id: String, v: int, glow: String) -> void:
	match id:
		"window": _window(k, v, glow)
		"board": _board(k, v)
		"clock":
			k.push(Transform3D(Basis(), Vector3(0, 0.12, 0)))
			RoomParts._clock(k)
			k.pop()
		"ac": _ac(k)
		"frames":
			for i in 3:
				var c := Vector3(-0.5 + i * 0.5, 1.72 + 0.05 * (i % 2), 0)
				_b(k, "paint_matte", PAPER, c + Vector3(0, 0, 0.012), Vector3(0.34, 0.44, 0.004))
				_frame(k, "wood", Color(0.1, 0.06, 0.03) if (v + i) % 2 else Color(0.03, 0.03, 0.03), c, 0.38, 0.48, 0.025, 0.026)
				for r in 5:
					_b(k, "paint_matte", INK, c + Vector3(0, 0.12 - r * 0.045, 0.015), Vector3(0.24 - 0.04 * (r % 3), 0.008, 0.001))
				k.cyl("paint_matte", BRASS, c + Vector3(0.09, -0.15, 0.013), c + Vector3(0.09, -0.15, 0.016), 0.028, -1.0, 12)
		"poster": _poster(k, v)
		"charts": _charts(k, v)
		"panel": _panel(k, v)
		"hose": _hose(k)
		"pipes": _pipes(k, v)
		"safety":
			for i in 3:
				_safety_sign(k, Vector3(-0.5 + i * 0.5, 1.7, 0), (v + i) % 4)
		"number": _number(k, v)
		"bumper":
			_b(k, "rubber", Color(0.02, 0.02, 0.02), Vector3(0, 0.4, 0.045), Vector3(2.2, 0.2, 0.09))
			for i in 8:
				_b(k, "paint", YELLOW, Vector3(-0.98 + i * 0.28, 0.4, 0.0915), Vector3(0.07, 0.17, 0.003), 0.0)
			for i in 5:
				k.cyl("metal", STEEL, Vector3(-0.98 + i * 0.49, 0.4, 0.09), Vector3(-0.98 + i * 0.49, 0.4, 0.096), 0.022, -1.0, 8)
		"sconce": _sconce(k, glow)
		"crest": _crest(k)
		"arch": _arch(k)
		"drape": _drape(k, v)
		"clock_big": _clock_big(k)
		"valves": _valves(k, v)
		"ring": _ring(k)
		"muster":
			_b(k, "paint", Color(0.01, 0.14, 0.06), Vector3(0, 1.75, 0.008), Vector3(1.2, 0.62, 0.016))
			_frame(k, "paint", PAPER, Vector3(0, 1.75, 0.014), 1.14, 0.56, 0.02, 0.005)
			k.words("paint", PAPER, "MUSTER", Vector3(0.2, 1.87, 0.0175), Vector3.RIGHT, Vector3.UP, 0.14)
			k.words("paint", PAPER, "STATION %d" % (v + 1), Vector3(0.2, 1.65, 0.0175), Vector3.RIGHT, Vector3.UP, 0.12)
			for i in 4:
				var a := i * PI * 0.5
				k.plate("paint", PAPER, Vector3(-0.38, 1.75, 0.0165), Vector3(cos(a), sin(a), 0), Vector3(-sin(a), cos(a), 0),
					PackedVector2Array([Vector2(0.05, -0.05), Vector2(0.11, -0.05), Vector2(0.11, -0.09), Vector2(0.17, 0), Vector2(0.11, 0.09), Vector2(0.11, 0.05), Vector2(0.05, 0.05)]), 0.002)
		"cable":
			_b(k, "metal", STEEL, Vector3(0, 2.38, 0.07), Vector3(2.0, 0.03, 0.14))
			_b(k, "metal", STEEL, Vector3(0, 2.42, 0.138), Vector3(2.0, 0.08, 0.006))
			for i in 5:
				k.cyl("rubber", [DARK, Color(0.1, 0.1, 0.1), Color(0.14, 0.03, 0.02), DARK, Color(0.03, 0.05, 0.12)][i], Vector3(-1.0, 2.415, 0.025 + i * 0.022), Vector3(1.0, 2.415, 0.025 + i * 0.022), 0.0095, -1.0, 6)
			for s: float in [-0.8, 0.8]:
				_b(k, "metal", STEEL.darkened(0.3), Vector3(s, 2.48, 0.012), Vector3(0.05, 0.34, 0.024))
				k.tube("rubber", DARK, PackedVector3Array([Vector3(s, 2.4, 0.03), Vector3(s + 0.03, 2.6, 0.02), Vector3(s, 2.74, 0.02)]), 0.009, 5)
		"axe":
			_b(k, "paint", Color(0.32, 0.02, 0.015), Vector3(0, 1.55, 0.012), Vector3(0.6, 0.8, 0.024))
			_frame(k, "paint", Color(0.32, 0.02, 0.015), Vector3(0, 1.55, 0.02), 0.6, 0.8, 0.045, 0.08)
			k.cyl("wood", Color(0.3, 0.17, 0.07), Vector3(-0.1, 1.24, 0.055), Vector3(0.1, 1.84, 0.055), 0.017, 0.014, 10)
			k.plate("paint", Color(0.38, 0.02, 0.015), Vector3(0.07, 1.78, 0.045), Vector3(0.95, -0.3, 0), Vector3(0.3, 0.95, 0),
				PackedVector2Array([Vector2(-0.16, 0.0), Vector2(0.03, -0.045), Vector2(0.15, -0.09), Vector2(0.15, 0.08), Vector2(0.03, 0.04)]), 0.02)
			k.words("paint", PAPER, "BREAK GLASS", Vector3(0, 1.2, 0.103), Vector3.RIGHT, Vector3.UP, 0.055)
		"meter": _meters(k)
		"bills": _bills(k, v)
		"cage":
			k.blob("metal_dark", DARK, Vector3(0, 2.4, 0.03), Vector3(0.15, 0.1, 0.05), Basis(), 0.6, 14, 6)
			k.blob(glow, Color.WHITE, Vector3(0, 2.4, 0.075), Vector3(0.11, 0.065, 0.05), Basis(), 0.8, 12, 6)
			for i in 3:
				k.tube("metal_dark", DARK, PackedVector3Array([Vector3(-0.07 + i * 0.07, 2.31, 0.04), Vector3(-0.07 + i * 0.07, 2.35, 0.14), Vector3(-0.07 + i * 0.07, 2.45, 0.14), Vector3(-0.07 + i * 0.07, 2.49, 0.04)]), 0.005, 4, false)
		"coats": _coats(k, v)
		"keys": _keys(k)
		"drawings": _drawings(k, v)
		"plaque":
			_b(k, "paint_matte", Color(0.55, 0.53, 0.47), Vector3(0, 1.68, 0.01), Vector3(1.3, 0.72, 0.02))
			k.words("paint_matte", INK, ["THE PORT, 1890", "THE FERRY YEARS", "SALT AND IRON"][v % 3], Vector3(0, 1.92, 0.0215), Vector3.RIGHT, Vector3.UP, 0.075)
			for i in 9:
				var w := 0.52 - 0.07 * ((i * 5 + v) % 3)
				for s: float in [-1.0, 1.0]:
					_b(k, "paint_matte", INK.lightened(0.08), Vector3(s * 0.3 - (0.52 - w) * 0.5, 1.8 - i * 0.045, 0.0215), Vector3(w, 0.011, 0.001))
		"canvas":
			k.push(Transform3D(Basis(), Vector3(0, 2.1, 0)))
			HeistRoomParts.painting(k, 2.1, 1.25, v + 2)
			k.pop()
			_b(k, "paint", BRASS, Vector3(0, 1.36, 0.008), Vector3(0.26, 0.07, 0.006))
		"ledge": _ledge(k, v)
		"bunklamp":
			_b(k, "paint", PAPER, Vector3(0, 1.68, 0.03), Vector3(0.34, 0.07, 0.05))
			_b(k, glow, Color.WHITE, Vector3(0, 1.64, 0.035), Vector3(0.3, 0.012, 0.035))


## A window on the night: a dark pane with the lit windows across the road, venetian blinds half down, a sill.
static func _window(k: PartKit, v: int, glow: String) -> void:
	var c := Vector3(0, 1.8, 0)
	_b(k, "plastic_gloss", Color(0.008, 0.013, 0.03), c + Vector3(0, 0, 0.004), Vector3(2.2, 1.7, 0.008))
	for i in 34:                                              # a tower across the road: rows of windows, some lit
		var col := i % 8
		var row := i / 8
		if (i * 7 + v * 5) % 11 < 4:
			_b(k, glow, Color.WHITE, Vector3(-0.92 + col * 0.13 + (1.1 if (i + v) % 3 == 0 else 0.0), 1.06 + row * 0.15, 0.0085), Vector3(0.07, 0.045, 0.001))
	_frame(k, "paint", Color(0.5, 0.5, 0.47), c, 2.4, 1.86, 0.07, 0.05)
	for x: float in [-0.37, 0.37]:
		_b(k, "paint", Color(0.5, 0.5, 0.47), c + Vector3(x, 0, 0.022), Vector3(0.045, 1.72, 0.044))
	var low := [0.55, 0.95, 0.3][v % 3] as float
	var n := int(low / 0.05)
	for i in n:
		_b(k, "paint_matte", Color(0.5, 0.49, 0.44), Vector3(0, 2.6 - i * 0.05, 0.064), Vector3(2.16, 0.004, 0.036))
		_b(k, "paint_matte", Color(0.44, 0.43, 0.39), Vector3(0, 2.586 - i * 0.05, 0.05), Vector3(2.16, 0.022, 0.004))
	_b(k, "paint", Color(0.5, 0.49, 0.45), Vector3(0, 2.66, 0.055), Vector3(2.24, 0.06, 0.07))
	_b(k, "paint", Color(0.5, 0.49, 0.45), Vector3(0, 2.58 - n * 0.05, 0.062), Vector3(2.18, 0.03, 0.04))
	k.cyl("cloth", Color(0.5, 0.49, 0.45), Vector3(0.95, 2.64, 0.092), Vector3(0.95, 1.45, 0.092), 0.003, -1.0, 4, false)
	_b(k, "paint", Color(0.52, 0.51, 0.47), Vector3(0, 0.865, 0.06), Vector3(2.5, 0.035, 0.12))


## A whiteboard: a plan of boxes and arrows, magnets, pens on the tray.
static func _board(k: PartKit, v: int) -> void:
	_b(k, "plastic_gloss", Color(0.66, 0.67, 0.66), Vector3(0, 1.58, 0.012), Vector3(1.84, 1.1, 0.016))
	_frame(k, "metal", STEEL.lightened(0.2), Vector3(0, 1.58, 0), 1.9, 1.16, 0.03, 0.03)
	var inks := [Color(0.02, 0.05, 0.25), Color(0.3, 0.02, 0.02), Color(0.02, 0.02, 0.02)]
	var rng := RandomNumberGenerator.new()
	rng.seed = 31 + v
	for i in 5:
		var c := Vector3(-0.65 + i * 0.32, 1.78 - 0.22 * (i % 2), 0.021)
		_frame(k, "paint_matte", inks[i % 3], c, 0.24, 0.14, 0.006, 0.0006)
		if i < 4:
			_b(k, "paint_matte", inks[2], c + Vector3(0.16, -0.1 if i % 2 == 0 else 0.1, 0.0004), Vector3(0.14, 0.006, 0.0006), -0.9 if i % 2 == 0 else 0.9)
	for i in 6:
		var w := rng.randf_range(0.3, 0.75)
		_b(k, "paint_matte", inks[i % 2 * 2], Vector3(-0.78 + w * 0.5, 1.36 - i * 0.045, 0.021), Vector3(w, 0.009, 0.0006), rng.randf_range(-0.01, 0.01))
	for i in 2:
		_b(k, "paint_matte", [Color(0.6, 0.5, 0.08), PAPER][i], Vector3(0.45 + i * 0.25, 1.3 + 0.05 * i, 0.021), Vector3(0.16, 0.2, 0.001), 0.06 - 0.1 * i)
		k.cyl("plastic_gloss", inks[i], Vector3(0.45 + i * 0.25, 1.38 + 0.05 * i, 0.021), Vector3(0.45 + i * 0.25, 1.38 + 0.05 * i, 0.03), 0.014, -1.0, 10)
	_b(k, "metal", STEEL.lightened(0.2), Vector3(0, 0.99, 0.05), Vector3(1.0, 0.012, 0.08))
	for i in 3:
		k.cyl("plastic_gloss", inks[i], Vector3(-0.3 + i * 0.17, 1.005, 0.05), Vector3(-0.18 + i * 0.17, 1.005, 0.055), 0.008, -1.0, 8)


## A split air conditioner high on the wall, its pipe in a white channel, a drip mark under it.
static func _ac(k: PartKit) -> void:
	k.loft("plastic_gloss", Color(0.6, 0.6, 0.57), PackedVector3Array([Vector3(-0.5, 2.67, 0.11), Vector3(0.5, 2.67, 0.11)]),
		[Vector4(0.11, 0.155, 0.35, 0), Vector4(0.11, 0.155, 0.35, 0)], Vector3.BACK, 16)
	_b(k, "metal_dark", DARK, Vector3(0, 2.535, 0.15), Vector3(0.86, 0.012, 0.06))
	for i in 3:
		_b(k, "plastic_gloss", Color(0.5, 0.5, 0.48), Vector3(0, 2.66 + i * 0.035, 0.216), Vector3(0.92, 0.004, 0.006))
	_b(k, "plastic_gloss", Color(0.02, 0.2, 0.05), Vector3(0.42, 2.6, 0.216), Vector3(0.02, 0.008, 0.003))
	_b(k, "paint", Color(0.55, 0.55, 0.52), Vector3(-0.47, 2.0 + 0.24, 0.015), Vector3(0.06, 0.45, 0.03))


static func _poster(k: PartKit, v: int) -> void:
	var c := Vector3(0, 1.65, 0)
	var ground: Color = [Color(0.03, 0.12, 0.2), Color(0.35, 0.14, 0.02), Color(0.04, 0.17, 0.1), Color(0.4, 0.3, 0.06)][v % 4]
	_b(k, "paint_matte", PAPER, c + Vector3(0, 0, 0.003), Vector3(0.62, 0.88, 0.003))
	_b(k, "paint_matte", ground, c + Vector3(0, 0.08, 0.0052), Vector3(0.56, 0.66, 0.002))
	match v % 4:
		0:                                                       # the city at night
			for i in 7:
				_b(k, "paint_matte", INK, c + Vector3(-0.24 + i * 0.08, -0.13 + 0.05 * ((i * 3) % 4), 0.0068), Vector3(0.07, 0.24 + 0.1 * ((i * 3) % 4), 0.001))
			k.cyl("paint_matte", PAPER, c + Vector3(0.14, 0.28, 0.0062), c + Vector3(0.14, 0.28, 0.0072), 0.06, -1.0, 18)
		1:                                                       # lift with your knees
			k.cyl("paint_matte", PAPER, c + Vector3(-0.08, 0.27, 0.0062), c + Vector3(-0.08, 0.27, 0.0072), 0.05, -1.0, 16)
			_b(k, "paint_matte", PAPER, c + Vector3(-0.1, 0.1, 0.0068), Vector3(0.09, 0.24, 0.001), 0.2)
			_b(k, "paint_matte", PAPER, c + Vector3(-0.02, -0.04, 0.0068), Vector3(0.2, 0.07, 0.001))
			_b(k, "paint_matte", PAPER, c + Vector3(0.05, -0.13, 0.0068), Vector3(0.07, 0.2, 0.001))
			_b(k, "paint_matte", YELLOW, c + Vector3(0.16, 0.08, 0.0068), Vector3(0.18, 0.16, 0.001))
		2:                                                       # tea
			_b(k, "paint_matte", PAPER, c + Vector3(-0.02, 0.0, 0.0068), Vector3(0.24, 0.2, 0.001))
			k.torus("paint_matte", PAPER, c + Vector3(0.13, 0.01, 0.006), Vector3.BACK, 0.05, 0.004, 14, 4)
			for i in 3:
				_b(k, "paint_matte", PAPER, c + Vector3(-0.09 + i * 0.07, 0.2 + 0.02 * (i % 2), 0.0068), Vector3(0.012, 0.12, 0.001), 0.25)
		_:                                                       # the harbour ferry
			_b(k, "paint_matte", Color(0.03, 0.1, 0.16), c + Vector3(0, -0.13, 0.0066), Vector3(0.56, 0.24, 0.001))
			k.plate("paint_matte", PAPER, c + Vector3(0, -0.06, 0.0072), Vector3.RIGHT, Vector3.UP, PackedVector2Array([Vector2(-0.2, 0.06), Vector2(-0.15, -0.03), Vector2(0.17, -0.03), Vector2(0.22, 0.06)]), 0.001)
			_b(k, "paint_matte", INK, c + Vector3(0.0, 0.05, 0.0072), Vector3(0.2, 0.07, 0.001))
	k.words("paint_matte", INK, ["NIGHT SHIFT", "BEND YOUR KNEES", "TEA TILL TWO", "TAKE THE FERRY"][v % 4], c + Vector3(0, -0.34, 0.0052), Vector3.RIGHT, Vector3.UP, 0.055)
	for s: float in [-1.0, 1.0]:
		_b(k, "plastic_gloss", Color(0.5, 0.5, 0.46), c + Vector3(s * 0.27, 0.42, 0.006), Vector3(0.09, 0.025, 0.001), s * 0.5)


## Sheets pinned in a row: a wall planner with its coloured blocks and two graphs.
static func _charts(k: PartKit, v: int) -> void:
	_b(k, "paint_matte", PAPER, Vector3(-0.35, 1.68, 0.004), Vector3(1.0, 0.85, 0.003))
	_b(k, "paint_matte", Color(0.25, 0.03, 0.03), Vector3(-0.35, 2.06, 0.0062), Vector3(1.0, 0.08, 0.001))
	for r in 7:
		_b(k, "paint_matte", INK.lightened(0.2), Vector3(-0.35, 1.97 - r * 0.1, 0.0062), Vector3(0.94, 0.003, 0.001))
		for cidx in 3:
			var w := 0.08 + 0.05 * ((r * 3 + cidx * 5 + v) % 4)
			var c: Color = [Color(0.03, 0.15, 0.3), Color(0.35, 0.2, 0.02), Color(0.04, 0.2, 0.08)][(r + cidx + v) % 3]
			_b(k, "paint_matte", c, Vector3(-0.72 + cidx * 0.3 + 0.03 * (r % 3), 1.92 - r * 0.1, 0.0064), Vector3(w, 0.055, 0.001))
	for g in 2:
		var c := Vector3(0.5 + 0.02 * g, 1.9 - g * 0.44, 0)
		_b(k, "paint_matte", PAPER * 1.08, c + Vector3(0, 0, 0.004), Vector3(0.44, 0.36, 0.003), 0.02 - 0.04 * g)
		for i in 6:
			_b(k, "paint_matte", Color(0.03, 0.13, 0.26), c + Vector3(-0.15 + i * 0.06, -0.1 + 0.015 * ((i * 7 + v + g) % 9), 0.0064), Vector3(0.035, 0.05 + 0.03 * ((i * 7 + v + g) % 9), 0.001))


## An electrical distribution board: a grey cabinet with its door ajar on rows of breakers, conduits up the wall.
static func _panel(k: PartKit, v: int) -> void:
	var grey := Color(0.27, 0.29, 0.28)
	_b(k, "paint", grey, Vector3(0, 1.38, 0.05), Vector3(0.9, 1.2, 0.1))
	if v % 2 == 0:
		_b(k, "metal_dark", DARK, Vector3(0, 1.38, 0.101), Vector3(0.78, 1.08, 0.003))
		for r in 4:
			_b(k, "plastic_gloss", Color(0.45, 0.45, 0.42), Vector3(0, 1.77 - r * 0.25, 0.105), Vector3(0.68, 0.12, 0.008))
			for i in 10:
				_b(k, "plastic_gloss", DARK if (i + r) % 6 else Color(0.3, 0.02, 0.01), Vector3(-0.3 + i * 0.066, 1.77 - r * 0.25 + 0.012, 0.113), Vector3(0.022, 0.035, 0.012))
	else:
		_b(k, "paint", grey.lightened(0.08), Vector3(0, 1.38, 0.106), Vector3(0.84, 1.14, 0.012))
		_b(k, "metal", STEEL, Vector3(0.33, 1.38, 0.115), Vector3(0.03, 0.14, 0.012))
		k.plate("paint", YELLOW, Vector3(-0.05, 1.62, 0.112), Vector3.RIGHT, Vector3.UP, PackedVector2Array([Vector2(-0.12, -0.09), Vector2(0.12, -0.09), Vector2(0, 0.12)]), 0.003)
		_b(k, "paint", INK, Vector3(-0.05, 1.605, 0.1165), Vector3(0.022, 0.09, 0.001), 0.25)
		k.words("paint", PAPER, "415 V", Vector3(-0.05, 1.46, 0.1125), Vector3.RIGHT, Vector3.UP, 0.06)
	for i in 4:
		k.cyl("metal", STEEL, Vector3(-0.3 + i * 0.2, 1.98, 0.04), Vector3(-0.3 + i * 0.2, 3.7, 0.04), 0.016, -1.0, 7, false)
	for y: float in [2.4, 3.2]:
		_b(k, "metal", STEEL.darkened(0.3), Vector3(0, y, 0.03), Vector3(0.75, 0.03, 0.06))


## A fire hose on its reel in a red ring, the valve and the nozzle.
static func _hose(k: PartKit) -> void:
	var c := Vector3(0, 1.38, 0.01)
	k.cyl("paint", Color(0.3, 0.02, 0.015), c, c + Vector3(0, 0, 0.012), 0.4, -1.0, 32)
	for i in 4:
		k.torus("rubber", Color(0.03, 0.03, 0.03), c + Vector3(0, 0, 0.055), Vector3.BACK, 0.33 - i * 0.048, 0.024, 22, 5)
	k.torus("paint", Color(0.36, 0.02, 0.015), c + Vector3(0, 0, 0.09), Vector3.BACK, 0.385, 0.013, 24, 4)
	k.cyl("paint", Color(0.36, 0.02, 0.015), c, c + Vector3(0, 0, 0.1), 0.1, -1.0, 18)
	k.cyl("paint", BRASS, c + Vector3(0, 0, 0.1), c + Vector3(0, 0, 0.12), 0.035, -1.0, 12)
	k.tube("rubber", Color(0.03, 0.03, 0.03), PackedVector3Array([c + Vector3(0.33, 0, 0.06), c + Vector3(0.35, -0.2, 0.07), c + Vector3(0.3, -0.36, 0.07)]), 0.02, 8)
	k.cyl("paint", BRASS, c + Vector3(0.3, -0.36, 0.07), c + Vector3(0.28, -0.42, 0.07), 0.022, 0.012, 10)
	_b(k, "paint", Color(0.3, 0.02, 0.015), Vector3(0, 1.99 - 0.25 + 0.14, 0.006), Vector3(0.24, 0.1, 0.01))
	k.words("paint", PAPER, "HOSE", Vector3(0, 1.88, 0.012), Vector3.RIGHT, Vector3.UP, 0.06)


## Two pipes from floor to ceiling with brackets, a valve wheel and the stain of an old leak.
static func _pipes(k: PartKit, v: int) -> void:
	var cols := [Color(0.27, 0.28, 0.27), Color(0.04, 0.13, 0.17)]
	for i in 2:
		var x := -0.14 + i * 0.26
		var r := 0.05 - 0.014 * i
		k.cyl("paint", cols[i], Vector3(x, 0.0, 0.075), Vector3(x, 3.75, 0.075), r, -1.0, 12, false)
		for y: float in [0.5, 1.9, 3.2]:
			_b(k, "metal", STEEL.darkened(0.3), Vector3(x, y, 0.035), Vector3(r * 2.6, 0.035, 0.07))
		for y: float in [1.2, 2.7]:
			k.cyl("paint", cols[i].darkened(0.2), Vector3(x, y - 0.025, 0.075), Vector3(x, y + 0.025, 0.075), r + 0.016, -1.0, 12)
	k.torus("paint", Color(0.35, 0.03, 0.02), Vector3(0.12, 1.38 + 0.1 * (v % 2), 0.12), Vector3.BACK, 0.055, 0.007, 18, 5)
	for i in 3:
		_b(k, "paint_matte", Color(0.12, 0.1, 0.075), Vector3(-0.14 + i * 0.05, 0.75 - i * 0.12, 0.002), Vector3(0.035, 0.85 - i * 0.2, 0.002))


## Blue, yellow, red and green safety signs, without words.
static func _safety_sign(k: PartKit, c: Vector3, kind: int) -> void:
	_b(k, "paint", PAPER, c + Vector3(0, 0, 0.004), Vector3(0.38, 0.5, 0.006))
	match kind:
		0:                                                       # wear a helmet
			k.cyl("paint", Color(0.01, 0.07, 0.26), c + Vector3(0, 0.05, 0.007), c + Vector3(0, 0.05, 0.009), 0.155, -1.0, 28)
			k.cyl("paint", PAPER, c + Vector3(0, 0.02, 0.009), c + Vector3(0, 0.02, 0.0105), 0.06, -1.0, 18)
			_b(k, "paint", PAPER, c + Vector3(0, 0.08, 0.0115), Vector3(0.17, 0.03, 0.001))
		1:                                                       # look out
			k.plate("paint", YELLOW, c + Vector3(0, 0.04, 0.007), Vector3.RIGHT, Vector3.UP, PackedVector2Array([Vector2(-0.17, -0.12), Vector2(0.17, -0.12), Vector2(0, 0.18)]), 0.002)
			_b(k, "paint", INK, c + Vector3(0, 0.06, 0.0105), Vector3(0.024, 0.12, 0.001))
			_b(k, "paint", INK, c + Vector3(0, -0.035, 0.0105), Vector3(0.026, 0.026, 0.001))
		2:                                                       # don't
			k.annulus("paint", Color(0.35, 0.015, 0.01), c + Vector3(0, 0.05, 0.009), Vector3.BACK, 0.12, 0.155, 0.002)
			_b(k, "paint", Color(0.35, 0.015, 0.01), c + Vector3(0, 0.05, 0.0085), Vector3(0.27, 0.03, 0.001), -0.78)
			_b(k, "paint", INK, c + Vector3(-0.02, 0.05, 0.0078), Vector3(0.14, 0.022, 0.001))
		_:                                                       # this way out
			_b(k, "paint", Color(0.01, 0.16, 0.06), c + Vector3(0, 0.05, 0.008), Vector3(0.32, 0.3, 0.002))
			k.plate("paint", PAPER, c + Vector3(0, 0.05, 0.0095), Vector3.RIGHT, Vector3.UP,
				PackedVector2Array([Vector2(-0.1, -0.025), Vector2(0.02, -0.025), Vector2(0.02, -0.075), Vector2(0.11, 0), Vector2(0.02, 0.075), Vector2(0.02, 0.025), Vector2(-0.1, 0.025)]), 0.001)
	for i in 2:
		_b(k, "paint", INK, c + Vector3(0, -0.165 - i * 0.035, 0.0078), Vector3(0.28 - 0.08 * i, 0.014, 0.001))


## A bay number stencilled on the wall, a stripe under it.
static func _number(k: PartKit, v: int) -> void:
	var c := Color(0.42, 0.4, 0.34) if v % 2 else Color(0.35, 0.2, 0.03)
	k.words("paint_matte", c, ["A1", "B2", "C3", "D4", "E5", "F6", "G7"][v % 7], Vector3(0, 2.16, 0.004), Vector3.RIGHT, Vector3.UP, 0.8)
	_b(k, "paint_matte", c, Vector3(0, 1.56, 0.003), Vector3(1.3, 0.07, 0.002))
	for i in 4:
		_b(k, "paint_matte", c * 0.45, Vector3(-0.4 + i * 0.27, 1.9 + 0.12 * (i % 3), 0.0055), Vector3(0.1 + 0.03 * i, 0.012, 0.001), 0.15 * (i - 2))


## A brass wall lamp with a frosted glass bowl; it glows, the room's lamps light the room.
static func _sconce(k: PartKit, glow: String) -> void:
	k.lathe("paint", BRASS, Vector3(0, 2.0, 0), Vector3.BACK, PackedVector2Array([Vector2(0.09, 0.0), Vector2(0.085, 0.015), Vector2(0.05, 0.025), Vector2(0.03, 0.045), Vector2(0.0, 0.05)]), 20)
	k.tube("paint", BRASS, PackedVector3Array([Vector3(0, 2.0, 0.04), Vector3(0, 1.93, 0.1), Vector3(0, 1.98, 0.15), Vector3(0, 2.07, 0.15)]), 0.012, 8)
	k.lathe(glow, Color.WHITE, Vector3(0, 2.07, 0.15), Vector3.UP, PackedVector2Array([Vector2(0.03, 0.0), Vector2(0.075, 0.04), Vector2(0.105, 0.12), Vector2(0.1, 0.2)]), 20, 0.0, false)
	k.torus("paint", BRASS, Vector3(0, 2.27, 0.15), Vector3.UP, 0.101, 0.006, 20, 5)
	k.lathe("paint", BRASS, Vector3(0, 2.04, 0.15), Vector3.UP, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.04, 0.01), Vector2(0.045, 0.04), Vector2(0.03, 0.05)]), 16)


## The house's sign in brass: a ring, three towers standing in waves.
static func _crest(k: PartKit) -> void:
	var c := Vector3(0, 2.25, 0)
	k.cyl("wood", Color(0.075, 0.035, 0.02), c, c + Vector3(0, 0, 0.03), 0.72, -1.0, 40)
	k.torus("paint", BRASS, c + Vector3(0, 0, 0.035), Vector3.BACK, 0.7, 0.028, 36, 6)
	k.torus("paint", BRASS, c + Vector3(0, 0, 0.032), Vector3.BACK, 0.58, 0.008, 40, 5)
	for i in 3:
		var h: float = [0.42, 0.68, 0.5][i]
		_b(k, "paint", BRASS.lightened(0.1), c + Vector3(-0.22 + i * 0.22, -0.2 + h * 0.5, 0.045), Vector3(0.15, h, 0.03))
		for r in int(h / 0.1):
			_b(k, "wood", Color(0.05, 0.025, 0.015), c + Vector3(-0.22 + i * 0.22, -0.13 + r * 0.1, 0.061), Vector3(0.1, 0.03, 0.002))
	for r in 3:
		var pts := PackedVector3Array()
		for i in 13:
			pts.append(c + Vector3(-0.42 + 0.035 * r + i * (0.84 - 0.07 * r) / 12.0, -0.27 - r * 0.075 + 0.018 * sin(i * 1.6 + r), 0.045))
		k.tube("paint", BRASS, pts, 0.012, 6)


## A tall blind arch in two tones of stone, a dark mirror set in it.
static func _arch(k: PartKit) -> void:
	var stone := Color(0.4, 0.37, 0.31)
	var outer := PackedVector2Array([Vector2(-1.0, 0.0), Vector2(-1.0, 2.0)])
	var inner := PackedVector2Array([Vector2(-0.8, 0.22), Vector2(-0.8, 2.0)])
	for i in 17:
		var a := PI - PI * i / 16.0
		outer.append(Vector2(cos(a), 2.0 + sin(a)))
		inner.append(Vector2(cos(a) * 0.8, 2.0 + sin(a) * 0.8))
	outer.append_array(PackedVector2Array([Vector2(1.0, 2.0), Vector2(1.0, 0.0)]))
	inner.append_array(PackedVector2Array([Vector2(0.8, 2.0), Vector2(0.8, 0.22)]))
	k.plate("paint_matte", stone, Vector3(0, 0.02, 0.0), Vector3.RIGHT, Vector3.UP, outer, 0.05)
	k.plate("plastic_gloss", Color(0.1, 0.135, 0.105), Vector3(0, 0.02, 0.025), Vector3.RIGHT, Vector3.UP, inner, 0.05)   # green marble
	for i in 7:                                                # a brass sheaf standing in it
		var a := (i - 3) * 0.17
		var foot := Vector3(0, 0.62, 0.055)
		var tip := foot + Vector3(sin(a) * 1.5, cos(a) * 1.5 - absf(a) * 0.35, 0.0)
		k.tube("paint", BRASS, PackedVector3Array([foot, foot + Vector3(sin(a) * 0.35, 0.75, 0.012), tip]), 0.011, 6)
		for q in 5:
			for s: float in [-1.0, 1.0]:
				k.blob("paint", BRASS.lightened(0.12), foot.lerp(tip, 0.72 + q * 0.07) + Vector3(s * 0.028, 0, 0.006), Vector3(0.016, 0.045, 0.01), Basis(Vector3.BACK, -a - s * 0.5), 1.0, 5, 3)
	_b(k, "paint", BRASS, Vector3(0, 0.95, 0.062), Vector3(0.22, 0.07, 0.025))
	_b(k, "paint_matte", stone.darkened(0.1), Vector3(0, 0.52, 0.06), Vector3(0.9, 0.2, 0.1))
	var rim := PackedVector3Array()
	for p in inner:
		rim.append(Vector3(p.x, p.y + 0.02, 0.055))
	k.tube("paint", BRASS, rim, 0.014, 6)
	_b(k, "paint_matte", stone.lightened(0.08), Vector3(0, 2.93, 0.05), Vector3(0.2, 0.26, 0.1))
	for s: float in [-1.0, 1.0]:
		_b(k, "paint_matte", stone.lightened(0.08), Vector3(s * 0.9, 2.02, 0.045), Vector3(0.26, 0.09, 0.09))
		_b(k, "paint_matte", stone.darkened(0.2), Vector3(s * 0.9, 0.13, 0.045), Vector3(0.26, 0.22, 0.09))


## A long cloth banner from a brass rod, folds in it.
static func _drape(k: PartKit, v: int) -> void:
	var col: Color = [Color(0.16, 0.02, 0.025), Color(0.02, 0.07, 0.12), Color(0.02, 0.09, 0.06)][v % 3]
	k.cyl("paint", BRASS, Vector3(-0.55, 3.15, 0.07), Vector3(0.55, 3.15, 0.07), 0.014, -1.0, 8)
	for s: float in [-1.0, 1.0]:
		k.blob("paint", BRASS, Vector3(s * 0.56, 3.15, 0.07), Vector3.ONE * 0.026, Basis(), 1.0, 10, 6)
	var rows := []
	for j in 8:
		var row := []
		for i in 15:
			var x := -0.48 + i * 0.96 / 14.0
			var foot := 0.18 * (1.0 - absf(x) / 0.48) if j == 7 else 0.0       # ends in a point
			row.append(Vector3(x, 3.15 - j * 0.235 - foot, 0.07 + 0.016 * sin(i * 1.5 + v) * (0.3 + j / 9.0)))
		rows.append(row)
	k.grid("cloth", col, rows, false, false, func(_p: Vector3) -> Vector3: return Vector3.BACK)
	for i in 3:
		_b(k, "cloth", BRASS, Vector3(-0.14 + i * 0.14, 2.42 + (0.05 if i == 1 else 0.0), 0.1), Vector3(0.07, [0.2, 0.32, 0.25][i], 0.004))
	_b(k, "cloth", BRASS, Vector3(0, 2.24, 0.1), Vector3(0.42, 0.02, 0.004))


static func _clock_big(k: PartKit) -> void:
	var c := Vector3(0, 2.5, 0)
	k.lathe("paint", BRASS, c, Vector3.BACK, PackedVector2Array([Vector2(0.54, 0.0), Vector2(0.54, 0.05), Vector2(0.5, 0.075), Vector2(0.46, 0.05), Vector2(0.46, 0.03)]), 44)
	k.cyl("paint_matte", Color(0.6, 0.57, 0.48), c, c + Vector3(0, 0, 0.03), 0.465, -1.0, 40)
	for i in 60:
		var a := TAU * i / 60.0
		var big := i % 5 == 0
		_b(k, "paint_matte", INK, c + Vector3(sin(a), cos(a), 0) * 0.405 + Vector3(0, 0, 0.0315), Vector3(0.022 if big else 0.005, 0.075 if big else 0.03, 0.002), -a)
	_b(k, "metal_dark", INK, c + Vector3(0.075, 0.11, 0.038), Vector3(0.028, 0.29, 0.005), -0.6)
	_b(k, "metal_dark", INK, c + Vector3(-0.15, 0.05, 0.044), Vector3(0.018, 0.4, 0.005), 1.25)
	k.cyl("paint", BRASS, c + Vector3(0, 0, 0.03), c + Vector3(0, 0, 0.055), 0.028, -1.0, 14)


## A ship's pipe run along the wall with three valve wheels and a gauge.
static func _valves(k: PartKit, v: int) -> void:
	for i in 2:
		k.cyl("paint", [Color(0.28, 0.29, 0.28), Color(0.04, 0.14, 0.08)][i], Vector3(-0.75, 0.75 + i * 0.6, 0.06), Vector3(0.75, 0.75 + i * 0.6, 0.06), 0.042, -1.0, 12)
		for s: float in [-0.72, 0.72]:
			_b(k, "metal", STEEL.darkened(0.3), Vector3(s, 0.75 + i * 0.6, 0.03), Vector3(0.05, 0.12, 0.06))
	for i in 3:
		var c := Vector3(-0.45 + i * 0.42, 1.35 if (i + v) % 2 else 0.75, 0.1)
		k.torus("paint", [Color(0.36, 0.03, 0.02), Color(0.03, 0.1, 0.26), Color(0.36, 0.24, 0.02)][i], c + Vector3(0, 0, 0.02), Vector3.BACK, 0.085, 0.01, 22, 6)
		for a in 4:
			_b(k, "metal", STEEL, c + Vector3(0, 0, 0.02), Vector3(0.16, 0.012, 0.008), a * PI * 0.25)
		k.cyl("metal", STEEL, c - Vector3(0, 0, 0.05), c + Vector3(0, 0, 0.026), 0.016, -1.0, 8)
	k.cyl("paint", BRASS, Vector3(0.6, 1.4, 0.04), Vector3(0.6, 1.52, 0.04), 0.012, -1.0, 8)
	k.cyl("paint", BRASS, Vector3(0.6, 1.6, 0.03), Vector3(0.6, 1.6, 0.075), 0.085, -1.0, 22)
	k.cyl("paint_matte", PAPER, Vector3(0.6, 1.6, 0.075), Vector3(0.6, 1.6, 0.078), 0.072, -1.0, 22)
	_b(k, "paint_matte", INK, Vector3(0.62, 1.615, 0.08), Vector3(0.05, 0.006, 0.002), 0.7)


## A lifebuoy on its hook, red and white, its grab line round it.
static func _ring(k: PartKit) -> void:
	var c := Vector3(0, 1.7, 0.065)
	for i in 8:
		var pts := PackedVector3Array()
		for j in 6:
			var a := (i + j / 5.0) * TAU / 8.0
			pts.append(c + Vector3(cos(a), sin(a), 0) * 0.31)
		k.tube("paint_matte", Color(0.45, 0.06, 0.015) if i % 2 else Color(0.6, 0.59, 0.54), pts, 0.062, 12)
	var rope := PackedVector3Array()
	for i in 33:
		var a := TAU * i / 32.0
		rope.append(c + Vector3(cos(a), sin(a), 0) * (0.385 + 0.02 * absf(sin(a * 2.0))) + Vector3(0, 0, 0.01))
	k.tube("rope", Color(0.45, 0.42, 0.34), rope, 0.007, 5)
	_b(k, "metal", STEEL, Vector3(0, 2.05, 0.04), Vector3(0.05, 0.06, 0.08))


## Electricity meters in a row, cables between them, the numbers on their dials.
static func _meters(k: PartKit) -> void:
	_b(k, "wood", Color(0.09, 0.06, 0.04), Vector3(0, 1.45, 0.012), Vector3(1.3, 1.0, 0.024))
	for i in 4:
		var c := Vector3(-0.45 + i * 0.3, 1.6, 0.024)
		_b(k, "plastic_gloss", Color(0.07, 0.07, 0.07), c + Vector3(0, 0, 0.045), Vector3(0.2, 0.3, 0.09))
		_b(k, "plastic_gloss", Color(0.4, 0.4, 0.36), c + Vector3(0, 0.05, 0.0915), Vector3(0.15, 0.1, 0.002))
		k.words("plastic_gloss", INK, ["04821", "19377", "60215", "00946"][i], c + Vector3(0, 0.06, 0.0935), Vector3.RIGHT, Vector3.UP, 0.035)
		k.tube("rubber", DARK, PackedVector3Array([c + Vector3(-0.04, -0.15, 0.03), c + Vector3(-0.06, -0.35, 0.02), c + Vector3(0.12, -0.44, 0.02), c + Vector3(0.24, -0.2, 0.02)]), 0.009, 5)
	k.cyl("metal", STEEL, Vector3(0.6, 1.9, 0.03), Vector3(0.6, 3.4, 0.03), 0.02, -1.0, 8, false)


## Bills pasted over older bills, torn at the edges, one hanging loose.
static func _bills(k: PartKit, v: int) -> void:
	var cols := [Color(0.42, 0.4, 0.33), Color(0.3, 0.06, 0.03), Color(0.04, 0.13, 0.2), Color(0.42, 0.29, 0.04), Color(0.34, 0.33, 0.29)]
	for i in 7:
		var c := Vector3(-0.72 + (i % 4) * 0.47 + 0.06 * (i / 4), 1.72 - 0.42 * (i / 4) + 0.04 * ((i * 3) % 3), 0.003 + 0.0012 * i)
		var w := 0.42
		var h := 0.6
		var torn := PackedVector2Array([Vector2(-w * 0.5, -h * 0.5), Vector2(w * 0.1, -h * 0.5), Vector2(w * 0.22, -h * 0.4), Vector2(w * 0.5, -h * (0.5 if i % 3 else 0.3)),
			Vector2(w * 0.5, h * 0.5), Vector2(-w * 0.2, h * 0.5), Vector2(-w * 0.32, h * (0.5 if i % 2 else 0.42)), Vector2(-w * 0.5, h * 0.44)])
		var t := 0.03 * ((i * 5 + v) % 5 - 2)
		k.plate("raw", cols[(i + v) % 5], c, Vector3(cos(t), sin(t), 0), Vector3(-sin(t), cos(t), 0), torn, 0.001)
		var ink := INK if (i + v) % 5 in [0, 3, 4] else PAPER * 0.8
		k.words("raw", ink, ["LIVE", "FERRY", "TO LET", "CIRCUS", "NIGHT", "SALE", "BAND"][(i + v) % 7], c + Vector3(0, 0.14, 0.0012), Vector3(cos(t), sin(t), 0), Vector3(-sin(t), cos(t), 0), 0.09)
		for r in 3:
			_b(k, "raw", ink, c + Vector3(-0.02, 0.02 - r * 0.05, 0.0012), Vector3(0.26 - 0.05 * r, 0.012, 0.0008), t)


## Hooks on a board: coats, a scarf, an umbrella, a helmet on the shelf above.
static func _coats(k: PartKit, v: int) -> void:
	_b(k, "wood", Color(0.13, 0.075, 0.035), Vector3(0, 1.82, 0.012), Vector3(1.7, 0.12, 0.024))
	var cols := [Color(0.03, 0.04, 0.07), Color(0.13, 0.1, 0.06), Color(0.05, 0.07, 0.05), Color(0.16, 0.03, 0.03), Color(0.09, 0.09, 0.095)]
	for i in 6:
		var x := -0.7 + i * 0.28
		k.tube("paint", BRASS, PackedVector3Array([Vector3(x, 1.8, 0.024), Vector3(x, 1.78, 0.07), Vector3(x, 1.83, 0.09)]), 0.006, 6)
		if (i + v) % 4 == 3:
			continue
		var col: Color = cols[(i * 2 + v) % 5]
		var long := 0.95 - 0.12 * ((i + v) % 3)
		var rows := []
		for j in 7:
			var t := j / 6.0
			var w := lerpf(0.04, 0.23, minf(t * 4.0, 1.0)) + 0.02 * t
			var row := []
			for q in 11:
				var a := PI * q / 10.0
				row.append(Vector3(x - cos(a) * w * 0.5, 1.8 - t * long, 0.012 + sin(a) * (0.05 + 0.05 * minf(t * 3.0, 1.0)) + 0.008 * sin(q * 2.2 + i) * t))
			rows.append(row)
		k.grid("cloth", col, rows, false, false, func(p: Vector3) -> Vector3: return Vector3(p.x - x, 0, 0.12))


## The key cabinet: rows of hooks with tagged keys.
static func _keys(k: PartKit) -> void:
	_b(k, "paint", Color(0.2, 0.22, 0.21), Vector3(0, 1.55, 0.03), Vector3(0.8, 0.68, 0.06))
	_b(k, "paint_matte", Color(0.32, 0.31, 0.27), Vector3(0, 1.55, 0.061), Vector3(0.72, 0.6, 0.002))
	for i in 21:
		if i in [5, 12, 17]:
			continue
		var p := Vector3(-0.3 + (i % 7) * 0.1, 1.79 - (i / 7) * 0.19, 0.064)
		k.torus("metal", STEEL, p + Vector3(0, -0.02, 0.006), Vector3.BACK, 0.014, 0.0025, 6, 3)
		_b(k, "metal", Color(0.42, 0.34, 0.16), p + Vector3(0, -0.065, 0.006), Vector3(0.009, 0.065, 0.003), 0.08 * ((i * 3) % 3 - 1))
		_b(k, "plastic_gloss", [Color(0.36, 0.03, 0.02), Color(0.03, 0.1, 0.3), Color(0.38, 0.28, 0.03)][i / 7], p + Vector3(0.018, -0.05, 0.004), Vector3(0.024, 0.045, 0.003))


## Large drawings pinned flat: a ship in section, a floor plan, notes at the edges.
static func _drawings(k: PartKit, v: int) -> void:
	for i in 2:
		var c := Vector3(-0.45 + i * 0.92, 1.68, 0)
		var blue := (i + v) % 2 == 0
		var line := PAPER if blue else Color(0.03, 0.05, 0.12)
		_b(k, "paint_matte", Color(0.015, 0.05, 0.14) if blue else Color(0.55, 0.52, 0.42), c + Vector3(0, 0, 0.003), Vector3(0.84, 0.98, 0.003), 0.012 * (i * 2 - 1))
		_frame(k, "paint_matte", line, c + Vector3(0, 0, 0.005), 0.76, 0.9, 0.004, 0.0008)
		if blue:
			var hull := PackedVector3Array([c + Vector3(-0.32, 0.12, 0.0056), c + Vector3(-0.27, -0.03, 0.0056), c + Vector3(-0.1, -0.09, 0.0056), c + Vector3(0.2, -0.09, 0.0056), c + Vector3(0.3, 0.0, 0.0056), c + Vector3(0.33, 0.15, 0.0056)])
			k.tube("paint_matte", line, hull, 0.0022, 3, false)
			_b(k, "paint_matte", line, c + Vector3(0, 0.12, 0.0056), Vector3(0.66, 0.004, 0.0006))
			for q in 6:
				_b(k, "paint_matte", line, c + Vector3(-0.22 + q * 0.1, 0.02, 0.0056), Vector3(0.003, 0.2, 0.0006))
			_frame(k, "paint_matte", line, c + Vector3(-0.08, 0.2, 0.005), 0.26, 0.15, 0.004, 0.0008)
		else:
			_frame(k, "paint_matte", line, c + Vector3(-0.1, 0.12, 0.005), 0.42, 0.46, 0.008, 0.0008)
			_frame(k, "paint_matte", line, c + Vector3(0.2, 0.2, 0.005), 0.2, 0.3, 0.008, 0.0008)
			_b(k, "paint_matte", line, c + Vector3(-0.1, 0.05, 0.0056), Vector3(0.42, 0.007, 0.0006))
		for q in 5:
			_b(k, "paint_matte", line, c + Vector3(0.14, -0.22 - q * 0.035, 0.0056), Vector3(0.38 - 0.06 * ((q + v) % 3), 0.006, 0.0006))


## A narrow shelf with box files, a jar, a small radio; everything on it no deeper than a hand.
static func _ledge(k: PartKit, v: int) -> void:
	_b(k, "wood", Color(0.18, 0.11, 0.055), Vector3(0, 1.5, 0.062), Vector3(1.8, 0.028, 0.124))
	for s: float in [-0.7, 0.7]:
		k.plate("metal_dark", DARK, Vector3(s, 1.486, 0), Vector3.BACK, Vector3.DOWN, PackedVector2Array([Vector2(0, 0), Vector2(0.11, 0), Vector2(0.015, 0.1), Vector2(0, 0.1)]), 0.014)
	var x := -0.84
	var i := 0
	while x < 0.5:
		var w := 0.055 + 0.02 * ((i * 5 + v) % 3)
		var h := 0.27 + 0.035 * ((i * 3 + v) % 4)
		var c: Color = [Color(0.03, 0.07, 0.14), Color(0.2, 0.05, 0.03), Color(0.3, 0.27, 0.19), Color(0.04, 0.1, 0.06), Color(0.1, 0.09, 0.08)][(i * 7 + v) % 5]
		_b(k, "cloth", c, Vector3(x + w * 0.5, 1.514 + h * 0.5, 0.06), Vector3(w - 0.004, h, 0.11))
		_b(k, "paint_matte", PAPER, Vector3(x + w * 0.5, 1.514 + h * 0.66, 0.1155), Vector3(w * 0.6, 0.07, 0.001))
		x += w
		i += 1
		if (i + v) % 7 == 6:
			x += 0.14
	k.cyl("plastic_gloss", Color(0.3, 0.33, 0.3), Vector3(0.64, 1.514, 0.062), Vector3(0.64, 1.65, 0.062), 0.045, -1.0, 14)
	k.cyl("metal", STEEL, Vector3(0.64, 1.65, 0.062), Vector3(0.64, 1.67, 0.062), 0.047, -1.0, 14)
	_b(k, "plastic_gloss", Color(0.1, 0.03, 0.02), Vector3(0.79, 1.575, 0.06), Vector3(0.16, 0.12, 0.07))


# ---------------------------------------------------------------- the floor (y = 0 on it)

## `full` = the room's size, `doors` = [[the door's point on the wall's inside, the way in], …] in the room's own space.
static func on_floor(k: PartKit, kind: String, full: Vector2, doors: Array, v: int) -> void:
	var y := 0.0065
	match kind:
		"medallion":                                           # a border and a star set into the marble
			var pale := Color(0.36, 0.32, 0.25)
			for s: float in [-1.0, 1.0]:
				_flat(k, "plastic_gloss", MARBLE_DARK, Vector3(0, y, s * (full.y * 0.5 - 0.75)), Vector2(full.x - 1.5, 0.22))
				_flat(k, "plastic_gloss", MARBLE_DARK, Vector3(s * (full.x * 0.5 - 0.75), y, 0), Vector2(0.22, full.y - 1.28))
				_flat(k, "plastic_gloss", BRASS, Vector3(0, y + 0.0004, s * (full.y * 0.5 - 0.93)), Vector2(full.x - 1.86, 0.02))
				_flat(k, "plastic_gloss", BRASS, Vector3(s * (full.x * 0.5 - 0.93), y + 0.0004, 0), Vector2(0.02, full.y - 1.86))
			k.cyl("plastic_gloss", MARBLE_DARK, Vector3(0, 0, 0), Vector3(0, y, 0), 1.75, -1.0, 56)
			k.annulus("plastic_gloss", BRASS, Vector3(0, y + 0.0006, 0), Vector3.UP, 1.6, 1.64, 0.001)
			k.annulus("plastic_gloss", pale, Vector3(0, y + 0.0006, 0), Vector3.UP, 1.3, 1.52, 0.001)
			for i in 16:
				var a := TAU * i / 16.0
				var long := 1.24 if i % 2 == 0 else 0.72
				var u := Vector3(cos(a), 0, sin(a))
				var w := Vector3(-sin(a), 0, cos(a))
				for s: float in [-1.0, 1.0]:                       # each ray half light, half dark, as if cut
					k.plate("plastic_gloss", pale if s > 0.0 else BRASS * 0.55, Vector3(0, y + 0.0012 + 0.0004 * float(i % 2 == 0), 0), u, w * s,
						PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.3, 0.125), Vector2(long, 0.0)]), 0.0008)
		"rug":
			var w := minf(full.x, full.y) * 0.5
			var size := Vector2(minf(full.x - 3.4, w * 1.5), minf(full.y - 3.4, w))
			var red: Color = [Color(0.12, 0.022, 0.02), Color(0.02, 0.05, 0.085), Color(0.07, 0.045, 0.02)][v % 3]
			_flat(k, "fabric", red * 0.5, Vector3(0, y, 0), size)
			_flat(k, "fabric", Color(0.3, 0.23, 0.12), Vector3(0, y + 0.0008, 0), size - Vector2.ONE * 0.3)
			_flat(k, "fabric", red, Vector3(0, y + 0.0016, 0), size - Vector2.ONE * 0.42)
			_flat(k, "fabric", Color(0.3, 0.23, 0.12), Vector3(0, y + 0.0024, 0), size - Vector2.ONE * 1.1)
			_flat(k, "fabric", red * 0.7, Vector3(0, y + 0.0032, 0), size - Vector2.ONE * 1.16)
			for x in 5:
				for z in 3:                                          # a field of lozenges
					var at := Vector3((x - 2) * (size.x - 1.6) / 5.0, y + 0.004, (z - 1) * (size.y - 1.4) / 3.0)
					for n in 3:
						var r := 0.26 - n * 0.09
						k.plate("fabric", [Color(0.3, 0.23, 0.12), red * 0.45, Color(0.36, 0.28, 0.16)][n], at + Vector3(0, n * 0.0008, 0), Vector3.RIGHT, Vector3.BACK,
							PackedVector2Array([Vector2(-r * 1.3, 0), Vector2(0, -r), Vector2(r * 1.3, 0), Vector2(0, r)]), 0.0006)
			for s: float in [-1.0, 1.0]:                             # the fringe
				for i in int(size.y / 0.05):
					_flat(k, "fabric", Color(0.34, 0.29, 0.19), Vector3(s * (size.x * 0.5 + 0.035), y * 0.6, -size.y * 0.5 + 0.025 + i * 0.05), Vector2(0.07, 0.014))
		"runner":                                              # a carpet runner the long way, with a border
			var turn := full.y > full.x
			var l := maxf(full.x, full.y) - 2.6
			for i in 3:
				var w: float = [1.7, 1.5, 1.42][i]
				var c: Color = [Color(0.02, 0.035, 0.05), Color(0.25, 0.2, 0.12), Color(0.05, 0.08, 0.1)][i]
				_flat(k, "fabric", c, Vector3(0, y + 0.0008 * i, 0), Vector2(w, l - i * 0.1) if turn else Vector2(l - i * 0.1, w))
		"lanes", "bays":
			var paint := YELLOW * 0.85 if kind == "lanes" else Color(0.38, 0.37, 0.33)
			for d: Array in doors:                                 # two lines from each door, hatching at its foot
				var at: Vector3 = d[0]
				var into: Vector3 = d[1]
				var side := into.cross(Vector3.UP)
				var l := maxf(1.2, absf(at.dot(into)) - 1.6)
				for s: float in [-1.0, 1.0]:
					_worn(k, paint, at + into * (l * 0.5 + 0.2) + side * s * 1.2 + Vector3(0, y, 0), into, l, 0.08, v)
				for i in 8:
					var c := at + into * 0.42 + side * (-1.05 + i * 0.3) + Vector3(0, y, 0)
					var dir := (into + side).normalized()
					k.plate("paint_matte", paint if i % 2 == 0 else INK, c, side, into, PackedVector2Array([Vector2(-0.15, -0.22), Vector2(0.15, -0.22), Vector2(0.15 + dir.dot(side) * 0.2, 0.22), Vector2(-0.15 + dir.dot(side) * 0.2, 0.22)]), 0.0008)
			for s: float in [-1.0, 1.0]:                             # a floor drain and a manhole
				var g := Vector3(s * full.x * 0.22, y, -s * full.y * 0.2)
				k.box("metal_dark", DARK, g, Vector3(0.5, 0.004, 0.5))
				for i in 8:
					k.box("paint_matte", STEEL.darkened(0.65), g + Vector3(-0.2 + i * 0.057, 0.003, 0), Vector3(0.026, 0.004, 0.44))
		"deck":                                                # seams, painted circles, cleats' marks
			for i in int(full.x / 2.0):
				_flat(k, "paint_matte", Color(0.03, 0.045, 0.04), Vector3(-full.x * 0.5 + 1.0 + i * 2.0, y, 0), Vector2(0.025, full.y - 0.6))
			k.annulus("paint_matte", Color(0.4, 0.29, 0.05), Vector3(0, y + 0.0006, 0), Vector3.UP, 1.32, 1.42, 0.001)
			for d: Array in doors:
				_flat(k, "paint_matte", Color(0.4, 0.38, 0.32), (d[0] as Vector3) + (d[1] as Vector3) * 0.75 + Vector3(0, y + 0.0004, 0), Vector2(1.6, 0.12) if absf((d[1] as Vector3).z) > 0.5 else Vector2(0.12, 1.6))
	if kind in ["mats", "runner"]:                              # a ribbed mat inside every door
		for d: Array in doors:
			var into: Vector3 = d[1]
			var side := into.cross(Vector3.UP).abs()
			var c := (d[0] as Vector3) + into * 0.85
			k.box("rubber", Color(0.022, 0.023, 0.024), c + Vector3(0, 0.006, 0), side * 1.8 + into.abs() * 1.1 + Vector3(0, 0.012, 0))
			for i in 13:
				k.box("fabric", Color(0.055, 0.055, 0.06), c + into * (-0.48 + i * 0.08) + Vector3(0, 0.0125, 0), side * 1.7 + into.abs() * 0.045 + Vector3(0, 0.004, 0))


const MARBLE_DARK := Color(0.05, 0.047, 0.045)


static func _flat(k: PartKit, bucket: String, col: Color, at: Vector3, size: Vector2) -> void:
	var x := size.x * 0.5                                        # only its top: nobody sees the rest
	var z := size.y * 0.5
	k.fan(bucket, col, PackedVector3Array([at + Vector3(-x, 0.0006, -z), at + Vector3(x, 0.0006, -z), at + Vector3(x, 0.0006, z), at + Vector3(-x, 0.0006, z)]), at - Vector3.UP)


## A painted line on the floor, worn through here and there.
static func _worn(k: PartKit, col: Color, at: Vector3, dir: Vector3, l: float, w: float, v: int) -> void:
	var n := maxi(1, int(l / 0.8))
	var side := dir.cross(Vector3.UP).abs()
	for i in n:
		var cut := 0.12 * ((i * 5 + v) % 3)
		k.box("paint_matte", col * (0.75 + 0.1 * ((i * 3 + v) % 4)), at + dir * (-l * 0.5 + (i + 0.5) * l / n - cut * 0.5), dir.abs() * (l / n - cut) + side * w + Vector3(0, 0.0012, 0))


# ---------------------------------------------------------------- under the ceiling (y = `top`)

static func on_ceiling(k: PartKit, kind: String, full: Vector2, top: float, glow: String, v: int) -> void:
	match kind:
		"ring":                                                # beams in a coffer and a ring of light on three rods
			var beam := Color(0.42, 0.39, 0.32)
			for s: float in [-1.0, 1.0]:
				k.box("paint_matte", beam, Vector3(0, top - 0.09, s * full.y * 0.25), Vector3(full.x, 0.16, 0.3))
				k.box("paint_matte", beam, Vector3(s * full.x * 0.25, top - 0.08, 0), Vector3(0.3, 0.14, full.y))
				k.box("paint_matte", beam * 1.1, Vector3(0, top - 0.18, s * full.y * 0.25), Vector3(full.x, 0.02, 0.36))
			var c := Vector3(0, top - 0.75, 0)
			k.lathe("paint", BRASS, Vector3(0, top - 0.02, 0), Vector3.DOWN, PackedVector2Array([Vector2(0.2, 0.0), Vector2(0.19, 0.04), Vector2(0.06, 0.07), Vector2(0.02, 0.1), Vector2(0.0, 0.1)]), 24)
			for i in 3:
				var a := TAU * i / 3.0
				k.cyl("paint", BRASS, Vector3(cos(a) * 0.05, top - 0.08, sin(a) * 0.05), c + Vector3(cos(a), 0.03, sin(a)) * Vector3(0.85, 1, 0.85), 0.007, -1.0, 5, false)
			k.torus("paint", BRASS, c + Vector3(0, 0.025, 0), Vector3.UP, 0.85, 0.035, 44, 8)
			k.torus(glow, Color.WHITE, c - Vector3(0, 0.02, 0), Vector3.UP, 0.85, 0.024, 44, 6)
		"tiles":                                               # an air grille, sprinklers, a smoke detector, a stained tile
			for i in 4:
				var at := Vector3((0.27 if i % 2 else -0.3) * full.x, top - 0.02, (0.18 if i < 2 else -0.29) * full.y)
				if i % 2 == (v % 2):
					k.box("paint", Color(0.5, 0.5, 0.47), at - Vector3(0, 0.006, 0), Vector3(0.62, 0.02, 0.62))
					for q in 4:
						k.box("metal_dark", DARK, at - Vector3(0, 0.017, 0) + Vector3(0, 0, -0.2 + q * 0.13), Vector3(0.5, 0.004, 0.07))
				else:
					k.cyl("plastic_gloss", Color(0.55, 0.55, 0.51), at, at - Vector3(0, 0.045, 0), 0.065, 0.05, 16)
					k.box("plastic_gloss", Color(0.5, 0.02, 0.01), at - Vector3(0.03, 0.046, 0), Vector3(0.008, 0.004, 0.008))
				k.cyl("paint", BRASS, at + Vector3(0.9, 0, 0.4), at + Vector3(0.9, -0.06, 0.4), 0.012, -1.0, 6)
				k.cyl("paint", BRASS, at + Vector3(0.9, -0.06, 0.4), at + Vector3(0.9, -0.064, 0.4), 0.03, -1.0, 10)
			k.cyl("paint_matte", Color(0.24, 0.18, 0.1), Vector3(-full.x * 0.13, top - 0.0215, full.y * 0.32), Vector3(-full.x * 0.13, top - 0.0225, full.y * 0.32), 0.2, -1.0, 14)
		"duct":                                                # a spiral duct with outlets and hangers
			var z := full.y * 0.5 - 1.35
			var y := top - 0.42
			k.cyl("metal", Color(0.36, 0.37, 0.37), Vector3(-full.x * 0.5, y, z), Vector3(full.x * 0.5, y, z), 0.2, -1.0, 18, false)
			for i in int(full.x / 0.6):
				k.torus("metal", Color(0.3, 0.31, 0.31), Vector3(-full.x * 0.5 + 0.3 + i * 0.6, y, z), Vector3.RIGHT, 0.2, 0.008, 14, 3)
			for i in int(full.x / 3.3):
				var x := -full.x * 0.5 + 1.8 + i * 3.3
				k.cyl("metal", Color(0.33, 0.34, 0.34), Vector3(x, y - 0.12, z), Vector3(x, y - 0.32, z), 0.1, 0.17, 16)
				k.box("metal_dark", DARK, Vector3(x + 0.8, top - 0.1, z), Vector3(0.03, 0.24, 0.02))
		"track":                                               # gallery spots on tracks along the pictures
			for s: float in [-1.0, 1.0]:
				k.box("metal_dark", DARK, Vector3(0, top - 0.04, s * (full.y * 0.5 - 1.4)), Vector3(full.x - 2.0, 0.03, 0.035))
				k.box("metal_dark", DARK, Vector3(s * (full.x * 0.5 - 1.4), top - 0.04, 0), Vector3(0.035, 0.03, full.y - 2.9))
				for i in 6:
					var t := -0.42 + i * 0.168
					for along in 2:
						var at := Vector3(t * full.x, top - 0.13, s * (full.y * 0.5 - 1.4)) if along == 0 else Vector3(s * (full.x * 0.5 - 1.4), top - 0.13, t * (full.y - 2.0))
						var aim := (Vector3(0, -0.8, s) if along == 0 else Vector3(s, -0.8, 0)).normalized()
						k.cyl("metal_dark", DARK, at - aim * 0.07, at + aim * 0.08, 0.035, 0.045, 8)
						k.cyl(glow, Color.WHITE, at + aim * 0.08, at + aim * 0.083, 0.036, -1.0, 8)
