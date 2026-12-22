class_name YardParts
extends RefCounted
## What stands outside an Indian city's buildings at night (D-1573), part by part: a city bus and its shelter, a
## street-food van, planters with trees, a queue line, a row of parked scooters, and the fish market's crates, tubs and
## net racks. They stand over plain collision boxes (HarbourMap._yard_fill). Front = −z, origin on the ground.
## Fictional: no maker's badge and no real transport company's name or livery.

const IDS := ["city_bus", "bus_shelter", "food_van", "planter_tree", "queue_line", "scooter_row", "fish_crates", "fish_tubs", "net_rack"]
## Collision boxes per id: [centre, size] in the prop's own frame. Same on the server and every phone.
const BODIES := {
	"city_bus": [[Vector3(0, 1.65, 0), Vector3(2.5, 2.9, 10.4)]],
	"bus_shelter": [[Vector3(0, 1.2, 0.75), Vector3(4.6, 2.4, 0.16)], [Vector3(0, 0.24, 0.35), Vector3(3.4, 0.48, 0.42)]],
	"food_van": [[Vector3(0, 1.35, 0), Vector3(2.1, 2.6, 4.7)]],
	"planter_tree": [[Vector3(0, 0.32, 0), Vector3(1.9, 0.64, 1.9)], [Vector3(0, 2.0, 0), Vector3(0.3, 2.8, 0.3)]],
	"queue_line": [[Vector3(0, 0.5, 0), Vector3(5.2, 1.0, 0.3)]],
	"scooter_row": [[Vector3(0, 0.5, 0), Vector3(4.0, 1.0, 1.6)]],
	"fish_crates": [[Vector3(0, 0.75, 0), Vector3(2.5, 1.5, 1.3)]],
	"fish_tubs": [[Vector3(0, 0.45, 0), Vector3(2.7, 0.9, 1.2)]],
	"net_rack": [[Vector3(0, 1.0, 0), Vector3(4.2, 2.0, 0.5)]],
}
const DARK := Color(0.035, 0.035, 0.04)
const STEEL := Color(0.4, 0.41, 0.42)
const CREAM := Color(0.68, 0.62, 0.48)
const LEAF := Color(0.05, 0.12, 0.035)


static func build(k: PartKit, id: String) -> void:
	match id:
		"city_bus":
			_bus(k)
		"bus_shelter":
			_shelter(k)
		"food_van":
			_van(k)
		"planter_tree":
			_planter(k)
		"queue_line":
			_queue(k)
		"scooter_row":
			_scooters(k)
		"fish_crates":
			_crates(k)
		"fish_tubs":
			_tubs(k)
		"net_rack":
			_nets(k)


static func _lamp(k: PartKit) -> void:
	k.custom_mats["bulb"] = FixtureParts._glow("bazaar_bulb", Color(1.0, 0.78, 0.45), 4.0)


## A single-deck bus, 10.4 m: lower panels and roof in two paints, window posts, rails across the openings, doors on
## the left side, destination board lit in amber, wipers, mirrors, bumpers, roof hatches and a lit saloon.
static func _bus(k: PartKit) -> void:
	var paint := Color(0.5, 0.07, 0.035)
	k.chamfer = 0.05
	k.box("paint", paint, Vector3(0, 0.98, 0), Vector3(2.48, 0.92, 10.3))
	k.box("paint", CREAM, Vector3(0, 2.86, 0), Vector3(2.46, 0.5, 10.2))
	k.box("paint", CREAM.darkened(0.1), Vector3(0, 3.13, 0), Vector3(2.1, 0.08, 9.7))
	k.chamfer = 0.0
	k.box("metal_dark", DARK, Vector3(0, 0.48, 0), Vector3(2.2, 0.16, 9.6))
	k.custom_mats["saloon"] = FixtureParts._glow("bus_saloon", Color(0.85, 0.9, 0.8), 0.55)
	k.box("saloon", Color.WHITE, Vector3(0, 2.58, 0.4), Vector3(0.24, 0.04, 8.6))
	for s: float in [-1.0, 1.0]:
		k.box("paint", CREAM, Vector3(s * 1.245, 1.2, 0), Vector3(0.008, 0.16, 10.1))                  # the band
		k.box("glass", Color(0.05, 0.07, 0.08), Vector3(s * 1.19, 2.03, 0), Vector3(0.02, 1.2, 10.0))
		for i in 9:
			var z := -5.05 + i * 10.1 / 8.0
			k.box("paint", CREAM, Vector3(s * 1.2, 2.03, z), Vector3(0.07, 1.24, 0.11))
			if i < 8:
				for y: float in [1.72, 1.92]:
					k.cyl("metal", STEEL, Vector3(s * 1.225, y, z), Vector3(s * 1.225, y, z + 10.1 / 8.0), 0.011, -1.0, 5)
				if s * (i - 3.5) != 3.5 * s or s > 0.0:                                              # seat backs behind the glass
					k.box("fabric", Color(0.05, 0.1, 0.18), Vector3(s * 0.75, 1.62, z + 0.7), Vector3(0.8, 0.5, 0.09))
		for z: float in [-3.3, 3.0]:
			k.cyl("metal_dark", DARK, Vector3(s * 0.9, 0.56, z), Vector3(s * 1.247, 0.56, z), 0.58, -1.0, 18)    # the arch
			PortParts._wheel(k, Vector3(s * 1.13, 0.5, z), s, 0.5, 0.27)
		k.box("metal_dark", DARK, Vector3(s * 0.95, 0.9, -5.17), Vector3(0.36, 0.26, 0.04))              # lamps, front and back
		k.lathe("chrome", Color(0.8, 0.8, 0.76), Vector3(s * 0.95, 0.9, -5.18), Vector3(0, 0, -1), PackedVector2Array([Vector2(0.11, 0.0), Vector2(0.1, 0.03), Vector2(0.0, 0.05)]), 12)
		k.box("plastic_gloss", Color(0.42, 0.03, 0.03), Vector3(s * 1.0, 1.0, 5.17), Vector3(0.2, 0.3, 0.04))
		k.box("plastic_gloss", Color(0.6, 0.26, 0.02), Vector3(s * 1.0, 1.25, 5.17), Vector3(0.2, 0.12, 0.04))
		k.cyl("metal_dark", DARK, Vector3(s * 1.15, 2.5, -5.1), Vector3(s * 1.4, 2.4, -5.4), 0.016, -1.0, 5)
		k.box("metal_dark", DARK, Vector3(s * 1.4, 2.2, -5.42), Vector3(0.2, 0.4, 0.05))
		k.cyl("metal_dark", DARK, Vector3(s * 0.2, 1.5, -5.19), Vector3(s * 0.75, 2.05, -5.17), 0.01, -1.0, 4)     # wipers
	for z: float in [-4.35, 4.4]:                                                                       # folding doors, left side
		k.box("metal_dark", DARK, Vector3(-1.246, 1.45, z), Vector3(0.012, 1.95, 0.98))
		for d: float in [-0.24, 0.24]:
			k.box("paint", CREAM, Vector3(-1.256, 1.45, z + d), Vector3(0.02, 1.9, 0.44))
			k.box("glass", Color(0.05, 0.07, 0.08), Vector3(-1.268, 1.75, z + d), Vector3(0.01, 1.0, 0.3))
	for e: float in [-1.0, 1.0]:
		k.box("glass", Color(0.05, 0.07, 0.08), Vector3(0, 2.0, e * 5.08), Vector3(2.2, 1.15, 0.04))
		k.box("metal_dark", DARK, Vector3(0, 0.55, e * 5.2), Vector3(2.5, 0.22, 0.14))
	k.box("paint", CREAM, Vector3(0, 2.0, -5.11), Vector3(0.06, 1.15, 0.05))
	k.box("metal_dark", DARK, Vector3(0, 0.98, -5.17), Vector3(1.2, 0.5, 0.03))
	for i in 5:
		k.box("metal", STEEL, Vector3(0, 0.8 + i * 0.09, -5.19), Vector3(1.14, 0.025, 0.02))
	k.box("metal_dark", DARK, Vector3(0, 2.86, -5.12), Vector3(1.9, 0.34, 0.05))
	k.custom_mats["amber"] = FixtureParts._glow("bus_board", Color(1.0, 0.6, 0.12), 3.0)
	k.push(Transform3D(Basis(Vector3.UP, PI), Vector3(0, 2.77, -5.15)))
	FixtureParts.write(k, "amber", Color.WHITE, "27 HARBOUR", Vector3(-0.78, 0, 0.004), 0.026, 1.3)
	k.pop()
	for z: float in [-2.2, 2.4]:
		k.box("paint_matte", CREAM.darkened(0.3), Vector3(0, 3.2, z), Vector3(0.7, 0.07, 0.8))


static func _shelter(k: PartKit) -> void:
	for x: float in [-2.2, 0.0, 2.2]:
		k.cyl("metal", STEEL, Vector3(x, 0, 0.75), Vector3(x, 2.55, 0.75), 0.045, -1.0, 8)
		k.box("metal", STEEL, Vector3(x, 2.52, 0.0), Vector3(0.06, 0.09, 1.7))
		k.cyl("metal", STEEL, Vector3(x, 2.05, 0.75), Vector3(x, 2.48, 0.2), 0.02, -1.0, 6)
		k.box("metal_dark", DARK, Vector3(x, 0.015, 0.75), Vector3(0.24, 0.03, 0.24))
	k.box("paint", Color(0.05, 0.2, 0.3), Vector3(0, 2.61, 0), Vector3(4.9, 0.07, 1.9))
	k.box("paint", Color(0.05, 0.2, 0.3), Vector3(0, 2.68, -0.93), Vector3(4.9, 0.3, 0.05))
	k.custom_mats["panel"] = FixtureParts._glow("shelter_panel", Color(0.9, 0.95, 1.0), 1.1)
	k.box("panel", Color.WHITE, Vector3(0, 2.55, -0.1), Vector3(3.6, 0.04, 0.09))
	k.push(Transform3D(Basis(Vector3.UP, PI), Vector3(0, 2.6, -0.957)))
	FixtureParts.write(k, "panel", Color.WHITE, "METRO STATION ROAD", Vector3(-1.5, 0, 0.004), 0.026, 1.2)
	k.pop()
	k.box("glass", Color(0.1, 0.14, 0.15), Vector3(-1.1, 1.3, 0.76), Vector3(2.05, 1.7, 0.02))
	k.box("metal_dark", DARK, Vector3(1.1, 1.3, 0.76), Vector3(1.5, 1.75, 0.08))                       # route map case
	k.box("paint_matte", CREAM, Vector3(1.1, 1.3, 0.712), Vector3(1.36, 1.6, 0.01))
	var lines := [Color(0.5, 0.08, 0.05), Color(0.05, 0.25, 0.42), Color(0.08, 0.32, 0.14)]
	for i in 3:
		k.box("paint_matte", lines[i], Vector3(1.1, 0.85 + i * 0.4, 0.704), Vector3(1.1, 0.035, 0.004))
		for j in 5:
			k.box("paint_matte", DARK, Vector3(0.65 + j * 0.22, 0.85 + i * 0.4, 0.7), Vector3(0.05, 0.05, 0.004))
	for z: float in [0.22, 0.35, 0.48]:                                                               # slatted bench
		k.box("wood", Color(0.2, 0.12, 0.06), Vector3(0, 0.46, z), Vector3(3.4, 0.035, 0.1))
	for x: float in [-1.4, 0.0, 1.4]:
		k.box("metal", STEEL, Vector3(x, 0.22, 0.35), Vector3(0.05, 0.44, 0.36))


static func _van(k: PartKit) -> void:
	var paint := Color(0.62, 0.36, 0.05)
	k.chamfer = 0.08
	k.box("paint", paint, Vector3(0, 0.95, 0.35), Vector3(2.04, 1.0, 3.9))
	k.box("paint", CREAM, Vector3(0, 2.42, 0.35), Vector3(2.04, 0.42, 3.9))
	k.box("paint", paint, Vector3(0, 0.95, -2.0), Vector3(1.96, 0.95, 0.9))
	k.box("paint", CREAM, Vector3(0, 2.2, -1.75), Vector3(1.9, 0.3, 0.7))
	k.chamfer = 0.0
	k.box("paint", CREAM, Vector3(1.0, 1.83, 0.35), Vector3(0.04, 0.8, 3.9))
	k.box("paint", CREAM, Vector3(0, 1.83, 2.27), Vector3(2.0, 0.8, 0.05))
	k.box("glass", Color(0.05, 0.07, 0.08), Vector3(0, 1.75, -2.08), Vector3(1.8, 0.65, 0.04), Basis(Vector3.RIGHT, 0.28))
	for s: float in [-1.0, 1.0]:
		k.box("paint", CREAM, Vector3(s * 0.93, 1.78, -2.0), Vector3(0.08, 0.72, 0.1), Basis(Vector3.RIGHT, 0.28))
		k.box("glass", Color(0.05, 0.07, 0.08), Vector3(s * 0.95, 1.75, -1.65), Vector3(0.02, 0.6, 0.55))
		k.lathe("chrome", Color(0.8, 0.8, 0.76), Vector3(s * 0.7, 0.95, -2.45), Vector3(0, 0, -1), PackedVector2Array([Vector2(0.12, 0.0), Vector2(0.11, 0.03), Vector2(0.0, 0.05)]), 12)
		for z: float in [-1.5, 1.4]:
			PortParts._wheel(k, Vector3(s * 0.9, 0.36, z), s, 0.36, 0.2)
		k.box("plastic_gloss", Color(0.42, 0.03, 0.03), Vector3(s * 0.85, 1.0, 2.32), Vector3(0.14, 0.26, 0.03))
	k.box("metal_dark", DARK, Vector3(0, 0.5, -2.46), Vector3(1.96, 0.16, 0.1))
	# the hatch on the left side: lit kitchen, steel counter, propped flap with a striped awning
	k.custom_mats["kitchen"] = FixtureParts._glow("van_kitchen", Color(1.0, 0.8, 0.5), 0.9)
	k.box("kitchen", Color.WHITE, Vector3(0.9, 1.85, 0.4), Vector3(0.02, 0.7, 3.2))
	k.box("metal", STEEL, Vector3(-1.16, 1.47, 0.4), Vector3(0.42, 0.04, 3.2))
	for z: float in [-1.4, 2.2]:
		k.box("paint", CREAM, Vector3(-1.0, 1.83, z), Vector3(0.05, 0.8, 0.3))
	for i in 8:
		var z := -1.2 + i * 0.4
		k.box("fabric", Color(0.45, 0.09, 0.04) if i % 2 == 0 else CREAM, Vector3(-1.5, 2.3, z + 0.2), Vector3(1.05, 0.02, 0.4), Basis(Vector3.BACK, 0.22))
	for i in 5:
		k.cyl("chrome", STEEL, Vector3(-0.75, 1.5, -0.8 + i * 0.6), Vector3(-0.75, 1.75 + 0.05 * (i % 2), -0.8 + i * 0.6), 0.12, -1.0, 12)
		k.blob("plastic_gloss", [Color(0.5, 0.05, 0.02), Color(0.55, 0.4, 0.04), Color(0.08, 0.3, 0.06)][i % 3], Vector3(-1.2, 1.57, -0.7 + i * 0.25), Vector3(0.035, 0.09, 0.035), Basis.IDENTITY, 0.6, 7, 5)
	_lamp(k)
	for i in 9:
		k.blob("bulb", Color.WHITE, Vector3(-2.02, 2.13, -1.2 + i * 0.4), Vector3(0.035, 0.045, 0.035), Basis.IDENTITY, 1.0, 6, 4)
	k.push(Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(-1.03, 2.38, 0.4)))
	FixtureParts.write(k, "paint", Color(0.35, 0.06, 0.03), "RAAT KA KHAANA", Vector3(-1.25, 0, 0.004), 0.027, 1.3)
	k.pop()


static func _planter(k: PartKit) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 51
	var stone := Color(0.36, 0.34, 0.31)
	for s: float in [-1.0, 1.0]:
		k.box("plaster", stone, Vector3(s * 0.86, 0.3, 0), Vector3(0.18, 0.6, 1.9))
		k.box("plaster", stone, Vector3(0, 0.3, s * 0.86), Vector3(1.6, 0.6, 0.18))
		k.box("plaster", stone.lightened(0.15), Vector3(s * 0.86, 0.62, 0), Vector3(0.26, 0.05, 1.98))
		k.box("plaster", stone.lightened(0.15), Vector3(0, 0.62, s * 0.86), Vector3(1.46, 0.05, 0.26))
	k.box("fabric", Color(0.05, 0.038, 0.025), Vector3(0, 0.5, 0), Vector3(1.56, 0.06, 1.56))
	for i in 46:                                                                                      # ground plants
		var p := Vector3(rng.randf_range(-0.68, 0.68), 0.52, rng.randf_range(-0.68, 0.68))
		var d := Vector3(rng.randfn(), 2.2, rng.randfn()).normalized() * rng.randf_range(0.18, 0.36)
		var w := d.cross(Vector3(rng.randfn(), 0, rng.randfn())).normalized() * 0.045
		k.fan("fabric", LEAF.lightened(rng.randf_range(0.0, 0.1)), PackedVector3Array([p - w, p + d, p + w]), p - w.cross(d) * 9.0)
		k.fan("fabric", LEAF, PackedVector3Array([p - w, p + d, p + w]), p + w.cross(d) * 9.0)
	k.tube("wood", Color(0.16, 0.12, 0.085), PackedVector3Array([Vector3(0, 0.5, 0), Vector3(0.06, 1.5, 0.03), Vector3(-0.03, 2.6, 0.05), Vector3(0.05, 3.7, 0)]), 0.09, 8)
	for t: Vector3 in [Vector3(0, 4.3, 0), Vector3(0.75, 3.7, 0.3), Vector3(-0.7, 3.8, -0.35), Vector3(0.1, 3.6, -0.8), Vector3(-0.15, 3.7, 0.8), Vector3(0.1, 4.9, 0.1)]:
		k.cyl("wood", Color(0.16, 0.12, 0.085), Vector3(0, 2.7, 0.04), t, 0.045, 0.02, 5)
		k.blob("fabric", LEAF.darkened(0.45), t, Vector3(0.66, 0.5, 0.66), Basis.IDENTITY, 0.9, 9, 6)
		for i in 150:
			var n := Vector3(rng.randfn(), rng.randfn() * 0.8, rng.randfn()).normalized()
			var p := t + n * Vector3(0.85, 0.65, 0.85) * rng.randf_range(0.7, 1.15)
			var u := n.cross(Vector3(rng.randf(), rng.randf(), rng.randf() + 0.1)).normalized() * rng.randf_range(0.06, 0.115)
			var v := n.cross(u).normalized() * u.length() * 0.6
			var face := PackedVector3Array([p - u, p + v, p + u - n * 0.04, p - v])
			k.fan("fabric", LEAF.lightened(rng.randf_range(0.0, 0.13)), face, p - n)
			k.fan("fabric", LEAF.darkened(0.25), face, p + n)


static func _queue(k: PartKit) -> void:
	var brass := Color(0.62, 0.45, 0.16)
	for i in 4:
		var x := -2.4 + i * 1.6
		k.lathe("chrome", brass, Vector3(x, 0, 0), Vector3.UP, PackedVector2Array([Vector2(0.17, 0.0), Vector2(0.17, 0.025), Vector2(0.05, 0.05), Vector2(0.026, 0.09), Vector2(0.026, 0.9), Vector2(0.045, 0.92), Vector2(0.045, 0.97), Vector2(0.03, 0.99), Vector2(0.035, 1.02), Vector2(0.0, 1.05)]), 14)
		if i < 3:
			var pts := PackedVector3Array()
			for j in 11:
				var t := j / 10.0
				pts.append(Vector3(x + 1.6 * t, 0.9 - 0.24 * (1.0 - pow(2.0 * t - 1.0, 2.0)), 0))
			k.tube("fabric", Color(0.2, 0.03, 0.16), pts, 0.024, 7)


## Five scooters on their stands, leaning a little and turned a little, each in its own paint.
static func _scooters(k: PartKit) -> void:
	var paints := [Color(0.06, 0.2, 0.34), Color(0.55, 0.52, 0.45), Color(0.45, 0.06, 0.04), Color(0.06, 0.07, 0.08), Color(0.6, 0.36, 0.05)]
	for i in 5:
		var c: Color = paints[i]
		k.push(Transform3D(Basis(Vector3.UP, 0.08 * sin(i * 2.3)) * Basis(Vector3.BACK, 0.1), Vector3(-1.76 + i * 0.88, 0, 0.06 * cos(i * 1.7))))
		for z: float in [-0.62, 0.6]:
			k.torus("rubber", PortParts.RUBBER, Vector3(0, 0.23, z), Vector3.RIGHT, 0.175, 0.055, 16, 7)
			k.cyl("metal", STEEL, Vector3(-0.03, 0.23, z), Vector3(0.03, 0.23, z), 0.13, -1.0, 12)
		k.blob("paint", c, Vector3(0, 0.36, -0.62), Vector3(0.09, 0.13, 0.25), Basis.IDENTITY, 0.6, 10, 6)             # front mudguard
		k.box("paint", c, Vector3(0, 0.62, -0.42), Vector3(0.36, 0.62, 0.06), Basis(Vector3.RIGHT, -0.28))             # leg shield
		k.box("rubber", DARK, Vector3(0, 0.3, -0.12), Vector3(0.3, 0.05, 0.5))
		k.blob("paint", c, Vector3(0, 0.52, 0.45), Vector3(0.19, 0.22, 0.44), Basis.IDENTITY, 0.45, 12, 8)
		k.blob("fabric", DARK, Vector3(0, 0.77, 0.36), Vector3(0.15, 0.06, 0.4), Basis.IDENTITY, 0.4, 12, 6)
		k.cyl("metal_dark", DARK, Vector3(0, 0.3, -0.62), Vector3(0, 0.95, -0.46), 0.03, -1.0, 7)
		k.blob("paint", c, Vector3(0, 0.98, -0.47), Vector3(0.15, 0.09, 0.1), Basis.IDENTITY, 0.5, 10, 6)
		k.cyl("rubber", DARK, Vector3(-0.33, 1.0, -0.4), Vector3(0.33, 1.0, -0.4), 0.017, -1.0, 6)
		k.lathe("chrome", Color(0.8, 0.8, 0.76), Vector3(0, 0.98, -0.56), Vector3(0, 0, -1), PackedVector2Array([Vector2(0.075, 0.0), Vector2(0.065, 0.02), Vector2(0.0, 0.03)]), 10)
		for s: float in [-1.0, 1.0]:
			k.cyl("metal_dark", DARK, Vector3(s * 0.2, 1.0, -0.42), Vector3(s * 0.27, 1.2, -0.4), 0.007, -1.0, 4)
			k.blob("chrome", Color(0.5, 0.52, 0.54), Vector3(s * 0.28, 1.22, -0.4), Vector3(0.055, 0.045, 0.015), Basis.IDENTITY, 0.7, 8, 5)
		k.box("plastic_gloss", Color(0.42, 0.03, 0.03), Vector3(0, 0.6, 0.89), Vector3(0.16, 0.06, 0.03))
		k.cyl("metal", STEEL, Vector3(0.17, 0.27, 0.3), Vector3(0.17, 0.33, 0.85), 0.04, -1.0, 8)                       # silencer
		k.cyl("metal_dark", DARK, Vector3(-0.1, 0.26, 0.05), Vector3(-0.24, 0.0, 0.0), 0.012, -1.0, 5)
		k.pop()


static func _crates(k: PartKit) -> void:
	var cols := [Color(0.05, 0.22, 0.36), Color(0.07, 0.3, 0.2), Color(0.6, 0.42, 0.06)]
	for ix in 4:
		var high: int = [4, 5, 3, 4][ix]
		for iy in high:
			var c := Vector3((ix - 1.5) * 0.62, 0.15 + iy * 0.29, 0.02 * sin(ix * 3.0 + iy * 2.0))
			var col: Color = cols[(ix + iy * 2) % 3]
			for s: float in [-1.0, 1.0]:
				k.box("polymer", col, c + Vector3(s * 0.28, 0, 0), Vector3(0.03, 0.27, 1.1))
				k.box("polymer", col, c + Vector3(0, 0, s * 0.54), Vector3(0.58, 0.27, 0.03))
				k.box("polymer", col.lightened(0.08), c + Vector3(s * 0.285, 0.12, 0), Vector3(0.05, 0.03, 1.13))
				k.box("polymer", col.darkened(0.6), c + Vector3(0, 0.05, s * 0.557), Vector3(0.18, 0.05, 0.004))
				for j in 4:
					k.box("polymer", col.darkened(0.6), c + Vector3((j - 1.5) * 0.13, -0.06, s * 0.557), Vector3(0.05, 0.1, 0.004))
			k.box("polymer", col.darkened(0.3), c + Vector3(0, -0.12, 0), Vector3(0.56, 0.02, 1.08))
			if iy == high - 1:
				_ice(k, c + Vector3(0, 0.05, 0), 0.24, 0.5, ix)
				if ix % 2 == 0:
					_fish(k, c + Vector3(0, 0.12, 0), 6, ix)


static func _ice(k: PartKit, c: Vector3, hx: float, hz: float, seed_i: int) -> void:
	k.blob("plastic_gloss", Color(0.62, 0.7, 0.74), c, Vector3(hx, 0.07, hz), Basis.IDENTITY, 0.35, 12, 5)
	for i in 18:
		var a := i * 2.4 + seed_i
		k.box("plastic_gloss", Color(0.68, 0.76, 0.8), c + Vector3(cos(a) * hx * 0.75 * sqrt(i / 18.0), 0.065, sin(a) * hz * 0.75 * sqrt(i / 18.0)), Vector3(0.06, 0.045, 0.05), Basis(Vector3(1, 1, 0).normalized(), a))


static func _fish(k: PartKit, c: Vector3, n: int, seed_i: int) -> void:
	for i in n:
		var p := c + Vector3(0.05 * sin(i * 2.0 + seed_i), 0.012 * (i % 2), (i - (n - 1) * 0.5) * 0.14)
		k.blob("chrome", Color(0.42, 0.47, 0.5), p, Vector3(0.17, 0.028, 0.05), Basis.IDENTITY, 1.0, 10, 5)
		k.blob("chrome", Color(0.14, 0.18, 0.21), p + Vector3(0, 0.012, 0), Vector3(0.15, 0.022, 0.03), Basis.IDENTITY, 1.0, 8, 4)      # dark back
		k.box("chrome", Color(0.2, 0.24, 0.27), p + Vector3(0.19, 0, 0), Vector3(0.05, 0.008, 0.08))


static func _tubs(k: PartKit) -> void:
	for i in 2:
		var x := -0.68 + i * 1.36
		var col := Color(0.62, 0.6, 0.54) if i == 0 else Color(0.06, 0.26, 0.38)
		k.box("polymer", col.darkened(0.5), Vector3(x, 0.07, 0), Vector3(1.0, 0.14, 1.0))
		k.box("polymer", col.darkened(0.25), Vector3(x, 0.42, 0), Vector3(1.16, 0.6, 1.02))
		for s: float in [-1.0, 1.0]:
			k.box("polymer", col, Vector3(x + s * 0.59, 0.5, 0), Vector3(0.07, 0.76, 1.12))
			k.box("polymer", col, Vector3(x, 0.5, s * 0.53), Vector3(1.24, 0.76, 0.07))
			k.box("polymer", col.lightened(0.1), Vector3(x + s * 0.6, 0.87, 0), Vector3(0.11, 0.05, 1.18))
			k.box("polymer", col.lightened(0.1), Vector3(x, 0.87, s * 0.55), Vector3(1.3, 0.05, 0.1))
			for j in 3:
				k.box("polymer", col.darkened(0.12), Vector3(x + (j - 1) * 0.36, 0.48, s * 0.572), Vector3(0.07, 0.6, 0.02))
		_ice(k, Vector3(x, 0.76, 0), 0.54, 0.46, i)
		_fish(k, Vector3(x - 0.2, 0.84, 0), 6, i)
		_fish(k, Vector3(x + 0.22, 0.84, 0.03), 5, i + 3)


static func _nets(k: PartKit) -> void:
	var pole := Color(0.22, 0.15, 0.08)
	for x: float in [-1.9, 1.9]:
		for s: float in [-1.0, 1.0]:
			k.cyl("wood", pole, Vector3(x, 0, s * 0.34), Vector3(x, 2.15, -s * 0.04), 0.045, 0.035, 7)
	k.cyl("wood", pole.lightened(0.05), Vector3(-2.2, 2.02, 0), Vector3(2.2, 2.02, 0), 0.042, -1.0, 8)
	for n in 3:                                                                                       # nets slung over: real mesh
		var x0 := -1.75 + n * 1.2
		var col: Color = [Color(0.06, 0.24, 0.26), Color(0.33, 0.2, 0.07), Color(0.1, 0.16, 0.3)][n]
		for s: float in [-1.0, 1.0]:
			for i in 12:
				var a := Vector3(x0 + i * 0.095, 2.05, s * 0.045)
				var b := Vector3(x0 + i * 0.095 + 0.12 * sin(i * 1.3 + n), 0.35 + 0.18 * sin(i * 0.9 + n * 2.0), s * (0.13 + 0.05 * sin(i * 2.1)))
				k.cyl("fabric", col, a, b, 0.009, -1.0, 3, false)
				if i < 11:
					for j in 11:
						var t := (j + 1) / 12.0
						var b2 := Vector3(x0 + (i + 1) * 0.095 + 0.12 * sin((i + 1) * 1.3 + n), 0.35 + 0.18 * sin((i + 1) * 0.9 + n * 2.0), s * (0.13 + 0.05 * sin((i + 1) * 2.1)))
						k.cyl("fabric", col.lightened(0.05), a.lerp(b, t), (a + Vector3(0.095, 0, 0)).lerp(b2, t), 0.007, -1.0, 3, false)
		for i in 6:                                                                                    # cork floats on the head rope
			k.blob("polymer", Color(0.62, 0.3, 0.05), Vector3(x0 + 0.1 + i * 0.19, 2.1, 0.03), Vector3(0.05, 0.035, 0.035), Basis.IDENTITY, 0.6, 8, 5)
	for i in 3:
		k.torus("fabric", Color(0.36, 0.27, 0.13), Vector3(1.55, 0.05 + i * 0.06, 0.0), Vector3.UP, 0.19 - 0.01 * i, 0.035, 16, 6)           # coiled rope
