class_name KvIceHole
extends Node3D
## Ice that breaks (K-44), as a look for the Lead's rules (S-20): white cracks run away from one's feet, it sags, then plates tip and
## there is black water. It stays open. All of it follows from place, seed and time.
##   var h := KvIceHole.new(); add_child(h); h.on(at, seed, big)      at: on the ice; big: m from its middle to its edge
##   h.stand(s)                 s = seconds since the first crack; from BREAKS on it's open
##   KvIceHole.open(at, big, p, s)      is there no ice under p any more?
##   KvIceHole.sound("sing"), ("crack"), ("break")

const BREAKS := 2.0                       ## s from the first crack to the hole
const FAR := 8.5                          ## m: so far the longest cracks run

static var _kept := {}

var big := 1.8
var cracks := MeshInstance3D.new()
var water := MeshInstance3D.new()
var plates := MeshInstance3D.new()
var _skin := ShaderMaterial.new()
var _wet := ShaderMaterial.new()
var _edge := PackedVector2Array()         ## of the hole


func on(at: Vector3, seed_: int, big_ := 1.8) -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF      # they stand where the clock says
	position = at
	big = big_
	plates.mesh = _plates(seed_)
	cracks.mesh = _cracks(seed_)
	cracks.position.y = 0.012
	water.mesh = _hole()
	water.position.y = 0.006
	_skin.shader = preload("res://game/kv/world/mountain/moves/kv_ice_cracks.gdshader")
	_wet.shader = preload("res://game/kv/world/mountain/moves/kv_ice_water.gdshader")
	for m: ShaderMaterial in [_skin, _wet]:
		m.set_shader_parameter("grain_tex", KvSurfaces._picture(KvSurfaces.DIR + "grain_stone.webp"))
	cracks.material_override = _skin
	water.material_override = _wet
	add_child(water)
	add_child(cracks)
	var m := ShaderMaterial.new()
	m.shader = preload("res://game/kv/world/mountain/moves/kv_ice_plates.gdshader")
	m.set_shader_parameter("grain_tex", KvSurfaces._picture(KvSurfaces.DIR + "grain_stone.webp"))
	plates.material_override = m
	plates.extra_cull_margin = 2.0
	add_child(plates)
	for n: GeometryInstance3D in [cracks, plates, water]:
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for x: ShaderMaterial in [_wet, m]:
		x.set_shader_parameter("edge", _edge)
		x.set_shader_parameter("middle", at)
	stand(-1.0)


## Pieces of ice 12 cm thick that fill the hole: a rough inner ring and a rough outer one, none like the other.
## UV2: the middle each one tips about; COLOR: its luck, how far out it lies, how it turns.
func _plates(seed_: int) -> ArrayMesh:
	var r := RandomNumberGenerator.new()
	r.seed = seed_
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var inner := []
	var outer := []
	var many := 8
	for i in many:
		inner.append(Vector2.from_angle((i + r.randf_range(-0.3, 0.3)) * TAU / many) * big * r.randf_range(0.36, 0.58))
		outer.append(Vector2.from_angle((i + r.randf_range(-0.3, 0.3)) * TAU / many) * big * r.randf_range(0.86, 1.05))
	_edge = PackedVector2Array(outer)
	var shapes := []
	var cut := r.randi() % many
	shapes.append([inner[cut], inner[(cut + 1) % many], inner[(cut + 2) % many], inner[(cut + 3) % many], inner[(cut + 4) % many]])
	shapes.append([inner[(cut + 4) % many], inner[(cut + 5) % many], inner[(cut + 6) % many], inner[(cut + 7) % many], inner[cut]])
	for i in many:
		var k := (i + 1) % many
		if r.randf() < 0.5:
			shapes.append([inner[i], outer[i], outer[k], inner[k]])
		else:
			shapes.append([inner[i], outer[i], outer[k]])
			shapes.append([inner[i], outer[k], inner[k]])
	for s: Array in shapes:
		var mid := Vector2.ZERO
		for q: Vector2 in s:
			mid += q / s.size()
		st.set_uv2(mid)
		st.set_color(Color(r.randf(), clampf(mid.length() / big, 0.0, 1.0), r.randf(), 1))
		var rim := s.map(func(q: Vector2) -> Vector2: return mid + (q - mid) * 0.965)
		for i in range(1, rim.size() - 1):
			for q: Array in [[rim[0], 0.0, 1.0], [rim[i], 0.0, 1.0], [rim[i + 1], 0.0, 1.0]]:
				st.set_normal(Vector3.UP)
				st.add_vertex(Vector3(q[0].x, 0.0, q[0].y))
			for q: Vector2 in [rim[0], rim[i + 1], rim[i]]:
				st.set_normal(Vector3.DOWN)
				st.add_vertex(Vector3(q.x, -0.12, q.y))
		for i in rim.size():
			var a: Vector2 = rim[i]
			var b: Vector2 = rim[(i + 1) % rim.size()]
			var n := Vector3((b - a).y, 0, -(b - a).x).normalized()
			for v: Vector3 in [Vector3(a.x, 0, a.y), Vector3(a.x, -0.12, a.y), Vector3(b.x, 0, b.y), Vector3(b.x, 0, b.y), Vector3(a.x, -0.12, a.y), Vector3(b.x, -0.12, b.y)]:
				st.set_normal(n)
				st.add_vertex(v)
	return st.commit()


func _hole() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in _edge.size():
		for q: Vector2 in [Vector2.ZERO, _edge[i], _edge[(i + 1) % _edge.size()]]:
			st.set_normal(Vector3.UP)
			st.set_uv(q / big)
			st.add_vertex(Vector3(q.x, 0, q.y))
	return st.commit()


## Lines as ice breaks: straight, with kinks, thinner branches at sharp angles, and chords from one line to the next.
func _cracks(seed_: int) -> ArrayMesh:
	var r := RandomNumberGenerator.new()
	r.seed = seed_ + 1
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ends := []
	var todo := []                            # [place, way, m so far, m it may go, how wide, is it a main one]
	for i in _edge.size():
		todo.append([Vector2.ZERO, _edge[i].angle(), 0.0, FAR * r.randf_range(0.45, 1.0), 1.0, i])
	while not todo.is_empty():
		var c: Array = todo.pop_back()
		var at_: Vector2 = c[0]
		var way: float = c[1]
		var gone: float = c[2]
		while gone < c[3]:
			var step := r.randf_range(0.35, 1.25)
			var to := at_ + Vector2.from_angle(way) * step
			if c[5] >= 0 and gone == 0.0:       # the first piece of a main one ends in a corner of the hole
				to = _edge[c[5]]
				step = to.length()
			var wide: float = c[4] * (1.0 - 0.75 * gone / c[3])
			_strip(st, at_, to, gone, gone + step, wide, c[4] * (1.0 - 0.75 * minf((gone + step) / c[3], 1.0)), c[5] >= 0 and gone == 0.0)
			gone += step
			at_ = to
			if c[5] >= 0:
				ends.append([c[5], at_, gone])
			if c[4] > 0.35 and r.randf() < 0.55:
				todo.append([at_, way + (0.5 + r.randf() * 0.5) * (1.0 if r.randf() < 0.5 else -1.0), gone, gone + r.randf_range(0.6, 2.4), c[4] * 0.55, -1])
			way += r.randf_range(-0.34, 0.34)
	for i in ends.size():                     # chords: the second and third ring of plates that hold as yet
		for k in ends.size():
			if ends[k][0] == (int(ends[i][0]) + 1) % _edge.size() and absf(ends[i][2] - ends[k][2]) < 0.7 and ends[i][2] < FAR * 0.6 and ends[i][1].distance_to(ends[k][1]) < 3.4 and r.randf() < 0.7:
				var mid: Vector2 = (ends[i][1] + ends[k][1]) * 0.5 * r.randf_range(0.94, 1.12)
				var from: float = maxf(ends[i][2], ends[k][2])
				_strip(st, ends[i][1], mid, from, from + 0.6, 0.6, 0.45)
				_strip(st, mid, ends[k][1], from + 0.6, from + 1.2, 0.45, 0.6)
	return st.commit()


static func _strip(st: SurfaceTool, a: Vector2, b: Vector2, from: float, to: float, wide: float, wide2: float, inside := false) -> void:
	var side := (b - a).normalized().orthogonal() * 0.15
	for q: Array in [[a, -1.0, from, wide], [b, -1.0, to, wide2], [a, 1.0, from, wide], [a, 1.0, from, wide], [b, -1.0, to, wide2], [b, 1.0, to, wide2]]:
		st.set_normal(Vector3.UP)
		st.set_uv(Vector2(q[2], q[1]))
		st.set_uv2(Vector2(float(inside), q[3]))
		var p: Vector2 = q[0] + side * q[1]
		st.add_vertex(Vector3(p.x, 0, p.y))


static func open(at: Vector3, big_: float, p: Vector3, s: float) -> bool:
	return s >= BREAKS and Vector2(p.x - at.x, p.z - at.z).length() < big_


func stand(s: float) -> void:
	visible = s >= 0.0
	if not visible:
		return
	# it comes in jerks: a crack runs, stops, runs on
	var k := clampf(s / BREAKS, 0.0, 1.0) * 5.0
	_skin.set_shader_parameter("run", FAR * 1.2 * (floorf(k) + smoothstep(0.0, 0.35, fposmod(k, 1.0))) / 5.0)
	_wet.set_shader_parameter("since", maxf(s - BREAKS, 0.0))
	_skin.set_shader_parameter("open", float(s >= BREAKS))
	water.visible = s >= BREAKS
	plates.visible = s >= BREAKS
	(plates.material_override as ShaderMaterial).set_shader_parameter("since", maxf(s - BREAKS, 0.0))


## sing: a long falling tone, far away in the ice; crack: near, like a whip; break: plates and water.
static func sound(n: String) -> AudioStreamWAV:
	if _kept.has(n):
		return _kept[n]
	var r := RandomNumberGenerator.new()
	r.seed = hash(n)
	var out := PackedFloat32Array()
	out.resize(int({"sing": 1.6, "crack": 0.7, "break": 2.2}[n] * KvMoveSound.RATE))
	var phase := 0.0
	var a := 0.0
	var b := 0.0
	var drop := 0.0
	var tone := 400.0
	for i in out.size():
		var t := i / float(KvMoveSound.RATE)
		var w := r.randf_range(-1.0, 1.0)
		a = lerpf(a, w, 0.03)
		b = lerpf(b, w, 0.35)
		# high tones run faster through ice than low ones: that's why it chirps downwards
		var f := 140.0 + 2600.0 / (1.0 + t * lerpf(16.0, 60.0, float(n != "sing")))
		phase += f / KvMoveSound.RATE
		var chirp := sin(TAU * phase) * exp(-t * (3.0 if n == "sing" else 9.0)) * smoothstep(0.0, 0.004, t)
		var x := chirp * 0.7 + (w - b) * 0.8 * exp(-t * 90.0) * float(n != "sing")
		if n == "break":
			if r.randf() < 0.0012 * exp(-t * 0.6):
				drop = 1.0
				tone = r.randf_range(260.0, 900.0)
			drop *= 0.9985
			x = x * 0.6 + a * 5.0 * exp(-t * 2.2) + (b - a) * 0.9 * exp(-t * 1.6) * smoothstep(0.02, 0.2, t) + sin(TAU * tone * t * (1.0 + t * 0.1)) * drop * 0.25
		out[i] = tanh(x * 1.3)
	_kept[n] = KvMoveSound.wav(out)
	return _kept[n]
