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


# ---------------------------------------------------------------- barriers and canopies (D-1416)

## A row of concrete jersey barriers `l` m long on z (origin at the foot centre, 0.6 wide, 1.1 tall): 2 m sections
## with the sloped safety profile, a dark joint and steel pin between each, lifting slots at the foot, faded
## red-and-white bands, chips and tyre scuffs.
static func jersey_row(k: PartKit, l: float, seed_i: int) -> void:
	var conc := Color(0.27, 0.265, 0.25)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_i
	var n := maxi(1, int(round(l / 2.0)))
	var sl := l / float(n)
	var prof := PackedVector2Array([Vector2(0.3, 0.0), Vector2(0.3, 0.08), Vector2(0.2, 0.33), Vector2(0.09, 1.05), Vector2(0.075, 1.1)])
	for i in n:
		var z := -l * 0.5 + (i + 0.5) * sl
		var len_i := sl - 0.03
		for s: float in [-1.0, 1.0]:
			for p in prof.size() - 1:
				var a := prof[p]
				var b := prof[p + 1]
				var mid := Vector3(s * (a.x + b.x) * 0.5, (a.y + b.y) * 0.5, z)
				var seg := Vector2(b.x - a.x, b.y - a.y)
				var ang := atan2(seg.x, seg.y)
				k.box("paint_matte", conc.darkened(rng.randf() * 0.08), mid, Vector3(0.03, seg.length() + 0.005, len_i), Basis(Vector3.BACK, s * ang))
		k.box("paint_matte", conc, Vector3(0, 0.55, z), Vector3(0.36, 1.05, len_i - 0.02))   # core
		k.box("paint_matte", conc.lightened(0.05), Vector3(0, 1.1, z), Vector3(0.15, 0.01, len_i))
		for s: float in [-1.0, 1.0]:
			k.box("paint_matte", Color(0.03, 0.03, 0.03), Vector3(s * 0.301, 0.05, z), Vector3(0.004, 0.08, 0.3))   # lifting slot
			if i % 2 == 0:   # faded band
				k.box("paint_matte", Color(0.4, 0.06, 0.04), Vector3(s * 0.165, 0.75, z), Vector3(0.004, 0.5, len_i * 0.5), Basis(Vector3.BACK, s * 0.17))
			for c in 3:   # chips and scuffs
				k.box("paint_matte", conc.darkened(0.3), Vector3(s * 0.26, rng.randf_range(0.1, 0.3), z + rng.randf_range(-0.8, 0.8)),
					Vector3(0.004, rng.randf_range(0.03, 0.1), rng.randf_range(0.1, 0.4)), Basis(Vector3.BACK, s * 0.38))
		if i > 0:
			k.cyl("metal", Color(0.12, 0.08, 0.05), Vector3(0, 1.0, z - sl * 0.5), Vector3(0, 1.15, z - sl * 0.5), 0.02, -1.0, 6)


## A concrete-block wall `l` m long on x (origin at the foot centre, `h` tall, `t` thick): hollow blocks laid half-
## bond with recessed mortar, a cast coping, rust streaks from old fixings, a damp foot and a stencilled marking.
static func block_wall(k: PartKit, l: float, h: float, t: float, seed_i: int) -> void:
	var block := Color(0.22, 0.215, 0.2)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_i
	k.box("paint_matte", Color(0.1, 0.1, 0.095), Vector3(0, (h - 0.06) * 0.5, 0), Vector3(l, h - 0.06, t - 0.02))
	var rows := int((h - 0.06) / 0.2)
	var bh := (h - 0.06) / float(rows)
	for r in rows:
		var x := -l * 0.5 - (0.2 if r % 2 == 1 else 0.0)
		while x < l * 0.5:
			var x0 := maxf(x, -l * 0.5)
			var x1 := minf(x + 0.4, l * 0.5)
			if x1 - x0 > 0.05:
				var tone := block.lightened(rng.randf_range(-0.04, 0.06))
				k.box("paint_matte", tone, Vector3((x0 + x1) * 0.5, r * bh + bh * 0.5, 0), Vector3(x1 - x0 - 0.012, bh - 0.012, t))
			x += 0.4
	k.box("paint_matte", block.lightened(0.1), Vector3(0, h - 0.03, 0), Vector3(l + 0.04, 0.06, t + 0.06))   # coping
	for s: float in [-1.0, 1.0]:
		k.box("paint_matte", Color(0.07, 0.08, 0.05), Vector3(0, 0.12, s * (t * 0.5 + 0.002)), Vector3(l, 0.24, 0.003))   # damp
		for i in int(l / 2.0):
			var x := rng.randf_range(-l * 0.45, l * 0.45)
			var y := rng.randf_range(h * 0.4, h * 0.9)
			k.box("metal_dark", Color(0.06, 0.05, 0.04), Vector3(x, y, s * (t * 0.5 + 0.006)), Vector3(0.03, 0.03, 0.012))
			k.box("paint_matte", Color(0.22, 0.09, 0.03), Vector3(x, y - 0.2, s * (t * 0.5 + 0.003)), Vector3(0.03, 0.4, 0.002))


## A steel canopy (origin at the floor centre, `w` on x, `d` on z, the roof underside at `h`): square hollow posts on
## base plates at the corners and the middle of the long sides, I-section beams, purlins, a corrugated roof with a
## slight fall, a gutter and downpipe, a caged lamp under each bay.
static func canopy(k: PartKit, w: float, d: float, h: float, post_xs := []) -> void:
	var steel := Color(0.16, 0.17, 0.18)
	k.custom_mats["lamp"] = StandardMaterial3D.new()
	(k.custom_mats["lamp"] as StandardMaterial3D).emission_enabled = true
	(k.custom_mats["lamp"] as StandardMaterial3D).emission = Color(1.0, 0.85, 0.6)
	(k.custom_mats["lamp"] as StandardMaterial3D).emission_energy_multiplier = 3.0
	var xs: Array = post_xs if not post_xs.is_empty() else [-w * 0.5 + 0.5, 0.0, w * 0.5 - 0.5]
	for x: float in xs:
		for sz: float in [-1.0, 1.0]:
			var p := Vector3(x, 0, sz * (d * 0.5 - 0.4))
			k.box("paint", steel, p + Vector3(0, (h - 0.2) * 0.5, 0), Vector3(0.2, h - 0.2, 0.2))
			k.box("paint", steel, p + Vector3(0, 0.01, 0), Vector3(0.4, 0.02, 0.4))
		k.box("paint", steel, Vector3(x, h - 0.15, 0), Vector3(0.14, 0.3, d))   # cross beam
	for sz: float in [-1.0, 1.0]:
		k.box("paint", steel, Vector3(0, h - 0.15, sz * (d * 0.5 - 0.4)), Vector3(w, 0.3, 0.14))
	var purlins := int(d / 1.2)
	for i in purlins + 1:
		k.box("paint", steel.lightened(0.05), Vector3(0, h + 0.05, -d * 0.5 + i * d / float(purlins)), Vector3(w, 0.1, 0.06))
	var sheets := int(w / 0.5)
	for i in sheets:
		k.box("metal", Color(0.24, 0.26, 0.26).darkened(0.08 * float(i % 2)), Vector3(-w * 0.5 + (i + 0.5) * w / float(sheets), h + 0.12, 0),
			Vector3(w / float(sheets) - 0.01, 0.03, d + 0.3), Basis(Vector3.RIGHT, 0.03 * float(i % 2 * 2 - 1) * 0.0 + 0.03))
	k.box("metal", Color(0.2, 0.2, 0.2), Vector3(0, h + 0.05, d * 0.5 + 0.2), Vector3(w, 0.12, 0.14))   # gutter
	k.cyl("paint", Color(0.2, 0.2, 0.2), Vector3(w * 0.5 - 0.3, h, d * 0.5 + 0.2), Vector3(w * 0.5 - 0.3, 0.1, d * 0.5 + 0.2), 0.05, -1.0, 8)
	for x: float in [-w * 0.25, w * 0.25]:
		k.box("paint", Color(0.1, 0.1, 0.1), Vector3(x, h - 0.38, 0), Vector3(0.3, 0.12, 0.2))
		k.box("lamp", Color.WHITE, Vector3(x, h - 0.46, 0), Vector3(0.26, 0.03, 0.16))


## A dockside pump hut 3.0 × 2.8 × 2.6 (D-1416; origin at the foot centre, the door +z): block walls, a flat roof
## slab with an overhang and drip, a steel door with a hasp, a louvred vent, a pipe out of the side to a valve with
## a red handwheel, a warning plate and a lamp over the door.
static func pump_hut(k: PartKit) -> void:
	for s: float in [-1.0, 1.0]:
		k.push(Transform3D(Basis(), Vector3(0, 0, s * 1.15)))
		block_wall(k, 3.0, 2.7, 0.3, 21 + int(s))
		k.pop()
		k.push(Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(s * 1.35, 0, 0)))
		block_wall(k, 2.0, 2.7, 0.3, 23 + int(s))
		k.pop()
	k.box("paint_matte", Color(0.2, 0.2, 0.19), Vector3(0, 2.76, 0), Vector3(3.3, 0.12, 2.9))
	k.box("paint", Color(0.12, 0.22, 0.2), Vector3(0.4, 1.0, 1.32), Vector3(0.9, 2.0, 0.04))   # door
	k.box("metal", Color(0.1, 0.1, 0.1), Vector3(0.8, 1.05, 1.35), Vector3(0.1, 0.05, 0.03))
	for i in 6:
		k.box("metal", Color(0.2, 0.21, 0.21), Vector3(-0.8, 1.7 + i * 0.07, 1.33), Vector3(0.5, 0.02, 0.04), Basis(Vector3.RIGHT, 0.5))
	k.box("paint", Color(0.85, 0.7, 0.05), Vector3(0.4, 2.2, 1.33), Vector3(0.3, 0.2, 0.004))
	k.cyl("metal", Color(0.2, 0.08, 0.03), Vector3(1.5, 0.5, 0.3), Vector3(2.4, 0.5, 0.3), 0.09, -1.0, 12)
	k.cyl("metal", Color(0.2, 0.08, 0.03), Vector3(2.4, 0.5, 0.3), Vector3(2.4, 0.05, 0.3), 0.09, -1.0, 12)
	k.cyl("metal", Color(0.2, 0.2, 0.2), Vector3(1.95, 0.5, 0.3), Vector3(1.95, 0.85, 0.3), 0.03, -1.0, 8)
	k.torus("paint", Color(0.55, 0.05, 0.03), Vector3(1.95, 0.88, 0.3), Vector3.UP, 0.14, 0.015, 16, 6)
	k.box("paint", Color(0.1, 0.1, 0.1), Vector3(0.4, 2.45, 1.4), Vector3(0.2, 0.1, 0.15))


## A cold-store rack 3.0 × 2.0 × 0.8 (D-1417; origin at the foot centre, the open front +z): galvanised uprights and
## wire-mesh decks on four levels, loaded with fish crates in three colours, some with ice heaped in them, drips of
## melt on the floor.
static func cold_rack(k: PartKit, seed_i: int) -> void:
	var galv := Color(0.42, 0.43, 0.43)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			k.box("metal", galv, Vector3(sx * 1.47, 1.0, sz * 0.37), Vector3(0.05, 2.0, 0.05))
	var cols := [Color(0.05, 0.15, 0.45), Color(0.5, 0.05, 0.03), Color(0.6, 0.45, 0.02)]
	for lv in 4:
		var y := 0.1 + lv * 0.6
		for sz: float in [-1.0, 1.0]:
			k.box("metal", galv, Vector3(0, y, sz * 0.37), Vector3(2.94, 0.04, 0.03))
		for i in 12:
			k.box("metal", galv.darkened(0.2), Vector3(-1.4 + i * 0.255, y + 0.02, 0), Vector3(0.008, 0.008, 0.74))
		if lv == 3:
			continue
		for c in 3:
			var col: Color = cols[(c + lv + seed_i) % 3]
			k.push(Transform3D(Basis(Vector3.UP, 0.04 * float(c - 1)), Vector3(-0.95 + c * 0.95, y + 0.025, 0)))
			FightParts.fish_crate(k, col)
			if (c + lv) % 2 == 0:
				k.blob("glass", Color(0.75, 0.82, 0.85), Vector3(0, 0.36, 0), Vector3(0.4, 0.06, 0.26), Basis(), 0.6, 10, 5)
			k.pop()
	for i in 5:
		k.box("plastic_gloss", Color(0.02, 0.025, 0.03), Vector3(-1.2 + i * 0.6, 0.002, 0.3), Vector3(0.3, 0.002, 0.2))


## A gutting table 3.0 × 1.1 × 1.4 (D-1417; origin at the foot centre): a stainless top with a raised lip and a drain
## hole, splayed legs on adjustable feet, a lower shelf with a fish crate and a hose, a cutting board, a knife and
## a heap of ice in a tray.
static func gutting_table(k: PartKit) -> void:
	var steel := Color(0.5, 0.52, 0.53)
	k.box("paint", steel, Vector3(0, 0.88, 0), Vector3(3.0, 0.04, 1.4))
	for sx: float in [-1.0, 1.0]:
		k.box("paint", steel, Vector3(sx * 1.49, 0.94, 0), Vector3(0.02, 0.08, 1.4))
	for sz: float in [-1.0, 1.0]:
		k.box("paint", steel, Vector3(0, 0.94, sz * 0.69), Vector3(3.0, 0.08, 0.02))
		for sx: float in [-1.0, 1.0]:
			k.cyl("paint", steel, Vector3(sx * 1.35, 0.86, sz * 0.6), Vector3(sx * 1.4, 0.04, sz * 0.62), 0.025, -1.0, 8)
			k.cyl("rubber", Color(0.05, 0.05, 0.05), Vector3(sx * 1.4, 0.04, sz * 0.62), Vector3(sx * 1.4, 0.0, sz * 0.62), 0.035, -1.0, 8)
	k.box("paint", steel.darkened(0.1), Vector3(0, 0.25, 0), Vector3(2.8, 0.03, 1.2))
	k.cyl("paint_matte", Color(0.02, 0.02, 0.02), Vector3(1.2, 0.9, 0.5), Vector3(1.2, 0.901, 0.5), 0.05, -1.0, 10)
	k.box("plastic_gloss", Color(0.85, 0.85, 0.82), Vector3(-0.6, 0.915, 0.1), Vector3(0.7, 0.03, 0.45))   # board
	k.box("metal_bright", Color(0.7, 0.7, 0.7), Vector3(-0.55, 0.935, 0.12), Vector3(0.22, 0.004, 0.035), Basis(Vector3.UP, 0.4))
	k.box("wood", Color(0.12, 0.07, 0.04), Vector3(-0.42, 0.94, 0.17), Vector3(0.1, 0.02, 0.025), Basis(Vector3.UP, 0.4))
	k.box("paint", steel, Vector3(0.6, 0.94, -0.2), Vector3(0.8, 0.08, 0.6))   # ice tray
	k.blob("glass", Color(0.75, 0.82, 0.85), Vector3(0.6, 0.99, -0.2), Vector3(0.36, 0.06, 0.26), Basis(), 0.6, 10, 5)
	k.push(Transform3D(Basis(), Vector3(-0.7, 0.265, 0)))
	FightParts.fish_crate(k, Color(0.05, 0.15, 0.45))
	k.pop()
	k.torus("rubber", Color(0.05, 0.2, 0.05), Vector3(0.7, 0.3, 0.1), Vector3.UP, 0.22, 0.02, 16, 6)


## A cold store's wall section (D-1435; origin at its foot centre, `l` along x, `h` high, `t` thick, both faces
## dressed): white insulated sandwich panels a metre wide with their seams and a fine rib, a galvanised kick rail
## and base flashing, a top flashing, the ends returned, grime splashed up from the yard on the outside face.
static func cold_wall(k: PartKit, l: float, h: float, t: float, base := true) -> void:
	var white := Color(0.62, 0.64, 0.62)
	var galv := Color(0.42, 0.44, 0.45)
	k.box("paint", white, Vector3(0, h * 0.5, 0), Vector3(l, h, t - 0.02))
	var n := maxi(1, int(round(l)))
	for f: float in [-1.0, 1.0]:
		var z := f * (t * 0.5 - 0.005)
		for i in n + 1:
			k.box("paint", white.darkened(0.25), Vector3(-l * 0.5 + i * l / n, h * 0.5, z), Vector3(0.012, h, 0.012))
		for i in n:
			var x := -l * 0.5 + (i + 0.5) * l / n
			for r in 3:
				k.box("paint", white.lightened(0.03), Vector3(x - 0.3 + r * 0.3, h * 0.5, z + f * 0.004), Vector3(0.02, h - 0.2, 0.004))
		if not base:   # a lintel: a flashing along its underside instead
			k.box("metal", galv, Vector3(0, 0.02, z), Vector3(l, 0.04, 0.03))
			continue
		k.box("metal", galv, Vector3(0, 0.3, z + f * 0.02), Vector3(l, 0.12, 0.04))   # kick rail
		k.box("metal", galv, Vector3(0, 0.06, z + f * 0.008), Vector3(l, 0.12, 0.016))   # base flashing
		if f > 0.0:
			k.box("paint_matte", Color(0.25, 0.24, 0.2), Vector3(0, 0.25, z + 0.006), Vector3(l, 0.3, 0.003))   # yard grime
	k.box("metal", galv, Vector3(0, h - 0.04, 0), Vector3(l + 0.02, 0.08, t + 0.04))   # top flashing
	for s: float in [-1.0, 1.0]:
		k.box("metal", galv, Vector3(s * (l * 0.5 - 0.01), h * 0.5, 0), Vector3(0.02, h, t + 0.01))   # returned ends


## A narrow service tower (D-1436; origin at its foot centre, `w` square, `h` high): rendered blockwork with a slab
## band every 3 m, small barred windows (a few lit), louvred vents, a cast-iron downpipe with its hopper and shoe, a
## steel door with a canopy at the foot, a parapet with coping, and on the roof a water tank on a steel stand and the
## anchor post the roof line runs from.
static func service_tower(k: PartKit, w: float, h: float) -> void:
	var render := Color(0.24, 0.23, 0.21)
	var hw := w * 0.5
	k.box("paint_matte", render, Vector3(0, h * 0.5, 0), Vector3(w, h, w))
	var rng := RandomNumberGenerator.new()
	rng.seed = 23
	k.custom_mats["lit"] = NightKit.glow_mat(Color(1.0, 0.8, 0.5), 1.4)
	for f in 4:   # the four faces
		var b := Basis(Vector3.UP, f * PI * 0.5)
		for y in range(3, int(h), 3):
			k.box("paint_matte", render.darkened(0.2), b * Vector3(0, y, hw + 0.01), Vector3(w + 0.02, 0.2, 0.02), b)   # slab band
		for fl in 4:
			var wy := 1.6 + fl * 3.0
			if fl == 0 and f == 0:
				continue   # the door's face
			var lit := rng.randf() < 0.3
			k.box("lit" if lit else "paint_matte", Color.WHITE if lit else Color(0.03, 0.035, 0.04), b * Vector3(0.6, wy, hw + 0.012), Vector3(0.7, 0.9, 0.01), b)
			for i in 4:
				k.box("metal", Color(0.08, 0.08, 0.08), b * Vector3(0.38 + i * 0.15, wy, hw + 0.03), Vector3(0.025, 0.9, 0.025), b)
			k.box("paint_matte", render.lightened(0.08), b * Vector3(0.6, wy - 0.5, hw + 0.04), Vector3(0.85, 0.06, 0.08), b)   # sill
			if (fl + f) % 2 == 0:
				var v := b * Vector3(-0.9, wy + 0.3, hw + 0.015)
				k.box("metal", Color(0.3, 0.3, 0.29), v, Vector3(0.5, 0.4, 0.02), b)
				for j in 5:
					k.box("metal", Color(0.18, 0.18, 0.18), v + b * Vector3(0, -0.16 + j * 0.08, 0.012), Vector3(0.46, 0.02, 0.01), b)
		k.box("paint_matte", Color(0.08, 0.075, 0.06), b * Vector3(0, 0.3, hw + 0.012), Vector3(w + 0.02, 0.6, 0.01), b)   # splash grime
	# Downpipe on the east face.
	k.cyl("metal", Color(0.1, 0.1, 0.1), Vector3(hw + 0.1, 0.15, -1.4), Vector3(hw + 0.1, h - 0.3, -1.4), 0.05, -1.0, 8)
	k.box("metal", Color(0.1, 0.1, 0.1), Vector3(hw + 0.12, h - 0.2, -1.4), Vector3(0.2, 0.25, 0.25))
	for y in range(2, int(h), 2):
		k.box("metal", Color(0.1, 0.1, 0.1), Vector3(hw + 0.05, y, -1.4), Vector3(0.1, 0.04, 0.14))
	# The door and its canopy on the +z face.
	k.box("paint", Color(0.12, 0.14, 0.16), Vector3(0, 1.05, hw + 0.02), Vector3(1.0, 2.1, 0.04))
	k.box("paint", Color(0.5, 0.5, 0.48), Vector3(0.38, 1.05, hw + 0.05), Vector3(0.12, 0.03, 0.03))
	k.box("metal", Color(0.15, 0.15, 0.15), Vector3(0, 2.4, hw + 0.4), Vector3(1.4, 0.06, 0.8))
	for s: float in [-1.0, 1.0]:
		k.cyl("metal", Color(0.15, 0.15, 0.15), Vector3(s * 0.65, 2.4, hw + 0.75), Vector3(s * 0.65, 2.9, hw + 0.02), 0.015, -1.0, 6)
	# Parapet and roof kit.
	for f in 4:
		var b := Basis(Vector3.UP, f * PI * 0.5)
		k.box("paint_matte", render, b * Vector3(0, h + 0.45, hw - 0.1), Vector3(w, 0.9, 0.2), b)
		k.box("paint_matte", render.lightened(0.1), b * Vector3(0, h + 0.93, hw - 0.1), Vector3(w + 0.06, 0.06, 0.3), b)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			k.box("metal", Color(0.12, 0.12, 0.12), Vector3(sx * 0.6 - 0.4, h + 0.6, sz * 0.6), Vector3(0.06, 1.2, 0.06))
	k.cyl("plastic_gloss", Color(0.05, 0.05, 0.05), Vector3(-0.4, h + 1.2, 0), Vector3(-0.4, h + 2.3, 0), 0.75, -1.0, 16)   # water tank
	k.cyl("plastic_gloss", Color(0.07, 0.07, 0.07), Vector3(-0.4, h + 2.3, 0), Vector3(-0.4, h + 2.4, 0), 0.25, -1.0, 12)
	k.box("metal", Color(0.3, 0.3, 0.3), Vector3(1.1, h + 1.2, 1.1), Vector3(0.2, 2.4, 0.2))   # the line's anchor post
	k.cyl("metal", Color(0.3, 0.3, 0.3), Vector3(1.1, h + 2.2, 1.1), Vector3(1.1, h + 2.2, 1.6), 0.03, -1.0, 6)


## A painted landing box (D-1436; origin at its middle on the ground, `w` × `d`): a yellow border with black
## hatching inside, worn through where feet land, two fixing studs.
static func landing_mark(k: PartKit, w: float, d: float) -> void:
	var yel := Color(0.55, 0.4, 0.0)
	for s: float in [-1.0, 1.0]:
		k.box("paint", yel, Vector3(0, 0.004, s * (d * 0.5 - 0.06)), Vector3(w, 0.006, 0.12))
		k.box("paint", yel, Vector3(s * (w * 0.5 - 0.06), 0.004, 0), Vector3(0.12, 0.006, d))
	var n := int((w + d) / 0.5)
	for i in n:
		var t := -w * 0.5 - d * 0.5 + (i + 0.5) * 0.5
		var lo := maxf(-w * 0.5 + 0.15, t - d * 0.5 + 0.15)
		var hi := minf(w * 0.5 - 0.15, t + d * 0.5 - 0.15)
		if hi - lo < 0.1:
			continue
		var mid := (lo + hi) * 0.5
		var lx := (hi - lo) * sqrt(2.0)
		k.box("paint", yel.darkened(0.1), Vector3(mid, 0.0045, (mid - t)), Vector3(lx, 0.005, 0.1), Basis(Vector3.UP, -PI * 0.25))
	k.blob("paint_matte", Color(0.12, 0.12, 0.11), Vector3(0, 0.006, 0), Vector3(0.8, 0.001, 0.5), Basis(), 0.9, 10, 3)


## A concrete boat apron (D-1437; origin at its middle on the ground, `w` along x by `d` along z, 0.2 thick):
## panels cast in bays with sealant joints, grooved for grip, a raised kerb with a steel nosing, rust runs where
## cradles stood, an oil stain, a winch on a post at the head with its cable, a coil of chain, a puddle.
static func boat_apron(k: PartKit, w: float, d: float) -> void:
	var conc := Color(0.2, 0.2, 0.19)
	var rng := RandomNumberGenerator.new()
	rng.seed = 87
	var bays := int(d / 3.5)
	for b in bays:
		var z := -d * 0.5 + (b + 0.5) * d / bays
		k.box("paint_matte", conc.lightened(rng.randf_range(-0.03, 0.04)), Vector3(0, 0.1, z), Vector3(w - 0.3, 0.2, d / bays - 0.02))
		for g in int(w / 0.25):
			k.box("paint_matte", conc.darkened(0.25), Vector3(-w * 0.5 + 0.3 + g * 0.25, 0.2005, z), Vector3(0.015, 0.001, d / bays - 0.3))
	for s: float in [-1.0, 1.0]:
		k.box("paint_matte", conc.darkened(0.1), Vector3(s * (w * 0.5 - 0.15), 0.15, 0), Vector3(0.3, 0.3, d))
		k.box("metal", Color(0.14, 0.13, 0.12), Vector3(s * (w * 0.5 - 0.02), 0.28, 0), Vector3(0.04, 0.04, d))
	for i in 3:
		k.blob("paint_matte", Color(0.2, 0.08, 0.03), Vector3(rng.randf_range(-2.0, 2.0), 0.2012, rng.randf_range(-4.0, 2.0)), Vector3(0.3, 0.001, 0.8), Basis(), 0.9, 10, 3)
	k.blob("paint_matte", Color(0.03, 0.03, 0.03), Vector3(2.4, 0.2014, 3.0), Vector3(0.9, 0.001, 0.6), Basis(), 0.9, 12, 3)   # oil
	k.blob("glass", Color(0.06, 0.07, 0.08), Vector3(-3.0, 0.2016, 1.5), Vector3(1.1, 0.001, 0.7), Basis(), 0.9, 12, 3)   # puddle
	# The winch at the head (+z end).
	var wz := d * 0.5 - 0.8
	k.box("paint", Color(0.35, 0.25, 0.02), Vector3(0, 0.2 + 0.5, wz), Vector3(0.25, 1.0, 0.25))
	k.box("paint", Color(0.35, 0.25, 0.02), Vector3(0, 0.22, wz), Vector3(0.6, 0.04, 0.6))
	k.cyl("metal", Color(0.12, 0.12, 0.12), Vector3(-0.3, 1.0, wz), Vector3(0.3, 1.0, wz), 0.14, -1.0, 14)   # drum
	k.cyl("metal", Color(0.2, 0.2, 0.2), Vector3(0.32, 1.0, wz), Vector3(0.6, 1.0, wz), 0.02, -1.0, 6)   # handle
	k.cyl("metal", Color(0.2, 0.2, 0.2), Vector3(0.6, 1.0, wz), Vector3(0.6, 0.8, wz), 0.02, -1.0, 6)
	k.tube("metal", Color(0.15, 0.15, 0.15), PackedVector3Array([Vector3(0, 0.9, wz - 0.1), Vector3(0, 0.6, wz - 1.5),
		Vector3(0.05, 0.6, wz - 4.0)]), 0.008, 4, false)   # the cable out to the boat
	for i in 10:   # a coil of chain
		var a := i * 0.7
		k.torus("metal", Color(0.16, 0.1, 0.06), Vector3(-w * 0.5 + 1.2 + 0.25 * cos(a), 0.22 + i * 0.01, d * 0.5 - 1.2 + 0.25 * sin(a)),
			Vector3(cos(a + 1.5), 0.3, sin(a + 1.5)).normalized(), 0.06, 0.012, 8, 4)


## A market hall's roof `w` × `d` (D-1441; origin on the ground at the hall centre, the slab from `y` to `y` + 0.25):
## underneath, a painted steel deck with its ribs, I-beams across the short span every 7 m on a spine beam, and
## cable trays; on top, a ribbed sheet roof with a ridge cap, gutters, a low upstand, roof-light strips and turbine
## vents. Collision stays on the plain slab.
## D-1512: soft pools of lamp light on a hall floor `w` × `d` under the twin-tube battens of hall_roof (the same bay
## and row layout), as one mesh with an additive material: the phone has no light slots left there, so the floor
## under the lit tubes was pitch black. Origin on the ground at the hall centre, like hall_roof.
static func hall_light_pools(w: float, d: float, lift := 0.03) -> MeshInstance3D:
	var spots: Array[Vector3] = []
	var bays := int(round(w / 7.0))
	for sz: float in [-1.0, 1.0]:
		for i in bays:
			spots.append(Vector3(-w * 0.5 + (i + 0.5) * w / float(bays), lift, sz * d * 0.22))
	var m := ShaderMaterial.new()
	m.shader = preload("res://game/art/shaders/light_pool.gdshader")
	m.set_shader_parameter("grain", NightKit.noise(0.08, 128))
	var mi := light_pools(spots, 6.0, 5.5, m)
	mi.visibility_range_end = 90.0
	return mi


## One quad per spot (`hx` × `hz` half sizes, UV 0..1 across it), facing up, with `mat` (an additive pool of light).
static func light_pools(spots: Array[Vector3], hx: float, hz: float, mat: Material) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p in spots:
		var c := [p + Vector3(-hx, 0, -hz), p + Vector3(hx, 0, -hz), p + Vector3(hx, 0, hz), p + Vector3(-hx, 0, hz)]
		var uv := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
		for t: int in [0, 1, 2, 0, 2, 3]:
			st.set_normal(Vector3.UP)
			st.set_uv(uv[t])
			st.add_vertex(c[t])
	var mi := MeshInstance3D.new()
	mi.name = "LightPools"
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


static func hall_roof(k: PartKit, w: float, d: float, y: float) -> void:
	var steel := Color(0.30, 0.32, 0.33)
	var deck := Color(0.52, 0.53, 0.51)
	var sheet := Color(0.36, 0.38, 0.37)
	k.custom_mats["lamp"] = NightKit.glow_mat(Color(0.86, 0.93, 1.0), 1.6)
	# underside: the deck and its trapezoid ribs running across the short span
	k.box("paint_matte", deck, Vector3(0, y + 0.01, 0), Vector3(w, 0.02, d))
	var ribs := int(w / 0.6)
	for i in ribs:
		k.box("paint_matte", deck.darkened(0.12), Vector3(-w * 0.5 + (i + 0.5) * w / float(ribs), y - 0.03, 0), Vector3(0.12, 0.06, d))
	# I-beams across (web + two flanges), the spine along the middle, and plates where they meet the walls
	var bays := int(round(w / 7.0))
	for i in range(1, bays):
		var x := -w * 0.5 + i * w / float(bays)
		k.box("paint", steel, Vector3(x, y - 0.17, 0), Vector3(0.02, 0.26, d - 0.1))
		k.box("paint", steel, Vector3(x, y - 0.065, 0), Vector3(0.16, 0.018, d - 0.1))
		k.box("paint", steel, Vector3(x, y - 0.295, 0), Vector3(0.16, 0.018, d - 0.1))
		for sz: float in [-1.0, 1.0]:
			k.box("metal_dark", steel.darkened(0.3), Vector3(x, y - 0.17, sz * (d * 0.5 - 0.04)), Vector3(0.3, 0.4, 0.02))
			for b: float in [-0.1, 0.1]:
				k.cyl("metal_bright", Color(0.6, 0.6, 0.58), Vector3(x + b, y - 0.06, sz * (d * 0.5 - 0.06)),
					Vector3(x + b, y - 0.06, sz * (d * 0.5 - 0.03)), 0.012, -1.0, 6)
	k.box("paint", steel, Vector3(0, y - 0.13, 0), Vector3(w - 0.1, 0.18, 0.12))
	# cable trays down the hall, either side of the spine, on hanger rods
	for sz: float in [-1.0, 1.0]:
		var z := sz * d * 0.22
		k.box("metal", Color(0.55, 0.56, 0.55), Vector3(0, y - 0.42, z), Vector3(w - 2.0, 0.015, 0.3))
		for e: float in [-0.15, 0.15]:
			k.box("metal", Color(0.55, 0.56, 0.55), Vector3(0, y - 0.39, z + e), Vector3(w - 2.0, 0.06, 0.012))
		k.cyl("rubber", Color(0.08, 0.08, 0.08), Vector3(-w * 0.5 + 1.0, y - 0.38, z + 0.05), Vector3(w * 0.5 - 1.0, y - 0.38, z + 0.05), 0.02, -1.0, 6)
		for i in range(1, bays):
			var x := -w * 0.5 + i * w / float(bays) + 0.3
			k.cyl("metal_bright", Color(0.6, 0.6, 0.58), Vector3(x, y - 0.43, z), Vector3(x, y - 0.3, z), 0.006, -1.0, 4)
		for i in bays:   # a twin-tube batten under the tray in every bay
			var x := -w * 0.5 + (i + 0.5) * w / float(bays)
			k.box("paint", Color(0.82, 0.82, 0.8), Vector3(x, y - 0.47, z), Vector3(1.5, 0.05, 0.14))
			k.box("lamp", Color.WHITE, Vector3(x, y - 0.5, z), Vector3(1.4, 0.02, 0.1))
	# top: ribbed sheets, ridge cap along the middle, an upstand round the edge and gutters on the long sides
	var top := y + 0.25
	k.box("metal", sheet, Vector3(0, top + 0.005, 0), Vector3(w, 0.01, d))
	var seams := int(w / 1.0)
	for i in seams + 1:
		k.box("metal", sheet.lightened(0.06), Vector3(-w * 0.5 + i * w / float(seams), top + 0.03, 0), Vector3(0.05, 0.05, d))
	k.box("metal", sheet.darkened(0.1), Vector3(0, top + 0.07, 0), Vector3(w, 0.06, 0.5))
	for sz: float in [-1.0, 1.0]:
		k.box("paint_matte", Color(0.5, 0.48, 0.44), Vector3(0, top + 0.15, sz * (d * 0.5 - 0.1)), Vector3(w, 0.3, 0.2))
		k.box("metal_dark", Color(0.18, 0.18, 0.17), Vector3(0, top - 0.1, sz * (d * 0.5 + 0.12)), Vector3(w, 0.14, 0.18))
		for x: float in [-w * 0.5 + 0.4, w * 0.5 - 0.4]:   # downpipes at the corners
			k.cyl("paint", Color(0.2, 0.21, 0.2), Vector3(x, top - 0.12, sz * (d * 0.5 + 0.12)), Vector3(x, 0.2, sz * (d * 0.5 + 0.12)), 0.05, -1.0, 8)
			k.box("paint", Color(0.2, 0.21, 0.2), Vector3(x, 0.12, sz * (d * 0.5 + 0.2)), Vector3(0.1, 0.1, 0.24))
	for sx: float in [-1.0, 1.0]:
		k.box("paint_matte", Color(0.5, 0.48, 0.44), Vector3(sx * (w * 0.5 - 0.1), top + 0.15, 0), Vector3(0.2, 0.3, d - 0.4))
	# roof-light strips between the beams, milky panels in an aluminium frame
	for i in bays:
		var x := -w * 0.5 + (i + 0.5) * w / float(bays)
		for sz: float in [-1.0, 1.0]:
			var z := sz * d * 0.25
			k.box("plastic_gloss", Color(0.72, 0.74, 0.7), Vector3(x, top + 0.07, z), Vector3(2.4, 0.04, 1.2))
			k.box("metal_bright", Color(0.65, 0.66, 0.64), Vector3(x, top + 0.06, z), Vector3(2.6, 0.03, 1.4))
	# turbine vents on short stacks along the ridge
	for i in 4:
		var p := Vector3(-w * 0.375 + i * w * 0.25, top, 0.9)
		k.cyl("metal", sheet.lightened(0.1), p, p + Vector3(0, 0.35, 0), 0.16, -1.0, 12)
		k.blob("metal_bright", Color(0.62, 0.63, 0.6), p + Vector3(0, 0.52, 0), Vector3(0.28, 0.2, 0.28), Basis.IDENTITY, 1.0)
		for j in 8:
			var a := TAU * j / 8.0
			k.box("metal_bright", Color(0.55, 0.56, 0.53), p + Vector3(cos(a) * 0.25, 0.48, sin(a) * 0.25), Vector3(0.02, 0.24, 0.12),
				Basis(Vector3.UP, -a))


## The fish hall's floor drains (D-1491): a channel along each side of the counter row, recessed into the tiles,
## with a steel frame on both lips and a grate of cross bars; a round gully grate in front of every counter where the
## counters are hosed down. Frame: the hall's floor centre; channels along x at z = ±`off`, `len` long.
static func fish_drains(k: PartKit, len: float, off: float, counters: Array) -> void:
	var steel := Color(0.16, 0.165, 0.17)
	var black := Color(0.008, 0.008, 0.009)
	for sz: float in [-1.0, 1.0]:
		var z := sz * off
		k.box("raw", black, Vector3(0, 0.004, z), Vector3(len, 0.008, 0.22))                 # the dark slot
		for e: float in [-1.0, 1.0]:
			k.box("metal", steel, Vector3(0, 0.011, z + e * 0.12), Vector3(len, 0.006, 0.025))   # angle lips
		k.fine = true
		var n := int(len / 0.12)
		for i in n:
			var x := -len * 0.5 + (i + 0.5) * len / n
			k.box("metal", steel.darkened(0.15), Vector3(x, 0.011, z), Vector3(0.018, 0.006, 0.22))
		k.fine = false
	for x: float in counters:
		var g := Vector3(x, 0.0, off + 0.9)
		k.cyl("metal", steel, g, g + Vector3(0, 0.012, 0), 0.16, -1.0, 20)
		k.cyl("raw", black, g + Vector3(0, 0.012, 0), g + Vector3(0, 0.0125, 0), 0.13, -1.0, 20)
		k.fine = true
		for j in 7:
			k.box("metal", steel, g + Vector3(-0.09 + j * 0.03, 0.0135, 0), Vector3(0.012, 0.003, 0.24 - absf(j - 3) * 0.03))
		k.fine = false
