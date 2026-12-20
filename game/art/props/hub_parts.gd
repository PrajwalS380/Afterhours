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


## A street-food pushcart (D-1389), front (+z) to the customers, origin on the ground under the deck's middle: a plank
## deck on a steel frame, two spoked wheels on an axle and a prop leg, push handles at one end, a canopy on four
## poles with a sagging tarp and a name board along the front (the hub's sign sits on it), and on the deck what it
## sells. `id`: "chai" (the chai counter's stove, kettle and glasses), "momos" (a stacked aluminium steamer on a stove, a tray of momos, chutney bowls, plates),
## "kulfi" (a red cloth-wrapped pot with a lid, kulfi on sticks in a stand, a brass bell) or "sugarcane" (a green
## roller crusher with its flywheel and handle, a drip tray, a bundle of cane, a jug and glasses of juice, lemons).
const CART_DECK := 0.85
const CART_TOP := 2.3

static func food_cart(k: PartKit, id: String) -> void:
	var l := 1.6
	var d := 0.8
	var y := CART_DECK
	var frame := Color(0.2, 0.2, 0.21)
	var wood := Color(0.32, 0.21, 0.12)
	var paint: Color = {"chai": Color(0.45, 0.22, 0.06), "momos": Color(0.1, 0.25, 0.45), "kulfi": Color(0.55, 0.1, 0.08), "sugarcane": Color(0.12, 0.35, 0.16)}.get(id, Color(0.3, 0.3, 0.3))
	# deck and its frame, a painted skirt
	k.box("wood", wood, Vector3(0, y - 0.02, 0), Vector3(l, 0.04, d))
	for z in [-d * 0.5, d * 0.5]:
		k.box("paint", frame, Vector3(0, y - 0.07, z), Vector3(l, 0.05, 0.04))
	k.box("paint", paint, Vector3(0, y - 0.2, d * 0.5 + 0.01), Vector3(l - 0.1, 0.22, 0.012))
	k.box("paint", paint.lightened(0.3), Vector3(0, y - 0.11, d * 0.5 + 0.017), Vector3(l - 0.1, 0.02, 0.004))
	# wheels: rim, tyre, spokes, hub, axle
	for s in [-1.0, 1.0]:
		var c := Vector3(0.25, 0.33, s * (d * 0.5 + 0.06))
		k.torus("rubber", Color(0.05, 0.05, 0.05), c, Vector3.BACK, 0.31, 0.025, 28, 6)
		k.torus("paint", Color(0.55, 0.55, 0.53), c, Vector3.BACK, 0.28, 0.01, 24, 4)
		for i in 12:
			var a := TAU * i / 12.0
			k.cyl("paint", Color(0.6, 0.6, 0.58), c, c + Vector3(cos(a), sin(a), 0) * 0.28, 0.003, -1.0, 3, false)
		k.cyl("paint", frame, c - Vector3(0, 0, 0.04), c + Vector3(0, 0, 0.04), 0.035, -1.0, 10)
	k.cyl("paint", frame, Vector3(0.25, 0.33, -d * 0.5 - 0.06), Vector3(0.25, 0.33, d * 0.5 + 0.06), 0.015, -1.0, 6)
	for s in [-1.0, 1.0]:   # axle hangers
		k.box("paint", frame, Vector3(0.25, (0.33 + y) * 0.5, s * d * 0.45), Vector3(0.04, y - 0.33, 0.03))
	k.box("paint", frame, Vector3(-l * 0.5 + 0.12, y * 0.5 - 0.05, 0), Vector3(0.04, y - 0.1, 0.04))   # prop leg
	k.box("rubber", Color(0.05, 0.05, 0.05), Vector3(-l * 0.5 + 0.12, 0.02, 0), Vector3(0.08, 0.04, 0.08))
	for s in [-1.0, 1.0]:   # push handles
		k.tube("paint", frame, PackedVector3Array([Vector3(-l * 0.5, y - 0.07, s * 0.3), Vector3(-l * 0.5 - 0.45, y + 0.05, s * 0.3)]), 0.018, 6)
		k.cyl("rubber", Color(0.08, 0.08, 0.08), Vector3(-l * 0.5 - 0.3, y, s * 0.3), Vector3(-l * 0.5 - 0.47, y + 0.06, s * 0.3), 0.024, -1.0, 8)
	# canopy: four poles, cross bars, a sagging tarp, the name board
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			k.cyl("paint", Color(0.55, 0.55, 0.52), Vector3(sx * (l * 0.5 - 0.04), y, sz * (d * 0.5 - 0.04)),
				Vector3(sx * (l * 0.5 - 0.04), CART_TOP, sz * (d * 0.5 - 0.04)), 0.013, -1.0, 6)
	var rows := []
	for i in 5:
		var t := float(i) / 4.0
		var x := lerpf(-l * 0.5 - 0.1, l * 0.5 + 0.1, t)
		var row := []
		for j in 5:
			var u := float(j) / 4.0
			var z := lerpf(d * 0.5 + 0.2, -d * 0.5 - 0.1, u)
			row.append(Vector3(x, CART_TOP + 0.04 - 0.06 * sin(t * PI) * sin(u * PI) + 0.05 * u, z))
		rows.append(row)
	k.grid("fabric", paint.lightened(0.15), rows, false)
	k.grid("fabric", paint.darkened(0.2), rows, false, true)
	k.box("paint", Color(0.06, 0.06, 0.07), Vector3(0, CART_TOP - 0.15, d * 0.5 + 0.02), Vector3(l, 0.36, 0.025))   # name board
	k.box("paint", paint.lightened(0.4), Vector3(0, CART_TOP - 0.34, d * 0.5 + 0.03), Vector3(l, 0.02, 0.01))
	match id:
		"momos":
			_momo_top(k, y)
		"kulfi":
			_kulfi_top(k, y)
		"sugarcane":
			_cane_top(k, y)
		"chai":
			ChaiParts.top_items(k, y)


static func _momo_top(k: PartKit, y: float) -> void:
	var alu := Color(0.62, 0.62, 0.6)
	var sc := Vector3(-0.35, y, -0.05)
	k.box("paint", Color(0.15, 0.15, 0.15), sc + Vector3(0, 0.05, 0), Vector3(0.38, 0.1, 0.38))   # stove
	k.box("paint", Color(0.12, 0.25, 0.6), sc + Vector3(0, 0.03, -0.25), Vector3(0.02, 0.02, 0.15))   # hose stub
	for i in 3:   # the tiers, each a ring of holes showing as a dark band
		var ty := sc.y + 0.1 + i * 0.12
		k.cyl("paint", alu.darkened(0.05 * i), Vector3(sc.x, ty, sc.z), Vector3(sc.x, ty + 0.12, sc.z), 0.2, 0.2, 20)
		k.torus("paint", alu.lightened(0.1), Vector3(sc.x, ty + 0.12, sc.z), Vector3.UP, 0.205, 0.008, 20, 4)
		for h in 2:
			var a := PI * h
			k.torus("paint", alu.darkened(0.2), Vector3(sc.x + cos(a) * 0.22, ty + 0.06, sc.z + sin(a) * 0.22), Vector3.UP.cross(Vector3(cos(a), 0, sin(a))), 0.025, 0.005, 8, 4)
	k.lathe("paint", alu, Vector3(sc.x, sc.y + 0.46, sc.z), Vector3.UP, PackedVector2Array([Vector2(0.21, 0), Vector2(0.18, 0.06),
		Vector2(0.06, 0.1), Vector2(0.02, 0.11), Vector2(0.03, 0.14), Vector2(0.0, 0.15)]), 20)
	# tray of momos, chutney bowls, a plate stack
	var tr := Vector3(0.2, y, 0.05)
	k.box("paint", alu, tr + Vector3(0, 0.015, 0), Vector3(0.45, 0.03, 0.32))
	for i in 12:
		var p := tr + Vector3(-0.17 + (i % 4) * 0.11, 0.05, -0.1 + (i / 4) * 0.1)
		k.blob("cloth", Color(0.85, 0.82, 0.72), p, Vector3(0.042, 0.03, 0.038), Basis(Vector3.UP, i * 0.7), 0.6, 8, 5)
		k.cyl("cloth", Color(0.8, 0.77, 0.66), p + Vector3(0, 0.02, 0), p + Vector3(0, 0.045, 0), 0.015, 0.004, 6)
	for i in 2:
		var b := Vector3(0.55, y, -0.2 + i * 0.16)
		k.lathe("paint", alu, b, Vector3.UP, PackedVector2Array([Vector2(0.0, 0), Vector2(0.04, 0), Vector2(0.06, 0.05), Vector2(0.0, 0.05)]), 12, 0.0, true)
		k.cyl("paint_matte", Color(0.6, 0.06, 0.03) if i == 0 else Color(0.85, 0.8, 0.7), b + Vector3(0, 0.035, 0), b + Vector3(0, 0.04, 0), 0.052, -1.0, 12)
	k.cyl("polymer", Color(0.9, 0.9, 0.88), Vector3(0.6, y, 0.25), Vector3(0.6, y + 0.12, 0.25), 0.1, -1.0, 16)   # plates


static func _kulfi_top(k: PartKit, y: float) -> void:
	var pc := Vector3(-0.25, y, -0.05)
	k.lathe("cloth", Color(0.62, 0.08, 0.06), pc, Vector3.UP, PackedVector2Array([Vector2(0.0, 0), Vector2(0.22, 0.0),
		Vector2(0.33, 0.18), Vector2(0.34, 0.32), Vector2(0.27, 0.48), Vector2(0.22, 0.52), Vector2(0.0, 0.52)]), 20)
	for r in [0.12, 0.3, 0.44]:   # the cloth's tied folds
		var rr: float = 0.22 + 0.12 * sin(r * PI / 0.52 * 0.9)
		k.torus("cloth", Color(0.5, 0.06, 0.05), pc + Vector3(0, r, 0), Vector3.UP, rr, 0.012, 20, 4)
	k.lathe("paint", Color(0.6, 0.6, 0.58), pc + Vector3(0, 0.52, 0), Vector3.UP, PackedVector2Array([Vector2(0.24, 0),
		Vector2(0.2, 0.05), Vector2(0.04, 0.08), Vector2(0.035, 0.12), Vector2(0.0, 0.13)]), 18)   # lid
	# kulfi on sticks in a holed stand, a bell, a cash tin
	var st := Vector3(0.35, y, 0.05)
	k.box("wood", Color(0.4, 0.28, 0.16), st + Vector3(0, 0.08, 0), Vector3(0.3, 0.16, 0.16))
	for i in 6:
		var p := st + Vector3(-0.1 + (i % 3) * 0.1, 0.16, -0.04 + (i / 3) * 0.08)
		k.cyl("wood", Color(0.75, 0.62, 0.42), p, p + Vector3(0, 0.08, 0), 0.004, -1.0, 4)
		k.lathe("cloth", Color(0.92, 0.82, 0.55), p + Vector3(0, 0.08, 0), Vector3.UP, PackedVector2Array([Vector2(0.0, 0), Vector2(0.018, 0.0),
			Vector2(0.024, 0.08), Vector2(0.018, 0.1), Vector2(0.0, 0.105)]), 8)
	k.lathe("paint", Color(0.7, 0.55, 0.22), Vector3(0.65, y + 0.06, -0.2), Vector3.UP, PackedVector2Array([Vector2(0.06, 0),
		Vector2(0.05, 0.05), Vector2(0.025, 0.09), Vector2(0.0, 0.1)]), 12, 0.0, false)
	k.cyl("paint", Color(0.7, 0.55, 0.22), Vector3(0.65, y, -0.2), Vector3(0.65, y + 0.06, -0.2), 0.008, -1.0, 6)
	k.box("paint", Color(0.5, 0.5, 0.48), Vector3(0.6, y + 0.05, 0.25), Vector3(0.2, 0.1, 0.14))


static func _cane_top(k: PartKit, y: float) -> void:
	var green := Color(0.1, 0.32, 0.15)
	var mc := Vector3(-0.3, y, -0.08)
	# crusher: a cast frame, two rollers seen through the slot, the feed chute, the flywheel and its handle
	k.box("paint", green, mc + Vector3(0, 0.25, 0), Vector3(0.34, 0.5, 0.3))
	k.box("paint", green.darkened(0.3), mc + Vector3(0, 0.03, 0), Vector3(0.44, 0.06, 0.4))
	for dx in [-0.05, 0.05]:
		k.cyl("paint", Color(0.58, 0.58, 0.56), mc + Vector3(dx, 0.3, 0.152), mc + Vector3(dx, 0.3, 0.17), 0.045, -1.0, 12)
	k.box("paint", Color(0.58, 0.58, 0.56), mc + Vector3(0, 0.45, 0.17), Vector3(0.2, 0.08, 0.04), Basis(Vector3.RIGHT, -0.5))
	var fw := mc + Vector3(0, 0.32, -0.2)
	k.torus("paint", Color(0.15, 0.15, 0.15), fw, Vector3.BACK, 0.32, 0.03, 32, 6)
	for i in 6:
		var a := TAU * i / 6.0
		k.box("paint", Color(0.15, 0.15, 0.15), fw + Vector3(cos(a), sin(a), 0) * 0.16, Vector3(0.32, 0.025, 0.02), Basis(Vector3.BACK, a))
	k.cyl("paint", Color(0.2, 0.2, 0.2), fw, fw + Vector3(0, 0, 0.18), 0.04, -1.0, 10)
	k.cyl("paint", Color(0.3, 0.3, 0.3), fw + Vector3(0.28, 0.1, 0), fw + Vector3(0.28, 0.1, -0.15), 0.015, -1.0, 6)
	k.cyl("polymer", Color(0.1, 0.1, 0.1), fw + Vector3(0.28, 0.1, -0.15), fw + Vector3(0.28, 0.1, -0.27), 0.022, -1.0, 8)
	k.box("paint", Color(0.6, 0.6, 0.58), mc + Vector3(0, 0.12, 0.25), Vector3(0.3, 0.02, 0.18))          # drip tray
	k.box("paint", Color(0.35, 0.55, 0.2), mc + Vector3(0, 0.13, 0.25), Vector3(0.26, 0.004, 0.14))       # juice in it
	# a bundle of cane lying along the deck's back edge: long stalks with nodes
	for i in 7:
		var z := -0.3 + (i % 4) * 0.045
		var yy := y + 0.03 + (i / 4) * 0.045
		var a := Vector3(-0.75, yy, z)
		var b := Vector3(0.78, yy + 0.02, z + 0.02)
		var col := Color(0.38, 0.4, 0.15).lerp(Color(0.35, 0.2, 0.15), float(i % 3) / 2.0)
		k.cyl("raw", col, a, b, 0.018, -1.0, 6)
		for n in 7:
			var p := a.lerp(b, (n + 0.5) / 7.0)
			k.torus("raw", col.darkened(0.35), p, b - a, 0.019, 0.004, 8, 3)
	# jug, glasses of juice, lemons
	var j := Vector3(0.3, y, 0.15)
	k.lathe("paint", Color(0.62, 0.62, 0.6), j, Vector3.UP, PackedVector2Array([Vector2(0.0, 0), Vector2(0.07, 0),
		Vector2(0.08, 0.12), Vector2(0.065, 0.2), Vector2(0.07, 0.22), Vector2(0.0, 0.22)]), 14)
	for i in 4:
		var g := Vector3(0.48 + (i % 2) * 0.09, y, 0.1 + (i / 2) * 0.09)
		k.lathe("plastic_gloss", Color(0.55, 0.62, 0.55), g, Vector3.UP, PackedVector2Array([Vector2(0.0, 0), Vector2(0.03, 0),
			Vector2(0.036, 0.12), Vector2(0.0, 0.12)]), 10)
		k.cyl("plastic_gloss", Color(0.42, 0.55, 0.18), g + Vector3(0, 0.002, 0), g + Vector3(0, 0.09, 0), 0.031, 0.034, 10)
	for i in 5:
		k.blob("paint", Color(0.75, 0.75, 0.15), Vector3(0.62 + (i % 3) * 0.05, y + 0.025, -0.2 + (i / 3) * 0.05), Vector3(0.026, 0.024, 0.024), Basis.IDENTITY, 0.6, 8, 5)
