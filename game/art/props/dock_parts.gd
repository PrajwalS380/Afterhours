class_name DockParts
extends RefCounted
## The docks tutorial's yard and road, part by part (realism pass, D-1398). Looks only; the boxes the scene already
## collides with stay as they are, hidden, so the lessons, bots and the sim are unchanged.
##   • container(): an ISO box of any length on the ground: trapezoid-corrugated side walls, a corrugated front end, a
##     roof with its dents, the steel frame (corner posts, castings with their holes, top and bottom rails, forklift
##     pockets on a 20 ft box), the door end with two leaves, four locking bars with cams, keepers and handles, the
##     owner code and small print, the door's data plate, rust running from the top rail and the corners;
##   • bollard(): a cast-iron mooring bollard bolted to the quay.
## Colours are linear (part_finish reads vertex colours as linear).

const H := 2.59
const W := 2.44
const PITCH := 0.28            ## one corrugation: outer flat, web, inner flat, web
const DEPTH := 0.036           ## how deep the corrugation is
const RUST := Color(0.16, 0.06, 0.02)


## A container long along x, its doors at +x, its floor on the origin. `col` is its paint, `seed` varies the rust.
static func container(k: PartKit, length: float, col: Color, seed := 0, open := false) -> void:
	var hx := length * 0.5
	var hz := W * 0.5
	var frame := col.darkened(0.18)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed * 7919 + int(length * 10.0)
	# Side walls: outer flats proud, inner flats recessed, the webs between them angled.
	var n := int((length - 0.3) / PITCH)
	var x0 := -hx + 0.15 + (length - 0.3 - n * PITCH) * 0.5
	for sz: float in [-1.0, 1.0]:
		for i in n:
			var x := x0 + i * PITCH
			var shade := col.darkened(rng.randf_range(0.0, 0.07))
			k.box("paint_matte", shade, Vector3(x + PITCH * 0.25, H * 0.5, sz * hz), Vector3(PITCH * 0.36, H - 0.32, 0.01))
			k.box("paint_matte", shade.darkened(0.12), Vector3(x + PITCH * 0.75, H * 0.5, sz * (hz - DEPTH)),
				Vector3(PITCH * 0.36, H - 0.32, 0.01))
			var a := atan2(DEPTH * sz, PITCH * 0.14)
			for e: float in [0.5, 1.0]:   # the angled webs joining outer and inner flats
				k.box("paint_matte", shade.darkened(0.25), Vector3(x + PITCH * e, H * 0.5, sz * (hz - DEPTH * 0.5)),
					Vector3(Vector2(PITCH * 0.14, DEPTH).length() + 0.006, H - 0.32, 0.008), Basis(Vector3.UP, a if e < 1.0 else -a))
	# Front end (−x): vertical corrugation the other way.
	for i in 8:
		var z := -hz + 0.2 + i * 0.29
		k.box("paint_matte", col.darkened(0.05), Vector3(-hx, H * 0.5, z), Vector3(0.01, H - 0.32, 0.12))
		k.box("paint_matte", col.darkened(0.17), Vector3(-hx + DEPTH, H * 0.5, z + 0.145), Vector3(0.01, H - 0.32, 0.12))
	# Roof: a sheet with shallow dents across it.
	k.box("paint_matte", col.darkened(0.08), Vector3(0, H - 0.04, 0), Vector3(length - 0.3, 0.02, W - 0.12))
	for i in int(length / 1.1):
		k.box("paint_matte", col.darkened(0.15), Vector3(-hx + 0.6 + i * 1.1, H - 0.028, 0), Vector3(0.5, 0.01, W - 0.2))
	# Frame: corner posts and castings (oval holes), top and bottom side rails, end rails.
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			k.box("paint_matte", frame, Vector3(sx * (hx - 0.08), H * 0.5, sz * (hz - 0.08)), Vector3(0.16, H - 0.24, 0.16))
			for top: bool in [false, true]:
				var cc := Vector3(sx * (hx - 0.09), H - 0.06 if top else 0.06, sz * (hz - 0.09))
				k.box("metal_dark", frame.darkened(0.3), cc, Vector3(0.18, 0.12, 0.18))
				k.box("metal_dark", Color(0.01, 0.01, 0.01), cc + Vector3(sx * 0.091, 0, 0), Vector3(0.002, 0.05, 0.08))
				k.box("metal_dark", Color(0.01, 0.01, 0.01), cc + Vector3(0, 0, sz * 0.091), Vector3(0.08, 0.05, 0.002))
	for sz: float in [-1.0, 1.0]:
		k.box("paint_matte", frame, Vector3(0, H - 0.08, sz * (hz - 0.01)), Vector3(length - 0.36, 0.16, 0.05))
		k.box("paint_matte", frame, Vector3(0, 0.12, sz * (hz - 0.01)), Vector3(length - 0.36, 0.24, 0.05))
		if length < 7.0:   # a 20 ft box has forklift pockets
			for px: float in [-1.0, 1.0]:
				k.box("metal_dark", Color(0.01, 0.01, 0.01), Vector3(px * 1.0, 0.11, sz * hz + sz * 0.016), Vector3(0.36, 0.11, 0.004))
	for sx: float in [-1.0, 1.0]:
		k.box("paint_matte", frame, Vector3(sx * (hx - 0.02), H - 0.1, 0), Vector3(0.05, 0.2, W - 0.36))
		k.box("paint_matte", frame, Vector3(sx * (hx - 0.02), 0.12, 0), Vector3(0.05, 0.24, W - 0.36))
	_doors(k, hx, col, open)
	if open:   # seen inside: a plywood floor on its cross members, the wall's back paint
		k.box("wood", Color(0.2, 0.12, 0.06), Vector3(0, 0.13, 0), Vector3(length - 0.4, 0.03, W - 0.2))
		for i in int(length / 1.2):
			k.box("wood", Color(0.14, 0.08, 0.04), Vector3(-hx + 0.5 + i * 1.2, 0.146, 0), Vector3(0.01, 0.002, W - 0.2))
	_markings(k, hx, hz, open)
	# Rust: runs from the top rail and the castings, scabs low on the walls.
	for i in int(length * 1.2):
		var sz := -1.0 if rng.randf() < 0.5 else 1.0
		var x := rng.randf_range(-hx + 0.3, hx - 0.3)
		var l := rng.randf_range(0.15, 0.9)
		k.box("paint_matte", col.lerp(RUST, rng.randf_range(0.4, 0.8)), Vector3(x, H - 0.17 - l * 0.5, sz * (hz + 0.006)),
			Vector3(rng.randf_range(0.02, 0.06), l, 0.003))
	for i in int(length * 0.6):
		var sz := -1.0 if i % 2 == 0 else 1.0
		k.box("paint_matte", col.lerp(RUST, 0.7), Vector3(rng.randf_range(-hx + 0.3, hx - 0.3), rng.randf_range(0.3, 0.9),
			sz * (hz + 0.006)), Vector3(rng.randf_range(0.06, 0.2), rng.randf_range(0.04, 0.12), 0.003))


## The door end at +x: two leaves, each with two locking bars (keepers top and bottom, a cam handle at chest height),
## four hinges on the outer edge, the gasket line down the middle.
static func _doors(k: PartKit, hx: float, col: Color, open := false) -> void:
	var leaf := col.darkened(0.04)
	var bar := Color(0.12, 0.12, 0.12)
	var x := hx + 0.005
	for sz: float in [-1.0, 1.0]:
		var cz := sz * 0.59
		if open:   # swung right round on its hinges, 100° out, standing off the side wall
			var hinge := Vector3(x, 0, sz * 1.17)
			var b := atan2(-sz * cos(deg_to_rad(10.0)), -sin(deg_to_rad(10.0)))
			k.push(Transform3D(Basis(), hinge) * Transform3D(Basis(Vector3.UP, b), Vector3.ZERO) * Transform3D(Basis(), -hinge))
		k.box("paint_matte", leaf, Vector3(x, H * 0.5, cz), Vector3(0.02, H - 0.36, 1.12))
		for j in 4:   # the door's own shallow corrugation
			k.box("paint_matte", leaf.darkened(0.12), Vector3(x + 0.012, 0.6 + j * 0.45, cz), Vector3(0.008, 0.2, 1.0))
		for zb: float in [0.32, 0.6]:
			var bz := sz * zb
			k.cyl("metal", bar, Vector3(x + 0.045, 0.18, bz), Vector3(x + 0.045, H - 0.18, bz), 0.016, -1.0, 8)
			for y: float in [0.2, H - 0.2]:
				k.box("metal_dark", bar, Vector3(x + 0.04, y, bz), Vector3(0.07, 0.08, 0.08))      # keeper
			k.box("metal_dark", bar, Vector3(x + 0.07, 1.2, bz + sz * 0.13), Vector3(0.025, 0.04, 0.28))   # handle
			k.box("metal_dark", bar, Vector3(x + 0.05, 1.2, bz + sz * 0.02), Vector3(0.04, 0.09, 0.06))    # cam
		for y: float in [0.35, 0.95, 1.6, 2.2]:
			k.box("metal_dark", bar, Vector3(x + 0.03, y, sz * 1.13), Vector3(0.05, 0.12, 0.06))         # hinges
		if open:
			k.pop()
	if open:
		return
	k.box("rubber", Color(0.02, 0.02, 0.02), Vector3(x + 0.012, H * 0.5, 0), Vector3(0.01, H - 0.36, 0.02))   # gasket
	k.box("metal_bright", Color(0.6, 0.6, 0.58), Vector3(x + 0.013, 1.65, -0.45), Vector3(0.004, 0.14, 0.22))  # data plate


## Owner code in blocks top right of each side and the doors, a smaller line of size/type code under it.
static func _markings(k: PartKit, hx: float, hz: float, open := false) -> void:
	var white := Color(0.75, 0.75, 0.72)
	for sz: float in [-1.0, 1.0]:
		var x0 := hx - 1.7 if sz > 0.0 else -hx + 0.6
		for i in 11:
			if i != 4:
				k.box("paint_matte", white, Vector3(x0 + i * 0.1, H - 0.45, sz * (hz + 0.007)), Vector3(0.07, 0.11, 0.002))
		for i in 4:
			k.box("paint_matte", white, Vector3(x0 + 0.5 + i * 0.08, H - 0.62, sz * (hz + 0.007)), Vector3(0.055, 0.06, 0.002))
	for i in (0 if open else 7):   # the same code across the doors
		k.box("paint_matte", white, Vector3(hx + 0.017, H - 0.5, 0.15 + i * 0.09), Vector3(0.002, 0.09, 0.06))


## A cast-iron mooring bollard, origin on the quay: a base flange with four bolts, a waisted post leaning back from
## the water, a domed cap with a lip that stops the rope riding off; paint worn off where the ropes run.
static func bollard(k: PartKit) -> void:
	var iron := Color(0.05, 0.05, 0.05)
	k.lathe("cast", iron, Vector3.ZERO, Vector3.UP, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.3, 0.0), Vector2(0.3, 0.05),
		Vector2(0.22, 0.08), Vector2(0.2, 0.12)]), 18)
	for i in 4:
		var a := TAU * (i + 0.5) / 4.0
		k.bolt(Vector3(cos(a) * 0.25, 0.05, sin(a) * 0.25), Vector3.UP, 0.025, Color(0.1, 0.09, 0.08))
	k.lathe("cast", iron, Vector3(0, 0.1, 0), Vector3(0.12, 1.0, 0).normalized(), PackedVector2Array([Vector2(0.2, 0.0),
		Vector2(0.17, 0.2), Vector2(0.16, 0.38), Vector2(0.19, 0.5), Vector2(0.26, 0.53), Vector2(0.25, 0.58),
		Vector2(0.15, 0.62), Vector2(0.0, 0.64)]), 18)
	k.lathe("metal", Color(0.3, 0.29, 0.27), Vector3(0.035, 0.38, 0), Vector3(0.12, 1.0, 0).normalized(), PackedVector2Array([
		Vector2(0.168, 0.0), Vector2(0.163, 0.1), Vector2(0.168, 0.2)]), 18, 0.0, false)   # rope-polished band


## The timber jetty, origin at its land end on the deck's top, running out along −z for `length` m, 5 m wide: deck
## planks across it with gaps, four stringers, pile caps over pairs of round timber piles (a green-black weed line
## and barnacles where the tide washes them), X bracing between the piles, kerb timbers along both edges with cleats,
## old tyres hung over the side as fenders and a steel ladder down to the water at the far end. `water_y` = sea level.
static func jetty(k: PartKit, length: float, water_y: float) -> void:
	var plank := Color(0.12, 0.075, 0.04)
	var rng := RandomNumberGenerator.new()
	rng.seed = 128
	var n := int(length / 0.22)
	for i in n:
		var z := -0.11 - i * 0.22
		k.box("wood", plank.darkened(rng.randf_range(0.0, 0.3)).lerp(Color(0.1, 0.1, 0.09), rng.randf_range(0.0, 0.3)),
			Vector3(rng.randf_range(-0.02, 0.02), -0.03, z), Vector3(5.0, 0.06, 0.2))
	for x: float in [-2.35, -0.8, 0.8, 2.35]:
		k.box("wood", plank.darkened(0.35), Vector3(x, -0.21, -length * 0.5), Vector3(0.15, 0.3, length))
	var piles := int(length / 3.7) + 1
	for i in piles:
		var z := -1.5 - i * 3.7
		if z < -length + 0.2:
			z = -length + 0.3
		k.box("wood", plank.darkened(0.45), Vector3(0, -0.48, z), Vector3(5.3, 0.25, 0.3))
		for sx: float in [-1.0, 1.0]:
			var x := sx * 2.4
			k.cyl("wood", Color(0.09, 0.07, 0.05), Vector3(x, -0.4, z), Vector3(x, water_y - 2.4, z), 0.18, -1.0, 12, false)
			k.cyl("wood", Color(0.03, 0.05, 0.03), Vector3(x, water_y + 0.45, z), Vector3(x, water_y - 0.3, z), 0.187, -1.0, 12, false)
			for b in 6:   # barnacles just above the weed
				var a := b * 1.1 + i
				k.box("paint_matte", Color(0.45, 0.44, 0.4), Vector3(x + cos(a) * 0.19, water_y + 0.5 + 0.04 * float(b % 3), z + sin(a) * 0.19),
					Vector3(0.03, 0.02, 0.03))
		k.tube("wood", Color(0.08, 0.06, 0.045), PackedVector3Array([Vector3(-2.4, -0.65, z), Vector3(2.4, water_y + 0.2, z)]), 0.06, 6)
		k.tube("wood", Color(0.08, 0.06, 0.045), PackedVector3Array([Vector3(2.4, -0.65, z), Vector3(-2.4, water_y + 0.2, z)]), 0.06, 6)
	for sx: float in [-1.0, 1.0]:
		k.box("wood", plank.darkened(0.2), Vector3(sx * 2.42, 0.075, -length * 0.5), Vector3(0.16, 0.15, length))
		var c := 0
		var z := -3.5
		while z > -length + 1.0:   # cleats on the kerb, a tyre fender hung under every other one
			var p := Vector3(sx * 2.42, 0.15, z)
			k.box("cast", Color(0.06, 0.06, 0.06), p + Vector3(0, 0.02, 0), Vector3(0.1, 0.04, 0.1))
			k.box("cast", Color(0.06, 0.06, 0.06), p + Vector3(0, 0.07, 0), Vector3(0.07, 0.05, 0.38))
			if c % 2 == 0:
				var t := Vector3(sx * 2.62, -0.75, z)
				k.torus("rubber", Color(0.025, 0.025, 0.025), t, Vector3(1, 0, 0), 0.3, 0.1, 16, 8)
				k.tube("cloth", Color(0.35, 0.3, 0.17), PackedVector3Array([p + Vector3(0, 0.07, 0), Vector3(sx * 2.55, 0.0, z),
					t + Vector3(0, 0.38, 0)]), 0.012, 5, false)
			c += 1
			z -= 7.0
	# Ladder down to the water at the far end, on the left.
	var lz := -length + 1.2
	for dz: float in [-0.22, 0.22]:
		k.tube("metal_dark", Color(0.12, 0.12, 0.11), PackedVector3Array([Vector3(-2.5, 0.9, lz + dz), Vector3(-2.55, 0.0, lz + dz),
			Vector3(-2.6, water_y - 0.8, lz + dz)]), 0.022, 8)
	for r in 7:
		var y := -0.3 - r * 0.3
		k.cyl("metal_dark", Color(0.18, 0.13, 0.08), Vector3(-2.57, y, lz - 0.22), Vector3(-2.57, y, lz + 0.22), 0.016, -1.0, 6)


## A crane leg (0.6 m square, `h` tall, origin at its foot): a welded box section with stiffener plates and a seam,
## yellow and black hazard bands at the foot, a base plate with anchor bolts and a caged ladder up one face.
static func crane_leg(k: PartKit, h: float) -> void:
	var yellow := Color(0.5, 0.28, 0.02)
	k.box("paint", yellow, Vector3(0, h * 0.5, 0), Vector3(0.6, h, 0.6))
	k.box("metal_dark", Color(0.08, 0.08, 0.08), Vector3(0, 0.03, 0), Vector3(1.0, 0.06, 1.0))
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			k.bolt(Vector3(sx * 0.4, 0.06, sz * 0.4), Vector3.UP, 0.03, Color(0.2, 0.2, 0.18))
	for i in 6:   # hazard bands
		k.box("paint", Color(0.02, 0.02, 0.02) if i % 2 == 0 else yellow.lightened(0.1), Vector3(0, 0.25 + i * 0.25, 0),
			Vector3(0.61, 0.25, 0.61), Basis(Vector3.UP, 0.0))
	var y := 2.5
	while y < h - 0.5:
		for sx: float in [-1.0, 1.0]:
			k.box("paint", yellow.darkened(0.15), Vector3(sx * 0.31, y, 0), Vector3(0.02, 0.08, 0.6))
			k.box("paint", yellow.darkened(0.15), Vector3(0, y, sx * 0.31), Vector3(0.6, 0.08, 0.02))
		y += 2.0
	for sx: float in [-1.0, 1.0]:   # ladder on the +z face
		k.box("metal", Color(0.3, 0.3, 0.28), Vector3(sx * 0.2, h * 0.5 + 0.5, 0.42), Vector3(0.04, h - 1.0, 0.04))
	var r := 1.2
	while r < h - 0.2:
		k.cyl("metal", Color(0.3, 0.3, 0.28), Vector3(-0.2, r, 0.42), Vector3(0.2, r, 0.42), 0.012, -1.0, 6)
		r += 0.3
	var c := 3.0
	while c < h - 0.2:   # cage hoops
		k.torus("metal", Color(0.4, 0.3, 0.05), Vector3(0, c, 0.65), Vector3.UP, 0.33, 0.012, 14, 4)
		c += 1.2


## One section of the crane's girder (2.4 × 0.7 × 0.9 m, origin at its centre): a box girder with flanges, web
## stiffeners, a walkway grating along the top with a handrail on one side, a hoist trolley rail under it.
static func girder(k: PartKit) -> void:
	var yellow := Color(0.5, 0.28, 0.02)
	k.box("paint", yellow, Vector3.ZERO, Vector3(2.4, 0.6, 0.7))
	for sy: float in [-1.0, 1.0]:
		k.box("paint", yellow.darkened(0.1), Vector3(0, sy * 0.32, 0), Vector3(2.4, 0.04, 0.9))
	for i in 5:
		for sz: float in [-1.0, 1.0]:
			k.box("paint", yellow.darkened(0.2), Vector3(-1.0 + i * 0.5, 0, sz * 0.36), Vector3(0.02, 0.56, 0.03))
	for i in 12:
		k.box("metal_dark", Color(0.12, 0.12, 0.12), Vector3(-1.1 + i * 0.2, 0.345, 0), Vector3(0.03, 0.01, 0.86))
	for x: float in [-1.15, 0.0]:
		k.cyl("paint", Color(0.6, 0.5, 0.05), Vector3(x + 0.6, 0.34, -0.43), Vector3(x + 0.6, 1.3, -0.43), 0.02, -1.0, 6)
	k.cyl("paint", Color(0.6, 0.5, 0.05), Vector3(-1.2, 1.3, -0.43), Vector3(1.2, 1.3, -0.43), 0.022, -1.0, 6)
	k.cyl("paint", Color(0.6, 0.5, 0.05), Vector3(-1.2, 0.85, -0.43), Vector3(1.2, 0.85, -0.43), 0.016, -1.0, 6)
	k.box("metal_dark", Color(0.1, 0.1, 0.1), Vector3(0, -0.4, 0), Vector3(2.4, 0.12, 0.08))   # trolley rail


## A godown's long side wall, origin on its face at the ground, +z out, running along +x for `length` m and `h` tall:
## trapezoid-corrugated steel sheets in courses with lapped joints, a base kerb, an eaves gutter with downpipes, a
## steel rolling door at each of `doors` (x along the wall) with its housing and guide channels, a sodium wall-pack
## lamp body over each (the glowing lens is the scene's), the painted godown number in big blocks.
static func godown_wall(k: PartKit, length: float, h: float, doors: Array) -> void:
	var sheet := Color(0.07, 0.085, 0.08)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var n := int(length / 0.25)
	for i in n:
		var x := i * 0.25
		var c := sheet.darkened(rng.randf_range(0.0, 0.25)) if i % 4 != 0 else sheet.lerp(RUST, 0.2)
		k.box("paint_matte", c, Vector3(x + 0.06, h * 0.5, 0.036), Vector3(0.09, h, 0.01))
		k.box("paint_matte", c.darkened(0.2), Vector3(x + 0.185, h * 0.5, 0.014), Vector3(0.09, h, 0.01))
		for e: float in [0.12, 0.25]:
			k.box("paint_matte", c.darkened(0.35), Vector3(x + e, h * 0.5, 0.025), Vector3(0.04, h, 0.006), Basis(Vector3.UP, 0.55 if e < 0.2 else -0.55))
	for y: float in [3.4, 6.8]:   # lapped joints between the courses of sheets
		k.box("paint_matte", sheet.darkened(0.4), Vector3(length * 0.5, y, 0.04), Vector3(length, 0.03, 0.01))
	k.box("paint_matte", Color(0.22, 0.22, 0.21), Vector3(length * 0.5, 0.2, 0.08), Vector3(length, 0.4, 0.16))   # base kerb
	k.box("paint_matte", sheet.darkened(0.2), Vector3(length * 0.5, h + 0.05, 0.12), Vector3(length, 0.12, 0.24))  # gutter
	for px: float in [1.0, length * 0.5, length - 1.0]:
		k.cyl("polymer", Color(0.15, 0.16, 0.15), Vector3(px, h, 0.15), Vector3(px, 0.45, 0.15), 0.06, -1.0, 8, false)
		k.tube("polymer", Color(0.15, 0.16, 0.15), PackedVector3Array([Vector3(px, 0.5, 0.15), Vector3(px, 0.2, 0.3)]), 0.06, 8)
	for d: float in doors:
		var w := 4.0
		var dh := 3.6
		for i in int(dh / 0.08):   # the shutter, pulled down
			var y := 0.4 + i * 0.08
			var col := Color(0.12, 0.13, 0.13).darkened(rng.randf_range(0.0, 0.2)).lerp(RUST, clampf(1.0 - (y - 0.4) / 1.2, 0.0, 1.0) * 0.4)
			k.box("paint_matte", col, Vector3(d, y + 0.04, 0.07), Vector3(w, 0.056, 0.01))
			k.cyl("paint_matte", col.darkened(0.15), Vector3(d - w * 0.5, y + 0.074, 0.074), Vector3(d + w * 0.5, y + 0.074, 0.074), 0.01, -1.0, 6)
		k.box("metal_dark", Color(0.05, 0.05, 0.05), Vector3(d, 0.43, 0.09), Vector3(w + 0.02, 0.06, 0.04))   # bottom bar
		k.box("paint", Color(0.1, 0.11, 0.11), Vector3(d, dh + 0.65, 0.22), Vector3(w + 0.4, 0.5, 0.42))     # roll housing
		for sx: float in [-1.0, 1.0]:
			k.box("metal_dark", Color(0.08, 0.08, 0.08), Vector3(d + sx * (w * 0.5 + 0.06), dh * 0.5 + 0.4, 0.08), Vector3(0.1, dh, 0.1))
		k.box("paint", Color(0.5, 0.3, 0.02), Vector3(d, 1.1, 0.075), Vector3(0.3, 0.3, 0.004))              # warning plate
		k.box("metal_dark", Color(0.06, 0.06, 0.06), Vector3(d, 4.4, 0.1), Vector3(0.3, 0.25, 0.2))           # wall-pack body
		k.box("metal_dark", Color(0.06, 0.06, 0.06), Vector3(d, 4.5, 0.22), Vector3(0.32, 0.05, 0.42))        # its hood
	# The godown's number, big painted blocks high on the wall: "7".
	var white := Color(0.6, 0.6, 0.56)
	var gx := length * 0.5 + 3.0
	k.box("paint_matte", white, Vector3(gx, 8.6, 0.04), Vector3(1.4, 0.3, 0.004))
	k.box("paint_matte", white, Vector3(gx + 0.35, 7.6, 0.04), Vector3(0.3, 2.0, 0.004), Basis(Vector3.BACK, -0.3))


## A yard's boundary wall, origin at one end at the ground on the wall's centre line, running along +x for `length`
## m, 4 m tall and 1 m thick (the collision box): pilasters every 3 m on both faces, a weathered coping, rust stains
## from the fixings, angle brackets along the top carrying a coil of razor wire.
static func yard_wall(k: PartKit, length: float, t := 1.0) -> void:
	var conc := Color(0.2, 0.2, 0.19)
	var n := int(length / 3.0)
	for i in n + 1:
		var x := minf(i * 3.0, length - 0.2)
		for sz: float in [-1.0, 1.0]:
			k.box("paint_matte", conc.darkened(0.08), Vector3(x, 1.95, sz * (t * 0.5 + 0.05)), Vector3(0.4, 3.9, 0.1))
			k.box("paint_matte", conc.darkened(0.35), Vector3(x + 0.3, 3.3, sz * (t * 0.5 + 0.002)), Vector3(0.05, 0.9, 0.004))   # stain
		k.box("metal_dark", Color(0.1, 0.09, 0.08), Vector3(x, 4.25, t * 0.35), Vector3(0.05, 0.5, 0.05), Basis(Vector3.RIGHT, 0.5))
	k.box("paint_matte", conc.lightened(0.05), Vector3(length * 0.5, 4.04, 0), Vector3(length, 0.08, t + 0.16))
	k.box("paint_matte", conc.darkened(0.3), Vector3(length * 0.5, 3.99, 0), Vector3(length, 0.02, t + 0.18))
	var coil := PackedVector3Array()
	var turns := int(length / 0.35)
	for j in turns * 8 + 1:
		var a := j * TAU / 8.0
		coil.append(Vector3(j * length / (turns * 8.0), 4.5 + sin(a) * 0.25, t * 0.5 + cos(a) * 0.25))
	k.tube("metal", Color(0.35, 0.35, 0.34), coil, 0.005, 3, false)


## The dock's back gate (origin on the ground at the middle of the opening, `w` m wide, `h` tall, the road side +z):
## two leaves of corrugated sheet in welded box frames with diagonal braces, chained and padlocked where they meet,
## a wicket door in the left leaf, heavy posts in concrete collars, a yellow and black kerb stripe along the foot.
static func sheet_gate(k: PartKit, w: float, h: float) -> void:
	var frame := Color(0.06, 0.07, 0.07)
	var sheet := Color(0.1, 0.13, 0.12)
	for s: float in [-1.0, 1.0]:
		k.box("paint", frame, Vector3(s * (w * 0.5 + 0.15), h * 0.55, 0), Vector3(0.3, h * 1.1, 0.3))
		k.box("paint_matte", Color(0.25, 0.25, 0.24), Vector3(s * (w * 0.5 + 0.15), 0.1, 0), Vector3(0.6, 0.2, 0.6))
		var cx := s * w * 0.25
		var lw := w * 0.5 - 0.04
		for i in int(lw / 0.2):   # corrugated sheet, vertical
			var x := cx - lw * 0.5 + 0.1 + i * 0.2
			k.box("paint_matte", sheet.darkened(0.15 * float(i % 2)), Vector3(x, h * 0.5, 0.2 - 0.03 * float(i % 2)), Vector3(0.12, h - 0.2, 0.01))
		k.box("paint_matte", sheet.darkened(0.4), Vector3(cx, h * 0.5, 0.16), Vector3(lw, h - 0.2, 0.01))   # the sheet's back
		for y: float in [0.08, h * 0.5, h - 0.08]:
			k.box("paint", frame, Vector3(cx, y, 0.23), Vector3(lw, 0.08, 0.06))
		for e: float in [-1.0, 1.0]:
			k.box("paint", frame, Vector3(cx + e * (lw * 0.5 - 0.04), h * 0.5, 0.23), Vector3(0.08, h, 0.06))
		for half: float in [0.25, 0.75]:   # diagonal braces in each half
			var a := Vector3(cx - lw * 0.5 + 0.08, h * (half - 0.25) + 0.08, 0.235)
			var b := Vector3(cx + lw * 0.5 - 0.08, h * (half + 0.25) - 0.08, 0.235)
			if s > 0.0:
				a.x = cx + lw * 0.5 - 0.08
				b.x = cx - lw * 0.5 + 0.08
			k.box("paint", frame, (a + b) * 0.5, Vector3(0.06, (b - a).length(), 0.05), Basis(Vector3.BACK, atan2(-(b - a).x, (b - a).y)))
	# The wicket door in the left leaf: its frame, hinges and handle.
	var wx := -w * 0.25
	for e: float in [-0.45, 0.45]:
		k.box("paint", frame.lightened(0.05), Vector3(wx + e, 1.0, 0.26), Vector3(0.05, 2.0, 0.03))
	k.box("paint", frame.lightened(0.05), Vector3(wx, 2.0, 0.26), Vector3(0.95, 0.05, 0.03))
	k.box("metal", Color(0.4, 0.4, 0.38), Vector3(wx + 0.35, 1.0, 0.29), Vector3(0.03, 0.15, 0.03))
	# Chain and padlock where the leaves meet.
	for i in 8:
		var y := 1.0 + i * 0.05
		k.torus("metal", Color(0.4, 0.4, 0.38), Vector3(0, y, 0.3), Vector3(1, 0, 0) if i % 2 == 0 else Vector3(0, 0, 1), 0.03, 0.006, 8, 4)
	k.box("cast", Color(0.42, 0.36, 0.2), Vector3(0, 0.93, 0.31), Vector3(0.07, 0.07, 0.03))
	for i in int(w / 0.5):   # kerb stripe
		k.box("paint_matte", Color(0.45, 0.32, 0.02) if i % 2 == 0 else Color(0.02, 0.02, 0.02), Vector3(-w * 0.5 + 0.25 + i * 0.5, 0.06, 0.4),
			Vector3(0.5, 0.12, 0.2))


## A concrete quay face (origin on its top edge at the start, the water to +x, running along −z for `length` m, the
## face going down past the water at `water_y`): cast panels with joints, a green-black weed band and barnacles
## where the tide washes it, rust runs under old fittings, tyre fenders on chains, mooring rings, and a steel ladder
## in a recess every 15 m.
static func quay_face(k: PartKit, length: float, water_y: float) -> void:
	var conc := Color(0.1, 0.1, 0.095)
	var bottom := water_y - 0.8
	k.box("raw", conc, Vector3(0.05, (bottom) * 0.5, -length * 0.5), Vector3(0.1, -bottom, length))
	var j := 0.0
	while j <= length:
		k.box("raw", conc.darkened(0.45), Vector3(0.101, bottom * 0.5, -j), Vector3(0.004, -bottom, 0.02))
		j += 3.0
	k.box("raw", Color(0.04, 0.06, 0.04), Vector3(0.102, water_y + 0.3, -length * 0.5), Vector3(0.004, 0.65, length))
	k.box("raw", Color(0.12, 0.13, 0.1), Vector3(0.103, water_y + 0.7, -length * 0.5), Vector3(0.002, 0.2, length))
	var z := -3.0
	var i := 0
	while z > -length + 1.0:
		var t := Vector3(0.28, -0.75, z)
		k.cyl("metal_dark", Color(0.12, 0.08, 0.06), Vector3(0.1, -0.12, z), Vector3(0.16, -0.12, z), 0.03, -1.0, 8)
		k.tube("metal_dark", Color(0.13, 0.1, 0.08), PackedVector3Array([Vector3(0.16, -0.12, z), Vector3(0.24, -0.4, z)]), 0.012, 4, false)
		k.torus("rubber", Color(0.025, 0.025, 0.025), t, Vector3(1, 0, 0), 0.32, 0.1, 16, 8)
		k.box("raw", Color(0.2, 0.1, 0.05), Vector3(0.102, -0.5, z), Vector3(0.002, 0.6, 0.06))
		if i % 3 == 1:   # a mooring ring
			k.torus("metal_dark", Color(0.1, 0.08, 0.06), Vector3(0.16, -0.3, z - 1.5), Vector3(0, 0, 1), 0.1, 0.016, 12)
			k.cyl("metal_dark", Color(0.1, 0.08, 0.06), Vector3(0.1, -0.2, z - 1.5), Vector3(0.16, -0.2, z - 1.5), 0.02, -1.0, 6)
		z -= 6.0
		i += 1
	z = -7.5
	while z > -length + 1.0:   # ladders: two stringers bent over the top, rungs down to below the water
		for s: float in [-0.22, 0.22]:
			k.tube("metal_dark", Color(0.14, 0.12, 0.1), PackedVector3Array([Vector3(-0.25, 0.0, z + s), Vector3(-0.25, 0.35, z + s),
				Vector3(0.12, 0.35, z + s), Vector3(0.16, 0.0, z + s), Vector3(0.16, water_y - 0.5, z + s)]), 0.022, 6, false)
		var y := -0.2
		while y > water_y - 0.4:
			k.cyl("metal_dark", Color(0.16, 0.13, 0.1), Vector3(0.16, y, z - 0.22), Vector3(0.16, y, z + 0.22), 0.016, -1.0, 6)
			y -= 0.3
		z -= 15.0
	k.fine = true
	var rng := RandomNumberGenerator.new()
	rng.seed = int(length * 10.0)
	for b in 50:   # barnacles in the tide band
		var c := Vector3(0.104, water_y + rng.randf_range(0.0, 0.6), -rng.randf_range(0.2, length - 0.2))
		k.blob("cast", Color(0.45, 0.43, 0.38), c, Vector3(0.006, 0.02, 0.02), Basis.IDENTITY, 1.0, 6, 4)
	k.fine = false


## The sea wall along the dock road (origin on the ground at the wall's middle at its start, 1 m thick and 1 m high,
## running along −z for `length` m, the bay to +x): a cast wall in 4 m bays with chamfered joints, a capping beam
## with a worn yellow edge line, scuppers at the foot, and the quay face (see quay_face) down to the water.
static func sea_wall(k: PartKit, length: float, water_y: float) -> void:
	var conc := Color(0.12, 0.12, 0.11)
	k.box("raw", conc, Vector3(0, 0.44, -length * 0.5), Vector3(1.0, 0.88, length))
	k.box("raw", conc.lightened(0.06), Vector3(0.05, 0.94, -length * 0.5), Vector3(1.2, 0.12, length))
	k.box("raw", conc.darkened(0.3), Vector3(-0.555, 0.875, -length * 0.5), Vector3(0.01, 0.01, length))
	var z := 0.0
	while z <= length:
		for s: float in [-1.0, 1.0]:
			k.box("raw", conc.darkened(0.5), Vector3(s * 0.502, 0.44, -z), Vector3(0.004, 0.88, 0.025))
		if z + 2.0 < length:   # a scupper through the wall in each bay
			k.box("raw", Color(0.02, 0.02, 0.02), Vector3(-0.501, 0.07, -z - 2.0), Vector3(0.004, 0.1, 0.3))
			k.box("raw", Color(0.08, 0.1, 0.07), Vector3(0.502, -0.05, -z - 2.0), Vector3(0.004, 0.18, 0.25))
		z += 4.0
	z = 0.3
	while z < length - 0.3:   # the yellow line, worn through in places
		var d := minf(2.2, length - 0.3 - z)
		k.box("paint_matte", Color(0.75, 0.6, 0.12), Vector3(-0.42, 1.0015, -z - d * 0.5), Vector3(0.12, 0.002, d))
		z += 2.6
	k.push(Transform3D(Basis(), Vector3(0.5, 0.88, 0)))
	quay_face(k, length, water_y - 0.88)
	k.pop()
	k.fine = true
	var rng := RandomNumberGenerator.new()
	rng.seed = 17
	for i in 40:
		var c := Vector3(-0.503, rng.randf_range(0.1, 0.8), -rng.randf_range(0.2, length - 0.2))
		k.box("raw", conc.darkened(rng.randf_range(0.2, 0.45)), c, Vector3(0.002, rng.randf_range(0.05, 0.3), rng.randf_range(0.04, 0.4)))
	k.fine = false


## A sodium wall pack (origin on the wall's face at its middle, +x out from the wall): a die-cast housing with fins on
## top and a hinged front frame round the lens, a gasket, two screws, and a conduit running up the wall. The lens
## itself is the caller's glowing box (0.05 × 0.14 × 0.32 at x 0.245, y −0.02), which the blackout dims.
static func wall_pack(k: PartKit) -> void:
	var cast := Color(0.13, 0.13, 0.12)
	k.box("cast", cast, Vector3(0.012, 0, 0), Vector3(0.024, 0.3, 0.44))
	k.blob("cast", cast, Vector3(0.13, 0.01, 0), Vector3(0.11, 0.12, 0.2), Basis.IDENTITY, 0.35, 12, 8)
	for i in 6:
		k.box("cast", cast.darkened(0.2), Vector3(0.12, 0.13, -0.15 + i * 0.06), Vector3(0.16, 0.03, 0.012))
	for s: float in [-1.0, 1.0]:
		k.box("cast", cast.lightened(0.05), Vector3(0.235, -0.02, s * 0.175), Vector3(0.03, 0.18, 0.025))
		k.box("cast", cast.lightened(0.05), Vector3(0.235, -0.02 + s * 0.08, 0), Vector3(0.03, 0.025, 0.37))
		k.bolt(Vector3(0.25, -0.02 + s * 0.08, s * 0.15), Vector3.RIGHT, 0.006)
	k.box("rubber", Color(0.03, 0.03, 0.03), Vector3(0.225, -0.02, 0), Vector3(0.008, 0.16, 0.34))
	k.tube("metal", Color(0.35, 0.35, 0.34), PackedVector3Array([Vector3(0.03, 0.12, 0.1), Vector3(0.03, 1.4, 0.1)]), 0.012, 6)
	for y: float in [0.5, 1.0]:
		k.box("metal", Color(0.4, 0.4, 0.4), Vector3(0.03, y, 0.1), Vector3(0.03, 0.03, 0.04))
