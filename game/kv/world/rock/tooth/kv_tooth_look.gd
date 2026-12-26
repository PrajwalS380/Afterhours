class_name KvToothLook
extends Node3D
## What one sees of the rock of level 25 (K-42): stone on KvTooth's lumps, planks on its wreck, and the things that hands hold:
## pins, ladders, ropes, ribs, a torn rail. It only looks: no body, no rule. KvToothLook.dress(tooth)

const RUNG := 0.30                       ## m between the rungs of a ladder
const PIN := 0.55                        ## m between two pins, left and right in turn

var stone: ShaderMaterial
var planks: ShaderMaterial
var _tooth: KvTooth
var _curtain := MeshInstance3D.new()     ## the wave that strikes now
var _burst: CPUParticles3D
var _voice := AudioStreamPlayer3D.new()
var _wave := -1.0                        ## when the one that was heard last strikes
static var _roar: AudioStreamWAV
static var _roofs := {}


static func dress(t: KvTooth) -> KvToothLook:
	var l := KvToothLook.new()
	l.name = "ToothLook"
	l._tooth = t
	t.add_child(l)
	l._skin()
	l._irons()
	l._on_board()
	l._waves()
	return l


func _skin() -> void:
	stone = KvRockLook.stone()
	stone.set_shader_parameter("cave", 0.45)            # people have to find their way in there,
	stone.set_shader_parameter("sparkle", 1.0)          # and to see who climbs above them
	planks = ShaderMaterial.new()
	planks.shader = preload("res://game/kv/world/rock/tooth/kv_wreck.gdshader")
	planks.set_shader_parameter("grain_tex", KvSurfaces._picture(KvSurfaces.DIR + "grain_stone.webp"))
	planks.set_shader_parameter("sparkle", 1.0)
	KvFog.join(planks)
	for i in KvTooth.LUMPS:
		(_tooth.get_node("tooth_%d" % i) as MeshInstance3D).material_override = stone
	for i in KvTooth.BOULDERS.size():
		(_tooth.get_node("boulder_%d" % i) as MeshInstance3D).material_override = stone
	(_tooth.pieces.piece_ledge.get_node("look") as MeshInstance3D).material_override = stone
	(_tooth.pieces.piece_wreck.get_node("look") as MeshInstance3D).material_override = planks
	(_tooth.pieces.piece_mast.get_node("look") as MeshInstance3D).material_override = planks


func _show(k: KvBuild, on: Node3D, n: String, far := 70.0, skin: Material = KvThings.material()) -> void:
	var m := MeshInstance3D.new()
	m.name = n
	m.mesh = k.mesh(null)
	m.material_override = skin
	m.visibility_range_end = far
	on.add_child(m)


## Iron pins in the stone, wherever one climbs it.
func _irons() -> void:
	var k := KvBuild.new()
	k.uv2 = Vector2(KvBuild.RUST, 0)
	var iron := Color(0.16, 0.085, 0.05, 0.75)
	for c: Dictionary in KvTooth.plan().climbs:
		if c.name not in ["chimney", "pins"]:
			continue
		var out := Vector3(c.out[0], 0, c.out[1])
		var side := out.cross(Vector3.UP)
		var wall := Vector3(c.foot[0], 0, c.foot[2])
		var y: float = c.foot[1] + 0.35
		var i := 0
		while y < c.head[1] + 0.2:
			var p := Vector3(wall.x, y, wall.z) + side * (0.19 if i % 2 else -0.19)
			var bent := 0.03 * sin(i * 2.4)
			k.rod([p - out * 0.25, p + out * 0.21 + Vector3(0, bent, 0), p + out * 0.225 + Vector3(0, 0.06 + bent, 0)], 0.019, iron, 5)
			y += PIN
			i += 1
	_show(k, _tooth, "pins")
	# the leaning mast: wooden pegs right through it, as sailors put them
	k = KvBuild.new()
	k.uv2 = Vector2(KvBuild.WOOD, 0)
	var m := KvTooth.climb("fallen_mast")
	var a := Vector3(m.foot[0], m.foot[1], m.foot[2])
	var b := Vector3(m.head[0], m.head[1], m.head[2])
	var to := Vector3(m.out[0], 0, m.out[1])
	var across := to.cross(Vector3.UP)
	var n := int(a.distance_to(b) / 0.42)
	for i in n:
		var p := a.lerp(b, (i + 0.5) / n) + to * 0.16
		var x := across * (0.20 if i % 2 else -0.20)
		k.rod([p - to * 0.25 + Vector3(0, -0.20, 0), p + x * 0.5, p + x * 1.3], 0.026, Color(0.17, 0.13, 0.09, 0), 5)
	_show(k, _tooth.pieces.piece_mast, "pegs", 70.0, planks)


## Everything on the wreck, in its own metres.
func _on_board() -> void:
	var h: Dictionary = KvTooth.plan().wreck
	var shape := KvWreckShape.new()
	shape._h = h
	shape._half = h.beam * 0.5
	var k := KvBuild.new()
	k.uv2 = Vector2(KvBuild.WOOD, 0)
	var oak := Color(1, 0, 0, 1)             # squared timber, as kv_wreck.gdshader reads it
	var dark := Color(1, 0.6, 0, 1)
	# ribs inside, a beam from each to the other side
	var z := -18.6
	while z < 15.0:
		for s: float in [-1.0, 1.0]:
			var line := []
			for y: float in [0.8, 1.6, 2.4, 3.1, 4.0, 4.9, 5.4]:
				line.append(Vector3(s * (shape.wide(y, z) - KvWreckShape.T - 0.05), y, z))
			k.rod(line, 0.085, dark, 4)
		for y: float in [h.tween, h.deck]:
			if y == h.tween and z < -13.0:
				continue
			var w := shape.wide(y, z) - 0.12
			k.rod([Vector3(-w, y - 0.19, z), Vector3(w, y - 0.19, z)], 0.10, dark, 4)
		z += 1.55
	# outside: keel, and two thick strips along the hull
	k.rod([Vector3(0, 0.0, -20.1), Vector3(0, 0.0, 12.0), Vector3(0, 0.7, 17.0), Vector3(0, 2.4, 19.6), Vector3(0, 6.6, 20.5)], 0.17, dark, 4)
	for y: float in [3.3, 5.2]:
		for s: float in [-1.0, 1.0]:
			var line := []
			for i in 21:
				var at_z := -20.0 + i * 2.0
				line.append(Vector3(s * (shape.wide(y, at_z) + 0.03), y, at_z))
			k.rod(line, 0.075, oak, 4)
	# the rail: posts, and what is left of the board on them
	for s: float in [-1.0, 1.0]:
		var last := Vector3.INF
		for i in 25:
			var at_z := -19.4 + i * 1.5
			var p := Vector3(s * (shape.wide(6.4, at_z) - 0.05), 6.35, at_z)
			var gone := sin(i * 5.3 + s) > 0.55
			var high := 0.18 if gone else 0.62
			k.rod([p, p + Vector3(0, high, 0.05 * sin(i * 3.1))], 0.045, oak, 4)
			var top := p + Vector3(0, high, 0)
			if last != Vector3.INF and not gone:
				k.rod([last, top], 0.05, oak, 4)
			last = Vector3.INF if gone else top
	# the foremast broke off long: splinters; and the spar before the bow
	for i in 5:
		var x := -0.12 + i * 0.06
		k.rod([Vector3(x, h.deck + 4.5, 8.97 + 0.05 * sin(i * 2.0)), Vector3(x * 1.3, h.deck + 4.9 + 0.35 * absf(sin(i * 1.9)), 9.0)], 0.03, oak, 4)
	k.rod([Vector3(0, 6.2, 17.2), Vector3(0, 7.5, 21.5), Vector3(0.1, 8.7, 25.6)], 0.15, oak, 6)
	k.rod([Vector3(-0.6, 6.6, 19.2), Vector3(0, 6.9, 19.6), Vector3(0.6, 6.6, 19.2)], 0.09, dark, 4)
	_ladders(k, h)
	_rigging(k, h, shape)
	_show(k, _tooth.pieces.piece_wreck, "things", 160.0, planks)
	_rags(h, shape)


## What hangs: strips of a sail from the yard and the foremast, weed from the strips along the hull. It weighs down, so it only swings a little.
func _rags(h: Dictionary, shape: KvWreckShape) -> void:
	var k := KvBuild.new()
	var r := RandomNumberGenerator.new()
	r.seed = 88
	k.uv2 = Vector2(KvBuild.CLOTH, 0)
	var up: float = h.deck + 8.85
	for i in 7:
		var x := [-3.1, -2.5, -1.7, 1.6, 2.6, 3.7, 4.9][i] as float
		_strip(k, Vector3(x, up, -9.72), r.randf_range(1.2, 4.4), r.randf_range(0.28, 0.75), Vector3.RIGHT, _own(Color(0.30, 0.275, 0.225).darkened(r.randf() * 0.35)), r)
	for i in 3:
		_strip(k, Vector3(0.05 * i, h.deck + 4.2 - i * 0.5, 9.2 + i * 0.12), r.randf_range(1.6, 2.6), 0.5, Vector3.BACK, _own(Color(0.27, 0.24, 0.195)), r)
	k.uv2 = Vector2(KvBuild.MATT, 0)
	for i in 46:
		var side := 1.0 if i % 3 else -1.0
		var z := r.randf_range(-19.0, 14.0)
		var y := 3.25 if r.randf() < 0.6 else 0.12
		var p := Vector3(side * (shape.wide(y, z) + 0.07) if y > 1.0 else side * r.randf_range(0.0, 0.5), y, z)
		_strip(k, p, r.randf_range(0.5, 1.9) * (1.0 if y > 1.0 else 1.5), r.randf_range(0.05, 0.22), Vector3.BACK, _own(Color(0.030, 0.046, 0.016).lightened(r.randf() * 0.05)), r)
	_show(k, _tooth.pieces.piece_wreck, "rags", 160.0, planks)


## Its own colour, not wood.
static func _own(c: Color) -> Color:
	return Color(c, 0.0)


static func _strip(k: KvBuild, from: Vector3, long: float, wide: float, across: Vector3, c: Color, r: RandomNumberGenerator) -> void:
	var n := maxi(int(long / 0.45), 2)
	var last := []
	var out := across.cross(Vector3.UP)
	var lean := r.randf_range(-0.10, 0.10)
	for i in n + 1:
		var t := float(i) / n
		var w := wide * (1.0 - 0.55 * t) * r.randf_range(0.7, 1.1) * 0.5
		var mid := from + Vector3(0, -long * t, 0) + across * (lean * long * t * t + 0.05 * sin(t * 9.0)) + out * 0.10 * sin(t * 5.0 + long * 7.0) * t
		var row := [mid - across * w, mid + across * w]
		if not last.is_empty():
			for f: float in [1.0, -1.0]:
				k.quad([last[0], last[1], row[1], row[0]], out * f, c)
		last = row


func _ladders(k: KvBuild, h: Dictionary) -> void:
	var to := KvTooth.wreck_at(-1.0).affine_inverse()
	for c: Dictionary in KvTooth.plan().climbs:
		if c.name not in ["hold_ladder", "hatch_ladder", "main_mast"]:
			continue
		var a := to * Vector3(c.foot[0], c.foot[1], c.foot[2])
		var b := to * Vector3(c.head[0], c.head[1], c.head[2])
		var out := (to.basis * Vector3(c.out[0], 0, c.out[1])).normalized()
		var side := out.cross(Vector3.UP).normalized() * (0.27 if c.name == "main_mast" else 0.23)
		a -= out * 0.03
		b -= out * 0.03
		var wood := Color(0.17, 0.13, 0.09, 0)
		if c.name != "main_mast":                      # the mast has pegs, the ladders have sides
			for s: float in [-1.0, 1.0]:
				k.rod([a + side * s, b + side * s + Vector3(0, 0.55, 0)], 0.035, wood, 4)
		var n := int(a.distance_to(b) / RUNG)
		for i in n:
			var p := a.lerp(b, (i + 0.6) / n)
			k.rod([p - side, p + side], 0.021, wood, 5)


## Ropes that hold nothing any more: from the mast to the sides, one torn and hanging, a net of them on the side to the quay.
func _rigging(k: KvBuild, h: Dictionary, shape: KvWreckShape) -> void:
	var tar := Color(0.045, 0.040, 0.034, 0)
	k.uv2 = Vector2(KvBuild.MATT, 0)
	var up := Vector3(0, float(h.deck) + 8.7, -9.25)
	for s: float in [-1.0, 1.0]:
		for i in 4:
			var at_z := -11.6 + i * 1.35
			k.rod(KvBuild.hang(up, Vector3(s * shape.wide(6.4, at_z), 6.5, at_z), 0.25, 6), 0.018, tar, 4)
		for j in 11:                             # steps between them
			var t := 0.12 + j * 0.075
			var line := []
			for i in 4:
				var at_z := -11.6 + i * 1.35
				line.append(up.lerp(Vector3(s * shape.wide(6.4, at_z), 6.5, at_z), 1.0 - t) - Vector3(0, 0.25 * 4.0 * t * (1.0 - t), 0))
			k.rod(line, 0.010, tar, 3)
	k.rod(KvBuild.hang(up, Vector3(0, 6.9, 19.4), 1.6, 12), 0.018, tar, 4)
	k.rod([up, up + Vector3(0.5, -2.0, 1.1), up + Vector3(0.55, -4.6, 1.2), up + Vector3(0.45, -6.9, 1.15)], 0.018, tar, 4)
	for i in 3:                                  # over the side, down to the rocks
		var at_z := -4.0 + i * 5.2
		var p := Vector3(shape.wide(6.4, at_z) + 0.04, 6.4, at_z)
		k.rod([p, p + Vector3(0.06, -2.6, 0.1), p + Vector3(-0.05, -4.4 - i * 0.9, 0.25)], 0.020, tar, 4)


# ---------------------------------------------------------------- water

## The streams that run off it (tooth_water.json): one mesh, UV.x across a stream in metres and its own number, UV.y along it.
static func sheets() -> ArrayMesh:
	var all: Array = JSON.parse_string(FileAccess.get_file_as_string("res://game/kv/world/rock/tooth/tooth_water.json")).streams
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in all.size():
		var s: Array = all[i]
		var ran := 0.0
		var rows := []
		for k in s.size():
			var p := Vector3(s[k][0], s[k][1], s[k][2])
			var a: Array = s[maxi(k - 1, 0)]
			var b: Array = s[mini(k + 1, s.size() - 1)]
			var along := Vector3(b[0] - a[0], b[1] - a[1], b[2] - a[2]).normalized()
			var side := along.cross(Vector3(s[k][3], s[k][4], s[k][5])).normalized()
			if k > 0:
				ran += p.distance_to(rows[-1][0])
				side = side if side.dot(rows[-1][1]) >= 0.0 else -side      # or it would twist
				side = (side + rows[-1][1] * 1.5).normalized()
			# where it turns sharply it draws together: a broad strip would fold over itself
			var bends := Vector3(p.x - a[0], p.y - a[1], p.z - a[2]).normalized().dot(Vector3(b[0] - p.x, b[1] - p.y, b[2] - p.z).normalized()) if k > 0 and k < s.size() - 1 else 1.0
			var wide := lerpf(0.22, 1.0, smoothstep(0.25, 0.95, bends)) * (0.35 + 0.5 * absf(sin(i * 2.7))) * (1.0 + 0.045 * ran)
			if k > 0:
				wide = minf(wide, rows[-1][2] + 0.25 * p.distance_to(rows[-1][0]))
			rows.append([p, side, wide, ran, float(s[k][6]), clampf(s[k][4] * 1.3 - 0.2, 0.0, 1.0), minf(ran / 1.5, 1.0) * minf((s.size() - 1 - k) / 3.0, 1.0)])
		for k in rows.size() - 1:
			for t: Array in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
				var r: Array = rows[k + t[0]]
				var x: float = t[1]
				st.set_color(Color(x, r[4], r[5], r[6]))
				st.set_uv(Vector2(i * 7.3 + (x - 0.5) * 2.0 * r[2], r[3]))
				st.add_vertex(r[0] + r[1] * (x - 0.5) * 2.0 * r[2])
	return st.commit()


## One curtain of water that is thrown up and falls, used again for every wave; its shader does the throwing.
func _waves() -> void:
	const U := 22
	const Q := 12
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for layer in 3:
		for i in U:
			for j in Q:
				for t: Array in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
					st.set_color(Color(layer / 3.0, 0, 0))
					st.set_uv(Vector2(float(i + t[0]) / U * 2.0 - 1.0, float(j + t[1]) / Q))
					st.add_vertex(Vector3.ZERO)
	_curtain.name = "curtain"
	_curtain.mesh = st.commit()
	_curtain.material_override = KvRockLook.water_skin(2)
	_curtain.custom_aabb = AABB(Vector3(-9, -8, -9), Vector3(18, 26, 18))
	_curtain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_curtain.visible = false
	add_child(_curtain)
	_burst = KvRockLook.cloud(80, 1.9, Color(0.80, 1.0, 1.25, 0.42), Vector2(1.2, 4.6))
	_burst.one_shot = true
	_burst.explosiveness = 0.8
	_burst.gravity = Vector3(0, -8.0, 0)
	_burst.initial_velocity_min = 4.0
	_burst.initial_velocity_max = 9.0
	_burst.spread = 32.0
	add_child(_burst)
	if _roar == null:
		_roar = make_wave()
	_voice.stream = _roar
	_voice.bus = KvSound.REST
	_voice.unit_size = 14.0
	_voice.max_distance = 120.0
	add_child(_voice)


## `sea`: how high the water stands, in the rock's metres.
## Where no rain and no snow falls, for KvRain.under().
static func roofs() -> Dictionary:
	if _roofs.is_empty():
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://game/kv/world/rock/tooth/tooth_roofs.json"))
		var tops := Marshalls.base64_to_raw(d.tops)
		_roofs = {"wide": int(d.wide), "deep": int(d.deep), "tops": tops, "part": Vector4(d.from[0], d.from[1], d.cell, 0),
			"tex": ImageTexture.create_from_image(Image.create_from_data(int(d.wide), int(d.deep), false, Image.FORMAT_R8, tops))}
	return _roofs


## From the rock's metres to the hold, -1 to 1: under the ship's deck and between its sides.
static func hold(s: float) -> Projection:
	var h: Dictionary = KvTooth.plan().wreck
	var box := Transform3D(Basis.from_scale(Vector3(float(h.beam) * 0.5, float(h.deck) * 0.5, float(h.long) * 0.5)), Vector3(0, float(h.deck) * 0.5, 0))
	return Projection((KvTooth.wreck_at(s) * box).affine_inverse())


func stand(s: float, sea: float, flash: float) -> void:
	var w := KvRockWaves.now(s)
	var t: float = s - w.when if not w.is_empty() else -1.0
	_curtain.visible = t >= 0.0
	if w.is_empty():
		return
	# it breaks where the stone comes out of the sea, and is thrown in from there over the ledge
	var foot: Vector3 = w.at
	var d := Vector2(foot.x, foot.z).length()
	d = maxf(d + 1.0, KvRockLook.reach(atan2(foot.z, foot.x), sea) + 0.5) / d
	foot = Vector3(foot.x * d, sea, foot.z * d)
	if w.when != _wave:
		_wave = w.when
		if t < 0.0:
			_voice.position = foot
			_voice.volume_db = 6.0 if w.sweeps else -2.0
			_voice.pitch_scale = 0.92 + 0.12 * absf(sin(w.when))
			if is_inside_tree():
				_voice.play()
	if t < 0.0:
		return
	var high: float = w.at.y - sea + w.over if w.sweeps else minf(w.at.y - sea, 6.0)
	_curtain.position = foot
	var in_ := Vector3(w.at.x - foot.x, 0, w.at.z - foot.z)
	_curtain.basis = Basis.looking_at(in_.normalized())
	var m: ShaderMaterial = _curtain.material_override
	m.set_shader_parameter("since", t)
	m.set_shader_parameter("size", Vector3(w.wide * 1.5, maxf(high + 1.5, 3.0), in_.length() + 1.2))
	m.set_shader_parameter("now", fmod(s, 900.0))
	m.set_shader_parameter("much", 1.0)
	m.set_shader_parameter("flash", flash)
	if t < 0.5 and not _burst.emitting:
		_burst.position = foot + Vector3(0, high * 0.5, 0)
		_burst.direction = (Vector3.UP * 2.0 + w.way).normalized()
		_burst.emission_box_extents = Vector3(w.wide * 0.8, high * 0.4, w.wide * 0.8)
		_burst.restart()


## It draws back over stones, a breath of nothing, then the blow, and the water that rains down and runs off.
static func make_wave() -> AudioStreamWAV:
	var r := RandomNumberGenerator.new()
	r.seed = 421
	var low := [0.0, 0.0, 0.0]
	const HIT := KvRockWaves.DRAWS
	return KvShelters._wav(int(KvRockLook.RATE * 5.0), func(i: int) -> float:
		var s := i / float(KvRockLook.RATE)
		var n := r.randf_range(-1.0, 1.0)
		low[0] += (n - low[0]) * 0.30
		low[1] += (low[0] - low[1]) * 0.06
		low[2] += (low[1] - low[2]) * 0.04
		var draws := sin(clampf(s / HIT, 0.0, 1.0) * PI) * 0.35
		var k := s - HIT
		if k < 0.0:
			return (low[0] - low[1]) * draws * (0.7 + 0.3 * sin(s * 43.0 + 4.0 * sin(s * 11.0)))
		return low[2] * 13.0 * exp(-k * 3.2) + low[1] * 3.2 * exp(-k * 2.0) + (low[0] - low[1]) * (0.9 * exp(-k * 1.6) + 0.35 * sin(minf(k * 0.9, PI)) * exp(-k * 0.5)) * minf(k * 25.0, 1.0))
