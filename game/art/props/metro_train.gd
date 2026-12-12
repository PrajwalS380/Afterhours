class_name MetroTrain
extends RefCounted
## The metro train at the Harbour's station (realism pass, D-1238), built part by part in place of one 56 m box.
## Three cars (a cab at each end) of a fictional "Harbour Line" set:
##   • bodies: ribbed stainless-steel sides with a slight tumblehome and a curved roof, a deep-blue window band and a
##     yellow waist stripe, four double sliding doors a side (seams, door windows, a rubber nose, an amber indicator
##     over each), dark glazed windows with rubber frames;
##   • inside, seen through the glass: lit ceiling strips, blue longitudinal benches, grab poles and a handrail;
##   • roof: two air-conditioning pods a car with grilles, a pantograph on the middle car, a conduit;
##   • ends: raked cab fronts with a wraparound windscreen, wipers, head and tail lamps, a destination board, an
##     anti-climber and coupler; bellows gangways between cars;
##   • underneath: two bogies a car (frames, wheels, axle boxes, springs), equipment boxes and a skirt.
## Built once along +x, centred, rails at y = 0. Looks only: no collision (the station's walls and platform play).

const IDS := ["platform_edge"]   ## station parts stamped by BuildingParts (D-1239)
const CAR_L := 18.4
const GAP := 0.7
const HALF_W := 1.45
const FLOOR := 1.0          ## floor above the rails
const EAVE := 3.2           ## where the side meets the roof
const ROOF := 3.62
const WIN_LO := 1.58        ## the window band, open in the shell
const WIN_HI := 2.52
const STEEL := Color(0.52, 0.54, 0.56)
const BAND := Color(0.01, 0.03, 0.14)
const STRIPE := Color(0.75, 0.5, 0.02)
const DARK := Color(0.03, 0.03, 0.035)
const SEAT := Color(0.02, 0.07, 0.3)


static func build_part(k: PartKit, id: String) -> void:
	if id == "platform_edge":
		_platform_edge(k)


## 4 m of platform edge (unit frame: +z toward the track, the floor at y = 0): a pale concrete coping, a yellow tactile
## strip with three grooves, a white safety line behind it, and a dark gap over the track.
static func _platform_edge(k: PartKit) -> void:
	k.box("paint_matte", Color(0.4, 0.39, 0.36), Vector3(0, 0.006, 0.25), Vector3(4.0, 0.012, 0.3))           # coping
	k.box("paint_matte", Color(0.05, 0.05, 0.05), Vector3(0, 0.003, 0.43), Vector3(4.0, 0.006, 0.06))          # worn nosing
	k.box("plastic_gloss", Color(0.7, 0.48, 0.02), Vector3(0, 0.008, -0.2), Vector3(4.0, 0.016, 0.6))          # tactile strip
	for g in 3:
		k.box("paint_matte", Color(0.3, 0.2, 0.01), Vector3(0, 0.0165, -0.38 + g * 0.18), Vector3(4.0, 0.002, 0.03))
	k.box("paint_matte", Color(0.75, 0.75, 0.72), Vector3(0, 0.005, -0.65), Vector3(4.0, 0.01, 0.1))            # safety line


## The track under the train, `length` m along x: two rails set into the station's concrete floor (their heads just
## proud of it, a worn shine on top), a dark flangeway groove beside each, and a joint plate every 12 m.
static func track(length: float) -> Node3D:
	var root := Node3D.new()
	root.name = "MetroTrack"
	var k := PartKit.new(false)
	for s: float in [-1.0, 1.0]:
		var z := s * 0.7175
		k.box("metal", Color(0.2, 0.17, 0.14), Vector3(0, 0.15, z), Vector3(length, 0.035, 0.07))               # head
		k.box("metal_bright", Color(0.6, 0.6, 0.6), Vector3(0, 0.168, z), Vector3(length, 0.002, 0.05))         # worn shine
		k.box("paint_matte", Color(0.02, 0.02, 0.02), Vector3(0, 0.141, z - s * 0.06), Vector3(length, 0.004, 0.05))  # groove
		var x := -length * 0.5 + 6.0
		while x < length * 0.5:
			k.box("metal_dark", Color(0.12, 0.1, 0.08), Vector3(x, 0.15, z + s * 0.04), Vector3(0.6, 0.03, 0.012))   # joint plate
			x += 12.0
	k.commit(root, "Track", 160.0)
	return root


## A node holding the whole train (one solid mesh, glass and the lit parts).
static func build() -> Node3D:
	var root := Node3D.new()
	root.name = "MetroTrain"
	var k := PartKit.new(false)
	k.custom_mats = {"cabin_light": _glow(Color(0.95, 0.97, 1.0), 2.0), "head": _glow(Color(1.0, 0.97, 0.9), 4.0),
		"tail": _glow(Color(1.0, 0.05, 0.02), 2.5), "board": _glow(Color(1.0, 0.55, 0.08), 2.2)}
	var total := CAR_L * 3.0 + GAP * 2.0
	for i in 3:
		var x0 := -total * 0.5 + i * (CAR_L + GAP)
		_car(k, x0, x0 + CAR_L, i == 0, i == 2, i == 1)
		if i < 2:
			_gangway(k, x0 + CAR_L, x0 + CAR_L + GAP)
	k.commit(root, "Train", 220.0)
	for i in 3:                                          # the lit saloons spill a little light onto the platform
		var l := OmniLight3D.new()
		l.light_color = Color(0.85, 0.92, 1.0)
		l.light_energy = 1.4
		l.omni_range = 7.5
		l.shadow_enabled = false
		l.position = Vector3(-total * 0.5 + i * (CAR_L + GAP) + CAR_L * 0.5, ROOF - 0.4, 0)
		root.add_child(l)
	return root


static func _glow(c: Color, energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = c
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = energy
	return m


## One car from x0 to x1. `cab_lo` / `cab_hi`: a driving cab at that end. `panto`: pantograph on the roof.
static func _car(k: PartKit, x0: float, x1: float, cab_lo: bool, cab_hi: bool, panto: bool) -> void:
	var a := x0 + (1.6 if cab_lo else 0.05)
	var b := x1 - (1.6 if cab_hi else 0.05)
	_shell(k, a, b)
	if cab_lo:
		_cab(k, a, -1.0)
	else:
		_end_wall(k, a, 1.0)
	if cab_hi:
		_cab(k, b, 1.0)
	else:
		_end_wall(k, b, -1.0)
	var mid := (x0 + x1) * 0.5
	var doors: Array[float] = []
	for j in 4:
		doors.append(lerpf(x0 + 2.6, x1 - 2.6, j / 3.0))
	for side: float in [-1.0, 1.0]:
		_side(k, a, b, side, doors)
	_inside(k, a, b, doors)
	_roof_kit(k, mid, panto)
	for bx: float in [x0 + 2.4, x1 - 2.4]:
		_bogie(k, bx)
	_underframe(k, x0 + 4.0, x1 - 4.0)


## The body cross-section at x: from the floor line up the side (slight tumblehome) and over the curved roof.
static func _section(x: float) -> Array:
	var pts := []
	pts.append(Vector3(x, FLOOR - 0.25, -HALF_W + 0.06))
	pts.append(Vector3(x, FLOOR + 0.1, -HALF_W))
	pts.append(Vector3(x, EAVE - 0.4, -HALF_W))
	pts.append(Vector3(x, EAVE, -HALF_W + 0.06))
	for i in range(1, 10):
		var t := float(i) / 10.0
		var ang := lerpf(PI, 0.0, t)
		pts.append(Vector3(x, EAVE + (ROOF - EAVE) * sin(ang), cos(ang) * (HALF_W - 0.06)))
	pts.append(Vector3(x, EAVE, HALF_W - 0.06))
	pts.append(Vector3(x, EAVE - 0.4, HALF_W))
	pts.append(Vector3(x, FLOOR + 0.1, HALF_W))
	pts.append(Vector3(x, FLOOR - 0.25, HALF_W - 0.06))
	return pts


static func _shell(k: PartKit, a: float, b: float) -> void:
	# Open between WIN_LO and WIN_HI on both sides: the windows and the pillars between them are added per side.
	var sec_a := _section(a)
	var sec_b := _section(b)
	for side: float in [-1.0, 1.0]:
		var lo_a := [Vector3(a, FLOOR - 0.25, side * (HALF_W - 0.06)), Vector3(a, FLOOR + 0.1, side * HALF_W), Vector3(a, WIN_LO, side * HALF_W)]
		var lo_b := []
		for p: Vector3 in lo_a:
			lo_b.append(Vector3(b, p.y, p.z))
		k.grid("paint", STEEL, [lo_a, lo_b], false, false, func(_p: Vector3) -> Vector3: return Vector3(0, 0, side))
	var up_a := [Vector3(a, WIN_HI, -HALF_W)]
	for p: Vector3 in sec_a:
		if p.y >= EAVE - 0.41:
			up_a.append(p)
	up_a.append(Vector3(a, WIN_HI, HALF_W))
	var up_b := []
	for p: Vector3 in up_a:
		up_b.append(Vector3(b, p.y, p.z))
	k.grid("paint", STEEL, [up_a, up_b], false, false, func(p: Vector3) -> Vector3: return Vector3(0, p.y - 2.2, p.z))
	k.box("paint_matte", Color(0.5, 0.5, 0.48), Vector3((a + b) * 0.5, ROOF - 0.08, 0), Vector3(b - a, 0.02, HALF_W * 2.0 - 0.3))  # ceiling
	k.box("metal_dark", DARK, Vector3((a + b) * 0.5, FLOOR - 0.27, 0), Vector3(b - a, 0.04, HALF_W * 2.0 - 0.1))   # belly
	var _unused := sec_b


static func _end_wall(k: PartKit, x: float, inward: float) -> void:
	k.fan("paint", STEEL.darkened(0.1), PackedVector3Array(_section(x)), Vector3(x + inward, 2.3, 0))


## The side at z = side * HALF_W: ribs, the window band and stripe, windows between doors, the doors.
static func _side(k: PartKit, a: float, b: float, side: float, doors: Array[float]) -> void:
	var z := side * (HALF_W + 0.004)
	var out := Vector3(0, 0, side)
	var length := b - a
	var mid := (a + b) * 0.5
	k.box("paint", STRIPE, Vector3(mid, 1.42, z), Vector3(length, 0.09, 0.006))                  # waist stripe
	k.box("paint", STRIPE.darkened(0.3), Vector3(mid, 1.35, z), Vector3(length, 0.02, 0.006))
	var y := FLOOR + 0.08
	while y < 1.3:                                                                                  # lower ribs
		k.box("paint", STEEL.lightened(0.08), Vector3(mid, y, z + side * 0.004), Vector3(length, 0.03, 0.008))
		y += 0.09
	# Windows: in each bay between doors (and between the last door and the end), two panes.
	var edges: Array[float] = [a + 0.3]
	for d in doors:
		edges.append(d - 0.85)
		edges.append(d + 0.85)
	edges.append(b - 0.3)
	var holes := []                                     # [x0, x1] spans open in the band (windows, doors)
	for d in doors:
		holes.append([d - 0.72, d + 0.72])
	for i in range(0, edges.size() - 1, 2):
		var w0: float = edges[i] + 0.25
		var w1: float = edges[i + 1] - 0.25
		if w1 - w0 < 0.6:
			continue
		var n := maxi(1, int(round((w1 - w0) / 1.6)))
		var pw := (w1 - w0) / n
		for j in n:
			var cx := w0 + pw * (j + 0.5)
			holes.append([cx - pw * 0.5 + 0.08, cx + pw * 0.5 - 0.08])
			for e: float in [-1.0, 1.0]:                # rubber frame round the pane
				k.box("rubber", DARK, Vector3(cx + e * (pw * 0.5 - 0.1), 2.05, z), Vector3(0.04, 0.78, 0.03))
				k.box("rubber", DARK, Vector3(cx, 2.05 + e * 0.37, z), Vector3(pw - 0.16, 0.04, 0.03))
			k.box("glass", Color(0.08, 0.1, 0.12, 0.3), Vector3(cx, 2.05, z), Vector3(pw - 0.16, 0.72, 0.004))
	holes.sort_custom(func(p: Array, q: Array) -> bool: return p[0] < q[0])
	var x := a
	for h: Array in holes:                              # the band's pillars between the openings
		if h[0] > x + 0.005:
			k.box("paint", BAND, Vector3((x + h[0]) * 0.5, (WIN_LO + WIN_HI) * 0.5, side * HALF_W), Vector3(h[0] - x, WIN_HI - WIN_LO, 0.03))
		x = maxf(x, h[1])
	if b > x + 0.005:
		k.box("paint", BAND, Vector3((x + b) * 0.5, (WIN_LO + WIN_HI) * 0.5, side * HALF_W), Vector3(b - x, WIN_HI - WIN_LO, 0.03))
	for d in doors:
		_door(k, d, side)


## A double sliding door: two leaves with windows, a rubber nose where they meet, seams and the indicator above.
static func _door(k: PartKit, x: float, side: float) -> void:
	var z := side * (HALF_W + 0.012)
	var top := FLOOR + 1.95
	for y: Vector2 in [Vector2(FLOOR - 0.02, 1.6), Vector2(2.4, top + 0.02)]:                                          # seam
		k.box("metal_dark", DARK, Vector3(x, (y.x + y.y) * 0.5, z - side * 0.006), Vector3(1.44, y.y - y.x, 0.012))
	for s: float in [-1.0, 1.0]:
		var cx := x + s * 0.35
		k.box("paint", STEEL.lightened(0.05), Vector3(cx, (FLOOR + 1.6) * 0.5, z), Vector3(0.68, 1.6 - FLOOR, 0.01))
		k.box("paint", STEEL.lightened(0.05), Vector3(cx, (2.4 + top) * 0.5, z), Vector3(0.68, top - 2.4, 0.01))
		for e: float in [-1.0, 1.0]:                   # the leaf's window: frame round an open pane
			k.box("paint", BAND, Vector3(cx + e * 0.28, 2.0, z + side * 0.006), Vector3(0.12, 0.86, 0.012))
			k.box("paint", BAND, Vector3(cx, 2.0 + e * 0.4, z + side * 0.006), Vector3(0.68, 0.08, 0.012))
		k.box("glass", Color(0.08, 0.1, 0.12, 0.3), Vector3(cx, 2.0, z + side * 0.008), Vector3(0.44, 0.74, 0.004))
		k.box("paint", STRIPE, Vector3(cx, 1.42, z + side * 0.006), Vector3(0.68, 0.09, 0.004))
	k.box("rubber", DARK, Vector3(x, (FLOOR + top) * 0.5, z + side * 0.008), Vector3(0.03, top - FLOOR, 0.012))   # nose
	k.box("metal", STEEL.darkened(0.3), Vector3(x, FLOOR + 0.02, z + side * 0.05), Vector3(1.44, 0.04, 0.1))          # threshold
	k.box("board", Color.WHITE, Vector3(x, top + 0.14, z + side * 0.006), Vector3(0.16, 0.04, 0.008))                # indicator


## Lit ceiling strips, longitudinal benches along both sides between the doors, poles and a handrail.
static func _inside(k: PartKit, a: float, b: float, doors: Array[float]) -> void:
	var mid := (a + b) * 0.5
	for s: float in [-0.55, 0.55]:
		k.box("cabin_light", Color.WHITE, Vector3(mid, ROOF - 0.12, s), Vector3(b - a - 0.4, 0.03, 0.12))
	k.box("paint_matte", Color(0.45, 0.46, 0.45), Vector3(mid, FLOOR + 0.005, 0), Vector3(b - a, 0.01, HALF_W * 2.0 - 0.1))
	var edges: Array[float] = [a + 0.4]
	for d in doors:
		edges.append(d - 0.8)
		edges.append(d + 0.8)
	edges.append(b - 0.4)
	for i in range(0, edges.size() - 1, 2):
		var s0: float = edges[i]
		var s1: float = edges[i + 1]
		for side: float in [-1.0, 1.0]:
			var z := side * (HALF_W - 0.3)
			k.box("plastic_gloss", SEAT, Vector3((s0 + s1) * 0.5, FLOOR + 0.45, z), Vector3(s1 - s0, 0.06, 0.45))
			k.box("plastic_gloss", SEAT, Vector3((s0 + s1) * 0.5, FLOOR + 0.75, z + side * 0.2), Vector3(s1 - s0, 0.5, 0.05))
			k.box("metal", STEEL, Vector3((s0 + s1) * 0.5, FLOOR + 0.22, z), Vector3(s1 - s0, 0.4, 0.3))
	for d in doors:
		for s: float in [-1.0, 1.0]:
			k.cyl("paint", STEEL.lightened(0.2), Vector3(d + s * 0.85, FLOOR, 0.0), Vector3(d + s * 0.85, ROOF - 0.2, 0.0),
				0.018, -1.0, 8, false)
	for s: float in [-0.5, 0.5]:
		k.cyl("paint", STEEL.lightened(0.2), Vector3(a + 0.4, FLOOR + 1.85, s), Vector3(b - 0.4, FLOOR + 1.85, s), 0.015, -1.0, 6)


## Two AC pods with grilles, a conduit, and (middle car) a pantograph on its base.
static func _roof_kit(k: PartKit, mid: float, panto: bool) -> void:
	for dx: float in [-5.5, 5.5]:
		var c := Vector3(mid + dx, ROOF + 0.12, 0)
		k.blob("metal", STEEL.darkened(0.15), c, Vector3(1.4, 0.16, 0.85), Basis.IDENTITY, 0.25, 16, 8)
		for g in 7:
			k.box("metal_dark", DARK, c + Vector3(-0.9 + g * 0.3, 0.155, 0), Vector3(0.18, 0.01, 1.2))
	k.cyl("metal_dark", Color(0.12, 0.12, 0.12), Vector3(mid - 8.5, ROOF + 0.02, 0.6), Vector3(mid + 8.5, ROOF + 0.02, 0.6), 0.03, -1.0, 6)
	if not panto:
		return
	var base := Vector3(mid, ROOF + 0.05, 0)
	k.box("metal_dark", DARK, base + Vector3(0, 0.08, 0), Vector3(1.6, 0.12, 1.2))
	for iz: float in [-0.5, 0.5]:
		for ix: float in [-0.6, 0.6]:
			k.cyl("polymer", Color(0.55, 0.3, 0.15), base + Vector3(ix, 0.0, iz), base + Vector3(ix, 0.14, iz), 0.05, 0.04, 10)   # insulators
	var knee := base + Vector3(0.9, 0.75, 0)
	var head := base + Vector3(0.1, 1.45, 0)
	for iz: float in [-0.35, 0.35]:
		k.cyl("metal", STEEL, base + Vector3(-0.5, 0.15, iz), knee + Vector3(0, 0, iz * 0.5), 0.025, -1.0, 6)
	k.cyl("metal", STEEL, knee, head, 0.022, -1.0, 6)
	k.cyl("metal", STEEL.lightened(0.1), head + Vector3(0, 0, -0.85), head + Vector3(0, 0, 0.85), 0.03, -1.0, 6)    # collector
	for s: float in [-1.0, 1.0]:
		k.tube("metal", STEEL, PackedVector3Array([head + Vector3(0, 0, s * 0.85), head + Vector3(0, -0.08, s * 0.95),
			head + Vector3(0, -0.2, s * 0.98)]), 0.012, 5, false)


## A raked cab at x (dir = −1 for the low end, +1 for the high end): nose, windscreen, lamps, board, coupler.
static func _cab(k: PartKit, x: float, dir: float) -> void:
	var nose := x + dir * 1.5
	var rows := []
	for i in 6:
		var t := i / 5.0
		var sx := lerpf(x, nose, t)
		var row := []
		for p: Vector3 in _section(x):
			var inset := pow(t, 2.2) * 0.4
			var drop := 0.0
			if p.y > 2.2:                                                             # the windscreen rakes back
				drop = t * t * (p.y - 2.2) * 0.9
			var q := Vector3(sx, p.y - drop * 0.15, p.z * (1.0 - inset * 0.5))
			if p.y > 2.2:
				q.x = lerpf(x, nose - dir * (p.y - 2.2) * 1.1, t)
			row.append(q)
		rows.append(row)
	k.grid("paint", STEEL, rows, true)
	var last: Array = rows[rows.size() - 1]
	k.fan("paint", BAND, PackedVector3Array(last), Vector3(nose - dir, 2.0, 0))
	# Windscreen: a dark glass plate laid on the raked upper face, framed in black.
	var top := Vector3(nose - dir * 1.25, 3.3, 0)
	var bot := Vector3(nose - dir * 0.05, 2.2, 0)
	var up := (top - bot).normalized()
	var n := Vector3(dir, 0, 0).cross(Vector3(0, 0, 1)).cross(up).normalized()
	var u := Vector3(0, 0, 1)
	k.plate("rubber", DARK, bot + up * 0.02 + n * 0.0, u, up, PackedVector2Array([
		Vector2(-1.15, 0.0), Vector2(1.15, 0.0), Vector2(1.0, (top - bot).length()), Vector2(-1.0, (top - bot).length())]), 0.03)
	k.plate("glass", Color(0.05, 0.07, 0.09, 0.7), bot + up * 0.06 + n * 0.0, u, up, PackedVector2Array([
		Vector2(-1.05, 0.0), Vector2(1.05, 0.0), Vector2(0.92, (top - bot).length() - 0.12), Vector2(-0.92, (top - bot).length() - 0.12)]), 0.04)
	for s: float in [-0.4, 0.4]:                                                       # wipers
		k.cyl("metal_dark", DARK, bot + up * 0.1 + Vector3(0, 0, s), bot + up * 0.75 + Vector3(0, 0, s - 0.25), 0.01, -1.0, 4)
	var face := Vector3(nose + dir * 0.02, 0, 0)
	k.box("board", Color.WHITE, face + Vector3(0, 3.35, 0), Vector3(0.02, 0.18, 1.3))                  # destination board
	for s: float in [-1.0, 1.0]:
		var lamp := face + Vector3(0, 1.45, s * 1.0)
		k.blob("rubber", DARK, lamp, Vector3(0.03, 0.14, 0.26), Basis.IDENTITY, 0.3, 10, 6)
		k.blob("head" if dir > 0.0 else "tail", Color.WHITE, lamp + Vector3(dir * 0.025, 0, -s * 0.06), Vector3(0.015, 0.07, 0.07),
			Basis.IDENTITY, 0.5, 10, 6)
		k.blob("tail" if dir > 0.0 else "head", Color.WHITE, lamp + Vector3(dir * 0.025, 0, s * 0.1), Vector3(0.015, 0.05, 0.05),
			Basis.IDENTITY, 0.5, 10, 6)
	k.box("paint", STRIPE, face + Vector3(-dir * 0.02, 1.15, 0), Vector3(0.02, 0.12, 2.3))
	k.box("metal_dark", DARK, face + Vector3(dir * 0.05, FLOOR - 0.05, 0), Vector3(0.12, 0.3, 2.2))     # anti-climber
	for r in 4:
		k.box("metal_dark", Color(0.08, 0.08, 0.08), face + Vector3(dir * 0.115, FLOOR - 0.15 + r * 0.07, 0), Vector3(0.01, 0.025, 2.1))
	k.cyl("metal_dark", DARK, face + Vector3(-dir * 0.1, 0.75, 0), face + Vector3(dir * 0.35, 0.75, 0), 0.08, -1.0, 10)   # coupler
	k.box("metal_dark", DARK, face + Vector3(dir * 0.4, 0.75, 0), Vector3(0.12, 0.3, 0.3))


## A bellows gangway between two cars.
static func _gangway(k: PartKit, a: float, b: float) -> void:
	var n := 7
	for i in n:
		var x := lerpf(a, b, (i + 0.5) / n)
		k.box("rubber", DARK if i % 2 == 0 else Color(0.06, 0.06, 0.06), Vector3(x, (FLOOR + EAVE) * 0.5 + 0.1, 0),
			Vector3((b - a) / n, EAVE - FLOOR + 0.1, 1.5 + 0.06 * (i % 2)))
	k.cyl("metal_dark", DARK, Vector3(a - 0.1, 0.75, 0), Vector3(b + 0.1, 0.75, 0), 0.07, -1.0, 8)       # coupler


## A two-axle bogie: frame, wheels with flanges, axle boxes and springs.
static func _bogie(k: PartKit, x: float) -> void:
	var r := 0.43
	k.box("metal_dark", Color(0.1, 0.1, 0.1), Vector3(x, r + 0.12, 0), Vector3(2.6, 0.25, 2.1))
	for s: float in [-1.0, 1.0]:
		k.box("metal_dark", Color(0.12, 0.12, 0.12), Vector3(x, r + 0.05, s * 0.85), Vector3(2.9, 0.32, 0.16))
		for ax: float in [-1.05, 1.05]:
			var w := Vector3(x + ax, r, s * 0.72)
			k.cyl("metal", Color(0.3, 0.29, 0.28), w + Vector3(0, 0, -s * 0.06), w + Vector3(0, 0, s * 0.06), r, -1.0, 18)
			k.cyl("metal", Color(0.25, 0.24, 0.23), w + Vector3(0, 0, -s * 0.07), w + Vector3(0, 0, -s * 0.06), r + 0.03, -1.0, 18)  # flange
			k.cyl("metal_dark", DARK, w + Vector3(0, 0, s * 0.06), w + Vector3(0, 0, s * 0.2), 0.11, -1.0, 10)        # axle box
			k.spring("metal_dark", Color(0.15, 0.15, 0.15), w + Vector3(0, 0.12, s * 0.15), w + Vector3(0, 0.42, s * 0.15), 0.07, 0.014, 4.0)
		k.cyl("metal_dark", DARK, Vector3(x - 1.05, r, -0.72), Vector3(x - 1.05, r, 0.72), 0.07, -1.0, 8)
		k.cyl("metal_dark", DARK, Vector3(x + 1.05, r, -0.72), Vector3(x + 1.05, r, 0.72), 0.07, -1.0, 8)


## Equipment boxes slung under the floor between the bogies, and a skirt along both sides.
static func _underframe(k: PartKit, a: float, b: float) -> void:
	var x := a
	var i := 0
	while x < b - 1.0:
		var w := 1.4 + 0.6 * (i % 3)
		k.box("metal_dark", Color(0.08, 0.085, 0.09).lightened(0.04 * (i % 2)), Vector3(x + w * 0.5, FLOOR - 0.6, 0), Vector3(w - 0.15, 0.6, 2.2))
		x += w + 0.25
		i += 1
	for s: float in [-1.0, 1.0]:
		k.box("metal_dark", DARK, Vector3((a + b) * 0.5, FLOOR - 0.42, s * (HALF_W - 0.1)), Vector3(b - a, 0.3, 0.02))
