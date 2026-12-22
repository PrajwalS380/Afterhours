class_name FixtureParts
extends RefCounted
## Fixed pieces of the Harbour that were single boxes, part by part (realism pass, D-1244), each over the box the
## map already collides with. Unit frames: origin on the ground at the box's centre.
##   • fountain (8 × 1.2 × 8 m, the Market square; the map collides with its wall, basin floor and column so you can
##     wade in it): a stone basin wall with a moulded coping and panels, dark water
##     with a sheen, a three-tier column in the middle with spouts, falling water and splash rings, coins;
##   • bar_counter (12 × 1.2 × 1.5 m, the Nightclub; customers at −z): a panelled front with an amber light line
##     under the lip, a polished top, a brass foot rail on brackets, beer taps and drip trays, bottles, glasses and
##     a till, six stools along the front;
##   • metro_kiosk (4 × 2 × 1.2 m, the metro hall; front −z): two ticket machines (lit screens, card readers, ticket
##     slots) and a drinks machine (lit front with rows of cans), on one plinth.
##   • shop_sign_N (door frame of BuildingParts: origin at the door's foot, front +z): a backlit flex board over a
##     shop's shutter, its fictional name in raised letters, in a steel angle frame on brackets, with its cable.

const IDS := ["fountain", "bar_counter", "metro_kiosk", "quay_wall", "quay_wall_ring", "pier_rail", "pier_rail_pile", "perimeter_wall", "perimeter_wall_b", "win_ac", "win_grille", "win_box", "win_box_b", "roof_tank", "roof_tank_b"]
const STONE := Color(0.17, 0.155, 0.13)
const DARK := Color(0.02, 0.02, 0.022)
const BRASS := Color(0.55, 0.38, 0.12)

static var _mats := {}


static func is_fixture(id: String) -> bool:
	return id in IDS or id.begins_with("lamp_post_") or id.begins_with("shop_sign_")


static func lamp_id(color: Color) -> String:
	return "lamp_post_" + color.to_html(false)


static func build(k: PartKit, id: String) -> void:
	if id.begins_with("lamp_post_"):
		_lamp_post(k, Color.html(id.trim_prefix("lamp_post_")))
		return
	if id.begins_with("shop_sign_"):
		_shop_sign(k, int(id.trim_prefix("shop_sign_")))
		return
	k.custom_mats["water"] = _water()
	k.custom_mats["stream"] = _stream()
	k.custom_mats["amber"] = _glow("amber", Color(1.0, 0.55, 0.15), 2.0)
	k.custom_mats["screen"] = _glow("screen", Color(0.3, 0.7, 1.0), 1.4)
	k.custom_mats["vend"] = _glow("vend", Color(0.95, 0.95, 1.0), 1.2)
	match id:
		"fountain":
			_fountain(k)
		"bar_counter":
			_bar(k)
		"metro_kiosk":
			_kiosk(k)
		"quay_wall", "quay_wall_ring":
			_quay(k, id == "quay_wall_ring")
		"pier_rail", "pier_rail_pile":
			_pier_rail(k, id == "pier_rail_pile")
		"perimeter_wall", "perimeter_wall_b":
			_perimeter(k, id == "perimeter_wall_b")
		"win_ac":
			_win_ac(k)
		"roof_tank", "roof_tank_b":   # rooftop water tanks (D-1273)
			_water_tank(k, Color("15171a") if id == "roof_tank" else Color("1f4c8a"))
		"win_grille":
			_win_grille(k)
		"win_box", "win_box_b":
			_win_box(k, id == "win_box_b")


static func _glow(key: String, c: Color, e: float) -> StandardMaterial3D:
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = c
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = e
	_mats[key] = m
	return m


static func _water() -> StandardMaterial3D:
	if _mats.has("water"):
		return _mats["water"]
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.02, 0.04, 0.05)
	m.metallic = 0.6
	m.roughness = 0.04
	_mats["water"] = m
	return m


static func _stream() -> StandardMaterial3D:
	if _mats.has("stream"):
		return _mats["stream"]
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.75, 0.85, 0.9, 0.35)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.1
	m.emission_enabled = true
	m.emission = Color(0.15, 0.2, 0.25)
	_mats["stream"] = m
	return m


static func _fountain(k: PartKit) -> void:
	var h := 4.0
	# Basin wall: four sides with a plinth, sunk panels and a moulded coping that overhangs both faces.
	for side in 4:
		var b := Basis(Vector3.UP, side * PI * 0.5)
		k.box("paint_matte", STONE, b * Vector3(0, 0.525, h - 0.2), Vector3(8.0, 1.05, 0.4), b)
		k.box("paint_matte", STONE.darkened(0.15), b * Vector3(0, 0.06, h + 0.04), Vector3(8.1, 0.12, 0.1), b)        # plinth
		for i in 4:
			k.box("paint_matte", STONE.darkened(0.08), b * Vector3(-3.0 + i * 2.0, 0.55, h + 0.005), Vector3(1.6, 0.6, 0.02), b)
		k.box("paint_matte", STONE.lightened(0.12), b * Vector3(0, 1.12, h - 0.2), Vector3(8.2, 0.14, 0.6), b)         # coping
		k.box("paint_matte", STONE.lightened(0.05), b * Vector3(0, 1.2, h - 0.2), Vector3(8.0, 0.02, 0.5), b)
	# The water, a little below the coping, and coins on the floor of the basin under it.
	k.box("water", Color.WHITE, Vector3(0, 0.82, 0), Vector3(7.2, 0.02, 7.2))
	k.box("paint_matte", Color(0.08, 0.1, 0.1), Vector3(0, 0.3, 0), Vector3(7.2, 0.02, 7.2))
	var rng := RandomNumberGenerator.new()
	rng.seed = 808
	for i in 30:
		var p := Vector3(rng.randf_range(-3.4, 3.4), 0.315, rng.randf_range(-3.4, 3.4))
		k.cyl("paint", Color(0.6, 0.5, 0.3) if i % 3 else Color(0.6, 0.6, 0.6), p, p + Vector3(0, 0.003, 0), 0.012, -1.0, 8)
	# The column: three tiers of bowls on a fluted shaft, a finial.
	var c := Vector3.ZERO
	k.lathe("paint_matte", STONE.lightened(0.05), c, Vector3.UP, PackedVector2Array([
		Vector2(0.0, 0.3), Vector2(0.55, 0.3), Vector2(0.5, 0.5), Vector2(0.32, 0.6), Vector2(0.26, 1.4), Vector2(0.3, 1.5),
		Vector2(1.2, 1.55), Vector2(1.25, 1.7), Vector2(0.9, 1.65), Vector2(0.2, 1.7), Vector2(0.17, 2.3), Vector2(0.2, 2.35),
		Vector2(0.75, 2.4), Vector2(0.8, 2.52), Vector2(0.5, 2.48), Vector2(0.12, 2.52), Vector2(0.1, 2.9), Vector2(0.18, 3.0),
		Vector2(0.08, 3.15), Vector2(0.0, 3.2)]), 24)
	for i in 8:                                             # flutes on the shaft
		var a := TAU * i / 8.0
		k.box("paint_matte", STONE.darkened(0.2), Vector3(cos(a) * 0.265, 1.0, sin(a) * 0.265), Vector3(0.03, 0.75, 0.03))
	k.cyl("water", Color.WHITE, Vector3(0, 1.66, 0), Vector3(0, 1.665, 0), 1.15, -1.0, 24)                           # water in the bowls
	k.cyl("water", Color.WHITE, Vector3(0, 2.46, 0), Vector3(0, 2.465, 0), 0.72, -1.0, 20)
	# Water falling over the lips of the bowls in sheets, and from four spouts into the basin; rings where it lands.
	for i in 12:
		var a := TAU * (i + 0.5) / 12.0
		var d := Vector3(cos(a), 0, sin(a))
		k.tube("stream", Color.WHITE, PackedVector3Array([d * 1.27 + Vector3(0, 1.68, 0), d * 1.36 + Vector3(0, 1.4, 0),
			d * 1.42 + Vector3(0, 0.84, 0)]), PackedFloat32Array([0.03, 0.025, 0.02]), 5, false)
	for i in 8:
		var a := TAU * i / 8.0
		var d := Vector3(cos(a), 0, sin(a))
		k.tube("stream", Color.WHITE, PackedVector3Array([d * 0.82 + Vector3(0, 2.5, 0), d * 0.9 + Vector3(0, 2.2, 0),
			d * 0.95 + Vector3(0, 1.67, 0)]), PackedFloat32Array([0.02, 0.018, 0.015]), 5, false)
	for i in 4:
		var a := TAU * i / 4.0 + PI * 0.25
		var d := Vector3(cos(a), 0, sin(a))
		k.cyl("paint_matte", STONE.darkened(0.1), d * 0.25 + Vector3(0, 1.2, 0), d * 0.45 + Vector3(0, 1.15, 0), 0.05, 0.035, 8)   # spout
		var path := PackedVector3Array()
		for t in 6:
			var u := t / 5.0
			path.append(d * (0.45 + 1.6 * u) + Vector3(0, 1.15 + 0.25 * u - 0.6 * u * u, 0))
		k.tube("stream", Color.WHITE, path, 0.022, 5, false)
		k.torus("stream", Color.WHITE, d * 2.05 + Vector3(0, 0.84, 0), Vector3.UP, 0.18, 0.01, 16, 4)
	for i in 6:
		k.torus("stream", Color.WHITE, Vector3(0, 0.84, 0), Vector3.UP, 1.5 + i * 0.002, 0.008, 40, 3)


static func _bar(k: PartKit) -> void:
	var hx := 6.0
	var hz := 0.75
	var top := 1.2
	var wood := Color(0.1, 0.03, 0.015)
	# The front: raised panels between pilasters, an amber light line under the top's lip, a kick plate.
	k.box("wood", wood, Vector3(0, (top - 0.05) * 0.5, 0.05), Vector3(hx * 2.0 - 0.04, top - 0.05, hz * 2.0 - 0.14))
	var n := 8
	for i in n + 1:
		var x := -hx + i * (hx * 2.0 / n)
		k.box("wood", wood.darkened(0.3), Vector3(x, 0.55, -hz + 0.06), Vector3(0.1, 1.0, 0.04))
		if i < n:
			k.box("wood", wood.lightened(0.05), Vector3(x + hx / n, 0.6, -hz + 0.07), Vector3(hx * 2.0 / n - 0.3, 0.7, 0.02))
	k.box("paint", Color(0.5, 0.5, 0.5), Vector3(0, 0.06, -hz + 0.05), Vector3(hx * 2.0, 0.12, 0.02))
	k.box("amber", Color.WHITE, Vector3(0, top - 0.08, -hz + 0.02), Vector3(hx * 2.0, 0.015, 0.01))
	# The top: polished, a bullnose edge toward the customers.
	k.box("plastic_gloss", Color(0.03, 0.03, 0.035), Vector3(0, top - 0.025, 0), Vector3(hx * 2.0 + 0.1, 0.05, hz * 2.0 + 0.1))
	k.cyl("plastic_gloss", Color(0.03, 0.03, 0.035), Vector3(-hx - 0.05, top - 0.025, -hz - 0.05), Vector3(hx + 0.05, top - 0.025, -hz - 0.05), 0.03, -1.0, 10)
	# Brass foot rail on brackets.
	k.cyl("paint", BRASS, Vector3(-hx + 0.2, 0.22, -hz - 0.2), Vector3(hx - 0.2, 0.22, -hz - 0.2), 0.025, -1.0, 12)
	for i in 7:
		var x := -hx + 0.4 + i * ((hx * 2.0 - 0.8) / 6.0)
		k.cyl("paint", BRASS, Vector3(x, 0.22, -hz - 0.2), Vector3(x, 0.22, -hz + 0.07), 0.015, -1.0, 8)
	# Taps with drip trays, bottles and glasses, a till.
	for tx: float in [-1.0, 1.5]:
		k.box("paint", Color(0.6, 0.6, 0.6), Vector3(tx, top + 0.01, 0.1), Vector3(0.7, 0.02, 0.22))
		k.box("paint", Color(0.6, 0.6, 0.6), Vector3(tx, top + 0.2, 0.25), Vector3(0.7, 0.4, 0.06))
		for t in 3:
			var p := Vector3(tx - 0.22 + t * 0.22, top + 0.33, 0.18)
			k.cyl("paint", Color(0.65, 0.65, 0.65), p, p + Vector3(0, -0.12, -0.08), 0.015, -1.0, 6)
			k.cyl("plastic_gloss", [Color(0.5, 0.02, 0.02), Color(0.02, 0.02, 0.02), Color(0.5, 0.35, 0.02)][t], p + Vector3(0, 0.0, 0.0), p + Vector3(0, 0.16, 0.0), 0.015, 0.02, 8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 51
	for i in 9:
		var p := Vector3(-4.6 + i * 0.35 + rng.randf() * 0.1, top, 0.35)
		var col := [Color(0.02, 0.15, 0.03, 1), Color(0.3, 0.12, 0.02, 1), Color(0.6, 0.6, 0.62, 1)][i % 3] as Color
		k.lathe("plastic_gloss", col, p, Vector3.UP, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.04, 0.0), Vector2(0.04, 0.2),
			Vector2(0.015, 0.26), Vector2(0.013, 0.32), Vector2(0.0, 0.32)]), 10)
	for i in 6:
		var p := Vector3(-3.5 + i * 1.3, top, -0.45 + 0.15 * (i % 2))
		k.lathe("glass", Color(0.7, 0.75, 0.8, 0.35), p, Vector3.UP, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.035, 0.0),
			Vector2(0.04, 0.13), Vector2(0.0, 0.13)]), 10)
	k.box("plastic_gloss", Color(0.05, 0.05, 0.05), Vector3(4.5, top + 0.1, 0.2), Vector3(0.4, 0.2, 0.35))           # till
	k.box("screen", Color.WHITE, Vector3(4.5, top + 0.24, 0.12), Vector3(0.3, 0.12, 0.01), Basis(Vector3.RIGHT, -0.4))
	# Six stools along the front.
	for i in 6:
		var s := Vector3(-4.5 + i * 1.8, 0, -hz - 0.65)
		k.cyl("metal_dark", DARK, s, s + Vector3(0, 0.02, 0), 0.22, -1.0, 16)
		k.cyl("paint", Color(0.6, 0.6, 0.6), s, s + Vector3(0, 0.72, 0), 0.03, -1.0, 8)
		k.torus("paint", Color(0.6, 0.6, 0.6), s + Vector3(0, 0.3, 0), Vector3.UP, 0.17, 0.012, 16, 4)
		k.blob("leather", Color(0.15, 0.03, 0.02), s + Vector3(0, 0.77, 0), Vector3(0.19, 0.05, 0.19), Basis.IDENTITY, 0.5, 14, 6)


static func _kiosk(k: PartKit) -> void:
	k.box("metal_dark", DARK, Vector3(0, 0.05, 0), Vector3(4.0, 0.1, 1.2))
	for i in 3:
		var x := -1.35 + i * 1.35
		var vend := i == 2
		var body := Color(0.26, 0.27, 0.29) if not vend else Color(0.25, 0.012, 0.01)
		k.box("paint", body, Vector3(x, 1.05, 0.05), Vector3(1.25, 1.9, 1.0))
		k.box("paint", body.darkened(0.3), Vector3(x, 1.95, -0.48), Vector3(1.25, 0.12, 0.06))                       # header
		if not vend:
			k.box("rubber", DARK, Vector3(x, 1.45, -0.46), Vector3(0.7, 0.5, 0.02))
			k.box("screen", Color.WHITE, Vector3(x, 1.45, -0.472), Vector3(0.62, 0.42, 0.004))
			k.box("metal_dark", DARK, Vector3(x - 0.3, 1.05, -0.47), Vector3(0.18, 0.12, 0.04))                       # card reader
			k.box("metal_dark", DARK, Vector3(x + 0.2, 1.05, -0.462), Vector3(0.25, 0.015, 0.01))                     # coin slot
			k.box("metal_dark", DARK, Vector3(x, 0.55, -0.46), Vector3(0.4, 0.12, 0.04))                              # ticket tray
			k.box("plastic_gloss", Color(0.02, 0.1, 0.4), Vector3(x, 1.8, -0.462), Vector3(1.1, 0.12, 0.01))          # line colour band
		else:
			k.box("vend", Color.WHITE, Vector3(x - 0.15, 1.25, -0.462), Vector3(0.8, 1.2, 0.004))
			for r in 5:
				for c in 5:
					var can := Vector3(x - 0.47 + c * 0.16, 0.8 + r * 0.22, -0.47)
					var col := [Color(0.6, 0.02, 0.02), Color(0.02, 0.2, 0.5), Color(0.6, 0.45, 0.02), Color(0.02, 0.35, 0.05), Color(0.6, 0.6, 0.6)][(r + c) % 5] as Color
					k.cyl("paint", col, can, can + Vector3(0, 0.12, 0), 0.03, -1.0, 8)
			k.box("metal_dark", DARK, Vector3(x + 0.43, 1.3, -0.47), Vector3(0.2, 0.45, 0.03))                        # keypad panel
			k.box("metal_dark", DARK, Vector3(x - 0.15, 0.4, -0.47), Vector3(0.7, 0.18, 0.04))                        # flap


static func _lamp_post(k: PartKit, glow: Color) -> void:
	var key := "lamp_" + glow.to_html(false)
	k.custom_mats["lens"] = _glow(key, glow.lerp(Color.WHITE, 0.35), 2.2)
	var iron := Color(0.03, 0.035, 0.035)
	# Cast base: an octagonal plinth with a moulded top, an access door and four foot bolts.
	k.lathe("metal_dark", iron, Vector3.ZERO, Vector3.UP, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.26, 0.0),
		Vector2(0.26, 0.08), Vector2(0.2, 0.12), Vector2(0.18, 0.55), Vector2(0.22, 0.6), Vector2(0.14, 0.7),
		Vector2(0.1, 0.8), Vector2(0.0, 0.8)]), 8)
	k.box("metal_dark", iron.lightened(0.04), Vector3(0, 0.33, -0.18), Vector3(0.14, 0.3, 0.02))
	k.box("metal_dark", Color(0.08, 0.08, 0.08), Vector3(0.04, 0.33, -0.192), Vector3(0.02, 0.03, 0.01))
	for i in 4:
		var a := TAU * (i + 0.5) / 4.0
		var b := Vector3(cos(a) * 0.2, 0.08, sin(a) * 0.2)
		k.cyl("metal", Color(0.3, 0.28, 0.25), b, b + Vector3(0, 0.03, 0), 0.02, -1.0, 6)
	# The pole, tapering, with collars and the ladder bar a lamp fitter leans on.
	k.cyl("metal_dark", iron, Vector3(0, 0.8, 0), Vector3(0, 5.35, 0), 0.075, 0.05, 12)
	for y: float in [0.85, 2.6, 5.3]:
		k.torus("metal_dark", iron, Vector3(0, y, 0), Vector3.UP, 0.07, 0.02, 12, 5)
	k.cyl("metal_dark", iron, Vector3(-0.32, 4.6, 0), Vector3(0.32, 4.6, 0), 0.02, -1.0, 6)
	for x: float in [-0.32, 0.32]:
		k.blob("metal_dark", iron, Vector3(x, 4.6, 0), Vector3(0.03, 0.03, 0.03), Basis.IDENTITY, 0.5, 8, 4)
	# Lantern: a tapered seat, four corner posts round glowing panes, a hipped cap and a finial.
	k.lathe("metal_dark", iron, Vector3(0, 5.35, 0), Vector3.UP, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.06, 0.0),
		Vector2(0.2, 0.25), Vector2(0.22, 0.3), Vector2(0.0, 0.3)]), 8)
	for i in 4:
		var a := TAU * i / 4.0
		var d := Vector3(cos(a), 0, sin(a))
		var t := Vector3(-d.z, 0, d.x)
		k.box("lens", Color.WHITE, d * 0.155 + Vector3(0, 5.95, 0), d.abs() * 0.01 + t.abs() * 0.26 + Vector3(0, 0.58, 0))
		var c := (d + t) * 0.16
		k.cyl("metal_dark", iron, c + Vector3(0, 5.65, 0), c + Vector3(0, 6.26, 0), 0.015, -1.0, 6)
	k.lathe("metal_dark", iron, Vector3(0, 6.25, 0), Vector3.UP, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.3, 0.0),
		Vector2(0.3, 0.03), Vector2(0.05, 0.22), Vector2(0.04, 0.3), Vector2(0.06, 0.33), Vector2(0.0, 0.4)]), 8)


static func _quay(k: PartKit, ring: bool) -> void:
	var conc := Color(0.085, 0.082, 0.075)
	var sea := 1.3                                          # still water is 1.3 m below the quay
	k.box("paint_matte", conc, Vector3(0, 0.52, 0), Vector3(4.98, 1.04, 0.56))
	k.box("paint_matte", conc.darkened(0.1), Vector3(0, -(sea + 0.4) * 0.5, 0.26), Vector3(4.98, sea + 0.4, 0.1))  # face into the sea
	k.box("paint_matte", Color(0.035, 0.04, 0.03), Vector3(0, -sea + 0.25, 0.315), Vector3(4.98, 0.5, 0.012))     # wet tide band
	k.box("fabric", Color(0.02, 0.05, 0.015), Vector3(0, -sea + 0.06, 0.322), Vector3(4.98, 0.14, 0.012))         # weed at the waterline
	for x: float in [-1.9, 0.6]:                                                                                  # rust streaks
		k.box("paint_matte", Color(0.14, 0.06, 0.02), Vector3(x, 0.55, 0.282), Vector3(0.05, 0.7, 0.004))
	for x: float in [-1.25, 1.25]:                                                                                # weep holes
		k.cyl("rubber", Color(0.01, 0.01, 0.01), Vector3(x, 0.15, 0.27), Vector3(x, 0.15, 0.29), 0.035, -1.0, 8)
	for i in 4:                                                                                                    # granite coping slabs
		var x := -1.875 + i * 1.25
		k.box("paint_matte", Color(0.11, 0.105, 0.1) if i % 2 else Color(0.1, 0.097, 0.092), Vector3(x, 1.12, 0), Vector3(1.235, 0.16, 0.7))
	k.box("rubber", Color(0.01, 0.01, 0.01), Vector3(2.49, 0.52, 0), Vector3(0.02, 1.04, 0.57))                    # expansion joint
	# D-1507: a yellow safety line painted along the coping's sea edge, worn through in patches.
	for i in 6:
		if i == 2 or i == 5:
			continue
		var x := -2.08 + i * 0.83
		k.box("paint_matte", Color(0.48, 0.38, 0.06), Vector3(x, 1.2025, 0.27), Vector3(0.8, 0.005, 0.1))
	if ring:
		# A cast-iron mooring bollard on the coping: a bolted base plate, a waisted post with a flared cap that
		# keeps a rope from riding off, painted black and worn to rust on the cap's rim where the ropes rub.
		var b := Vector3(-1.0, 1.2, 0.0)
		k.box("metal_dark", Color(0.05, 0.05, 0.05), b + Vector3(0, 0.02, 0), Vector3(0.46, 0.04, 0.46))
		for bx: float in [-0.18, 0.18]:
			for bz: float in [-0.18, 0.18]:
				k.cyl("metal", Color(0.12, 0.08, 0.05), b + Vector3(bx, 0.04, bz), b + Vector3(bx, 0.07, bz), 0.022, -1.0, 6)
		k.lathe("metal_dark", Color(0.055, 0.055, 0.055), b + Vector3(0, 0.04, 0), Vector3.UP, PackedVector2Array([
			Vector2(0.17, 0.0), Vector2(0.15, 0.06), Vector2(0.12, 0.2), Vector2(0.115, 0.32), Vector2(0.13, 0.4),
			Vector2(0.19, 0.44), Vector2(0.19, 0.47), Vector2(0.14, 0.5), Vector2(0.0, 0.51)]), 16)
		k.torus("metal", Color(0.16, 0.08, 0.035), b + Vector3(0, 0.495, 0), Vector3.UP, 0.18, 0.012, 16, 4)   # rust on the rim
		var p := Vector3(0, -0.4, 0.33)
		k.box("metal", Color(0.12, 0.06, 0.03), p + Vector3(0, 0.12, 0), Vector3(0.14, 0.14, 0.04))
		k.torus("metal", Color(0.14, 0.07, 0.03), p + Vector3(0, -0.02, 0.04), Vector3.FORWARD, 0.12, 0.016, 16, 6)
		k.box("rubber", Color(0.02, 0.02, 0.02), Vector3(1.5, -0.55, 0.38), Vector3(0.3, 0.9, 0.16))              # fender
		for y: float in [-0.2, -0.9]:
			k.cyl("metal", Color(0.12, 0.06, 0.03), Vector3(1.5, y, 0.29), Vector3(1.5, y, 0.47), 0.012, -1.0, 6)


static func _pier_rail(k: PartKit, pile: bool) -> void:
	var galv := Color(0.21, 0.22, 0.21)
	k.box("paint", galv, Vector3(-0.95, 0.5, 0), Vector3(0.06, 1.0, 0.06))                                       # post
	k.box("paint", galv.darkened(0.2), Vector3(-0.95, 0.01, 0), Vector3(0.16, 0.02, 0.16))                        # base plate
	k.box("paint_matte", Color(0.13, 0.06, 0.02), Vector3(-0.95, 0.05, 0), Vector3(0.065, 0.08, 0.065))           # rust at the foot
	for b in 4:
		k.cyl("metal", Color(0.3, 0.3, 0.3), Vector3(-0.95 + (b % 2 - 0.5) * 0.11, 0.02, (b / 2 - 0.5) * 0.11),
			Vector3(-0.95 + (b % 2 - 0.5) * 0.11, 0.04, (b / 2 - 0.5) * 0.11), 0.01, -1.0, 6)
	k.cyl("paint", galv, Vector3(-1.0, 0.98, 0), Vector3(1.0, 0.98, 0), 0.024, -1.0, 10)                         # top rail
	k.cyl("paint", galv, Vector3(-1.0, 0.52, 0), Vector3(1.0, 0.52, 0), 0.016, -1.0, 8)                          # mid rail
	k.box("paint", galv.darkened(0.1), Vector3(0, 0.08, 0), Vector3(1.86, 0.12, 0.008))                          # kick plate
	if pile:
		var wood := Color(0.035, 0.024, 0.015)
		k.cyl("wood", wood, Vector3(0, -0.3, 0.1), Vector3(0, -3.2, 0.1), 0.17, 0.16, 10)
		k.cyl("paint_matte", Color(0.02, 0.025, 0.012), Vector3(0, -1.25, 0.1), Vector3(0, -1.6, 0.1), 0.175, -1.0, 10)         # tide-line slime
		k.box("wood", wood.lightened(0.05), Vector3(0, -0.45, 0.1), Vector3(2.0, 0.22, 0.12))                     # waler under the deck edge
		k.cyl("wood", wood, Vector3(-0.9, -0.5, 0.1), Vector3(0.0, -1.25, 0.1), 0.05, -1.0, 6)                    # brace


static func _perimeter(k: PartKit, b: bool) -> void:
	var conc := Color(0.07, 0.068, 0.063)
	var f := 0.5                                            # the map-side face
	k.box("paint_matte", conc, Vector3(0, 2.8, 0.25), Vector3(4.6, 5.6, 0.5))                                    # panel
	for y in 8:                                                                                                    # formwork lines
		k.box("paint_matte", conc.darkened(0.25), Vector3(0, 0.55 + y * 0.66, f + 0.002), Vector3(4.6, 0.02, 0.004))
	k.box("paint_matte", conc.lightened(0.08), Vector3(2.5, 3.0, 0.2), Vector3(0.45, 6.0, 0.7))                  # pilaster
	k.box("paint_matte", conc.lightened(0.04), Vector3(0, 5.75, 0.25), Vector3(5.0, 0.3, 0.6))                  # coping
	k.box("paint_matte", conc.lightened(0.06), Vector3(0, 5.92, 0.25), Vector3(5.0, 0.05, 0.66))
	k.box("paint_matte", conc.darkened(0.15), Vector3(0, 0.12, f + 0.02), Vector3(5.0, 0.24, 0.05))             # footing
	k.box("fabric", Color(0.02, 0.028, 0.012), Vector3(0, 0.3, f + 0.004), Vector3(4.6, 0.36, 0.004))          # damp and moss
	var rng := RandomNumberGenerator.new()
	rng.seed = 77 if b else 31
	for i in 5:                                                                                                    # rain stains
		var x := rng.randf_range(-2.1, 2.1)
		var l := rng.randf_range(1.0, 3.2)
		var w := rng.randf_range(0.04, 0.16)
		k.box("paint_matte", conc.darkened(0.18), Vector3(x, 5.6 - l * 0.5, f + 0.003), Vector3(w, l, 0.004))
		k.box("paint_matte", conc.darkened(0.3), Vector3(x, 5.6 - l * 0.25, f + 0.004), Vector3(w * 0.5, l * 0.5, 0.004))
	# Brackets leaning in over the map with three strands of barbed wire, and a coil of razor wire on the coping.
	var dark := Color(0.06, 0.06, 0.06)
	var lean := Vector3(0, 0.55, 0.45)
	k.cyl("metal_dark", dark, Vector3(2.5, 5.95, 0.3), Vector3(2.5, 5.95, 0.3) + lean, 0.02, -1.0, 6)
	for w in 3:
		var t := (w + 1) / 3.0
		var p := Vector3(0, 5.95, 0.3) + lean * t
		var pts := PackedVector3Array()
		for j in 9:
			pts.append(Vector3(-2.5 + j * 0.625, p.y - 0.03 * sin(PI * j / 8.0), p.z))
		k.tube("metal_dark", dark, pts, 0.004, 3, false)
		for j in 8:                                                                                                # barbs
			var q := Vector3(-2.2 + j * 0.625, p.y, p.z)
			k.box("metal_dark", dark, q, Vector3(0.012, 0.04, 0.012), Basis(Vector3.RIGHT, 0.7))
	k.spring("paint", Color(0.18, 0.18, 0.18), Vector3(-2.5, 6.15, 0.25), Vector3(2.5, 6.15, 0.25), 0.2, 0.004, 11.0, 3)
	if b:
		k.cyl("paint", Color(0.1, 0.1, 0.11), Vector3(-1.5, 5.6, f + 0.1), Vector3(-1.5, 0.15, f + 0.1), 0.05, -1.0, 8)  # drain pipe
		for y: float in [1.2, 3.0, 4.8]:
			k.box("metal_dark", dark, Vector3(-1.5, y, f + 0.05), Vector3(0.14, 0.04, 0.1))
		k.box("paint_matte", Color(0.13, 0.125, 0.115), Vector3(1.0, 1.6, f + 0.005), Vector3(1.1, 0.8, 0.008))  # rendered patch


static func _win_ac(k: PartKit) -> void:
	var f := BuildingParts.FACE
	var case_c := Color(0.32, 0.32, 0.3)
	var c := Vector3(0.38, -0.5, f + 0.17)                  # under the sill, a little to one side
	k.box("paint", case_c, c, Vector3(0.8, 0.55, 0.28))
	k.box("paint", case_c.darkened(0.15), c + Vector3(0, 0.285, 0), Vector3(0.82, 0.02, 0.3))      # lid
	var fan := c + Vector3(-0.1, 0, 0.142)
	k.annulus("metal_dark", Color(0.05, 0.05, 0.05), fan, Vector3.BACK, 0.2, 0.22, 0.006, 24)      # the fan's guard
	for r: float in [0.06, 0.11, 0.16]:
		k.torus("metal_dark", Color(0.05, 0.05, 0.05), fan, Vector3.BACK, r, 0.0025, 20, 3)
	for i in 4:
		var a := TAU * i / 4.0 + 0.4
		k.box("metal_dark", Color(0.05, 0.05, 0.05), fan + Vector3(cos(a), sin(a), 0) * 0.1, Vector3(0.2, 0.006, 0.004), Basis(Vector3.BACK, a))
	k.cyl("metal_dark", Color(0.02, 0.02, 0.02), fan - Vector3(0, 0, 0.06), fan - Vector3(0, 0, 0.01), 0.19, -1.0, 20)  # dark inside
	for i in 9:                                                                                          # fins at the side
		k.box("metal", Color(0.3, 0.3, 0.3), c + Vector3(0.2 + i * 0.022, 0, 0.142), Vector3(0.006, 0.45, 0.004))
	for x: float in [-0.3, 0.3]:                                                                       # brackets into the wall
		k.box("metal_dark", Color(0.08, 0.08, 0.08), c + Vector3(x, -0.29, -0.02), Vector3(0.04, 0.03, 0.34))
		k.box("metal_dark", Color(0.08, 0.08, 0.08), Vector3(c.x + x, c.y - 0.15, f + 0.02), Vector3(0.04, 0.3, 0.03))
		k.cyl("metal_dark", Color(0.08, 0.08, 0.08), Vector3(c.x + x, c.y - 0.28, f + 0.3), Vector3(c.x + x, c.y - 0.05, f + 0.02), 0.01, -1.0, 6)
	for i in 2:                                                                                        # copper pipes up into the wall
		var px := c.x + 0.42 + i * 0.03
		k.tube("metal", Color(0.3, 0.14, 0.06), PackedVector3Array([Vector3(px - 0.04, c.y + 0.1, c.z), Vector3(px, c.y + 0.1, c.z),
			Vector3(px, c.y + 0.1, f + 0.03), Vector3(px, c.y + 0.4, f + 0.03), Vector3(px, c.y + 0.42, f - 0.02)]), 0.009, 6, true)
	k.box("paint_matte", Color(0.03, 0.03, 0.03), Vector3(c.x - 0.3, c.y - 0.9, f + 0.004), Vector3(0.12, 1.0, 0.004))  # drip stain


static func _win_grille(k: PartKit) -> void:
	var f := BuildingParts.FACE
	var w := BuildingParts.WIN_W + 0.12
	var h := BuildingParts.WIN_H + 0.12
	var d := 0.14
	var steel := Color(0.04, 0.045, 0.045)
	var y0 := -0.06
	for x: float in [-w * 0.5, w * 0.5]:                                                                  # the frame's sides
		k.box("metal_dark", steel, Vector3(x, y0 + h * 0.5, f + d), Vector3(0.03, h, 0.03))
		k.box("metal_dark", steel, Vector3(x, y0 + 0.015, f + d * 0.5), Vector3(0.03, 0.03, d))
		k.box("metal_dark", steel, Vector3(x, y0 + h - 0.015, f + d * 0.5), Vector3(0.03, 0.03, d))
	for y: float in [y0, y0 + h * 0.5, y0 + h]:                                                         # rails
		k.box("metal_dark", steel, Vector3(0, y, f + d), Vector3(w, 0.03, 0.03))
	k.box("metal_dark", steel, Vector3(0, y0 + h + 0.01, f + d * 0.5), Vector3(w, 0.02, d))          # top, against the rain
	var n := 12
	for i in n - 1:                                                                                     # bars
		var x := -w * 0.5 + w * (i + 1) / n
		k.cyl("metal_dark", steel, Vector3(x, y0, f + d), Vector3(x, y0 + h, f + d), 0.008, -1.0, 6)
	for i in 3:
		k.box("paint_matte", Color(0.14, 0.06, 0.02), Vector3(-w * 0.5 + 0.2 + i * 0.6, y0 + 0.02, f + d + 0.016), Vector3(0.1, 0.012, 0.004))  # rust


## A box grille (D-1261): the steel cage Indian flats build out over a window in place of a balcony — a sheet-steel
## tray on two brackets, bars round the front and sides with a band of rings, a lid under the sunshade — holding
## potted plants (win_box) or the washing on a line (win_box_b). Only over blind windows, and closed on every side,
## so it never reads as a ledge you could stand on.
static func _win_box(k: PartKit, washing: bool) -> void:
	var f := BuildingParts.FACE
	var w := BuildingParts.WIN_W + 0.2
	var h := BuildingParts.WIN_H + 0.12
	var d := 0.46
	var y0 := -0.1
	var steel := Color(0.05, 0.055, 0.05) if not washing else Color(0.1, 0.2, 0.17)   # black or painted green
	var z1 := f + d
	# The tray and its angle-iron rim, and the brackets under it into the wall.
	k.box("paint", steel.lightened(0.05), Vector3(0, y0 - 0.01, f + d * 0.5), Vector3(w, 0.012, d))
	k.box("metal_dark", steel, Vector3(0, y0, z1), Vector3(w + 0.03, 0.04, 0.03))
	for x: float in [-w * 0.5, w * 0.5]:
		k.box("metal_dark", steel, Vector3(x, y0, f + d * 0.5), Vector3(0.03, 0.04, d))
	for x: float in [-w * 0.35, w * 0.35]:
		k.tube("metal_dark", steel, PackedVector3Array([Vector3(x, y0 - 0.02, z1 - 0.04), Vector3(x, y0 - 0.34, f + 0.01)]), 0.012, 6)
		k.box("metal_dark", steel, Vector3(x, y0 - 0.34, f + 0.005), Vector3(0.07, 0.09, 0.01))
		k.box("paint_matte", Color(0.15, 0.06, 0.02), Vector3(x, y0 - 0.52, f + 0.002), Vector3(0.03, 0.3, 0.003))   # rust run
	# Corner posts and the top frame (under the sunshade), and a thin lid.
	for x: float in [-w * 0.5, w * 0.5]:
		k.box("metal_dark", steel, Vector3(x, y0 + h * 0.5, z1), Vector3(0.03, h, 0.03))
		k.box("metal_dark", steel, Vector3(x, y0 + h, f + d * 0.5), Vector3(0.03, 0.03, d))
	k.box("metal_dark", steel, Vector3(0, y0 + h, z1), Vector3(w + 0.03, 0.03, 0.03))
	k.box("paint", steel.lightened(0.08), Vector3(0, y0 + h + 0.02, f + d * 0.5), Vector3(w + 0.04, 0.008, d + 0.02))
	# Bars: front and both sides, broken by a band of rings between two rails a third of the way up.
	var band := y0 + h * 0.3
	for y: float in [band - 0.06, band + 0.06]:
		k.box("metal_dark", steel, Vector3(0, y, z1), Vector3(w, 0.02, 0.012))
		for x: float in [-w * 0.5, w * 0.5]:
			k.box("metal_dark", steel, Vector3(x, y, f + d * 0.5), Vector3(0.012, 0.02, d))
	var n := 14
	for i in n - 1:
		var x := -w * 0.5 + w * (i + 1) / n
		k.cyl("metal_dark", steel, Vector3(x, y0, z1), Vector3(x, band - 0.06, z1), 0.007, -1.0, 5, false)
		k.cyl("metal_dark", steel, Vector3(x, band + 0.06, z1), Vector3(x, y0 + h, z1), 0.007, -1.0, 5, false)
		k.torus("metal_dark", steel, Vector3(x + w / n * 0.5, band, z1), Vector3.BACK, 0.045, 0.005, 12, 4)
	for sx: float in [-1.0, 1.0]:
		for i in 3:
			var z := f + d * (i + 1) / 4.0
			k.cyl("metal_dark", steel, Vector3(sx * w * 0.5, y0, z), Vector3(sx * w * 0.5, y0 + h, z), 0.007, -1.0, 5, false)
	if washing:
		# A line across under the lid with the washing pegged on it: a towel, a shirt, a dupatta.
		var ly := y0 + h - 0.06
		k.cyl("fabric", Color(0.75, 0.73, 0.68), Vector3(-w * 0.5, ly, f + d * 0.55), Vector3(w * 0.5, ly, f + d * 0.55), 0.002, -1.0, 4, false)
		var items := [[-0.5, 0.32, 0.55, Color(0.45, 0.08, 0.06)], [-0.05, 0.42, 0.62, Color(0.55, 0.6, 0.66)],
			[0.45, 0.2, 0.85, Color(0.62, 0.42, 0.04)]]
		for it: Array in items:
			var cx := float(it[0]) * w * 0.5 / 0.6
			var cw := float(it[1])
			var ch := float(it[2])
			k.box("fabric", it[3], Vector3(cx, ly - ch * 0.5, f + d * 0.55), Vector3(cw, ch, 0.008), Basis(Vector3.UP, 0.08 * cx))
			if cw > 0.4:   # the shirt's sleeves
				for sx: float in [-1.0, 1.0]:
					k.box("fabric", it[3], Vector3(cx + sx * cw * 0.55, ly - 0.12, f + d * 0.55), Vector3(0.12, 0.2, 0.007), Basis(Vector3.BACK, sx * 0.5))
			for px: float in [-cw * 0.4, cw * 0.4]:
				k.box("plastic_gloss", Color(0.1, 0.35, 0.7), Vector3(cx + px, ly - 0.005, f + d * 0.55), Vector3(0.012, 0.04, 0.014))
	else:
		# Pots on the tray: terracotta, each with a rim and a plant.
		var pots := [[-0.55, 0.11, 0.15], [-0.15, 0.09, 0.12], [0.3, 0.13, 0.17], [0.65, 0.08, 0.11]]
		for i in pots.size():
			var pt: Array = pots[i]
			var c := Vector3(float(pt[0]) * w * 0.5 / 0.7, y0, f + d * (0.45 + 0.1 * (i % 2)))
			var r := float(pt[1])
			var ph := float(pt[2])
			var clay := Color(0.42, 0.14, 0.06) if i % 3 != 2 else Color(0.08, 0.09, 0.1)   # one black plastic pot
			k.cyl("paint_matte", clay, c, c + Vector3(0, ph, 0), r * 0.72, r, 12)
			k.cyl("paint_matte", clay.lightened(0.08), c + Vector3(0, ph - 0.02, 0), c + Vector3(0, ph + 0.01, 0), r * 1.08, -1.0, 12)
			k.cyl("paint_matte", Color(0.08, 0.05, 0.03), c + Vector3(0, ph - 0.012, 0), c + Vector3(0, ph - 0.008, 0), r * 0.95, -1.0, 12)  # soil
			var rng := RandomNumberGenerator.new()
			rng.seed = 77 + i
			var leaves := 9 if i != 1 else 14
			for j in leaves:
				var a := rng.randf() * TAU
				var up := rng.randf_range(0.08, 0.32) * (1.4 if i == 2 else 1.0)
				var tip := c + Vector3(cos(a) * r * rng.randf_range(0.3, 1.3), ph + up, sin(a) * r * rng.randf_range(0.3, 1.0))
				k.tube("leather", Color(0.1, 0.2, 0.05), PackedVector3Array([c + Vector3(0, ph, 0), (c + Vector3(0, ph, 0)).lerp(tip, 0.6) + Vector3(0, 0.04, 0)]), 0.004, 4, false)
				k.blob("leather", Color(0.06, 0.24, 0.04).lerp(Color(0.2, 0.3, 0.05), rng.randf()), tip,
					Vector3(0.05, 0.012, 0.025) * rng.randf_range(0.7, 1.2), Basis(Vector3.UP, a) * Basis(Vector3.FORWARD, rng.randf_range(-0.6, 0.6)), 0.5, 8, 4)


# ---------------------------------------------------------------- shop signs (D-1256)

## Fictional shop names (no real brands), the board's lit colour, the letters' colour, and a mark beside the name.
const SIGNS := [
	["SAGAR FISH CO", Color(0.05, 0.32, 0.62), Color(0.96, 0.92, 0.2), "fish"],
	["LAXMI HARDWARE", Color(0.75, 0.62, 0.08), Color(0.55, 0.05, 0.04), "none"],
	["STAR MOBILES", Color(0.62, 0.06, 0.08), Color(0.97, 0.97, 0.95), "star"],
	["ANAND MEDICAL", Color(0.9, 0.9, 0.88), Color(0.05, 0.4, 0.12), "cross"],
	["GANESH TEA", Color(0.08, 0.42, 0.16), Color(0.98, 0.85, 0.3), "none"],
	["BOMBAY BAKERS", Color(0.55, 0.2, 0.05), Color(0.98, 0.94, 0.82), "none"],
]

## A 5 × 7 pixel font, enough for the names above (each row left to right, "#" = lit).
const FONT := {
	"A": [".###.", "#...#", "#...#", "#####", "#...#", "#...#", "#...#"],
	"B": ["####.", "#...#", "#...#", "####.", "#...#", "#...#", "####."],
	"C": [".####", "#....", "#....", "#....", "#....", "#....", ".####"],
	"D": ["####.", "#...#", "#...#", "#...#", "#...#", "#...#", "####."],
	"E": ["#####", "#....", "#....", "####.", "#....", "#....", "#####"],
	"F": ["#####", "#....", "#....", "####.", "#....", "#....", "#...."],
	"G": [".####", "#....", "#....", "#.###", "#...#", "#...#", ".###."],
	"H": ["#...#", "#...#", "#...#", "#####", "#...#", "#...#", "#...#"],
	"I": ["#####", "..#..", "..#..", "..#..", "..#..", "..#..", "#####"],
	"K": ["#...#", "#..#.", "#.#..", "##...", "#.#..", "#..#.", "#...#"],
	"L": ["#....", "#....", "#....", "#....", "#....", "#....", "#####"],
	"M": ["#...#", "##.##", "#.#.#", "#.#.#", "#...#", "#...#", "#...#"],
	"N": ["#...#", "##..#", "#.#.#", "#..##", "#...#", "#...#", "#...#"],
	"O": [".###.", "#...#", "#...#", "#...#", "#...#", "#...#", ".###."],
	"R": ["####.", "#...#", "#...#", "####.", "#.#..", "#..#.", "#...#"],
	"S": [".####", "#....", "#....", ".###.", "....#", "....#", "####."],
	"T": ["#####", "..#..", "..#..", "..#..", "..#..", "..#..", "..#.."],
	"U": ["#...#", "#...#", "#...#", "#...#", "#...#", "#...#", ".###."],
	"W": ["#...#", "#...#", "#...#", "#.#.#", "#.#.#", "##.##", "#...#"],
	"X": ["#...#", "#...#", ".#.#.", "..#..", ".#.#.", "#...#", "#...#"],
	"Y": ["#...#", "#...#", ".#.#.", "..#..", "..#..", "..#..", "..#.."],
	"1": ["..#..", ".##..", "#.#..", "..#..", "..#..", "..#..", "#####"],
}


## Which sign (or −1 for none) a shop door at `pos` gets: fixed by where it is, about four in five shops. The fish
## market hall is one business, so every door of it carries its name.
static func sign_for(pos: Vector3, sector := "") -> int:
	if sector == "fish_market":
		return 0
	var h := absi((int(round(pos.x)) * 73856093) ^ (int(round(pos.z)) * 19349663)) / 7
	return -1 if h % 5 == 0 else h % SIGNS.size()


## The lit pixels of `text` as runs [column, row, length] (row 0 at the top), so each run is one raised bar.
static func letter_runs(text: String) -> Array:
	var runs := []
	for i in text.length():
		var rows: Array = FONT.get(text[i], [])
		for r in rows.size():
			var row: String = rows[r]
			var start := -1
			for x in 6:
				var lit := x < 5 and row[x] == "#"
				if lit and start < 0:
					start = x
				elif not lit and start >= 0:
					runs.append([i * 6 + start, r, x - start])
					start = -1
	return runs


## D-1553: the same letters drawn as a signwriter's strokes (centre lines in the font's 5 × 7 cell, y up from the foot),
## for signs people see up close: the pixel font showed as square blocks. A letter with no strokes falls back to it.
static func strokes(ch: String) -> Array:
	match ch:
		"A": return [_pl([0, 0, 2, 6, 4, 0]), _pl([0.8, 2, 3.2, 2])]
		"B": return [_pl([0, 0, 0, 6]), _bowl(0, 3.1, 6, 3.7), _bowl(0, 0, 3.1, 4)]
		"C": return [_arc(2.2, 3, 2.2, 3, 42, 318, 14)]
		"D": return [_pl([0, 0, 0, 6]), _bowl(0, 0, 6, 4)]
		"E": return [_pl([4, 6, 0, 6, 0, 0, 4, 0]), _pl([0.5, 3.1, 3.3, 3.1])]
		"F": return [_pl([4, 6, 0, 6, 0, 0]), _pl([0.5, 3.1, 3.3, 3.1])]
		"G": return [_arc(2.2, 3, 2.2, 3, 42, 325, 14), _pl([2.6, 2.7, 4.05, 2.7, 4.05, 0.7])]
		"H": return [_pl([0, 0, 0, 6]), _pl([4, 0, 4, 6]), _pl([0.5, 3.1, 3.5, 3.1])]
		"I": return [_pl([2, 0, 2, 6])]
		"J": return [_pl([3.4, 6, 3.4, 1.8]), _arc(1.7, 1.8, 1.7, 1.8, 180, 360, 9)]
		"K": return [_pl([0, 0, 0, 6]), _pl([3.8, 6, 0.4, 2.6]), _pl([1.5, 3.6, 4, 0])]
		"L": return [_pl([0, 6, 0, 0, 3.8, 0])]
		"M": return [_pl([0, 0, 0, 6]), _pl([4, 0, 4, 6]), _pl([0.15, 5.8, 2, 2, 3.85, 5.8])]
		"N": return [_pl([0, 0, 0, 6]), _pl([4, 0, 4, 6]), _pl([0.15, 5.8, 3.85, 0.2])]
		"O": return [_arc(2, 3, 2.1, 3, 0, 360, 20)]
		"P": return [_pl([0, 0, 0, 6]), _bowl(0, 2.7, 6, 3.9)]
		"R": return [_pl([0, 0, 0, 6]), _bowl(0, 2.7, 6, 3.9), _pl([2, 2.7, 4, 0])]
		"S": return [_pl([3.8, 5.2, 3.1, 5.85, 2, 6, 0.9, 5.85, 0.25, 5.2, 0.2, 4.4, 0.7, 3.7, 2, 3.15, 3.3, 2.6, 3.85, 1.8,
				3.8, 0.9, 3.1, 0.2, 2, 0, 0.9, 0.15, 0.1, 0.8])]
		"T": return [_pl([0, 6, 4, 6]), _pl([2, 0, 2, 5.5])]
		"U": return [_pl([0, 6, 0, 2, 0.25, 0.95, 0.95, 0.2, 2, 0, 3.05, 0.2, 3.75, 0.95, 4, 2, 4, 6])]
		"V": return [_pl([0, 6, 2, 0, 4, 6])]
		"W": return [_pl([0, 6, 0.9, 0, 2, 4, 3.1, 0, 4, 6])]
		"X": return [_pl([0, 0, 4, 6]), _pl([0, 6, 4, 0])]
		"Y": return [_pl([0, 6, 2, 3, 4, 6]), _pl([2, 3, 2, 0])]
		"1": return [_pl([0.9, 4.9, 2.2, 6, 2.2, 0])]
	return []


static func _pl(xy: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in range(0, xy.size(), 2):
		out.append(Vector2(xy[i], xy[i + 1]))
	return out


static func _arc(cx: float, cy: float, rx: float, ry: float, a0: float, a1: float, n: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in n + 1:
		var a := deg_to_rad(lerpf(a0, a1, float(i) / n))
		out.append(Vector2(cx + cos(a) * rx, cy + sin(a) * ry))
	return out


## The bowl of a B, D, P or R: from the stem at `x`, out along the top `y1`, round to `wide` and back along `y0`.
static func _bowl(x: float, y0: float, y1: float, wide: float) -> PackedVector2Array:
	var ry := (y1 - y0) * 0.5
	var rx := minf(ry, wide - x) * (1.0 if y1 - y0 < 4.0 else 0.8)
	var out := _pl([x, y1])
	out.append_array(_arc(wide - rx, y0 + ry, rx, ry, 90, -90, 10))
	out.append(Vector2(x, y0))
	return out


## Letters `text` as flat strokes facing +z: left edge at `at.x`, centred on `at.y`, `px` metres a font cell, strokes
## `weight` cells wide.
static func write(k: PartKit, bucket: String, col: Color, text: String, at: Vector3, px: float, weight := 1.1) -> void:
	var front := func(_p: Vector3) -> Vector3: return Vector3(0, 0, 1)
	for i in text.length():
		var o := Vector3(at.x + (i * 6 + 0.5) * px, at.y - 3.0 * px, at.z)
		var lines := strokes(text[i])
		if lines.is_empty():
			for run: Array in letter_runs(text[i]):
				k.box(bucket, col, o + Vector3((run[0] + run[2] * 0.5 - 0.5) * px, (6 - run[1]) * px, 0), Vector3(run[2] * px * 1.02, px * 1.1, 0.004))
			continue
		for li in lines.size():
			var line: PackedVector2Array = lines[li]
			var n := line.size()
			var closed := n > 3 and line[0].distance_to(line[n - 1]) < 0.01
			var half := weight * 0.5
			var a := []
			var b := []
			for j in n:
				var d0 := (line[j] - line[j - 1]).normalized() if j > 0 else ((line[0] - line[n - 2]).normalized() if closed else Vector2.ZERO)
				var d1 := (line[j + 1] - line[j]).normalized() if j < n - 1 else ((line[1] - line[0]).normalized() if closed else Vector2.ZERO)
				var d := (d0 + d1).normalized()
				var across := Vector2(-d.y, d.x)
				var ref := d1 if d0 == Vector2.ZERO else d0
				var miter := minf(1.0 / maxf(absf(across.dot(Vector2(-ref.y, ref.x))), 0.2), 1.6)
				var c := line[j]
				if not closed and j == 0:
					c -= d1 * half * 0.8                  # the end of the brush stroke
				elif not closed and j == n - 1:
					c += d0 * half * 0.8
				var z := li * 0.0004                     # strokes that cross never share a plane
				var l := c + across * half * miter
				var r := c - across * half * miter
				a.append(o + Vector3(l.x * px, l.y * px, z))
				b.append(o + Vector3(r.x * px, r.y * px, z))
			k.grid(bucket, col, [a, b], false, false, front)


static func _shop_sign(k: PartKit, n: int) -> void:
	var spec: Array = SIGNS[n % SIGNS.size()]
	var text: String = spec[0]
	var back: Color = spec[1]
	var ink: Color = spec[2]
	var mark: String = spec[3]
	k.custom_mats["flex"] = _glow("flex_%d" % n, back.darkened(0.25), 0.35)
	k.keep_whole.append("ink")
	k.custom_mats["ink"] = _glow("ink_%d" % n, ink, 0.9)   # the printed letters glow through the flex, brighter
	var f := BuildingParts.FACE
	var w := BuildingParts.DOOR_W + 0.9
	var h := 0.72
	var y0 := 2.92                                          # just above the shutter's housing, under the floor line
	var z := f + 0.16                                       # the board's face
	var mid := Vector3(0, y0 + h * 0.5, 0)
	var steel := Color(0.09, 0.09, 0.09)
	# The lit flex face, and the steel box behind it.
	k.box("flex", Color.WHITE, mid + Vector3(0, 0, z), Vector3(w - 0.06, h - 0.06, 0.006))
	k.box("paint", Color(0.12, 0.12, 0.12), mid + Vector3(0, 0, z - 0.06), Vector3(w, h, 0.11))
	# Angle-iron frame round the face, with a drip lip on top.
	for sy: float in [-1.0, 1.0]:
		k.box("metal_dark", steel, mid + Vector3(0, sy * (h * 0.5 - 0.015), z + 0.008), Vector3(w + 0.02, 0.035, 0.02))
	for sx: float in [-1.0, 1.0]:
		k.box("metal_dark", steel, mid + Vector3(sx * (w * 0.5 - 0.015), 0, z + 0.008), Vector3(0.035, h, 0.02))
	k.box("metal_dark", steel, mid + Vector3(0, h * 0.5 + 0.01, z - 0.04), Vector3(w + 0.06, 0.012, 0.2))
	# Brackets into the wall and their bolts; the cable from the board's corner into the wall.
	for sx: float in [-0.4, 0.4]:
		var bx := sx * w
		k.box("metal_dark", steel, Vector3(bx, y0 + 0.08, (f + z) * 0.5 - 0.06), Vector3(0.04, 0.04, z - f))
		k.box("metal_dark", steel, Vector3(bx, y0 + 0.08, f + 0.004), Vector3(0.1, 0.1, 0.008))
		for by: float in [-0.03, 0.03]:
			k.cyl("metal", Color(0.3, 0.3, 0.3), Vector3(bx, y0 + 0.08 + by, f + 0.008), Vector3(bx, y0 + 0.08 + by, f + 0.016), 0.008, -1.0, 6)
	var cx := w * 0.5 - 0.1
	k.tube("rubber", Color(0.03, 0.03, 0.03), PackedVector3Array([Vector3(cx, y0, z - 0.1), Vector3(cx, y0 - 0.06, z - 0.12),
		Vector3(cx + 0.15, y0 - 0.12, f + 0.04), Vector3(cx + 0.35, y0 - 0.1, f + 0.012)]), 0.006, 6)
	# The name in raised letters (and the mark beside it), centred on the face.
	var cols := text.length() * 6 - 1 + (8 if mark != "none" else 0)
	var px := minf(0.065, (w - 0.3) / cols)
	var left := -cols * px * 0.5
	if mark != "none":
		_sign_mark(k, mark, Vector3(left + 3.0 * px, mid.y, z + 0.006), px)
		left += 8 * px
	write(k, "ink", Color.WHITE, text, Vector3(left, mid.y, z + 0.018), px, 1.25)   # clear of the face: closer flickers from across the street


static func _sign_mark(k: PartKit, mark: String, c: Vector3, px: float) -> void:
	var ink := Color.WHITE
	match mark:
		"cross":
			k.box("ink", ink, c + Vector3(0, 0, 0.002), Vector3(px * 6, px * 2, 0.01))
			k.box("ink", ink, c + Vector3(0, 0, 0.002), Vector3(px * 2, px * 6, 0.01))
		"star":
			var outline := PackedVector2Array()
			for i in 10:
				var a := PI * 0.5 + TAU * i / 10.0
				var r := px * (3.4 if i % 2 == 0 else 1.4)
				outline.append(Vector2(cos(a), sin(a)) * r)
			k.plate("ink", ink, c, Vector3.RIGHT, Vector3.UP, outline, 0.01)
		"fish":
			var outline := PackedVector2Array()
			for i in 16:
				var a := TAU * i / 16.0
				outline.append(Vector2(cos(a) * px * 2.6 + px * 0.6, sin(a) * px * 1.3))
			k.plate("ink", ink, c, Vector3.RIGHT, Vector3.UP, outline, 0.01)
			k.plate("ink", ink, c, Vector3.RIGHT, Vector3.UP, PackedVector2Array([Vector2(-px * 1.6, 0),
				Vector2(-px * 3.2, px * 1.4), Vector2(-px * 3.2, -px * 1.4)]), 0.01)


## A black (or blue) moulded rooftop water tank, part by part (D-1273): a ribbed drum on a low plinth, its shoulder
## rounding into a domed top with a threaded lid; the inlet pipe arching in over the top, the outlet with a valve at
## the foot, an overflow pipe, a stain where it has run down the plinth. Origin at the plinth's foot.
static func _water_tank(k: PartKit, col: Color) -> void:
	var plinth := Color(0.36, 0.35, 0.33)
	k.box("paint_matte", plinth, Vector3(0, 0.15, 0), Vector3(1.4, 0.3, 1.4))
	k.box("paint_matte", plinth.darkened(0.35), Vector3(0.71, 0.13, 0.25), Vector3(0.004, 0.26, 0.35))   # run-off stain
	var prof := PackedVector2Array([Vector2(0.0, 0.3), Vector2(0.6, 0.3), Vector2(0.63, 0.33)])
	var y := 0.33
	for i in 6:   # horizontal ribs round the drum
		prof.append(Vector2(0.64, y + 0.02))
		prof.append(Vector2(0.655, y + 0.05))
		prof.append(Vector2(0.655, y + 0.09))
		prof.append(Vector2(0.64, y + 0.12))
		prof.append(Vector2(0.632, y + 0.165))
		y += 0.165
	prof.append_array(PackedVector2Array([Vector2(0.62, y + 0.06), Vector2(0.55, y + 0.14), Vector2(0.4, y + 0.2),
		Vector2(0.24, y + 0.23), Vector2(0.235, y + 0.24)]))
	k.lathe("plastic_gloss", col, Vector3.ZERO, Vector3.UP, prof, 28)
	var top := y + 0.24
	# The lid: a threaded cap with grip ribs.
	k.lathe("polymer", col.lightened(0.04), Vector3(0, top, 0), Vector3.UP, PackedVector2Array([Vector2(0.235, 0.0),
		Vector2(0.235, 0.05), Vector2(0.22, 0.065), Vector2(0.0, 0.07)]), 24)
	for i in 12:
		var a := TAU * i / 12.0
		k.box("polymer", col, Vector3(cos(a) * 0.236, top + 0.028, sin(a) * 0.236), Vector3(0.012, 0.045, 0.02), Basis(Vector3.UP, -a))
	# Pipes: grey PVC inlet up from the roof and over into the top, the outlet and its valve, an overflow.
	var pvc := Color(0.55, 0.56, 0.55)
	k.tube("plastic_gloss", pvc, PackedVector3Array([Vector3(0.8, 0.0, -0.3), Vector3(0.8, top + 0.15, -0.3),
		Vector3(0.62, top + 0.22, -0.2), Vector3(0.3, top + 0.08, -0.15)]), 0.022, 8, true)
	k.tube("plastic_gloss", pvc, PackedVector3Array([Vector3(0.0, 0.45, -0.63), Vector3(0.0, 0.45, -0.85),
		Vector3(0.0, 0.0, -0.85)]), 0.025, 8, true)
	k.cyl("metal", Color(0.6, 0.45, 0.2), Vector3(-0.05, 0.45, -0.74), Vector3(0.05, 0.45, -0.74), 0.034, -1.0, 10)   # brass valve
	k.box("paint", Color(0.7, 0.12, 0.1), Vector3(0.0, 0.5, -0.74), Vector3(0.11, 0.015, 0.03))                        # its handle
	k.tube("plastic_gloss", pvc.darkened(0.1), PackedVector3Array([Vector3(-0.45, top - 0.2, 0.43),
		Vector3(-0.58, top - 0.2, 0.56), Vector3(-0.58, 0.3, 0.56)]), 0.016, 6, true)


## A hoarding on a roof: a lit printed face on a braced steel truss, flood lamps on arms, a walkway (D-1272).
## `yaw` turns it so its lit side faces the middle of the sector, where people are.
