class_name HubParts
extends RefCounted
## The Night Market hub's fixed pieces as real things (D-1388), built with PartKit and cached. Looks only: the hub
## keeps its own collision.

const STONE := Color(0.2, 0.19, 0.17)
const STEEL := Color(0.34, 0.35, 0.36)            ## "paint": bare metal reads black under a night sky


## The plaza fountain (radius `r`, origin on the ground at its centre): a round basin with a plinth, a moulded coping
## that overhangs both faces and a darker inner lip; inside, the basin floor with coins on it; a pedestal and a
## turned shaft carrying a wide lower bowl and a small upper bowl, each with a rolled lip, water spilling over both
## in a thin sheet, four spouts from the lower bowl arcing into the basin, splash rings where they land, a finial
## under the lit globe (the globe and the water surface are the hub's own).
static func fountain(k: PartKit, r: float) -> void:
	var stone := STONE
	k.lathe("paint_matte", stone.darkened(0.12), Vector3.ZERO, Vector3.UP, PackedVector2Array([
		Vector2(r + 0.06, 0.0), Vector2(r + 0.06, 0.1), Vector2(r, 0.12), Vector2(r - 0.02, 0.46)]), 48, 0.0, false)
	k.lathe("paint_matte", stone.lightened(0.08), Vector3.ZERO, Vector3.UP, PackedVector2Array([
		Vector2(r - 0.02, 0.46), Vector2(r + 0.08, 0.48), Vector2(r + 0.1, 0.53), Vector2(r + 0.07, 0.58),
		Vector2(r - 0.1, 0.6), Vector2(r - 0.3, 0.58), Vector2(r - 0.34, 0.52)]), 48, 0.0, false)          # coping
	k.lathe("paint_matte", stone.darkened(0.3), Vector3.ZERO, Vector3.UP, PackedVector2Array([
		Vector2(r - 0.34, 0.52), Vector2(r - 0.33, 0.15), Vector2(0.0, 0.15)]), 48, 0.0, false)            # inner wall, floor
	for i in 24:   # joints between the coping stones
		var a := TAU * i / 24.0
		k.box("paint_matte", stone.darkened(0.4), Vector3(cos(a), 0, sin(a)) * (r - 0.12) + Vector3(0, 0.6, 0),
			Vector3(0.44, 0.004, 0.012), Basis(Vector3.UP, -a + PI * 0.5))
	var rng := RandomNumberGenerator.new()
	rng.seed = 404
	for i in 30:   # coins
		var a := rng.randf() * TAU
		var d := rng.randf_range(0.6, r - 0.5)
		var p := Vector3(cos(a) * d, 0.152, sin(a) * d)
		k.cyl("paint", Color(0.62, 0.5, 0.25) if i % 3 else Color(0.6, 0.6, 0.58), p, p + Vector3(0, 0.004, 0), 0.013, -1.0, 8)
	# the column
	k.lathe("paint_matte", stone, Vector3(0, 0.15, 0), Vector3.UP, PackedVector2Array([
		Vector2(0.5, 0.0), Vector2(0.5, 0.18), Vector2(0.42, 0.22), Vector2(0.4, 0.4), Vector2(0.3, 0.46),
		Vector2(0.2, 0.55), Vector2(0.17, 0.9), Vector2(0.22, 0.95)]), 20)
	var bowl := func(y: float, br: float) -> void:
		k.lathe("paint_matte", stone.lightened(0.04), Vector3(0, y, 0), Vector3.UP, PackedVector2Array([
			Vector2(0.12, -0.18), Vector2(br * 0.5, -0.12), Vector2(br * 0.9, -0.02), Vector2(br, 0.04),
			Vector2(br + 0.03, 0.08), Vector2(br - 0.04, 0.09), Vector2(br * 0.5, -0.04), Vector2(0.0, -0.06)]), 32)
		k.lathe("glass", Color(0.55, 0.78, 0.9, 0.35), Vector3(0, y, 0), Vector3.UP, PackedVector2Array([
			Vector2(br + 0.045, 0.085), Vector2(br + 0.06, -0.1), Vector2(br + 0.08, -0.4)]), 32, 0.0, false)   # spilling sheet
	bowl.call(1.25, 1.0)
	k.lathe("paint_matte", stone, Vector3(0, 1.25, 0), Vector3.UP, PackedVector2Array([
		Vector2(0.16, 0.0), Vector2(0.12, 0.1), Vector2(0.11, 0.45), Vector2(0.15, 0.5)]), 16)
	bowl.call(1.85, 0.55)
	k.lathe("paint_matte", stone.lightened(0.06), Vector3(0, 1.85, 0), Vector3.UP, PackedVector2Array([
		Vector2(0.1, 0.0), Vector2(0.06, 0.12), Vector2(0.09, 0.2), Vector2(0.06, 0.28), Vector2(0.0, 0.3)]), 12)
	for i in 4:
		var a := TAU * i / 4.0 + PI * 0.25
		var dir := Vector3(cos(a), 0, sin(a))
		var o := dir * 0.98 + Vector3(0, 1.2, 0)
		k.cyl("paint", Color(0.5, 0.42, 0.22), o, o + dir * 0.12, 0.025, 0.02, 8)                          # brass spout
		var arc := PackedVector3Array()
		for j in 7:
			var t := float(j) / 6.0
			arc.append(o + dir * (0.12 + t * 0.7) + Vector3(0, 0.12 * t - 0.78 * t * t, 0))
		k.tube("glass", Color(0.6, 0.82, 0.95, 0.4), arc, 0.014, 6, false)
		var land := o + dir * 0.82 + Vector3(0, -0.66, 0)
		k.torus("glass", Color(0.8, 0.92, 1.0, 0.35), Vector3(land.x, 0.505, land.z), Vector3.UP, 0.09, 0.008, 16, 4)


## A gateway arch over the lane (span `w` between post centres, board centred at `top` m): two round steel columns
## on base plates with four bolts and a cap, and a box-truss sign frame between them (top and bottom chords, posts
## and diagonals, a dark backing panel for the neon), braced into the columns with knee plates, a conduit running
## down one column to a junction box.
static func gateway(k: PartKit, w: float, top: float) -> void:
	var col_h := top + 0.7
	for s in [-1.0, 1.0]:
		var x: float = s * w * 0.5
		k.box("paint", STEEL.darkened(0.2), Vector3(x, 0.015, 0), Vector3(0.6, 0.03, 0.6))
		for bx in [-0.22, 0.22]:
			for bz in [-0.22, 0.22]:
				k.cyl("paint", Color(0.2, 0.2, 0.2), Vector3(x + bx, 0.03, bz), Vector3(x + bx, 0.07, bz), 0.02, -1.0, 6)
		k.cyl("paint", STEEL, Vector3(x, 0.03, 0), Vector3(x, col_h, 0), 0.17, 0.15, 16)
		k.cyl("paint", STEEL.lightened(0.1), Vector3(x, col_h, 0), Vector3(x, col_h + 0.08, 0), 0.2, 0.2, 16)
		k.box("paint", STEEL.darkened(0.1), Vector3(x - s * 0.35, top - 0.85, 0), Vector3(0.6, 0.012, 0.3),
			Basis(Vector3.BACK, s * 0.7))                                                                   # knee plate
	# conduit and junction box on the −x column
	k.tube("paint", Color(0.25, 0.25, 0.25), PackedVector3Array([Vector3(-w * 0.5 + 0.17, 0.4, 0.12),
		Vector3(-w * 0.5 + 0.17, top - 0.6, 0.12)]), 0.015, 6)
	k.box("paint", Color(0.5, 0.5, 0.48), Vector3(-w * 0.5 + 0.2, 1.4, 0.18), Vector3(0.2, 0.28, 0.1))
	# the truss
	var hw := w * 0.5 + 0.55
	var hh := 0.55
	for y in [top - hh, top + hh]:
		for z in [-0.16, 0.16]:
			k.tube("paint", STEEL, PackedVector3Array([Vector3(-hw, y, z), Vector3(hw, y, z)]), 0.04, 8)
	var n := int(hw * 2.0 / 1.2)
	for i in n + 1:
		var x := -hw + i * (hw * 2.0 / n)
		for z in [-0.16, 0.16]:
			k.tube("paint", STEEL.darkened(0.1), PackedVector3Array([Vector3(x, top - hh, z), Vector3(x, top + hh, z)]), 0.022, 6, false)
			if i < n:
				var x2 := x + hw * 2.0 / n
				k.tube("paint", STEEL.darkened(0.15), PackedVector3Array([Vector3(x, top - hh, z), Vector3(x2, top + hh, z)]), 0.016, 6, false)
	k.box("paint_matte", Color(0.05, 0.05, 0.06), Vector3(0, top, 0), Vector3(hw * 2.0 - 0.1, hh * 2.0 - 0.1, 0.04))   # backing
