class_name FortParts
extends RefCounted
## The SIEGE Fort's props as real things (D-1376), built part by part with PartKit and cached. Each sits inside the
## box the rules use for collision, so hit boxes, nav and the phone's mirror are unchanged; only the look is new.

const TIMBER := Color(0.36, 0.25, 0.16)
const IRON := Color(0.11, 0.105, 0.1)
const STONE := Color(0.18, 0.145, 0.1)   # linear, like the wall blocks under torchlight


## A fort gate (origin at the box's centre; 6 wide, 4 tall, 0.5 deep, face toward ±z): two leaves of vertical planks
## with uneven tones and dark gaps, cross-boards behind, three iron straps with round rivets, strap hinges, ring pulls
## and a wicket door. `plated` adds riveted iron sheets over the planks (the bought upgrade).
static func gate(k: PartKit, plated: bool) -> void:
	var w := 6.0
	var h := 4.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 4101
	k.box("wood", TIMBER.darkened(0.6), Vector3(0, 0, 0), Vector3(w - 0.04, h - 0.04, 0.3))   # the dark core / gaps
	var n := 24
	var pw := w / n
	for i in n:
		var x := -w * 0.5 + pw * (i + 0.5)
		var tone := TIMBER * rng.randf_range(0.8, 1.18)
		tone.a = 1.0
		var ph := h - rng.randf_range(0.0, 0.06)   # plank ends not quite level
		for sz: float in [-1.0, 1.0]:
			k.box("wood", tone, Vector3(x, -(h - ph) * 0.5, sz * 0.2), Vector3(pw - 0.018, ph, 0.1))
	k.box("wood", TIMBER.darkened(0.45), Vector3(0, 0, 0.255), Vector3(0.03, h, 0.01))         # the leaves' meeting line
	k.box("wood", TIMBER.darkened(0.45), Vector3(0, 0, -0.255), Vector3(0.03, h, 0.01))
	for sz: float in [-1.0, 1.0]:
		for y: float in [-1.4, 0.0, 1.4]:   # iron straps right across, riveted through each plank
			k.box("metal_dark", IRON, Vector3(0, y, sz * 0.262), Vector3(w - 0.1, 0.16, 0.025))
			for i in n:
				var x := -w * 0.5 + pw * (i + 0.5)
				k.blob("metal_dark", IRON.lightened(0.08), Vector3(x, y, sz * 0.278), Vector3(0.022, 0.022, 0.012), Basis(), 0.6, 8, 4)
		for side: float in [-1.0, 1.0]:   # strap hinges: long tapered straps from the posts with a round end
			for y: float in [-1.0, 1.0]:
				var x0 := side * (w * 0.5 - 0.05)
				k.box("metal_dark", IRON, Vector3(x0 - side * 0.6, y * 1.6, sz * 0.27), Vector3(1.2, 0.1, 0.02))
				k.cyl("metal_dark", IRON, Vector3(x0 - side * 1.2, y * 1.6, sz * 0.27), Vector3(x0 - side * 1.2, y * 1.6, sz * 0.285), 0.07, -1.0, 12)
				k.cyl("metal_dark", IRON, Vector3(x0, y * 1.6 - 0.12, sz * 0.27), Vector3(x0, y * 1.6 + 0.12, sz * 0.27), 0.045, -1.0, 10)
		for side: float in [-1.0, 1.0]:   # ring pulls on boss plates
			var bc := Vector3(side * 0.35, -0.35, sz * 0.27)
			k.cyl("metal_dark", IRON, bc, bc + Vector3(0, 0, sz * 0.02), 0.08, -1.0, 12)
			k.torus("metal_dark", IRON.lightened(0.1), bc + Vector3(0, -0.12, sz * 0.05), Vector3(0, 0, 1), 0.1, 0.014, 18, 6)
	# the wicket: a man-sized door cut in the left leaf, framed by a darker line
	for sz: float in [-1.0, 1.0]:
		var wc := Vector3(-1.5, -h * 0.5 + 0.95, sz * 0.256)
		k.box("wood", TIMBER.darkened(0.5), wc + Vector3(0, 0.95, 0), Vector3(0.95, 0.025, 0.01))
		for sx: float in [-1.0, 1.0]:
			k.box("wood", TIMBER.darkened(0.5), wc + Vector3(sx * 0.47, 0, 0), Vector3(0.025, 1.9, 0.01))
	if plated:
		for sz: float in [-1.0, 1.0]:
			for i in 3:
				for j in 2:
					var pc := Vector3(-1.95 + i * 1.95, -0.7 + j * 1.4, sz * 0.285)
					var tone := Color(0.1, 0.097, 0.092) * rng.randf_range(0.85, 1.1)
					tone.a = 1.0
					k.box("paint_matte", tone, pc, Vector3(1.85, 1.2, 0.02))   # old black-iron sheet, no shine
					for e in 12:   # rivets round each sheet's edge
						var q: Vector3
						if e < 6:
							q = pc + Vector3(-0.85 + 1.7 * (e / 5.0), 0.53 * (1.0 if e % 2 == 0 else -1.0), 0)
						else:
							q = pc + Vector3(0.85 * (1.0 if e % 2 == 0 else -1.0), -0.5 + 1.0 * ((e - 6) / 5.0), 0)
						k.blob("metal", tone.lightened(0.15), q + Vector3(0, 0, sz * 0.012), Vector3(0.018, 0.018, 0.01), Basis(), 0.6, 6, 4)


## A sandbag wall (origin at the box's centre; 3.0 x 1.2 x 0.8): seven courses of pillowy jute bags laid in running
## bond, stretchers on the faces, each a slightly different tone with a tied ear, the top course a little sunk.
static func sandbags(k: PartKit) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7707
	var jute := Color(0.15, 0.125, 0.08)
	var rows := 7
	var bh := 1.2 / rows
	for r in rows:
		var y := -0.6 + bh * (r + 0.5)
		var inset := r * 0.012
		var off := 0.27 if r % 2 == 1 else 0.0
		for face: float in [-1.0, 1.0]:
			var x := -1.5 + 0.27 + off - (0.54 if off > 0.0 else 0.0)
			while x < 1.5:
				var cx := clampf(x, -1.5 + 0.26, 1.5 - 0.26)
				var tone := jute * rng.randf_range(0.78, 1.12)
				tone.a = 1.0
				var bas := Basis(Vector3.UP, rng.randf_range(-0.06, 0.06)) * Basis(Vector3.RIGHT, rng.randf_range(-0.05, 0.05))
				var c := Vector3(cx, y + rng.randf_range(-0.01, 0.01), face * (0.2 - inset))
				k.blob("cloth", tone, c, Vector3(0.27, bh * 0.56, 0.19), bas, 0.42, 12, 6)
				if rng.randf() < 0.5:   # the tied-off ear at one end
					var ex := c + Vector3(signf(rng.randf() - 0.5) * 0.28, 0.0, 0)
					k.blob("cloth", tone.darkened(0.12), ex, Vector3(0.035, 0.05, 0.05), Basis(), 0.7, 6, 4)
				x += 0.54


## The attackers' field post (origin at the box's centre; 3.0 wide, 2.2 tall, 2.4 deep, door toward −z): an olive
## wall tent on ash poles, its roof sagging between them, guy ropes to iron pegs, the door flap rolled up and tied,
## a white panel for the glowing cross and a crate of supplies by the door.
static func field_tent(k: PartKit) -> void:
	var canvas := Color(0.22, 0.24, 0.15)
	var pole := Color(0.4, 0.32, 0.22)
	var hw := 1.45
	var hd := 1.18
	var y0 := -1.1
	var eave := y0 + 1.25
	var ridge := y0 + 2.15
	# side walls (slightly bellied), back wall, front wall either side of the door
	for sx: float in [-1.0, 1.0]:
		var rows := []
		for j in 5:
			var y := lerpf(y0, eave, j / 4.0)
			var row := []
			for i in 7:
				var z := lerpf(-hd, hd, i / 6.0)
				var belly := 0.03 * sin(PI * i / 6.0) * sin(PI * j / 4.0)
				row.append(Vector3(sx * (hw + belly), y, z))
			rows.append(row)
		k.grid("cloth", canvas, rows, false, false, func(_p: Vector3) -> Vector3: return Vector3(sx, 0, 0))
	# the roof: two slopes from eave to ridge, sagging between the three pole bays
	for sx: float in [-1.0, 1.0]:
		var rows := []
		for j in 5:
			var f := j / 4.0
			var row := []
			for i in 9:
				var z := lerpf(-hd - 0.08, hd + 0.08, i / 8.0)
				var sag := 0.05 * absf(sin(PI * 2.0 * i / 8.0)) * sin(PI * f)
				row.append(Vector3(sx * lerpf(hw + 0.1, 0.0, f), lerpf(eave - 0.05, ridge, f) - sag, z))
			rows.append(row)
		k.grid("cloth", canvas.darkened(0.05), rows, false, false, func(_p: Vector3) -> Vector3: return Vector3(sx * 0.6, 1, 0))
	for sz: float in [-1.0, 1.0]:   # gable ends
		var outline := PackedVector2Array([Vector2(-hw, 0), Vector2(hw, 0), Vector2(hw, eave - y0), Vector2(0, ridge - y0),
			Vector2(-hw, eave - y0)])
		if sz < 0.0:   # the front: a door opening in the middle
			outline = PackedVector2Array([Vector2(-hw, 0), Vector2(-0.45, 0), Vector2(-0.45, 1.6), Vector2(0.45, 1.6),
				Vector2(0.45, 0), Vector2(hw, 0), Vector2(hw, eave - y0), Vector2(0, ridge - y0), Vector2(-hw, eave - y0)])
		k.plate("cloth", canvas.lightened(0.03), Vector3(0, y0, sz * hd), Vector3.RIGHT, Vector3.UP, outline, 0.02)
	k.box("cloth", Color(0.02, 0.02, 0.018), Vector3(0, y0 + 0.8, -hd + 0.3), Vector3(0.88, 1.58, 0.02))   # dark inside
	# D-1470: the first-aid sign (white cross on green, never a red cross: D-1450) as a lightbox over the door, on a
	# bracket from the front pole, its cable down the pole.
	var green := Color(0.02, 0.36, 0.16)
	var lb := Vector3(0, 0.62, -hd - 0.1)
	k.custom_mats["glow_g"] = NightKit.glow_mat(green.lightened(0.15), 1.6)
	k.custom_mats["glow_w"] = NightKit.glow_mat(Color(0.95, 1.0, 0.95), 2.0)
	k.box("paint", Color(0.1, 0.1, 0.1), lb, Vector3(0.5, 0.5, 0.08))
	k.box("glow_g", Color.WHITE, lb + Vector3(0, 0, -0.041), Vector3(0.44, 0.44, 0.002))
	k.box("glow_w", Color.WHITE, lb + Vector3(0, 0, -0.043), Vector3(0.3, 0.1, 0.002))
	k.box("glow_w", Color.WHITE, lb + Vector3(0, 0, -0.043), Vector3(0.1, 0.3, 0.002))
	k.box("metal_dark", IRON, lb + Vector3(0, 0.25, 0.08), Vector3(0.04, 0.03, 0.2))
	k.cyl("rubber", Color(0.05, 0.05, 0.05), lb + Vector3(0.05, 0.25, 0.08), Vector3(0.05, y0 + 0.4, -hd - 0.01), 0.006, -1.0, 4)
	k.tube("cloth", canvas.darkened(0.1), PackedVector3Array([Vector3(-0.5, y0 + 1.62, -hd - 0.06), Vector3(0.5, y0 + 1.62, -hd - 0.06)]), 0.07, 10)   # rolled flap
	for sx: float in [-0.35, 0.35]:
		k.torus("cloth", Color(0.55, 0.5, 0.38), Vector3(sx, y0 + 1.62, -hd - 0.06), Vector3(1, 0, 0), 0.075, 0.008, 12, 4)
	# poles: two uprights and the ridge pole showing at the ends, iron spikes on top
	for sz: float in [-1.0, 1.0]:
		k.cyl("wood", pole, Vector3(0, y0, sz * (hd + 0.03)), Vector3(0, ridge + 0.12, sz * (hd + 0.03)), 0.035, -1.0, 8)
		k.cyl("metal_dark", IRON, Vector3(0, ridge + 0.12, sz * (hd + 0.03)), Vector3(0, ridge + 0.22, sz * (hd + 0.03)), 0.012, 0.004, 6)
		# guy ropes from the ridge end and the eave corners to pegs
		var peg := Vector3(0, y0, sz * (hd + 1.0))
		k.tube("cloth", Color(0.6, 0.55, 0.42), PackedVector3Array([Vector3(0, ridge + 0.1, sz * (hd + 0.03)), peg + Vector3(0, 0.08, 0)]), 0.008, 4, false)
		k.cyl("metal_dark", IRON, peg, peg + Vector3(0, 0.12, 0), 0.012, -1.0, 6)
		for sx: float in [-1.0, 1.0]:
			var p2 := Vector3(sx * (hw + 0.8), y0, sz * (hd - 0.2))
			k.tube("cloth", Color(0.6, 0.55, 0.42), PackedVector3Array([Vector3(sx * hw, eave, sz * (hd - 0.05)), p2 + Vector3(0, 0.08, 0)]), 0.007, 4, false)
			k.cyl("metal_dark", IRON, p2, p2 + Vector3(0, 0.12, 0), 0.012, -1.0, 6)
	k.box("wood", Color(0.36, 0.28, 0.18), Vector3(0.85, y0 + 0.22, -hd - 0.45), Vector3(0.6, 0.44, 0.4))   # supply crate
	k.box("wood", Color(0.25, 0.19, 0.12), Vector3(0.85, y0 + 0.445, -hd - 0.45), Vector3(0.62, 0.02, 0.42))
	k.box("paint", green, Vector3(0.85, y0 + 0.22, -hd - 0.656), Vector3(0.2, 0.2, 0.01))                # stencilled
	k.box("paint", Color(0.85, 0.86, 0.82), Vector3(0.85, y0 + 0.22, -hd - 0.662), Vector3(0.14, 0.04, 0.004))   # first-aid
	k.box("paint", Color(0.85, 0.86, 0.82), Vector3(0.85, y0 + 0.22, -hd - 0.662), Vector3(0.04, 0.14, 0.004))   # sign


## The mounted searchlight's tripod (origin at the lamp's pivot, 1.2 m up): three splayed steel legs with rubber
## feet, a centre column and a yoke. The lamp itself is `flood_head`, turned to where the light points.
static func flood_tripod(k: PartKit) -> void:
	var steel := Color(0.16, 0.17, 0.18)
	for i in 3:
		var a := TAU * i / 3.0 + 0.3
		var foot := Vector3(cos(a) * 0.62, -1.2, sin(a) * 0.62)
		k.cyl("metal", steel, Vector3(0, -0.45, 0), foot + Vector3(0, 0.04, 0), 0.02, -1.0, 8)
		k.cyl("rubber", Color(0.03, 0.03, 0.03), foot, foot + Vector3(0, 0.05, 0), 0.03, -1.0, 8)
		k.cyl("metal", steel, Vector3(0, -0.75, 0), Vector3(cos(a) * 0.28, -0.75 - 0.15, sin(a) * 0.28), 0.01, -1.0, 6)
	k.cyl("metal", steel.lightened(0.1), Vector3(0, -0.9, 0), Vector3(0, -0.25, 0), 0.03, -1.0, 10)
	k.cyl("metal_dark", Color(0.05, 0.05, 0.05), Vector3(0, -0.5, 0), Vector3(0, -0.42, 0), 0.045, -1.0, 10)   # clamp
	k.cyl("metal", steel, Vector3(0, -0.25, 0), Vector3(0, -0.2, 0), 0.06, -1.0, 12)


## The searchlight's lamp (origin at the pivot, lens toward −z): a drum housing with cooling fins, a yoke, a front
## ring with a bright lens and louvres, a cable out the back and a handle on top.
static func flood_head(k: PartKit) -> void:
	var body := Color(0.2, 0.22, 0.2)
	k.cyl("metal", body, Vector3(0, 0, 0.28), Vector3(0, 0, -0.22), 0.21, 0.23, 20)
	for i in 6:   # cooling fins round the back
		var z := 0.26 - i * 0.04
		k.cyl("metal", body.darkened(0.2), Vector3(0, 0, z), Vector3(0, 0, z - 0.012), 0.235, -1.0, 20)
	k.torus("metal", Color(0.3, 0.31, 0.32), Vector3(0, 0, -0.23), Vector3(0, 0, 1), 0.23, 0.025, 24, 6)
	k.cyl("metal_bright", Color(0.9, 0.92, 0.95), Vector3(0, 0, -0.215), Vector3(0, 0, -0.225), 0.2, -1.0, 20)   # lens
	for y: float in [-0.1, 0.0, 0.1]:
		k.box("metal_dark", Color(0.08, 0.08, 0.08), Vector3(0, y, -0.25), Vector3(0.42 * sqrt(1.0 - (y / 0.23) * (y / 0.23)), 0.012, 0.03))
	for sx: float in [-1.0, 1.0]:   # the yoke
		k.box("metal_dark", Color(0.08, 0.08, 0.08), Vector3(sx * 0.26, -0.12, 0.03), Vector3(0.03, 0.3, 0.08))
		k.cyl("metal_dark", Color(0.08, 0.08, 0.08), Vector3(sx * 0.24, 0, 0.03), Vector3(sx * 0.29, 0, 0.03), 0.04, -1.0, 10)
	k.box("metal_dark", Color(0.08, 0.08, 0.08), Vector3(0, -0.26, 0.03), Vector3(0.55, 0.03, 0.08))
	k.tube("rubber", Color(0.03, 0.03, 0.03), PackedVector3Array([Vector3(0, -0.05, 0.28), Vector3(0, -0.15, 0.42),
		Vector3(0, -0.6, 0.45), Vector3(0.1, -1.0, 0.3)]), 0.014, 6)
	k.tube("metal_dark", Color(0.06, 0.06, 0.06), PackedVector3Array([Vector3(0, 0.22, 0.15), Vector3(0, 0.3, 0.1),
		Vector3(0, 0.3, -0.1), Vector3(0, 0.22, -0.15)]), 0.012, 6)


## A wall torch (origin at the flame; the wall is `gap` m behind, toward −z): a wall plate with two spikes, an iron
## arm and strut out to a forged cup, a wooden torch in it with a charred, pitch-wrapped head under the flame.
static func wall_torch(k: PartKit, gap: float) -> void:
	var g := maxf(gap, 0.1)
	k.box("metal_dark", IRON, Vector3(0, -0.3, -g + 0.01), Vector3(0.09, 0.3, 0.015))
	for y: float in [-0.2, -0.4]:
		k.blob("metal_dark", IRON.lightened(0.1), Vector3(0, y, -g + 0.022), Vector3(0.015, 0.015, 0.01), Basis(), 0.6, 6, 4)
	k.cyl("metal_dark", IRON, Vector3(0, -0.25, -g + 0.02), Vector3(0, -0.3, 0), 0.012, -1.0, 6)
	k.cyl("metal_dark", IRON, Vector3(0, -0.42, -g + 0.02), Vector3(0, -0.32, -0.02), 0.009, -1.0, 6)
	k.lathe("metal_dark", IRON, Vector3(0, -0.36, 0), Vector3.UP, PackedVector2Array([Vector2(0.015, 0), Vector2(0.04, 0.06),
		Vector2(0.05, 0.12), Vector2(0.046, 0.12)]), 10, 0.0, false)
	k.cyl("wood", Color(0.3, 0.22, 0.14), Vector3(0, -0.44, 0), Vector3(0, -0.12, 0), 0.022, 0.026, 8)
	k.blob("cloth", Color(0.05, 0.04, 0.03), Vector3(0, -0.1, 0), Vector3(0.042, 0.07, 0.042), Basis(), 0.6, 10, 6)


## A broken column (origin on the floor; `h` m of it still stands, inside a 1.0 m box): a square plinth with a
## moulding, a fluted round shaft with chipped flutes and a jagged broken top, and a fallen piece at its foot.
static func broken_column(k: PartKit, h: float, seed_i: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_i
	k.box("raw", STONE.darkened(0.08), Vector3(0, 0.12, 0), Vector3(0.98, 0.24, 0.98))
	k.lathe("raw", STONE, Vector3(0, 0.24, 0), Vector3.UP, PackedVector2Array([Vector2(0.49, 0), Vector2(0.49, 0.05),
		Vector2(0.48, 0.09), Vector2(0.46, 0.14)]), 24, 0.0, true)
	var sides := 32
	var nrows := maxi(3, int(h / 0.4))
	var y_top := h
	var tops := []
	for i in sides:
		tops.append(y_top - rng.randf_range(0.0, minf(0.35, h * 0.3)) * (0.5 + 0.5 * sin(i * 0.7 + seed_i)))
	var rows := []
	for j in nrows + 1:
		var f := float(j) / nrows
		var row := []
		for i in sides:
			var a := TAU * i / sides
			var r := 0.45 - 0.028 * absf(sin(a * 8.0))   # 16 flutes
			if rng.randf() < 0.06:
				r -= 0.03                                 # a chip
			var y := lerpf(0.36, tops[i], f)
			row.append(Vector3(cos(a) * r, y, sin(a) * r))
		rows.append(row)
	k.grid("raw", STONE, rows, true)
	var lid := PackedVector3Array()
	for p in rows[rows.size() - 1]:
		lid.append((p as Vector3) * Vector3(0.97, 1.0, 0.97))
	k.fan("raw", STONE.lightened(0.08), lid, Vector3(0, y_top - 0.25, 0))
	# a fallen drum on its side by the foot, and a few chips
	var fd := Vector3(rng.randf_range(-0.2, 0.2), 0.2, 0.0)
	var ang := rng.randf_range(0, TAU)
	var dir := Vector3(cos(ang), 0, sin(ang))
	fd += dir * 0.85
	k.cyl("raw", STONE.darkened(0.05), fd - dir.cross(Vector3.UP) * 0.18, fd + dir.cross(Vector3.UP) * 0.18, 0.2, -1.0, 16)
	for c in 4:
		var p := Vector3(rng.randf_range(-0.8, 0.8), 0.04, rng.randf_range(-0.8, 0.8))
		if absf(p.x) < 0.52 and absf(p.z) < 0.52:
			p.x = 0.6 * signf(p.x + 0.001)
		k.blob("raw", STONE.darkened(rng.randf_range(0.0, 0.2)), p, Vector3(0.08, 0.05, 0.06) * rng.randf_range(0.7, 1.4),
			Basis(Vector3.UP, rng.randf() * TAU), 0.35, 6, 4)


## Dressing for the dry fountain (origin at its centre): a moulded coping round the eight rim stones, a dark dry basin
## floor with dead leaves, a turned pedestal round the centre post and a cracked bowl on top with a lion-head spout.
static func fountain(k: PartKit) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 909
	for i in 8:
		var a := TAU * i / 8.0
		var c := Vector3(cos(a) * 2.6, 0.83, sin(a) * 2.6)
		var b := Basis(Vector3.UP, -a + PI * 0.5)
		k.box("raw", STONE.lightened(0.06), c, Vector3(2.18, 0.06, 0.6), b)
		k.box("raw", STONE.darkened(0.1), c + Vector3(0, -0.06, 0), Vector3(2.14, 0.04, 0.56), b)
	k.cyl("raw", Color(0.16, 0.15, 0.12), Vector3(0, 0.02, 0), Vector3(0, 0.05, 0), 2.35, -1.0, 32)   # the basin floor
	for i in 26:
		var p := Vector3(rng.randf_range(-2.1, 2.1), 0.055, rng.randf_range(-2.1, 2.1))
		if p.length() > 2.25 or p.length() < 0.6:
			continue
		var leaf := Color(0.28, 0.17, 0.07) * rng.randf_range(0.6, 1.2)
		leaf.a = 1.0
		k.blob("cloth", leaf, p, Vector3(0.05, 0.006, 0.03), Basis(Vector3.UP, rng.randf() * TAU), 0.5, 6, 3)
	k.lathe("raw", STONE, Vector3(0, 0.05, 0), Vector3.UP, PackedVector2Array([Vector2(0.62, 0), Vector2(0.62, 0.12),
		Vector2(0.52, 0.2), Vector2(0.4, 0.3), Vector2(0.4, 1.3), Vector2(0.48, 1.4), Vector2(0.5, 1.5), Vector2(0.4, 1.55)]),
		24, 0.0, true)
	k.lathe("raw", STONE.lightened(0.04), Vector3(0, 1.6, 0), Vector3.UP, PackedVector2Array([Vector2(0.38, 0),
		Vector2(0.62, 0.1), Vector2(0.92, 0.25), Vector2(0.95, 0.3), Vector2(0.86, 0.3), Vector2(0.6, 0.2)]), 28, 0.0, false)
	k.box("raw", Color(0.12, 0.11, 0.09), Vector3(0.3, 1.88, 0.62), Vector3(0.04, 0.012, 0.5), Basis(Vector3.UP, 0.5))   # crack
	k.blob("raw", STONE.darkened(0.05), Vector3(0, 1.2, -0.44), Vector3(0.14, 0.16, 0.1), Basis(), 0.5, 10, 6)          # lion head
	k.cyl("metal", Color(0.2, 0.25, 0.18), Vector3(0, 1.17, -0.5), Vector3(0, 1.15, -0.6), 0.025, -1.0, 8)
	k.box("raw", Color(0.14, 0.18, 0.11), Vector3(0, 0.9, -0.41), Vector3(0.12, 0.5, 0.01))   # old green streak

## A battlement merlon in the old Indian manner (D-1395), a kangura: origin at its foot on the parapet's centre line,
## 1.2 m along x and 0.5 m thick: a squared base rising into a rounded bud with a point, a moulded band at the
## spring of the bud, and a loophole slit through the middle (its dark throat drawn on both faces). The stone
## (`slits` false) is drawn with the wall's own block material so its courses line up with the wall's; the slits
## (`slits` true) are a second mesh in their own dark.
static func merlon(k: PartKit, slits: bool) -> void:
	if slits:
		for s in [-1.0, 1.0]:
			k.box("paint_matte", Color(0.02, 0.018, 0.015), Vector3(0, 0.42, s * 0.252), Vector3(0.08, 0.42, 0.006))
			k.box("paint_matte", Color(0.02, 0.018, 0.015), Vector3(0, 0.25, s * 0.252), Vector3(0.18, 0.06, 0.006))
		return
	var outline := PackedVector2Array([Vector2(-0.6, 0.0), Vector2(0.6, 0.0), Vector2(0.6, 0.72)])
	for i in range(1, 12):
		var t := float(i) / 12.0
		var a := t * PI
		var r := 0.6 - 0.04 * sin(a)
		var y := 0.72 + 0.4 * pow(sin(a), 0.85) + 0.12 * pow(sin(a), 6.0)
		outline.append(Vector2(cos(a) * r, y))
	outline.append(Vector2(-0.6, 0.72))
	k.plate("paint_matte", STONE, Vector3.ZERO, Vector3.RIGHT, Vector3.UP, outline, 0.5)
	k.box("paint_matte", STONE, Vector3(0, 0.72, 0), Vector3(1.26, 0.07, 0.56))                              # band


## A stone drain spout (D-1395) jutting from a wall face below the walkway, origin on the face, out along +z: a
## corbel block, a channelled spout with a lip, a dark stain running down the wall under it.
static func spout(k: PartKit) -> void:
	k.box("paint_matte", STONE, Vector3(0, -0.12, 0.12), Vector3(0.36, 0.24, 0.24))
	k.box("paint_matte", STONE, Vector3(0, 0.02, 0.3), Vector3(0.24, 0.16, 0.6))
	k.box("paint_matte", Color(0.03, 0.025, 0.02), Vector3(0, 0.1, 0.3), Vector3(0.12, 0.004, 0.58))
	k.box("paint_matte", STONE, Vector3(0, -0.04, 0.6), Vector3(0.26, 0.06, 0.06))
	k.box("paint_matte", STONE.darkened(0.3), Vector3(0, -1.1, 0.003), Vector3(0.26, 2.0, 0.004))


## A tumbled courtyard wall (D-1409; origin at its foot centre, `l` long on x, `h` the tallest it stands, `t`
## thick): dressed sandstone blocks laid in courses with dark mortar between, each column of courses broken off at
## its own height so the top steps and slopes, a few blocks fallen at its foot, moss in the joints near the ground.
static func tumbled_wall(k: PartKit, l: float, h: float, t: float, seed_i: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_i
	var course := 0.26
	var rows := int(ceil(h / course))
	k.box("raw", Color(0.07, 0.06, 0.045), Vector3(0, h * 0.25, 0), Vector3(l - 0.1, h * 0.5, t - 0.06))   # mortar core
	for r in rows:
		var y := r * course
		var x := -l * 0.5 + (0.0 if r % 2 == 0 else -0.3)
		while x < l * 0.5:
			var bl := rng.randf_range(0.45, 0.75)
			var x0 := maxf(x, -l * 0.5)
			var x1 := minf(x + bl, l * 0.5)
			x += bl
			if x1 - x0 < 0.1:
				continue
			var cx := (x0 + x1) * 0.5
			# The wall's broken top: lower towards one end and ragged.
			var top_here := h * (0.5 + 0.5 * absf(sin(cx * 0.9 + seed_i))) - rng.randf_range(0.0, 0.4)
			if y + course > top_here + course * 0.5:
				continue
			var tone := STONE.lightened(rng.randf_range(-0.05, 0.12)).darkened(rng.randf_range(0.0, 0.15))
			var sz := Vector3(x1 - x0 - 0.02, course - 0.02, t + rng.randf_range(-0.03, 0.02))
			k.blob("raw", tone, Vector3(cx, y + course * 0.5, rng.randf_range(-0.015, 0.015)), sz * 0.5,
				Basis(Vector3.UP, rng.randf_range(-0.02, 0.02)), 0.12, 6, 4)
			if r == 0 and rng.randf() < 0.5:
				k.box("cloth", Color(0.05, 0.09, 0.03), Vector3(cx + sz.x * 0.5, 0.05, t * 0.5 + 0.005), Vector3(0.05, 0.1, 0.01))
	for i in rng.randi_range(2, 4):   # fallen blocks
		var s := 1.0 if i % 2 == 0 else -1.0
		var p := Vector3(rng.randf_range(-l * 0.45, l * 0.45), 0.12, s * (t * 0.5 + rng.randf_range(0.25, 0.7)))
		k.blob("raw", STONE.lightened(rng.randf_range(-0.04, 0.08)), p, Vector3(0.3, 0.12, 0.16),
			Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.2, 0.2)), 0.12, 6, 4)


## A rubble heap (D-1409; origin at its foot centre, `s` its scale, about 2.2 s × 0.6 s × 1.6 s): broken dressed
## blocks and loose rubble mounded together, dust and grit round the edge, a dry weed or two.
static func rubble(k: PartKit, s: float, seed_i: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_i
	k.blob("raw", STONE.darkened(0.35), Vector3(0, 0.05 * s, 0), Vector3(0.95, 0.24, 0.7) * s, Basis(), 0.8, 12, 6)   # the core
	for i in 34:
		var a := rng.randf() * TAU
		var r := sqrt(rng.randf())
		var p := Vector3(cos(a) * r * 1.0 * s, 0.0, sin(a) * r * 0.75 * s)
		p.y = (0.36 - 0.3 * r) * s + rng.randf_range(-0.04, 0.06)
		var big := i < 12
		var half := (Vector3(0.3, 0.13, 0.17) if big else Vector3(0.1, 0.06, 0.08)) * rng.randf_range(0.7, 1.3) * s
		k.blob("raw", STONE.lightened(rng.randf_range(-0.06, 0.1)), p, half,
			Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.FORWARD, rng.randf_range(-0.5, 0.5)), 0.15 if big else 0.4, 6, 4)
	for i in 10:   # grit at the edge
		var a := rng.randf() * TAU
		var p := Vector3(cos(a) * 1.15 * s, 0.01, sin(a) * 0.85 * s) * rng.randf_range(0.95, 1.2)
		k.blob("raw", Color(0.14, 0.11, 0.075), p, Vector3(0.12, 0.015, 0.09) * s, Basis(Vector3.UP, a), 0.6, 6, 3)
	for i in 2:
		var p := Vector3(rng.randf_range(-0.8, 0.8) * s, 0.0, rng.randf_range(-0.6, 0.6) * s)
		for b in 5:
			var d := Vector3(cos(b * 1.3), 0, sin(b * 1.3)) * 0.12
			k.cyl("cloth", Color(0.2, 0.16, 0.07), p + Vector3(0, 0.25 * s, 0), p + Vector3(0, 0.25 * s, 0) + d + Vector3(0, 0.3, 0), 0.008, 0.002, 4)


## A broken gate's planks on the ground (D-1470; origin on the ground): split boards lying across each other, torn
## ends of pale fresh wood, a bent iron strap with its nails.
static func splinters(k: PartKit) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 919
	var timber := Color(0.3, 0.2, 0.12)
	for i in 7:
		var l := rng.randf_range(0.7, 1.6)
		var a := rng.randf() * PI
		var c := Vector3(rng.randf_range(-0.8, 0.8), 0.04 + i * 0.035, rng.randf_range(-0.5, 0.5))
		var b := Basis(Vector3.UP, a) * Basis(Vector3.FORWARD, rng.randf_range(-0.12, 0.12))
		k.box("wood", timber.lightened(rng.randf_range(-0.05, 0.08)), c, Vector3(l, 0.05, 0.2), b)
		k.box("wood", Color(0.62, 0.48, 0.3), c + b * Vector3(l * 0.5, 0, 0), Vector3(0.06, 0.045, 0.17), b * Basis(Vector3.UP, 0.4))   # torn end
	k.tube("metal_dark", IRON, PackedVector3Array([Vector3(-0.6, 0.05, 0.3), Vector3(-0.1, 0.12, 0.35), Vector3(0.3, 0.05, 0.2)]), 0.012, 4, false)
	for i in 3:
		k.cyl("metal_dark", IRON, Vector3(-0.4 + i * 0.3, 0.08, 0.32), Vector3(-0.4 + i * 0.3, 0.15, 0.33), 0.004, -1.0, 4)


## An iron railing `l` m long on x (D-1410; origin at its foot centre, 1 m tall): square posts every metre leaded
## into the stone, a flat top rail with a rounded cap, a mid rail, thin balusters between, old black paint with rust.
static func rail_run(k: PartKit, l: float) -> void:
	var n := maxi(1, int(round(l)))
	for i in n + 1:
		var x := -l * 0.5 + i * l / float(n)
		k.box("metal", IRON, Vector3(x, 0.5, 0), Vector3(0.04, 1.0, 0.04))
		k.box("raw", Color(0.12, 0.12, 0.12), Vector3(x, 0.01, 0), Vector3(0.09, 0.02, 0.09))   # lead
	k.box("metal", IRON, Vector3(0, 0.99, 0), Vector3(l + 0.04, 0.025, 0.05))
	k.cyl("metal", IRON, Vector3(-l * 0.5 - 0.02, 1.01, 0), Vector3(l * 0.5 + 0.02, 1.01, 0), 0.018, -1.0, 6)
	k.box("metal", IRON, Vector3(0, 0.15, 0), Vector3(l, 0.02, 0.03))
	k.box("metal", IRON, Vector3(0, 0.55, 0), Vector3(l, 0.02, 0.03))
	var b := int(l / 0.13)
	for i in b:
		var x := -l * 0.5 + (i + 0.5) * l / float(b)
		k.box("metal", IRON.lerp(Color(0.18, 0.07, 0.02), 0.3 * float(i % 4 == 0)), Vector3(x, 0.57, 0), Vector3(0.014, 0.84, 0.014))


## The bell on the tower top (D-1410; origin at the post's foot): a riveted iron post on a base plate with scroll
## brackets, a crossbar with a yoke, a bronze bell (turned profile, a lip, a band of lettering ridges, green
## patina) hanging under it with its clapper, the pull rope dropping in a loose coil.
static func bell_frame(k: PartKit) -> void:
	var bronze := Color(0.3, 0.2, 0.08)
	k.box("metal", IRON, Vector3(0, 0.02, 0), Vector3(0.6, 0.04, 0.6))
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			k.cyl("metal_dark", IRON, Vector3(sx * 0.24, 0.04, sz * 0.24), Vector3(sx * 0.24, 0.07, sz * 0.24), 0.025, -1.0, 6)
	k.box("metal", IRON, Vector3(0, 2.1, 0), Vector3(0.22, 4.1, 0.22))
	for y in 8:
		k.cyl("metal_dark", IRON, Vector3(0.11, 0.4 + y * 0.5, 0), Vector3(0.125, 0.4 + y * 0.5, 0), 0.02, -1.0, 6)
	k.box("metal", IRON, Vector3(0, 4.05, 0), Vector3(2.6, 0.2, 0.22))   # crossbar
	for sx: float in [-1.0, 1.0]:   # scroll brackets under the bar
		var pts := PackedVector3Array()
		for i in 12:
			var a := i / 11.0 * PI * 1.3
			pts.append(Vector3(sx * (0.12 + 0.55 * (1.0 - cos(a * 0.6))), 3.95 - 0.6 * sin(a * 0.6) + 0.1 * sin(a * 2.0), 0))
		k.tube("metal", IRON, pts, 0.025, 6, false)
	var at := Vector3(0.75, 3.95, 0)
	k.box("wood", Color(0.2, 0.12, 0.06), at + Vector3(0, -0.06, 0), Vector3(0.45, 0.12, 0.2))   # yoke
	k.lathe("metal_bright", bronze, at + Vector3(0, -0.12, 0), Vector3.DOWN, PackedVector2Array([Vector2(0.0, 0.0),
		Vector2(0.14, 0.0), Vector2(0.18, 0.05), Vector2(0.2, 0.2), Vector2(0.24, 0.38), Vector2(0.32, 0.5),
		Vector2(0.36, 0.55), Vector2(0.35, 0.58), Vector2(0.3, 0.56)]), 24, 0.0, false)
	k.torus("metal_bright", bronze.lightened(0.1), at + Vector3(0, -0.36, 0), Vector3.UP, 0.225, 0.01, 24, 5)   # lettering band
	k.box("paint_matte", Color(0.1, 0.25, 0.18), at + Vector3(0.12, -0.3, 0.17), Vector3(0.08, 0.2, 0.01), Basis(Vector3.UP, -0.6))   # patina streak
	k.cyl("metal", IRON, at + Vector3(0, -0.15, 0), at + Vector3(0.02, -0.55, 0), 0.015, -1.0, 6)   # clapper
	k.blob("metal", IRON, at + Vector3(0.02, -0.58, 0), Vector3(0.05, 0.06, 0.05), Basis(), 0.8, 8, 6)
	var rope := PackedVector3Array([at + Vector3(0.02, -0.6, 0), at + Vector3(0.05, -1.5, 0.03), at + Vector3(0.0, -2.6, 0.02),
		at + Vector3(-0.05, -3.4, 0.0), at + Vector3(-0.15, -3.85, 0.1)])
	k.tube("cloth", Color(0.32, 0.25, 0.12), rope, 0.012, 5, false)
	for i in 3:   # the coil on the floor
		k.torus("cloth", Color(0.3, 0.23, 0.11), Vector3(-0.2, 0.02 + i * 0.022, 0.15), Vector3.UP, 0.12 - i * 0.015, 0.012, 14, 4)


## A stone ramp up to the wall walk (D-1420; origin at the low end of its centre line, rising along +X by `rise`
## over `run`, `w` wide; `side` = +1 puts its half-height side wall at +Z, −1 at −Z): dressed flags laid in two
## staggered rows with dark joints, raised grip ribs across every half metre, a kerb on the open edge, the side
## wall coursed in blocks under a coping, two stone piers carrying the high half, and an iron rail where the
## ramp climbs above the wall.
static func ramp(k: PartKit, run: float, rise: float, w: float, side: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	var ang := atan(rise / run)
	var len := sqrt(run * run + rise * rise)
	var tilt := Basis(Vector3.BACK, ang)
	var along := Vector3(cos(ang), sin(ang), 0)
	var nrm := Vector3(-sin(ang), cos(ang), 0)
	var on := func(s: float, z: float, up: float) -> Vector3: return along * s + nrm * up + Vector3(0, 0, z)
	k.box("raw", Color(0.06, 0.05, 0.035), on.call(len * 0.5, 0, -0.16), Vector3(len, 0.28, w - 0.02), tilt)   # bed and joints
	for row in 2:
		var z := (row - 0.5) * w * 0.5
		var s := 0.0 if row == 0 else -0.3
		while s < len:
			var fl := rng.randf_range(0.5, 0.8)
			var s0 := maxf(s, 0.0)
			var s1 := minf(s + fl, len)
			s += fl
			if s1 - s0 < 0.08:
				continue
			var tone := STONE.lightened(rng.randf_range(0.0, 0.14)).darkened(rng.randf_range(0.0, 0.12))
			k.box("raw", tone, on.call((s0 + s1) * 0.5, z, -0.02 + rng.randf_range(-0.006, 0.006)),
				Vector3(s1 - s0 - 0.025, 0.06, w * 0.5 - 0.025), tilt * Basis(Vector3.UP, rng.randf_range(-0.01, 0.01)))
	var ribs := int(len / 0.5)
	for i in ribs:
		k.box("raw", STONE.lightened(0.08), on.call((i + 0.5) * len / ribs, 0, 0.02), Vector3(0.06, 0.04, w - 0.2), tilt)
	k.box("raw", STONE.darkened(0.1), on.call(len * 0.5, -side * (w * 0.5 - 0.06), 0.06), Vector3(len, 0.12, 0.12), tilt)   # kerb
	k.box("raw", STONE.darkened(0.25), on.call(len * 0.5, 0, -0.3), Vector3(len, 0.04, w), tilt)   # soffit
	# The side wall: coursed blocks up to half the rise, capped.
	var wz := side * 1.1
	var wh := rise * 0.5
	var course := 0.3
	for r in int(ceil(wh / course)):
		var y := r * course
		var ch := minf(course, wh - y)
		var x := 0.0 if r % 2 == 0 else -0.35
		while x < run:
			var bl := rng.randf_range(0.55, 0.9)
			var x0 := maxf(x, 0.0)
			var x1 := minf(x + bl, run)
			x += bl
			if x1 - x0 < 0.08:
				continue
			k.box("raw", STONE.lightened(rng.randf_range(-0.04, 0.1)).darkened(rng.randf_range(0.0, 0.14)),
				Vector3((x0 + x1) * 0.5, y + ch * 0.5, wz + rng.randf_range(-0.01, 0.01)), Vector3(x1 - x0 - 0.02, ch - 0.02, 0.25))
	k.box("raw", Color(0.06, 0.05, 0.035), Vector3(run * 0.5, wh * 0.5, wz), Vector3(run - 0.02, wh - 0.02, 0.22))
	k.box("raw", STONE.lightened(0.1), Vector3(run * 0.5, wh + 0.04, wz), Vector3(run + 0.04, 0.08, 0.34))   # coping
	# Piers under the high half, against the fort wall.
	for f: float in [0.6, 0.86]:
		var x := run * f
		var top := x * rise / run - 0.3
		for r in int(ceil(top / 0.4)):
			var y := r * 0.4
			var ch := minf(0.4, top - y)
			k.box("raw", STONE.lightened(rng.randf_range(-0.03, 0.08)), Vector3(x, y + ch * 0.5, -side * 0.55),
				Vector3(0.62 if r % 2 == 0 else 0.58, ch - 0.02, 0.62 if r % 2 == 1 else 0.58))
		k.box("raw", STONE.lightened(0.06), Vector3(x, top - 0.06, -side * 0.55), Vector3(0.75, 0.12, 0.75))   # cap
	# The iron rail where the ramp climbs above the wall.
	var p0 := run * 0.5 + 0.3
	var posts := 5
	for i in posts + 1:
		var x := p0 + (run - 0.2 - p0) * i / float(posts)
		var y := x * rise / run
		k.box("metal", IRON, Vector3(x, y + 0.48, wz - side * 0.05), Vector3(0.05, 0.96, 0.05))
		k.box("raw", Color(0.12, 0.12, 0.12), Vector3(x, y + 0.01, wz - side * 0.05), Vector3(0.1, 0.03, 0.1))   # lead
	var a := Vector3(p0, p0 * rise / run + 0.95, wz - side * 0.05)
	var b := Vector3(run - 0.2, (run - 0.2) * rise / run + 0.95, wz - side * 0.05)
	k.cyl("metal", IRON, a, b, 0.022, -1.0, 6)
	k.cyl("metal", IRON, a - Vector3(0, 0.45, 0), b - Vector3(0, 0.45, 0), 0.014, -1.0, 6)


## A flight of stone steps laid over a sloped slab (D-1433; origin at the foot of the flight on the slab's top line,
## rising `rise` over `run` along +z, `w` wide): dressed treads with a rounded, worn nosing, risers set back, the
## middle of each tread hollowed paler by feet, mortar joints between the blocks of each tread.
static func stone_flight(k: PartKit, run: float, rise: float, w: float, n: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 61
	var g := run / n
	var r := rise / n
	for i in n:
		var z0 := i * g
		var top := (i + 1) * r
		var bottom := z0 * rise / run - 0.02   # tuck under the slab line
		var tone := STONE.lightened(rng.randf_range(0.0, 0.1)).darkened(rng.randf_range(0.0, 0.1))
		var blocks := 3
		for b in blocks:
			var bw := w / blocks
			var x := -w * 0.5 + (b + 0.5) * bw
			k.box("raw", tone.lightened(rng.randf_range(-0.03, 0.03)), Vector3(x, (top + bottom) * 0.5, z0 + g * 0.5),
				Vector3(bw - 0.015, top - bottom, g - 0.01))
		k.cyl("raw", tone.lightened(0.05), Vector3(-w * 0.5, top - 0.03, z0 + 0.03), Vector3(w * 0.5, top - 0.03, z0 + 0.03), 0.03, -1.0, 6)   # nosing
		k.box("raw", tone.lightened(0.12), Vector3(0, top + 0.001, z0 + g * 0.5), Vector3(w * 0.4, 0.002, g * 0.6))   # foot wear
