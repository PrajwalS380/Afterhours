class_name DockProps
extends RefCounted
## The Harbour's twelve small props, ours (C-12, D-3016). They took over the ids and sizes of the downloaded models they
## replace, so every place that asked for "barrel_03" gets our drum. Each comes in three variants (paint, dents, age,
## what is in or on it), one draw each plus one for the small parts within 14 m. All use prop_finish.gdshader.
##   drum · slatted port crate · bottle crate · road barrier · moulded chair · old tyre · rubbish bag · bins ·
##   gas cylinder · feeder pillar (the street's electrical cabinet) · sack truck · sodium lamp post
## Origin on the ground in the middle; the front faces +z (a wall is 0.6 m behind). Made-up names, plain numbers.
## Colours are linear.

const IDS := ["barrel_03", "wooden_crate_02", "plastic_crate_01", "concrete_road_barrier", "plastic_monobloc_chair_01", "old_tyre", "trashbag",
	"metal_trash_can", "propane_tank", "utility_box_01", "hand_truck", "street_lamp_01"]
const VARIANTS := 3
const LAMP_HEAD := Vector3(0, 8.46, 0.35)      ## where the lamp's glowing lens is

const UP := Vector3.UP
const RIGHT := Vector3.RIGHT
const BACK := Vector3.BACK
const WHITE := Color(0.62, 0.62, 0.58)
const BLACK := Color(0.014, 0.014, 0.016)
const STEEL := Color(0.4, 0.41, 0.42)
const YELLOW := Color(0.62, 0.36, 0.02)
const TIMBER := Color(0.36, 0.185, 0.075)

static var _finish: ShaderMaterial
static var _lens: StandardMaterial3D


static func finish() -> ShaderMaterial:
	if _finish == null:
		_finish = ShaderMaterial.new()
		_finish.shader = preload("res://game/art/shaders/prop_finish.gdshader")
		_finish.set_shader_parameter("grain_tex", PartKit.grain_texture())
	return _finish


## Which of the three stands here: always the same one at the same place.
static func variant_at(p: Vector3) -> int:
	return int(floorf(absf(sin(roundf(p.x * 4.0) * 12.9898 + roundf(p.z * 4.0) * 78.233)) * 43758.5453)) % VARIANTS


static func build(id: String, v := 0) -> Node3D:
	var root := Node3D.new()
	root.name = id
	root.set_meta("dock_prop", "ours:%s:%d" % [id, v])      # CellLoader streams it by this
	var k := PartKit.new(true)
	k.solid_mat = finish()
	if id == "street_lamp_01":
		k.custom_mats["lens"] = lens()
	var key := "dockprop:%s:%d" % [id, v]
	if not PartKit.cached(key):
		match id:
			"barrel_03": _drum(k, v)
			"wooden_crate_02": _crate(k, v)
			"plastic_crate_01": _bottle_crate(k, v)
			"concrete_road_barrier": _barrier(k, v)
			"plastic_monobloc_chair_01": _chair(k, v)
			"old_tyre": _tyres(k, v)
			"trashbag": _bags(k, v)
			"metal_trash_can": _bins(k, v)
			"propane_tank": _gas(k, v)
			"utility_box_01": _pillar(k, v)
			"hand_truck": _truck(k, v)
			_: _lamp(k, v)
	k.commit(root, "Body", 0.0, key)
	return root


static func lens() -> StandardMaterial3D:
	if _lens == null:
		_lens = StandardMaterial3D.new()
		_lens.albedo_color = DocksDressing.SODIUM
		_lens.emission_enabled = true
		_lens.emission = DocksDressing.SODIUM
		_lens.emission_energy_multiplier = 14.0
	return _lens


# ---------------------------------------------------------------- shared pieces

## A turned body somebody has hit: `dents` = [angle, height, width m, depth m]; `ribs` upright corrugations.
static func _turned(k: PartKit, fin: String, col: Color, prof: PackedVector2Array, sides: int, dents: Array = [], ribs := 0, rib_d := 0.0, inward := false) -> void:
	var rows := []
	for q in prof:
		var row := []
		for i in sides:
			var a := TAU * i / sides
			var r := q.x
			if ribs > 0 and r > 0.01:
				r -= rib_d * (0.5 + 0.5 * cos(a * ribs))
			for d: Array in dents:
				var e := Vector2(wrapf(a - float(d[0]), -PI, PI) * q.x, q.y - float(d[1])).length() / float(d[2])
				r -= float(d[3]) * maxf(1.0 - e * e, 0.0) * minf(q.x / 0.2, 1.0)
			row.append(Vector3(sin(a) * r, q.y, cos(a) * r))
		rows.append(row)
	var mid := (prof[0].y + prof[prof.size() - 1].y) * 0.5
	k.grid(fin, col, rows, true, false, func(p: Vector3) -> Vector3:
		var o := Vector3(p.x, (p.y - mid) * 0.02, p.z)
		return -o if inward else o)


static func _disc(k: PartKit, fin: String, col: Color, y: float, r: float, up := 1.0, sides := 28) -> void:
	var pts := PackedVector3Array()
	for i in sides:
		pts.append(Vector3(sin(TAU * i / sides) * r, y, cos(TAU * i / sides) * r))
	k.fan(fin, col, pts, Vector3(0, y - up, 0))


## Words painted round a drum. `a` = where their middle is (0 = the front).
static func _round_words(k: PartKit, fin: String, col: Color, text: String, r: float, a: float, y: float, h: float) -> void:
	var step := h * 0.74 / r
	for i in text.length():
		if text[i] == " ":
			continue
		var t := a + (i - (text.length() - 1) * 0.5) * step
		var n := Vector3(sin(t), 0, cos(t))
		k.words(fin, col, text[i], n * r + Vector3(0, y, 0), Vector3(cos(t), 0, -sin(t)), UP, h)


static func _rng(v: int, salt: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = 9000 + salt * 31 + v
	return r


# ---------------------------------------------------------------- the twelve

## 0.63 across, 0.93 high: rolled rims, two rolling hoops, a sunk lid with its two bungs.
static func _drum(k: PartKit, v: int) -> void:
	k.wear = [0.35, 0.72, 0.9][v]
	var col: Color = [Color(0.022, 0.1, 0.27), Color(0.03, 0.13, 0.075), Color(0.42, 0.22, 0.025)][v]
	var prof := PackedVector2Array([Vector2(0.288, 0.0), Vector2(0.298, 0.004), Vector2(0.299, 0.018), Vector2(0.29, 0.026)])
	for y in range(1, 9):
		prof.append(Vector2(0.29, 0.026 + y * 0.031))
	for hoop: float in [0.31, 0.615]:
		for q: Vector2 in [Vector2(0.29, -0.022), Vector2(0.297, -0.014), Vector2(0.309, -0.005), Vector2(0.309, 0.005), Vector2(0.297, 0.014), Vector2(0.29, 0.022)]:
			prof.append(Vector2(q.x, hoop + q.y))
		for y in range(1, 8):
			prof.append(Vector2(0.29, hoop + 0.022 + y * 0.0325))
	for q: Vector2 in [Vector2(0.29, 0.906), Vector2(0.299, 0.914), Vector2(0.3, 0.926), Vector2(0.294, 0.932), Vector2(0.286, 0.928), Vector2(0.283, 0.912)]:
		prof.append(q)
	var dents: Array = [[[0.9, 0.47, 0.13, 0.012]], [[0.35, 0.16, 0.2, 0.032], [-1.3, 0.74, 0.16, 0.022]], [[-0.4, 0.78, 0.24, 0.04], [1.4, 0.45, 0.14, 0.02], [2.6, 0.2, 0.2, 0.03]]][v]
	_turned(k, "old_paint", col, prof, 44, dents)
	_disc(k, "old_paint", col, 0.912, 0.284)
	k.torus("old_paint", col, Vector3(0, 0.913, 0), UP, 0.235, 0.004, 36, 5)
	for b: Array in [[Vector3(0.15, 0.912, 0.11), 0.036], [Vector3(-0.17, 0.912, -0.1), 0.021]]:
		k.lathe("old_paint", col, b[0], UP, PackedVector2Array([Vector2(b[1] + 0.012, 0), Vector2(b[1] + 0.008, 0.006), Vector2(b[1], 0.007), Vector2(b[1], 0.013), Vector2(0, 0.013)]), 18)
		k.fine = true
		k.torus("zinc", STEEL, b[0] + UP * 0.013, UP, b[1] * 0.72, 0.0035, 18, 5)
		k.box("zinc", STEEL, b[0] + UP * 0.015, Vector3(b[1] * 1.3, 0.005, 0.006))
		k.fine = false
	k.fine = true
	k.box("old_paint", col.darkened(0.2), Vector3(sin(2.4) * 0.291, 0.46, cos(2.4) * 0.291), Vector3(0.007, 0.86, 0.003), Basis(UP, 2.4))     # its welded seam
	k.fine = false
	var ink: Color = [WHITE, WHITE, BLACK][v]
	_round_words(k, "stone_paint", ink * 0.9, "KALAPUR PORT", 0.2915, 0.0, 0.52, 0.055)
	_round_words(k, "stone_paint", ink * 0.9, ["200 L", "DIESEL", "WASTE OIL"][v], 0.2915, 0.0, 0.43, 0.07)


## 1.17 long (z), 0.53 wide, 0.46 high: boards nailed on corner posts, rope handles, a stencil.
static func _crate(k: PartKit, v: int) -> void:
	k.wear = [0.12, 0.45, 0.8][v]
	var rng := _rng(v, 2)
	var col: Color = [TIMBER, TIMBER * 0.85, Color(0.09, 0.2, 0.26)][v]
	var L := 1.1
	var W := 0.5
	k.chamfer = 0.004
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			k.box("timber_y", col * 0.9, Vector3(x * (W * 0.5 - 0.045), 0.235, z * (L * 0.5 - 0.045)), Vector3(0.05, 0.39, 0.05))
		k.box("timber_z", col * 0.8, Vector3(x * 0.17, 0.02, 0), Vector3(0.07, 0.04, L))            # runners it stands on
	var boards := 4
	for i in boards:
		var y := 0.092 + i * 0.1
		for x: float in [-1.0, 1.0]:
			if v == 2 and i == 2 and x > 0.0:            # this board has snapped: two stumps
				k.box("timber_z", col, Vector3(x * (W * 0.5 - 0.009), y, -0.4), Vector3(0.018, 0.088, 0.34), Basis(RIGHT, 0.02))
				k.box("timber_z", col, Vector3(x * (W * 0.5 - 0.009), y - 0.012, 0.42), Vector3(0.018, 0.088, 0.3), Basis(RIGHT, -0.07))
				continue
			k.box("timber_z", col * rng.randf_range(0.82, 1.12), Vector3(x * (W * 0.5 - 0.009), y, rng.randf_range(-0.004, 0.004)), Vector3(0.018, 0.088, L),
				Basis(RIGHT, rng.randf_range(-0.005, 0.005)))
		for z: float in [-1.0, 1.0]:
			k.box("timber_x", col * rng.randf_range(0.82, 1.12), Vector3(0, y, z * (L * 0.5 + 0.007)), Vector3(W + 0.01, 0.088, 0.018))
	k.box("timber_z", col * 0.7, Vector3(0, 0.052, 0), Vector3(W - 0.04, 0.02, L - 0.03))             # floor
	var lid: Array = [range(9), [0, 1, 6, 8], [0, 1, 2, 3, 4, 5, 7, 8]][v]
	for i: int in lid:
		k.box("timber_x", col * rng.randf_range(0.8, 1.14), Vector3(rng.randf_range(-0.004, 0.004), 0.4475, (i - 4) * 0.128), Vector3(W + 0.02, 0.018, 0.12),
			Basis(UP, rng.randf_range(-0.012, 0.012)) if v != 1 or i != 6 else Basis(UP, 0.3) * Basis(BACK, 0.03))
	k.chamfer = 0.0
	k.fine = true
	for z: float in [-1.0, 1.0]:
		for x: float in [-1.0, 1.0]:
			for i in boards:
				for d: float in [-0.022, 0.022]:                # nail heads
					k.cyl("rusty", STEEL * 0.4, Vector3(x * (W * 0.5 - 0.045), 0.092 + i * 0.1 + d, z * (L * 0.5 + 0.015)), Vector3(x * (W * 0.5 - 0.045), 0.092 + i * 0.1 + d, z * (L * 0.5 + 0.018)), 0.0045, -1.0, 7)
					k.cyl("rusty", STEEL * 0.4, Vector3(x * (W * 0.5), 0.092 + i * 0.1 + d, z * (L * 0.5 - 0.045)), Vector3(x * (W * 0.5 + 0.0022), 0.092 + i * 0.1 + d, z * (L * 0.5 - 0.045)), 0.0045, -1.0, 7)
	k.fine = false
	for z: float in [-1.0, 1.0]:                                # rope through two holes, hanging in a loop
		var end := z * (L * 0.5 + 0.02)
		k.tube("fabric", Color(0.3, 0.23, 0.13), PartKit.smooth(PackedVector3Array([Vector3(-0.09, 0.335, end - z * 0.02), Vector3(-0.092, 0.33, end + z * 0.01), Vector3(-0.07, 0.24, end + z * 0.016),
			Vector3(0.0, 0.205, end + z * 0.022), Vector3(0.07, 0.24, end + z * 0.016), Vector3(0.092, 0.33, end + z * 0.01), Vector3(0.09, 0.335, end - z * 0.02)]), 4), 0.0095, 7)
		for x: float in [-0.091, 0.091]:
			k.blob("fabric", Color(0.3, 0.23, 0.13), Vector3(x, 0.338, end + z * 0.006), Vector3(0.018, 0.016, 0.014), Basis(), 0.9, 8, 5)
	for x: float in [-1.0, 1.0]:
		var u := Vector3(0, 0, -x)
		var face := x * (W * 0.5 + 0.0012)
		k.words("stone_paint", BLACK * 1.6, ["KALAPUR", "KALAPUR", "FISH"][v], Vector3(face, 0.293, 0), u, UP, 0.066)
		k.words("stone_paint", BLACK * 1.6, ["NO. 4417", "NO. 2093", "SHED 6"][v], Vector3(face, 0.192, 0), u, UP, 0.05)
	if v == 1:                                                  # straw, and what is left in it
		for i in 90:
			var p := Vector3(rng.randf_range(-0.21, 0.21), 0.3 + rng.randf() * 0.045, rng.randf_range(-0.52, 0.52))
			var d := Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.25, 0.3), rng.randf_range(-1, 1)).normalized() * rng.randf_range(0.04, 0.1)
			k.tube("fabric", Color(0.42, 0.31, 0.12) * rng.randf_range(0.7, 1.15), PackedVector3Array([p - d, p + Vector3(0, 0.012, 0), p + d]), 0.0018, 3, false)
		k.box("fabric", Color(0.24, 0.17, 0.07), Vector3(0, 0.27, 0), Vector3(W - 0.05, 0.05, L - 0.06))


## 0.30 × 0.41, 0.26 high: a bottle crate of thin ribs, open lattice sides and hand holes.
static func _bottle_crate(k: PartKit, v: int) -> void:
	k.wear = [0.3, 0.55, 0.8][v]
	var col: Color = [Color(0.36, 0.03, 0.022), Color(0.42, 0.25, 0.02), Color(0.03, 0.12, 0.33)][v]
	var hx := 0.146
	var hz := 0.2
	k.chamfer = 0.0025
	for y: Array in [[0.016, 0.032], [0.246, 0.018]]:            # rims top and bottom
		for s: float in [-1.0, 1.0]:
			k.box("moulded", col, Vector3(s * hx, y[0], 0), Vector3(0.01, y[1], hz * 2.0 + 0.01))
			k.box("moulded", col, Vector3(0, y[0], s * hz), Vector3(hx * 2.0, y[1], 0.01))
	for s: float in [-1.0, 1.0]:
		k.box("moulded", col, Vector3(s * (hx + 0.003), 0.252, 0), Vector3(0.014, 0.006, hz * 2.0 + 0.02))          # rolled lip
		k.box("moulded", col, Vector3(0, 0.252, s * (hz + 0.003)), Vector3(hx * 2.0 + 0.02, 0.006, 0.014))
		for t: float in [-1.0, 1.0]:
			k.box("moulded", col, Vector3(s * (hx - 0.004), 0.13, t * (hz - 0.004)), Vector3(0.02, 0.25, 0.02))
	k.chamfer = 0.0
	for s: float in [-1.0, 1.0]:
		k.box("moulded", col, Vector3(s * hx, 0.075, 0), Vector3(0.006, 0.05, hz * 2.0))              # the solid band the name is on
		k.box("moulded", col, Vector3(0, 0.075, s * hz), Vector3(hx * 2.0, 0.05, 0.006))
		k.box("moulded", col, Vector3(s * hx, 0.178, 0), Vector3(0.006, 0.01, hz * 2.0))
		for i in 9:                                             # upright ribs; a hand hole in the middle of the short sides
			k.box("moulded", col, Vector3(s * hx, 0.17, (i - 4) * 0.042), Vector3(0.007, 0.145, 0.006))
		for i in 7:
			if absi(i - 3) > 1:
				k.box("moulded", col, Vector3((i - 3) * 0.041, 0.17, s * hz), Vector3(0.006, 0.145, 0.007))
			else:
				k.box("moulded", col, Vector3((i - 3) * 0.041, 0.137, s * hz), Vector3(0.006, 0.075, 0.007))
		k.box("moulded", col, Vector3(0, 0.178, s * hz), Vector3(hx * 2.0, 0.01, 0.006))
	for i in 6:                                                 # floor and the dividers between the bottles
		k.box("moulded", col * 0.85, Vector3(0, 0.012, (i - 2.5) * 0.066), Vector3(hx * 2.0, 0.006, 0.022))
	for i in 4:
		k.box("moulded", col * 0.85, Vector3((i - 1.5) * 0.075, 0.012, 0), Vector3(0.018, 0.007, hz * 2.0))
	for i in 5:
		k.box("moulded", col * 0.9, Vector3(0, 0.085, (i - 2) * 0.067), Vector3(hx * 2.0, 0.12, 0.004))
	for i in 3:
		k.box("moulded", col * 0.9, Vector3((i - 1) * 0.073, 0.085, 0), Vector3(0.004, 0.12, hz * 2.0))
	for s: float in [-1.0, 1.0]:
		k.words("moulded", WHITE, "MITHI SODA", Vector3(s * (hx + 0.0035), 0.075, 0), Vector3(0, 0, -s), UP, 0.034)
		k.words("moulded", WHITE, "MITHI", Vector3(0, 0.075, s * (hz + 0.0035)), Vector3(s, 0, 0), UP, 0.034)
	if v == 2:
		return
	var rng := _rng(v, 3)                                       # empties standing in it
	for ix in 4:
		for iz in 6:
			if rng.randf() < (0.72 if v == 0 else 0.35):
				continue
			var at := Vector3((ix - 1.5) * 0.073, 0.016, (iz - 2.5) * 0.067)
			var g: Color = [Color(0.012, 0.05, 0.02), Color(0.06, 0.022, 0.006), Color(0.1, 0.13, 0.12)][rng.randi() % 3]
			k.lathe("plastic_gloss", g, at, (UP + Vector3(rng.randf_range(-0.05, 0.05), 0, rng.randf_range(-0.05, 0.05))).normalized(), PackedVector2Array([Vector2(0.026, 0), Vector2(0.0285, 0.006),
				Vector2(0.0285, 0.12), Vector2(0.024, 0.145), Vector2(0.0135, 0.18), Vector2(0.0115, 0.225), Vector2(0.0135, 0.228), Vector2(0.0135, 0.238), Vector2(0.009, 0.24), Vector2(0.008, 0.2)]), 10, 0.0, false)


## 1.55 long, 0.64 deep, 0.83 high: a cast barrier with a stepped foot, broken corners, painted in blocks.
static func _barrier(k: PartKit, v: int) -> void:
	k.wear = [0.45, 0.7, 0.93][v]
	var rng := _rng(v, 4)
	var a: Color = [YELLOW * 1.1, WHITE, WHITE * 0.9][v]
	var b: Color = [BLACK * 2.0, Color(0.33, 0.028, 0.02), BLACK * 2.2][v]
	var half := [Vector2(0.315, 0.0), Vector2(0.318, 0.04), Vector2(0.312, 0.075), Vector2(0.255, 0.135), Vector2(0.2, 0.2), Vector2(0.182, 0.27), Vector2(0.166, 0.38),
		Vector2(0.15, 0.49), Vector2(0.134, 0.6), Vector2(0.12, 0.7), Vector2(0.109, 0.775), Vector2(0.098, 0.803), Vector2(0.076, 0.818), Vector2(0.03, 0.822)]
	var ring := []
	for p: Vector2 in half:
		ring.append(p)
	for i in range(half.size() - 1, -1, -1):
		ring.append(Vector2(-half[i].x, half[i].y))
	var cols := 64
	var jit := []
	for i in cols + 1:
		var line := []
		for j in ring.size():
			line.append(rng.randf_range(-1.0, 1.0))
		jit.append(line)
	var broke: Array = [[Vector3(0.77, 0.8, 0.0), 0.11]]          # lumps knocked off its corners
	if v > 0:
		broke.append([Vector3(-0.77, 0.03, 0.28), 0.15])
	if v > 1:
		broke.append([Vector3(-0.74, 0.8, 0.02), 0.2])
		broke.append([Vector3(0.2, 0.82, 0.1), 0.09])
	var pt := func(i: int, j: int) -> Vector3:
		var q: Vector2 = ring[j]
		var x := -0.775 + 1.55 * i / cols
		var endcut := maxf(absf(x) - 0.758, 0.0) * 0.55
		var p := Vector3(x, q.y - (endcut if q.y > 0.1 else 0.0), q.x - signf(q.x) * endcut)
		p += Vector3(0, 0.0014 if q.y > 0.02 else 0.0, 0.0018 * signf(q.x)) * float(jit[i][j])
		for h: Array in broke:
			var c: Vector3 = h[0]
			var d := p.distance_to(c)
			var r := float(h[1]) * (1.0 + 0.16 * float(jit[i][j]))
			if d < r:
				p = p.lerp(Vector3(c.x * 0.8, minf(c.y, 0.45) if c.y > 0.4 else 0.16, 0.0), (1.0 - d / r) * 0.36)
		p.y = maxf(p.y, 0.0)
		return p
	var per := cols / 4
	for s in 4:
		var rows := []
		for i in range(s * per, (s + 1) * per + 1):
			var row := []
			for j in ring.size():
				row.append(pt.call(i, j))
			rows.append(row)
		k.grid("stone_paint", a if s % 2 == 0 else b, rows, false, false, func(p: Vector3) -> Vector3: return Vector3(0, p.y - 0.3, p.z * 3.0))
	for e: Array in [[0, a], [cols, b]]:                          # the ends, with the groove its neighbour locks into
		var pts := PackedVector3Array()
		for j in ring.size():
			pts.append(pt.call(e[0], j))
		k.fan("cast_stone", Color(0.3, 0.3, 0.3), pts, Vector3(0, 0.4, 0))
	k.box("cast_stone", Color(0.1, 0.1, 0.1), Vector3(-0.7745, 0.42, 0), Vector3(0.004, 0.5, 0.07))
	for x: float in [-0.47, 0.47]:                                # lifting loops of ribbed bar
		if v == 2 and x < 0.0:
			continue
		var y := 0.81
		k.tube("rusty", STEEL * 0.5, PartKit.smooth(PackedVector3Array([Vector3(x - 0.045, y, 0), Vector3(x - 0.043, y + 0.05, 0.003), Vector3(x, y + 0.078, 0.008), Vector3(x + 0.043, y + 0.05, 0.003), Vector3(x + 0.045, y, 0)]), 4), 0.0075, 7)
	if v == 2:                                                    # bent bars where the corner broke away
		k.wear = 0.98
		for q: Array in [[Vector3(-0.62, 0.66, 0.05), Vector3(-0.72, 0.72, 0.06), Vector3(-0.8, 0.79, 0.1)], [Vector3(-0.6, 0.67, -0.05), Vector3(-0.71, 0.71, -0.06), Vector3(-0.79, 0.69, -0.1)]]:
			k.tube("rusty", STEEL * 0.4, PartKit.smooth(PackedVector3Array(q), 4), 0.006, 6)
	for s: float in [-1.0, 1.0]:
		k.words("stone_paint", b if v == 0 else BLACK * 2.0, ["KP 14", "KP 52", "KP 9"][v], Vector3(-0.58, 0.45, s * 0.159), Vector3(s, 0, 0), Vector3(0, 0.99, -s * 0.144), 0.075)


## 0.58 wide, 0.88 high: one moulding: dished seat with slots, bowed back, arms running into the front legs.
static func _chair(k: PartKit, v: int) -> void:
	k.wear = [0.5, 0.35, 0.8][v]
	var col: Color = [Color(0.56, 0.56, 0.53), Color(0.02, 0.09, 0.3), Color(0.34, 0.05, 0.035)][v]
	var seat := func(x: float, z: float) -> Vector3:              # x, z −1..1
		var dish := 0.02 * (1.0 - x * x) * (1.0 - 0.6 * z * z)
		var lip := 0.03 * pow(maxf(z, 0.0), 5.0)
		return Vector3(x * lerpf(0.205, 0.235, z * 0.5 + 0.5), 0.435 - dish - lip + 0.018 * maxf(-z, 0.0), z * 0.215 - 0.005)
	var strips := [[-1.0, -0.56], [-0.47, -0.23], [-0.14, 0.14], [0.23, 0.47], [0.56, 1.0]]
	var skin := func(x0: float, x1: float, z0: float, z1: float) -> void:
		var top := []
		var low := []
		for j in 9:
			var a := []
			var b := []
			for i in 5:
				var p: Vector3 = seat.call(lerpf(x0, x1, i / 4.0), lerpf(z0, z1, j / 8.0))
				a.append(p)
				b.append(p - Vector3(0, 0.006, 0))
			top.append(a)
			low.append(b)
		k.grid("moulded", col, top, false, false, func(_p: Vector3) -> Vector3: return UP)
		k.grid("moulded", col, low, false, false, func(_p: Vector3) -> Vector3: return Vector3.DOWN)
		for i in [0, 4]:                                          # the slot's walls
			var wall := [[], []]
			for j in 9:
				wall[0].append(top[j][i])
				wall[1].append(low[j][i])
			var s := -1.0 if i == 0 else 1.0
			k.grid("moulded", col, wall, false, false, func(_p: Vector3) -> Vector3: return Vector3(s, 0, 0))
	for s: Array in strips:
		skin.call(s[0], s[1], -0.62, 0.45)
	skin.call(-1.0, 1.0, 0.45, 1.0)
	skin.call(-1.0, 1.0, -1.0, -0.62)
	# apron under the seat's edge
	var edge := PackedVector3Array()
	for p: Vector2 in [Vector2(-0.95, -1.0), Vector2(-1.0, 0.0), Vector2(-1.0, 0.9), Vector2(-0.6, 1.0), Vector2(0.6, 1.0), Vector2(1.0, 0.9), Vector2(1.0, 0.0), Vector2(0.95, -1.0)]:
		edge.append((seat.call(p.x, p.y) as Vector3) - Vector3(0, 0.02, 0))
	var es := []
	var smooth_edge := PartKit.smooth(edge, 3)
	for p in smooth_edge:
		es.append(Vector4(0.004, 0.022, 0.4, 0))
	k.loft("moulded", col, smooth_edge, es, RIGHT, 8)
	# rail: up from the front leg, along the arm, round the back
	var half := [Vector3(0.262, 0.43, 0.2), Vector3(0.272, 0.55, 0.2), Vector3(0.28, 0.628, 0.17), Vector3(0.284, 0.655, 0.09), Vector3(0.276, 0.672, -0.05), Vector3(0.25, 0.73, -0.17), Vector3(0.195, 0.815, -0.25), Vector3(0.105, 0.865, -0.29)]
	var path := PackedVector3Array()
	for p: Vector3 in half:
		path.append(Vector3(-p.x, p.y, p.z))
	path.append(Vector3(0, 0.88, -0.303))
	for i in range(half.size() - 1, -1, -1):
		path.append(half[i])
	path = PartKit.smooth(path, 3)
	var rows := []
	for i in path.size():                                         # a channel section, open side out: thin edges catch the light
		var t := (path[mini(i + 1, path.size() - 1)] - path[maxi(i - 1, 0)]).normalized()
		var out := Vector3(path[i].x, 0, path[i].z - 0.02).normalized()
		var wide := out if absf(t.y) < 0.75 else (Vector3(0, 0, 1) if absf(path[i].z) > absf(path[i].x) else Vector3(0, 0, 1))
		wide = (wide - t * wide.dot(t)).normalized()
		var n := wide.cross(t).normalized()
		if n.y < -0.05 or (absf(n.y) < 0.05 and n.dot(out) < 0.0):
			n = -n
		var w := 0.03 - 0.008 * absf(float(i) / path.size() - 0.5) * 2.0
		var row := []
		for q: Vector2 in [Vector2(-1, -0.6), Vector2(-1, 0.5), Vector2(-0.8, 1), Vector2(0, 1.25), Vector2(0.8, 1), Vector2(1, 0.5), Vector2(1, -0.6), Vector2(0.8, -0.2), Vector2(0, 0.1), Vector2(-0.8, -0.2)]:
			row.append(path[i] + wide * q.x * w + n * q.y * 0.011)
		rows.append(row)
	k.grid("moulded", col, rows, true)
	for i in 7:                                                   # back slats, bowed, from the seat to the rail
		var t := (i - 3) / 3.0
		var a: Vector3 = seat.call(t * 0.8, -0.98)
		var b := Vector3(t * 0.19, 0.865 - 0.075 * t * t * absf(t), -0.292 + 0.045 * t * t)
		var m := a.lerp(b, 0.45) + Vector3(0, 0, -0.028)
		var pts := PartKit.smooth(PackedVector3Array([a + Vector3(0, -0.012, 0.006), m, b]), 6)
		var sec := []
		for j in pts.size():
			sec.append(Vector4(0.0165 + 0.004 * sin(PI * j / pts.size()), 0.0035, 0.4, 0))
		k.loft("moulded", col, pts, sec, RIGHT, 8)
	for s: float in [-1.0, 1.0]:                                  # legs: an angle section that tapers and splays
		for f: Array in [[Vector3(0.262, 0.45, 0.2), Vector3(0.288, 0.0, 0.262), 1.0], [Vector3(0.2, 0.445, -0.2), Vector3(0.262, 0.0, -0.315), -1.0]]:
			var a: Vector3 = f[0] * Vector3(s, 1, 1)
			var b: Vector3 = f[1] * Vector3(s, 1, 1)
			var rows2 := []
			for j in 7:
				var t := j / 6.0
				var c := a.lerp(b, t) + Vector3(0, 0, float(f[2]) * 0.012 * sin(t * PI))
				var w := lerpf(0.055, 0.03, t)
				var row := []
				for q: Vector2 in [Vector2(0, 0), Vector2(-1, 0), Vector2(-1, -0.12), Vector2(-0.14, -0.14), Vector2(-0.12, -1), Vector2(0, -1)]:
					row.append(c + Vector3(q.x * w * s, 0, q.y * w * float(f[2])))
				rows2.append(row)
			k.grid("moulded", col, rows2, true)
			k.box("moulded", col * 0.8, b + Vector3(-0.012 * s, 0.003, -0.012 * float(f[2])), Vector3(0.03, 0.006, 0.03))


## One tyre lying round the y axis: walls, tread blocks, bead, hollow inside. 0.6 across, 0.16 wide.
static func _tyre(k: PartKit, bald: bool) -> void:
	var col := Color(0.018, 0.018, 0.019)
	var h := 0.082
	var out := PackedVector2Array([Vector2(0.178, -h * 0.72), Vector2(0.186, -h * 0.86), Vector2(0.205, -h * 0.9), Vector2(0.23, -h), Vector2(0.258, -h * 0.99), Vector2(0.279, -h * 0.86),
		Vector2(0.29, -h * 0.66), Vector2(0.294, -h * 0.3), Vector2(0.295, 0.0), Vector2(0.294, h * 0.3), Vector2(0.29, h * 0.66), Vector2(0.279, h * 0.86), Vector2(0.258, h * 0.99), Vector2(0.23, h),
		Vector2(0.205, h * 0.9), Vector2(0.186, h * 0.86), Vector2(0.178, h * 0.72)])
	var rows := []
	var inner := []
	for q in out:
		var row := []
		var r2 := []
		for i in 40:
			var a := TAU * i / 40.0
			row.append(Vector3(cos(a) * q.x, q.y, sin(a) * q.x))
			var r := minf(q.x, 0.28)
			r2.append(Vector3(cos(a) * r, q.y * (0.86 if q.x > 0.2 else 1.0), sin(a) * r))
		rows.append(row)
		inner.append(r2)
	var core := func(p: Vector3) -> Vector3: return p - Vector3(p.x, 0, p.z).normalized() * 0.23
	k.grid("tyre", col, rows, true, false, core)
	k.grid("tyre", col * 1.4, inner, true, false, func(p: Vector3) -> Vector3: return -(core.call(p) as Vector3))
	for y: float in [-1.0, 1.0]:                                  # raised rings on the wall
		k.torus("tyre", col, Vector3(0, y * h * 0.93, 0), UP, 0.213, 0.0022, 40, 4)
		k.torus("tyre", col, Vector3(0, y * h * 0.985, 0), UP, 0.262, 0.002, 40, 4)
	if bald:
		k.fine = true
	for i in 44:                                                  # tread: two shoulder rows and two staggered in the middle
		var a := TAU * i / 44.0
		for r: Array in [[-0.056, 0.3, 0.0], [-0.019, -0.35, 0.5], [0.019, 0.35, 0.0], [0.056, -0.3, 0.5]]:
			var t := a + TAU * float(r[2]) / 44.0
			var n := Vector3(cos(t), 0, sin(t))
			var tilt := Basis(n, float(r[1])) * Basis(Vector3(-sin(t), 0, cos(t)), UP, -n if false else Vector3(-sin(t), 0, cos(t)).cross(UP))
			k.box("tyre", col, n * (0.2945 if absf(r[0]) < 0.04 else 0.2915) + UP * float(r[0]), Vector3(0.031, 0.029, 0.006 if bald else 0.014), tilt)
	k.fine = true
	for y: float in [-1.0, 1.0]:
		for g: Array in [["KP ROADKING", -PI * 0.5], ["7.00-15", PI * 0.5]]:
			var text: String = g[0]
			for i in text.length():
				var t: float = float(g[1]) + (i - (text.length() - 1) * 0.5) * 0.075 * y
				var n := Vector3(cos(t), 0, sin(t))
				k.words("tyre", col * 2.6, text[i], n * 0.24 + UP * y * (h + 0.0008), Vector3(-n.z, 0, n.x) * y, n, 0.021)
	k.fine = false


static func _tyres(k: PartKit, v: int) -> void:
	k.wear = [0.5, 0.75, 0.9][v]
	match v:
		0:                                                        # leaning on the wall behind
			k.push(Transform3D(Basis(RIGHT, PI * 0.5 - 0.24), Vector3(0, 0.311, -0.38)))
			_tyre(k, false)
			k.pop()
		1:                                                        # two in a pile, the top one shoved aside
			k.push(Transform3D(Basis(UP, 0.4), Vector3(0, 0.082, 0)))
			_tyre(k, false)
			k.pop()
			k.push(Transform3D(Basis(UP, 1.7), Vector3(0.05, 0.247, -0.035)))
			_tyre(k, true)
			k.pop()
		_:                                                        # flat on the ground with last week's rain in it
			k.push(Transform3D(Basis(), Vector3(0, 0.082, 0)))
			_tyre(k, true)
			k.pop()
			_disc(k, "plastic_gloss", Color(0.012, 0.013, 0.01), 0.045, 0.235)
			var rng := _rng(v, 6)
			for i in 5:
				var a := rng.randf() * TAU
				k.box("fabric", Color(0.13, 0.09, 0.03) * rng.randf_range(0.6, 1.2), Vector3(cos(a), 0, sin(a)) * rng.randf_range(0.05, 0.17) + UP * 0.047, Vector3(0.035, 0.002, 0.016), Basis(UP, rng.randf() * 3.0))


## A tied bag: slumped where it touches the ground, pulled into folds under the knot.
static func _bag(k: PartKit, at: Vector3, r: float, h: float, col: Color, seed_: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var ph := []
	for i in 10:
		ph.append(rng.randf() * TAU)
	var rows := []
	var prof := [[0.0, 0.62], [0.012, 0.8], [0.06, 0.95], [0.14, 1.0], [0.24, 0.99], [0.34, 0.95], [0.44, 0.88], [0.53, 0.78], [0.61, 0.66], [0.68, 0.53], [0.74, 0.4], [0.79, 0.28], [0.83, 0.17], [0.86, 0.1], [0.885, 0.085]]
	for q: Array in prof:
		var y: float = q[0]
		var row := []
		for i in 44:
			var a := TAU * i / 44.0
			var lump := 0.075 * sin(a * 2.0 + ph[0] + y * 3.0) + 0.05 * sin(a * 3.0 + ph[1] - y * 5.0) + 0.032 * sin(a * 5.0 + ph[2] + y * 9.0)
			var fold := smoothstep(0.25, 0.8, y) * (0.11 * sin(a * 11.0 + ph[3] + sin(y * 6.0)) + 0.07 * sin(a * 17.0 + ph[4]))
			var crease := 0.022 * sin(a * 7.0 + y * 21.0 + ph[5]) * sin(y * 17.0 + a * 3.0 + ph[6])
			var rr: float = r * float(q[1]) * (1.0 + lump + fold + crease)
			row.append(at + Vector3(cos(a) * rr + y * h * 0.05 * sin(ph[7]), y * h, sin(a) * rr * 0.92 + y * h * 0.05 * cos(ph[7])))
		rows.append(row)
	k.grid("film", col, rows, true)
	k.fan("film", col, PackedVector3Array(rows[0]), at + UP * 0.1)
	var top: Vector3 = PartKit._centre(rows[rows.size() - 1])
	k.torus("film", col, top, UP, r * 0.1, r * 0.055, 12, 6)                         # the knot and its four ears
	k.blob("film", col, top + UP * 0.01, Vector3(0.6, 0.45, 0.6) * r * 0.2, Basis(), 0.9, 10, 6)
	for i in 4:
		var a: float = ph[8] + i * 1.57 + rng.randf_range(-0.3, 0.3)
		var d := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-d.z, 0, d.x)
		var ear := []
		for j in 5:
			var t := j / 4.0
			var c := top + d * (0.012 + t * r * 0.36) + UP * (0.02 + sin(t * 2.4) * r * 0.26)
			var w := r * (0.05 + 0.17 * t)
			ear.append([c - side * w + UP * 0.012 * sin(t * 7.0), c - side * w * 0.4 - UP * 0.01, c + side * w * 0.3 + UP * 0.012, c + side * w])
		k.grid("film", col, ear, false, false, func(_p: Vector3) -> Vector3: return UP)
		k.grid("film", col, ear, false, false, func(_p: Vector3) -> Vector3: return Vector3.DOWN)


static func _bags(k: PartKit, v: int) -> void:
	k.wear = 0.5
	var black := Color(0.007, 0.007, 0.0085)
	match v:
		0:
			_bag(k, Vector3(0, 0, 0), 0.225, 0.52, black, 11)
		1:                                                        # a big one with a small shop bag against it
			_bag(k, Vector3(-0.05, 0, -0.02), 0.215, 0.5, black, 23)
			_bag(k, Vector3(0.17, 0, 0.13), 0.115, 0.27, Color(0.2, 0.26, 0.27), 24)
		_:
			_bag(k, Vector3(0.03, 0, 0), 0.23, 0.44, Color(0.012, 0.045, 0.03), 37)
			_bag(k, Vector3(-0.17, 0, 0.12), 0.1, 0.24, black, 38)


## 0.56 across, 0.72 high: a fluted zinc can with hoops, handles and its lid (on it, or leaning).
static func _can(k: PartKit, at: Vector3, turn: float, lid_off: bool, dents: Array) -> void:
	k.push(Transform3D(Basis(UP, turn), at))
	var col := Color(0.33, 0.345, 0.355)
	var fl := PackedVector2Array()
	for i in 13:
		fl.append(Vector2(lerpf(0.222, 0.247, i / 12.0), 0.055 + i * 0.045))
	_turned(k, "zinc", col, fl, 96, dents, 24, 0.0075)
	_turned(k, "zinc", col * 0.55, fl, 48, dents, 24, 0.0075, true)
	_turned(k, "zinc", col, PackedVector2Array([Vector2(0.222, 0.0), Vector2(0.227, 0.004), Vector2(0.227, 0.05), Vector2(0.2235, 0.058)]), 40)
	_turned(k, "zinc", col, PackedVector2Array([Vector2(0.249, 0.588), Vector2(0.254, 0.596), Vector2(0.254, 0.61), Vector2(0.2495, 0.62), Vector2(0.251, 0.69), Vector2(0.258, 0.696), Vector2(0.26, 0.706), Vector2(0.256, 0.714), Vector2(0.249, 0.71), Vector2(0.246, 0.6)]), 40, dents)
	_disc(k, "zinc", col * 0.5, 0.06, 0.222)
	for s: float in [-1.0, 1.0]:                                  # drop handles on riveted plates
		k.box("zinc", col, Vector3(s * 0.253, 0.545, 0), Vector3(0.006, 0.05, 0.13))
		k.tube("zinc", col * 1.1, PartKit.smooth(PackedVector3Array([Vector3(s * 0.258, 0.55, -0.055), Vector3(s * 0.29, 0.52, -0.055), Vector3(s * 0.303, 0.498, 0), Vector3(s * 0.29, 0.52, 0.055), Vector3(s * 0.258, 0.55, 0.055)]), 3), 0.005, 6)
	var lid := func() -> void:
		var p := PackedVector2Array([Vector2(0.266, -0.03), Vector2(0.269, -0.028), Vector2(0.268, 0.0), Vector2(0.262, 0.007), Vector2(0.235, 0.009), Vector2(0.225, 0.02), Vector2(0.17, 0.037), Vector2(0.16, 0.034), Vector2(0.09, 0.048), Vector2(0.0, 0.052)])
		_turned(k, "zinc", col * 1.05, p, 40, [[0.7, 0.02, 0.12, 0.012]])
		k.lathe("zinc", col * 0.7, Vector3.ZERO, UP, PackedVector2Array([Vector2(0.264, -0.028), Vector2(0.262, 0.002), Vector2(0.0, 0.03)]), 40, 0.0, false)
		k.tube("zinc", col, PartKit.smooth(PackedVector3Array([Vector3(-0.055, 0.045, 0), Vector3(-0.05, 0.08, 0), Vector3(0.05, 0.08, 0), Vector3(0.055, 0.045, 0)]), 3), 0.006, 6)
	if lid_off:
		k.push(Transform3D(Basis(UP, -0.5) * Basis(RIGHT, PI * 0.5 - 0.24), Vector3(-0.09, 0.262, 0.335)))
		lid.call()
		k.pop()
	else:
		k.push(Transform3D(Basis(BACK, 0.035), Vector3(0, 0.712, 0)))
		lid.call()
		k.pop()
	k.pop()


## A 120-litre two-wheeled bin: tapered tub, lipped lid, axle and handle at the back. 0.48 × 0.55, 0.92 high.
static func _wheelie(k: PartKit, at: Vector3, turn: float, col: Color, words: String, lift: float) -> void:
	k.push(Transform3D(Basis(UP, turn), at))
	var secs := [[0.03, 0.175, 0.19], [0.045, 0.185, 0.2], [0.4, 0.2, 0.222], [0.79, 0.219, 0.245], [0.795, 0.232, 0.258], [0.84, 0.235, 0.262]]
	var rows := []
	for q: Array in secs:
		var row := []
		for p: Vector2 in PartKit.window(-q[1], q[1], -q[2], q[2], 0.045, 4):
			row.append(Vector3(p.x, q[0], p.y - 0.01))
		rows.append(row)
	k.grid("moulded", col, rows, true)
	k.fan("moulded", col * 0.7, PackedVector3Array(rows[0]), UP)
	k.fan("moulded", BLACK * 1.4, PackedVector3Array(rows[5]), Vector3.ZERO)
	for x: float in [-0.1, 0.1]:                                  # ribs down the front
		k.box("moulded", col, Vector3(x, 0.41, 0.216), Vector3(0.014, 0.66, 0.02), Basis(RIGHT, 0.062))
	k.push(Transform3D(Basis(RIGHT, -lift), Vector3(0, 0.85, -0.262)))
	var lid := []
	for q: Array in [[-0.02, 0.243, 0.0], [0.012, 0.243, 0.0], [0.028, 0.225, 0.02], [0.044, 0.16, 0.09], [0.047, 0.06, 0.2]]:
		var row := []
		for p: Vector2 in PartKit.window(-q[1], q[1], q[2], 0.545 - q[2], 0.05, 4):
			row.append(Vector3(p.x, q[0] + 0.012 * (1.0 - p.y / 0.55), p.y))
		lid.append(row)
	k.grid("moulded", col, lid, true)
	k.fan("moulded", col, PackedVector3Array(lid[4]), Vector3.ZERO)
	k.fan("moulded", col * 0.6, PackedVector3Array(lid[0]), UP)
	for x: float in [-0.12, 0.12]:
		k.box("moulded", col, Vector3(x, 0.02, 0.555), Vector3(0.07, 0.022, 0.03))        # tabs to lift it by
	k.pop()
	k.cyl("moulded", col, Vector3(-0.2, 0.855, -0.3), Vector3(0.2, 0.855, -0.3), 0.014, -1.0, 9)
	for x: float in [-0.19, 0.0, 0.19]:
		k.box("moulded", col, Vector3(x, 0.835, -0.28), Vector3(0.018, 0.04, 0.05))
	k.cyl("zinc", STEEL, Vector3(-0.25, 0.1, -0.21), Vector3(0.25, 0.1, -0.21), 0.01, -1.0, 8)
	for s: float in [-1.0, 1.0]:
		k.lathe("tyre", BLACK * 1.5, Vector3(s * 0.205, 0.1, -0.21), RIGHT * s, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.09, 0.0), Vector2(0.1, 0.01), Vector2(0.1, 0.035), Vector2(0.09, 0.045), Vector2(0.066, 0.045), Vector2(0.062, 0.036), Vector2(0.02, 0.036), Vector2(0.016, 0.05), Vector2(0.0, 0.05)]), 22)
	var tilt := Vector3(0, 0.998, 0.06)
	k.words("moulded", WHITE, words, Vector3(0, 0.62, 0.2245), RIGHT, tilt, 0.052)
	k.words("moulded", WHITE, "KALAPUR CITY", Vector3(0, 0.55, 0.2205), RIGHT, tilt, 0.028)
	k.pop()


static func _bins(k: PartKit, v: int) -> void:
	k.wear = [0.55, 0.45, 0.9][v]
	var green := Color(0.012, 0.13, 0.045)
	var blue := Color(0.012, 0.07, 0.24)
	match v:
		0:
			_can(k, Vector3(-0.62, 0, 0), 0.3, true, [[0.6, 0.35, 0.16, 0.02]])
			_can(k, Vector3(0.36, 0, -0.04), -0.4, false, [])
		1:
			_wheelie(k, Vector3(-0.36, 0, 0), 0.08, green, "WET WASTE", 0.0)
			_wheelie(k, Vector3(0.24, 0, -0.03), -0.12, blue, "DRY WASTE", 0.2)
			_bag(k, Vector3(0.7, 0, 0.02), 0.17, 0.36, BLACK * 0.5, 71)
		_:
			_can(k, Vector3(-0.58, 0, -0.02), 1.1, true, [[0.9, 0.4, 0.22, 0.045], [-0.8, 0.66, 0.2, 0.03]])
			k.wear = 0.75
			_wheelie(k, Vector3(0.34, 0, -0.02), 0.2, green, "WET WASTE", 0.0)


## 0.32 across, 0.55 high: foot ring, welded body, guard with hand holes, valve with its cap on a chain.
static func _gas(k: PartKit, v: int) -> void:
	k.wear = [0.4, 0.55, 0.85][v]
	var col: Color = [Color(0.36, 0.016, 0.012), Color(0.015, 0.075, 0.27), Color(0.3, 0.022, 0.014)][v]
	_turned(k, "old_paint", col, PackedVector2Array([Vector2(0.137, 0.0), Vector2(0.141, 0.003), Vector2(0.136, 0.012), Vector2(0.136, 0.055), Vector2(0.128, 0.07)]), 36)
	_turned(k, "old_paint", col * 0.5, PackedVector2Array([Vector2(0.133, 0.0), Vector2(0.133, 0.07)]), 36, [], 0, 0.0, true)
	var body := PackedVector2Array()
	for i in 9:
		var a := -PI * 0.5 + PI * 0.5 * i / 8.0
		body.append(Vector2(0.156 * pow(cos(a), 0.55) if i > 0 else 0.0, 0.135 + sin(a) * 0.09))
	for y: float in [0.17, 0.205, 0.235, 0.241]:
		body.append(Vector2(0.156, y))
	for y: float in [0.246, 0.254]:
		body.append(Vector2(0.1605, y))                          # the weld where the halves meet
	for y: float in [0.259, 0.265, 0.3, 0.335]:
		body.append(Vector2(0.156, y))
	for i in range(1, 9):
		var a := PI * 0.5 * i / 8.0
		body.append(Vector2(0.156 * pow(maxf(cos(a), 0.0), 0.55), 0.352 + sin(a) * 0.09))
	_turned(k, "old_paint", col, body, 40, [[], [[0.8, 0.2, 0.09, 0.012]], [[-0.7, 0.3, 0.12, 0.018], [1.2, 0.16, 0.08, 0.01]]][v])
	for half: float in [0.0, PI]:                                 # the guard: two curved plates, a rolled top, gaps for the hands
		var rows := []
		var back := []
		for j in 4:
			var row := []
			var r2 := []
			for i in 11:
				var a := half + lerpf(0.42, PI - 0.42, i / 10.0)
				var y := 0.405 + j * 0.034
				if j < 3 and i > 2 and i < 8 and j > 0:
					y = [0.0, 0.424, 0.49][j]
				row.append(Vector3(cos(a) * 0.1, y, sin(a) * 0.1))
				r2.append(Vector3(cos(a) * 0.0965, y, sin(a) * 0.0965))
			rows.append(row)
			back.append(r2)
		for part: Array in [[0, 1], [2, 3]]:
			for pair: Array in [[rows, 1.0], [back, -1.0]]:
				k.grid("old_paint", col, [pair[0][part[0]], pair[0][part[1]]], false, false, func(p: Vector3) -> Vector3: return Vector3(p.x, 0, p.z) * float(pair[1]))
		for side: Array in [[0, 3], [7, 11]]:                      # the uprights left and right of the hand hole
			for pair: Array in [[rows, 1.0], [back, -1.0]]:
				k.grid("old_paint", col, [pair[0][1].slice(side[0], side[1] + (1 if side[0] == 0 else 0)), pair[0][2].slice(side[0], side[1] + (1 if side[0] == 0 else 0))], false, false,
					func(p: Vector3) -> Vector3: return Vector3(p.x, 0, p.z) * float(pair[1]))
	k.torus("old_paint", col, Vector3(0, 0.51, 0), UP, 0.0985, 0.0062, 32, 7)
	var brass := Color(0.42, 0.27, 0.08)
	k.lathe("metal", brass, Vector3(0, 0.435, 0), UP, PackedVector2Array([Vector2(0.024, 0), Vector2(0.024, 0.014), Vector2(0.015, 0.016), Vector2(0.015, 0.045), Vector2(0.012, 0.05), Vector2(0.0, 0.05)]), 12)
	k.cyl("metal", brass, Vector3(0, 0.468, 0), Vector3(0.045, 0.468, 0), 0.0095, -1.0, 10)
	if v == 1:                                                    # in use: regulator and hose
		k.blob("moulded", Color(0.05, 0.05, 0.055), Vector3(0, 0.494, 0), Vector3(0.034, 0.016, 0.034), Basis(), 0.5, 14, 6)
		k.tube("tyre", Color(0.32, 0.09, 0.02), PartKit.smooth(PackedVector3Array([Vector3(0.03, 0.494, 0), Vector3(0.09, 0.525, 0.01), Vector3(0.15, 0.44, 0.03), Vector3(0.168, 0.25, 0.05), Vector3(0.18, 0.05, 0.08), Vector3(0.17, 0.009, 0.15), Vector3(0.06, 0.009, 0.21), Vector3(-0.09, 0.009, 0.2), Vector3(-0.17, 0.009, 0.12)]), 5), 0.0065, 7)
	else:
		k.lathe("moulded", WHITE, Vector3(0, 0.485, 0), UP, PackedVector2Array([Vector2(0.019, 0), Vector2(0.019, 0.02), Vector2(0.014, 0.026), Vector2(0, 0.026)]), 12)
	k.fine = true
	for i in 6:                                                   # vents through the foot ring
		var a := TAU * i / 6.0 + 0.3
		k.box("rusty", BLACK, Vector3(sin(a) * 0.1362, 0.034, cos(a) * 0.1362), Vector3(0.045, 0.016, 0.002), Basis(UP, a))
	k.box("zinc", STEEL, Vector3(0, 0.46, 0.1015), Vector3(0.04, 0.022, 0.0015))
	k.fine = false
	_round_words(k, "stone_paint", WHITE, ["JYOTI GAS", "JYOTI GAS", "JYOTI GAS"][v], 0.1572, 0.0, 0.318, 0.034)
	_round_words(k, "stone_paint", WHITE, ["14.2 KG", "19 KG", "14.2 KG"][v], 0.1572, 0.0, 0.192, 0.028)


## 0.52 × 0.43, 1.12 high: a street's feeder pillar on its concrete foot: pitched roof, door, hinges, lock, warning plate.
static func _pillar(k: PartKit, v: int) -> void:
	k.wear = [0.4, 0.65, 0.88][v]
	var col: Color = [Color(0.2, 0.24, 0.2), Color(0.1, 0.19, 0.26), Color(0.25, 0.25, 0.23)][v]
	k.chamfer = 0.008
	k.box("cast_stone", Color(0.3, 0.3, 0.3), Vector3(0, 0.06, 0), Vector3(0.5, 0.12, 0.41))
	k.chamfer = 0.003
	k.box("old_paint", col, Vector3(0, 0.59, -0.005), Vector3(0.45, 0.94, 0.34))
	var f := 0.165
	k.chamfer = 0.004
	var open := v == 2
	var hinge := Transform3D(Basis(UP, -0.0 if not open else -0.5), Vector3(-0.205, 0.585, f + 0.008))
	if open:                                                      # the door hangs open a hand's width: fuses inside
		k.box("moulded", BLACK * 2.0, Vector3(0, 0.585, f + 0.001), Vector3(0.39, 0.84, 0.004))
		for i in 3:
			for j in 2:
				k.box("moulded", Color(0.45, 0.42, 0.36), Vector3(0.02 + i * 0.062, 0.72 - j * 0.17, f + 0.008), Vector3(0.045, 0.1, 0.02))
				k.tube("tyre", [Color(0.3, 0.02, 0.015), Color(0.4, 0.24, 0.02), Color(0.015, 0.05, 0.25)][i], PartKit.smooth(PackedVector3Array([Vector3(0.02 + i * 0.062, 0.67 - j * 0.17, f + 0.012), Vector3(0.03 + i * 0.05, 0.62 - j * 0.17, f + 0.022), Vector3(0.0 + i * 0.05, 0.5 - j * 0.17, f + 0.008)]), 4), 0.005, 6)
	k.push(hinge)
	k.box("old_paint", col * 1.04, Vector3(0.205, 0, 0), Vector3(0.405, 0.865, 0.014))
	k.box("old_paint", col, Vector3(0.205, 0, 0.0075), Vector3(0.33, 0.79, 0.006))                   # pressed panel
	k.chamfer = 0.0
	for y: float in [-0.35, 0.0, 0.35]:
		k.cyl("old_paint", col * 0.8, Vector3(-0.004, y - 0.035, 0.008), Vector3(-0.004, y + 0.035, 0.008), 0.008, -1.0, 8)
	k.lathe("zinc", STEEL, Vector3(0.37, 0.03, 0.01), BACK, PackedVector2Array([Vector2(0.026, 0), Vector2(0.026, 0.006), Vector2(0.012, 0.008), Vector2(0.012, 0.026), Vector2(0, 0.026)]), 14)
	k.box("zinc", STEEL, Vector3(0.37, -0.005, 0.034), Vector3(0.016, 0.1, 0.009))
	if not open:                                                  # hasp and padlock
		k.box("zinc", STEEL, Vector3(0.385, -0.12, 0.012), Vector3(0.05, 0.022, 0.006))
		k.tube("zinc", STEEL, PartKit.smooth(PackedVector3Array([Vector3(0.36, -0.147, 0.022), Vector3(0.36, -0.125, 0.022), Vector3(0.372, -0.115, 0.022), Vector3(0.384, -0.125, 0.022), Vector3(0.384, -0.147, 0.022)]), 3), 0.0035, 6)
		k.box("metal", Color(0.4, 0.27, 0.09), Vector3(0.372, -0.162, 0.022), Vector3(0.036, 0.032, 0.014))
	for i in 7:                                                   # louvres, top and bottom
		for y: float in [0.3, -0.36]:
			k.box("old_paint", col * 0.9, Vector3(0.205, y + i * 0.014 - (0.0 if y > 0.0 else 0.0), 0.014), Vector3(0.2, 0.005, 0.01), Basis(RIGHT, 0.6))
	# the warning plate: yellow, a black flash in a triangle
	k.box("stone_paint", YELLOW, Vector3(0.19, 0.17, 0.0115), Vector3(0.2, 0.15, 0.002))
	var z := 0.0132
	k.plate("stone_paint", BLACK, Vector3(0.19, 0.187, z), RIGHT, UP, PackedVector2Array([Vector2(-0.047, -0.03), Vector2(0.047, -0.03), Vector2(0, 0.05)]), 0.0008)
	k.plate("stone_paint", YELLOW, Vector3(0.19, 0.187, z + 0.0006), RIGHT, UP, PackedVector2Array([Vector2(-0.036, -0.0235), Vector2(0.036, -0.0235), Vector2(0, 0.0375)]), 0.0008)
	k.plate("stone_paint", BLACK, Vector3(0.19, 0.187, z + 0.0012), RIGHT, UP, PackedVector2Array([Vector2(0.004, 0.022), Vector2(-0.009, -0.002), Vector2(-0.001, -0.002), Vector2(-0.004, -0.019), Vector2(0.009, 0.006), Vector2(0.001, 0.006)]), 0.0008)
	k.words("stone_paint", BLACK, "DANGER", Vector3(0.19, 0.139, z), RIGHT, UP, 0.026)
	k.words("stone_paint", BLACK, "415 VOLTS", Vector3(0.19, 0.113, z), RIGHT, UP, 0.018)
	k.words("stone_paint", WHITE, ["KEB 114", "KEB 207", "KEB 63"][v], Vector3(0.14, -0.21, 0.0112), RIGHT, UP, 0.036)
	if v == 1:                                                    # bills pasted on it and torn off again
		for q: Array in [[Vector3(0.12, -0.03, 0.0112), 0.11, 0.13, 0.1], [Vector3(0.25, 0.02, 0.0114), 0.09, 0.1, -0.08]]:
			var o := PackedVector2Array()
			var rng := _rng(v, 9 + int(q[1] * 100.0))
			for i in 14:
				var a := TAU * i / 14.0
				o.append(Vector2(clampf(cos(a) * 1.3, -1, 1) * q[1] * 0.5, clampf(sin(a) * 1.3, -1, 1) * q[2] * 0.5) * rng.randf_range(0.6, 1.0))
			k.plate("cast_stone", Color(0.5, 0.48, 0.42), q[0], Vector3(cos(q[3]), sin(q[3]), 0), Vector3(-sin(q[3]), cos(q[3]), 0), o, 0.0008)
	k.pop()
	k.chamfer = 0.0
	# the roof: sheet folded to throw the rain off
	var roof := []
	for q: Vector2 in [Vector2(-0.215, 1.05), Vector2(-0.215, 1.072), Vector2(-0.2, 1.08), Vector2(0.0, 1.118), Vector2(0.195, 1.08), Vector2(0.205, 1.072), Vector2(0.205, 1.05)]:
		roof.append(PackedVector3Array([Vector3(-0.257, q.y, q.x), Vector3(0.0, q.y, q.x), Vector3(0.257, q.y, q.x)]))
	k.grid("old_paint", col * 0.92, roof, false, false, func(p: Vector3) -> Vector3: return Vector3(0, p.y - 0.9, p.z))
	k.box("old_paint", col * 0.6, Vector3(0, 1.058, -0.005), Vector3(0.5, 0.012, 0.41))
	for s: float in [-1.0, 1.0]:
		k.plate("old_paint", col * 0.92, Vector3(s * 0.2565, 0, 0), BACK, UP, PackedVector2Array([Vector2(-0.215, 1.05), Vector2(0.205, 1.05), Vector2(0.205, 1.072), Vector2(0.0, 1.118), Vector2(-0.215, 1.072)]), 0.002)
	k.tube("moulded", BLACK * 1.6, PartKit.smooth(PackedVector3Array([Vector3(0.232, 0.5, -0.05), Vector3(0.25, 0.46, -0.05), Vector3(0.25, 0.2, -0.05), Vector3(0.252, 0.0, -0.05)]), 4), 0.015, 8)      # a later cable, tacked down the side


## 0.59 wide, 1.40 high: a porter's sack truck: two bent rails, rungs, a nose plate, solid tyres.
static func _truck(k: PartKit, v: int) -> void:
	k.wear = [0.55, 0.75, 0.9][v]
	var col: Color = [Color(0.012, 0.075, 0.23), Color(0.35, 0.035, 0.02), Color(0.03, 0.12, 0.05)][v]
	for s: float in [-1.0, 1.0]:
		var rail := PartKit.smooth(PackedVector3Array([Vector3(s * 0.19, 0.03, 0.05), Vector3(s * 0.19, 0.4, 0.02), Vector3(s * 0.19, 0.9, -0.02), Vector3(s * 0.19, 1.2, -0.045), Vector3(s * 0.192, 1.34, -0.1), Vector3(s * 0.195, 1.385, -0.2), Vector3(s * 0.196, 1.39, -0.27)]), 5)
		k.tube("old_paint", col, rail, 0.0155, 10)
		k.tube("tyre", BLACK * 1.4, PackedVector3Array([Vector3(s * 0.195, 1.386, -0.18), Vector3(s * 0.196, 1.39, -0.285)]), 0.0195, 10)
		k.tube("old_paint", col, PackedVector3Array([Vector3(s * 0.19, 0.42, 0.018), Vector3(s * 0.19, 0.24, -0.1), Vector3(s * 0.19, 0.13, -0.13)]), 0.011, 8)      # stay to the axle
		k.box("old_paint", col, Vector3(s * 0.19, 0.115, -0.045), Vector3(0.008, 0.06, 0.2), Basis(RIGHT, -0.15))
		var hub := Vector3(s * 0.262, 0.125, -0.13)
		k.lathe("tyre", BLACK * 1.3, hub - RIGHT * s * 0.025, RIGHT * s, PackedVector2Array([Vector2(0.078, 0.0), Vector2(0.108, 0.0), Vector2(0.121, 0.008), Vector2(0.125, 0.018), Vector2(0.125, 0.032), Vector2(0.121, 0.042), Vector2(0.108, 0.05), Vector2(0.078, 0.05), Vector2(0.076, 0.044)]), 28, 0.0, false)
		k.lathe("old_paint", YELLOW * 0.7, hub - RIGHT * s * 0.022, RIGHT * s, PackedVector2Array([Vector2(0.079, 0.0), Vector2(0.079, 0.044), Vector2(0.07, 0.044), Vector2(0.064, 0.03), Vector2(0.026, 0.024), Vector2(0.024, 0.05), Vector2(0.0, 0.05)]), 24)
		k.fine = true
		for i in 5:
			var a := TAU * i / 5.0
			k.cyl("rusty", BLACK, hub + Vector3(s * 0.0045, sin(a) * 0.045, cos(a) * 0.045), hub + Vector3(s * 0.0062, sin(a) * 0.045, cos(a) * 0.045), 0.011, -1.0, 10)
		k.bolt(hub + RIGHT * s * 0.028, RIGHT * s, 0.009)
		k.fine = false
	k.cyl("zinc", STEEL, Vector3(-0.29, 0.125, -0.13), Vector3(0.29, 0.125, -0.13), 0.009, -1.0, 8)
	for r: Array in [[0.18, 0.038], [0.5, 0.012], [0.82, -0.014], [1.14, -0.04]]:      # rungs, bowed so a drum sits in them
		k.tube("old_paint", col, PartKit.smooth(PackedVector3Array([Vector3(-0.19, r[0], r[1]), Vector3(-0.1, r[0], r[1] - 0.022), Vector3(0.1, r[0], r[1] - 0.022), Vector3(0.19, r[0], r[1])]), 4), 0.0105, 8)
	k.box("old_paint", col, Vector3(0, 0.66, -0.024), Vector3(0.03, 0.98, 0.005), Basis(RIGHT, -0.08))
	k.chamfer = 0.002                                             # nose plate, worn bright by loads
	k.box("rusty", STEEL * 0.8, Vector3(0, 0.022, 0.165), Vector3(0.42, 0.007, 0.25), Basis(RIGHT, 0.03))
	k.box("rusty", STEEL * 0.8, Vector3(0, 0.07, 0.045), Vector3(0.42, 0.1, 0.007))
	k.chamfer = 0.0
	if v == 0:
		return
	if v == 1:                                                    # a sack of rice still on it
		var secs := []
		var path := PackedVector3Array()
		for i in 13:
			var t := i / 12.0
			path.append(Vector3(0.012 * sin(t * 6.0), 0.03 + t * 0.62, 0.135 - 0.03 * t))
			var w := 0.17 * pow(sin(PI * clampf(t * 0.93 + 0.06, 0.0, 1.0)), 0.3) * (1.0 + 0.01 * sin(t * 17.0))
			secs.append(Vector4(w, w * 0.62, 0.72, 0.004 * sin(t * 19.0)))
		k.loft("fabric", Color(0.42, 0.36, 0.25), path, secs, RIGHT, 22)
		k.words("stone_paint", Color(0.02, 0.1, 0.05), "RICE", Vector3(0.005, 0.38, 0.2365), RIGHT, Vector3(0, 0.999, -0.045), 0.075)
		k.words("stone_paint", Color(0.02, 0.1, 0.05), "50 KG", Vector3(0.005, 0.29, 0.2385), RIGHT, Vector3(0, 0.999, -0.045), 0.05)
	else:                                                         # its rope, looped over the handles
		k.tube("fabric", Color(0.3, 0.24, 0.14), PartKit.smooth(PackedVector3Array([Vector3(-0.2, 1.3, -0.06), Vector3(-0.17, 1.02, 0.02), Vector3(-0.06, 0.8, 0.03), Vector3(0.05, 0.88, 0.03), Vector3(0.0, 1.1, 0.01), Vector3(0.12, 1.12, 0.0), Vector3(0.205, 1.32, -0.06)]), 5), 0.008, 7)


## 8.7 m: an eight-sided zinc post on a plinth, a short bracket, a sodium lantern over the lens (LAMP_HEAD).
static func _lamp(k: PartKit, v: int) -> void:
	k.wear = [0.3, 0.55, 0.8][v]
	var zinc := Color(0.3, 0.31, 0.32)
	k.chamfer = 0.03
	k.box("cast_stone", Color(0.3, 0.3, 0.3), Vector3(0, 0.1, 0), Vector3(0.5, 0.24, 0.5))
	k.chamfer = 0.0
	k.box("zinc", zinc, Vector3(0, 0.232, 0), Vector3(0.36, 0.024, 0.36))
	for x: float in [-0.13, 0.13]:
		for z: float in [-0.13, 0.13]:
			k.cyl("rusty", STEEL * 0.6, Vector3(x, 0.24, z), Vector3(x, 0.3, z), 0.012, -1.0, 7)
			k.cyl("rusty", STEEL * 0.6, Vector3(x, 0.244, z), Vector3(x, 0.264, z), 0.024, -1.0, 6)
	var rows := []
	for q: Vector2 in [Vector2(0.115, 0.24), Vector2(0.113, 0.5), Vector2(0.104, 1.6), Vector2(0.09, 3.6), Vector2(0.074, 5.8), Vector2(0.056, 8.2), Vector2(0.054, 8.42)]:
		var row := []
		for i in 8:
			row.append(Vector3(sin(TAU * (i + 0.5) / 8.0) * q.x, q.y, cos(TAU * (i + 0.5) / 8.0) * q.x))
		rows.append(row)
	for i in 8:                                                   # flat faces with crisp folds
		var face := []
		for row: Array in rows:
			face.append([row[i], row[(i + 1) % 8]])
		k.grid("zinc", zinc, face, false, false, func(p: Vector3) -> Vector3: return Vector3(p.x, 0, p.z))
	k.fine = true
	for i in 4:                                                   # stiffeners at the foot, the wiring door and its lock
		var a := TAU * i / 4.0
		k.plate("zinc", zinc, Vector3(sin(a) * 0.105, 0.244, cos(a) * 0.105), Vector3(sin(a), 0, cos(a)), UP, PackedVector2Array([Vector2(0, 0), Vector2(0.065, 0), Vector2(0.065, 0.02), Vector2(0.0, 0.14)]), 0.008)
	k.box("zinc", zinc * 0.9, Vector3(0, 0.95, 0.1035), Vector3(0.075, 0.3, 0.005))
	k.box("rusty", BLACK, Vector3(0, 0.95, 0.102), Vector3(0.083, 0.308, 0.004))
	k.bolt(Vector3(0, 1.06, 0.106), BACK, 0.006)
	k.fine = false
	for i in 4 if v > 0 else 0:                                   # painted bands so nobody drives into it
		var y := 0.42 + i * 0.24
		var r := lerpf(0.114, 0.104, y / 1.6) + 0.0012
		var ring := [[], []]
		for j in 9:
			var a := TAU * (j + 0.5) / 8.0
			for t in 2:
				ring[t].append(Vector3(sin(a) * r, y + t * 0.24, cos(a) * r))
		k.grid("stone_paint", YELLOW if i % 2 == 0 else BLACK * 2.0, ring, false, false, func(p: Vector3) -> Vector3: return Vector3(p.x, 0, p.z))
	k.words("stone_paint", BLACK * 1.5 if v == 0 else BLACK, ["KP 118", "KP 121", "KP 140"][v], Vector3(0, 1.62, 0.0985), RIGHT, UP, 0.05)
	# bracket and lantern
	k.tube("zinc", zinc, PartKit.smooth(PackedVector3Array([Vector3(0, 8.3, 0), Vector3(0, 8.5, 0.0), Vector3(0, 8.56, 0.06), Vector3(0, 8.575, 0.16)]), 4), 0.034, 10)
	k.lathe("zinc", zinc, Vector3(0, 8.28, 0), UP, PackedVector2Array([Vector2(0.058, 0), Vector2(0.066, 0.01), Vector2(0.066, 0.1), Vector2(0.05, 0.12)]), 12)
	var path := PackedVector3Array()
	var secs := []
	for q: Array in [[0.1, 0.045, 0.045, 0.0], [0.14, 0.075, 0.06, 0.0], [0.24, 0.125, 0.07, 0.0], [0.4, 0.15, 0.072, 0.0], [0.56, 0.135, 0.062, -0.004], [0.66, 0.09, 0.045, -0.01], [0.69, 0.05, 0.026, -0.016]]:
		path.append(Vector3(0, 8.565 + float(q[3]), q[0]))
		secs.append(Vector4(q[1], q[2], 0.72, 0))
	k.loft("cast", Color(0.34, 0.35, 0.36), path, secs, RIGHT, 18)
	k.box("cast", Color(0.26, 0.27, 0.28), Vector3(0, 8.505, 0.4), Vector3(0.25, 0.03, 0.42))
	k.box("cast", Color(0.3, 0.31, 0.32), Vector3(0, 8.645, 0.3), Vector3(0.06, 0.03, 0.06))      # its light sensor
	k.blob("lens", Color.WHITE, Vector3(0, 8.488, LAMP_HEAD.z + 0.05), Vector3(0.105, 0.05, 0.17), Basis(), 0.7, 16, 8)
	if v == 2:                                                    # a junction box and a cable somebody strapped on
		k.box("moulded", Color(0.2, 0.2, 0.19), Vector3(0.0, 2.6, 0.125), Vector3(0.16, 0.22, 0.09))
		k.tube("moulded", BLACK, PackedVector3Array([Vector3(0.03, 2.71, 0.12), Vector3(0.035, 3.4, 0.105), Vector3(0.03, 5.6, 0.088), Vector3(0.02, 8.2, 0.066)]), 0.009, 6)
		for y: float in [2.52, 2.68, 3.8, 5.0, 6.6]:
			k.torus("zinc", STEEL, Vector3(0, y, 0), UP, lerpf(0.108, 0.064, y / 8.2) + 0.008, 0.006, 12, 4)
