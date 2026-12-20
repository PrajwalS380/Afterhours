class_name ChaiParts
extends RefCounted
## The night market's chai stall as real things (D-1386), built with PartKit and cached. Each faces +z (the
## customer's side), origin on the ground under its middle.

const TIMBER := Color(0.3, 0.2, 0.12)
const STEEL := Color(0.58, 0.58, 0.56)        ## "paint", not bare metal: bare metal mirrors the night sky black


## A lane bench, 2 m long: three worn seat planks on two leg frames (square legs, a cross rail, a foot stretcher
## between the frames), two back planks on posts leaning a little back, nail heads, and the front plank's edge
## rubbed pale where people sit.
static func bench(k: PartKit) -> void:
	var l := 2.0
	var seat_y := 0.45
	for i in 3:
		var z := 0.17 - i * 0.165
		var c := TIMBER.lightened(0.04 * i) if i != 1 else TIMBER.darkened(0.08)
		k.box("wood", c, Vector3(0, seat_y, z), Vector3(l, 0.035, 0.15))
		for x in [-0.86, 0.86]:
			for dz in [-0.04, 0.04]:
				k.box("metal_dark", Color(0.12, 0.11, 0.1), Vector3(x, seat_y + 0.019, z + dz), Vector3(0.012, 0.004, 0.012))
	k.box("wood", TIMBER.lightened(0.28), Vector3(0, seat_y + 0.012, 0.243), Vector3(l * 0.7, 0.012, 0.006))   # rubbed edge
	for x in [-0.86, 0.86]:
		for z in [0.2, -0.2]:
			k.box("wood", TIMBER.darkened(0.15), Vector3(x, (seat_y - 0.018) * 0.5, z), Vector3(0.05, seat_y - 0.018, 0.05))
		k.box("wood", TIMBER.darkened(0.1), Vector3(x, seat_y - 0.06, 0), Vector3(0.045, 0.06, 0.46))      # cross rail
		k.box("wood", TIMBER.darkened(0.1), Vector3(x, 0.1, 0), Vector3(0.04, 0.04, 0.4))
		# back post: up from the rear leg, leaning back 10°
		var lean := Basis(Vector3.RIGHT, -0.17)
		k.box("wood", TIMBER.darkened(0.15), Vector3(x, seat_y + 0.25, -0.24), Vector3(0.05, 0.5, 0.045), lean)
	k.box("wood", TIMBER.darkened(0.12), Vector3(0, 0.12, 0), Vector3(1.72, 0.04, 0.04))                   # stretcher
	for i in 2:
		var y := seat_y + 0.22 + i * 0.2
		var z := -0.24 - 0.17 * (y - seat_y)
		k.box("wood", TIMBER.lightened(0.03 * i), Vector3(0, y, z - 0.03), Vector3(l, 0.11, 0.025), Basis(Vector3.RIGHT, -0.17))


## The chai cart: a plank counter on a steel-sheet top, a single-burner stove with its blue hose running down to the
## cylinder, the dented kettle on the ring, a wire carrier of small chai glasses, a steel sugar tin with a spoon, a
## strainer, a stack of paper cups, a cloth over the edge; inside the front, a shelf with milk packets and a biscuit
## jar. Top at `TOP` m.
const TOP := 0.92

static func cart(k: PartKit) -> void:
	var w := 1.0          # along x
	var d := 0.6
	var wood := TIMBER
	# carcass: corner posts, plank front and sides, a shelf
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			k.box("wood", wood.darkened(0.2), Vector3(sx * (w * 0.5 - 0.03), TOP * 0.5, sz * (d * 0.5 - 0.03)), Vector3(0.06, TOP, 0.06))
	for i in 5:
		var y := 0.12 + i * 0.16
		k.box("wood", wood.lightened(0.05 * (i % 2)), Vector3(0, y, d * 0.5 - 0.012), Vector3(w - 0.02, 0.145, 0.022))   # front planks
		for sx in [-1.0, 1.0]:
			k.box("wood", wood.darkened(0.05 * (i % 2)), Vector3(sx * (w * 0.5 - 0.012), y, 0), Vector3(0.022, 0.145, d - 0.02))
	k.box("wood", wood.darkened(0.25), Vector3(0, 0.03, 0), Vector3(w, 0.06, d))
	k.box("wood", wood, Vector3(0, 0.45, -0.05), Vector3(w - 0.08, 0.025, d - 0.18))                        # shelf (open back)
	for i in 4:
		k.box("polymer", Color(0.85, 0.86, 0.9), Vector3(-0.3 + i * 0.09, 0.51, -0.05), Vector3(0.08, 0.1, 0.05))   # milk packets
	k.lathe("plastic_gloss", Color(0.75, 0.8, 0.78), Vector3(0.28, 0.465, -0.05), Vector3.UP,
		PackedVector2Array([Vector2(0.0, 0), Vector2(0.08, 0), Vector2(0.085, 0.16), Vector2(0.07, 0.2), Vector2(0.0, 0.2)]), 12)
	k.lathe("paint", Color(0.85, 0.2, 0.1), Vector3(0.28, 0.665, -0.05), Vector3.UP,
		PackedVector2Array([Vector2(0.0, 0), Vector2(0.075, 0), Vector2(0.075, 0.03), Vector2(0.0, 0.03)]), 12)   # lid
	# top: wood under a dented steel sheet folded over the front edge
	k.box("wood", wood.darkened(0.1), Vector3(0, TOP - 0.02, 0), Vector3(w + 0.04, 0.04, d + 0.04))
	k.box("paint", STEEL.darkened(0.2), Vector3(0, TOP + 0.003, 0), Vector3(w + 0.03, 0.006, d + 0.03))
	k.box("paint", STEEL.darkened(0.3), Vector3(0, TOP - 0.03, d * 0.5 + 0.022), Vector3(w + 0.03, 0.06, 0.004))
	# a cloth hanging over the front edge
	k.box("cloth", Color(0.45, 0.12, 0.1), Vector3(0.32, TOP - 0.12, d * 0.5 + 0.028), Vector3(0.22, 0.26, 0.008), Basis(Vector3.FORWARD, 0.05))
	top_items(k, TOP)


## What stands on the chai counter at height `top`: the stove and its hose, the kettle, the glasses carrier, the
## sugar tin, the strainer, the paper cups (D-1389: also on the hub's chai cart).
static func top_items(k: PartKit, top: float) -> void:
	# stove: a single-burner steel body on rubber feet, a knob, the burner cap, three pan supports
	var sc := Vector3(-0.2, top, -0.05)
	k.box("paint", Color(0.2, 0.2, 0.2), sc + Vector3(0, 0.04, 0), Vector3(0.3, 0.07, 0.3))
	k.box("paint", STEEL, sc + Vector3(0, 0.077, 0), Vector3(0.3, 0.005, 0.3))
	k.cyl("polymer", Color(0.08, 0.08, 0.08), sc + Vector3(0, 0.04, 0.15), sc + Vector3(0, 0.04, 0.175), 0.02, -1.0, 10)
	k.cyl("cast", Color(0.15, 0.14, 0.13), sc + Vector3(0, 0.077, 0), sc + Vector3(0, 0.1, 0), 0.06, 0.055, 14)
	for i in 3:
		var a := TAU * i / 3.0
		var dir := Vector3(cos(a), 0, sin(a))
		k.box("cast", Color(0.12, 0.11, 0.1), sc + dir * 0.1 + Vector3(0, 0.1, 0), Vector3(0.1, 0.025, 0.015), Basis(Vector3.UP, -a))
	# the gas hose: from the stove's back, over the edge, down behind the cart
	k.tube("rubber", Color(0.12, 0.25, 0.6), PackedVector3Array([sc + Vector3(-0.15, 0.04, -0.1), sc + Vector3(-0.25, 0.03, -0.2),
		Vector3(-0.48, top - 0.05, -0.32), Vector3(-0.52, 0.5, -0.36), Vector3(-0.55, 0.1, -0.45)]), 0.008, 6)
	# the kettle: a fat aluminium body darkened by the flame at the bottom, a lid with a knob, a spout, a bail handle
	var kb := sc + Vector3(0, 0.11, 0)
	k.lathe("paint", STEEL, kb, Vector3.UP, PackedVector2Array([Vector2(0.0, 0), Vector2(0.12, 0), Vector2(0.15, 0.06),
		Vector2(0.15, 0.13), Vector2(0.12, 0.2), Vector2(0.07, 0.22), Vector2(0.0, 0.22)]), 18)
	k.lathe("paint_matte", Color(0.1, 0.09, 0.08), kb + Vector3(0, -0.002, 0), Vector3.UP,
		PackedVector2Array([Vector2(0.0, 0), Vector2(0.121, 0), Vector2(0.151, 0.06), Vector2(0.151, 0.075)]), 18, 0.0, false)   # soot
	k.cyl("paint", STEEL.lightened(0.1), kb + Vector3(0, 0.22, 0), kb + Vector3(0, 0.245, 0), 0.075, 0.06, 14)
	k.cyl("polymer", Color(0.08, 0.07, 0.06), kb + Vector3(0, 0.245, 0), kb + Vector3(0, 0.27, 0), 0.015, 0.02, 8)
	k.tube("paint", STEEL, PackedVector3Array([kb + Vector3(0, 0.06, 0.13), kb + Vector3(0, 0.13, 0.2), kb + Vector3(0, 0.2, 0.25)]),
		[0.025, 0.015, 0.011], 8)
	var bail := PackedVector3Array()
	for i in 9:
		var a := PI * i / 8.0
		bail.append(kb + Vector3(cos(a) * 0.13, 0.2 + sin(a) * 0.13, 0))
	k.tube("paint", Color(0.2, 0.19, 0.18), bail, 0.006, 6)
	# a wire carrier of six small glasses (some with the last of the chai)
	var gc := Vector3(0.18, top, 0.12)
	k.box("paint", STEEL.darkened(0.2), gc + Vector3(0, 0.005, 0), Vector3(0.2, 0.01, 0.14))
	k.tube("paint", STEEL.darkened(0.2), PackedVector3Array([gc + Vector3(0, 0.0, 0), gc + Vector3(0, 0.18, 0)]), 0.005, 6)
	k.torus("paint", STEEL.darkened(0.2), gc + Vector3(0, 0.19, 0), Vector3.FORWARD, 0.025, 0.004, 10, 5)
	for i in 6:
		var p := gc + Vector3(-0.065 + (i % 3) * 0.065, 0.01, -0.035 + (i / 3) * 0.07)
		k.lathe("plastic_gloss", Color(0.62, 0.66, 0.62), p, Vector3.UP,
			PackedVector2Array([Vector2(0.0, 0), Vector2(0.022, 0), Vector2(0.028, 0.085), Vector2(0.0, 0.085)]), 8)
		if i % 2 == 0:
			k.cyl("plastic_gloss", Color(0.45, 0.24, 0.1), p + Vector3(0, 0.001, 0), p + Vector3(0, 0.03, 0), 0.0235, 0.025, 8)
	# sugar tin with a spoon, a strainer, paper cups
	var tin := Vector3(0.38, top, -0.12)
	k.cyl("paint", STEEL, tin, tin + Vector3(0, 0.12, 0), 0.06, -1.0, 12)
	k.cyl("paint", Color(0.92, 0.9, 0.85), tin + Vector3(0, 0.11, 0), tin + Vector3(0, 0.115, 0), 0.056, -1.0, 12)
	k.box("paint", STEEL.lightened(0.1), tin + Vector3(0.02, 0.15, 0), Vector3(0.012, 0.1, 0.006), Basis(Vector3.FORWARD, -0.4))
	var st := Vector3(-0.02, top + 0.01, 0.18)
	k.torus("paint", STEEL, st, Vector3.UP, 0.04, 0.004, 12, 5)
	k.cyl("paint_matte", Color(0.3, 0.29, 0.27), st, st + Vector3(0, 0.003, 0), 0.04, -1.0, 12)
	k.box("polymer", Color(0.1, 0.1, 0.1), st + Vector3(-0.1, 0, 0), Vector3(0.12, 0.01, 0.014))
	k.cyl("paint_matte", Color(0.9, 0.88, 0.8), Vector3(-0.42, top, 0.16), Vector3(-0.42, top + 0.16, 0.16), 0.032, 0.036, 10)
