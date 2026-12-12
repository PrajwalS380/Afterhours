class_name CargoParts
extends RefCounted
## Loaded pallets that stand in for the Harbour's loose prop boxes (realism pass, D-1234). Each is built in a unit
## cube (x and z from −0.5 to 0.5, y from 0 to 1) and stretched to the box it replaces, which stays as collision only,
## so cover, loot spots, bots and the sims are unchanged:
##   • cargo_cartons: a block pallet (top deck boards, nine blocks, bottom runners) with three layers of cardboard
##     cartons, each a slightly different size and shade, taped on top, some with a white label, and two plastic
##     straps round the load;
##   • cargo_sacks: the same pallet with jute sacks laid in alternating layers, stitched ends, the top ones slumped;
##   • cargo_tarp: a load under a tarpaulin sheet that flares at the foot, roped over the top in both directions.
## Colours are linear (part_finish reads vertex colours as linear).

const IDS := ["cargo_cartons", "cargo_sacks", "cargo_tarp"]
const PALLET_H := 0.12
const PALLET := Color(0.22, 0.15, 0.08)
const CARD := Color(0.36, 0.22, 0.09)
const TAPE := Color(0.42, 0.3, 0.14)
const LABEL := Color(0.75, 0.74, 0.7)
const STRAP := Color(0.03, 0.03, 0.035)
const JUTE := Color(0.3, 0.21, 0.1)
const ROPE := Color(0.36, 0.3, 0.17)


static func build(k: PartKit, id: String) -> void:
	_pallet(k)
	match id:
		"cargo_cartons":
			_cartons(k)
		"cargo_sacks":
			_sacks(k)
		"cargo_tarp":
			_tarp(k)


## A block pallet: deck boards along z over three stringer boards, nine blocks, three runners on the ground.
static func _pallet(k: PartKit) -> void:
	var top := PALLET_H
	for i in 3:                                       # bottom runners
		k.box("wood", PALLET.darkened(0.15), Vector3(-0.4 + i * 0.4, 0.011, 0), Vector3(0.1, 0.022, 1.0))
	for i in 3:
		for j in 3:                                   # blocks
			k.box("wood", PALLET.darkened(0.08 * ((i + j) % 2)), Vector3(-0.4 + i * 0.4, 0.022 + 0.035, -0.42 + j * 0.42),
				Vector3(0.1, 0.07, 0.12))
	for i in 3:                                       # stringer boards over the blocks
		k.box("wood", PALLET.darkened(0.05), Vector3(-0.4 + i * 0.4, 0.092 + 0.008, 0), Vector3(0.1, 0.016, 1.0))
	for i in 7:                                       # deck boards with gaps
		var x := -0.5 + 0.0625 + i * (0.875 / 6.0)
		k.box("wood", PALLET.lightened(0.05 * (i % 3)), Vector3(x, top - 0.01, 0), Vector3(0.125, 0.02, 1.0))
	for i in 3:                                       # nail heads where the deck meets the stringers
		for j in 7:
			var x := -0.5 + 0.0625 + j * (0.875 / 6.0)
			k.box("metal_dark", Color(0.08, 0.08, 0.08), Vector3(x, top + 0.0005, -0.42 + i * 0.42), Vector3(0.012, 0.002, 0.012))


## Three layers of cartons, 3 × 3 each, taped and some labelled, two straps round the whole load.
static func _cartons(k: PartKit) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 911
	var layer_h := (1.0 - PALLET_H - 0.01) / 3.0
	for ly in 3:
		var y0 := PALLET_H + ly * layer_h
		for i in 3:
			for j in 3:
				var w := 0.32 - rng.randf() * 0.02
				var d := 0.32 - rng.randf() * 0.02
				var h := layer_h - 0.004 - rng.randf() * 0.012
				var c := Vector3(-0.333 + i * 0.333 + rng.randf_range(-0.006, 0.006), y0 + h * 0.5,
					-0.333 + j * 0.333 + rng.randf_range(-0.006, 0.006))
				var shade := CARD.lightened(rng.randf_range(-0.06, 0.1)).darkened(0.1 * float(ly == 0))
				k.box("paint_matte", shade, c, Vector3(w, h, d))
				# Tape across the top, folding a little way down the front and back.
				k.box("plastic_gloss", TAPE, c + Vector3(0, h * 0.5 + 0.0012, 0), Vector3(0.05, 0.0024, d + 0.003))
				for sz: float in [-1.0, 1.0]:
					k.box("plastic_gloss", TAPE, c + Vector3(0, h * 0.5 - 0.03, sz * (d * 0.5 + 0.0012)), Vector3(0.05, 0.06, 0.0024))
				# Seam where the flaps meet.
				k.box("paint_matte", shade.darkened(0.45), c + Vector3(0.0, h * 0.5 + 0.0006, 0), Vector3(0.003, 0.0016, d - 0.01))
				if rng.randf() < 0.4 and (i == 2 or j == 2 or j == 0):
					var face := Vector3(0, 0, 1) if j == 2 else (Vector3(0, 0, -1) if j == 0 else Vector3(1, 0, 0))
					var off := face * (absf(face.dot(Vector3(w, h, d))) * 0.5 + 0.0012)
					var size := Vector3(0.002, 0.06, 0.1) if face.x != 0.0 else Vector3(0.1, 0.06, 0.002)
					k.box("paint_matte", LABEL, c + off + Vector3(0, -h * 0.1, 0), size)
					var bars := Vector3(0.0022, 0.015, 0.07) if face.x != 0.0 else Vector3(0.07, 0.015, 0.0022)
					k.box("paint_matte", Color(0.03, 0.03, 0.03), c + off * 1.0 + face * 0.0005 + Vector3(0, -h * 0.1 - 0.012, 0), bars)
	for x: float in [-0.25, 0.25]:                    # straps: over the top, down both sides, under the deck
		k.box("polymer", STRAP, Vector3(x, 1.0 + 0.002, 0), Vector3(0.025, 0.004, 1.004))
		for sz: float in [-1.0, 1.0]:
			k.box("polymer", STRAP, Vector3(x, (PALLET_H + 1.0) * 0.5, sz * 0.502), Vector3(0.025, 1.0 - PALLET_H + 0.004, 0.004))


## Jute sacks in three layers: two long sacks along x per row, then turned along z for the next layer.
static func _sacks(k: PartKit) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 312
	var layer_h := (1.0 - PALLET_H) / 3.0
	for ly in 3:
		var y := PALLET_H + layer_h * (ly + 0.5)
		var along_x := ly % 2 == 0
		for r in 3:
			var off := -0.333 + r * 0.333
			var c := Vector3(0, y, off) if along_x else Vector3(off, y, 0)
			var half := Vector3(0.48, layer_h * 0.6, 0.17) if along_x else Vector3(0.17, layer_h * 0.6, 0.48)
			if ly == 2:
				half.y *= 0.85
				c.y -= layer_h * 0.06
			var b := Basis(Vector3.UP, rng.randf_range(-0.04, 0.04))
			var shade := JUTE.lightened(rng.randf_range(-0.05, 0.12))
			k.blob("fabric", shade, c, half, b, 0.45, 14, 8)
			# Stitched ends: a darker seam ridge across each end.
			var axis := Vector3(1, 0, 0) if along_x else Vector3(0, 0, 1)
			for sgn: float in [-1.0, 1.0]:
				var e := c + b * (axis * sgn * (half.x if along_x else half.z) * 0.93)
				var across := Vector3(0, 0, 1) if along_x else Vector3(1, 0, 0)
				k.cyl("fabric", shade.darkened(0.35), e - across * 0.12 + Vector3(0, 0.01, 0), e + across * 0.12 + Vector3(0, 0.01, 0),
					0.008, -1.0, 5)
			# A printed band on the side facing out.
			if r != 1:
				var out := Vector3(0, 0, signf(off)) if along_x else Vector3(signf(off), 0, 0)
				var at := c + out * (half.z if along_x else half.x) * 0.98
				var size := Vector3(0.36, layer_h * 0.25, 0.003) if along_x else Vector3(0.003, layer_h * 0.25, 0.36)
				k.box("fabric", shade.lerp(Color(0.12, 0.05, 0.03), 0.6), at, size)


## A load under a tarpaulin: the sheet over a block with soft edges, a flared skirt, ropes both ways over the top.
static func _tarp(k: PartKit) -> void:
	var col := Color(0.02, 0.1, 0.04)
	var top := 1.0
	var mid := (PALLET_H + top) * 0.5
	var half_y := (top - PALLET_H) * 0.5
	k.blob("fabric", col, Vector3(0, mid, 0), Vector3(0.505, half_y, 0.505), Basis.IDENTITY, 0.18, 24, 12)
	# The skirt: a band flaring out over the pallet edge, hem slightly wavy.
	var rows := [[], []]
	for i in 33:
		var ang := TAU * i / 32.0
		var dir := Vector3(cos(ang), 0, sin(ang))
		var sq := 1.0 / maxf(absf(dir.x), absf(dir.z))
		var p := dir * sq * 0.5
		rows[0].append(p * 1.0 + Vector3(0, PALLET_H + 0.12, 0))
		rows[1].append(p * 1.06 + Vector3(0, PALLET_H - 0.04 + 0.015 * sin(ang * 9.0), 0))
	k.grid("fabric", col.darkened(0.15), rows, false, false, func(p: Vector3) -> Vector3: return Vector3(p.x, 0, p.z))
	# Ropes: two each way, following the sheet over the top and down to the pallet, with a knot at each tie.
	for a: float in [-0.25, 0.25]:
		for along_x in [true, false]:
			var path := PackedVector3Array()
			for t in 9:
				var u := -0.5 + t / 8.0
				var edge := absf(u) > 0.45
				var y := top + 0.008 if not edge else lerpf(top - 0.06, PALLET_H + 0.03, (absf(u) - 0.45) / 0.05)
				var off := 0.512 if edge else absf(u)
				var q := signf(u) * off
				path.append(Vector3(q, y, a) if along_x else Vector3(a, y, q))
			k.tube("fabric", ROPE, path, 0.008, 5, false)
			for end: Vector3 in [path[0], path[path.size() - 1]]:
				k.blob("fabric", ROPE.darkened(0.2), end, Vector3(0.018, 0.018, 0.018), Basis.IDENTITY, 0.8, 6, 4)
	# Eyelets along the hem.
	for i in 8:
		var ang := TAU * (i + 0.5) / 8.0
		var dir := Vector3(cos(ang), 0, sin(ang))
		var p := dir / maxf(absf(dir.x), absf(dir.z)) * 0.5 * 1.04 + Vector3(0, PALLET_H, 0)
		k.torus("metal", Color(0.5, 0.48, 0.42), p, dir, 0.012, 0.003, 8, 4)


# ------------------------------------------------------------------------------------------------ shipping containers

## The steel frame and doors laid over a 6.0 × 2.6 × 2.4 m container box (D-1241). Unit frame: the box's centre,
## x along its length, doors at +x. Ids "container_frame_red" / "_blue" / "_green" (the frame is painted to match).
const CONTAINER := Vector3(6.0, 2.6, 2.4)
const CONTAINER_PAINT := {"red": Color(0.15, 0.06, 0.025), "blue": Color(0.02, 0.04, 0.09), "green": Color(0.025, 0.11, 0.1)}


static func is_container(id: String) -> bool:
	return id.begins_with("container_frame_")


static func container_frame(k: PartKit, id: String) -> void:
	var paint: Color = (CONTAINER_PAINT.get(id.trim_prefix("container_frame_"), Color(0.2, 0.2, 0.2)) as Color).lerp(Color(0.06, 0.06, 0.055), 0.4)
	var h := CONTAINER * 0.5
	var o := 0.012                                         # how far the frame stands proud of the box faces
	var post := paint.darkened(0.15)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			k.box("paint_matte", post, Vector3(sx * (h.x - 0.07 + o), 0, sz * (h.z - 0.07 + o)), Vector3(0.14, CONTAINER.y - 0.24, 0.14))
			for sy: float in [-1.0, 1.0]:                  # corner castings with their oval holes
				var cc := Vector3(sx * (h.x - 0.08 + o), sy * (h.y - 0.06), sz * (h.z - 0.08 + o))
				k.box("metal_dark", paint.darkened(0.3), cc, Vector3(0.18, 0.12, 0.16))
				k.box("metal_dark", Color(0.01, 0.01, 0.01), cc + Vector3(sx * 0.091, 0, 0), Vector3(0.002, 0.05, 0.08))
				k.box("metal_dark", Color(0.01, 0.01, 0.01), cc + Vector3(0, 0, sz * 0.081), Vector3(0.08, 0.05, 0.002))
				k.box("metal_dark", Color(0.01, 0.01, 0.01), cc + Vector3(0, sy * 0.061, 0), Vector3(0.1, 0.002, 0.06))
	for sz: float in [-1.0, 1.0]:                          # side rails, top and bottom
		for sy: float in [-1.0, 1.0]:
			k.box("paint_matte", paint, Vector3(0, sy * (h.y - 0.08), sz * (h.z + o * 0.5)), Vector3(CONTAINER.x - 0.36, 0.16, 0.03))
		for px: float in [-0.9, 0.9]:                      # forklift pockets
			k.box("metal_dark", Color(0.01, 0.01, 0.01), Vector3(px, -h.y + 0.1, sz * (h.z + o)), Vector3(0.36, 0.11, 0.004))
		# Markings on the side: a code in blocks top right, a smaller line under it.
		var code_x := h.x - 1.6
		for i in 11:
			var w := 0.07 if i != 4 else 0.0
			if w > 0.0:
				k.box("paint_matte", Color(0.8, 0.8, 0.78), Vector3(code_x + i * 0.1, h.y - 0.4, sz * (h.z + o + 0.003)), Vector3(w, 0.1, 0.002))
		for i in 6:
			k.box("paint_matte", Color(0.8, 0.8, 0.78), Vector3(code_x + 0.4 + i * 0.07, h.y - 0.56, sz * (h.z + o + 0.003)), Vector3(0.05, 0.05, 0.002))
		# Rust run down from the top casting.
		k.box("paint_matte", Color(0.12, 0.04, 0.015), Vector3(-h.x + 0.35, h.y - 0.6, sz * (h.z + o + 0.002)), Vector3(0.05, 0.9, 0.002))
		k.box("paint_matte", Color(0.12, 0.04, 0.015), Vector3(h.x - 0.4, h.y - 0.45, sz * (h.z + o + 0.002)), Vector3(0.03, 0.6, 0.002))
	for sx: float in [-1.0, 1.0]:                          # end rails
		for sy: float in [-1.0, 1.0]:
			k.box("paint_matte", paint, Vector3(sx * (h.x + o * 0.5), sy * (h.y - 0.09), 0), Vector3(0.03, 0.18, CONTAINER.z - 0.32))
	# The door end (+x): two leaves with a seam, hinges, two locking bars a leaf with guides, cam keepers and handles.
	var dx := h.x + o
	k.box("rubber", Color(0.01, 0.01, 0.01), Vector3(dx + 0.002, 0, 0), Vector3(0.004, CONTAINER.y - 0.36, 0.02))
	for leaf: float in [-1.0, 1.0]:
		for hy: float in [-0.85, -0.3, 0.3, 0.85]:          # hinges at the outer edge
			k.box("metal_dark", paint.darkened(0.3), Vector3(dx + 0.02, hy, leaf * (h.z - 0.2)), Vector3(0.04, 0.12, 0.08))
		for bar: float in [0.28, 0.72]:
			var z := leaf * (h.z - 0.14) * bar
			var bx := dx + 0.045
			k.cyl("metal", Color(0.3, 0.3, 0.29), Vector3(bx, -h.y + 0.2, z), Vector3(bx, h.y - 0.2, z), 0.017, -1.0, 8)
			for gy: float in [-0.9, 0.0, 0.9]:              # guides
				k.box("metal_dark", paint.darkened(0.2), Vector3(bx - 0.015, gy, z), Vector3(0.04, 0.05, 0.06))
			for cy: float in [-1.0, 1.0]:                   # cams and keepers
				k.box("metal_dark", Color(0.08, 0.08, 0.08), Vector3(bx, cy * (h.y - 0.18), z + 0.03), Vector3(0.05, 0.06, 0.1))
			var handle := Vector3(bx + 0.03, -0.35, z)       # handle folded down beside the bar, its retainer
			k.box("metal", Color(0.3, 0.3, 0.29), handle + Vector3(0, -0.2, -leaf * 0.06), Vector3(0.025, 0.45, 0.03))
			k.box("metal_dark", Color(0.08, 0.08, 0.08), handle + Vector3(-0.01, -0.45, -leaf * 0.06), Vector3(0.03, 0.06, 0.08))
		k.box("paint_matte", Color(0.75, 0.75, 0.72), Vector3(dx + 0.003, 0.55, leaf * 0.55), Vector3(0.002, 0.14, 0.3))   # plates
	k.box("metal", Color(0.55, 0.52, 0.4), Vector3(dx + 0.003, 0.2, -0.55), Vector3(0.002, 0.1, 0.16))                        # CSC plate
