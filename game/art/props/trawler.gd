class_name Trawler
extends Node3D
## The fishing trawler that waits at the end of the Docks pier, the boat extraction (realism pass, D-1240), in place
## of a 4 × 9 m box. A fictional wooden Indian coastal trawler, built part by part with PartKit:
##   • hull: round-bilge sections from a small transom to a raked stem, the sheer sweeping up to a high bow; painted
##     in bands with crisp edges: red-brown antifouling below the waterline, a white boot stripe, blue topsides, a
##     yellow sheer strake and a red rubbing strake; the bulwark's inside in weathered teal; a stem band;
##   • deck: planks with dark seams, a hatch coaming over the fish hold, bollards and cleats, an anchor and chain at
##     the bow, coils of rope, old tyres hung over the side as fenders;
##   • wheelhouse: planked walls with a door and windows all round, a roof with an overhang and a rail, a mast on top
##     with a lamp, an aerial and a searchlight, a lifebuoy on the side, a bulb burning over the door;
##   • fishing gear: a foremast with a boom and stays, small pennants, a heap of green net with orange floats, blue
##     fish crates stacked aft.
## Origin at the waterline, amidships; +z is the bow. It rides the swell gently (looks only; nothing collides).

const LENGTH := 9.0
const BEAM := 3.2
const DRAFT := 0.85
const DECK := 0.55               ## deck above the waterline amidships
const ANTIFOUL := Color(0.3, 0.06, 0.04)
const BOOT := Color(0.8, 0.8, 0.76)
const TOPSIDE := Color(0.02, 0.1, 0.42)
const SHEER := Color(0.75, 0.48, 0.02)
const RUB := Color(0.45, 0.04, 0.03)
const INNER := Color(0.06, 0.25, 0.24)
const PLANK := Color(0.28, 0.18, 0.09)
const HOUSE := Color(0.72, 0.7, 0.62)
const TRIM := Color(0.02, 0.2, 0.32)

var _t := 0.0
var _base := Vector3.ZERO


static func build() -> Trawler:
	var t := Trawler.new()
	t.name = "Trawler"
	var k := PartKit.new(false)
	k.custom_mats = {"bulb": _glow(Color(1.0, 0.82, 0.5), 3.0)}
	_hull(k)
	_deck(k)
	_wheelhouse(k)
	_gear(k)
	k.commit(t, "Hull", 200.0)
	return t


func _ready() -> void:
	_base = position


func _process(delta: float) -> void:
	_t += delta
	position.y = _base.y + 0.06 * sin(_t * 0.9) + 0.02 * sin(_t * 2.3)
	rotation.z = 0.025 * sin(_t * 0.7 + 1.0)
	rotation.x = 0.012 * sin(_t * 0.55)


static func _glow(c: Color, e: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = c
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = e
	return m


# ------------------------------------------------------------------------------------------------ hull shape

## Half-beam at the waterline-ish side, draft and sheer height at z (−LENGTH/2 stern … +LENGTH/2 bow).
static func _hw(z: float) -> float:
	var f := (z + LENGTH * 0.5) / LENGTH                          # 0 stern … 1 bow
	if f < 0.5:
		return BEAM * 0.5 * (0.82 + 0.18 * sin(f / 0.5 * PI * 0.5))
	return BEAM * 0.5 * maxf(cos((f - 0.5) / 0.5 * PI * 0.5), 0.0) ** 0.8


static func _draft(z: float) -> float:
	var f := (z + LENGTH * 0.5) / LENGTH
	return DRAFT * (0.75 + 0.25 * sin(clampf(f, 0.0, 1.0) * PI)) * (1.0 - smoothstep(0.85, 1.0, f) * 0.85)


static func _sheer(z: float) -> float:
	var f := (z + LENGTH * 0.5) / LENGTH
	return 1.15 + 0.15 * (1.0 - f) + 0.75 * pow(f, 3.0)


## The hull side at z, parameter s from 0 (keel) to 1 (sheer), side ±1.
static func _hp(z: float, s: float, side: float) -> Vector3:
	var hw := _hw(z)
	var dr := _draft(z)
	if s < 0.6:
		var th := s / 0.6 * PI * 0.5
		return Vector3(side * hw * sin(th) ** 0.85, -dr * cos(th), z)
	var u := (s - 0.6) / 0.4
	return Vector3(side * (hw + 0.08 * u * (1.0 - absf(z) / LENGTH)), _sheer(z) * u, z)


## s where the side reaches height y at z.
static func _s_at(z: float, y: float) -> float:
	var lo := 0.0
	var hi := 1.0
	for i in 24:
		var m := (lo + hi) * 0.5
		if _hp(z, m, 1.0).y < y:
			lo = m
		else:
			hi = m
	return (lo + hi) * 0.5


static func _zs(n: int) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for i in n + 1:
		out.append(-LENGTH * 0.5 + LENGTH * 0.999 * i / n)
	return out


## One painted band of the outside, between heights y0 and y1 (relative to the waterline), both sides.
static func _band(k: PartKit, col: Color, y0: float, y1: float, finish := "paint") -> void:
	for side: float in [-1.0, 1.0]:
		var rows := []
		for z in _zs(36):
			var s0 := _s_at(z, y0) if y0 > -50.0 else 0.0
			var s1 := _s_at(z, y1) if y1 < 50.0 else 1.0
			var row := []
			for j in 6:
				row.append(_hp(z, lerpf(s0, s1, j / 5.0), side))
			rows.append(row)
		k.grid(finish, col, rows, false, false, func(p: Vector3) -> Vector3: return Vector3(side, -0.3, 0))


static func _hull(k: PartKit) -> void:
	_band(k, ANTIFOUL, -100.0, -0.02, "paint_matte")
	_band(k, BOOT, -0.02, 0.14)
	_band(k, TOPSIDE, 0.14, 0.95)
	_band(k, SHEER, 0.95, 1.12)
	# Above 1.12 (the bow's high sheer) the topside colour again, up to the gunwale.
	for side: float in [-1.0, 1.0]:
		var rows := []
		for z in _zs(36):
			var s0 := _s_at(z, 1.12)
			var row := []
			for j in 3:
				row.append(_hp(z, lerpf(minf(s0, 1.0), 1.0, j / 2.0), side))
			rows.append(row)
		k.grid("paint", TOPSIDE, rows, false, false, func(_p: Vector3) -> Vector3: return Vector3(side, 0, 0))
		# The bulwark's inside face and its cap rail along the sheer.
		var inner := []
		var cap := PackedVector3Array()
		for z in _zs(36):
			var top := _hp(z, 1.0, side)
			var deck_y := DECK + 0.02 * (z / LENGTH)
			inner.append([top - Vector3(side * 0.06, 0, 0), Vector3(top.x - side * 0.06, deck_y, z)])
			cap.append(top + Vector3(0, 0.03, 0))
		k.grid("paint_matte", INNER, inner, false, false, func(_p: Vector3) -> Vector3: return Vector3(-side, 0, 0))
		k.tube("wood", RUB, cap, 0.045, 6, true)
		var rub := PackedVector3Array()                           # rubbing strake below the sheer strake
		for z in _zs(18):
			rub.append(_hp(z, _s_at(z, 0.9), side) + Vector3(side * 0.03, 0, 0))
		k.tube("wood", RUB, rub, 0.035, 6, true)
	# Transom: a flat stern board between the two sides.
	var zt := -LENGTH * 0.5
	var outline := PackedVector3Array()
	for j in 9:
		outline.append(_hp(zt, j / 8.0, -1.0))
	for j in 9:
		outline.append(_hp(zt, 1.0 - j / 8.0, 1.0))
	k.fan("paint", TOPSIDE.darkened(0.2), outline, Vector3(0, 0.3, zt + 1.0))
	# Stem band up the bow.
	var stem := PackedVector3Array()
	for j in 9:
		stem.append(_hp(LENGTH * 0.499, j / 8.0, 0.0) + Vector3(0, 0, 0.02))
	k.tube("metal", Color(0.4, 0.4, 0.38), stem, 0.03, 6, true)


# ------------------------------------------------------------------------------------------------ deck

static func _deck(k: PartKit) -> void:
	var rows := []
	for z in _zs(24):
		var hw := absf(_hp(z, 1.0, 1.0).x) - 0.06
		rows.append([Vector3(-hw, DECK, z), Vector3(hw, DECK, z)])
	k.grid("wood", PLANK, rows, false, false, func(_p: Vector3) -> Vector3: return Vector3.UP)
	var x := -BEAM * 0.5 + 0.2
	while x < BEAM * 0.5 - 0.2:                                   # plank seams, each as long as the deck is wide there
		var z0 := -LENGTH * 0.5 + 0.05
		var z1 := z0
		for z in _zs(48):
			if absf(_hp(z, 1.0, 1.0).x) - 0.08 > absf(x):
				z1 = z
		k.box("paint_matte", Color(0.05, 0.03, 0.02), Vector3(x, DECK + 0.002, (z0 + z1) * 0.5), Vector3(0.012, 0.004, z1 - z0))
		x += 0.16
	# Fish hold hatch amidships: a raised coaming and a planked cover.
	var hc := Vector3(0, DECK, 0.9)
	k.box("wood", PLANK.darkened(0.2), hc + Vector3(0, 0.12, 0), Vector3(1.3, 0.24, 1.2))
	k.box("wood", PLANK.lightened(0.1), hc + Vector3(0, 0.25, 0), Vector3(1.2, 0.04, 1.1))
	for i in 5:
		k.box("paint_matte", Color(0.05, 0.03, 0.02), hc + Vector3(-0.48 + i * 0.24, 0.272, 0), Vector3(0.01, 0.004, 1.1))
	# Bollards (two posts a pair) aft and forward, cleats on the rail.
	for zb: float in [-3.9, 3.2]:
		for side: float in [-1.0, 1.0]:
			var p := Vector3(side * 0.7 * _hw(zb) / (BEAM * 0.5), DECK, zb)
			k.cyl("metal_dark", Color(0.1, 0.1, 0.1), p, p + Vector3(0, 0.3, 0), 0.06, -1.0, 10)
			k.cyl("metal_dark", Color(0.1, 0.1, 0.1), p + Vector3(0, 0.3, 0), p + Vector3(0, 0.33, 0), 0.08, -1.0, 10)
	# Anchor at the bow on its chain.
	var bow := Vector3(0, _sheer(3.8) - 0.1, 3.8)
	k.cyl("metal_dark", Color(0.12, 0.11, 0.1), bow + Vector3(0, 0.0, 0), bow + Vector3(0, 0.0, 0.5), 0.03, -1.0, 6)
	k.plate("metal_dark", Color(0.12, 0.11, 0.1), bow + Vector3(0.0, -0.05, 0.55), Vector3(1, 0, 0), Vector3(0, -1, 0.2).normalized(),
		PackedVector2Array([Vector2(-0.25, 0.0), Vector2(0.0, 0.3), Vector2(0.25, 0.0), Vector2(0.0, 0.08)]), 0.03)
	var chain := PackedVector3Array()
	for i in 12:
		chain.append(bow + Vector3(0.1 * sin(i * 0.9), DECK - bow.y + 0.04 + 0.01 * (i % 2), -0.3 - i * 0.12))
	k.tube("metal_dark", Color(0.08, 0.07, 0.06), chain, 0.018, 5, false)
	# Coils of rope.
	for c: Vector3 in [Vector3(-0.9, DECK, -3.6), Vector3(0.8, DECK, 2.7)]:
		for r in 4:
			k.torus("fabric", Color(0.32, 0.26, 0.14), c + Vector3(0, 0.025 + r * 0.035, 0), Vector3.UP, 0.22 - r * 0.02, 0.018, 18, 5)
	# Old tyres over the side as fenders (the pier side is −x).
	for zf: float in [-2.6, -0.6, 1.4]:
		var top := _hp(zf, 1.0, -1.0)
		var ty := Vector3(top.x - 0.12, 0.45, zf)
		k.torus("rubber", Color(0.04, 0.04, 0.04), ty, Vector3(1, 0, 0), 0.24, 0.08, 16, 8)
		k.tube("fabric", Color(0.32, 0.26, 0.14), PackedVector3Array([top + Vector3(0, 0.03, 0), ty + Vector3(0.02, 0.3, 0)]), 0.012, 5, false)


# ------------------------------------------------------------------------------------------------ wheelhouse

static func _wheelhouse(k: PartKit) -> void:
	var z0 := -3.1
	var z1 := -1.2
	var hw := 0.95
	var h := 1.85
	var y := DECK
	var zc := (z0 + z1) * 0.5
	# Walls as planks (horizontal boards with shadow lines), cut for windows and the door on the port side.
	for side: float in [-1.0, 1.0]:
		var x := side * hw
		k.box("wood", HOUSE, Vector3(x, y + 0.5, zc), Vector3(0.05, 1.0, z1 - z0))
		k.box("wood", HOUSE, Vector3(x, y + h - 0.18, zc), Vector3(0.05, 0.36, z1 - z0))
		for wz: float in [z0 + 0.45, z1 - 0.45]:
			k.box("wood", HOUSE, Vector3(x, y + 1.25, wz), Vector3(0.05, 0.5, 0.42 if wz < zc else 0.42))
		k.box("glass", Color(0.05, 0.07, 0.08, 0.7), Vector3(x, y + 1.25, zc), Vector3(0.02, 0.5, z1 - z0 - 0.86))
		k.box("paint", TRIM, Vector3(x + side * 0.03, y + 1.25, zc), Vector3(0.02, 0.56, z1 - z0 - 0.8))
		for i in 6:
			k.box("paint_matte", HOUSE.darkened(0.4), Vector3(x + side * 0.028, y + 0.08 + i * 0.16, zc), Vector3(0.004, 0.008, z1 - z0))
	# Front: three windows; back: a door.
	for zz: float in [z1, z0]:
		var front := zz == z1
		var s := 1.0 if front else -1.0
		k.box("wood", HOUSE, Vector3(0, y + 0.5, zz), Vector3(hw * 2.0 + 0.05, 1.0, 0.05))
		k.box("wood", HOUSE, Vector3(0, y + h - 0.18, zz), Vector3(hw * 2.0 + 0.05, 0.36, 0.05))
		if front:
			for i in 4:
				k.box("wood", HOUSE, Vector3(-hw + i * (hw * 2.0 / 3.0), y + 1.25, zz), Vector3(0.1, 0.5, 0.05))
			k.box("glass", Color(0.05, 0.07, 0.08, 0.7), Vector3(0, y + 1.25, zz), Vector3(hw * 2.0, 0.5, 0.02))
		else:
			k.box("wood", HOUSE, Vector3(-hw * 0.55, y + 1.25, zz), Vector3(hw * 0.9, 0.5, 0.05))
			k.box("wood", HOUSE, Vector3(hw * 0.75, y + 1.25, zz), Vector3(hw * 0.5, 0.5, 0.05))
			k.box("wood", TRIM, Vector3(hw * 0.18, y + 0.85, zz + s * 0.03), Vector3(0.62, 1.55, 0.04))             # door
			k.blob("metal", Color(0.6, 0.55, 0.3), Vector3(hw * 0.4, y + 0.95, zz + s * 0.06), Vector3(0.02, 0.02, 0.02), Basis.IDENTITY, 0.9, 6, 4)
			k.blob("bulb", Color.WHITE, Vector3(hw * 0.18, y + h - 0.05, zz + s * 0.15), Vector3(0.035, 0.045, 0.035), Basis.IDENTITY, 0.9, 8, 6)
		for i in 6:
			k.box("paint_matte", HOUSE.darkened(0.4), Vector3(0, y + 0.08 + i * 0.16, zz + s * 0.028), Vector3(hw * 2.0, 0.008, 0.004))
	# Roof with an overhang, a rail round it, a mast with a lamp, an aerial and a searchlight.
	var roof := Vector3(0, y + h, zc)
	k.box("wood", TRIM, roof + Vector3(0, 0.04, 0.1), Vector3(hw * 2.0 + 0.3, 0.08, z1 - z0 + 0.5))
	for side: float in [-1.0, 1.0]:
		k.cyl("metal", Color(0.6, 0.6, 0.58), roof + Vector3(side * (hw + 0.1), 0.3, z0 - zc - 0.1), roof + Vector3(side * (hw + 0.1), 0.3, z1 - zc + 0.3), 0.015, -1.0, 6)
		for zp: float in [z0 - zc - 0.1, 0.1, z1 - zc + 0.3]:
			k.cyl("metal", Color(0.6, 0.6, 0.58), roof + Vector3(side * (hw + 0.1), 0.08, zp), roof + Vector3(side * (hw + 0.1), 0.3, zp), 0.012, -1.0, 6)
	var mast := roof + Vector3(0.3, 0.08, -0.3)
	k.cyl("metal", Color(0.75, 0.75, 0.72), mast, mast + Vector3(0, 2.2, 0), 0.04, 0.025, 8)
	k.cyl("metal", Color(0.75, 0.75, 0.72), mast + Vector3(-0.4, 1.7, 0), mast + Vector3(0.4, 1.7, 0), 0.02, -1.0, 6)
	k.blob("bulb", Color.WHITE, mast + Vector3(0, 2.25, 0), Vector3(0.05, 0.06, 0.05), Basis.IDENTITY, 0.9, 8, 6)
	k.cyl("polymer", Color(0.85, 0.85, 0.82), roof + Vector3(-0.6, 0.08, -0.5), roof + Vector3(-0.62, 1.6, -0.5), 0.012, 0.006, 6)   # aerial
	var sl := roof + Vector3(-0.3, 0.08, 0.7)
	k.cyl("metal_dark", Color(0.1, 0.1, 0.1), sl, sl + Vector3(0, 0.2, 0), 0.03, -1.0, 6)
	k.lathe("metal", Color(0.55, 0.55, 0.52), sl + Vector3(0, 0.3, -0.12), Vector3(0, 0, 1), PackedVector2Array([
		Vector2(0.06, 0.0), Vector2(0.1, 0.12), Vector2(0.11, 0.22), Vector2(0.0, 0.22)]), 14)
	# A lifebuoy on the starboard wall, quartered red and white.
	var lb := Vector3(hw + 0.07, y + 0.6, zc + 0.3)
	for q in 4:
		var path := PackedVector3Array()
		for i in 7:
			var a := (q + i / 6.0) * PI * 0.5
			path.append(lb + Vector3(0, cos(a) * 0.2, sin(a) * 0.2))
		k.tube("plastic_gloss", Color(0.75, 0.05, 0.02) if q % 2 == 0 else Color(0.85, 0.85, 0.82), path, 0.05, 8, false)


# ------------------------------------------------------------------------------------------------ fishing gear

static func _gear(k: PartKit) -> void:
	# Foremast with a boom, stays to the bow and the sides, pennants on a line.
	var foot := Vector3(0, DECK, 2.1)
	var top := foot + Vector3(0, 4.2, 0)
	k.cyl("wood", Color(0.35, 0.24, 0.12), foot, top, 0.07, 0.045, 10)
	k.cyl("wood", Color(0.35, 0.24, 0.12), foot + Vector3(0, 1.0, 0), foot + Vector3(0, 2.2, -2.6), 0.04, 0.03, 8)   # boom
	var stay_ends := [_hp(4.4, 1.0, 0.0), _hp(1.8, 1.0, -1.0), _hp(1.8, 1.0, 1.0), _hp(-3.6, 1.0, -1.0), _hp(-3.6, 1.0, 1.0)]
	for e: Vector3 in stay_ends:
		k.cyl("fabric", Color(0.25, 0.22, 0.18), top - Vector3(0, 0.1, 0), e, 0.008, -1.0, 4, false)
	var line_a := top - Vector3(0, 0.15, 0)
	var line_b := Vector3(0, _sheer(-4.4) + 1.9, -3.0)
	var cols := [Color(0.8, 0.05, 0.03), Color(0.85, 0.6, 0.02), Color(0.02, 0.3, 0.1), Color(0.85, 0.85, 0.8), Color(0.03, 0.1, 0.5)]
	k.cyl("fabric", Color(0.25, 0.22, 0.18), line_a, line_b, 0.005, -1.0, 4, false)
	for i in 9:
		var t := (i + 0.5) / 9.0
		var p := line_a.lerp(line_b, t) - Vector3(0, 0.25 * sin(t * PI), 0)
		k.plate("fabric", cols[i % cols.size()], p, Vector3(0, 0, 1), Vector3(0, -1, 0), PackedVector2Array([
			Vector2(-0.09, 0.0), Vector2(0.09, 0.0), Vector2(0.0, 0.2)]), 0.003)
	# The net: a lumpy heap aft of the hatch, with a float line of orange floats round its edge.
	var nc := Vector3(-0.2, DECK, -0.35)
	for i in 6:
		var a := i * 1.1
		k.blob("fabric", Color(0.04, 0.16, 0.1).lightened(0.05 * (i % 3)), nc + Vector3(cos(a) * 0.35, 0.18, sin(a) * 0.25),
			Vector3(0.55, 0.22, 0.4), Basis(Vector3.UP, a), 0.7, 12, 6)
	for i in 16:
		var a := TAU * i / 16.0
		k.blob("plastic_gloss", Color(0.85, 0.3, 0.02), nc + Vector3(cos(a) * 0.85, 0.12 + 0.12 * sin(a * 3.0) ** 2, sin(a) * 0.6),
			Vector3(0.05, 0.035, 0.035), Basis(Vector3.UP, a), 0.9, 8, 5)
	# Blue fish crates stacked aft, beside the wheelhouse.
	for i in 3:
		var c := Vector3(0.75, DECK + 0.14 + 0.28 * (i % 2), -3.75 + 0.42 * float(i / 2))
		k.box("polymer", Color(0.02, 0.12, 0.42), c, Vector3(0.6, 0.27, 0.4))
		for j in 4:
			k.box("polymer", Color(0.01, 0.04, 0.14), c + Vector3(-0.21 + j * 0.14, 0.0, 0.201), Vector3(0.07, 0.12, 0.004))
