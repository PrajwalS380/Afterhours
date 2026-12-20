class_name AlleyParts
extends RefCounted
## Back-alley and yard pieces for the Glass Towers heist map (realism pass, D-1404), built part by part with PartKit.
## Each sits on its foot centre, long side along x, front facing +z. The map's old blocks stay as invisible collision.

const BIN_GREEN := Color(0.06, 0.16, 0.08)
const RUST := Color(0.2, 0.07, 0.02)


## A 3 m commercial dumpster (3.0 × 1.6 × 1.6): a steel bin that flares towards the top, ribbed at the ends, fork
## pockets along the sides, a thick top rim, two black plastic lids hinged at the back (the right one propped
## open on the rim, rubbish bags showing), a drain plug, a stencilled number band, rust and scuffs.
static func dumpster(k: PartKit, seed: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var col := BIN_GREEN.lerp(Color(0.05, 0.08, 0.12), float(seed % 2) * 0.6)
	var hx := 1.42
	var hz_bot := 0.68
	var hz_top := 0.78
	var h := 1.48
	var tilt := atan2(hz_top - hz_bot, h)
	# Sloped front and back walls, flat ends and floor.
	for s: float in [-1.0, 1.0]:
		var z := s * (hz_bot + hz_top) * 0.5
		k.box("paint", col, Vector3(0, 0.12 + h * 0.5, z), Vector3(hx * 2.0, h / cos(tilt), 0.03), Basis(Vector3.RIGHT, s * tilt))
		k.box("paint", col.darkened(0.15), Vector3(s * hx, 0.12 + h * 0.5, 0), Vector3(0.03, h, hz_top * 2.0))
		for r in 3:   # end ribs
			var zz := (r - 1) * 0.45
			k.box("paint", col.darkened(0.05), Vector3(s * (hx + 0.025), 0.12 + h * 0.5, zz), Vector3(0.05, h - 0.06, 0.07))
		# Fork pockets: square steel tubes along the long sides, open at both ends.
		var pz := s * (hz_bot + 0.06)
		for py: float in [0.3, 0.42]:
			k.box("paint", col.darkened(0.25), Vector3(0, py, pz + s * 0.04), Vector3(hx * 2.0 + 0.08, 0.025, 0.2))
		for px: float in [-0.9, 0.9]:
			k.box("paint", col.darkened(0.25), Vector3(px, 0.36, pz + s * 0.04), Vector3(0.025, 0.14, 0.2))
	k.box("metal_dark", col.darkened(0.4), Vector3(0, 0.13, 0), Vector3(hx * 2.0, 0.04, hz_bot * 2.0))
	for x: float in [-1.2, 0.0, 1.2]:   # skids
		k.box("metal_dark", Color(0.04, 0.04, 0.04), Vector3(x, 0.06, 0), Vector3(0.1, 0.12, hz_bot * 2.0))
	# The top rim, a rolled lip all round.
	var top := 0.12 + h
	k.box("paint", col.darkened(0.1), Vector3(0, top, hz_top), Vector3(hx * 2.0 + 0.06, 0.07, 0.07))
	k.box("paint", col.darkened(0.1), Vector3(0, top, -hz_top), Vector3(hx * 2.0 + 0.06, 0.07, 0.07))
	for s: float in [-1.0, 1.0]:
		k.box("paint", col.darkened(0.1), Vector3(s * hx, top, 0), Vector3(0.07, 0.07, hz_top * 2.0))
	# Lids: hinged on a pipe at the back; the left one shut, the right one thrown back against the hinge.
	k.cyl("metal", Color(0.08, 0.08, 0.08), Vector3(-hx, top + 0.05, -hz_top - 0.02), Vector3(hx, top + 0.05, -hz_top - 0.02), 0.022, -1.0, 8)
	var lid := Color(0.025, 0.025, 0.027)
	k.box("plastic_gloss", lid, Vector3(-hx * 0.5, top + 0.06, 0), Vector3(hx - 0.02, 0.05, hz_top * 2.0 + 0.06))
	for r in 4:
		k.box("plastic_gloss", lid, Vector3(-hx * 0.5, top + 0.095, -hz_top + 0.3 + r * 0.38), Vector3(hx - 0.12, 0.02, 0.05))
	k.box("plastic_gloss", lid, Vector3(-hx * 0.5, top + 0.06, hz_top + 0.04), Vector3(0.3, 0.04, 0.06))   # handle
	k.push(Transform3D(Basis(Vector3.RIGHT, -PI * 0.62), Vector3(hx * 0.5, top + 0.05, -hz_top - 0.02)))
	k.box("plastic_gloss", lid, Vector3(0, 0, hz_top + 0.03), Vector3(hx - 0.02, 0.05, hz_top * 2.0 + 0.06))
	for r in 4:
		k.box("plastic_gloss", lid, Vector3(0, 0.035, 0.3 + r * 0.38), Vector3(hx - 0.12, 0.02, 0.05))
	k.pop()
	# Rubbish bags heaped under the open lid.
	for i in 5:
		var c := Vector3(rng.randf_range(0.25, 1.15), top - 0.1 + rng.randf_range(0.0, 0.2), rng.randf_range(-0.45, 0.45))
		var bag := Color(0.02, 0.02, 0.022) if i % 3 != 0 else Color(0.14, 0.14, 0.13)
		k.blob("plastic_gloss", bag, c, Vector3(0.28, 0.24, 0.26) * rng.randf_range(0.85, 1.15),
			Basis(Vector3.UP, rng.randf() * TAU), 0.75, 10, 7)
		k.cyl("plastic_gloss", bag, c + Vector3(0, 0.2, 0), c + Vector3(0.02, 0.32, 0.01), 0.04, 0.012, 6)
	# Front: a number band and a drain plug; rust where the paint has chipped.
	k.push(Transform3D(Basis(Vector3.RIGHT, tilt), Vector3(0, 0.12 + h * 0.5, (hz_bot + hz_top) * 0.5 + 0.017)))
	k.box("paint_matte", Color(0.75, 0.73, 0.68), Vector3(0, 0.38, 0), Vector3(1.4, 0.2, 0.004))
	for d in 4:
		k.box("paint_matte", Color(0.03, 0.03, 0.03), Vector3(-0.42 + d * 0.28, 0.38, 0.003), Vector3(0.12, 0.13, 0.002))
	for i in 7:
		var p := Vector3(rng.randf_range(-1.3, 1.3), rng.randf_range(-0.7, 0.6), 0.002)
		k.box("paint_matte", RUST.lightened(rng.randf() * 0.15), p, Vector3(rng.randf_range(0.04, 0.14), rng.randf_range(0.1, 0.5), 0.002))
	k.pop()
	k.cyl("metal_dark", Color(0.05, 0.05, 0.05), Vector3(hx - 0.25, 0.22, hz_bot + 0.01), Vector3(hx - 0.25, 0.22, hz_bot + 0.05), 0.04, -1.0, 8)


## Timber keel blocks and side shores for a boat hauled out of the water (foot centre, boat along z, `length` m).
static func boat_cradle(k: PartKit, length: float, beam: float) -> void:
	var wood := Color(0.13, 0.085, 0.045)
	var n := int(length / 1.6) + 1
	for i in n:
		var z := -length * 0.5 + 0.4 + i * (length - 0.8) / float(n - 1)
		for l in 2:   # cribbed sleepers, crossed
			var along := l % 2 == 1
			k.box("wood", wood.darkened(0.1 * l), Vector3(0, 0.04 + l * 0.08, z), Vector3(0.22, 0.08, 0.7) if along else Vector3(0.7, 0.08, 0.22))
	for s: float in [-1.0, 1.0]:   # raking shores to the bilge
		for z: float in [-length * 0.25, length * 0.25]:
			var a := Vector3(s * (beam * 0.5 + 0.45), 0.0, z)
			var b := Vector3(s * beam * 0.36, 0.62, z)
			k.cyl("wood", wood.darkened(0.2), a, b, 0.05, -1.0, 6)
			k.box("wood", wood, a + Vector3(0, 0.03, 0), Vector3(0.3, 0.06, 0.3))   # pad
