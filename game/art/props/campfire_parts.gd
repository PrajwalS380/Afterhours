class_name CampfireParts
extends RefCounted
## A beach campfire, part by part (D-1274), for the bonfire date spot:
##   • a ring of eleven beach stones, each its own lumpy shape and shade, the inner faces sooted;
##   • scorched sand inside the ring, a bed of grey-white ash, and a heap of charcoal glowing through its cracks;
##   • six split logs leaning together in a teepee, bark on the outside, pale split faces, the feet burnt to char
##     that glows in a crazed pattern, cut end grain at the tops; two logs across the base and some kindling;
##   • flames as soft tongues that turn to face you, licks tearing off at the top, and a faint smoke column;
##   • driftwood seat logs: sea-bleached grey, grooved along the grain, a sawn end with rings, branch stubs, cracks.
## Looks only: the fire's footprint and the seats are the date spot's own (DateSpots._bonfire).
## Origin of the fire: the centre of the ring at sand level. Colours are linear (as the finish shader reads them).

const STONE_R := 0.74                  ## m: the ring's radius to the stones' centres
const BARK := Color(0.07, 0.045, 0.028)
const SPLIT := Color(0.14, 0.085, 0.045)  ## the inside of a split log, darkened by smoke
const CHAR := Color(0.05, 0.045, 0.04)
const GRAIN := Color(0.2, 0.13, 0.07)
const DRIFT := Color(0.04, 0.035, 0.029)  ## sea-bleached driftwood


static func _ember_mat() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://game/art/shaders/campfire_ember.gdshader")
	return m


## Stones, ground, ash, charcoal and logs into `k` (fire centre at k's origin).
static func build_fire(k: PartKit) -> void:
	k.custom_mats["ember"] = _ember_mat()
	var rng := RandomNumberGenerator.new()
	rng.seed = 2741
	# The ground: scorched sand, then ash (two thin discs, the ash a little raised and lumpy at its edge).
	k.cyl("paint_matte", Color(0.05, 0.042, 0.035), Vector3(0, -0.01, 0), Vector3(0, 0.004, 0), 0.98, -1.0, 28)
	k.lathe("raw", Color(0.09, 0.087, 0.083), Vector3.ZERO, Vector3.UP,
		PackedVector2Array([Vector2(0.56, 0.0), Vector2(0.5, 0.018), Vector2(0.3, 0.03), Vector2(0.0, 0.034)]), 22)
	# The stones.
	for i in 11:
		var a := TAU * i / 11.0 + rng.randf_range(-0.08, 0.08)
		var r := STONE_R + rng.randf_range(-0.04, 0.05)
		var half := Vector3(rng.randf_range(0.12, 0.17), rng.randf_range(0.07, 0.11), rng.randf_range(0.1, 0.13))
		var shade := rng.randf_range(0.025, 0.05)
		var col := Color(shade, shade * 0.97, shade * 0.92) if i % 3 != 1 else Color(shade * 1.1, shade * 0.95, shade * 0.78)
		_rock(k, Vector3(cos(a) * r, half.y * 0.7, sin(a) * r), half, Basis(Vector3.UP, -a + rng.randf_range(-0.4, 0.4)), rng.randi(), col)
	# Charcoal heaped in the middle, hottest at the heart.
	for i in 46:
		var rr := sqrt(rng.randf()) * 0.36
		var aa := rng.randf() * TAU
		var heat := clampf(1.0 - rr / 0.4 + rng.randf_range(-0.2, 0.2), 0.15, 1.0)
		var sz := rng.randf_range(0.025, 0.055)
		k.blob("ember", Color(CHAR.r, CHAR.g, CHAR.b, heat), Vector3(cos(aa) * rr, 0.03 + sz * 0.5 + (0.36 - rr) * 0.12, sin(aa) * rr),
			Vector3(sz, sz * 0.6, sz * rng.randf_range(0.7, 1.3)), Basis(Vector3.UP, rng.randf() * TAU), 0.4, 7, 4)
	# Two logs across the base, burnt through in the middle.
	for j in 2:
		var yaw := 0.5 + j * 1.75
		var dir := Vector3(cos(yaw), 0, sin(yaw))
		_log(k, -dir * 0.48 + Vector3(0, 0.06, 0), dir * 0.48 + Vector3(0, 0.07 + j * 0.05, 0), 0.06, rng, 0.35, 0.65)
	# The teepee: six split logs leaning in to a point a little off-centre.
	var apex := Vector3(0.03, 0.64, -0.02)
	for i in 6:
		var a := TAU * i / 6.0 + rng.randf_range(-0.15, 0.15)
		var foot := Vector3(cos(a), 0, sin(a)) * rng.randf_range(0.36, 0.44) + Vector3(0, 0.02, 0)
		var top := apex + (apex - foot).normalized() * rng.randf_range(0.04, 0.12) + Vector3(cos(a), 0, sin(a)) * 0.03
		_log(k, foot, top, rng.randf_range(0.045, 0.065), rng, 0.0, rng.randf_range(0.4, 0.55))
	# Kindling: thin split sticks pushed in under the teepee, mostly burnt.
	for i in 9:
		var a := rng.randf() * TAU
		var foot := Vector3(cos(a), 0, sin(a)) * rng.randf_range(0.18, 0.3) + Vector3(0, 0.03, 0)
		var top := Vector3(cos(a), 0, sin(a)) * 0.05 + Vector3(0, rng.randf_range(0.25, 0.4), 0)
		var heat := rng.randf_range(0.4, 0.9)
		k.box("ember", Color(CHAR.r, CHAR.g, CHAR.b, heat), (foot + top) * 0.5, Vector3(0.018, (top - foot).length(), 0.012),
			_along(top - foot, a))


## A lumpy stone: a rounded block whose surface is pushed in and out by a few smooth bumps.
static func _rock(k: PartKit, c: Vector3, half: Vector3, basis: Basis, seed: int, col: Color) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = seed
	var bumps := []
	for i in 5:
		bumps.append([Vector3(r.randf_range(-1, 1), r.randf_range(-0.4, 1), r.randf_range(-1, 1)).normalized(), r.randf_range(-0.16, 0.2)])
	var rows := []
	var seg_u := 12
	var seg_v := 7
	for j in seg_v + 1:
		var v := -PI / 2.0 + PI * j / seg_v
		var row := []
		for i in seg_u:
			var u := TAU * i / seg_u
			var dir := Vector3(cos(v) * cos(u), sin(v), cos(v) * sin(u))
			var s := 1.0
			for b in bumps:
				s += float(b[1]) * maxf(0.0, (b[0] as Vector3).dot(dir)) ** 2
			var p := Vector3(PartKit._sp(dir.x, 0.6), PartKit._sp(dir.y, 0.6), PartKit._sp(dir.z, 0.6)) * half * s
			if p.y < -half.y * 0.6:
				p.y = -half.y * 0.6                   # flat underneath, bedded in the sand
			row.append(c + basis * p)
		rows.append(row)
	k.grid("raw", col, rows, true, false, func(p: Vector3) -> Vector3: return p - c)


## A basis whose Y runs along `d` (for a stick from foot to top).
static func _along(d: Vector3, twist: float) -> Basis:
	var y := d.normalized()
	var x := y.cross(Vector3(sin(twist), 0.0, cos(twist))).normalized()
	if x.length() < 0.1:
		x = Vector3.RIGHT
	var z := x.cross(y).normalized()
	return Basis(x, y, z)


## A split log from `a` to `b`: a half-round of bark with a flat split face, char from `a` along `char_to` of its
## length (glowing, hottest at `a`), end grain at `b`. `burn_mid` > 0 burns the middle instead (a log across the base).
static func _log(k: PartKit, a: Vector3, b: Vector3, radius: float, rng: RandomNumberGenerator, burn_mid: float, char_to: float) -> void:
	var d := b - a
	var length := d.length()
	var basis := _along(d, rng.randf() * TAU)
	k.push(Transform3D(basis, a))
	var stations := 7
	var rows_bark := []
	var bark_rows := []
	for s in stations + 1:
		var t := float(s) / stations
		var row := []
		for i in 11:
			# Half-round: the arc of bark, then the split face as a flat chord (bark side +Z).
			var u := PI * i / 10.0
			var bump := 1.0 + 0.06 * sin(u * 7.0 + t * 9.0 + rng.randf() * 0.3) + 0.04 * sin(t * 23.0)
			row.append(Vector3(cos(u) * radius * bump, t * length, sin(u) * radius * bump * 0.95))
		rows_bark.append(row)
	# Colour along the length: char bands are their own pieces (ember), the rest bark.
	var cut0 := int(round(char_to * stations)) if burn_mid <= 0.0 else int(round(burn_mid * stations))
	var cut1 := stations if burn_mid <= 0.0 else int(round(char_to * stations))
	if burn_mid <= 0.0:
		_strip(k, "ember", Color(CHAR.r, CHAR.g, CHAR.b, 0.8), rows_bark.slice(0, cut0 + 1))
		_strip(k, "wood", BARK, rows_bark.slice(cut0, stations + 1))
	else:
		_strip(k, "wood", BARK, rows_bark.slice(0, cut0 + 1))
		_strip(k, "ember", Color(CHAR.r, CHAR.g, CHAR.b, 0.7), rows_bark.slice(cut0, cut1 + 1))
		_strip(k, "wood", BARK, rows_bark.slice(cut1, stations + 1))
	# The split face: a flat strip along the chord (z = 0), pale wood, charred where the bark is.
	var face_lo := 0.0 if burn_mid > 0.0 else char_to * length
	var w := radius * 0.98
	if burn_mid <= 0.0:
		k.box("ember", Color(CHAR.r, CHAR.g, CHAR.b, 0.6), Vector3(0, face_lo * 0.5, -0.002), Vector3(w * 2.0, face_lo, 0.004))
		k.box("wood", SPLIT, Vector3(0, (face_lo + length) * 0.5, -0.002), Vector3(w * 2.0, length - face_lo, 0.004))
	else:
		k.box("wood", SPLIT, Vector3(0, length * 0.5, -0.002), Vector3(w * 2.0, length, 0.004))
	# End grain at the top: a pale half-disc with a darker heart; the foot closed in char.
	var top_row := PackedVector3Array()
	var heart := PackedVector3Array()
	for p: Vector3 in rows_bark[stations]:
		top_row.append(p + Vector3(0, 0.002, 0))
		heart.append(Vector3(p.x * 0.3, length + 0.004, p.z * 0.3 + radius * 0.12))
	k.fan("wood", GRAIN, top_row, Vector3(0, length * 0.5, radius * 0.3))
	k.fan("wood", GRAIN.darkened(0.35), heart, Vector3(0, length * 0.5, radius * 0.3))
	k.fan("ember" if burn_mid <= 0.0 else "wood", Color(CHAR.r, CHAR.g, CHAR.b, 0.9) if burn_mid <= 0.0 else GRAIN,
		PackedVector3Array(rows_bark[0]), Vector3(0, length * 0.5, radius * 0.3))
	k.pop()


## A run of rows as one open surface (the half-round's bark), facing out.
static func _strip(k: PartKit, bucket: String, col: Color, rows: Array) -> void:
	if rows.size() < 2:
		return
	k.grid(bucket, col, rows, false, false, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z))


## A driftwood seat log along X, centred at `c`: bent a little, grooved along the grain, one end sawn (rings), the
## other worn to a rounded point; two branch stubs and a couple of long cracks.
static func driftwood(k: PartKit, c: Vector3, length: float, radius: float, seed: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var stations := 14
	var rows := []
	var grooves := rng.randf_range(0.0, TAU)
	for s in stations + 1:
		var t := float(s) / stations
		var x := (t - 0.5) * length
		var taper := 1.0 if t < 0.8 else lerpf(1.0, 0.55, smoothstep(0.8, 1.0, t))
		var bow := Vector3(0, sin(t * PI) * 0.03, sin(t * PI * 1.3) * 0.04)
		var row := []
		for i in 28:
			var u := TAU * i / 28.0
			var rr := radius * (1.0 + 0.04 * (1.0 - t)) * taper * (1.0 + 0.06 * pow(absf(sin(u * 4.5 + grooves)), 0.4) - 0.05 * pow(absf(sin(u * 11.0 + t * 3.0)), 6.0))
			row.append(c + Vector3(x, 0, 0) + bow + Vector3(0, sin(u) * rr, cos(u) * rr))
		rows.append(row)
	# Lengthwise strips, each its own shade: pale weathered ridges, dark open grain between them.
	var out_of := func(q: Vector3) -> Vector3: return Vector3(0.0, q.y - c.y, q.z - c.z)
	var shade := RandomNumberGenerator.new()
	shade.seed = seed + 1
	for i in 28:
		var strip := []
		for row: Array in rows:
			strip.append([row[i], row[(i + 1) % 28]])
		var ridge := pow(absf(sin(TAU * (i + 0.5) / 28.0 * 4.5 + grooves)), 0.4)
		var f := 0.55 + 0.75 * ridge + shade.randf_range(-0.15, 0.15)
		k.grid("raw", Color(DRIFT.r * f, DRIFT.g * f, DRIFT.b * f), strip, false, false, out_of)
	# The sawn end: pale end grain with rings and a dark heart.
	var end_c: Vector3 = PartKit._centre(rows[0])
	k.cyl("raw", DRIFT.lightened(0.12), end_c, end_c - Vector3(0.004, 0, 0), radius * 1.02, -1.0, 14)
	for ring_r in [0.75, 0.5, 0.28]:
		k.cyl("raw", DRIFT.darkened(0.25), end_c - Vector3(0.004, 0, 0), end_c - Vector3(0.006, 0, 0), radius * ring_r, -1.0, 12, false)
		k.cyl("raw", DRIFT.lightened(0.1), end_c - Vector3(0.0055, 0, 0), end_c - Vector3(0.0065, 0, 0), radius * ring_r - 0.012, -1.0, 12, false)
	# The worn end: closed off in a rounded point.
	var tip: Vector3 = PartKit._centre(rows[stations])
	var tip_r := ((rows[stations][0] as Vector3) - tip).length()
	k.lathe("raw", DRIFT.darkened(0.1), tip, Vector3.RIGHT, PackedVector2Array([Vector2(tip_r, 0.0), Vector2(tip_r * 0.8, 0.04),
		Vector2(tip_r * 0.4, 0.075), Vector2(0.0, 0.085)]), 14)
	# Branch stubs, sea-worn to rounded knobs.
	for j in 2:
		var t := 0.3 + j * 0.35
		var u := rng.randf_range(0.6, 2.4) * (1.0 if j == 0 else -1.0)
		var base := c + Vector3((t - 0.5) * length, 0, 0) + Vector3(0, sin(u), cos(u)) * radius * 0.9
		var out := Vector3(rng.randf_range(-0.3, 0.3), sin(u), cos(u)).normalized()
		k.cyl("raw", DRIFT.darkened(0.08), base, base + out * 0.09, radius * 0.28, radius * 0.18, 9)
		k.blob("raw", DRIFT.darkened(0.08), base + out * 0.09, Vector3.ONE * radius * 0.18, Basis.IDENTITY, 0.8, 8, 5)
	# Long cracks along the grain on the top.
	for j in 5:
		var u := PI * 0.5 + rng.randf_range(-0.9, 0.9)
		var x0 := rng.randf_range(-0.4, 0.1) * length
		var l := rng.randf_range(0.25, 0.5) * length
		var p := c + Vector3(x0 + l * 0.5, 0, 0) + Vector3(0, sin(u), cos(u)) * radius * 1.005
		k.box("raw", Color(0.006, 0.005, 0.004), p, Vector3(l, 0.008, 0.01), Basis(Vector3.RIGHT, -(u - PI * 0.5)))


## The flames and smoke over the fire at `at` (their own nodes: they turn to face the camera).
static func flames(root: Node3D, at: Vector3) -> Array:
	var made := []
	var fm := ShaderMaterial.new()
	fm.shader = preload("res://game/art/shaders/campfire_flame.gdshader")
	# [offset, width, height, seed]: one big tongue at the heart, two beside it, small licks up the logs.
	var tongues := [[Vector3(0, 0.05, 0), 0.95, 1.35, 0.1], [Vector3(0.12, 0.04, 0.06), 0.45, 0.8, 0.37],
		[Vector3(-0.13, 0.04, -0.05), 0.45, 0.72, 0.71], [Vector3(0.24, 0.05, -0.12), 0.24, 0.42, 0.53],
		[Vector3(-0.2, 0.05, 0.18), 0.24, 0.38, 0.91], [Vector3(0.05, 0.05, 0.25), 0.22, 0.36, 0.23]]
	for i in tongues.size():
		var tg: Array = tongues[i]
		var q := QuadMesh.new()
		q.size = Vector2(tg[1], tg[2])
		q.center_offset = Vector3(0, float(tg[2]) * 0.5, 0)
		var mi := MeshInstance3D.new()
		mi.name = "Flame%d" % i
		mi.mesh = q
		mi.material_override = fm
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.position = at + (tg[0] as Vector3)
		mi.set_instance_shader_parameter("seed", float(tg[3]))
		root.add_child(mi)
		made.append(mi)
	var sm := ShaderMaterial.new()
	sm.shader = preload("res://game/art/shaders/campfire_smoke.gdshader")
	var sq := QuadMesh.new()
	sq.size = Vector2(1.6, 4.5)
	sq.center_offset = Vector3(0, 2.25, 0)
	var smoke := MeshInstance3D.new()
	smoke.name = "Smoke"
	smoke.mesh = sq
	smoke.material_override = sm
	smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	smoke.position = at + Vector3(0, 0.75, 0)
	smoke.set_instance_shader_parameter("seed", 0.4)
	root.add_child(smoke)
	made.append(smoke)
	return made
