class_name MarketParts
extends RefCounted
## The Market's stalls, part by part (realism pass, D-1233). Each stall stands over the counter box the map already
## collides with (3 m along x, 1.2 m deep, 1.1 m high), so play, cover, bots and the sims are unchanged:
##   • the counter: four square legs, a top of six planks with gaps and nail heads, vertical boards on the front and
##     ends, a low shelf behind with stacked plastic crates (slotted sides) and a jute sack;
##   • the frame: four bamboo poles with their nodes, a top pole along each side and rafters across, tied with rope;
##   • the roof: a tarpaulin sagging between the poles (both faces), with a valance hanging along the front and the
##     corners lashed down to the poles;
##   • the goods: wide woven baskets heaped with produce (a mound and a top layer of single fruits), a pan balance
##     with its weights, a slate price board on a stick, a bunch of bananas (fruit stall) or chilli strings (veg)
##     hanging from the front pole, and a bare bulb on its flex that glows at night.
## Two looks: stall_veg (blue tarp, tomatoes, onions, potatoes, gourds) and stall_fruit (striped canvas, oranges,
## apples, pomegranates, mangoes). Unit frame: origin at the counter's ground centre, +z the customers' side.
## fish_counter (the fish market's six 6 × 2 × 1 m counters): a tiled masonry base with a steel kick plate, a sloped
## steel top with a raised lip and a drain channel, a bed of crushed ice with rows of fish (lofted bodies, dark backs,
## fins and tails, an eye), heaps of prawns, a wooden chopping block with a cleaver, blue tubs, a hanging pan scale
## and a hose coiled on a hook;
## handcart (D-1304, the inner ring of Market Square; 1.9 × 0.95 m, origin at its ground centre, long along x, the
## handles at +x): a plank bed with a rim on steel rails, two spoked cycle wheels on an axle, front legs, handles
## with grips, mounds of produce, and a bare bulb on a pole that glows at night; over it (D-1299) two tube-light battens on chains from the hall's roof, glowing cool
## white (no dynamic light: the hall's ground pieces are already at the phone's 8-lamp limit).

const IDS := ["stall_veg", "stall_fruit", "fish_counter", "handcart"]
const HALF := Vector3(1.5, 1.1, 0.6)          ## the counter the map collides with (half x, full height, half z)
const POST := Vector2(1.72, 1.22)              ## pole positions (x, z)
const ROOF_BACK := 2.78
const ROOF_FRONT := 2.42

const TIMBER := Color(0.2, 0.11, 0.05)          ## part_finish reads vertex colours as linear
const TIMBER_OLD := Color(0.13, 0.085, 0.05)
const BAMBOO := Color(0.38, 0.27, 0.1)
const ROPE := Color(0.36, 0.28, 0.15)
const CRATE := Color(0.02, 0.1, 0.28)
const JUTE := Color(0.3, 0.2, 0.09)
const WICKER := Color(0.36, 0.22, 0.08)
const NAIL := Color(0.25, 0.24, 0.22)

static var _bulb_mat: StandardMaterial3D
static var _tube_mat: StandardMaterial3D


static func build(k: PartKit, id: String) -> void:
	if id == "fish_counter":
		_fish_counter(k)
		return
	if id == "handcart":
		_handcart(k)
		return
	var fruit := id == "stall_fruit"
	_counter(k)
	_frame(k)
	_roof(k, fruit)
	_goods(k, fruit)
	_bulb(k)


## The square-leg counter with its plank top and boarded front.
static func _counter(k: PartKit) -> void:
	var top := HALF.y
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			k.box("wood", TIMBER_OLD, Vector3(sx * (HALF.x - 0.06), (top - 0.04) * 0.5, sz * (HALF.z - 0.06)),
				Vector3(0.07, top - 0.04, 0.07))
	# Rails under the top and near the ground, all round.
	for y: float in [top - 0.09, 0.12]:
		for sz: float in [-1.0, 1.0]:
			k.box("wood", TIMBER_OLD, Vector3(0, y, sz * (HALF.z - 0.06)), Vector3(HALF.x * 2.0 - 0.1, 0.06, 0.05))
		for sx: float in [-1.0, 1.0]:
			k.box("wood", TIMBER_OLD, Vector3(sx * (HALF.x - 0.06), y, 0), Vector3(0.05, 0.06, HALF.z * 2.0 - 0.1))
	# Six planks along x, small gaps, each a slightly different shade and a few millimetres proud or sunk.
	var n := 6
	var pw := (HALF.z * 2.0 + 0.04) / n
	for i in n:
		var z := -HALF.z - 0.02 + pw * (i + 0.5)
		var shade := TIMBER.lightened(0.06 * ((i * 7) % 3)).darkened(0.05 * ((i * 5) % 2))
		k.box("wood", shade, Vector3(0.01 * ((i % 3) - 1), top - 0.017 + 0.002 * (i % 2), z),
			Vector3(HALF.x * 2.0 + 0.04, 0.034, pw - 0.007))
		for sx: float in [-1.0, 1.0]:
			for dz: float in [-0.25, 0.25]:
				k.cyl("metal_dark", NAIL, Vector3(sx * (HALF.x - 0.06), top, z + dz * pw),
					Vector3(sx * (HALF.x - 0.06), top + 0.003, z + dz * pw), 0.006, -1.0, 5)
	# Vertical boards: the customers' side and both ends; the vendor's side stays open over the shelf.
	var bw := 0.142
	var nb := int((HALF.x * 2.0) / bw)
	for i in nb:
		var x := -HALF.x + bw * (i + 0.5)
		var h := top - 0.12 - 0.015 * ((i * 3) % 2)
		var shade := TIMBER.darkened(0.08 + 0.05 * ((i * 11) % 3))
		k.box("wood", shade, Vector3(x, 0.08 + h * 0.5, HALF.z - 0.01), Vector3(bw - 0.008, h, 0.018))
		for y: float in [top - 0.09, 0.12]:
			k.cyl("metal_dark", NAIL, Vector3(x, y, HALF.z), Vector3(x, y, HALF.z + 0.004), 0.006, -1.0, 5)
	for sx: float in [-1.0, 1.0]:
		var nz := int((HALF.z * 2.0) / bw)
		for i in nz:
			var z := -HALF.z + 0.02 + (HALF.z * 2.0 - 0.04) / nz * (i + 0.5)
			k.box("wood", TIMBER.darkened(0.1 + 0.04 * (i % 2)), Vector3(sx * (HALF.x - 0.01), 0.08 + (top - 0.12) * 0.5, z),
				Vector3(0.018, top - 0.12, (HALF.z * 2.0 - 0.04) / nz - 0.008))
	# The shelf behind, a hand off the ground.
	k.box("wood", TIMBER_OLD.lightened(0.05), Vector3(0, 0.18, -0.08), Vector3(HALF.x * 2.0 - 0.14, 0.025, HALF.z * 2.0 - 0.3))
	# Two plastic crates stacked on it, and one beside: slotted sides (dark slots inset in the walls), a rim.
	for c: Vector3 in [Vector3(-0.85, 0.193, -0.12), Vector3(-0.85, 0.473, -0.12), Vector3(-0.2, 0.193, -0.12)]:
		_crate(k, c, CRATE if c.x < -0.5 else Color(0.42, 0.04, 0.02))
	# A jute sack slumped against the right leg, its neck tied.
	k.blob("fabric", JUTE, Vector3(0.75, 0.42, -0.1), Vector3(0.24, 0.24, 0.2), Basis(Vector3.FORWARD, 0.08), 0.6, 12, 8)
	k.cyl("fabric", JUTE.darkened(0.1), Vector3(0.75, 0.64, -0.1), Vector3(0.74, 0.74, -0.1), 0.06, 0.08, 10)
	k.torus("fabric", ROPE.darkened(0.2), Vector3(0.75, 0.67, -0.1), Vector3.UP, 0.062, 0.008, 12, 5)


static func _crate(k: PartKit, base: Vector3, col: Color) -> void:
	var s := Vector3(0.5, 0.27, 0.36)
	var c := base + Vector3(0, s.y * 0.5, 0)
	k.box("polymer", col, c, s)
	k.box("polymer", col.lightened(0.08), c + Vector3(0, s.y * 0.5 - 0.012, 0), s + Vector3(0.016, 0.024, 0.016))  # rim
	var dark := col.darkened(0.7)
	for i in 5:                                        # slots on the long sides
		var x := -0.18 + 0.09 * i
		for sz: float in [-1.0, 1.0]:
			k.box("polymer", dark, c + Vector3(x, -0.01, sz * (s.z * 0.5 + 0.001)), Vector3(0.05, 0.15, 0.004))
	for i in 3:                                        # and the ends, with a hand hole above
		var z := -0.1 + 0.1 * i
		for sx: float in [-1.0, 1.0]:
			k.box("polymer", dark, c + Vector3(sx * (s.x * 0.5 + 0.001), -0.02, z), Vector3(0.004, 0.13, 0.05))
	for sx: float in [-1.0, 1.0]:
		k.box("polymer", dark, c + Vector3(sx * (s.x * 0.5 + 0.001), 0.085, 0), Vector3(0.004, 0.035, 0.14))


## Four bamboo poles with nodes, a top pole along front and back, three rafters, rope lashings at every joint.
static func _frame(k: PartKit) -> void:
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var top := (ROOF_FRONT if sz > 0.0 else ROOF_BACK) + 0.08
			var p := Vector3(sx * POST.x, 0, sz * POST.y)
			k.cyl("wood", BAMBOO.darkened(0.05 * (1.0 + sx * sz)), p, p + Vector3(0.01 * sx, top, 0), 0.032, 0.028, 9)
			var y := 0.35
			while y < top - 0.1:
				k.torus("wood", BAMBOO.darkened(0.25), p + Vector3(0.01 * sx * y / top, y, 0), Vector3.UP, 0.031, 0.005, 10, 4)
				y += 0.42 + 0.03 * sx
			k.cyl("rubber", Color(0.12, 0.11, 0.1), p, p + Vector3(0, 0.06, 0), 0.045, 0.04, 9)   # set in a tyre-rubber shoe
	for sz: float in [-1.0, 1.0]:
		var y := (ROOF_FRONT if sz > 0.0 else ROOF_BACK) - 0.02
		k.cyl("wood", BAMBOO, Vector3(-POST.x - 0.12, y, sz * POST.y), Vector3(POST.x + 0.12, y, sz * POST.y), 0.026, -1.0, 9)
		for sx: float in [-1.0, 1.0]:
			_lash(k, Vector3(sx * POST.x, y, sz * POST.y), Vector3.RIGHT)
	for x: float in [-POST.x + 0.02, 0.0, POST.x - 0.02]:
		var a := Vector3(x, ROOF_BACK + 0.03, -POST.y - 0.1)
		var b := Vector3(x, ROOF_FRONT + 0.03, POST.y + 0.1)
		k.cyl("wood", BAMBOO.lightened(0.05), a, b, 0.02, -1.0, 8)
	# A cross-tie low across the back so the frame does not rack.
	k.cyl("wood", BAMBOO.darkened(0.1), Vector3(-POST.x, 0.55, -POST.y), Vector3(POST.x, 1.45, -POST.y), 0.018, -1.0, 7)


## A few turns of rope round a joint.
static func _lash(k: PartKit, c: Vector3, along: Vector3) -> void:
	for i in 3:
		k.torus("fabric", ROPE, c + along * (i - 1) * 0.014, along, 0.033, 0.006, 10, 4)


static var _cloth_mat: ShaderMaterial


## The roof cloth's material: the shared finish shader with the wind on (D-1257), tied at the poles.
static func cloth_material() -> ShaderMaterial:
	if _cloth_mat == null:
		_cloth_mat = (PartKit.shared("solid") as ShaderMaterial).duplicate()
		_cloth_mat.set_shader_parameter("sway", 0.035)
		_cloth_mat.set_shader_parameter("sway_box", Vector4(POST.x + 0.12, POST.y + 0.14, POST.y + 0.14, ROOF_FRONT + 0.05))
	return _cloth_mat


## The sagging roof sheet (top and underside), its valance along the front, and corner ties.
static func _roof(k: PartKit, fruit: bool) -> void:
	k.custom_mats["cloth"] = cloth_material()
	var col := Color(0.72, 0.2, 0.025) if fruit else Color(0.015, 0.075, 0.32)
	var under := col.darkened(0.35)
	var nx := 12
	var nz := 8
	var top_rows := []
	var low_rows := []
	for j in nz + 1:
		var tz := float(j) / nz
		var z := lerpf(-POST.y - 0.14, POST.y + 0.14, tz)
		var row := []
		var low := []
		for i in nx + 1:
			var tx := float(i) / nx
			var x := lerpf(-POST.x - 0.12, POST.x + 0.12, tx)
			var y := lerpf(ROOF_BACK, ROOF_FRONT, tz) + 0.06
			# Sag between the rafters (x) and between the top poles (z); a ripple so it reads as cloth.
			var bay := absf(sin(tx * PI * 2.0))
			y -= 0.07 * sin(tz * PI) * (0.35 + 0.65 * bay) + 0.008 * sin(tx * 31.0 + tz * 17.0)
			row.append(Vector3(x, y, z))
			low.append(Vector3(x, y - 0.004, z))
		top_rows.append(row)
		low_rows.append(low)
	k.grid("cloth", col, top_rows, false, false, func(_p: Vector3) -> Vector3: return Vector3.UP)
	k.grid("cloth", under, low_rows, false, false, func(_p: Vector3) -> Vector3: return Vector3.DOWN)
	if fruit:   # stripes on the canvas: lighter bands laid just over the top face
		for i in 5:
			var x0 := -POST.x - 0.12 + (POST.x * 2.0 + 0.24) * (i * 2 + 1) / 11.0
			var x1 := x0 + (POST.x * 2.0 + 0.24) / 11.0
			var band := []
			for row: Array in top_rows:
				var r := []
				for tx in 3:
					var x := lerpf(x0, x1, tx / 2.0)
					r.append(_on_sheet(row, x) + Vector3(0, 0.003, 0))
				band.append(r)
			k.grid("cloth", Color(0.8, 0.7, 0.48), band, false, false, func(_p: Vector3) -> Vector3: return Vector3.UP)
	# The valance: a strip hanging from the front edge with a scalloped hem, both faces.
	var front: Array = top_rows[nz]
	var hem := 0.2
	var outer := []
	var inner := []
	for i in nx * 3 + 1:
		var x := lerpf(-POST.x - 0.12, POST.x + 0.12, float(i) / (nx * 3))
		var e := _on_sheet(front, x)
		var drop := hem - 0.045 * (1.0 - absf(sin(float(i) / 3.0 * PI)))
		outer.append([e + Vector3(0, 0, 0.004), e + Vector3(0, -drop, 0.012)])
		inner.append([e + Vector3(0, 0, -0.0), e + Vector3(0, -drop, 0.008)])
	var r0 := []
	var r1 := []
	var q0 := []
	var q1 := []
	for p: Array in outer:
		r0.append(p[0])
		r1.append(p[1])
	for p: Array in inner:
		q0.append(p[0])
		q1.append(p[1])
	var vcol := Color(0.8, 0.7, 0.48) if fruit else Color(0.5, 0.03, 0.02)
	k.grid("cloth", vcol, [r0, r1], false, false, func(_p: Vector3) -> Vector3: return Vector3.BACK)
	k.grid("cloth", vcol.darkened(0.3), [q0, q1], false, false, func(_p: Vector3) -> Vector3: return Vector3.FORWARD)
	# Eyelets on the valance and rope ties from each roof corner down to its pole.
	for i in 7:
		var x := lerpf(-POST.x, POST.x, i / 6.0)
		k.torus("cloth", Color(0.7, 0.68, 0.6), _on_sheet(front, x) + Vector3(0, -0.03, 0.014), Vector3.BACK, 0.009, 0.0025, 8, 4)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var corner := Vector3(sx * (POST.x + 0.1), (ROOF_FRONT if sz > 0.0 else ROOF_BACK) + 0.04, sz * (POST.y + 0.12))
			var pole := Vector3(sx * POST.x, (ROOF_FRONT if sz > 0.0 else ROOF_BACK) - 0.35, sz * POST.y)
			var mid := (corner + pole) * 0.5 + Vector3(0, -0.02, 0)
			k.tube("fabric", ROPE, PackedVector3Array([corner, mid, pole]), 0.005, 5, false)


## The point on a sheet row at x (rows run along x from left to right).
static func _on_sheet(row: Array, x: float) -> Vector3:
	for i in row.size() - 1:
		var a: Vector3 = row[i]
		var b: Vector3 = row[i + 1]
		if x <= b.x or i == row.size() - 2:
			return a.lerp(b, clampf((x - a.x) / maxf(b.x - a.x, 1e-4), 0.0, 1.0))
	return row[0]


## Baskets of produce, the pan balance, the price board, and what hangs from the front pole.
static func _goods(k: PartKit, fruit: bool) -> void:
	var top := HALF.y
	var kinds: Array = [
		[Color(0.72, 0.62, 0.12), 0.046, 1.0], [Color(0.78, 0.12, 0.08), 0.038, 1.0],
		[Color(0.55, 0.08, 0.12), 0.044, 1.0], [Color(0.85, 0.55, 0.1), 0.05, 1.25]] if fruit else [
		[Color(0.75, 0.1, 0.06), 0.034, 1.0], [Color(0.5, 0.22, 0.25), 0.038, 0.9],
		[Color(0.6, 0.46, 0.28), 0.04, 0.8], [Color(0.3, 0.45, 0.15), 0.032, 2.6]]
	var at: Array[Vector3] = [Vector3(-1.08, top, 0.12), Vector3(-0.36, top, 0.16), Vector3(0.36, top, 0.12), Vector3(1.08, top, 0.16)]
	var rng := RandomNumberGenerator.new()
	rng.seed = 77 if fruit else 41
	for i in at.size():
		var c: Vector3 = at[i]
		var kind: Array = kinds[i]
		_basket(k, c, 0.3, 0.1)
		var col: Color = kind[0]
		var r: float = kind[1]
		var stretch: float = kind[2]
		# The heap: a low mound of the same produce, then single pieces on top of it in two rings and a crown.
		k.blob("polymer", col.darkened(0.25), c + Vector3(0, 0.1, 0), Vector3(0.25, 0.1, 0.25), Basis.IDENTITY, 0.8, 12, 6)
		for ring in 3:
			var rad := [0.2, 0.12, 0.0][ring] as float
			var count := [10, 6, 1][ring] as int
			var h := 0.1 + [0.045, 0.11, 0.155][ring] as float
			for j in count:
				var ang := TAU * j / count + ring * 0.4 + rng.randf() * 0.3
				var p := c + Vector3(cos(ang) * rad, h + rng.randf_range(-0.008, 0.008), sin(ang) * rad)
				var shade := col.lightened(rng.randf_range(-0.08, 0.12))
				var b := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.4, 0.4))
				k.blob("plastic_gloss" if not (fruit and i == 3) else "polymer", shade, p,
					Vector3(r, r * (0.92 if stretch <= 1.0 else 0.9), r * stretch), b, 0.9 if stretch <= 1.0 else 0.75, 8, 6)
				if fruit and i == 1:     # apple stalks
					k.cyl("wood", Color(0.3, 0.2, 0.1), p + Vector3(0, r * 0.85, 0), p + Vector3(0.004, r * 1.2, 0), 0.0025, -1.0, 4, false)
				elif fruit and i == 2:   # pomegranate crowns
					k.cyl("polymer", shade.darkened(0.3), p + Vector3(0, r * 0.8, 0), p + Vector3(0, r * 1.15, 0), 0.012, 0.016, 6)
				elif not fruit and i == 0:   # tomato calyx
					k.blob("polymer", Color(0.18, 0.35, 0.1), p + Vector3(0, r * 0.92, 0), Vector3(r * 0.45, 0.004, r * 0.45),
						Basis.IDENTITY, 0.5, 6, 3)
	# The pan balance at the customers' edge: base, pillar, beam, two hanging pans and a few weights.
	var s := Vector3(0.0, top, 0.45)
	k.box("metal_dark", Color(0.2, 0.21, 0.2), s + Vector3(0, 0.012, 0), Vector3(0.3, 0.024, 0.09))
	k.cyl("metal", Color(0.55, 0.5, 0.38), s + Vector3(0, 0.024, 0), s + Vector3(0, 0.34, 0), 0.01, 0.008, 8)
	k.box("metal", Color(0.55, 0.5, 0.38), s + Vector3(0, 0.345, 0), Vector3(0.42, 0.012, 0.012))
	k.cyl("metal_bright", Color(0.8, 0.78, 0.7), s + Vector3(0, 0.35, 0), s + Vector3(0, 0.4, 0), 0.004, 0.0015, 5)   # needle
	for sx: float in [-1.0, 1.0]:
		var hook := s + Vector3(sx * 0.2, 0.345, 0)
		var pan := s + Vector3(sx * 0.2, 0.1, 0)
		for a in 3:
			var ang := TAU * a / 3.0
			k.cyl("metal_dark", Color(0.3, 0.3, 0.28), hook, pan + Vector3(cos(ang) * 0.085, 0.02, sin(ang) * 0.085), 0.0015, -1.0, 4, false)
		k.lathe("metal", Color(0.62, 0.6, 0.55), pan, Vector3.UP,
			PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.06, 0.004), Vector2(0.09, 0.022), Vector2(0.092, 0.026)]), 16)
	for j in 3:   # stacked iron weights beside it
		var w := s + Vector3(0.3, 0.0, -0.04)
		k.lathe("metal_dark", Color(0.18, 0.18, 0.17), w + Vector3(0, j * 0.03, 0), Vector3.UP,
			PackedVector2Array([Vector2(0.03 - j * 0.006, 0.0), Vector2(0.03 - j * 0.006, 0.026), Vector2(0.008, 0.03)]), 10)
	# A slate on a stick pushed into the second basket, chalk strokes for the price.
	var st: Vector3 = at[1] + Vector3(0.18, 0.0, 0.1)
	k.cyl("wood", Color(0.5, 0.38, 0.22), st + Vector3(0, 0.08, 0), st + Vector3(0, 0.36, 0), 0.005, -1.0, 5)
	k.box("wood", Color(0.35, 0.25, 0.15), st + Vector3(0, 0.4, 0), Vector3(0.2, 0.13, 0.012))
	k.box("paint_matte", Color(0.08, 0.09, 0.09), st + Vector3(0, 0.4, 0.007), Vector3(0.18, 0.11, 0.003))
	for j in 3:
		k.box("paint_matte", Color(0.85, 0.85, 0.82), st + Vector3(-0.05 + j * 0.035, 0.42, 0.0092),
			Vector3(0.018, 0.04, 0.001), Basis(Vector3.BACK, 0.2 * (j - 1)))
	k.box("paint_matte", Color(0.85, 0.85, 0.82), st + Vector3(0, 0.37, 0.0092), Vector3(0.12, 0.006, 0.001))
	# Hanging from the front top pole.
	var bar := ROOF_FRONT - 0.02
	if fruit:
		_bananas(k, Vector3(-0.9, bar, POST.y))
		_bananas(k, Vector3(0.95, bar, POST.y))
	else:
		for x: float in [-1.1, -0.95, 1.0]:
			_chilli_string(k, Vector3(x, bar, POST.y), rng)


static func _basket(k: PartKit, c: Vector3, r: float, h: float) -> void:
	k.lathe("wood", WICKER, c, Vector3.UP, PackedVector2Array([
		Vector2(0.0, 0.0), Vector2(r * 0.7, 0.0), Vector2(r * 0.92, h * 0.5), Vector2(r, h), Vector2(r * 0.97, h + 0.012),
		Vector2(r * 0.88, h + 0.004)]), 18, 0.0, false)
	for j in 3:   # woven bands
		k.torus("wood", WICKER.darkened(0.2 + 0.1 * (j % 2)), c + Vector3(0, h * (0.3 + j * 0.3), 0), Vector3.UP,
			r * (0.79 + 0.065 * (j + 1)), 0.005, 18, 4)
	k.torus("wood", WICKER.darkened(0.15), c + Vector3(0, h + 0.008, 0), Vector3.UP, r * 0.985, 0.01, 18, 5)   # rim


## A bunch of bananas hanging on a cord from the pole: a crown stalk and three hands of curved fingers.
static func _bananas(k: PartKit, hook: Vector3) -> void:
	var top := hook + Vector3(0, -0.28, 0.02)
	k.cyl("fabric", ROPE, hook, top, 0.004, -1.0, 5, false)
	k.cyl("wood", Color(0.35, 0.3, 0.15), top, top + Vector3(0, -0.42, 0), 0.018, 0.014, 7)
	for hand in 3:
		var y := -0.1 - hand * 0.12
		var n := 7 - hand
		for f in n:
			var ang := -1.2 + 2.4 * f / (n - 1) + hand * 0.4
			var d := Vector3(cos(ang + PI * 0.5) * 0.4, 0, sin(ang + PI * 0.5))
			var root := top + Vector3(0, y, 0) + d * 0.02
			var path := PackedVector3Array()
			for t in 5:
				var u := t / 4.0
				path.append(root + d * (0.03 + 0.12 * u) + Vector3(0, 0.02 * u + 0.08 * u * u, 0))
			k.tube("polymer", Color(0.85, 0.72, 0.12).darkened(0.08 * hand), path,
				PackedFloat32Array([0.008, 0.016, 0.018, 0.015, 0.006]), 6, true)


## A string of dried chillies and a lemon at its foot (to ward off the evil eye), on a cord from the pole.
static func _chilli_string(k: PartKit, hook: Vector3, rng: RandomNumberGenerator) -> void:
	var drop := 0.34 + rng.randf() * 0.08
	k.cyl("fabric", Color(0.9, 0.88, 0.8), hook, hook + Vector3(0, -drop, 0), 0.0015, -1.0, 4, false)
	for i in 6:
		var y := -0.06 - i * (drop - 0.08) / 6.0
		var ang := i * 2.1
		var tip := Vector3(cos(ang) * 0.045, -0.025, sin(ang) * 0.045)
		k.tube("polymer", Color(0.6, 0.06, 0.04) if i > 0 else Color(0.25, 0.5, 0.12), PackedVector3Array([
			hook + Vector3(0, y, 0), hook + Vector3(0, y, 0) + tip * 0.5, hook + Vector3(0, y, 0) + tip]),
			PackedFloat32Array([0.006, 0.007, 0.002]), 5, true)
	k.blob("plastic_gloss", Color(0.85, 0.8, 0.15), hook + Vector3(0, -drop - 0.02, 0), Vector3(0.022, 0.028, 0.022),
		Basis.IDENTITY, 0.85, 8, 6)


## Where a stall's bulb hangs, in the stall's frame (the map lights it there, D-1482).
static func bulb_point() -> Vector3:
	return Vector3(0.0, lerpf(ROOF_BACK, ROOF_FRONT, 0.38) + 0.02 - 0.42, -0.25)


## A bare bulb on its flex from the middle rafter, over the vendor's side.
static func _bulb(k: PartKit) -> void:
	var hold := bulb_point()
	var hook := hold + Vector3(0, 0.42, 0)
	k.cyl("rubber", Color(0.08, 0.08, 0.08), hook, hold, 0.0035, -1.0, 5, false)
	_bulb_at(k, hold)


const TILE := Color(0.42, 0.45, 0.44)
const GROUT := Color(0.22, 0.23, 0.22)
const STEEL := Color(0.5, 0.52, 0.54)
const ICE := Color(0.3, 0.36, 0.4)


static func _fish_counter(k: PartKit) -> void:
	var hx := 3.0
	var hz := 1.0
	var top := 1.0
	# Masonry base: tiled faces (tiles as slightly proud squares over the grout), a steel kick plate at the foot.
	k.box("paint_matte", GROUT, Vector3(0, (top - 0.06) * 0.5, 0), Vector3(hx * 2.0 - 0.02, top - 0.06, hz * 2.0 - 0.02))
	var t := 0.15
	for face: Vector3 in [Vector3(0, 0, 1), Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(-1, 0, 0)]:
		var along := Vector3(1, 0, 0) if face.x == 0.0 else Vector3(0, 0, 1)
		var half := hx if face.x == 0.0 else hz
		var n := int(round(half * 2.0 / t))
		for i in n:
			for j in range(1, 6):
				var y := 0.12 + (j - 0.5) * t
				var c := face * ((hz if face.x == 0.0 else hx) - 0.005) + along * (-half + (i + 0.5) * (half * 2.0 / n)) + Vector3(0, y, 0)
				var shade := TILE.darkened(0.04 * ((i * 3 + j * 5) % 3)).lerp(Color(0.38, 0.4, 0.36), 0.25 * float((i + j * 7) % 11 == 0))
				var size := along * (half * 2.0 / n - 0.008) + Vector3(0, t - 0.008, 0) + face.abs() * 0.008
				k.box("plastic_gloss", shade, c, size)
		k.box("metal", STEEL.darkened(0.2), face * ((hz if face.x == 0.0 else hx) + 0.002) + Vector3(0, 0.06, 0),
			along * (half * 2.0) + Vector3(0, 0.12, 0) + face.abs() * 0.006)
	# Sloped steel top: a slab, a raised lip on three sides, a drain channel along the customers' edge.
	var slope := Basis(Vector3.RIGHT, 0.05)
	k.box("metal", STEEL, Vector3(0, top - 0.03, 0), Vector3(hx * 2.0 + 0.06, 0.04, hz * 2.0 + 0.06), slope)
	for sx: float in [-1.0, 1.0]:
		k.box("metal", STEEL.lightened(0.1), Vector3(sx * (hx + 0.02), top + 0.03, 0), Vector3(0.025, 0.08, hz * 2.0 + 0.06), slope)
	k.box("metal", STEEL.lightened(0.1), Vector3(0, top + 0.04, -hz - 0.02), Vector3(hx * 2.0 + 0.06, 0.09, 0.025))
	k.box("metal_dark", STEEL.darkened(0.5), Vector3(0, top - 0.05, hz - 0.03), Vector3(hx * 2.0, 0.015, 0.05))
	# The ice bed: a long low heap, lumpy on top.
	k.box("plastic_gloss", ICE.darkened(0.1), Vector3(0, top + 0.01, -0.08), Vector3(hx * 2.0 - 0.1, 0.04, hz * 2.0 - 0.22), slope)
	var lumps := RandomNumberGenerator.new()
	lumps.seed = 66
	for i in 90:                                       # crushed-ice lumps scattered over the bed
		var p := Vector3(lumps.randf_range(-hx + 0.1, hx - 0.1), 0.0, lumps.randf_range(-hz + 0.15, hz - 0.15))
		p.y = top + 0.03 - p.z * 0.05
		k.blob("plastic_gloss", ICE.lightened(lumps.randf_range(0.0, 0.25)), p, Vector3(0.03, 0.012, 0.03) * lumps.randf_range(0.7, 1.6),
			Basis(Vector3.UP, lumps.randf() * TAU), 0.5, 6, 3)
	# Rows of fish on the ice, laid head to the customers, each a little turned.
	var rng := RandomNumberGenerator.new()
	rng.seed = 2207
	var kinds := [[0.42, 0.09, Color(0.62, 0.64, 0.66), Color(0.08, 0.1, 0.13)],       # pomfret-like: silver, deep
		[0.5, 0.06, Color(0.45, 0.48, 0.42), Color(0.04, 0.08, 0.06)],                    # mackerel-like: dark back
		[0.38, 0.055, Color(0.6, 0.16, 0.1), Color(0.25, 0.03, 0.02)]]                    # red snapper-like
	for row in 3:
		var kind: Array = kinds[row]
		var z := -0.55 + row * 0.5
		var x := -hx + 0.35
		while x < hx - 0.35:
			if row == 1 and absf(x) < 0.6:           # leave room for the prawns in the middle
				x += 1.2
				continue
			var y := top + 0.05 - z * 0.05
			_fish(k, Vector3(x, y, z), rng.randf_range(-0.25, 0.25) + PI * 0.5, kind, rng)
			x += (kind[1] as float) * 2.2 + 0.03
	for side: float in [-1.0, 1.0]:                      # heaps of prawns
		var c := Vector3(side * 0.3, top + 0.06, -0.18)
		for i in 26:
			var a := rng.randf() * TAU
			var r := sqrt(rng.randf()) * 0.22
			var p := c + Vector3(cos(a) * r, 0.03 * (1.0 - r / 0.22) + rng.randf() * 0.02, sin(a) * r)
			_prawn(k, p, rng.randf() * TAU)
	# The chopping block at the vendor's corner, a cleaver bitten into it.
	var cb := Vector3(hx - 0.45, top, -hz + 0.35)
	k.lathe("wood", Color(0.3, 0.17, 0.08), cb, Vector3.UP, PackedVector2Array([
		Vector2(0.0, 0.0), Vector2(0.2, 0.0), Vector2(0.21, 0.08), Vector2(0.2, 0.15), Vector2(0.0, 0.15)]), 16)
	k.annulus("wood", Color(0.42, 0.26, 0.12), cb + Vector3(0, 0.151, 0), Vector3.UP, 0.05, 0.12, 0.001, 20)   # rings
	var blade := cb + Vector3(0.02, 0.2, 0)
	k.plate("metal_bright", Color(0.62, 0.63, 0.64), blade, Vector3(1, 0, 0), Vector3(0, 1, 0), PackedVector2Array([
		Vector2(-0.1, -0.06), Vector2(0.1, -0.06), Vector2(0.1, 0.05), Vector2(-0.07, 0.05)]), 0.004)
	k.cyl("wood", Color(0.1, 0.06, 0.04), blade + Vector3(-0.08, 0.04, 0), blade + Vector3(-0.22, 0.07, 0), 0.014, 0.016, 8)
	# Blue tubs on the floor behind, one with water.
	for i in 3:
		var tc := Vector3(-2.3 + i * 0.55, 0.0, -hz - 0.45)
		k.lathe("polymer", Color(0.02, 0.12, 0.42), tc, Vector3.UP, PackedVector2Array([
			Vector2(0.0, 0.0), Vector2(0.2, 0.0), Vector2(0.24, 0.3), Vector2(0.255, 0.31), Vector2(0.235, 0.31)]), 16, 0.0, false)
		if i == 1:
			k.cyl("plastic_gloss", Color(0.05, 0.08, 0.09), tc + Vector3(0, 0.24, 0), tc + Vector3(0, 0.245, 0), 0.225, -1.0, 16)
	# A hanging pan scale on a chain from a hook arm, a coiled hose.
	var arm := Vector3(-hx + 0.4, top + 1.05, -hz + 0.1)
	k.cyl("metal_dark", STEEL.darkened(0.4), Vector3(-hx + 0.4, top - 0.02, -hz + 0.05), arm, 0.015, -1.0, 8)
	k.cyl("metal_dark", STEEL.darkened(0.4), arm, arm + Vector3(0, 0, 0.45), 0.012, -1.0, 8)
	var hook := arm + Vector3(0, -0.02, 0.42)
	k.cyl("metal", Color(0.55, 0.5, 0.4), hook, hook + Vector3(0, -0.12, 0), 0.004, -1.0, 4)
	k.box("paint", Color(0.7, 0.68, 0.6), hook + Vector3(0, -0.2, 0), Vector3(0.1, 0.16, 0.04))
	k.cyl("plastic_gloss", Color(0.9, 0.9, 0.88), hook + Vector3(0, -0.2, 0.021), hook + Vector3(0, -0.2, 0.024), 0.04, -1.0, 16)
	for a in 3:
		var ang := TAU * a / 3.0
		k.cyl("metal_dark", STEEL, hook + Vector3(0, -0.28, 0), hook + Vector3(cos(ang) * 0.13, -0.52, sin(ang) * 0.13), 0.0015, -1.0, 4, false)
	k.lathe("metal", STEEL.lightened(0.1), hook + Vector3(0, -0.56, 0), Vector3.UP, PackedVector2Array([
		Vector2(0.0, 0.0), Vector2(0.1, 0.005), Vector2(0.15, 0.04), Vector2(0.152, 0.045)]), 16)
	_tube_lights(k, hx)
	var hose := Vector3(hx + 0.012, 0.55, -0.6)
	for turn in 3:
		k.torus("rubber", Color(0.12, 0.3, 0.1), hose + Vector3(0.025 * turn, -0.01 * turn, 0), Vector3.RIGHT, 0.16 - 0.01 * turn, 0.011, 16, 5)


## Two tube-light battens hung on chains from the roof (its underside at 2.97 m) over the counter: a white steel
## reflector, the glowing tube under it, end caps, and the flex running up one chain.
static func _tube_lights(k: PartKit, hx: float) -> void:
	if _tube_mat == null:
		_tube_mat = StandardMaterial3D.new()
		_tube_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_tube_mat.albedo_color = Color(0.85, 0.95, 1.0)
		_tube_mat.emission_enabled = true
		_tube_mat.emission = Color(0.8, 0.92, 1.0)
		_tube_mat.emission_energy_multiplier = 4.0
	k.custom_mats["tube"] = _tube_mat
	var roof := 2.97
	var y := 2.3
	for sx: float in [-1.0, 1.0]:
		var c := Vector3(sx * hx * 0.5, y, 0.05)
		k.box("paint", Color(0.7, 0.7, 0.68), c + Vector3(0, 0.03, 0), Vector3(1.26, 0.035, 0.11))                 # reflector
		for e: float in [-1.0, 1.0]:
			k.box("paint", Color(0.6, 0.6, 0.58), c + Vector3(e * 0.62, 0.0, 0), Vector3(0.03, 0.06, 0.09))       # end caps
		k.cyl("tube", Color.WHITE, c + Vector3(-0.6, -0.012, 0), c + Vector3(0.6, -0.012, 0), 0.0135, -1.0, 8, true)
		for e: float in [-1.0, 1.0]:                                                                              # chains
			var top := c + Vector3(e * 0.5, roof - y, 0)
			var bot := c + Vector3(e * 0.5, 0.05, 0)
			k.cyl("metal_dark", Color(0.25, 0.25, 0.26), top, bot, 0.004, -1.0, 4, false)
		k.cyl("rubber", Color(0.9, 0.9, 0.88), c + Vector3(0.47, roof - y, 0.012), c + Vector3(0.47, 0.05, 0.012), 0.003, -1.0, 4, false)


## A street vendor's handcart (thela).
static func _handcart(k: PartKit) -> void:
	var bed := 0.78
	var hx := 0.85
	var hz := 0.42
	var steel := Color(0.12, 0.13, 0.12)
	# the bed: planks along x with gaps, a rim round it, steel rails and cross members under it
	for i in 6:
		var z := -hz + 0.07 + i * (2.0 * hz - 0.14) / 5.0
		k.box("wood", TIMBER.lerp(TIMBER_OLD, 0.5 * float(i % 3 == 1)), Vector3(0, bed, z), Vector3(2.0 * hx, 0.035, 0.13))
	for sz: float in [-1.0, 1.0]:
		k.box("wood", TIMBER_OLD, Vector3(0, bed + 0.05, sz * (hz + 0.01)), Vector3(2.0 * hx + 0.04, 0.07, 0.025))
		k.box("metal_dark", steel, Vector3(0, bed - 0.04, sz * (hz - 0.04)), Vector3(2.0 * hx + 0.1, 0.04, 0.04))
	for sx: float in [-1.0, 1.0]:
		k.box("wood", TIMBER_OLD, Vector3(sx * (hx + 0.01), bed + 0.05, 0), Vector3(0.025, 0.07, 2.0 * hz + 0.04))
	for x: float in [-0.6, 0.0, 0.55]:
		k.box("metal_dark", steel, Vector3(x, bed - 0.04, 0), Vector3(0.035, 0.035, 2.0 * hz - 0.04))
	# axle and two spoked wheels outside the bed (cycle wheels: tyre, rim, hub, spokes)
	var wx := 0.12
	var wr := 0.33
	k.cyl("metal_dark", steel, Vector3(wx, wr, -hz - 0.08), Vector3(wx, wr, hz + 0.08), 0.015, -1.0, 8)
	for sz: float in [-1.0, 1.0]:
		var c := Vector3(wx, wr, sz * (hz + 0.06))
		k.cyl("metal_dark", steel, c + Vector3(0, 0, -sz * 0.06), Vector3(wx, bed - 0.06, sz * (hz - 0.04)), 0.014, -1.0, 6)   # strut
		k.torus("rubber", Color(0.03, 0.03, 0.03), c, Vector3(0, 0, 1), wr - 0.02, 0.022, 28, 8)
		k.torus("metal", Color(0.45, 0.46, 0.47), c, Vector3(0, 0, 1), wr - 0.05, 0.01, 28, 5)
		k.cyl("metal", Color(0.4, 0.4, 0.42), c + Vector3(0, 0, -0.03), c + Vector3(0, 0, 0.03), 0.03, -1.0, 10)
		k.fine = true
		for j in 18:
			var a := TAU * j / 18.0
			var rim := c + Vector3(cos(a) * (wr - 0.055), sin(a) * (wr - 0.055), (0.012 if j % 2 == 0 else -0.012))
			k.cyl("metal", Color(0.55, 0.55, 0.56), c + Vector3(0, 0, (0.025 if j % 2 == 0 else -0.025)), rim, 0.0018, -1.0, 3, false)
		k.fine = false
	# front legs to the ground, handles out at the back with rubber grips
	for sz: float in [-1.0, 1.0]:
		k.cyl("metal_dark", steel, Vector3(-hx + 0.08, bed - 0.05, sz * (hz - 0.06)), Vector3(-hx + 0.04, 0.0, sz * (hz - 0.02)), 0.016, -1.0, 6)
		k.box("rubber", Color(0.04, 0.04, 0.04), Vector3(-hx + 0.04, 0.01, sz * (hz - 0.02)), Vector3(0.05, 0.02, 0.05))
		k.cyl("metal_dark", steel, Vector3(hx - 0.1, bed - 0.04, sz * (hz - 0.04)), Vector3(hx + 0.35, bed + 0.04, sz * (hz - 0.04)), 0.016, -1.0, 6)
		k.cyl("rubber", Color(0.05, 0.05, 0.05), Vector3(hx + 0.22, bed + 0.03, sz * (hz - 0.04)), Vector3(hx + 0.36, bed + 0.04, sz * (hz - 0.04)), 0.02, -1.0, 8)
	# the goods: two mounds of oranges and one of onions, on old sacking
	k.box("fabric", JUTE, Vector3(0, bed + 0.02, 0), Vector3(2.0 * hx - 0.1, 0.006, 2.0 * hz - 0.08))
	var rng := RandomNumberGenerator.new()
	rng.seed = 919
	var mounds := [[Vector3(-0.45, bed + 0.025, 0.0), Color(0.85, 0.5, 0.08), 0.04],
		[Vector3(0.1, bed + 0.025, 0.0), Color(0.82, 0.46, 0.07), 0.04], [Vector3(0.6, bed + 0.025, 0.0), Color(0.5, 0.22, 0.25), 0.035]]
	for m: Array in mounds:
		var c: Vector3 = m[0]
		var col: Color = m[1]
		var r: float = m[2]
		k.blob("polymer", col.darkened(0.5), c + Vector3(0, 0.04, 0), Vector3(0.16, 0.06, 0.2), Basis.IDENTITY, 0.8, 12, 6)
		for ring in 4:                                  # the heap is all fruit: four rings and a crown
			var rad := [0.19, 0.14, 0.075, 0.0][ring] as float
			var count := [15, 11, 6, 1][ring] as int
			for j in count:
				var ang := TAU * j / count + ring * 0.5 + rng.randf() * 0.3
				var p := c + Vector3(cos(ang) * rad * 0.8, [0.035, 0.075, 0.11, 0.14][ring] as float, sin(ang) * rad)
				k.blob("plastic_gloss", col.lightened(rng.randf_range(-0.08, 0.12)), p, Vector3(r, r * 0.92, r), Basis(Vector3.UP, rng.randf() * TAU), 0.9, 8, 6)
	# a bulb on a bamboo pole at the front corner, its flex down the pole
	var pole := Vector3(-hx + 0.05, bed, -hz + 0.05)
	k.cyl("wood", BAMBOO, pole, pole + Vector3(0, 0.95, 0), 0.018, 0.015, 8)
	k.cyl("wood", BAMBOO, pole + Vector3(0, 0.95, 0), pole + Vector3(0.3, 0.98, 0.15), 0.013, -1.0, 6)
	var hold := pole + Vector3(0.3, 0.9, 0.15)
	k.cyl("rubber", Color(0.08, 0.08, 0.08), pole + Vector3(0.3, 0.98, 0.15), hold, 0.0035, -1.0, 5, false)
	k.cyl("rubber", Color(0.08, 0.08, 0.08), pole + Vector3(0.022, 0.0, 0), pole + Vector3(0.022, 0.95, 0), 0.0035, -1.0, 5, false)
	_bulb_at(k, hold)


## A bare bulb hanging under `hold` (its holder, then the glowing glass).
static func _bulb_at(k: PartKit, hold: Vector3) -> void:
	if _bulb_mat == null:
		_bulb_mat = StandardMaterial3D.new()
		_bulb_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_bulb_mat.albedo_color = Color(1.0, 0.86, 0.6)
		_bulb_mat.emission_enabled = true
		_bulb_mat.emission = Color(1.0, 0.78, 0.45)
		_bulb_mat.emission_energy_multiplier = 3.0
	k.custom_mats["bulb"] = _bulb_mat
	k.cyl("polymer", Color(0.1, 0.1, 0.1), hold, hold + Vector3(0, -0.04, 0), 0.016, 0.014, 8)
	k.blob("bulb", Color.WHITE, hold + Vector3(0, -0.08, 0), Vector3(0.03, 0.04, 0.03), Basis.IDENTITY, 0.9, 10, 8)


## One fish lying on its side: a lofted body (dark back, pale belly as two lofts), a tail and dorsal fin, an eye.
static func _fish(k: PartKit, at: Vector3, yaw: float, kind: Array, rng: RandomNumberGenerator) -> void:
	var length: float = kind[0] * rng.randf_range(0.9, 1.1)
	var depth: float = kind[1] * 1.6
	var belly: Color = kind[2]
	var back: Color = kind[3]
	k.push(Transform3D(Basis(Vector3.UP, yaw), at))
	var path := PackedVector3Array()
	var secs := []
	var profile := [0.0, 0.55, 0.9, 1.0, 0.85, 0.55, 0.25, 0.12]
	for i in profile.size():
		var u := float(i) / (profile.size() - 1)
		path.append(Vector3(-length * 0.5 + u * length * 0.82, 0, 0))
		secs.append(Vector4(depth * 0.5 * profile[i] + 0.002, depth * 0.17 * profile[i] + 0.002, 0.85, 0.0))
	# side = z (the fish's height lies flat on the ice), up = y (its thickness)
	k.loft("plastic_gloss", belly, path, secs, Vector3(0, 0, 1), 10)
	var spine := PackedVector3Array()
	var spine_secs := []
	for i in range(1, profile.size() - 1):
		spine.append(path[i] + Vector3(0, 0.001, -depth * 0.25 * profile[i]))
		spine_secs.append(Vector4(depth * 0.24 * profile[i] + 0.001, depth * 0.15 * profile[i] + 0.001, 0.85, 0.0))
	k.loft("plastic_gloss", back, spine, spine_secs, Vector3(0, 0, 1), 8)
	var tail := path[path.size() - 1]
	k.plate("polymer", back.lerp(belly, 0.3), tail, Vector3(1, 0, 0), Vector3(0, 0, 1), PackedVector2Array([
		Vector2(0.0, -0.01), Vector2(length * 0.2, -depth * 0.55), Vector2(length * 0.16, 0.0), Vector2(length * 0.2, depth * 0.55),
		Vector2(0.0, 0.01)]), 0.003)
	k.plate("polymer", back, path[3] + Vector3(0, 0, -depth * 0.45), Vector3(1, 0, 0), Vector3(0, 0, 1), PackedVector2Array([
		Vector2(-length * 0.12, 0.0), Vector2(length * 0.12, 0.0), Vector2(-length * 0.05, -depth * 0.28)]), 0.002)
	var eye := path[1] + Vector3(-length * 0.03, depth * 0.17 * 0.55 + 0.002, -depth * 0.08)
	k.blob("plastic_gloss", Color(0.75, 0.72, 0.6), eye, Vector3(0.008, 0.002, 0.008), Basis.IDENTITY, 0.9, 8, 4)
	k.blob("plastic_gloss", Color(0.01, 0.01, 0.01), eye + Vector3(0, 0.0015, 0), Vector3(0.004, 0.0015, 0.004), Basis.IDENTITY, 0.9, 6, 3)
	k.pop()


## A prawn: a curled tube of shell segments with a fan tail.
static func _prawn(k: PartKit, at: Vector3, yaw: float) -> void:
	var path := PackedVector3Array()
	for i in 6:
		var a := PI * 0.9 * i / 5.0
		path.append(at + Basis(Vector3.UP, yaw) * Vector3(cos(a) * 0.03, 0.006 * sin(a), sin(a) * 0.03))
	k.tube("plastic_gloss", Color(0.6, 0.32, 0.22), path, PackedFloat32Array([0.009, 0.011, 0.01, 0.008, 0.006, 0.004]), 6, true)
