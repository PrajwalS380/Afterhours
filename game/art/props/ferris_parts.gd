class_name FerrisParts
extends RefCounted
## The seafront Ferris wheel, part by part (D-1276), for the Ferris wheel date spot:
##   • the wheel: two outer rims and two inner rings of steel tube, laced together by diagonal struts and ties; the
##     hub, a drum with flanges, bolt circles and the axle through it; spokes from each hub flange to its own rim, so
##     they cross seen from the side; a bulb every few metres round the rim and a pink neon strip on every fourth bay;
##   • the stand: two A-frame towers of lattice truss (chords, rungs and diagonals) leaning in to the axle bearings,
##     on concrete footings, with a service ladder up one leg;
##   • the gondolas: an enamelled cabin with a domed roof, a glazed window band, cream trim, a lamp lit inside, and
##     the hanger yoke to its pivot on the rim. They hang level as the wheel turns (WheelRide keeps them so).
## The wheel turns about its hub's z axis; its frame has the hub at the origin, the rim's bottom at (0, -radius, 0).
## Colours are linear, as the finish shader reads them.

const STEEL := Color(0.42, 0.43, 0.42)
const STEEL_DARK := Color(0.12, 0.12, 0.12)
const CABIN := Color(0.012, 0.07, 0.07)       ## deep sea-green enamel
const TRIM := Color(0.55, 0.48, 0.34)          ## cream
const CONCRETE := Color(0.2, 0.19, 0.18)
const RIM_GAP := 0.6                            ## half the gap between the front and back rims (m)
const SLOTS := 16                               ## gondolas round the wheel


static func _glow(c: Color, energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color(0.3, 0.3, 0.3)
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = energy
	return m


## Where gondola `slot` hangs from, in the wheel's own frame.
static func pivot(slot: int, radius: float) -> Vector3:
	var a := TAU * slot / SLOTS
	return Vector3(sin(a), -cos(a), 0.0) * radius


## Where gondola `slot` hangs as the wheel (hub at `hub`) has turned `angle`: at its pivot, level.
static func hang(slot: int, hub: Vector3, angle: float, radius: float) -> Transform3D:
	return Transform3D(Basis(), hub + Basis(Vector3.BACK, angle) * pivot(slot, radius))


static func wheel(k: PartKit, radius: float) -> void:
	k.custom_mats["bulb"] = _glow(Color(1.0, 0.84, 0.55), 7.0)
	k.custom_mats["neon"] = _glow(Color(0.95, 0.4, 0.85), 4.0)
	var inner := radius * 0.86
	var bays := 64
	for z in [-RIM_GAP, RIM_GAP]:
		k.torus("metal", STEEL, Vector3(0, 0, z), Vector3.BACK, radius, 0.1, bays, 8)
		k.torus("metal", STEEL, Vector3(0, 0, z), Vector3.BACK, inner, 0.07, bays, 6)
	for i in bays:
		var a := TAU * i / bays
		var a2 := TAU * (i + 1) / bays
		var o := Vector3(sin(a), -cos(a), 0)
		var o2 := Vector3(sin(a2), -cos(a2), 0)
		for z in [-RIM_GAP, RIM_GAP]:
			# The rim truss in each face: a rung from inner ring to rim, and a diagonal across the bay.
			k.cyl("metal", STEEL, o * inner + Vector3(0, 0, z), o * radius + Vector3(0, 0, z), 0.035, -1.0, 5, false)
			k.cyl("metal", STEEL, o * inner + Vector3(0, 0, z), o2 * radius + Vector3(0, 0, z), 0.03, -1.0, 5, false)
		if i % 2 == 0:   # ties across the two faces, and a cross brace between them
			k.cyl("metal", STEEL_DARK, o * radius + Vector3(0, 0, -RIM_GAP), o * radius + Vector3(0, 0, RIM_GAP), 0.04, -1.0, 5, false)
			k.cyl("metal", STEEL_DARK, o * inner + Vector3(0, 0, -RIM_GAP), o2 * radius + Vector3(0, 0, RIM_GAP), 0.025, -1.0, 4, false)
		# Bulbs on the rim's outer face, and a neon strip on every fourth bay.
		k.blob("bulb", Color(1, 1, 1), o * (radius + 0.12) + Vector3(0, 0, RIM_GAP + 0.05), Vector3.ONE * 0.16, Basis.IDENTITY, 1.0, 6, 4)
	# Neon rings round both faces of the rim and the inner ring (the wheel's outline at night).
	for z in [-RIM_GAP - 0.1, RIM_GAP + 0.1]:
		k.torus("neon", Color(1, 1, 1), Vector3(0, 0, z), Vector3.BACK, radius - 0.16, 0.05, bays, 6)
		k.torus("bulb", Color(1, 1, 1), Vector3(0, 0, z), Vector3.BACK, inner + 0.1, 0.03, bays, 5)
	# The hub: a drum, flanges with bolt circles, and the axle running through to the bearings.
	k.cyl("metal", STEEL, Vector3(0, 0, -1.0), Vector3(0, 0, 1.0), 0.75, -1.0, 20)
	k.cyl("metal_dark", STEEL_DARK, Vector3(0, 0, -3.4), Vector3(0, 0, 3.4), 0.28, -1.0, 14)
	for z in [-1.05, 1.05]:
		k.annulus("metal", STEEL, Vector3(0, 0, z), Vector3.BACK, 0.3, 1.25, 0.08, 28)
		for b in 12:
			var ba := TAU * b / 12.0
			k.bolt(Vector3(cos(ba), sin(ba), 0) * 1.05 + Vector3(0, 0, z + signf(z) * 0.04), Vector3(0, 0, signf(z)), 0.035)
	# Spokes: from each flange to the far side's ring, so front and back spokes cross (a tension wheel).
	var spokes := 24
	for i in spokes:
		var a := TAU * (i + 0.5) / spokes
		var o := Vector3(sin(a), -cos(a), 0)
		var ha := a + (PI / spokes if i % 2 == 0 else -PI / spokes)
		var h := Vector3(sin(ha), -cos(ha), 0) * 1.15
		var hz := -1.05 if i % 2 == 0 else 1.05
		var from := h + Vector3(0, 0, hz)
		var to := o * inner + Vector3(0, 0, -hz * RIM_GAP / 1.05)
		k.cyl("metal", STEEL, from, to, 0.045, -1.0, 6, false)
		k.cyl("bulb", Color(1, 1, 1), from.lerp(to, 0.12) + Vector3(0, 0, signf(hz) * 0.06), to + Vector3(0, 0, signf(hz) * 0.06), 0.018, -1.0, 4, false)   # LED strip
	# The pivots: a short pin across the two rims at every gondola, with a bracket each side.
	for s in SLOTS:
		var p := pivot(s, radius)
		k.cyl("metal_dark", STEEL_DARK, p + Vector3(0, 0, -RIM_GAP - 0.1), p + Vector3(0, 0, RIM_GAP + 0.1), 0.06, -1.0, 8)
		for z in [-RIM_GAP, RIM_GAP]:
			k.box("metal", STEEL, p * 0.995 + Vector3(0, 0, z), Vector3(0.3, 0.3, 0.06), Basis(Vector3.BACK, TAU * s / SLOTS))


## The two A-frame towers, in the stand's frame: the axle at (0, hub_y, 0), feet on y = 0, wheel plane z = 0.
static func stand(k: PartKit, hub_y: float) -> void:
	for side in [-1.0, 1.0]:
		var top := Vector3(0, hub_y, side * 3.2)
		for leg in [-1.0, 1.0]:
			var foot := Vector3(leg * hub_y * 0.42, 0.0, side * 4.6)
			_truss_leg(k, foot, top, 0.55)
			k.box("raw", CONCRETE, foot + Vector3(0, 0.3, 0), Vector3(1.8, 0.6, 1.8))           # footing
			for bx in [-0.6, 0.6]:
				for bz in [-0.6, 0.6]:
					k.bolt(foot + Vector3(bx, 0.6, bz), Vector3.UP, 0.04)
		# A tie across the two legs, a third of the way up.
		var lo_a := Vector3(-hub_y * 0.42, 0, side * 4.6).lerp(top, 0.33)
		var lo_b := Vector3(hub_y * 0.42, 0, side * 4.6).lerp(top, 0.33)
		k.cyl("metal", STEEL, lo_a, lo_b, 0.14, -1.0, 10)
		# The bearing housing at the top.
		k.cyl("metal_dark", STEEL_DARK, top + Vector3(0, 0, -0.35), top + Vector3(0, 0, 0.35), 0.55, -1.0, 16)
		k.box("metal", STEEL, top + Vector3(0, -0.6, 0), Vector3(1.6, 0.25, 0.9))
	# A service ladder up one leg (rails and rungs).
	var f := Vector3(-hub_y * 0.42, 0, -4.6) + Vector3(0.0, 0.0, -0.45)
	var t := Vector3(0, hub_y - 1.0, -3.2) + Vector3(0.0, 0.0, -0.45)
	var across := Vector3(1, 0, 0) * 0.22
	k.cyl("metal", STEEL, f - across, t - across, 0.025, -1.0, 5)
	k.cyl("metal", STEEL, f + across, t + across, 0.025, -1.0, 5)
	var rungs := int((t - f).length() / 0.3)
	for r in rungs:
		var p := f.lerp(t, (r + 0.5) / rungs)
		k.cyl("metal", STEEL, p - across, p + across, 0.015, -1.0, 4, false)


## A lattice truss leg of square section `w` from `a` to `b`: four chords, rungs and diagonals on each face.
static func _truss_leg(k: PartKit, a: Vector3, b: Vector3, w: float) -> void:
	var d := (b - a).normalized()
	var s := d.cross(Vector3.BACK).normalized()
	if s.length() < 0.1:
		s = Vector3.RIGHT
	var t := d.cross(s).normalized()
	var corners := [(s + t) * w * 0.5, (s - t) * w * 0.5, (-s - t) * w * 0.5, (-s + t) * w * 0.5]
	for c: Vector3 in corners:
		k.cyl("metal", STEEL, a + c, b + c, 0.06, -1.0, 6)
	var n := int((b - a).length() / 1.1)
	for i in n + 1:
		var p := a.lerp(b, float(i) / n)
		var p2 := a.lerp(b, float(i + 1) / n)
		for j in 4:
			var c0: Vector3 = corners[j]
			var c1: Vector3 = corners[(j + 1) % 4]
			k.cyl("metal", STEEL, p + c0, p + c1, 0.03, -1.0, 4, false)
			if i < n:
				k.cyl("metal", STEEL, p + c0, p2 + c1, 0.025, -1.0, 4, false)


## One gondola, hanging from its pivot at the origin: the yoke, the cabin below it.
static func gondola(k: PartKit) -> void:
	k.custom_mats["lamp"] = _glow(Color(1.0, 0.78, 0.5), 2.0)
	k.custom_mats["room"] = _glow(Color(1.0, 0.7, 0.42), 0.45)   # the lamp's light on the inside walls, seen through the glass
	var top := -1.1                  # roof peak below the pivot
	# Hanger: two flat bars from the pin down to the roof, and a cross bar.
	for z in [-0.45, 0.45]:
		k.box("metal", STEEL, Vector3(0, top * 0.5, z), Vector3(0.12, -top, 0.05))
	k.cyl("metal_dark", STEEL_DARK, Vector3(0, -0.05, -0.55), Vector3(0, -0.05, 0.55), 0.07, -1.0, 8)
	# Domed roof with a finial and a cream band.
	k.blob("paint", CABIN, Vector3(0, top - 0.25, 0), Vector3(1.05, 0.3, 0.85), Basis.IDENTITY, 0.45, 18, 8)
	k.cyl("paint", TRIM, Vector3(0, top + 0.02, 0), Vector3(0, top + 0.18, 0), 0.06, 0.03, 8)
	k.box("paint", TRIM, Vector3(0, top - 0.48, 0), Vector3(2.0, 0.07, 1.6))
	# Body: low walls, a window band of dark glass between corner posts, a floor pan.
	var y0 := top - 2.4
	k.box("paint", CABIN, Vector3(0, y0 + 0.45, 0), Vector3(1.9, 0.9, 1.5))
	k.box("paint", TRIM, Vector3(0, y0 + 0.92, 0), Vector3(1.94, 0.06, 1.54))
	k.box("glass", Color(0.06, 0.08, 0.1, 0.55), Vector3(0, y0 + 1.45, 0), Vector3(1.86, 1.0, 1.46))
	for cx in [-0.92, 0.92]:
		for cz in [-0.72, 0.72]:
			k.box("paint", CABIN, Vector3(cx, y0 + 1.45, cz), Vector3(0.07, 1.04, 0.07))
	k.box("metal_dark", STEEL_DARK, Vector3(0, y0 - 0.04, 0), Vector3(1.8, 0.08, 1.4))
	k.box("room", Color(1, 1, 1), Vector3(0, y0 + 1.42, 0), Vector3(1.7, 0.9, 1.3))
	# Inside: the lamp under the roof and two bench backs seen through the glass.
	k.blob("lamp", Color(1, 1, 1), Vector3(0, y0 + 1.85, 0), Vector3.ONE * 0.08, Basis.IDENTITY, 1.0, 8, 5)
	for z in [-0.55, 0.55]:
		k.box("wood", Color(0.12, 0.07, 0.035), Vector3(0, y0 + 0.75, z), Vector3(1.5, 0.5, 0.08))


## The cabin you ride in, from the inside (D-1387): `hx`/`hz` = half the floor. Low enamel walls panelled and riveted
## with a kick plate at the foot and a rounded cream cap rail along the top; window posts and a centre mullion each
## side with a rubber gasket round the glass; a chromed safety bar across every window; a ribbed cream ceiling with a
## caged lamp; two upholstered benches (maroon vinyl seat and back cushions, piping, a steel frame) facing each
## other; the door on +x with its hinges, a latch handle and a lock; a capacity plate; the hanger post and arm over
## the roof. Origin on the floor at the middle. The collision boxes and the glass stay the map's.
static func cabin_inside(k: PartKit, hx: float, hz: float) -> void:
	var green := Color(0.035, 0.13, 0.13)
	var cream := Color(0.6, 0.53, 0.38)
	var bright := Color(0.72, 0.72, 0.7)       # chrome as light "paint": bare metal reads black at night
	var wall_h := 0.9
	# walls: inner skin panels with rivets, a kick plate, the cap rail
	for s in [-1.0, 1.0]:
		for along_x in [true, false]:
			var half := hx if along_x else hz
			var inner: float = (hz if along_x else hx) * s
			var n := Vector3(0, 0, -s) if along_x else Vector3(-s, 0, 0)
			var u := Vector3.RIGHT if along_x else Vector3.BACK
			var face := (Vector3(0, 0, inner) if along_x else Vector3(inner, 0, 0)) + n * 0.004
			var panels := 2 if along_x else 1
			for p in panels:
				var pw := (half * 2.0 - 0.08) / panels
				var pc := face + u * (-half + 0.04 + pw * (p + 0.5))
				k.box("paint", green.lightened(0.04), pc + Vector3(0, 0.5, 0), Vector3(pw - 0.06, 0.62, 0.008), _rb(n))
				for r in 6:
					for rr in [0.2, 0.8]:
						var t := float(r) / 5.0
						k.box("paint", green.darkened(0.25), pc + u * ((t - 0.5) * (pw - 0.14)) + Vector3(0, rr * 0.62 + 0.19, 0) + n * 0.006,
							Vector3(0.012, 0.012, 0.006), _rb(n))
			k.box("paint", bright.darkened(0.3), face + Vector3(0, 0.08, 0) + n * 0.004, Vector3(half * 2.0, 0.14, 0.006), _rb(n))   # kick plate
			k.tube("paint", cream, PackedVector3Array([face - u * half + Vector3(0, wall_h + 0.02, 0) + n * 0.02,
				face + u * half + Vector3(0, wall_h + 0.02, 0) + n * 0.02]), 0.035, 10)
			# window: gasket round the opening, a safety bar on two stand-offs
			var gy := wall_h + 0.06
			var gt := 2.12
			for y in [gy, gt]:
				k.box("rubber", Color(0.03, 0.03, 0.03), face + Vector3(0, y, 0) - n * 0.24, Vector3(half * 2.0, 0.03, 0.03), _rb(n))
			var bar_y := 1.22
			k.tube("paint", bright, PackedVector3Array([face - u * (half - 0.12) + Vector3(0, bar_y, 0) + n * 0.05,
				face + u * (half - 0.12) + Vector3(0, bar_y, 0) + n * 0.05]), 0.016, 8)
			for e in [-1.0, 1.0]:
				k.cyl("paint", bright, face + u * e * (half - 0.16) + Vector3(0, bar_y, 0) - n * 0.24, face + u * e * (half - 0.16) + Vector3(0, bar_y, 0) + n * 0.05, 0.012, -1.0, 6)
			if along_x:   # centre mullion
				k.box("paint", green, face + Vector3(0, (gy + gt) * 0.5, 0) - n * 0.22, Vector3(0.05, gt - gy, 0.05), _rb(n))
	# corner posts: rounded cream-capped tubes in the glass corners
	for cx in [-1.0, 1.0]:
		for cz in [-1.0, 1.0]:
			var c := Vector3(cx * (hx + 0.25), 0, cz * (hz + 0.25))
			k.cyl("paint", green, c + Vector3(0, 0.9, 0), c + Vector3(0, 2.15, 0), 0.04, -1.0, 10)
	# ceiling: ribs and the caged lamp (the glow ball and light are the map's)
	k.box("paint", cream.darkened(0.1), Vector3(0, 2.135, 0), Vector3(hx * 2 + 0.5, 0.01, hz * 2 + 0.5))
	for i in 5:
		var x := lerpf(-hx, hx, i / 4.0)
		k.box("paint", cream.darkened(0.25), Vector3(x, 2.11, 0), Vector3(0.04, 0.04, hz * 2 + 0.5))
	k.cyl("paint", bright.darkened(0.2), Vector3(0, 2.13, 0), Vector3(0, 2.16, 0), 0.08, -1.0, 12)
	for i in 6:
		var a := TAU * i / 6.0
		var p := PackedVector3Array()
		for j in 6:
			var t := float(j) / 5.0
			var r := sin(t * PI) * 0.1 + 0.02
			p.append(Vector3(cos(a) * r, 2.13 - t * 0.12, sin(a) * r))
		k.tube("paint", Color(0.15, 0.15, 0.15), p, 0.003, 4, false)
	# benches: steel frame, maroon vinyl cushions with piping, a back cushion against the wall
	var vinyl := Color(0.24, 0.04, 0.04)
	for s in [-1.0, 1.0]:
		var zc: float = s * 0.62
		for x in [-0.7, 0.7]:
			k.box("paint", Color(0.16, 0.16, 0.16), Vector3(x, 0.19, zc), Vector3(0.04, 0.38, 0.36))
		k.box("paint", Color(0.16, 0.16, 0.16), Vector3(0, 0.36, zc), Vector3(1.6, 0.03, 0.38))
		k.blob("leather", vinyl, Vector3(0, 0.43, zc), Vector3(0.79, 0.055, 0.2), Basis.IDENTITY, 0.25, 14, 6)
		k.tube("leather", vinyl.darkened(0.4), PackedVector3Array([Vector3(-0.78, 0.43, zc - s * 0.19), Vector3(0.78, 0.43, zc - s * 0.19)]), 0.008, 5)
		for i in 2:
			k.blob("leather", vinyl.lightened(0.04 * i), Vector3(-0.39 + i * 0.78, 0.68, s * (hz - 0.06)), Vector3(0.37, 0.19, 0.05),
				Basis(Vector3.RIGHT, s * 0.08), 0.25, 12, 6)
	# the door on +x: hinge knuckles, a latch handle, a keyed lock, its seam
	var dx := hx - 0.006
	for z in [-0.42, 0.42]:
		k.box("paint", green.darkened(0.4), Vector3(dx, 0.48, z), Vector3(0.004, 0.86, 0.01))
	for y in [0.2, 0.75]:
		k.cyl("paint", bright.darkened(0.2), Vector3(dx - 0.01, y - 0.05, -0.42), Vector3(dx - 0.01, y + 0.05, -0.42), 0.012, -1.0, 8)
	k.box("paint", bright, Vector3(dx - 0.03, 0.72, 0.32), Vector3(0.02, 0.025, 0.14))
	k.cyl("paint", bright, Vector3(dx - 0.002, 0.72, 0.39), Vector3(dx - 0.03, 0.72, 0.39), 0.012, -1.0, 8)
	k.cyl("paint", Color(0.6, 0.48, 0.2), Vector3(dx, 0.62, 0.36), Vector3(dx - 0.012, 0.62, 0.36), 0.015, -1.0, 10)
	# capacity plate on the −x wall
	k.box("paint", cream, Vector3(-hx + 0.008, 0.78, 0), Vector3(0.004, 0.08, 0.2))
	k.box("paint", Color(0.1, 0.1, 0.1), Vector3(-hx + 0.011, 0.78, 0), Vector3(0.002, 0.03, 0.14))
	# hanger post and the arm out to the rim, a bolted bracket where they meet
	k.cyl("paint", STEEL, Vector3(0, 2.2, 0), Vector3(0, 3.42, 0), 0.07, -1.0, 10)
	k.box("paint", STEEL.darkened(0.2), Vector3(0, 2.28, 0), Vector3(0.3, 0.04, 0.3))
	for bx in [-0.11, 0.11]:
		for bz in [-0.11, 0.11]:
			k.cyl("paint", STEEL_DARK, Vector3(bx, 2.3, bz), Vector3(bx, 2.33, bz), 0.015, -1.0, 6)
	k.tube("paint", STEEL, PackedVector3Array([Vector3(0, 3.4, -0.05), Vector3(0, 3.4, 6.0)]), 0.09, 10)
	k.box("paint", STEEL.darkened(0.2), Vector3(0, 3.4, 0), Vector3(0.26, 0.26, 0.26))


## A right-handed box basis whose z runs along `n` (x then lies along the wall).
static func _rb(n: Vector3) -> Basis:
	return Basis(Vector3.UP.cross(n), Vector3.UP, n)


# ---------------------------------------------------------------- the fair below (D-1408)

## A fair stall 3 × 2.5 m (origin at its foot centre, the counter +z): a timber booth on a low deck, corner posts,
## a plywood back, a counter with a lit edge, a striped canvas awning sloping out over the front with a scalloped
## valance, a bulb string along it, stock on the shelves (jars, soft toys, balloons), a hand-painted header board in
## the stall colour, a gas cylinder and crates behind.
static func fair_stall(k: PartKit, col: Color, seed: int) -> void:
	k.custom_mats["bulb"] = _glow(Color(1.0, 0.82, 0.5), 6.0)
	k.custom_mats["edge"] = _glow(col, 2.2)
	k.custom_mats["inside"] = _glow(Color(1.0, 0.66, 0.36), 0.42)   # the bulbs' light on the back wall and counter (D-1603)
	var wood := Color(0.16, 0.1, 0.05)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	k.box("wood", wood.darkened(0.3), Vector3(0, 0.06, 0), Vector3(3.0, 0.12, 2.5))
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			k.box("wood", wood, Vector3(sx * 1.45, 1.2, sz * 1.2), Vector3(0.08, 2.4, 0.08))
		k.box("wood", wood.lightened(0.05), Vector3(sx * 1.47, 1.2, 0), Vector3(0.02, 2.2, 2.4))   # side boards
	k.box("wood", wood.lightened(0.08), Vector3(0, 1.25, -1.22), Vector3(2.9, 2.3, 0.03))   # back
	k.box("inside", Color.WHITE, Vector3(0, 1.35, -1.2), Vector3(2.8, 1.9, 0.02))
	k.box("inside", Color.WHITE, Vector3(0, 0.999, 1.05), Vector3(2.9, 0.006, 0.4))
	k.box("wood", col.darkened(0.5), Vector3(0, 0.5, 1.15), Vector3(2.9, 0.9, 0.05))   # counter front, painted
	k.box("wood", wood.lightened(0.15), Vector3(0, 0.97, 1.05), Vector3(3.0, 0.05, 0.45))   # counter top
	k.box("edge", col, Vector3(0, 0.94, 1.28), Vector3(2.9, 0.03, 0.01))
	for s in 2:   # shelves of stock
		var y := 1.3 + s * 0.45
		k.box("wood", wood.lightened(0.1), Vector3(0, y, -1.0), Vector3(2.8, 0.03, 0.36))
		var x := -1.3
		while x < 1.3:
			var c := Color.from_hsv(rng.randf(), 0.7, 0.6)
			if (seed + s) % 2 == 0:
				k.cyl("glass", c, Vector3(x, y + 0.015, -1.0), Vector3(x, y + 0.2, -1.0), 0.06, -1.0, 8)
				k.cyl("paint", Color(0.5, 0.4, 0.1), Vector3(x, y + 0.2, -1.0), Vector3(x, y + 0.23, -1.0), 0.062, -1.0, 8)
				x += 0.16
			else:
				k.blob("cloth", c, Vector3(x + 0.1, y + 0.14, -1.0), Vector3(0.1, 0.13, 0.08), Basis(Vector3.UP, rng.randf() - 0.5), 0.8, 8, 6)
				x += 0.24
	# The awning: alternating stripes, sloping out and down over the counter, a scalloped valance.
	var slope := Basis(Vector3.RIGHT, 0.32)
	var stripes := 10
	for i in stripes:
		var sc := col if i % 2 == 0 else Color(0.75, 0.74, 0.7)
		var x := -1.5 + (i + 0.5) * 3.0 / float(stripes)
		k.box("fabric", sc, Vector3(x, 2.55, 0.2), Vector3(3.0 / float(stripes), 0.02, 2.9), slope)
		for v in 2:   # valance scallops
			k.blob("fabric", sc, Vector3(x - 0.075 + v * 0.15, 2.04, 1.62), Vector3(0.075, 0.09, 0.01), Basis(), 0.9, 8, 4)
	for i in 9:
		k.box("bulb", Color.WHITE, Vector3(-1.4 + i * 0.35, 2.0, 1.6), Vector3(0.05, 0.06, 0.05))
	k.box("paint", col.darkened(0.2), Vector3(0, 2.4, -1.25), Vector3(2.4, 0.5, 0.04))   # header board
	k.box("paint", Color(0.85, 0.8, 0.6), Vector3(0, 2.4, -1.22), Vector3(1.8, 0.08, 0.01))
	k.cyl("paint", Color(0.5, 0.08, 0.05), Vector3(1.75, 0, -0.9), Vector3(1.75, 0.6, -0.9), 0.15, -1.0, 12)   # gas cylinder
	k.box("wood", wood.darkened(0.1), Vector3(-1.8, 0.2, -0.8), Vector3(0.5, 0.4, 0.4))


## A visitor seen from the wheel (feet at the origin, facing +Z): legs mid-step, shirt or kurta, arms, head and hair.
## Only ever 15 m away or more.
static func visitor(k: PartKit, look: int) -> void:
	var top: Color = [Color(0.55, 0.5, 0.42), Color(0.12, 0.3, 0.42), Color(0.5, 0.3, 0.1), Color(0.4, 0.14, 0.34)][look]
	var low: Color = [Color(0.08, 0.09, 0.14), Color(0.3, 0.27, 0.22), Color(0.1, 0.1, 0.11), Color(0.42, 0.36, 0.2)][look]
	var skin := Color(0.36, 0.22, 0.14)
	for s: float in [-1.0, 1.0]:
		k.tube("fabric", low, PackedVector3Array([Vector3(s * 0.09, 0.05, s * 0.14), Vector3(s * 0.1, 0.45, s * 0.07), Vector3(s * 0.08, 0.88, 0)]), [0.055, 0.065, 0.085], 7)
		k.box("fabric", low.darkened(0.5), Vector3(s * 0.09, 0.03, s * 0.14 + 0.05), Vector3(0.09, 0.06, 0.25))
		k.tube("fabric", top, PackedVector3Array([Vector3(s * 0.19, 1.4, 0), Vector3(s * 0.25, 1.12, -s * 0.05), Vector3(s * 0.23, 0.88, -s * 0.12 + 0.05)]), [0.055, 0.045, 0.04], 6)
		k.blob("fabric", skin, Vector3(s * 0.23, 0.83, -s * 0.12 + 0.06), Vector3(0.04, 0.06, 0.04), Basis(), 0.9, 6, 4)
	k.lathe("fabric", top, Vector3(0, 0.78 if look % 2 == 0 else 0.6, 0), Vector3.UP, PackedVector2Array([Vector2(0.19, 0.0), Vector2(0.17, 0.22), Vector2(0.19, 0.5), Vector2(0.15, 0.66), Vector2(0.06, 0.72)] if look % 2 == 0
		else [Vector2(0.23, 0.0), Vector2(0.17, 0.4), Vector2(0.19, 0.68), Vector2(0.15, 0.84), Vector2(0.06, 0.9)]), 10)
	k.cyl("fabric", skin, Vector3(0, 1.45, 0), Vector3(0, 1.56, 0.01), 0.05, -1.0, 7)
	k.blob("fabric", skin, Vector3(0, 1.64, 0.015), Vector3(0.085, 0.115, 0.095), Basis(), 0.95, 9, 7)
	k.blob("fabric", Color(0.03, 0.025, 0.02), Vector3(0, 1.68, -0.015), Vector3(0.095, 0.1, 0.1) if look % 2 == 0 else Vector3(0.1, 0.13, 0.11), Basis(), 0.95, 9, 7)


## A round-headed street tree seen from far (trunk foot at the origin): a forked trunk and clumps of leaves.
static func far_tree(k: PartKit) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 91
	k.tube("wood", Color(0.12, 0.09, 0.06), PackedVector3Array([Vector3.ZERO, Vector3(0.1, 1.6, 0), Vector3(0.0, 3.4, 0.1)]), [0.2, 0.15, 0.1], 7)
	for i in 13:
		var a := i * 2.4
		var reach := sqrt(i / 13.0) * 2.0
		var c := Color(0.05, 0.11, 0.04).lerp(Color(0.1, 0.16, 0.06), rng.randf())
		k.blob("fabric", c, Vector3(cos(a) * reach, 4.6 - reach * 0.45 + rng.randf_range(-0.3, 0.3), sin(a) * reach), Vector3(1.05, 0.8, 1.05) * rng.randf_range(0.8, 1.15), Basis(Vector3.UP, a), 0.75, 8, 6)


## Strings of bulbs over the two streets of stalls, on poles, and a lit gate where they start.
static func light_strings(k: PartKit) -> void:
	k.custom_mats["bulb"] = _glow(Color(1.0, 0.8, 0.5), 5.0)
	k.custom_mats["gate"] = _glow(Color(1.0, 0.45, 0.62), 2.4)
	var pole := Color(0.3, 0.3, 0.32)
	var spans := []
	for i in 7:
		spans.append([Vector3(0.6, 4.6, -11.5 - i * 7.6), Vector3(7.4, 4.6, -11.5 - i * 7.6)])
	for i in 5:
		spans.append([Vector3(12.8 + i * 7.0, 4.6, -13.2), Vector3(12.8 + i * 7.0, 4.6, -6.8)])
	for sp: Array in spans:
		for e: Vector3 in sp:
			k.cyl("metal", pole, Vector3(e.x, 0, e.z), e + Vector3(0, 0.1, 0), 0.05, 0.035, 8)
		var pts := PackedVector3Array()
		for q in 13:
			var t := q / 12.0
			pts.append((sp[0] as Vector3).lerp(sp[1], t) - Vector3(0, 0.55 * 4.0 * t * (1.0 - t), 0))
			if q > 0 and q < 12:
				k.box("bulb", Color.WHITE, pts[q] - Vector3(0, 0.08, 0), Vector3(0.09, 0.11, 0.09))
		k.tube("metal", Color(0.03, 0.03, 0.03), pts, 0.01, 4, false)
	for s: float in [-1.0, 1.0]:   # the gate
		k.cyl("metal", pole, Vector3(4.0 + s * 3.2, 0, -8.6), Vector3(4.0 + s * 3.2, 5.0, -8.6), 0.12, -1.0, 10)
	var arc := PackedVector3Array()
	for q in 17:
		var a := PI * q / 16.0
		arc.append(Vector3(4.0 + cos(a) * 3.2, 5.0 + sin(a) * 1.4, -8.6))
	k.tube("gate", Color.WHITE, arc, 0.07, 8)


## The carousel (origin at its foot centre): a round deck on a stepped plinth, a fluted central column, a conical
## canopy in coloured panels with a mirrored rounding board ringed with bulbs, brass poles with horses (painted
## bodies, heads, saddles) rising and falling, a lit crown on top.
static func carousel(k: PartKit) -> void:
	k.custom_mats["bulb"] = _glow(Color(1.0, 0.8, 0.45), 6.0)
	k.custom_mats["board"] = _glow(Color(1.0, 0.55, 0.3), 1.6)
	k.cyl("paint", Color(0.2, 0.06, 0.05), Vector3(0, 0, 0), Vector3(0, 0.3, 0), 5.2, -1.0, 32)
	k.cyl("wood", Color(0.25, 0.15, 0.06), Vector3(0, 0.3, 0), Vector3(0, 0.38, 0), 5.0, -1.0, 32)
	k.cyl("paint", Color(0.55, 0.45, 0.25), Vector3(0, 0.38, 0), Vector3(0, 3.6, 0), 0.6, 0.5, 16)
	var panels := 16
	for i in panels:
		var a := TAU * (i + 0.5) / panels
		var c := Color(0.6, 0.08, 0.06) if i % 2 == 0 else Color(0.75, 0.72, 0.6)
		var mid := Vector3(sin(a) * 2.6, 4.25, cos(a) * 2.6)
		k.box("paint", c, mid, Vector3(2.0 * PI * 5.2 / panels, 0.03, 5.4), Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, 0.42))
	k.cyl("board", Color.WHITE, Vector3(0, 3.35, 0), Vector3(0, 3.85, 0), 5.25, -1.0, 32, false)   # rounding board
	for i in 40:
		var a := TAU * i / 40.0
		k.box("bulb", Color.WHITE, Vector3(sin(a) * 5.3, 3.3, cos(a) * 5.3), Vector3(0.07, 0.07, 0.07))
	k.cyl("bulb", Color.WHITE, Vector3(0, 5.3, 0), Vector3(0, 5.8, 0), 0.25, 0.05, 10)
	for i in 12:
		var a := TAU * i / 12.0
		var r := 4.0 if i % 2 == 0 else 3.0
		var p := Vector3(sin(a) * r, 0, cos(a) * r)
		k.cyl("metal_bright", Color(0.75, 0.55, 0.2), p + Vector3(0, 0.38, 0), p + Vector3(0, 3.35, 0), 0.025, -1.0, 6)
		var hy := 1.3 + 0.3 * sin(i * 1.7)
		var b := Basis(Vector3.UP, a + PI * 0.5)
		var hc: Color = [Color(0.75, 0.74, 0.7), Color(0.1, 0.08, 0.06), Color(0.45, 0.25, 0.1)][i % 3]
		k.blob("paint", hc, p + Vector3(0, hy, 0), Vector3(0.6, 0.22, 0.17), b, 0.7, 10, 6)   # body
		k.blob("paint", hc, p + Vector3(0, hy + 0.35, 0) + b * Vector3(0.55, 0, 0), Vector3(0.12, 0.28, 0.1), b * Basis(Vector3.BACK, -0.5), 0.7, 8, 6)   # neck and head
		k.box("paint", Color(0.5, 0.06, 0.05), p + Vector3(0, hy + 0.22, 0), Vector3(0.3, 0.05, 0.36), b)   # saddle
		for lx: float in [-0.4, 0.4]:
			k.box("paint", hc, p + Vector3(0, hy - 0.35, 0) + b * Vector3(lx, 0, 0), Vector3(0.06, 0.4, 0.06), b * Basis(Vector3.BACK, lx * 0.8))
