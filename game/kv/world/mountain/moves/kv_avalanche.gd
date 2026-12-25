class_name KvAvalanche
extends Node3D
## Snow that comes down (K-44), as a look for the Lead's rules (S-20). All of it follows from line, seed and time, so every phone
## and the server have the same one.
##   var a := KvAvalanche.new(); add_child(a); a.on(line, wide, seed, ground)
##       line: PackedVector3Array from where it breaks off to where it stops; wide: m, half; ground: func(x, z) -> height
##   a.stand(s)                each picture; s = seconds since the crack. Below 0 nothing is seen, from 0 to WARNS it only cracks.
##   KvAvalanche.front(line, s)          how far down its line the front is, m
##   KvAvalanche.push(line, wide, p, s)  what it does to somebody at p: Vector3 m/s, ZERO if it isn't there
##   KvAvalanche.down(from, long, ground)       a line for it: the way snow would take from there
##   KvAvalanche.sound("crack"), ("roar")

const WARNS := 2.4                        ## s between the crack and the first metre
const FAST := 27.0                        ## m/s once it runs
const GETS_FAST := 9.0                    ## m/s more each s
const LONG := 34.0                        ## m that are moving behind the front
const LUMPS := [90, 220, 400]
const PUFFS := [26, 60, 100]
const RATE := KvMoveSound.RATE

static var _kept := {}

var line := PackedVector3Array()
var wide := 9.0
var ground := Callable()
var lumps := MultiMeshInstance3D.new()
var powder := MultiMeshInstance3D.new()
var flow := MeshInstance3D.new()
var crack := MeshInstance3D.new()
var _own := []                            ## per lump: [across -1…1, how far behind the front, size, luck, turns]
var _puff := []
var _long := 0.0
var _bed := PackedFloat32Array()          ## the ground under it, every STEP m along and 9 across: asked once, not with every picture
const STEP := 2.0


func on(line_: PackedVector3Array, wide_: float, seed_: int, ground_: Callable) -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF      # they stand where the clock says
	line = line_
	wide = wide_
	ground = ground_
	_long = far(line)
	for i in int(_long / STEP) + 12:
		var here := at(line, i * STEP)
		var side: Vector3 = (here[1] as Vector3).cross(Vector3.UP).normalized()
		for k in 9:
			var p: Vector3 = here[0] + side * (k / 4.0 - 1.0) * wide * 1.3
			_bed.append(float(ground.call(p.x, p.z)))
	var r := RandomNumberGenerator.new()
	r.seed = seed_
	var tier := clampi(Graphics.tier, 0, 2)
	lumps.multimesh = _many(LUMPS[tier], lump(seed_, 0.8, 9, true), false)
	lumps.material_override = stuff(0.0)
	for i in LUMPS[tier]:
		var big := pow(r.randf(), 3.0)
		_own.append([r.randf_range(-1.0, 1.0), pow(r.randf(), 1.4) * LONG, 0.10 + big * 0.55, r.randf(), Vector3(r.randf_range(-1, 1), r.randf_range(-1, 1), r.randf_range(-1, 1)).normalized()])
	add_child(lumps)
	var q := QuadMesh.new()
	q.size = Vector2(2, 2)
	powder.multimesh = _many(PUFFS[tier], q, true)
	var m := ShaderMaterial.new()
	m.shader = preload("res://game/kv/world/mountain/moves/kv_powder.gdshader")
	m.set_shader_parameter("grain_tex", KvSurfaces._picture(KvSurfaces.DIR + "grain_stone.webp"))
	powder.material_override = m
	for i in PUFFS[tier]:
		_puff.append([r.randf_range(-1.0, 1.0), float(i) / PUFFS[tier], r.randf(), r.randf_range(-0.5, 0.5)])
	add_child(powder)
	flow.mesh = _sheet()
	var f := ShaderMaterial.new()
	f.shader = preload("res://game/kv/world/mountain/moves/kv_flow.gdshader")
	f.set_shader_parameter("grain_tex", KvSurfaces._picture(KvSurfaces.DIR + "grain_stone.webp"))
	f.set_shader_parameter("long_", LONG)
	flow.material_override = f
	add_child(flow)
	crack.mesh = _crack(r)
	add_child(crack)
	for n: GeometryInstance3D in [lumps, powder, crack, flow]:
		n.extra_cull_margin = 16000.0
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	stand(-1.0)


## Height of the ground d m down the line and `across` m to its right.
func _on(d: float, across: float) -> float:
	var i := clampf(d / STEP, 0.0, _bed.size() / 9 - 1.001)
	var k := clampf((across / (wide * 1.3) + 1.0) * 4.0, 0.0, 7.999)
	var a := int(i) * 9 + int(k)
	return lerpf(lerpf(_bed[a], _bed[a + 1], fposmod(k, 1.0)), lerpf(_bed[a + 9], _bed[a + 10], fposmod(k, 1.0)), fposmod(i, 1.0))


static func _many(n: int, mesh: Mesh, soft: bool) -> MultiMesh:
	var m := MultiMesh.new()
	m.transform_format = MultiMesh.TRANSFORM_3D
	m.use_colors = soft
	m.use_custom_data = soft
	m.mesh = mesh
	m.instance_count = n
	return m


static func stuff(stone: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://game/kv/world/mountain/moves/kv_lumps.gdshader")
	m.set_shader_parameter("grain_tex", KvSurfaces._picture(KvSurfaces.DIR + "grain_stone.webp"))
	m.set_shader_parameter("stone", stone)
	return m


## A broken lump of about 1 m, 80 faces: round, with a few flat sides where it broke. `flat`: how high it is; `edges`: sharp ones, for stone.
static func lump(seed_: int, flat := 1.0, breaks := 7, edges := false) -> ArrayMesh:
	var r := RandomNumberGenerator.new()
	r.seed = seed_
	var g := (1.0 + sqrt(5.0)) * 0.5
	var v := [Vector3(-1, g, 0), Vector3(1, g, 0), Vector3(-1, -g, 0), Vector3(1, -g, 0), Vector3(0, -1, g), Vector3(0, 1, g), Vector3(0, -1, -g), Vector3(0, 1, -g), Vector3(g, 0, -1), Vector3(g, 0, 1), Vector3(-g, 0, -1), Vector3(-g, 0, 1)]
	var faces := [[0, 11, 5], [0, 5, 1], [0, 1, 7], [0, 7, 10], [0, 10, 11], [1, 5, 9], [5, 11, 4], [11, 10, 2], [10, 7, 6], [7, 1, 8], [3, 9, 4], [3, 4, 2], [3, 2, 6], [3, 6, 8], [3, 8, 9], [4, 9, 5], [2, 4, 11], [6, 2, 10], [8, 6, 7], [9, 8, 1]]
	var half := {}
	var more := []
	for f: Array in faces:
		var m := []
		for k in 3:
			var key := Vector2i(mini(f[k], f[(k + 1) % 3]), maxi(f[k], f[(k + 1) % 3]))
			if not half.has(key):
				half[key] = v.size()
				v.append((v[key.x] as Vector3).normalized() + (v[key.y] as Vector3).normalized())
			m.append(half[key])
		more += [[f[0], m[0], m[2]], [f[1], m[1], m[0]], [f[2], m[2], m[1]], [m[0], m[1], m[2]]]
	var cuts := []
	for i in breaks:
		cuts.append([Vector3(r.randfn(), r.randfn(), r.randfn()).normalized(), r.randf_range(0.27, 0.42)])
	for i in v.size():
		var p := (v[i] as Vector3).normalized() * r.randf_range(0.44, 0.54)
		for c: Array in cuts:                  # broken off along a plane
			p -= c[0] * maxf(p.dot(c[0]) - c[1], 0.0)
		v[i] = p * Vector3(1, flat, 1)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	if edges:
		st.set_smooth_group(-1)
		for f: Array in more:
			for k: int in [f[0], f[2], f[1]]:
				st.add_vertex(v[k])
	else:
		for p: Vector3 in v:
			st.add_vertex(p)
		for f: Array in more:
			for k: int in [f[0], f[2], f[1]]:
				st.add_index(k)
	st.generate_normals()
	return st.commit()


## The sheet its body stands up from: over the ground of the whole line, a point every metre.
func _sheet() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := int(_long) + 8
	for i in rows + 1:
		var here := at(line, i)
		var side: Vector3 = (here[1] as Vector3).cross(Vector3.UP).normalized()
		for k in 21:
			var u := k / 10.0 - 1.0
			var p: Vector3 = here[0] + side * u * wide * 1.2
			p.y = _on(i, u * wide * 1.2)
			st.set_uv(Vector2(i, u))
			st.set_normal(Vector3.UP)
			st.add_vertex(p)
			if i > 0 and k > 0:
				var n := i * 21 + k
				for q: int in [n - 22, n - 1, n - 21, n - 21, n - 1, n]:
					st.add_index(q)
	return st.commit()


## The line where the snow breaks off: a step of blue shadow across the slope, that runs out to both sides.
func _crack(r: RandomNumberGenerator) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var down := (line[1] - line[0]).normalized()
	var side := down.cross(Vector3.UP).normalized()
	var many := 26
	var was := []
	for i in many + 1:
		var k := i * 2.0 / many - 1.0
		var p := line[0] + side * k * wide * 1.15 + down * (r.randf_range(-0.35, 0.35) - 1.6 * (1.0 - k * k))
		p.y = float(ground.call(p.x, p.z)) + 0.05
		var here := [p, p + down * (0.30 + 0.25 * r.randf()) + Vector3.DOWN * 0.02]
		here[1].y = float(ground.call(here[1].x, here[1].z)) + 0.05
		if i > 0:
			for q: Array in [[was[0], k], [here[0], k], [was[1], k], [was[1], k], [here[0], k], [here[1], k]]:
				st.set_color(Color(absf(q[1]), 0, 0))
				st.set_normal(Vector3.UP)
				st.add_vertex(q[0])
		was = here
	var m := st.commit()
	var s := StandardMaterial3D.new()
	s.albedo_color = Color(0.055, 0.085, 0.15)
	s.cull_mode = BaseMaterial3D.CULL_DISABLED
	s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.surface_set_material(0, s)
	return m


# ---------------------------------------------------------------- by the clock alone

static func far(line_: PackedVector3Array) -> float:
	var l := 0.0
	for i in range(1, line_.size()):
		l += line_[i].distance_to(line_[i - 1])
	return l


## Place and way at d m down the line. Before its beginning and after its end it goes straight on.
static func at(line_: PackedVector3Array, d: float) -> Array:
	var i := 1
	while i < line_.size() - 1 and d > line_[i].distance_to(line_[i - 1]):
		d -= line_[i].distance_to(line_[i - 1])
		i += 1
	var way := (line_[i] - line_[i - 1]).normalized()
	return [line_[i - 1] + way * d, way]


## The way snow takes from a place: always down, a little on in the way it had, until it's flat or `long` m are over.
static func down(from: Vector3, long: float, ground_: Callable) -> PackedVector3Array:
	var out := PackedVector3Array([from])
	var way := Vector2.ZERO
	var here := from
	var gone := 0.0
	while gone < long:
		var e := 5.0
		var fall := Vector2(float(ground_.call(here.x - e, here.z)) - float(ground_.call(here.x + e, here.z)), float(ground_.call(here.x, here.z - e)) - float(ground_.call(here.x, here.z + e))) / (2.0 * e)
		if fall.length() < 0.12 and gone > 30.0:
			break
		way = (way * 0.6 + fall.normalized() * 0.4 if way != Vector2.ZERO else fall).normalized()
		var next := here + Vector3(way.x, 0, way.y) * 6.0
		next.y = float(ground_.call(next.x, next.z))
		gone += next.distance_to(here)
		here = next
		out.append(here)
	return out


static func front(line_: PackedVector3Array, s: float) -> float:
	var t := maxf(s - WARNS, 0.0)
	var up := FAST / GETS_FAST
	var d := 0.5 * GETS_FAST * minf(t, up) ** 2 + FAST * maxf(t - up, 0.0)
	var end := far(line_)
	# the last 45 m it slows down
	var slow := minf(45.0, end * 0.5)
	if d > end - slow:
		d = end - slow + slow * (1.0 - exp(-(d - end + slow) / slow))
	return d


static func push(line_: PackedVector3Array, wide_: float, p: Vector3, s: float) -> Vector3:
	var f := front(line_, s)
	var fast := (f - front(line_, s - 0.1)) * 10.0
	if s < WARNS or fast < 1.0:
		return Vector3.ZERO
	var d := 0.0
	for i in range(1, line_.size()):
		var a := line_[i - 1]
		var ab := line_[i] - a
		var t := clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
		var q := a + ab * t
		if q.distance_to(p) < wide_ and d + t * ab.length() < f and d + t * ab.length() > f - LONG:
			return ab.normalized() * fast
		d += ab.length()
	return Vector3.ZERO


func stand(s: float) -> void:
	visible = s >= 0.0
	if not visible:
		return
	crack.visible = s < WARNS + 40.0
	crack.scale = Vector3.ONE
	var runs := s >= WARNS
	var f := front(line, s)
	var fast := (f - front(line, s - 0.1)) * 10.0
	lumps.visible = runs
	flow.visible = runs
	(flow.material_override as ShaderMaterial).set_shader_parameter("front", f)
	for i in _own.size() if runs else 0:
		var o: Array = _own[i]
		# those that lie still at the end lie further apart, up to where they came to rest
		var d: float = f - o[1] * (0.35 + 0.65 * clampf(f / 60.0, 0.0, 1.0)) + o[3] * 3.0
		var here := at(line, maxf(d, 0.0))
		var side: Vector3 = (here[1] as Vector3).cross(Vector3.UP).normalized()
		var spread := wide * (0.75 + 0.25 * sin(d * 0.07 + o[3] * 9.0))
		var p: Vector3 = here[0] + side * o[0] * spread
		var hop: float = absf(sin(d * (0.19 + 0.12 * o[3]) + o[3] * 40.0)) * minf(fast * 0.03, 0.8) * (1.3 - o[2] * 0.5)
		p.y = _on(d, o[0] * spread) + hop + o[2] * 0.2 + 0.35
		var turn := Basis(o[4], d * 0.55 / o[2] * 0.35 + o[3] * 20.0)
		var size: float = o[2] * smoothstep(0.0, 2.5, d + 0.5)
		lumps.multimesh.set_instance_transform(i, Transform3D(turn.scaled(Vector3.ONE * maxf(size, 0.001)), p))
	var air := 1.0 - smoothstep(0.0, 7.0, s - WARNS - _long / FAST - 2.5)      # it settles when all is down
	powder.visible = air > 0.01
	var dust := smoothstep(0.0, 0.5, s) * 0.35 * (1.0 - smoothstep(WARNS - 0.3, WARNS + 1.0, s))       # on the edge, while it cracks
	for i in _puff.size() if powder.visible else 0:
		var o: Array = _puff[i]
		var p: Vector3
		var big := 0.0
		var thick := 0.0
		if not runs:
			var here := at(line, o[2] * 1.5)
			p = here[0] + (here[1] as Vector3).cross(Vector3.UP).normalized() * o[0] * wide * smoothstep(0.0, WARNS, s)
			big = 0.6 + 0.9 * o[2]
			thick = dust
		else:
			var behind: float = o[1] * o[1] * LONG * 1.9
			var d := f + 2.5 - behind
			var here := at(line, d)
			var aside: float = o[0] * wide * (0.7 + behind * 0.012)
			p = here[0] + (here[1] as Vector3).cross(Vector3.UP).normalized() * aside
			p.y = _on(d, aside)
			big = (2.0 + behind * 0.12 + o[2] * 1.8) * smoothstep(-2.0, 10.0, f)
			var billow := absf(sin(s * 2.3 + o[2] * 20.0)) * 0.5
			p.y += big * (0.45 + 0.35 * o[2]) + billow + behind * 0.05
			thick = (1.0 - 0.65 * o[1]) * air * smoothstep(-6.0, 4.0, d) * clampf(fast / 9.0, 0.25, 1.0)
			big *= 1.0 + (1.0 - air) * 0.7
		powder.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * maxf(big, 0.001)), p))
		powder.multimesh.set_instance_color(i, Color(1, 1, 1, thick))
		powder.multimesh.set_instance_custom_data(i, Color(o[2], o[3] * s * 1.4 + o[2] * 6.0, 0, 0))


# ---------------------------------------------------------------- what one hears

## crack: a bang far inside the slope, then it tears to both sides. roar: 6 s to be repeated, wind and weight.
static func sound(n: String) -> AudioStreamWAV:
	if _kept.has(n):
		return _kept[n]
	var r := RandomNumberGenerator.new()
	r.seed = hash(n)
	var long := 2.2 if n == "crack" else 6.0
	var out := PackedFloat32Array()
	out.resize(int(long * RATE))
	var a := 0.0
	var b := 0.0
	var c := 0.0
	var gust := 0.0
	for i in out.size():
		var t := i / float(RATE)
		var w := r.randf_range(-1.0, 1.0)
		a = lerpf(a, w, 0.012)
		b = lerpf(b, w, 0.10)
		c = lerpf(c, a, 0.02)
		if n == "crack":
			var tears := 0.0
			if r.randf() < 0.0035 * exp(-t * 1.3):
				gust = 1.0
			gust *= 0.994
			tears = (w - b) * gust * 0.8 * exp(-t * 0.8)
			out[i] = tanh((a - c) * 22.0 * exp(-t * 4.0) + (b - a) * 3.0 * exp(-t * 26.0) + tears + a * 5.0 * exp(-t * 1.5))
		else:
			gust = lerpf(gust, r.randf_range(0.3, 1.0), 0.0004)
			out[i] = tanh((a - c) * 9.0 + (b - a) * 0.75 * (0.6 + gust))
	if n == "roar":                            # its end runs into its beginning
		var over := RATE / 2
		for i in over:
			var k := i / float(over)
			out[i] = out[i] * sqrt(k) + out[out.size() - over + i] * sqrt(1.0 - k)
		out.resize(out.size() - over)
	_kept[n] = KvMoveSound.wav(out, n == "roar")
	return _kept[n]
