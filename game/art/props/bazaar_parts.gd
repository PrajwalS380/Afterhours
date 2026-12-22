class_name BazaarParts
extends RefCounted
## Market Square as a bazaar (D-1572), part by part: rows of stalls for cloth, steel, flowers and snacks under sagging
## tarpaulins, and the square's old banyan on its stone platform, bells and lamps in its niches. They stand over plain
## collision boxes (HarbourMap._bazaar). Front = +z (the customers' side), origin on the ground in the middle.

const STALLS := ["bz_cloth", "bz_steel", "bz_flower", "bz_snack"]
const IDS := ["bz_cloth", "bz_steel", "bz_flower", "bz_snack", "banyan"]
const COUNTER := [[Vector3(0, 0.45, 0), Vector3(2.8, 0.9, 1.1)]]
const BODIES := {"bz_cloth": COUNTER, "bz_steel": COUNTER, "bz_flower": COUNTER, "bz_snack": COUNTER,
	"banyan": [[Vector3(0, 0.35, 0), Vector3(5.6, 0.7, 5.6)], [Vector3(0, 2.6, 0), Vector3(1.7, 4.0, 1.7)]]}
const POLE := Color(0.3, 0.2, 0.09)
const WOOD := Color(0.17, 0.1, 0.05)
const STEEL := Color(0.62, 0.63, 0.65)
const LEAF := Color(0.045, 0.1, 0.03)
const BARK := Color(0.17, 0.13, 0.1)
const STONE := Color(0.36, 0.34, 0.3)
const DYES := [Color(0.62, 0.32, 0.03), Color(0.03, 0.22, 0.34), Color(0.42, 0.05, 0.22), Color(0.05, 0.3, 0.14), Color(0.55, 0.45, 0.08), Color(0.22, 0.1, 0.38), Color(0.6, 0.55, 0.45)]


static func build(k: PartKit, id: String) -> void:
	match id:
		"bz_cloth":
			_stall(k, DYES[1], DYES[6])
			_cloth(k)
		"bz_steel":
			_stall(k, Color(0.1, 0.12, 0.14), Color(0.1, 0.12, 0.14))
			_steel(k)
		"bz_flower":
			_stall(k, DYES[4], DYES[6])
			_flowers(k)
		"bz_snack":
			_stall(k, DYES[3], DYES[6])
			_snacks(k)
		"banyan":
			_banyan(k)


static func _stall(k: PartKit, a: Color, b: Color) -> void:
	k.box("wood", WOOD, Vector3(0, 0.88, 0), Vector3(2.84, 0.05, 1.14))
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			k.box("wood", WOOD.darkened(0.2), Vector3(sx * 1.34, 0.43, sz * 0.5), Vector3(0.06, 0.86, 0.06))
			k.cyl("wood", POLE, Vector3(sx * 1.6, 0, sz * 0.95), Vector3(sx * 1.6, 2.36 if sz > 0.0 else 2.7, sz * 0.95), 0.03, 0.025, 7)
	for sz: float in [-1.0, 1.0]:
		k.cyl("wood", POLE, Vector3(-1.7, 2.34 if sz > 0.0 else 2.68, sz * 0.95), Vector3(1.7, 2.34 if sz > 0.0 else 2.68, sz * 0.95), 0.022, -1.0, 6)
	# a gathered cloth round the counter
	var lo := []
	var hi := []
	for i in 45:
		var x := (i / 44.0 - 0.5) * 2.84
		lo.append(Vector3(x, 0.1, 0.585 + 0.022 * sin(i * 1.7)))
		hi.append(Vector3(x, 0.9, 0.575 + 0.008 * sin(i * 1.7)))
	k.grid("fabric", b.darkened(0.25), [lo, hi], false)
	# the tarpaulin: striped, sagging between the poles, hanging a hand below the front bar
	for s in 8:
		var rows := []
		for v in 6:
			var t := v / 5.0
			var row := []
			for u in 3:
				var x := (float(s) + u * 0.5) / 8.0 * 3.6 - 1.8
				var sag := 0.13 * sin(t * PI) * (0.6 + 0.4 * cos(x * 1.7))
				row.append(Vector3(x, lerpf(2.74, 2.4, t) - sag, lerpf(-1.1, 1.12, t)))
			rows.append(row)
		var hem := []
		for p: Vector3 in rows[-1]:
			hem.append(p + Vector3(0, -0.17 - 0.03 * sin(p.x * 9.0), 0.02))
		rows.append(hem)
		k.grid("fabric", a if s % 2 == 0 else b, rows, false)
		k.grid("fabric", (a if s % 2 == 0 else b).darkened(0.35), rows, false, true)
	k.custom_mats["bulb"] = FixtureParts._glow("bazaar_bulb", Color(1.0, 0.78, 0.45), 4.0)
	for x: float in [-0.8, 0.8]:
		k.cyl("rubber", Color(0.02, 0.02, 0.02), Vector3(x, 2.36, 0.4), Vector3(x, 2.02, 0.4), 0.006, -1.0, 4)
		k.blob("bulb", Color.WHITE, Vector3(x, 1.98, 0.4), Vector3(0.04, 0.05, 0.04), Basis.IDENTITY, 1.0, 8, 6)


static func _cloth(k: PartKit) -> void:
	for ix in 7:                                                 # folded lengths, stacked by colour
		for iy in 5 - ix % 2:
			var c: Color = DYES[(ix * 3 + iy) % DYES.size()]
			k.box("fabric", c, Vector3((ix - 3) * 0.38, 0.94 + iy * 0.07, 0.12 + 0.02 * sin(ix * 5.0 + iy * 3.0)), Vector3(0.34, 0.062, 0.46))
	for i in 6:                                                  # saris hung along the back
		var c: Color = DYES[(i * 2 + 1) % DYES.size()]
		var top := []
		var low := []
		for u in 9:
			var x := -1.5 + i * 0.5 + u / 8.0 * 0.46
			top.append(Vector3(x, 2.62, -0.93 + 0.015 * sin(u * 2.4)))
			low.append(Vector3(x, 1.02 - 0.05 * (i % 3), -0.9 + 0.05 * sin(u * 2.4 + i)))
		k.grid("fabric", c, [low, top], false)
		k.grid("fabric", c.darkened(0.2), [low, top], false, true)
		k.box("fabric", Color(0.6, 0.45, 0.12), Vector3(-1.27 + i * 0.5, 1.12, -0.86), Vector3(0.45, 0.035, 0.012))   # gold border


static func _steel(k: PartKit) -> void:
	for i in 6:                                                  # water pots and tins in rows
		var x := (i - 2.5) * 0.44
		var r := 0.15 + 0.03 * (i % 3)
		k.lathe("chrome", STEEL, Vector3(x, 0.905, -0.22), Vector3.UP, PackedVector2Array([Vector2(r * 0.6, 0.0), Vector2(r, r * 0.8), Vector2(r * 0.95, r * 1.3), Vector2(r * 0.5, r * 1.8), Vector2(r * 0.62, r * 2.05), Vector2(r * 0.5, r * 2.05)]), 14)
		k.lathe("chrome", STEEL, Vector3(x, 0.905, 0.22), Vector3.UP, PackedVector2Array([Vector2(0.12, 0.0), Vector2(0.13, 0.14 + 0.05 * (i % 2)), Vector2(0.135, 0.15 + 0.05 * (i % 2)), Vector2(0.0, 0.17 + 0.05 * (i % 2))]), 12)
	for i in 7:                                                  # plates on edge, ladles and pans hanging
		k.lathe("chrome", STEEL.darkened(0.1), Vector3((i - 3) * 0.42, 1.95 + 0.05 * (i % 2), -0.9), Vector3(0, 0.1, 1).normalized(), PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.15, 0.0), Vector2(0.18, 0.025), Vector2(0.185, 0.02)]), 14)
		k.cyl("chrome", STEEL, Vector3((i - 3) * 0.4, 2.3, 0.93), Vector3((i - 3) * 0.4, 1.98, 0.93), 0.007, -1.0, 4)
		k.blob("chrome", STEEL, Vector3((i - 3) * 0.4, 1.96, 0.94), Vector3(0.05, 0.05, 0.025), Basis.IDENTITY, 1.0, 8, 5)


static func _flowers(k: PartKit) -> void:
	var blooms := [Color(0.75, 0.3, 0.01), Color(0.78, 0.55, 0.03), Color(0.75, 0.72, 0.62)]
	for i in 5:                                                  # heaps in flat baskets
		var x := (i - 2) * 0.54
		k.lathe("wood", Color(0.33, 0.21, 0.08), Vector3(x, 0.905, 0.1), Vector3.UP, PackedVector2Array([Vector2(0.18, 0.0), Vector2(0.25, 0.1), Vector2(0.26, 0.1), Vector2(0.22, 0.08)]), 14)
		for j in 14:
			var a := j * 2.4
			var r := 0.22 * sqrt(j / 14.0)
			k.blob("fabric", (blooms[i % 3] as Color).lightened(0.08 * (j % 3)), Vector3(x + cos(a) * r, 1.0 + 0.11 * (1.0 - r / 0.22), 0.1 + sin(a) * r), Vector3(0.056, 0.042, 0.056), Basis.IDENTITY, 1.0, 5, 3)
	for i in 13:                                                 # garlands: loops of marigolds from the front bar
		var x := (i - 6) * 0.24
		var n := 11
		var drop := 0.55 + 0.12 * (i % 3)
		for j in n:
			var t := j / float(n - 1) * 2.0 - 1.0
			k.blob("fabric", (blooms[(i + (j / 4)) % 3 if i % 4 == 0 else i % 2] as Color), Vector3(x + t * 0.085, 2.3 - drop * (1.0 - t * t), 0.93), Vector3(0.04, 0.042, 0.04), Basis.IDENTITY, 1.0, 5, 3)


static func _snacks(k: PartKit) -> void:
	k.lathe("cast", Color(0.03, 0.03, 0.03), Vector3(-0.8, 0.96, 0.05), Vector3.UP, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.2, 0.03), Vector2(0.33, 0.14), Vector2(0.35, 0.15), Vector2(0.31, 0.13), Vector2(0.0, 0.05)]), 18)
	k.cyl("metal_dark", Color(0.08, 0.08, 0.08), Vector3(-0.8, 0.9, 0.05), Vector3(-0.8, 0.97, 0.05), 0.2, -1.0, 12)
	for j in 14:                                                 # golden fritters draining on a tray
		k.blob("fabric", Color(0.42, 0.2, 0.04).lightened(0.05 * (j % 3)), Vector3(-0.22 + (j % 5) * 0.09, 0.96 + 0.05 * (j / 10), -0.1 + (j / 5) * 0.1), Vector3(0.045, 0.03, 0.04), Basis.IDENTITY, 0.8, 7, 5)
	k.box("metal", STEEL.darkened(0.3), Vector3(-0.04, 0.915, 0.02), Vector3(0.56, 0.02, 0.44))
	for i in 5:                                                  # glass jars with tin lids
		var x := 0.42 + i * 0.2
		k.cyl("plastic_gloss", [Color(0.5, 0.33, 0.06), Color(0.12, 0.3, 0.08), Color(0.55, 0.5, 0.38), Color(0.4, 0.16, 0.03), Color(0.5, 0.42, 0.1)][i], Vector3(x, 0.91, -0.18), Vector3(x, 1.12, -0.18), 0.08, -1.0, 12)
		k.cyl("chrome", STEEL, Vector3(x, 1.12, -0.18), Vector3(x, 1.15, -0.18), 0.083, -1.0, 12)
		k.cyl("fabric", Color(0.6, 0.55, 0.42), Vector3(x, 0.93, 0.25), Vector3(x, 1.08, 0.25), 0.005, 0.05, 8)   # paper cones
	k.push(Transform3D(Basis.IDENTITY, Vector3(0, 2.28, 1.16)))
	FixtureParts.write(k, "paint", Color(0.85, 0.8, 0.6), "GARAM BHAJIYA", Vector3(-1.17, 0, 0.004), 0.03, 1.2)
	k.pop()


## Paper lanterns on a cord `l` m long on x, sagging in the middle: pleated barrels in four colours lit from inside,
## with wooden caps and tassels.
static func lantern_string(k: PartKit, l: float) -> void:
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.vertex_color_use_as_albedo = true
	glow.albedo_color = Color(0.72, 0.72, 0.72)
	k.custom_mats["paper"] = glow
	var hues := [Color(0.95, 0.34, 0.08), Color(0.95, 0.62, 0.14), Color(0.85, 0.16, 0.36), Color(0.2, 0.6, 0.55)]
	var cord := PackedVector3Array()
	for i in 17:
		var t := i / 8.0 - 1.0
		cord.append(Vector3(t * l * 0.5, -0.55 * (1.0 - t * t), 0))
	k.tube("fabric", Color(0.03, 0.03, 0.03), cord, 0.008, 4)
	for i in 11:
		var t := (i + 0.5) / 11.0 * 2.0 - 1.0
		var top := Vector3(t * l * 0.5, -0.55 * (1.0 - t * t) - 0.1, 0)
		var r := 0.17 if i % 2 == 0 else 0.13
		var h := 0.36 if i % 2 == 0 else 0.44
		var prof := PackedVector2Array()
		for j in 13:                                     # pleats
			var v := j / 12.0
			prof.append(Vector2(r * (0.55 + 0.45 * sin(v * PI)) + (0.007 if j % 2 == 0 else -0.004), v * h))
		k.lathe("paper", hues[i % 4], top, Vector3.DOWN, prof, 12)
		k.cyl("fabric", Color(0.08, 0.04, 0.02), top + Vector3(0, 0.025, 0), top - Vector3(0, 0.01, 0), r * 0.58, -1.0, 10)
		k.cyl("fabric", Color(0.08, 0.04, 0.02), top - Vector3(0, h - 0.01, 0), top - Vector3(0, h + 0.025, 0), r * 0.58, -1.0, 10)
		k.cyl("fabric", Color(0.03, 0.03, 0.03), top + Vector3(0, 0.1, 0), top, 0.005, -1.0, 3)
		k.cyl("fabric", hues[i % 4].darkened(0.4), top - Vector3(0, h + 0.02, 0), top - Vector3(0, h + 0.2, 0), 0.012, 0.022, 6)


## The banyan: a stone platform to sit on, a trunk of fused roots, hanging roots, heavy limbs and a wide dark crown.
static func _banyan(k: PartKit) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 88
	k.box("plaster", STONE, Vector3(0, 0.32, 0), Vector3(5.6, 0.64, 5.6))
	k.box("plaster", STONE.lightened(0.12), Vector3(0, 0.67, 0), Vector3(5.8, 0.07, 5.8))
	for side in 4:
		var b := Basis(Vector3.UP, side * PI * 0.5)
		for i in 7:                                              # block joints and small lamp niches
			k.box("plaster", STONE.darkened(0.45), b * Vector3((i - 3) * 0.8, 0.32, 2.802), Vector3(0.012 if side % 2 == 0 else 0.004, 0.6, 0.004 if side % 2 == 0 else 0.012))
	k.blob("fabric", Color(0.09, 0.07, 0.045), Vector3(0, 0.7, 0), Vector3(1.7, 0.16, 1.7), Basis.IDENTITY, 0.9, 16, 5)
	for i in 11:                                                 # the trunk: many stems grown together
		var a := i * TAU / 11.0 + rng.randf_range(-0.15, 0.15)
		var d := Vector3(cos(a), 0, sin(a))
		k.tube("wood", BARK.lightened(rng.randf_range(0.0, 0.08)), PackedVector3Array([d * 1.15 + Vector3(0, 0.66, 0), d * 0.72 + Vector3(0, 1.2, 0), d * 0.5 + Vector3(0, 2.4, 0), d * 0.55 + Vector3(0, 3.6, 0), d * 0.95 + Vector3(0, 4.7, 0)]), 0.3, 8)
	k.cyl("wood", BARK.darkened(0.2), Vector3(0, 0.7, 0), Vector3(0, 4.4, 0), 0.6, 0.55, 10)
	var tufts: Array[Vector3] = []
	for i in 9:
		var a := i * TAU / 9.0 + rng.randf_range(-0.2, 0.2)
		var d := Vector3(cos(a), 0, sin(a))
		var reach := rng.randf_range(4.2, 6.4)
		var up := rng.randf_range(6.2, 8.4)
		var path := PackedVector3Array([d * 0.6 + Vector3(0, 4.0, 0), d * reach * 0.4 + Vector3(0, up * 0.78, 0), d * reach * 0.75 + Vector3(0, up * 0.94, 0), d * reach + Vector3(0, up, 0)])
		k.tube("wood", BARK, path, 0.2, 7)
		tufts.append_array([path[1] + Vector3(0, 1.6, 0), path[2] + Vector3(0, 0.9, 0), path[3], path[3] + Vector3(-d.z, 0.1, d.x) * 1.9])
		for j in 4:                                              # roots let down from the limb
			var p := path[1].lerp(path[3], rng.randf())
			k.tube("wood", BARK.lightened(0.1), PackedVector3Array([p, p + Vector3(rng.randf_range(-0.1, 0.1), -1.2, 0.05), p + Vector3(0, -rng.randf_range(1.8, 3.2), 0)]), 0.022, 4)
	tufts.append_array([Vector3(0, 9.0, 0), Vector3(2.2, 9.3, 1.0), Vector3(-1.9, 9.2, -1.5), Vector3(0.6, 9.4, -2.4), Vector3(-1.2, 9.3, 2.3)])
	for t in tufts:
		k.blob("fabric", LEAF.darkened(0.45), t, Vector3(1.75, 1.05, 1.75), Basis.IDENTITY, 0.9, 8, 5)     # the dark inside of the crown
		for i in 110:                                            # leaves over it, each its own small face
			var n := Vector3(rng.randfn(), rng.randfn() * 0.8, rng.randfn()).normalized()
			var p := t + n * Vector3(2.2, 1.45, 2.2) * rng.randf_range(0.7, 1.15)
			var u := n.cross(Vector3(rng.randf(), rng.randf(), rng.randf() + 0.1)).normalized() * rng.randf_range(0.2, 0.36)
			var v := n.cross(u).normalized() * u.length() * 0.62
			var c := LEAF.lightened(rng.randf_range(0.0, 0.14)) if n.y > -0.2 else LEAF.darkened(0.3)
			var face := PackedVector3Array([p - u, p + v, p + u + n * -0.05, p - v])
			k.fan("fabric", c, face, p - n)
			k.fan("fabric", c.darkened(0.25), face, p + n)
	k.custom_mats["bulb"] = FixtureParts._glow("bazaar_bulb", Color(1.0, 0.78, 0.45), 4.0)
	for i in 26:                                                 # a string of bulbs wound round the trunk
		var a := i * 0.62
		k.blob("bulb", Color.WHITE, Vector3(cos(a) * 0.98, 1.3 + i * 0.1, sin(a) * 0.98), Vector3(0.035, 0.035, 0.035), Basis.IDENTITY, 1.0, 6, 4)
