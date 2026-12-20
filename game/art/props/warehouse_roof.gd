class_name WarehouseRoof
extends RefCounted
## A godown's roof (realism pass, D-1489): the Harbour's warehouses were flat-topped boxes like the flats round
## them. Frame: origin at the middle of the flat roof, the ridge along x (the long side), w by d the building.
##   • two pitches of corrugated sheet, about a metre each, overlapping the walls by an overhang: most of them
##     galvanised grey in a few weathered shades, some rusted brown, every ninth a pale fibreglass skylight sheet;
##     raised ribs along each sheet and a row of fixing bolts at every purlin;
##   • a folded ridge cap, barge boards up the gable edges, and gable ends clad in sheet with ribs;
##   • gutters along both eaves and a downpipe at each corner down to the ground;
##   • three turbine ventilators on the ridge: flashing, neck, a ball of curved vanes and a cap.
## Looks only (nobody can reach these roofs); one cached mesh for all four warehouses.

const RISE := 1.7
const OVERHANG := 0.35
const GALV := [Color(0.27, 0.28, 0.29), Color(0.22, 0.225, 0.23), Color(0.31, 0.31, 0.3), Color(0.25, 0.25, 0.25)]
const RUST := Color(0.2, 0.08, 0.035)
const FIBRE := Color(0.3, 0.33, 0.27)
const CLAD := Color(0.16, 0.17, 0.18)
const STEEL := Color(0.1, 0.1, 0.11)


static func build(k: PartKit, w: float, d: float, wall_h: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4091
	var hs := d * 0.5 + OVERHANG
	var slope := atan2(RISE, d * 0.5)
	var len := hs / cos(slope)
	var sheets := int(ceil((w + OVERHANG * 2.0) / 1.0))
	var sw := (w + OVERHANG * 2.0) / sheets
	for side: float in [-1.0, 1.0]:
		var basis := Basis(Vector3.RIGHT, side * slope)             # tilts the sheet up towards the ridge at z = 0
		var mid := Vector3(0, RISE - hs * tan(slope) * 0.5, side * hs * 0.5)
		for i in sheets:
			var x := -w * 0.5 - OVERHANG + sw * (i + 0.5)
			var col: Color = GALV[rng.randi_range(0, GALV.size() - 1)]
			var finish := "metal"
			if i % 9 == 4:
				col = FIBRE
				finish = "raw"           # matte, weathered fibreglass (gloss caught the sky as white stripes)
			elif rng.randf() < 0.18:
				col = RUST.lerp(col, rng.randf_range(0.0, 0.35))
				finish = "raw"
			k.box(finish, col, Vector3(x, mid.y, mid.z), Vector3(sw - 0.01, 0.02, len), basis)
			for r in 4:                                              # raised ribs along the sheet
				var rx := x - sw * 0.5 + sw * (r + 0.5) / 4.0
				k.box(finish, col.darkened(0.08), Vector3(rx, mid.y, mid.z) + basis * Vector3(0, 0.025, 0), Vector3(0.05, 0.03, len), basis)
		# purlin lines of fixing bolts and a rust stain under every few
		for p in 4:
			var t := (p + 0.5) / 4.0
			var along := Vector3(0, RISE - hs * tan(slope) * t, side * hs * t)
			k.box("raw", RUST.lightened(0.05), along + basis * Vector3(0, 0.012, 0), Vector3(w + OVERHANG * 2.0, 0.004, 0.03), basis)
		# gutter along the eave and its brackets
		var eave := Vector3(0, RISE - hs * tan(slope) - 0.12, side * (hs + 0.08))
		k.cyl("metal", GALV[1], eave + Vector3(-w * 0.5 - OVERHANG, 0, 0), eave + Vector3(w * 0.5 + OVERHANG, 0, 0), 0.08, -1.0, 10)
		var b := -w * 0.5
		while b <= w * 0.5:
			k.box("metal", STEEL, eave + Vector3(b, 0.06, -side * 0.04), Vector3(0.03, 0.03, 0.2))
			b += 1.5
		# downpipes at both corners
		for sx: float in [-1.0, 1.0]:
			var top := eave + Vector3(sx * (w * 0.5 - 0.3), -0.05, 0)
			var wall := Vector3(top.x, 0, side * (d * 0.5 + 0.1))
			k.tube("metal", GALV[2], PackedVector3Array([top, top + Vector3(0, -0.25, 0), wall + Vector3(0, -0.6, 0),
				wall + Vector3(0, -wall_h + 0.35, 0), wall + Vector3(0, -wall_h + 0.1, side * 0.18)]), 0.05, 8)
			for y in range(1, int(wall_h / 1.8) + 1):
				k.box("metal", STEEL, wall + Vector3(0, -0.6 - y * 1.6, -side * 0.05), Vector3(0.14, 0.03, 0.06))
	# ridge cap: two narrow folded strips
	for side: float in [-1.0, 1.0]:
		k.box("metal", GALV[0], Vector3(0, RISE + 0.05, side * 0.12), Vector3(w + OVERHANG * 2.0, 0.02, 0.3), Basis(Vector3.RIGHT, side * slope))
	# gable ends clad in sheet, ribs and barge boards
	for sx: float in [-1.0, 1.0]:
		var gx := sx * (w * 0.5 - 0.03)
		k.plate("metal_dark", CLAD, Vector3(gx, 0, 0), Vector3(0, 0, 1), Vector3.UP,
			PackedVector2Array([Vector2(-d * 0.5, 0.0), Vector2(d * 0.5, 0.0), Vector2(0.0, RISE)]), 0.05)
		var z := -d * 0.5 + 0.25
		while z < d * 0.5 - 0.1:
			var top_y := RISE * (1.0 - absf(z) / (d * 0.5))
			k.box("metal_dark", CLAD.lightened(0.06), Vector3(gx + sx * 0.035, top_y * 0.5, z), Vector3(0.025, top_y, 0.04))
			z += 0.25
		for side: float in [-1.0, 1.0]:
			k.box("paint", STEEL, Vector3(sx * (w * 0.5 + OVERHANG - 0.02), RISE - hs * tan(slope) * 0.5 + 0.02, side * hs * 0.5),
				Vector3(0.04, 0.2, len), Basis(Vector3.RIGHT, side * slope))
	# turbine ventilators on the ridge
	for vx: float in [-w * 0.3, 0.0, w * 0.3]:
		var base := Vector3(vx, RISE + 0.04, 0)
		k.box("metal", GALV[2], base, Vector3(0.7, 0.04, 0.7))
		k.cyl("metal", GALV[0], base, base + Vector3(0, 0.3, 0), 0.17, -1.0, 14)
		k.lathe("metal", GALV[0].lightened(0.1), base + Vector3(0, 0.3, 0), Vector3.UP, PackedVector2Array([Vector2(0.18, 0.0),
			Vector2(0.27, 0.1), Vector2(0.3, 0.22), Vector2(0.27, 0.34), Vector2(0.16, 0.44), Vector2(0.0, 0.46)]), 18)
		for v in 14:                                                 # the curved vanes, slanted round the ball
			var a := TAU * v / 14.0
			var dir := Vector3(cos(a), 0, sin(a))
			var vb := Basis(Vector3.UP, -a) * Basis(Vector3.RIGHT, 0.45)
			k.box("metal", GALV[1], base + Vector3(0, 0.52, 0) + dir * 0.27, Vector3(0.07, 0.32, 0.012), vb)
		k.cyl("metal", STEEL, base + Vector3(0, 0.76, 0), base + Vector3(0, 0.8, 0), 0.05, -1.0, 10)
