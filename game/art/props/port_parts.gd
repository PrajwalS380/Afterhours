class_name PortParts
extends RefCounted
## What works in an Indian port at night (L-518), built part by part: a painted goods lorry with a timber body, a
## container truck, a forklift and a floodlight mast. They stand over plain collision boxes in the Docks, Containers
## and Warehouses yards (HarbourMap._port). Front = −z, origin on the ground in the middle.
## Fictional: no maker's badge, no real carrier's name or livery.

const IDS := ["lorry_a", "lorry_b", "box_truck", "forklift", "flood_mast"]
## Collision boxes per id: [centre, size] in the prop's own frame. Same on the server and every phone.
const BODIES := {
	"lorry_a": [[Vector3(0, 1.45, -3.0), Vector3(2.4, 2.9, 1.9)], [Vector3(0, 1.65, 1.1), Vector3(2.45, 2.3, 5.9)], [Vector3(0, 0.5, 1.4), Vector3(2.2, 0.6, 5.0)]],
	"lorry_b": [[Vector3(0, 1.45, -3.0), Vector3(2.4, 2.9, 1.9)], [Vector3(0, 1.65, 1.1), Vector3(2.45, 2.3, 5.9)], [Vector3(0, 0.5, 1.4), Vector3(2.2, 0.6, 5.0)]],
	"box_truck": [[Vector3(0, 1.5, -4.4), Vector3(2.4, 3.0, 1.9)], [Vector3(0, 2.6, 1.6), Vector3(2.45, 2.7, 6.2)], [Vector3(0, 0.7, 0.8), Vector3(2.2, 1.1, 7.8)]],
	"forklift": [[Vector3(0, 1.05, 0.3), Vector3(1.2, 2.1, 2.2)], [Vector3(0, 1.2, -0.95), Vector3(1.0, 2.4, 0.3)]],
	"flood_mast": [[Vector3(0, 0.45, 0), Vector3(1.1, 0.9, 1.1)], [Vector3(0, 9.0, 0), Vector3(0.4, 18.0, 0.4)]],
}
const RUBBER := Color(0.025, 0.025, 0.027)
const STEEL := Color(0.24, 0.25, 0.26)
const DARK := Color(0.05, 0.05, 0.055)
const MAST_H := 18.0


static func build(k: PartKit, id: String) -> void:
	match id:
		"lorry_a":
			_lorry(k, Color(0.62, 0.23, 0.05), Color(0.08, 0.28, 0.42), Color(0.85, 0.62, 0.12))
		"lorry_b":
			_lorry(k, Color(0.07, 0.26, 0.36), Color(0.66, 0.4, 0.06), Color(0.8, 0.78, 0.7))
		"box_truck":
			_box_truck(k)
		"forklift":
			_forklift(k)
		"flood_mast":
			_flood_mast(k)


## A wheel (or a pair side by side) at `at`, its outer face toward `side`.
static func _wheel(k: PartKit, at: Vector3, side: float, r := 0.5, w := 0.27, dual := false) -> void:
	var out := Vector3(side, 0, 0)
	for i in (2 if dual else 1):
		var c := at - out * (i * (w + 0.04))
		k.lathe("rubber", RUBBER, c - out * w * 0.5, out, PackedVector2Array([Vector2(r * 0.6, 0.0), Vector2(r * 0.9, 0.0),
			Vector2(r, w * 0.18), Vector2(r, w * 0.82), Vector2(r * 0.9, w), Vector2(r * 0.6, w)]), 20)
	var face := at + out * w * 0.5
	k.lathe("metal", Color(0.42, 0.4, 0.36), face - out * 0.13, out, PackedVector2Array([Vector2(r * 0.62, 0.13), Vector2(r * 0.55, 0.11),
		Vector2(r * 0.5, 0.02), Vector2(r * 0.3, 0.0), Vector2(r * 0.26, 0.1), Vector2(r * 0.18, 0.15), Vector2(0.0, 0.16)]), 16)
	for i in 8:
		var a := i * TAU / 8.0
		k.cyl("metal", Color(0.3, 0.29, 0.27), face + Vector3(0, cos(a), sin(a)) * r * 0.4 - out * 0.13, face + Vector3(0, cos(a), sin(a)) * r * 0.4 - out * 0.08, 0.022, -1.0, 5)


## The flat-nosed cab both trucks share. `z` = its middle; about 2.4 wide, 1.9 long, floor at 0.75.
static func _cab(k: PartKit, z: float, paint: Color, trim: Color, gold: Color) -> void:
	var f := z - 0.95                                                     # the nose
	k.chamfer = 0.06
	k.box("paint", paint, Vector3(0, 1.2, z), Vector3(2.36, 1.0, 1.9))                  # lower body
	k.box("paint", paint, Vector3(0, 2.72, z + 0.02), Vector3(2.32, 0.34, 1.86))        # roof
	k.chamfer = 0.0
	for s: float in [-1.0, 1.0]:
		k.box("paint", paint, Vector3(s * 1.1, 2.12, f + 0.1), Vector3(0.12, 0.9, 0.12))    # windscreen pillars
		k.box("paint", paint, Vector3(s * 1.12, 2.12, z + 0.78), Vector3(0.1, 0.9, 0.34))   # back quarters
		k.box("glass", Color(0.1, 0.13, 0.15, 0.6), Vector3(s * 1.13, 2.12, z - 0.12), Vector3(0.02, 0.86, 1.46))
		k.box("paint", trim, Vector3(s * 1.19, 1.42, z - 0.1), Vector3(0.02, 0.34, 1.3))    # painted door panel
		k.box("paint", gold, Vector3(s * 1.2, 1.62, z - 0.1), Vector3(0.012, 0.03, 1.3))
		k.box("paint", gold, Vector3(s * 1.2, 1.22, z - 0.1), Vector3(0.012, 0.03, 1.3))
		for i in 5:                                                      # a row of painted lotus buds
			k.lathe("paint", gold, Vector3(s * 1.2, 1.42, z - 0.6 + i * 0.25), Vector3(s, 0, 0), PackedVector2Array([Vector2(0.07, 0.0), Vector2(0.05, 0.012), Vector2(0.0, 0.016)]), 6)
		k.box("metal", STEEL, Vector3(s * 1.21, 1.78, z + 0.42), Vector3(0.03, 0.03, 0.16))  # handle
		k.box("metal_dark", DARK, Vector3(s * 1.12, 0.62, z + 0.35), Vector3(0.2, 0.05, 0.5))   # step
		k.tube("metal", STEEL, PackedVector3Array([Vector3(s * 1.15, 2.5, f + 0.08), Vector3(s * 1.45, 2.45, f - 0.05), Vector3(s * 1.45, 1.8, f - 0.05)]), 0.014, 5)
		k.box("plastic_gloss", DARK, Vector3(s * 1.46, 2.12, f - 0.04), Vector3(0.2, 0.42, 0.06))   # mirror
		k.lathe("chrome", Color(0.7, 0.7, 0.7), Vector3(s * 0.82, 1.02, f + 0.01), Vector3.FORWARD, PackedVector2Array([Vector2(0.15, 0.0), Vector2(0.15, 0.04), Vector2(0.12, 0.05)]), 14)
		k.lathe("plastic_gloss", Color(0.75, 0.76, 0.74), Vector3(s * 0.82, 1.02, f - 0.01), Vector3.FORWARD, PackedVector2Array([Vector2(0.125, 0.0), Vector2(0.08, 0.03), Vector2(0.0, 0.04)]), 14)
		k.box("plastic_gloss", Color(0.8, 0.38, 0.05), Vector3(s * 1.08, 1.05, f - 0.01), Vector3(0.12, 0.12, 0.05))
	k.box("glass", Color(0.1, 0.13, 0.15, 0.6), Vector3(0, 2.12, f + 0.07), Vector3(2.1, 0.86, 0.02))
	k.box("metal_dark", DARK, Vector3(0, 2.12, f + 0.06), Vector3(0.05, 0.86, 0.03))                     # split screen
	k.box("paint", trim, Vector3(0, 2.76, f - 0.16), Vector3(2.4, 0.26, 0.4))                          # the peak over the screen
	k.box("paint", gold, Vector3(0, 2.76, f - 0.365), Vector3(2.3, 0.05, 0.012))
	for i in 9:                                                          # tassels under it, for luck
		k.cyl("fabric", DARK if i % 2 == 0 else gold, Vector3((i - 4) * 0.25, 2.63, f - 0.33), Vector3((i - 4) * 0.25, 2.47, f - 0.33), 0.014, 0.03, 5)
	k.box("metal_dark", DARK, Vector3(0, 1.28, f - 0.01), Vector3(1.3, 0.44, 0.04))                      # grille
	for i in 6:
		k.box("chrome", Color(0.6, 0.6, 0.6), Vector3(0, 1.1 + i * 0.075, f - 0.035), Vector3(1.26, 0.022, 0.02))
	k.box("metal", trim.darkened(0.2), Vector3(0, 0.66, f - 0.1), Vector3(2.4, 0.26, 0.14))              # bumper
	k.box("paint_matte", Color(0.75, 0.73, 0.66), Vector3(0, 0.68, f - 0.175), Vector3(0.62, 0.14, 0.01))   # number plate (blank)
	for s: float in [-0.45, 0.45]:
		k.tube("metal_dark", DARK, PackedVector3Array([Vector3(s, 1.72, f + 0.03), Vector3(s + 0.3, 2.1, f + 0.045)]), 0.01, 4)
	k.box("leather", Color(0.12, 0.09, 0.07), Vector3(0, 1.75, z + 0.35), Vector3(2.0, 0.7, 0.18))          # seat back, seen through the glass
	k.torus("polymer", DARK, Vector3(0.55, 1.88, z - 0.42), Vector3(0, 0.8, 0.6).normalized(), 0.22, 0.016, 14, 5)


static func _chassis(k: PartKit, z0: float, z1: float) -> void:
	for s: float in [-1.0, 1.0]:
		k.box("metal_dark", DARK, Vector3(s * 0.42, 0.78, (z0 + z1) * 0.5), Vector3(0.1, 0.24, z1 - z0))
	k.cyl("metal_dark", STEEL.darkened(0.4), Vector3(-0.95, 0.68, 0.0), Vector3(-0.95, 0.68, 0.9), 0.26, -1.0, 14)   # fuel tank
	k.box("metal_dark", DARK, Vector3(0.95, 0.7, 0.3), Vector3(0.4, 0.4, 0.6))                                    # battery box
	k.box("rubber", RUBBER, Vector3(0.95, 0.55, z1 - 0.35), Vector3(0.5, 0.5, 0.02))
	k.box("rubber", RUBBER, Vector3(-0.95, 0.55, z1 - 0.35), Vector3(0.5, 0.5, 0.02))


static func _lorry(k: PartKit, paint: Color, trim: Color, gold: Color) -> void:
	_cab(k, -3.0, paint, trim, gold)
	_chassis(k, -3.6, 4.0)
	for s: float in [-1.0, 1.0]:
		_wheel(k, Vector3(s * 1.03, 0.5, -3.05), s)
		_wheel(k, Vector3(s * 1.03, 0.5, 2.3), s, 0.5, 0.27, true)
	# the timber body: floor, posts, planked sides painted in bands, a tailboard
	k.box("wood", Color(0.25, 0.17, 0.1), Vector3(0, 1.02, 1.1), Vector3(2.44, 0.12, 5.9))
	for s: float in [-1.0, 1.0]:
		for i in 6:
			var y := 1.2 + i * 0.27
			var c: Color = [trim, paint, trim, paint, gold.darkened(0.25), trim][i]
			k.box("paint_matte", c.darkened(0.05 * (i % 2)), Vector3(s * 1.2, y, 1.1), Vector3(0.04, 0.25, 5.86))
		for i in 7:
			k.box("wood", Color(0.3, 0.2, 0.12), Vector3(s * 1.235, 1.86, -1.76 + i * 0.955), Vector3(0.05, 1.7, 0.1))
			for y: float in [1.2, 1.74, 2.28]:
				k.cyl("metal", STEEL, Vector3(s * 1.258, y, -1.76 + i * 0.955), Vector3(s * 1.272, y, -1.76 + i * 0.955), 0.018, -1.0, 6)
		k.box("wood", gold.darkened(0.2), Vector3(s * 1.21, 2.74, 1.1), Vector3(0.12, 0.08, 5.92))
		k.tube("metal", STEEL, PackedVector3Array([Vector3(s * 1.0, 0.45, 0.95), Vector3(s * 1.0, 0.45, 1.55), Vector3(s * 1.05, 0.7, 1.6)]), 0.025, 5)   # side guard
	for z: float in [-1.83, 4.03]:
		for i in 6:
			k.box("paint_matte", [paint, trim, paint, gold.darkened(0.25), trim, paint][i], Vector3(0, 1.2 + i * 0.27, z), Vector3(2.4, 0.25, 0.05))
	for s: float in [-0.8, 0.0, 0.8]:
		k.box("metal", STEEL, Vector3(s, 1.85, 4.065), Vector3(0.06, 1.6, 0.02))
	k.keep_whole.append("solid")
	# painted words on the tailboard; the load under a tied tarpaulin
	k.push(Transform3D(Basis.IDENTITY, Vector3(0, 0, 4.075)))
	FixtureParts.write(k, "paint", Color(0.9, 0.88, 0.8), "HORN OK", Vector3(-0.84, 2.28, 0.002), 0.04, 1.3)
	FixtureParts.write(k, "paint", Color(0.9, 0.88, 0.8), "PLEASE", Vector3(-0.72, 1.74, 0.002), 0.04, 1.3)
	k.pop()
	var rows := []
	for v in 9:
		var t := v / 8.0
		var row := []
		for i in 13:
			var x := (i / 12.0 - 0.5) * 2.44
			var lump := 0.09 * sin(i * 1.3 + v * 1.9) + 0.06 * sin(i * 2.9 - v * 0.8)
			row.append(Vector3(x, 2.72 + (0.42 + lump) * pow(maxf(0.0, 1.0 - pow(absf(x) / 1.24, 2.4)), 0.7) * (0.75 + 0.25 * sin(t * PI)), -1.8 + t * 5.8))
		rows.append(row)
	for end: int in [0, rows.size()]:                                  # tucked down over both end boards
		var hem := []
		for p: Vector3 in (rows[0] if end == 0 else rows[-1]):
			hem.append(Vector3(p.x, 2.62, p.z + (-0.09 if end == 0 else 0.09)))
		if end == 0:
			rows.push_front(hem)
		else:
			rows.append(hem)
	k.grid("fabric", Color(0.1, 0.17, 0.2), rows, false)
	for i in 5:
		var z := -1.3 + i * 1.2
		k.tube("fabric", Color(0.45, 0.38, 0.25), PackedVector3Array([Vector3(-1.27, 2.3, z), Vector3(-1.2, 2.8, z), Vector3(-0.6, 3.12, z), Vector3(0.0, 3.22, z), Vector3(0.6, 3.12, z), Vector3(1.2, 2.8, z), Vector3(1.27, 2.3, z)]), 0.012, 4)
	for s: float in [-1.0, 1.0]:
		k.box("plastic_gloss", Color(0.45, 0.03, 0.03), Vector3(s * 0.95, 0.88, 4.06), Vector3(0.24, 0.11, 0.04))
		k.box("plastic_gloss", Color(0.7, 0.35, 0.05), Vector3(s * 0.72, 0.88, 4.06), Vector3(0.14, 0.11, 0.04))


static func _box_truck(k: PartKit) -> void:
	var paint := Color(0.7, 0.68, 0.6)
	_cab(k, -4.4, paint, Color(0.09, 0.25, 0.4), Color(0.72, 0.45, 0.1))
	_chassis(k, -5.0, 4.7)
	for s: float in [-1.0, 1.0]:
		_wheel(k, Vector3(s * 1.03, 0.5, -4.45), s)
		_wheel(k, Vector3(s * 1.03, 0.5, 2.5), s, 0.5, 0.27, true)
		_wheel(k, Vector3(s * 1.03, 0.5, 3.65), s, 0.5, 0.27, true)
	k.box("metal_dark", STEEL.darkened(0.3), Vector3(0, 1.08, 1.6), Vector3(2.4, 0.16, 6.2))
	# the container: ribbed sides, frame, castings, doors with their bars
	var c := Color(0.1, 0.3, 0.3)
	var y := 2.55
	for s: float in [-1.0, 1.0]:
		var row_lo := []
		var row_hi := []
		for i in 85:
			var z := -1.4 + i / 84.0 * 6.0
			var o := 1.2 if (i / 2) % 2 == 0 else 1.165
			row_lo.append(Vector3(s * o, y - 1.18, z))
			row_hi.append(Vector3(s * o, y + 1.18, z))
		k.grid("paint_matte", c, [row_lo, row_hi], false, s > 0.0)
		for yy: float in [-1.24, 1.24]:
			k.box("paint_matte", c.darkened(0.25), Vector3(s * 1.18, y + yy, 1.6), Vector3(0.08, 0.14, 6.1))
		for z: float in [-1.42, 4.62]:
			k.box("paint_matte", c.darkened(0.25), Vector3(s * 1.16, y, z), Vector3(0.12, 2.6, 0.12))
			for yy: float in [-1.25, 1.25]:
				k.box("metal_dark", c.darkened(0.6), Vector3(s * 1.15, y + yy, z), Vector3(0.17, 0.13, 0.17))
		k.box("paint_matte", Color(0.8, 0.78, 0.7), Vector3(s * 1.206, y + 0.6, 0.6), Vector3(0.004, 0.4, 2.2))
		for i in 4:
			k.cyl("metal", STEEL, Vector3(s * (0.3 + 0.45 * (i % 2)), y - 1.15, 4.69), Vector3(s * (0.3 + 0.45 * (i % 2)), y + 1.15, 4.69), 0.018, -1.0, 6)
		k.box("metal", STEEL, Vector3(s * 0.52, y - 0.35, 4.71), Vector3(0.5, 0.04, 0.03))
		k.box("plastic_gloss", Color(0.45, 0.03, 0.03), Vector3(s * 0.95, 0.88, 4.74), Vector3(0.24, 0.11, 0.04))
	k.box("paint_matte", c, Vector3(0, y + 1.27, 1.6), Vector3(2.36, 0.06, 6.0))
	k.box("paint_matte", c.darkened(0.05), Vector3(-0.58, y, 4.65), Vector3(1.12, 2.4, 0.05))
	k.box("paint_matte", c.darkened(0.05), Vector3(0.58, y, 4.65), Vector3(1.12, 2.4, 0.05))
	k.box("paint_matte", c.darkened(0.1), Vector3(0, y, -1.44), Vector3(2.3, 2.4, 0.05))
	k.cyl("metal", STEEL, Vector3(0.95, 0.9, -3.2), Vector3(0.95, 3.1, -3.2), 0.05, -1.0, 8)       # exhaust stack


static func _forklift(k: PartKit) -> void:
	var y := Color(0.75, 0.42, 0.03)
	k.chamfer = 0.05
	k.box("paint", y, Vector3(0, 0.62, 0.35), Vector3(1.06, 0.6, 1.7))
	k.box("cast", DARK, Vector3(0, 0.75, 1.2), Vector3(1.06, 0.85, 0.4))                      # counterweight
	k.chamfer = 0.0
	for s: float in [-1.0, 1.0]:
		_wheel(k, Vector3(s * 0.5, 0.33, -0.45), s, 0.33, 0.2)
		_wheel(k, Vector3(s * 0.48, 0.27, 1.0), s, 0.27, 0.18)
		k.tube("metal_dark", DARK, PackedVector3Array([Vector3(s * 0.48, 0.9, -0.45), Vector3(s * 0.46, 2.02, -0.15), Vector3(s * 0.46, 2.08, 0.9), Vector3(s * 0.48, 1.1, 1.15)]), 0.035, 6)
		k.box("metal_dark", STEEL.darkened(0.3), Vector3(s * 0.32, 1.25, -0.86), Vector3(0.09, 2.3, 0.1))    # mast rails
		k.box("metal", STEEL, Vector3(s * 0.22, 1.25, -0.93), Vector3(0.06, 2.2, 0.06))
		k.box("metal", STEEL.lightened(0.1), Vector3(s * 0.24, 0.1, -1.55), Vector3(0.12, 0.04, 1.05))        # forks
		k.box("metal", STEEL.lightened(0.1), Vector3(s * 0.24, 0.35, -1.02), Vector3(0.12, 0.54, 0.05))
	for i in 5:
		k.box("metal_dark", DARK, Vector3(0, 2.09, -0.1 + i * 0.24), Vector3(0.92, 0.03, 0.04))
	k.box("metal_dark", DARK, Vector3(0, 0.45, -0.99), Vector3(0.9, 0.08, 0.05))
	k.box("metal_dark", DARK, Vector3(0, 0.8, -0.99), Vector3(0.9, 0.08, 0.05))
	k.cyl("chrome", Color(0.6, 0.6, 0.6), Vector3(0, 0.3, -0.86), Vector3(0, 2.0, -0.86), 0.03, -1.0, 8)
	k.box("leather", DARK, Vector3(0, 1.0, 0.4), Vector3(0.5, 0.14, 0.5))
	k.box("leather", DARK, Vector3(0, 1.3, 0.66), Vector3(0.5, 0.55, 0.1))
	k.torus("polymer", DARK, Vector3(0, 1.22, -0.12), Vector3(0, 0.7, 0.7).normalized(), 0.16, 0.014, 12, 4)
	k.cyl("metal", Color(0.55, 0.5, 0.42), Vector3(-0.3, 1.32, 1.18), Vector3(0.3, 1.32, 1.18), 0.15, -1.0, 12)   # gas bottle
	for i in 4:                                                       # hazard stripes on the back
		k.box("paint", y if i % 2 == 0 else DARK, Vector3(-0.39 + i * 0.26, 0.5, 1.405), Vector3(0.24, 0.14, 0.006))


## A tapered steel mast with a ladder cage foot, a head frame of six floodlights and a red obstruction lamp's housing.
static func _flood_mast(k: PartKit) -> void:
	k.custom_mats["lens"] = FixtureParts._glow("flood_lens", Color(1.0, 0.95, 0.85), 5.0)
	k.box("plaster", Color(0.42, 0.41, 0.38), Vector3(0, 0.4, 0), Vector3(1.1, 0.8, 1.1))
	for i in 4:
		k.box("plaster", Color(0.7, 0.55, 0.08), Vector3(0, 0.62, 0).rotated(Vector3.UP, i * PI * 0.5) + Vector3(0, 0, 0.553).rotated(Vector3.UP, i * PI * 0.5), Vector3(1.0 if i % 2 == 0 else 0.006, 0.18, 0.006 if i % 2 == 0 else 1.0))
	k.cyl("metal", Color(0.42, 0.44, 0.45), Vector3(0, 0.8, 0), Vector3(0, MAST_H, 0), 0.19, 0.09, 10)
	k.lathe("metal", Color(0.35, 0.36, 0.37), Vector3(0, 0.8, 0), Vector3.UP, PackedVector2Array([Vector2(0.36, 0.0), Vector2(0.36, 0.05), Vector2(0.2, 0.07), Vector2(0.19, 0.3)]), 12)
	k.box("metal", Color(0.3, 0.31, 0.32), Vector3(0, 1.5, 0.2), Vector3(0.2, 0.5, 0.06))        # its switch door
	k.torus("metal", Color(0.35, 0.36, 0.37), Vector3(0, MAST_H - 0.3, 0), Vector3.UP, 0.75, 0.035, 18, 5)
	for i in 6:
		var a := i * TAU / 6.0
		var d := Vector3(sin(a), 0, cos(a))
		k.tube("metal", Color(0.35, 0.36, 0.37), PackedVector3Array([Vector3(0, MAST_H - 0.3, 0), d * 0.75 + Vector3(0, MAST_H - 0.3, 0)]), 0.025, 5)
		var b := Basis.looking_at((-d * -1.0 + Vector3(0, -1.1, 0)).normalized(), Vector3.UP)
		var at := d * 0.92 + Vector3(0, MAST_H - 0.42, 0)
		k.box("cast", Color(0.2, 0.21, 0.22), at, Vector3(0.5, 0.38, 0.2), b)
		k.box("lens", Color.WHITE, at + b * Vector3(0, 0, -0.105), Vector3(0.44, 0.32, 0.01), b)
	k.cyl("plastic_gloss", Color(0.5, 0.05, 0.04), Vector3(0, MAST_H, 0), Vector3(0, MAST_H + 0.2, 0), 0.07, -1.0, 8)
