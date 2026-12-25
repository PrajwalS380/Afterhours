class_name KvCrevasse
extends Node3D
## Snow over a crevasse (K-43), look and body, for the Lead's rules (S-20). The gap itself belongs to the mountain (its plan's
## `crevasses`); this is the lid on it.
##   var c := KvCrevasse.make("bear", 0); mountain.add_child(c)
##   c.stand(s, where)          s = seconds since somebody stood on it (below 0: nobody yet), where: how far along it, m from its middle
##   0 … SINKS: it sinks along a blue line, one can still run on. From SINKS on it's open.
##   KvCrevasse.holds(s)        the same as a question
##   KvCrevasse.sound("whump"), ("falls")

const SINKS := 1.5
const THICK := 0.45
const ACROSS := 5                         ## fields from rim to rim

static var _kept := {}

var body := StaticBody3D.new()
var lid := MeshInstance3D.new()
var _skin := ShaderMaterial.new()
var _shape := CollisionShape3D.new()


static func all(mountain: String) -> Array:
	return KvMountain.plan(mountain).get("crevasses", [])


## The four corners of a field, going round it: rows along the crevasse, ACROSS + 1 points in each.
static func _corners(f: Vector2i) -> Array:
	var n := f.x * (ACROSS + 1) + f.y
	return [n, n + ACROSS + 1, n + ACROSS + 2, n + 1]


static func holds(s: float) -> bool:
	return s < SINKS


## Where it is: middle, and the way along it. Is p on it, and how far along? INF: not on it.
static func along(mountain: String, i: int, p: Vector3) -> float:
	var q: Dictionary = all(mountain)[i]
	var d := Vector2(p.x - q.mid[0], p.z - q.mid[2])
	var on := Vector2(q.on[0], q.on[1])
	var v := d.dot(on)
	if absf(p.y - q.mid[1]) > 2.5 or v < q.rim[0][0] or v > q.rim[-1][0]:
		return INF
	var m: Array = q.rim[clampi(roundi((v - q.rim[0][0]) / 0.8), 0, q.rim.size() - 1)]
	var u := d.dot(on.orthogonal() * -1.0)
	return v if u > -float(m[1]) and u < float(m[2]) else INF


static func make(mountain: String, i: int, layer := 1) -> KvCrevasse:
	var c := KvCrevasse.new()
	var q: Dictionary = all(mountain)[i]
	c.name = "Crevasse_%d" % i
	var mid2 := Vector2(q.mid[0], q.mid[2])
	var on := Vector2(q.on[0], q.on[1])
	var side := on.orthogonal() * -1.0        # (-on.y, on.x), as in mountain.py
	var rim: Array = q.rim                    # [m along it, half as wide to each side, height of each rim]
	var r := RandomNumberGenerator.new()
	r.seed = 7 + i
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_custom_format(0, SurfaceTool.CUSTOM_RGB_FLOAT)
	var flat := PackedVector3Array()
	# a net of points over it, pushed about, whose fields hang together in pieces of one to five
	var many := rim.size()
	var net := []
	for k in many:
		var m: Array = rim[k]
		for w in ACROSS + 1:
			var u := w * 2.0 / ACROSS - 1.0
			var v := float(m[0])
			if w > 0 and w < ACROSS:
				u += r.randf_range(-0.14, 0.14)
			if k > 0 and k < many - 1:
				v += r.randf_range(-0.26, 0.26)
			var p := mid2 + on * v + side * u * (float(m[1] if u < 0.0 else m[2]) + 0.34)
			var y := lerpf(m[3], m[4], u * 0.5 + 0.5)
			var floor_ := KvMountain.floor_at(mountain, p.x, y, p.y)      # where one walks it lies as high as the way
			net.append([Vector3(p.x, (y if floor_ == INF else floor_) + 0.008, p.y), 1.0 - absf(u), v])
	var piece := {}                           # field → piece
	var pieces := []
	for k in many - 1:
		for w in ACROSS:
			if piece.has(Vector2i(k, w)):
				continue
			var here := Vector2i(k, w)
			var all_ := [here]
			piece[here] = pieces.size()
			for n in r.randi_range(0, 4):
				var next: Vector2i = all_[r.randi() % all_.size()] + [Vector2i(1, 0), Vector2i(0, 1), Vector2i(0, -1)][r.randi() % 3]
				if next.x < many - 1 and next.y >= 0 and next.y < ACROSS and not piece.has(next):
					piece[next] = pieces.size()
					all_.append(next)
			pieces.append(all_)
	for i_ in pieces.size():
		var luck := r.randf()
		var mid := Vector3.ZERO
		var where := 0.0
		for f: Vector2i in pieces[i_]:
			for n: int in _corners(f):
				mid += net[n][0] / (pieces[i_].size() * 4.0)
				where += net[n][2] / (pieces[i_].size() * 4.0)
		mid += Vector3.DOWN * THICK * 0.5
		st.set_custom(0, Color(mid.x, mid.y, mid.z))
		st.set_uv2(Vector2(where, 0))
		for f: Vector2i in pieces[i_]:
			var q4 := _corners(f)
			for n: int in [q4[0], q4[1], q4[2], q4[0], q4[2], q4[3]]:
				st.set_color(Color(luck, net[n][1], 0.0))
				st.set_uv(Vector2(net[n][2], 0))
				st.set_normal(Vector3.UP)
				st.add_vertex(net[n][0])
				flat.append(net[n][0])
			for e in 4:                       # torn sides, only where the piece ends
				if piece.get(f + [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)][e], -1) == i_:
					continue
				var u: Array = net[q4[[0, 1, 2, 3][e]]]
				var v: Array = net[q4[[1, 2, 3, 0][e]]]
				st.set_normal((v[0] - u[0]).cross(Vector3.UP).normalized())
				for n: Array in [[u, 0], [u, 1], [v, 0], [v, 0], [u, 1], [v, 1]]:
					st.set_color(Color(luck, 0.5, 1.0))
					st.set_uv(Vector2(n[0][2], 0))
					st.add_vertex(n[0][0] + Vector3.DOWN * THICK * (n[1] + 0.0))
	c.lid.mesh = st.commit()
	c.lid.extra_cull_margin = 30.0
	c._skin.shader = preload("res://game/kv/world/mountain/moves/kv_snow_lid.gdshader")
	c._skin.set_shader_parameter("grain_tex", KvSurfaces._picture(KvSurfaces.DIR + "grain_stone.webp"))
	c._skin.set_shader_parameter("across", Vector3(side.x, 0, side.y))
	c.lid.material_override = c._skin
	c.add_child(c.lid)
	var s := ConcavePolygonShape3D.new()
	s.backface_collision = true
	s.set_faces(flat)
	c._shape.shape = s
	c.body.collision_layer = layer
	c.body.add_child(c._shape)
	c.add_child(c.body)
	c.stand(-1.0)
	return c


func stand(s: float, where := 0.0) -> void:
	_skin.set_shader_parameter("first", where)
	_skin.set_shader_parameter("sinks", smoothstep(0.0, SINKS, s))
	_skin.set_shader_parameter("since", maxf(s - SINKS, 0.0))
	lid.visible = s < SINKS + 4.0
	if _shape.disabled == holds(s):
		_shape.disabled = not holds(s)


## whump: the whole field settles a finger's width, one feels it more than one hears it; falls: snow that breaks and lands far down.
static func sound(n: String) -> AudioStreamWAV:
	if _kept.has(n):
		return _kept[n]
	var r := RandomNumberGenerator.new()
	r.seed = hash(n)
	var out := PackedFloat32Array()
	out.resize(int((1.1 if n == "whump" else 2.4) * KvMoveSound.RATE))
	var a := 0.0
	var b := 0.0
	for i in out.size():
		var t := i / float(KvMoveSound.RATE)
		var w := r.randf_range(-1.0, 1.0)
		a = lerpf(a, w, 0.014)
		b = lerpf(b, w, 0.16)
		if n == "whump":
			out[i] = tanh(a * 9.0 * exp(-t * 5.0) * smoothstep(0.0, 0.015, t) + sin(TAU * (52.0 - 14.0 * t) * t) * 0.7 * exp(-t * 6.0) + (w - b) * 0.10 * exp(-t * 7.0))
		else:
			var lands := exp(-pow((t - 1.35) / 0.09, 2.0)) if t < 1.35 else exp(-(t - 1.35) * 4.5)
			out[i] = tanh((b - a) * 1.6 * exp(-t * 5.0) + (a * 8.0 + (b - a) * 0.5) * lands * 0.7)
	_kept[n] = KvMoveSound.wav(out)
	return _kept[n]
