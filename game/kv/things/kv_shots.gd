class_name KvShots
extends Node3D
## What a shot is to ears and eyes (the owner, 26 December: "don't take this firing like a joke"). Every gun has its own voice
## (tools/kv/shots.py), the lane answers once a burst is over, far away the crack comes before the boom. The gas burns in
## another shape each time, brass flies out where the gun lets it out, falls, rings on the stones and stays, and a hot barrel
## smokes. Only a picture and a sound: nobody is hit by any of it. Everything is made once and used again: no hitch in a burst.

const DIR := "res://game/kv/things/shots/"
const SPEED := 343.0                      ## m/s
const CLOSE := 16.0                       ## m: up to here you hear the gun itself …
const FAR := 60.0                         ## … and from here only what the air leaves of it
const OWN := "KvOwnGun"                   ## your own gun isn't muffled by the roof above you
const TAIL := {"revolver": "pistol", "vesper": "pistol", "khatmal": "small", "bagula": "small", "kestrel": "rifle", "shikra": "rifle", "winch": "heavy",
	"longshot": "heavy", "rifle": "heavy", "longeye": "heavy", "shotgun": "shot", "breaker": "shot"}
const HANDS := {"revolver": "drum", "shotgun": "drum", "rifle": "bolt", "longeye": "bolt", "breaker": "pump"}      ## all others: "mag"
const CASES := 26
const AIR := 1 << 17                      ## what is smoke: the flash doesn't light it, its lamp is so strong that thin smoke became a white ball
## length and thickness of the empty case (m), m/s it leaves with, and is it paper with a brass foot?
const CASE := {"revolver": [0.030, 0.0056, 0.3, false], "vesper": [0.019, 0.0050, 2.6, false], "khatmal": [0.018, 0.0048, 3.0, false], "bagula": [0.021, 0.0050, 2.9, false], "kestrel": [0.043, 0.0048, 3.3, false],
	"shikra": [0.040, 0.0056, 3.1, false], "winch": [0.050, 0.0060, 2.8, false], "longshot": [0.052, 0.0060, 3.0, false], "rifle": [0.054, 0.0060, 1.9, false], "longeye": [0.054, 0.0060, 1.9, false],
	"shotgun": [0.066, 0.0102, 1.2, true], "breaker": [0.066, 0.0102, 2.0, true]}

static var _bank := {}
static var _turn := {}
static var _mesh := {}

var _flames: Array[Dictionary] = []       ## four of them, used in turn
var _next := 0
var _tails := {}                          ## of whom: the answer of the lane that still sounds
var _later: Array[Dictionary] = []        ## sounds still on their way
var _cases: Array[Dictionary] = []
var _last := 0
var _heat := {}                           ## of whom: how hot the barrel is
var _wisps: Array[CPUParticles3D] = []


static func warm() -> void:
	cloud(1, 1.0, Color.WHITE, 0.1, 0.2).free()
	for k: String in TAIL:
		for w: String in [voice(k), "tail_" + TAIL[k], "far_" + TAIL[k]]:
			stream(w)
		for w in ["open", "round", "shut"]:
			stream(hand(k, w))


static func stream(name_: String) -> AudioStream:
	if not _bank.has(name_):
		_bank[name_] = load(DIR + name_ + ".wav")
	return _bank[name_]


## Never the same one twice in a row.
static func voice(kind: String) -> String:
	var k := "rifle" if kind == "longeye" else kind
	_turn[k] = int(_turn.get(k, -1)) + 1
	var n := 3 if KvGuns.KINDS[kind].has("auto") else 2
	return "%s_%d" % [k, int(_turn[k]) % n]


static func hand(kind: String, what: String) -> String:
	return "%s_%s" % [HANDS.get(kind, "mag"), what]


func _ready() -> void:
	if NetService.is_server_mode():        # it has no eyes and no ears
		return
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	for i in 4:
		var l := OmniLight3D.new()
		l.omni_attenuation = 1.4
		l.shadow_enabled = false
		l.light_cull_mask = 0xFFFFF & ~AIR
		l.visible = false
		add_child(l)
		var f := MeshInstance3D.new()
		f.mesh = _fire()
		var m := ShaderMaterial.new()
		m.shader = preload("res://game/kv/things/kv_muzzle.gdshader")
		f.material_override = m
		f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		f.visible = false
		add_child(f)
		_flames.append({"light": l, "flame": f, "mat": m, "s": 9.0, "seen": 9, "mouth": Callable(), "big": 1.0, "turn": 0.0, "full": 0.0})


## `who`: a name for the one who fires. `own`: is it you? `ear`: where you hear from.
func sound(kind: String, who: String, at: Vector3, own: bool, ear: Vector3) -> void:
	if _flames.is_empty():
		return
	var d := 0.0 if own else at.distance_to(ear)
	var loud: float = KvGuns.KINDS[kind].loud
	var late := maxf(d - 6.0, 0.0) / SPEED
	var near := 1.0 - smoothstep(CLOSE, FAR, d)
	var below := _covered(at)
	if near > 0.03:
		_send(voice(kind), at, late, own, linear_to_db(near) + 4.0 * loud - (1.0 if own else 0.0), 24.0, 110.0, randf_range(0.985, 1.02))
	if near < 0.97:
		_send("far_" + TAIL[kind], at, late, false, linear_to_db(1.0 - near) + 6.0 + 4.0 * loud, 30.0, KvGuns.HEARD * 2.2, randf_range(0.97, 1.03))
	if near > 0.03:                          # between walls it is short and hard, outside the whole lane speaks
		_answer(who, "tail_" + TAIL[kind], at, late + 0.012, own, linear_to_db(near) + 1.5 * loud - (7.0 if below else 1.0), 1.32 if below else 1.0)


func _covered(at: Vector3) -> bool:
	return is_inside_tree() and not get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at, at + Vector3(0, 6.0, 0), 1)).is_empty()


func _send(name_: String, at: Vector3, late: float, own: bool, db: float, size: float, most: float, pitch := 1.0) -> AudioStreamPlayer3D:
	var v := AudioStreamPlayer3D.new()
	v.stream = stream(name_)
	v.unit_size = size
	v.volume_db = db
	v.max_db = 6.0
	v.max_distance = most
	v.attenuation_filter_cutoff_hz = 20500.0      # what the air takes away is in the sound itself
	v.pitch_scale = pitch
	v.bus = KvSound.GUNS
	if own:
		v.bus = _own_bus()
		v.panning_strength = 0.25
	add_child(v)
	v.global_position = at
	v.finished.connect(v.queue_free)
	if late < 0.008:
		v.play()
	else:
		_later.append({"v": v, "s": late})
	return v


func _own_bus() -> String:
	var i := AudioServer.get_bus_index(OWN)
	var world := KvSound.bus(KvSound.WORLD)
	var guns := KvSound.bus(KvSound.GUNS)
	if i < 0:
		AudioServer.add_bus()
		i = AudioServer.bus_count - 1
		AudioServer.set_bus_name(i, OWN)
		AudioServer.set_bus_send(i, "Master")
		var limit := AudioEffectHardLimiter.new()
		limit.ceiling_db = -4.0             # the rain comes on top of it
		AudioServer.add_bus_effect(i, limit)
	AudioServer.set_bus_volume_db(i, AudioServer.get_bus_volume_db(guns) + AudioServer.get_bus_volume_db(world))
	AudioServer.set_bus_mute(i, AudioServer.is_bus_mute(guns) or AudioServer.is_bus_mute(world))
	return OWN


## One answer for a whole burst: the one before makes room for it.
func _answer(who: String, name_: String, at: Vector3, late: float, own: bool, db: float, pitch: float) -> void:
	var was: Variant = _tails.get(who)
	if is_instance_valid(was):
		var t := create_tween()
		t.tween_property(was, "volume_db", -40.0, 0.09)
		t.tween_callback((was as Node).queue_free)
	_tails[who] = _send(name_, at, late, own, db, 26.0, 120.0, pitch * randf_range(0.96, 1.04))


## Close to an ear: the crack of a ball that has missed.
func past(at: Vector3) -> void:
	if _flames.is_empty():
		return
	_send("past", at, 0.0, false, 4.0, 6.0, 40.0, randf_range(0.9, 1.15))


func hands(kind: String, what: String, at: Vector3, own: bool) -> void:
	if _flames.is_empty():
		return
	_send(hand(kind, what), at, 0.0, own, -7.0 if own else -4.0, 3.5, 30.0, randf_range(0.97, 1.03))


func dry(at: Vector3, own: bool) -> void:
	if _flames.is_empty():
		return
	_send("dry", at, 0.0, own, -6.0, 3.5, 25.0)


# ---------------------------------------------------------------- the flash

## `aimed` 0…1 from your own eye over the sights: then it stands low and small, and what you aim at stays in the picture.
func flash(at: Vector3, way: Vector3, loud: float, aimed := 0.0, tint := Color(1.0, 0.72, 0.38), flame := true, mouth := Callable()) -> void:
	if _flames.is_empty():
		return
	var f := _flames[_next]
	_next = (_next + 1) % _flames.size()
	f.s = 0.0
	f.seen = 0
	f.mouth = mouth
	f.full = 15.0 * loud * randf_range(0.8, 1.15)
	var l: OmniLight3D = f.light
	l.light_color = tint
	l.light_energy = f.full
	l.omni_range = 13.0 + 3.0 * loud
	l.global_position = at + way * 0.15
	l.visible = true
	var n: MeshInstance3D = f.flame
	n.visible = flame
	var big := randf_range(0.72, 1.25) * sqrt(loud) * lerpf(1.0, 0.62, aimed)
	f.big = big
	f.turn = randf() * TAU
	_stand(f, at, way)
	_hold_on.call_deferred()
	(f.mat as ShaderMaterial).set_shader_parameter("seed", randf())
	(f.mat as ShaderMaterial).set_shader_parameter("power", lerpf(6.0, 3.4, aimed))


func _stand(f: Dictionary, at: Vector3, way: Vector3) -> void:
	f.flame.global_transform = Transform3D(KvGuns._along(way).rotated(way, f.turn).scaled(Vector3.ONE * float(f.big)), at)


## Forward is y. Red of the colour says which drawing.
static func _fire() -> ArrayMesh:
	if not _mesh.has("fire"):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for s: Array in [[Vector3(0.085, 0, 0), Vector3(0, 0.16, 0), 0.155, 0.0], [Vector3(0, 0, 0.085), Vector3(0, 0.16, 0), 0.155, 0.0], [Vector3(0.17, 0, 0), Vector3(0, 0, 0.17), 0.015, 1.0], [Vector3(0.11, 0, 0), Vector3(0, 0, 0.11), 0.10, 1.0]]:
			for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				st.set_color(Color(s[3], 0, 0))
				st.set_uv(Vector2(0.5 + 0.5 * c.x, 0.5 + 0.5 * c.y))
				st.add_vertex(Vector3(0, s[2], 0) + (s[0] as Vector3) * c.x + (s[1] as Vector3) * c.y)
		_mesh.fire = st.commit()
	return _mesh.fire


## What is left in the air: out with the ball, slower at once, wider, and away with the wind. A shotgun fills the lane's width.
func smoke(at: Vector3, way: Vector3, loud: float, aimed := 0.0, mouth := Callable()) -> void:
	if _flames.is_empty():
		return
	var p := cloud(int(lerpf(10.0, 4.0, aimed) * loud) + 2, 1.5, Color(0.86, 0.85, 0.83, lerpf(0.42, 0.14, aimed)), lerpf(0.10, 0.07, aimed), 0.62 * sqrt(loud))
	p.direction = way
	p.spread = 13.0
	p.initial_velocity_min = 0.4
	p.initial_velocity_max = 5.0
	p.damping_min = 5.0
	p.damping_max = 8.0
	p.gravity = KvBody.wind * 0.35 + Vector3(0, 0.35, 0)
	add_child(p)
	p.global_position = at + way * 0.06
	_let_out.call_deferred(p.get_instance_id(), mouth)


## From where the barrel is when this picture is taken.
func _let_out(id: int, mouth: Callable) -> void:
	var p := instance_from_id(id) as CPUParticles3D
	if p == null:
		return
	var m: Array = mouth.call() if mouth.is_valid() else []
	if not m.is_empty():
		p.global_position = m[0] + m[1] * 0.06
		p.direction = m[1]
	p.emitting = true


## Smoke that has an edge like smoke, not like a ball. `n` pieces, `life` s, from … to m across.
static func cloud(n: int, life: float, c: Color, from: float, to: float) -> CPUParticles3D:
	var p := KvGuns._puff(n, life, c, from, to)
	if not _mesh.has("cloud"):
		var side := 128
		var img := Image.create(side, side, true, Image.FORMAT_RGBA8)
		var noise := FastNoiseLite.new()
		noise.seed = 5
		noise.frequency = 0.030
		noise.fractal_octaves = 5
		noise.domain_warp_enabled = true         # torn and drawn out, as smoke is
		noise.domain_warp_amplitude = 22.0
		noise.domain_warp_frequency = 0.022
		for y in side:
			for x in side:
				var q := Vector2(x + 0.5, y + 0.5) / side * 2.0 - Vector2.ONE
				var n_ := noise.get_noise_2d(x, y)
				var a := smoothstep(0.0, 1.0, 1.0 - q.length()) * smoothstep(-0.30, 0.42, n_ + 0.25 - 0.45 * q.length())
				img.set_pixel(x, y, Color(1, 1, 1, a))
		img.generate_mipmaps()
		var m: StandardMaterial3D = (p.mesh as QuadMesh).material.duplicate()
		m.albedo_texture = ImageTexture.create_from_image(img)
		m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
		m.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
		var quad := QuadMesh.new()
		quad.size = Vector2.ONE
		quad.material = m
		_mesh.cloud = quad
	p.mesh = _mesh.cloud
	p.layers = AIR
	p.angle_max = 360.0
	p.angular_velocity_min = -40.0
	p.angular_velocity_max = 40.0
	var size := Curve.new()                  # wide quickly, then slowly
	size.add_point(Vector2(0, from / to))
	size.add_point(Vector2(0.18, 0.55))
	size.add_point(Vector2(1, 1))
	p.scale_amount_curve = size
	return p


# ---------------------------------------------------------------- brass

## `at`: where the gun lets it out. `side`: to the right of the gun, `up` over it. `body_v`: how fast who fires moves.
func case(kind: String, at: Vector3, side: Vector3, up: Vector3, body_v := Vector3.ZERO, how := 1.0) -> void:
	if _flames.is_empty():
		return
	var k: Array = CASE[kind]
	if _cases.size() < CASES:
		var n_ := MeshInstance3D.new()
		n_.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n_.visibility_range_end = 14.0
		add_child(n_)
		_cases.append({"n": n_})
	var c := _cases[_last % _cases.size()] if _cases.size() == CASES else _cases[-1]
	_last += 1
	var n: MeshInstance3D = c.n
	n.mesh = _case(kind)
	n.global_transform = Transform3D(Basis.looking_at(side.cross(up), up), at)
	c.v = body_v + (side * randf_range(0.8, 1.15) + up * randf_range(0.45, 0.85) - side.cross(up) * randf_range(-0.05, 0.25)) * float(k[2]) * how
	c.turn = Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)).normalized()
	c.fast = randf_range(18.0, 34.0)
	c.moves = true
	c.hits = 0
	c.half = float(k[1])
	c.paper = k[3]
	c.s = 0.0
	n.visible = true


static func _case(kind: String) -> ArrayMesh:
	var k: Array = CASE[kind]
	var key := "case_%s" % kind
	if not _mesh.has(key):
		var m := ArrayMesh.new()
		var r: float = k[1]
		var long: float = k[0]
		var neck := 1.0 if long < 0.035 or k[3] else 0.66      # a rifle's case is narrow at its mouth
		var body: Array = [[0.0, 0.0], [0.0, r], [0.05, r], [0.05, r * 0.82], [0.09, r * 0.82], [0.12, r * 0.97], [0.72, r * 0.92], [0.82, r * neck], [1.0, r * neck], [1.0, r * neck * 0.84], [0.3, r * 0.5]]
		for part in (2 if k[3] else 1):
			var ring := body
			if k[3]:
				ring = body.slice(0, 6) + [[0.25, r * 0.97]] if part == 0 else [[0.25, r * 0.95], [1.0, r * 0.95], [1.0, r * 0.82], [0.3, r * 0.7]]
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			for i in ring.size() - 1:
				for j in 8:
					var q := []
					for p: Array in [[i, j], [i, j + 1], [i + 1, j + 1], [i + 1, j]]:
						var a: float = TAU * p[1] / 8.0
						q.append(Vector3(cos(a) * ring[p[0]][1], sin(a) * ring[p[0]][1], (0.5 - ring[p[0]][0]) * long))
					for t: int in [0, 2, 1, 0, 3, 2]:
						st.add_vertex(q[t])
			st.generate_normals()
			var mat := StandardMaterial3D.new()
			mat.albedo_color = Color(0.80, 0.58, 0.26) if part == 0 else Color(0.42, 0.07, 0.05)
			mat.metallic = 0.75 if part == 0 else 0.0
			mat.roughness = 0.28 if part == 0 else 0.6
			mat.cull_mode = BaseMaterial3D.CULL_DISABLED
			st.set_material(mat)
			st.commit(m)
		_mesh[key] = m
	return _mesh[key]


func _fall(dt: float) -> void:
	var space: PhysicsDirectSpaceState3D = null
	for c: Dictionary in _cases:
		if not c.get("moves", false):
			continue
		if space == null:
			space = get_world_3d().direct_space_state
		var n: MeshInstance3D = c.n
		c.s += dt
		c.v += Vector3(0, -9.8, 0) * dt
		var from := n.global_position
		var to: Vector3 = from + c.v * dt
		var h := {}
		if c.s > 0.05:                        # not in the hand it comes from
			h = space.intersect_ray(PhysicsRayQueryParameters3D.create(from, to + (c.v as Vector3).normalized() * float(c.half), 1))
		n.global_basis = n.global_basis.rotated(c.turn, c.fast * dt).orthonormalized()
		if h.is_empty():
			n.global_position = to
			if c.s > 4.0:
				c.moves = false
				n.visible = false
			continue
		var out: Vector3 = h.normal
		n.global_position = h.position + out * float(c.half)
		if int(c.hits) == 0 and out.y > 0.5:      # the sound holds all its little touches
			_send("paper_0" if c.paper else "brass_%d" % (randi() % 3), n.global_position, 0.0, false, -13.0, 2.0, 12.0, randf_range(0.88, 1.12))
		c.hits += 1
		c.v = (c.v as Vector3).bounce(out) * randf_range(0.26, 0.42) + Vector3(randf_range(-0.3, 0.3), 0, randf_range(-0.3, 0.3))
		c.fast *= 0.6
		c.turn = Vector3(randf_range(-1, 1), randf_range(-0.3, 0.3), randf_range(-1, 1)).normalized()
		if out.y > 0.5 and ((c.v as Vector3).length() < 0.55 or int(c.hits) > 5):      # it lies on its side now
			c.moves = false
			var flat := Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU).slide(out).normalized()
			n.global_basis = Basis.looking_at(flat, out)


# ---------------------------------------------------------------- the barrel afterwards

## Each shot makes it hotter. When the burst is over it smokes. `mouth`: () -> Vector3, INF when there is none.
func heat(who: String, much: float, mouth: Callable) -> void:
	if _flames.is_empty():
		return
	var h: Dictionary = _heat.get(who, {"t": 0.0, "since": 0.0})
	h.t = minf(float(h.t) + much, 1.0)
	h.since = 0.0
	h.mouth = mouth
	_heat[who] = h


func _smoke(dt: float) -> void:
	for who: String in _heat.keys():
		var h: Dictionary = _heat[who]
		h.since += dt
		var on: bool = float(h.t) > 0.22 and float(h.since) > 0.16 and (h.mouth as Callable).is_valid()
		var at: Vector3 = h.mouth.call() if on else Vector3.INF
		on = on and at.is_finite()
		if on and not h.has("p"):
			var p := cloud(16, 1.5, Color(0.80, 0.80, 0.78, 0.45), 0.012, 0.13)
			for q: Dictionary in p.finished.get_connections():      # it stays and is lit again
				p.finished.disconnect(q.callable)
			p.one_shot = false
			p.explosiveness = 0.0
			p.emitting = false
			p.direction = Vector3.UP
			p.spread = 9.0
			p.initial_velocity_min = 0.10
			p.initial_velocity_max = 0.24
			add_child(p)
			h.p = p
		if h.has("p"):
			var p: CPUParticles3D = h.p
			p.emitting = on
			p.gravity = KvBody.wind * 0.10 + Vector3(0, 0.22, 0)
			if on:
				p.global_position = at
		if h.since > 0.16:
			h.t = maxf(float(h.t) - dt * 0.42, 0.0)
		if h.since > 4.0:
			if h.has("p"):
				h.p.queue_free()
			_heat.erase(who)


## The gun jumps and is still coming up: the fire stays at its mouth. Called at the end of a picture, when the hands have moved.
func _hold_on() -> void:
	for f: Dictionary in _flames:
		if f.flame.visible and (f.mouth as Callable).is_valid():
			var m: Array = f.mouth.call()
			if not m.is_empty():
				_stand(f, m[0], m[1])


func _process(dt: float) -> void:
	for l: Dictionary in _later.duplicate():
		l.s -= dt
		if l.s <= 0.0:
			_later.erase(l)
			if is_instance_valid(l.v):
				l.v.play()
	# out after 0.045 s, but never before two pictures have shown it: a slow phone sees it too
	for f: Dictionary in _flames:
		if f.seen > 8 and f.s > 1.0:
			continue
		f.s += dt
		f.seen += 1
		if f.seen <= 2 or f.s < 0.045:
			continue
		f.flame.visible = false
		f.light.light_energy = f.full * clampf(1.0 - (f.s - 0.045) / 0.08, 0.0, 1.0)
		if f.light.light_energy <= 0.0:
			f.light.visible = false
	_hold_on.call_deferred()
	_fall(minf(dt, 0.05))
	_smoke(dt)
