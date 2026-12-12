class_name GantryCrane
extends RefCounted
## The container yard's gantry crane dressed part by part (realism pass, D-1242), over the four legs and the deck the
## map already collides with (legs 0.8 m square at x ±6, z ±4, 18 m tall; deck 30 × 1.2 × 10 m on top, its top at
## 19.1 m). Looks only, nothing here collides:
##   • under each pair of legs a sill beam with two wheel bogies (four wheels each) running on rails set in the yard;
##   • the legs: hazard stripes at the foot, stiffener plates, X bracing in the side frames and a portal beam;
##   • the deck: stiffener ribs along both girders, a walkway edge, handrails along both sides (a gap where the
##     ladder arrives), a machinery house with a hoist drum and vents on top, a name board;
##   • the operator's cab hanging under the girder (windows all round, lit inside), four hoist ropes down to a
##     container spreader with its twistlocks and corner guides;
##   • red aviation lamps on the corners and two floodlights under the deck.
## Origin: the crane's centre on the ground (the map's c + (40, 0, −80)).

const YELLOW := Color(0.5, 0.26, 0.02)
const DARK := Color(0.04, 0.04, 0.04)
const STEEL := Color(0.4, 0.4, 0.4)
const DECK_Y := 17.9          ## underside of the deck
const TOP := 19.1


static func build() -> Node3D:
	var root := Node3D.new()
	root.name = "GantryCrane"
	var k := PartKit.new(false)
	k.custom_mats = {"red_lamp": _glow(Color(1.0, 0.05, 0.02), 4.0), "flood": _glow(Color(1.0, 0.95, 0.85), 3.0),
		"cab_light": _glow(Color(0.9, 0.95, 1.0), 1.5)}
	_legs(k)
	_deck(k)
	_cab_and_hoist(k)
	k.commit(root, "Crane", 260.0)
	return root


static func _glow(c: Color, e: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = c
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = e
	return m


static func _legs(k: PartKit) -> void:
	for sx: float in [-6.0, 6.0]:
		# Rails in the yard under each sill, and the sill beam joining the two legs, with bogies at both ends.
		k.box("metal", Color(0.22, 0.2, 0.18), Vector3(sx, 0.03, 0), Vector3(0.12, 0.06, 40.0))
		k.box("paint", YELLOW, Vector3(sx, 1.05, 0), Vector3(1.0, 0.7, 9.6))
		for sz: float in [-4.0, 4.0]:
			var b := Vector3(sx, 0, sz)
			k.box("paint", YELLOW.darkened(0.2), b + Vector3(0, 0.55, 0), Vector3(0.9, 0.3, 2.2))
			for wz: float in [-0.8, -0.27, 0.27, 0.8]:
				k.cyl("metal_dark", DARK, b + Vector3(-0.3, 0.32, wz), b + Vector3(0.3, 0.32, wz), 0.3, -1.0, 16)
				k.cyl("metal", STEEL, b + Vector3(-0.31, 0.32, wz), b + Vector3(0.31, 0.32, wz), 0.08, -1.0, 10)   # hubs
			for i in 7:                                      # hazard stripes up the foot of the leg
				var col := Color(0.6, 0.45, 0.01) if i % 2 == 0 else DARK
				k.box("paint", col, b + Vector3(0, 1.5 + i * 0.25, 0), Vector3(0.84, 0.25, 0.84))
			for f: Vector3 in [Vector3(1, 0, 0), Vector3(0, 0, 1)]:   # stiffener plates up the leg
				for s: float in [-1.0, 1.0]:
					k.box("paint", YELLOW.darkened(0.1), b + f * s * 0.42 + Vector3(0, 10.0, 0), Vector3(0.04, 16.0, 0.04) + f.abs() * 0.0)
		# X bracing between the two legs of this side, in three bays, and the portal beam at the top.
		for bay in 3:
			var y0 := 3.0 + bay * 4.6
			var y1 := y0 + 4.4
			k.cyl("paint", YELLOW, Vector3(sx, y0, -3.6), Vector3(sx, y1, 3.6), 0.12, -1.0, 8)
			k.cyl("paint", YELLOW, Vector3(sx, y0, 3.6), Vector3(sx, y1, -3.6), 0.12, -1.0, 8)
			k.box("paint", YELLOW.darkened(0.1), Vector3(sx, y0, 0), Vector3(0.3, 0.3, 7.2))
		k.box("paint", YELLOW, Vector3(sx, DECK_Y - 0.5, 0), Vector3(1.0, 1.0, 9.2))
	# Knee braces under the deck from each leg.
	for sx: float in [-6.0, 6.0]:
		for sz: float in [-4.0, 4.0]:
			k.cyl("paint", YELLOW, Vector3(sx, DECK_Y - 3.0, sz), Vector3(sx + signf(sx) * 3.0, DECK_Y, sz), 0.15, -1.0, 8)


static func _deck(k: PartKit) -> void:
	# Stiffener ribs on both long faces of the deck girder, a darker walkway strip on top.
	var x := -14.5
	while x <= 14.5:
		for sz: float in [-1.0, 1.0]:
			k.box("paint", YELLOW.darkened(0.15), Vector3(x, DECK_Y + 0.6, sz * 5.02), Vector3(0.08, 1.2, 0.05))
		x += 1.5
	for sz: float in [-1.0, 1.0]:
		k.box("paint", DARK, Vector3(0, TOP + 0.005, sz * 4.4), Vector3(30.0, 0.01, 1.0))
		k.box("paint", YELLOW.darkened(0.2), Vector3(0, DECK_Y + 0.05, sz * 5.04), Vector3(30.0, 0.12, 0.06))
		# Handrails: posts every 2 m and two rails, all along both edges (a gap where the ladder arrives, x 11–13).
		var px := -14.8
		while px <= 14.8:
			if not (sz > 0.0 and px > 10.6 and px < 13.4):
				k.cyl("paint", YELLOW, Vector3(px, TOP, sz * 4.92), Vector3(px, TOP + 1.1, sz * 4.92), 0.025, -1.0, 6)
			px += 2.0
		for ry: float in [0.55, 1.1]:
			if sz > 0.0:
				k.cyl("paint", YELLOW, Vector3(-14.8, TOP + ry, sz * 4.92), Vector3(10.8, TOP + ry, sz * 4.92), 0.02, -1.0, 6)
				k.cyl("paint", YELLOW, Vector3(13.2, TOP + ry, sz * 4.92), Vector3(14.8, TOP + ry, sz * 4.92), 0.02, -1.0, 6)
			else:
				k.cyl("paint", YELLOW, Vector3(-14.8, TOP + ry, sz * 4.92), Vector3(14.8, TOP + ry, sz * 4.92), 0.02, -1.0, 6)
	# The machinery house over the trolley at the landward end: walls, a roof, vents, the hoist drum showing.
	var mh := Vector3(-10.0, TOP, 0)
	k.box("paint", Color(0.55, 0.55, 0.52), mh + Vector3(0, 1.2, 0), Vector3(4.0, 2.4, 3.6))
	k.box("paint", YELLOW, mh + Vector3(0, 2.45, 0), Vector3(4.2, 0.1, 3.8))
	for i in 5:
		k.box("metal_dark", DARK, mh + Vector3(-1.5 + i * 0.75, 1.6, 1.81), Vector3(0.4, 0.5, 0.02))
	k.box("paint", Color(0.3, 0.3, 0.3), mh + Vector3(1.2, 1.0, -1.81), Vector3(0.9, 2.0, 0.02))               # door
	k.cyl("metal_dark", DARK, mh + Vector3(-2.4, 0.6, -1.2), mh + Vector3(-2.4, 0.6, 1.2), 0.5, -1.0, 18)        # hoist drum
	for i in 8:
		k.torus("metal", STEEL, mh + Vector3(-2.4, 0.6, -1.05 + i * 0.3), Vector3(0, 0, 1), 0.52, 0.025, 18, 5)
	# A name board on the seaward face: two-tone panel and a stripe.
	k.box("paint", Color(0.75, 0.75, 0.72), Vector3(3.0, DECK_Y + 0.6, 5.07), Vector3(9.0, 0.9, 0.02))
	k.box("paint", Color(0.02, 0.1, 0.35), Vector3(0.0, DECK_Y + 0.6, 5.085), Vector3(2.4, 0.7, 0.01))
	k.box("paint", Color(0.02, 0.1, 0.35), Vector3(4.5, DECK_Y + 0.6, 5.085), Vector3(4.8, 0.18, 0.01))
	# Lamps: red aviation lamps on the four corners, floodlights under the deck.
	for sx: float in [-14.8, 14.8]:
		for sz: float in [-4.8, 4.8]:
			k.cyl("metal_dark", DARK, Vector3(sx, TOP + 1.1, sz), Vector3(sx, TOP + 1.3, sz), 0.04, -1.0, 6)
			k.blob("red_lamp", Color.WHITE, Vector3(sx, TOP + 1.38, sz), Vector3(0.09, 0.1, 0.09), Basis.IDENTITY, 0.9, 10, 6)
	for fx: float in [-5.0, 5.0]:
		var f := Vector3(fx, DECK_Y - 0.1, 0)
		k.box("metal_dark", DARK, f + Vector3(0, -0.15, 0), Vector3(0.6, 0.3, 0.5))
		k.box("flood", Color.WHITE, f + Vector3(0, -0.31, 0), Vector3(0.5, 0.02, 0.4))


static func _cab_and_hoist(k: PartKit) -> void:
	# The operator's cab hanging under the girder, glazed all round and down at the front, lit inside.
	var cab := Vector3(4.0, DECK_Y - 1.3, 3.2)
	k.box("paint", YELLOW, cab + Vector3(0, 1.15, 0), Vector3(2.0, 0.3, 2.0))                                     # hanger
	k.box("paint", Color(0.55, 0.55, 0.52), cab + Vector3(0, 0.95, 0), Vector3(2.0, 0.1, 2.0))                    # roof
	k.box("paint", Color(0.55, 0.55, 0.52), cab + Vector3(0, -0.95, 0), Vector3(2.0, 0.1, 2.0))                   # floor
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			k.box("paint", Color(0.55, 0.55, 0.52), cab + Vector3(sx * 0.96, 0, sz * 0.96), Vector3(0.08, 1.8, 0.08))
	for f: Vector3 in [Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 0, -1)]:
		var size := Vector3(0.01, 1.7, 1.84) if f.x != 0.0 else Vector3(1.84, 1.7, 0.01)
		k.box("glass", Color(0.06, 0.08, 0.1, 0.5), cab + f * 0.97, size)
	k.box("cab_light", Color.WHITE, cab + Vector3(0, 0.88, 0), Vector3(0.8, 0.02, 0.2))
	k.box("paint", Color(0.1, 0.1, 0.1), cab + Vector3(0, -0.5, 0.2), Vector3(0.6, 0.5, 0.6))                   # seat
	k.box("paint", Color(0.15, 0.15, 0.15), cab + Vector3(0.0, -0.6, 0.75), Vector3(1.4, 0.6, 0.25))              # console
	# Hoist ropes from the trolley under the deck down to the spreader hanging over the stacks.
	var sp := Vector3(-3.0, 9.5, 0)
	for rx: float in [-1.2, 1.2]:
		for rz: float in [-0.5, 0.5]:
			k.cyl("metal", STEEL, Vector3(-3.0 + rx * 0.4, DECK_Y, rz * 0.8), sp + Vector3(rx, 0.35, rz), 0.02, -1.0, 5, false)
	k.box("paint", YELLOW, sp + Vector3(0, 0.25, 0), Vector3(3.2, 0.35, 0.9))                                     # headblock
	k.box("paint", YELLOW, sp, Vector3(6.0, 0.25, 0.3))                                                           # spreader beam
	for sx: float in [-1.0, 1.0]:
		k.box("paint", YELLOW, sp + Vector3(sx * 2.9, 0, 0), Vector3(0.3, 0.3, 2.4))                              # end beams
		for sz: float in [-1.0, 1.0]:
			var corner := sp + Vector3(sx * 2.9, -0.15, sz * 1.1)
			k.cyl("metal_dark", DARK, corner, corner + Vector3(0, -0.12, 0), 0.05, 0.03, 8)                      # twistlock
			k.plate("paint", Color(0.6, 0.45, 0.01), corner + Vector3(sx * 0.1, -0.2, 0), Vector3(0, 0, 1), Vector3(0, -1, 0),
				PackedVector2Array([Vector2(-0.15, 0.0), Vector2(0.15, 0.0), Vector2(0.0, 0.35)]), 0.02)        # guide flipper
