class_name RangeFittings
extends RefCounted
## The Training Range's fittings, part by part (realism pass, D-1268). Each one is built in the local space of the
## box it dresses (centred on the box, the box's size), so the collision never changes.
##   table(k, size)  — the weapon rack: steel trestle tables end to end, plywood tops, rubber cleaning mats
##   ramp(k, size)   — a steel ramp: chequer plate with welded anti-slip bars, yellow side channels, bolts
##   slab(k, size)   — the tunnel's roof: a precast slab with lifting loops and hazard stripes on its low edges
##   post(k)         — a distance marker: a galvanised post in a base plate, a yellow/black band, reflector tape

const PLY := Color(0.45, 0.36, 0.24)          ## outdoor plywood, weathered (D-1472: was near-white under the floods)
const STEEL := Color(0.24, 0.25, 0.26)
const GALV := Color(0.62, 0.64, 0.64)
const YELLOW := Color(0.86, 0.66, 0.08)
const BLACK := Color(0.07, 0.07, 0.07)
const CONCRETE := Color(0.52, 0.51, 0.48)


static func table(k: PartKit, size: Vector3) -> void:
	var n := maxi(1, int(round(size.z / 3.0)))
	var len := size.z / n
	var top := size.y * 0.5
	for i in n:
		var zc := -size.z * 0.5 + len * (i + 0.5)
		var tl := len - 0.04
		k.box("raw", PLY.darkened(0.15), Vector3(0, top - 0.0125, zc), Vector3(size.x, 0.025, tl))   # no clear coat: outdoor ply
		k.box("wood", PLY.darkened(0.3), Vector3(0, top - 0.0125, zc + tl * 0.5 - 0.001), Vector3(size.x, 0.025, 0.003))   # end grain
		var mat_c := Vector3(-size.x * 0.12, top + 0.002, zc)
		var mat_s := Vector3(size.x * 0.5, 0.004, tl * 0.82)
		k.box("rubber", Color(0.08, 0.09, 0.1), mat_c, mat_s)
		# D-1472: the top as outdoor plywood that has been rained on: its ply layers along the edges, countersunk
		# screws into the frame, dark oil rings and scuffs; the mat with a raised lip round it.
		k.fine = true
		for sx: float in [-1.0, 1.0]:
			for j in 3:
				k.box("wood", PLY.darkened(0.35), Vector3(sx * (size.x * 0.5 + 0.0005), top - 0.005 - j * 0.0065, zc),
					Vector3(0.001, 0.0015, tl))
			for j in int(tl / 0.5):
				k.bolt(Vector3(sx * (size.x * 0.5 - 0.03), top + 0.0005, zc - tl * 0.5 + 0.25 + j * 0.5), Vector3.UP, 0.005,
					STEEL.lightened(0.2))
		for sx: float in [-1.0, 1.0]:
			k.box("rubber", Color(0.1, 0.11, 0.12), mat_c + Vector3(sx * mat_s.x * 0.5, 0.002, 0), Vector3(0.012, 0.004, mat_s.z))
		for sz: float in [-1.0, 1.0]:
			k.box("rubber", Color(0.1, 0.11, 0.12), mat_c + Vector3(0, 0.002, sz * mat_s.z * 0.5), Vector3(mat_s.x, 0.004, 0.012))
		var rng := RandomNumberGenerator.new()
		rng.seed = i * 31 + int(size.z * 10.0)
		for j in 5:
			var r := rng.randf_range(0.04, 0.09)
			var c := Vector3(size.x * 0.3 + rng.randf_range(-0.08, 0.08), top + 0.0002, zc + rng.randf_range(-tl * 0.4, tl * 0.4))
			k.cyl("wood", PLY.darkened(rng.randf_range(0.25, 0.45)), c, c + Vector3(0, 0.0004, 0), r, -1.0, 12)   # oil ring
		k.fine = false
		for sx: float in [-1.0, 1.0]:   # angle-iron apron along each side
			k.box("metal_dark", STEEL, Vector3(sx * (size.x * 0.5 - 0.03), top - 0.06, zc), Vector3(0.04, 0.07, tl - 0.04))
		for sz: float in [-1.0, 1.0]:
			var z := zc + sz * (tl * 0.5 - 0.12)
			k.box("metal_dark", STEEL, Vector3(0, top - 0.06, z), Vector3(size.x - 0.06, 0.05, 0.04))
			for sx: float in [-1.0, 1.0]:
				var x := sx * (size.x * 0.5 - 0.1)
				k.box("metal_dark", STEEL, Vector3(x, -0.03, z), Vector3(0.04, size.y - 0.1, 0.04))
				k.cyl("rubber", BLACK, Vector3(x, -top, z), Vector3(x, -top + 0.02, z), 0.026, -1.0, 8)   # foot
			k.box("metal_dark", STEEL, Vector3(0, -top + 0.16, z), Vector3(size.x - 0.2, 0.03, 0.03))     # stretcher
		for sx: float in [-1.0, 1.0]:   # long stretcher between the legs
			k.box("metal_dark", STEEL, Vector3(sx * (size.x * 0.5 - 0.1), -top + 0.16, zc), Vector3(0.03, 0.03, tl - 0.24))


static func ramp(k: PartKit, size: Vector3) -> void:
	var h := size.y * 0.5
	k.box("metal", STEEL.lightened(0.1), Vector3(0, h - 0.004, 0), Vector3(size.x - 0.04, 0.008, size.z))   # deck plate
	k.box("metal_dark", STEEL, Vector3(0, -0.01, 0), Vector3(size.x - 0.2, size.y - 0.03, size.z - 0.04))      # under-frame
	var bars := int(size.z / 0.3)
	for i in bars:   # welded anti-slip bars across the deck, worn bright in the middle where boots land
		var z := -size.z * 0.5 + 0.15 + i * (size.z - 0.3) / maxf(bars - 1, 1)
		k.box("metal", STEEL.lightened(0.18), Vector3(0, h + 0.006, z), Vector3(size.x - 0.3, 0.012, 0.025))
		k.box("metal_bright", GALV, Vector3(0, h + 0.0125, z), Vector3(size.x * 0.4, 0.002, 0.018))
	for sx: float in [-1.0, 1.0]:   # yellow C-channel sides with bolts
		var x := sx * (size.x * 0.5 + 0.02)
		k.box("paint", YELLOW, Vector3(x, 0.02, 0), Vector3(0.06, size.y + 0.08, size.z))
		k.box("paint", YELLOW.darkened(0.2), Vector3(x + sx * 0.03, h + 0.055, 0), Vector3(0.012, 0.03, size.z))   # lip
		for i in 8:
			var z := -size.z * 0.5 + 0.35 + i * (size.z - 0.7) / 7.0
			k.bolt(Vector3(x + sx * 0.031, 0.0, z), Vector3(sx, 0, 0), 0.008)


static func slab(k: PartKit, size: Vector3) -> void:
	var h := size.y * 0.5
	k.box("paint_matte", CONCRETE, Vector3.ZERO, size - Vector3(0.04, 0.0, 0.04))
	k.box("paint_matte", CONCRETE.darkened(0.08), Vector3(0, 0, 0), Vector3(size.x, size.y - 0.04, size.z))   # chamfer
	k.box("paint_matte", CONCRETE.darkened(0.25), Vector3(0, -h + 0.002, 0), Vector3(size.x - 0.1, 0.004, size.z - 0.1))   # damp underside
	for sx: float in [-1.0, 1.0]:   # cast-in lifting loops
		for sz: float in [-1.0, 1.0]:
			var p := Vector3(sx * (size.x * 0.5 - 0.3), h, sz * (size.z * 0.5 - 0.6))
			k.torus("metal", Color(0.35, 0.27, 0.2), p + Vector3(0, 0.02, 0), Vector3.RIGHT, 0.045, 0.009, 14, 6)
	# Hazard stripes along both low ends: you must crouch.
	for sz: float in [-1.0, 1.0]:
		var z := sz * (size.z * 0.5 + 0.001)
		var stripes := int(size.x / 0.2)
		for i in stripes:
			var x := -size.x * 0.5 + 0.1 + i * 0.2
			k.box("paint_matte", YELLOW if i % 2 == 0 else BLACK, Vector3(x, -h + 0.09, z), Vector3(0.2, 0.18, 0.004),
				Basis(Vector3.BACK, 0.0))


static func post(k: PartKit) -> void:
	# Local box 0.2 × 1 × 0.2, centred: the ground at y = -0.5.
	k.box("metal", GALV.darkened(0.1), Vector3(0, -0.495, 0), Vector3(0.18, 0.01, 0.18))   # base plate
	for i in 4:
		var a := TAU * (i + 0.5) / 4.0
		k.bolt(Vector3(cos(a) * 0.065, -0.49, sin(a) * 0.065), Vector3.UP, 0.007)
	k.cyl("metal", GALV, Vector3(0, -0.49, 0), Vector3(0, 0.46, 0), 0.038, -1.0, 14)
	for i in 4:   # yellow and black bands near the top
		k.cyl("paint", YELLOW if i % 2 == 0 else BLACK, Vector3(0, 0.12 + i * 0.07, 0), Vector3(0, 0.19 + i * 0.07, 0), 0.0395, -1.0, 14, false)
	k.cyl("plastic_gloss", Color(0.25, 0.85, 1.0), Vector3(0, 0.0, 0), Vector3(0, 0.07, 0), 0.0398, -1.0, 14, false)   # reflector tape
	k.lathe("polymer", BLACK, Vector3(0, 0.46, 0), Vector3.UP, PackedVector2Array([Vector2(0.044, 0.0),
		Vector2(0.044, 0.02), Vector2(0.03, 0.035), Vector2(0.0, 0.04)]), 14)   # cap


## The firing lane's painted line (D-1427; in the box's space, `l` long along z, centred, the ground at y −0.01): white
## thermoplastic in dashes worn thin where boots cross it, glass beads glinting, a tyre smear.
static func lane_line(k: PartKit, l: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var z := -l * 0.5
	while z < l * 0.5:
		var seg := minf(rng.randf_range(1.6, 3.0), l * 0.5 - z)
		var tone := Color(0.6, 0.6, 0.56).darkened(rng.randf_range(0.0, 0.25))
		k.box("paint", tone, Vector3(rng.randf_range(-0.004, 0.004), -0.007, z + seg * 0.5), Vector3(0.1, 0.004, seg - 0.03))
		z += seg
	for i in 10:
		k.box("paint_matte", Color(0.08, 0.08, 0.08), Vector3(0, -0.0045, rng.randf_range(-l * 0.45, l * 0.45)), Vector3(0.11, 0.001, rng.randf_range(0.1, 0.4)))


## A hazard-painted platform edge (D-1428; in the box's space, `w` wide along x, the top at y −0.02, the face at
## z −0.1): yellow and black diagonal bands over the edge and 15 cm down the face, chipped at the corner.
static func hazard_edge(k: PartKit, w: float) -> void:
	var n := int(w / 0.2)
	for i in n:
		var col := Color(0.55, 0.4, 0.0) if i % 2 == 0 else Color(0.02, 0.02, 0.02)
		var x := -w * 0.5 + (i + 0.5) * w / n
		k.box("paint", col, Vector3(x, -0.018, 0.0), Vector3(w / n, 0.004, 0.2), Basis(Vector3.UP, 0.0))
		k.box("paint", col, Vector3(x, -0.095, -0.102), Vector3(w / n, 0.15, 0.004))
	k.box("paint_matte", Color(0.3, 0.3, 0.28), Vector3(w * 0.5 - 0.1, -0.016, -0.05), Vector3(0.12, 0.002, 0.07))


## A low-clearance plate on the tunnel roof (D-1428; in the box's space, `w` wide, the roof top at y −0.02, facing
## +z): a steel plate of yellow and black chevrons on two angle legs, white reflective bars along top and bottom.
static func clearance_plate(k: PartKit, w: float) -> void:
	var steel := Color(0.2, 0.2, 0.2)
	for s: float in [-1.0, 1.0]:
		k.box("metal", steel, Vector3(s * (w * 0.5 - 0.15), 0.1, -0.03), Vector3(0.04, 0.24, 0.04))
	k.box("paint", Color(0.55, 0.4, 0.0), Vector3(0, 0.2, 0.0), Vector3(w, 0.3, 0.012))
	for i in 7:
		var x := -w * 0.5 + 0.18 + i * (w - 0.36) / 6.0
		for s: float in [-1.0, 1.0]:
			k.box("paint", Color(0.02, 0.02, 0.02), Vector3(x + 0.04 * s, 0.2, 0.007), Vector3(0.05, 0.16, 0.002), Basis(Vector3.BACK, s * 0.7))
	k.box("paint", Color(0.8, 0.8, 0.78), Vector3(0, 0.36, 0.007), Vector3(w, 0.025, 0.002))
	k.box("paint", Color(0.8, 0.8, 0.78), Vector3(0, 0.04, 0.007), Vector3(w, 0.025, 0.002))


## A painted range sign (D-1459; origin at the board's middle, `w` wide, facing +z, the ground `up` below): a
## pressed-steel tray with a folded rim and a blue face, rivets, two galvanised round posts on base plates with caps
## and U-bolt clamps, and rain streaks down the face.
static func sign_board(k: PartKit, w: float, up: float) -> void:
	var blue := Color("1f3a4a")
	k.box("metal", STEEL, Vector3(0, 0, -0.012), Vector3(w + 0.02, 0.38, 0.02))
	k.box("paint", blue, Vector3(0, 0, 0.0), Vector3(w, 0.36, 0.006))
	for s: float in [-1.0, 1.0]:
		k.box("paint", blue.lightened(0.15), Vector3(0, s * 0.185, 0.0), Vector3(w + 0.02, 0.012, 0.016))
		k.box("paint", blue.lightened(0.1), Vector3(s * (w * 0.5 + 0.005), 0, 0.0), Vector3(0.012, 0.38, 0.016))
		for sy: float in [-1.0, 1.0]:
			k.bolt(Vector3(s * (w * 0.5 - 0.03), sy * 0.15, 0.003), Vector3.BACK, 0.005, Color(0.7, 0.72, 0.72))
	for s: float in [-1.0, 1.0]:
		var x := s * (w * 0.5 - 0.12)
		k.cyl("metal", GALV, Vector3(x, -up, -0.05), Vector3(x, 0.24, -0.05), 0.024, -1.0, 10)
		k.lathe("polymer", BLACK, Vector3(x, 0.24, -0.05), Vector3.UP, PackedVector2Array([Vector2(0.028, 0.0),
			Vector2(0.028, 0.015), Vector2(0.0, 0.025)]), 10)
		k.box("metal", GALV.darkened(0.15), Vector3(x, -up + 0.005, -0.05), Vector3(0.14, 0.01, 0.14))
		for i in 4:
			var a := TAU * (i + 0.5) / 4.0
			k.bolt(Vector3(x + cos(a) * 0.05, -up + 0.01, -0.05 + sin(a) * 0.05), Vector3.UP, 0.006)
		for y: float in [-0.12, 0.12]:
			k.box("metal", GALV.darkened(0.1), Vector3(x, y, -0.025), Vector3(0.07, 0.03, 0.008))
			k.torus("metal", GALV.darkened(0.1), Vector3(x, y, -0.05), Vector3.UP, 0.03, 0.004, 10)
	k.fine = true
	var rng := RandomNumberGenerator.new()
	rng.seed = int(w * 100.0)
	for i in 8:
		k.box("paint_matte", blue.darkened(0.35), Vector3(rng.randf_range(-w * 0.45, w * 0.45), -0.08, 0.0035),
			Vector3(0.01, rng.randf_range(0.06, 0.18), 0.001))
	k.fine = false


## A distance plate on a marker post (D-1459; origin at the plate's middle, facing +z, the post cap `drop` below):
## a white enamel plate in a dark rolled rim, four bolts, a galvanised stem from the post cap clamped behind it, chips
## and a rust run under the lower bolts.
static func distance_plate(k: PartKit, drop: float) -> void:
	var rim := Color("2a2d33")
	k.box("metal", rim, Vector3(0, 0, 0), Vector3(0.84, 0.46, 0.02))
	for s: float in [-1.0, 1.0]:
		k.cyl("metal", rim, Vector3(-0.42, s * 0.23, 0.0), Vector3(0.42, s * 0.23, 0.0), 0.012, -1.0, 8)
		k.cyl("metal", rim, Vector3(s * 0.42, -0.23, 0.0), Vector3(s * 0.42, 0.23, 0.0), 0.012, -1.0, 8)
	k.box("paint", Color("d9d6cc"), Vector3(0, 0, 0.012), Vector3(0.78, 0.4, 0.006))
	for s: float in [-1.0, 1.0]:
		for sy: float in [-1.0, 1.0]:
			k.bolt(Vector3(s * 0.36, sy * 0.17, 0.015), Vector3.BACK, 0.007, Color(0.55, 0.56, 0.57))
	k.cyl("metal", GALV, Vector3(0, -drop, -0.03), Vector3(0, 0.2, -0.03), 0.018, -1.0, 8)
	for y: float in [-0.12, 0.12]:
		k.box("metal", GALV.darkened(0.15), Vector3(0, y, -0.018), Vector3(0.08, 0.03, 0.01))
	k.fine = true
	k.box("paint_matte", Color(0.4, 0.22, 0.1), Vector3(-0.36, -0.22, 0.0155), Vector3(0.008, 0.08, 0.001))
	k.box("paint_matte", Color(0.4, 0.22, 0.1), Vector3(0.36, -0.21, 0.0155), Vector3(0.006, 0.05, 0.001))
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in 7:
		k.box("metal_dark", Color(0.18, 0.18, 0.2), Vector3(rng.randf_range(-0.37, 0.37), rng.randf_range(-0.19, 0.19), 0.0155),
			Vector3(rng.randf_range(0.005, 0.02), rng.randf_range(0.004, 0.012), 0.001))
	k.fine = false
