class_name TracksideParts
extends RefCounted
## What a train passes (D-1583): 40 m sections of night city, each one mesh with one material that moves as a whole.
## Both sides of the line: a boundary wall, trees, a row of low painted houses with tin roofs and blue tarps, street
## lamps and hoardings, and behind them blocks of flats with balconies, water tanks and lit rooms.
## Also the road bridge, the tunnel's lining and mouth, and the station platform.

const L := 40.0
const SHADER := preload("res://game/art/shaders/moving_city.gdshader")
const PAINTS := [Color(0.16, 0.2, 0.2), Color(0.3, 0.2, 0.12), Color(0.26, 0.24, 0.2), Color(0.12, 0.17, 0.24), Color(0.28, 0.16, 0.14), Color(0.2, 0.24, 0.16)]
const HOUSE := [Color(0.08, 0.3, 0.32), Color(0.42, 0.24, 0.08), Color(0.12, 0.2, 0.4), Color(0.4, 0.16, 0.22), Color(0.4, 0.36, 0.22), Color(0.16, 0.32, 0.16)]
static var _material: ShaderMaterial


static func material() -> ShaderMaterial:
	if _material == null:
		_material = ShaderMaterial.new()
		_material.shader = SHADER
	return _material


## Section `index`, centred on x = 0 (−20 … 20); the ground outside the embankment is y −2.
static func section(index: int, sides: Array = [-1.0, 1.0]) -> ArrayMesh:
	var m := _City.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 1185 + index * 31
	for side: float in sides:
		var near := 11.0 if side > 0.0 else 8.0        # the second track lies on the +z side
		m.box(Vector3(0, -2.05, side * 60.0), Vector3(L, 0.1, 104.0), Color(0.05, 0.05, 0.052))
		m.box(Vector3(0, -1.99, side * (near + 11.5)), Vector3(L, 0.04, 5.0), Color(0.075, 0.075, 0.08))      # the lane
		_wall(m, rng, side * near)
		for i in 3:
			_tree(m, rng, Vector3(-15.0 + i * 13.0 + rng.randf_range(-3, 3), -2.0, side * (near + 3.2)))
		_houses(m, rng, side, near + 5.2)
		for x: float in [-10.0, 10.0]:
			_street_lamp(m, Vector3(x, -2.0, side * (near + 9.6)), side)
		_flats(m, rng, side, near + 24.0)
		if (index + int(side > 0.0)) % 3 == 0:
			_hoarding(m, rng, Vector3(rng.randf_range(-8, 8), -2.0, side * (near + 15.5)), side)
	return m.commit()


static func _wall(m: _City, rng: RandomNumberGenerator, z: float) -> void:
	var x := -L * 0.5
	while x < L * 0.5 - 0.1:
		if rng.randf() > 0.08:                          # a gap people have made
			var c := Color(0.2, 0.19, 0.17).darkened(rng.randf_range(0.0, 0.3))
			m.box(Vector3(x + 1.25, -1.0, z), Vector3(2.44, 2.0, 0.14), c)
			if rng.randf() < 0.45:                      # painted-over notices
				m.box(Vector3(x + 1.25, -0.9, z - signf(z) * 0.08), Vector3(rng.randf_range(1.0, 2.0), 0.9, 0.01), HOUSE[rng.randi() % 6].lightened(0.1))
		m.box(Vector3(x, -0.9, z), Vector3(0.2, 2.2, 0.24), Color(0.17, 0.165, 0.15))
		x += 2.5


static func _tree(m: _City, rng: RandomNumberGenerator, at: Vector3) -> void:
	var h := rng.randf_range(3.6, 6.2)
	m.box(at + Vector3(0, h * 0.35, 0), Vector3(0.22, h * 0.7, 0.22), Color(0.07, 0.05, 0.035))
	for i in 3:
		var a := rng.randf() * TAU
		var tip := at + Vector3(cos(a) * 0.9, h * 0.85, sin(a) * 0.9)
		m.beam(at + Vector3(0, h * 0.5, 0), tip, 0.09, Color(0.07, 0.05, 0.035))
	for i in 80:                                        # leaves in clumps, small tilted cards
		var c := Vector3(rng.randfn(0, 1), rng.randfn(0, 0.7), rng.randfn(0, 1)).limit_length(1.9)
		m.leaf(at + Vector3(0, h, 0) + c * h * 0.24, rng, 0.3, Color(0.045, 0.1, 0.03).lerp(Color(0.12, 0.15, 0.04), rng.randf()))


static func _houses(m: _City, rng: RandomNumberGenerator, side: float, z: float) -> void:
	var x := -L * 0.5 + 0.3
	while x < L * 0.5 - 3.5:
		var w := minf(rng.randf_range(4.2, 7.0), L * 0.5 - x - 0.2)
		var floors := 1 if rng.randf() < 0.55 else 2
		var h := 2.7 * floors
		var d := 3.8
		var c := Vector3(x + w * 0.5, -2.0 + h * 0.5, side * (z + d * 0.5))
		var paint: Color = HOUSE[rng.randi() % 6]
		m.box(c, Vector3(w, h, d), paint, 0.0, 2.0, rng.randf() * 90.0)
		var face := side * (z - 0.02)
		m.box(Vector3(x + w * 0.5 + rng.randf_range(-0.8, 0.8), -1.0, face), Vector3(0.85, 2.0, 0.05), Color(0.08, 0.05, 0.03).lerp(paint, 0.3))   # the door
		# Tin roof: a sloping sheet with ribs, bricks holding it down; or a tarp.
		var tarp := rng.randf() < 0.35
		var roof := Color(0.03, 0.12, 0.35) if tarp else Color(0.2, 0.19, 0.18).lerp(Color(0.22, 0.1, 0.05), rng.randf() * 0.7)
		var tilt := Basis(Vector3.RIGHT, side * 0.13)
		m.box(Vector3(c.x, -1.93 + h + 0.24, c.z - side * 0.2), Vector3(w + 0.5, 0.05, d + 1.0), roof, 0.0, 0.0, 0.0, tilt)
		if not tarp:
			for i in int(w / 0.5):
				m.box(Vector3(x + 0.2 + i * 0.5, -1.9 + h + 0.27, c.z - side * 0.2), Vector3(0.06, 0.04, d + 1.0), roof.darkened(0.3), 0.0, 0.0, 0.0, tilt)
		for i in 3:
			m.box(Vector3(x + rng.randf() * w, -1.75 + h + 0.2, c.z + rng.randf_range(-1.2, 1.2)), Vector3(0.24, 0.12, 0.14), Color(0.25, 0.1, 0.06))
		if rng.randf() < 0.4:                           # a water tank
			m.drum(Vector3(x + w * 0.7, -1.7 + h + 0.2, c.z + side * 0.7), 0.42, 0.95, Color(0.02, 0.02, 0.022))
		if rng.randf() < 0.5:                           # a bulb over the door
			m.box(Vector3(x + w * 0.5, 0.35, face - side * 0.12), Vector3(0.09, 0.09, 0.09), Color(1.0, 0.75, 0.4), 1.0)
		if rng.randf() < 0.5:                           # washing on a line
			for i in 4:
				m.box(Vector3(x + 0.7 + i * 0.55, -0.35 - 0.08 * (i % 2), face - side * 0.7), Vector3(0.4, 0.6 + 0.16 * (i % 2), 0.015), HOUSE[(i * 5 + int(x) + 90) % 6].lightened(0.3))
			m.beam(Vector3(x + 0.3, 0.0, face - side * 0.7), Vector3(x + 2.9, 0.0, face - side * 0.7), 0.012, Color(0.3, 0.3, 0.3))
		x += w + (rng.randf_range(0.8, 1.8) if rng.randf() < 0.3 else 0.08)


static func _street_lamp(m: _City, at: Vector3, side: float) -> void:
	m.box(at + Vector3(0, 3.4, 0), Vector3(0.11, 6.8, 0.11), Color(0.12, 0.125, 0.13))
	m.beam(at + Vector3(0, 6.7, 0), at + Vector3(0, 7.0, side * 1.4), 0.07, Color(0.12, 0.125, 0.13))
	m.box(at + Vector3(0, 6.95, side * 1.6), Vector3(0.24, 0.1, 0.55), Color(1.0, 0.62, 0.25), 1.6)
	for i in 3:                                         # its pool on the lane, fading out
		m.disc(at + Vector3(0, 0.07 + i * 0.006, side * 1.6), 4.6 - i * 1.4, Color(0.2, 0.11, 0.045) * (0.5 + i * 0.5), 0.12)


static func _flats(m: _City, rng: RandomNumberGenerator, side: float, z: float) -> void:
	var x := -L * 0.5 + 0.5
	while x < L * 0.5 - 9.0:
		var w := snappedf(minf(rng.randf_range(11.0, 19.0), L * 0.5 - x - 0.5), 2.6)
		var floors := rng.randi_range(4, 11)
		var h := floors * 3.1 + 0.8
		var back := rng.randf_range(0.0, 8.0)
		var d := 12.0
		var c := Vector3(x + w * 0.5, -2.0 + h * 0.5, side * (z + back + d * 0.5))
		var paint: Color = PAINTS[rng.randi() % 6]
		m.box(c, Vector3(w, h, d), paint, 0.0, 1.0, rng.randf() * 90.0)
		var face := side * (z + back)
		var top := -2.0 + h
		m.box(Vector3(c.x, top + 0.4, face + side * 0.1), Vector3(w + 0.2, 0.8, 0.2), paint.lightened(0.08))        # parapet
		m.box(Vector3(c.x + w * 0.2, top + 1.3, c.z), Vector3(3.2, 2.6, 3.6), paint.darkened(0.1))                 # stair head
		for i in 2:
			m.drum(Vector3(c.x - w * 0.3 + i * 1.7, top, face + side * 2.2), 0.75, 1.7, Color(0.025, 0.025, 0.028))
		m.beam(Vector3(c.x + w * 0.2, top + 2.6, c.z), Vector3(c.x + w * 0.2, top + 5.6, c.z), 0.05, Color(0.2, 0.2, 0.2))
		# A stack of balconies on some columns of windows, AC boxes and drain pipes on others.
		for col in int(w / 2.6):
			var cx := x + (col + 0.5) * 2.6
			var pick := rng.randf()
			if pick < 0.38:
				for f in range(1, floors):
					var y := -2.0 + f * 3.1
					m.box(Vector3(cx, y + 0.02, face - side * 0.5), Vector3(2.3, 0.14, 1.0), paint.lightened(0.1))
					m.box(Vector3(cx, y + 0.95, face - side * 0.98), Vector3(2.3, 0.05, 0.05), Color(0.1, 0.1, 0.11))
					for b in 4:
						m.box(Vector3(cx - 0.9 + b * 0.6, y + 0.5, face - side * 0.98), Vector3(0.025, 0.9, 0.025), Color(0.1, 0.1, 0.11))
					if rng.randf() < 0.3:
						m.box(Vector3(cx + rng.randf_range(-0.6, 0.6), y + 0.55, face - side * 1.03), Vector3(0.7, 0.85, 0.02), HOUSE[rng.randi() % 6].lightened(0.25))
			elif pick < 0.7:
				for f in floors:
					if rng.randf() < 0.4:
						m.box(Vector3(cx + 0.95, -2.0 + f * 3.1 + 0.55, face - side * 0.2), Vector3(0.75, 0.52, 0.34), Color(0.36, 0.36, 0.34))
			else:
				m.box(Vector3(cx + 1.25, -2.0 + h * 0.5, face - side * 0.07), Vector3(0.1, h, 0.1), Color(0.09, 0.08, 0.075))
		if rng.randf() < 0.4:                           # a tall lit sign down the corner
			var hue: Color = [Color(1.0, 0.3, 0.55), Color(0.3, 0.85, 1.0), Color(1.0, 0.6, 0.15)][rng.randi() % 3]
			m.box(Vector3(x + w - 0.5, 4.5, face - side * 0.55), Vector3(0.14, 6.0, 0.9), Color(0.05, 0.05, 0.06))
			for i in 5:
				m.box(Vector3(x + w - 0.5, 2.3 + i * 1.1, face - side * 0.55), Vector3(0.17, 0.7, 0.5), hue, 0.8)
		x += w + rng.randf_range(1.5, 5.0)


## A roadside hoarding: a lattice frame, a lit panel of plain colour blocks (nobody's advertisement), lamps on arms.
static func _hoarding(m: _City, rng: RandomNumberGenerator, at: Vector3, side: float) -> void:
	for x: float in [-3.6, 0.0, 3.6]:
		m.beam(at + Vector3(x, 0, 0), at + Vector3(x, 12.4, 0), 0.14, Color(0.14, 0.14, 0.15))
		m.beam(at + Vector3(x, 0, side * 2.0), at + Vector3(x, 9.0, 0), 0.1, Color(0.14, 0.14, 0.15))
	var c := at + Vector3(0, 10.2, -side * 0.12)
	var hue := Color.from_hsv(rng.randf(), 0.65, 0.5)
	m.box(c, Vector3(9.0, 4.4, 0.1), hue, 0.22)
	m.box(c + Vector3(-1.9, 0.0, -side * 0.06), Vector3(3.6, 3.4, 0.02), hue.lightened(0.45), 0.25)
	m.disc_wall(c + Vector3(-1.9, 0.1, -side * 0.08), 1.15, Color.from_hsv(fposmod(hue.h + 0.45, 1.0), 0.7, 0.7), 0.3)
	for i in 3:
		m.box(c + Vector3(2.0, 1.1 - i * 0.85, -side * 0.06), Vector3(3.4 - i * 0.8, 0.4, 0.02), Color(0.85, 0.83, 0.76), 0.25)
	for x: float in [-3.0, 0.0, 3.0]:
		m.beam(c + Vector3(x, -2.3, 0), c + Vector3(x, -2.6, -side * 1.3), 0.05, Color(0.14, 0.14, 0.15))
		m.box(c + Vector3(x, -2.55, -side * 1.35), Vector3(0.4, 0.12, 0.2), Color(1.0, 0.95, 0.85), 1.2)


# ---------------------------------------------------------------- bridge, tunnel, station (PartKit)

## A road bridge over the line (`under` = the height of its soffit), 70 m on z: two plate girders with stiffeners
## and rivets, a deck, brick piers with stone caps, a mesh parapet, hazard boards, two lamps.
static func bridge(k: PartKit, under: float) -> void:
	var st := Color(0.16, 0.2, 0.19)
	for s: float in [-1.0, 1.0]:
		k.box("paint", st, Vector3(s * 4.3, under + 0.62, 0), Vector3(0.06, 1.24, 70.0))
		for y: float in [0.03, 1.22]:
			k.box("paint", st.lightened(0.06), Vector3(s * 4.3, under + y, 0), Vector3(0.46, 0.05, 70.0))
		for i in 35:
			k.box("paint", st, Vector3(s * 4.42, under + 0.62, -34.0 + i * 2.0), Vector3(0.18, 1.15, 0.04))
			if absf(-34.0 + i * 2.0) < 14.0:
				for j in 5:
					k.cyl("paint", st.lightened(0.1), Vector3(s * 4.33, under + 0.2 + j * 0.21, -33.9 + i * 2.0), Vector3(s * 4.355, under + 0.2 + j * 0.21, -33.9 + i * 2.0), 0.022, -1.0, 6)
		k.box("concrete", Color(0.3, 0.3, 0.29), Vector3(s * 4.4, under + 1.72, 0), Vector3(0.24, 0.5, 70.0))
		for y: float in [2.05, 2.75]:
			k.cyl("metal", Color(0.35, 0.36, 0.36), Vector3(s * 4.4, under + y, -35), Vector3(s * 4.4, under + y, 35), 0.03, -1.0, 6)
		for i in 36:
			k.cyl("metal", Color(0.35, 0.36, 0.36), Vector3(s * 4.4, under + 1.9, -35.0 + i * 2.0), Vector3(s * 4.4, under + 2.8, -35.0 + i * 2.0), 0.025, -1.0, 6)
		for i in 8:                                     # hazard board over the line
			k.box("paint", Color(0.75, 0.55, 0.02) if i % 2 == 0 else Color(0.02, 0.02, 0.02), Vector3(s * 4.53, under + 0.2, -2.6 + i * 0.75), Vector3(0.012, 0.34, 0.74))
	k.box("concrete", Color(0.24, 0.24, 0.23), Vector3(0, under + 1.4, 0), Vector3(9.4, 0.3, 70.0))
	for i in 24:                                        # cross girders under the deck
		k.box("paint", st.darkened(0.2), Vector3(0, under + 0.95, -34.5 + i * 3.0), Vector3(8.5, 0.5, 0.12))
	for pz: float in [-5.2, 11.0, -20.0, 24.0]:
		k.box("concrete", Color(0.27, 0.2, 0.16), Vector3(0, under * 0.5 - 1.2, pz), Vector3(8.2, under + 1.8, 1.7))
		for y in 7:
			k.box("concrete", Color(0.17, 0.125, 0.1), Vector3(0, -1.6 + y * 0.9, pz), Vector3(8.23, 0.05, 1.73))
		k.box("concrete", Color(0.36, 0.35, 0.33), Vector3(0, under - 0.18, pz), Vector3(8.8, 0.34, 2.1))


## The tunnel's lining, 1 m on x (the map stretches it): only shapes that may stretch — the arch, a walkway, cables.
static func tunnel_lining(k: PartKit, clear: float) -> void:
	var pts := [Vector2(-3.7, -0.4), Vector2(-3.7, clear - 1.5)]
	for i in 9:
		var a := PI - (i + 0.5) * PI / 9.0
		pts.append(Vector2(cos(a) * 3.7, clear - 1.3 + sin(a) * 1.45))
	pts.append_array([Vector2(3.7, clear - 1.5), Vector2(3.7, -0.4)])
	for i in pts.size() - 1:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		var mid := (a + b) * 0.5
		var dir := (b - a).normalized()
		var out := Vector2(-dir.y, dir.x)
		k.box("concrete", Color(0.13, 0.12, 0.115).lightened(0.03 * (i % 2)), Vector3(0, mid.y + out.y * 0.2, mid.x + out.x * 0.2), Vector3(1.0, a.distance_to(b) + 0.06, 0.4),
			Basis(Vector3.RIGHT, atan2(dir.x, dir.y)))
	for s: float in [-1.0, 1.0]:
		k.box("concrete", Color(0.17, 0.165, 0.155), Vector3(0, 0.15, s * 3.25), Vector3(1.0, 1.1, 0.8))
		for i in 4:
			k.box("rubber", Color(0.03, 0.03, 0.03), Vector3(0, 1.7 + i * 0.12, s * 3.64), Vector3(1.0, 0.05, 0.06))


## The tunnel's mouth, facing +x: dressed stone round the arch, a parapet, wing walls, the bank above.
static func tunnel_mouth(k: PartKit, clear: float) -> void:
	var stone := Color(0.24, 0.22, 0.195)
	for s: float in [-1.0, 1.0]:
		k.box("concrete", stone, Vector3(0, clear * 0.5 - 0.9, s * 6.5), Vector3(0.9, clear + 2.4, 5.4))
		for y in 8:
			for i in 5:
				k.box("concrete", stone.lightened(0.05 * ((y * 3 + i) % 4) - 0.05), Vector3(0.46, -1.6 + y * 0.72, s * (4.3 + i * 1.08) + (0.3 if y % 2 else 0.0)), Vector3(0.05, 0.66, 1.0))
		k.box("concrete", stone.darkened(0.1), Vector3(1.6, clear * 0.5 - 1.6, s * 9.4), Vector3(3.6, clear + 1.0, 0.5), Basis(Vector3.UP, s * 0.35))
	k.box("concrete", stone, Vector3(0, clear + 1.3, 0), Vector3(0.9, 2.2, 7.7))
	for i in 11:                                        # the arch ring
		var a := (i + 0.5) * PI / 11.0
		k.box("concrete", stone.lightened(0.12 if i == 5 else 0.05 * (i % 2)), Vector3(0.5, clear - 1.3 + sin(a) * 1.75, cos(a) * 3.95), Vector3(0.12, 0.62, 1.16 if i in [0, 10] else 0.98),
			Basis(Vector3.RIGHT, PI * 0.5 - a))
	k.box("concrete", stone.lightened(0.08), Vector3(0.05, clear + 2.55, 0), Vector3(1.3, 0.34, 18.6))
	k.box("concrete", Color(0.05, 0.065, 0.035), Vector3(-2.5, clear + 1.4, 0), Vector3(5.0, 2.6, 18.4))


## The station platform (track edge on z = `z0`, `l` long, `d` deep, deck at y `f`): paved deck with a coping and a studded
## yellow strip, painted columns with curved brackets, a corrugated canopy with a scalloped edge, tubes, benches, a tea
## stall, drinking taps, bins, posters on the back wall and yellow name boards at each end.
static func station(k: PartKit, l: float, z0: float, d: float, f: float) -> void:
	var tube := StandardMaterial3D.new()
	tube.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tube.albedo_color = Color(1.5, 1.6, 1.65)
	k.custom_mats["tube"] = tube
	var conc := Color(0.3, 0.29, 0.27)
	k.box("concrete", conc.darkened(0.3), Vector3(0, f * 0.5 - 0.7, z0 + d * 0.5), Vector3(l, f + 1.2, d))
	k.box("concrete", conc, Vector3(0, f - 0.05, z0 + d * 0.5), Vector3(l, 0.1, d))
	for i in int(l / 1.2):                              # paving joints
		k.box("concrete", conc.darkened(0.4), Vector3(-l * 0.5 + i * 1.2, f + 0.001, z0 + d * 0.5 + 0.4), Vector3(0.018, 0.004, d - 0.9))
	for i in 4:
		k.box("concrete", conc.darkened(0.4), Vector3(0, f + 0.001, z0 + 1.5 + i * 1.2), Vector3(l, 0.004, 0.018))
	k.box("concrete", Color(0.5, 0.49, 0.46), Vector3(0, f - 0.04, z0 + 0.16), Vector3(l, 0.12, 0.32))
	k.box("paint_matte", Color(0.62, 0.44, 0.02), Vector3(0, f + 0.004, z0 + 0.62), Vector3(l, 0.01, 0.4))
	for i in int(l / 0.4):
		k.box("paint_matte", Color(0.7, 0.52, 0.05), Vector3(-l * 0.5 + 0.2 + i * 0.4, f + 0.011, z0 + 0.62), Vector3(0.28, 0.008, 0.3))
	var green := Color(0.05, 0.2, 0.17)
	var back := z0 + d - 0.35
	var n := int(l / 9.0)
	for i in n:
		var x := -(n - 1) * 4.5 + i * 9.0
		var foot := Vector3(x, f, z0 + d * 0.6)
		k.box("concrete", conc.lightened(0.1), foot + Vector3(0, 0.2, 0), Vector3(0.5, 0.4, 0.5))
		k.cyl("paint", green, foot + Vector3(0, 0.4, 0), foot + Vector3(0, 4.0, 0), 0.1, 0.085, 14)
		k.cyl("paint", Color(0.65, 0.6, 0.45), foot + Vector3(0, 1.4, 0), foot + Vector3(0, 1.75, 0), 0.107, -1.0, 14)
		for s: float in [-1.0, 1.0]:                    # curved brackets
			var arc := PackedVector3Array()
			for j in 9:
				var a := j / 8.0 * PI * 0.5
				arc.append(foot + Vector3(0, 2.9 + sin(a) * 1.15, s * (1.0 - cos(a)) * 1.7))
			k.tube("paint", green, arc, 0.035, 8)
		k.box("paint", green, Vector3(x, f + 4.12, z0 + d * 0.5), Vector3(0.12, 0.2, d + 0.5))
		k.box("tube", Color.WHITE, Vector3(x + 4.5, f + 3.86, z0 + 1.9), Vector3(1.3, 0.04, 0.05))
		k.box("paint", Color(0.6, 0.6, 0.58), Vector3(x + 4.5, f + 3.92, z0 + 1.9), Vector3(1.4, 0.06, 0.13))
		if i % 2 == 0:                                  # a bench, slats on cast ends
			for e: float in [-0.95, 0.95]:
				k.box("paint", green.darkened(0.3), Vector3(x + 3.0 + e, f + 0.22, back - 0.5), Vector3(0.06, 0.44, 0.46))
			for j in 5:
				k.box("wood", Color(0.3, 0.17, 0.08), Vector3(x + 3.0, f + 0.46, back - 0.7 + j * 0.1), Vector3(2.1, 0.03, 0.08))
			for j in 3:
				k.box("wood", Color(0.3, 0.17, 0.08), Vector3(x + 3.0, f + 0.64 + j * 0.13, back - 0.24), Vector3(2.1, 0.1, 0.03))
		else:                                           # bin and drinking taps
			k.cyl("paint", Color(0.05, 0.16, 0.32), Vector3(x + 1.6, f, back - 0.3), Vector3(x + 1.6, f + 0.85, back - 0.3), 0.24, 0.27, 16)
			k.box("concrete", Color(0.45, 0.45, 0.43), Vector3(x - 1.6, f + 0.45, back - 0.25), Vector3(1.7, 0.9, 0.5))
			for t in 3:
				k.cyl("metal_bright", Color(0.6, 0.6, 0.6), Vector3(x - 2.1 + t * 0.5, f + 1.08, back - 0.02), Vector3(x - 2.1 + t * 0.5, f + 1.05, back - 0.3), 0.014, -1.0, 8)
	for i in int(l / 0.5):                              # corrugated canopy
		k.box("paint_matte", Color(0.4, 0.43, 0.4) if i % 2 else Color(0.31, 0.34, 0.32), Vector3(-l * 0.5 + 0.25 + i * 0.5, f + 4.27 + 0.02 * (i % 2), z0 + d * 0.5), Vector3(0.5, 0.03, d + 0.9), Basis(Vector3.RIGHT, -0.03))
		var drop := 0.34 if i % 2 else 0.24            # scalloped fascia boards
		k.box("paint", Color(0.6, 0.55, 0.4), Vector3(-l * 0.5 + 0.25 + i * 0.5, f + 4.24 - drop * 0.5, z0 - 0.43), Vector3(0.46, drop, 0.03))
	# The back wall: tiles to shoulder height, a painted band, poster frames.
	k.box("concrete", Color(0.42, 0.39, 0.32), Vector3(0, f + 1.5, back + 0.3), Vector3(l, 3.0, 0.16))
	k.box("plastic_gloss", Color(0.08, 0.2, 0.18), Vector3(0, f + 0.6, back + 0.215), Vector3(l, 1.2, 0.02))
	k.box("paint", Color(0.55, 0.38, 0.05), Vector3(0, f + 1.24, back + 0.212), Vector3(l, 0.08, 0.02))
	for i in int(l / 6.0):
		var x := -l * 0.5 + 3.0 + i * 6.0
		var hue := Color.from_hsv(fposmod(i * 0.37, 1.0), 0.6, 0.42)
		k.box("paint", Color(0.1, 0.1, 0.1), Vector3(x, f + 2.05, back + 0.21), Vector3(1.0, 1.4, 0.03))
		k.box("paint_matte", hue, Vector3(x, f + 2.05, back + 0.19), Vector3(0.9, 1.3, 0.01))
		k.box("paint_matte", hue.lightened(0.5), Vector3(x, f + 2.3 - 0.3 * (i % 2), back + 0.183), Vector3(0.6, 0.45, 0.005), Basis(Vector3.BACK, 0.2 * (i % 3 - 1)))
		for j in 2:
			k.box("paint_matte", Color(0.75, 0.73, 0.66), Vector3(x, f + 1.62 - j * 0.1, back + 0.183), Vector3(0.7 - j * 0.2, 0.05, 0.005))
	for s: float in [-1.0, 1.0]:                        # the name boards' yellow panels on two posts (the name is a label)
		for e: float in [-1.5, 1.5]:
			k.cyl("paint", Color(0.1, 0.1, 0.1), Vector3(s * l * 0.3 + e, f, back - 0.9), Vector3(s * l * 0.3 + e, f + 2.75, back - 0.9), 0.045, -1.0, 10)
		k.box("paint", Color(0.72, 0.52, 0.03), Vector3(s * l * 0.3, f + 2.25, back - 0.96), Vector3(3.4, 0.95, 0.05))
		k.box("paint", Color(0.02, 0.02, 0.02), Vector3(s * l * 0.3, f + 2.25, back - 0.94), Vector3(3.5, 1.05, 0.04))


## Triangles for the city shader: UV in metres, UV2 = (kind, seed), COLOR = paint + glow.
class _City:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()

	func quad(a: Vector3, b: Vector3, cc: Vector3, d: Vector3, nn: Vector3, col: Color, glow := 0.0, w := 1.0, h := 1.0, kind := 0.0, seed_v := 0.0) -> void:
		var pc := Color(col.r, col.g, col.b, glow)
		var t := [Vector2(0, 0), Vector2(w, 0), Vector2(w, h), Vector2(0, h)]
		var p := [a, b, cc, d]
		for i: int in [0, 2, 1, 0, 3, 2]:
			v.append(p[i])
			n.append(nn)
			c.append(pc)
			uv.append(t[i])
			uv2.append(Vector2(kind, seed_v))

	## A box; walls take `kind`, top and bottom stay plain. The bottom is never seen, so it isn't drawn.
	func box(at: Vector3, size: Vector3, col: Color, glow := 0.0, kind := 0.0, seed_v := 0.0, basis := Basis.IDENTITY) -> void:
		var h := size * 0.5
		for side: float in [-1.0, 1.0]:
			var nn := basis * Vector3(0, 0, side)
			var r := basis * Vector3(side * h.x, 0, 0)
			var u := basis * Vector3(0, h.y, 0)
			var f := at + basis * Vector3(0, 0, side * h.z)
			quad(f - r - u, f + r - u, f + r + u, f - r + u, nn, col, glow, size.x, size.y, kind, seed_v)
			nn = basis * Vector3(side, 0, 0)
			r = basis * Vector3(0, 0, -side * h.z)
			f = at + basis * Vector3(side * h.x, 0, 0)
			quad(f - r - u, f + r - u, f + r + u, f - r + u, nn, col, glow, size.z, size.y, kind, seed_v + 17.0)
		var tx := basis * Vector3(h.x, 0, 0)
		var tz := basis * Vector3(0, 0, h.z)
		var top := at + basis * Vector3(0, h.y, 0)
		quad(top - tx + tz, top + tx + tz, top + tx - tz, top - tx - tz, basis * Vector3.UP, col, glow)

	func beam(a: Vector3, b: Vector3, w: float, col: Color) -> void:
		var y := (b - a).normalized()
		var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
		box((a + b) * 0.5, Vector3(w, a.distance_to(b), w), col, 0.0, 0.0, 0.0, Basis(x, y, x.cross(y)))

	func drum(at: Vector3, r: float, h: float, col: Color) -> void:
		for i in 10:
			var a := i * TAU / 10.0
			var b := (i + 1) * TAU / 10.0
			var p := at + Vector3(sin(a) * r, 0, cos(a) * r)
			var q := at + Vector3(sin(b) * r, 0, cos(b) * r)
			var up := Vector3(0, h, 0)
			quad(p, q, q + up, p + up, Vector3(sin((a + b) * 0.5), 0, cos((a + b) * 0.5)), col)
			var top := at + Vector3(0, h * 1.12, 0)
			quad(p + up, q + up, top, top, Vector3.UP, col)

	func disc(at: Vector3, r: float, col: Color, glow: float) -> void:
		for i in 14:
			var a := i * TAU / 14.0
			var b := (i + 1) * TAU / 14.0
			quad(at, at + Vector3(sin(a) * r, 0, cos(a) * r), at + Vector3(sin(b) * r, 0, cos(b) * r), at, Vector3.UP, col, glow)

	func disc_wall(at: Vector3, r: float, col: Color, glow: float) -> void:
		for i in 20:
			var a := i * TAU / 20.0
			var b := (i + 1) * TAU / 20.0
			for s: float in [-1.0, 1.0]:                # drawn from both sides
				quad(at, at + Vector3(sin(a) * r * s, cos(a) * r, 0), at + Vector3(sin(b) * r * s, cos(b) * r, 0), at, Vector3(0, 0, -s), col, glow)

	func leaf(at: Vector3, rng: RandomNumberGenerator, s: float, col: Color) -> void:
		var nn := Vector3(rng.randfn(), rng.randfn() + 0.8, rng.randfn()).normalized()
		var x := nn.cross(Vector3(rng.randfn(), rng.randfn(), rng.randfn())).normalized() * s
		var y := nn.cross(x)
		quad(at - x - y * 0.6, at + x - y * 0.6, at + x * 0.4 + y, at - x * 0.4 + y, nn, col)
		quad(at + x - y * 0.6, at - x - y * 0.6, at - x * 0.4 + y, at + x * 0.4 + y, -nn, col.darkened(0.3))

	func commit() -> ArrayMesh:
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_NORMAL] = n
		arr[Mesh.ARRAY_COLOR] = c
		arr[Mesh.ARRAY_TEX_UV] = uv
		arr[Mesh.ARRAY_TEX_UV2] = uv2
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		mesh.surface_set_material(0, TracksideParts.material())
		return mesh
