extends Node3D
## The White Bear walks past (K-45), in grey daylight, to look at its body and its walk:
##   … --fixed-fps 30 --write-movie film.avi res://tests/tools/kv_bear_film.tscn
##   --night 1: over a snow field at night, by the light of a lantern on the ground and a pale sky
##   or pictures: -- --out <dir> [--from side|front|back|top]
##   --night 1 --story 1: all its moves, one after the other, as somebody there would see and hear them
##   its moves as pictures: --out <dir> --moves "stand:0.4,1.5;run:0,0.1;strike_right:0.24,0.45" [--from side]
## What stands beside it is a post of 1 m with a mark each 25 cm.

const FROM := {"side": Vector3(5.2, 1.3, 0.2), "front": Vector3(2.2, 1.2, -4.4), "back": Vector3(-2.6, 1.7, 4.2), "head": Vector3(1.7, 1.25, -2.6), "top": Vector3(3.0, 4.2, 1.0), "mouth": Vector3(0.95, 0.98, -2.6)}
const V := 1.15

var _bear: KvBear
var _cam := Camera3D.new()
var _s := 0.0
var _dark := false
var _out := ""
var _pics: Array = []
var _story := false
var _scene := -1
var _at := Vector3.ZERO
var _yaw := 0.0
var _v := 0.0
var _shake := 0.0


func _ready() -> void:
	var a: Dictionary = preload("res://game/core/cmdline.gd").current()
	Graphics.set_process(false)
	_out = str(a.get("out", ""))
	if a.has("tier"):
		Graphics.force_tier(int(a.tier))
	_bear = KvBear.new()
	var l := DirectionalLight3D.new()
	l.rotation_degrees = Vector3(-42, 60, 0)
	l.light_energy = 0.9
	l.shadow_enabled = true
	l.directional_shadow_max_distance = 30
	add_child(l)
	var e := WorldEnvironment.new()
	e.environment = Environment.new()
	e.environment.background_mode = Environment.BG_COLOR
	e.environment.background_color = Color(0.40, 0.45, 0.50)
	e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.environment.ambient_light_color = Color(0.62, 0.70, 0.80)
	e.environment.ambient_light_energy = 0.55
	add_child(e)
	var g := MeshInstance3D.new()
	g.mesh = PlaneMesh.new()
	g.mesh.size = Vector2(80, 80)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.27, 0.28, 0.30)
	g.material_override = m
	add_child(g)
	for i in 16:                             # lines on the ground, each metre: one sees that no paw slides
		var line := MeshInstance3D.new()
		line.mesh = BoxMesh.new()
		line.mesh.size = Vector3(3.0, 0.004, 0.02)
		line.position = Vector3(0, 0.002, 4.0 - i)
		add_child(line)
	if a.has("night"):
		_night(l, e.environment, g)
	add_child(_bear)
	_bear.put(Vector3(0, 0, 4.0), 0.0)
	print("tier %d, %d faces in one draw, and %d for its shadow" % [Graphics.tier, _bear.skin.mesh.surface_get_array_index_len(0) / 3, _bear.shade.mesh.surface_get_array_index_len(0) / 3])
	_cam.fov = 38
	add_child(_cam)
	if a.has("story"):
		_story = true
		_bear.steps.connect(func(p: Vector3, _front: bool) -> void:
			_say("run" if _v > 3.0 else "step", p, -4.0 if _v > 3.0 else -12.0)
			_shake = maxf(_shake, (0.030 if _v > 3.0 else 0.006) * clampf(5.0 / p.distance_to(_cam.global_position), 0.0, 1.5)))
		_bear.breathes.connect(func(out: bool) -> void:
			if out:
				_say("breath", _bear.to_global(_bear._nose), -12.0))
	if a.has("moves"):
		_moves(str(a.moves), str(a.get("from", "front")))
		return
	if _out != "":
		_pictures(str(a.get("from", "side,front,back,head")).split(","))


func _process(dt: float) -> void:
	if _out != "":
		return
	if _story:
		_tell(dt)
		return
	_s += dt
	var z := 4.0 - V * maxf(_s - 0.6, 0.0)
	if _s < 17.0:
		_bear.go(dt, Vector3(0, 0, maxf(z, -12.0)), 0.0)
	else:
		get_tree().quit()
	if _dark:
		_by_the_lantern()
		return
	var n := ["side", "front", "back"][mini(int(_s / 6.0), 2)] as String
	_view(n)


## One stands still at the edge of the lantern's light, and it walks by, 2.5 m away.
func _by_the_lantern() -> void:
	var at := _bear.global_position
	var eye := Vector3(2.7, hill(2.7, -4.6) + 1.35, -4.6)
	var to := at + Vector3(0, 0.95, lerpf(-1.0, 0.0, smoothstep(-2.0, -5.0, at.z)))
	_cam.fov = 46
	_cam.look_at_from_position(eye + Vector3(sin(_s * 0.9) * 0.012, sin(_s * 1.3) * 0.010, 0), to)
	_bear.look_at_ = eye if _s > 5.5 and _s < 9.0 else Vector3.INF


func _view(n: String) -> void:
	var at := _bear.global_position
	if n == "mouth":
		_cam.look_at_from_position(at + FROM[n], at + Vector3(0, 0.92, -1.55))
		return
	_cam.look_at_from_position(at + FROM[n], at + Vector3(0, 0.75 if n != "head" else 0.95, -0.15 if n != "head" else -1.2))


func _pictures(from: PackedStringArray) -> void:
	set_process(false)
	for n in from:
		_bear.put(Vector3(0, 0, 4.0), 0.0)
		var z := 4.0
		for i in 100:
			z -= V / 30.0
			_bear.go(1.0 / 30.0, Vector3(0, 0, z), 0.0)
		for k in 6:
			for i in 8:
				z -= V / 30.0
				_bear.go(1.0 / 30.0, Vector3(0, 0, z), 0.0)
			_view(n)
			for i in 2:
				await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(_out.path_join("%s%d.png" % [n, k]))
	get_tree().quit()


## Each move at these seconds. "run" is at 9 m/s, "trot" at 4: the seconds then are a part of one round of steps.
func _moves(what: String, from: String) -> void:
	set_process(false)
	var post := MeshInstance3D.new()                 # 2.6 m high
	post.mesh = BoxMesh.new()
	post.mesh.size = Vector3(0.05, 2.6, 0.05)
	post.position = Vector3(-1.3, 1.3, 0.3)
	add_child(post)
	for one in what.split(";"):
		var n := one.get_slice(":", 0)
		_bear.act("none")
		_bear.put(Vector3.ZERO, 0.0)
		for i in 90:
			_bear.go(1.0 / 30.0, Vector3.ZERO, 0.0)
		var v: float = {"run": 9.0, "trot": 4.0, "flee": 9.0}.get(n, 0.0)
		var z := 0.0
		for i in 60 if v > 0.0 else 0:
			z -= v / 30.0
			_bear.go(1.0 / 30.0, Vector3(0, 0, z), 0.0)
		if KvBear.ACTS.has(n):
			_bear.look_at_ = Vector3(0.1, 0.18, z - 1.75) if n == "smell" else Vector3.INF
			_bear.act(n)
		var t := 0.0
		for s in one.get_slice(":", 1).split(","):
			while t < float(s) - 0.001:
				t += 1.0 / 60.0
				z -= v / 60.0
				_bear.go(1.0 / 60.0, Vector3(0, 0, z), 0.0)
			post.position.z = z + 0.3
			_view(from)
			if n == "stand":
				_cam.look_at_from_position(_bear.global_position + FROM[from] * 1.25 + Vector3(0, 0.4, 0), _bear.global_position + Vector3(0, 1.25, 0))
			for i in 2:
				await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(_out.path_join("%s_%s_%s.png" % [n, from, s]))
	get_tree().quit()


func _say(n: String, p: Vector3, db: float) -> void:
	var s := AudioStreamPlayer3D.new()
	s.stream = KvBearVoice.sound(n)
	s.volume_db = db
	s.unit_size = 6.0
	s.pitch_scale = randf_range(0.94, 1.06)
	add_child(s)
	s.global_position = p
	s.play()
	s.finished.connect(s.queue_free)


## [from second, what]: each begins as if one had blinked.
const SCENES := [0.0, 7.6, 11.0, 18.6, 23.0, 27.6]


func _tell(dt: float) -> void:
	_s += dt
	var n := SCENES.size() - 1
	while _s < SCENES[n]:
		n -= 1
	var t: float = _s - SCENES[n]
	var new := n != _scene
	var was := t - dt
	var now := func(s: float) -> bool: return was < s and t >= s
	_scene = n
	var eye := _cam.global_position
	var to := Vector3.ZERO
	_cam.fov = 50
	_v = 0.0
	match n:
		0:                                   # out of the dark, up on its hind legs, and it shouts
			if new:
				_at = Vector3(0.4, 0, 6.6)
				_yaw = 0.0
				_bear.put(_at, _yaw)
			_v = 1.5 * (1.0 - smoothstep(2.9, 3.5, t))
			if now.call(3.7):
				_bear.act("stand")
				_say("huff", _at + Vector3(0, 1, -1), 0.0)
			if now.call(4.7):
				_say("roar", _at + Vector3(0, 2.4, 0), 6.0)
			eye = Vector3(1.9, hill(1.9, -3.4) + 1.35, -3.4)
			to = _at + Vector3(0, lerpf(1.0, 1.75, smoothstep(3.8, 4.8, t) - smoothstep(6.6, 7.3, t)), -0.6)
			_bear.look_at_ = eye if t > 2.0 else Vector3.INF
		1:                                   # it runs, one stands beside its way
			if new:
				_at = Vector3(0, 0, 17.0)
				_bear.put(_at, 0.0)
				_bear.look_at_ = Vector3.INF
				for i in 30:
					_at.z -= 9.0 / 30.0 * 0.4
					_bear.go(1.0 / 30.0, _at, 0.0)
			_v = 9.0
			eye = Vector3(2.8, hill(2.8, -1.5) + 1.3, -1.5)
			to = _at + Vector3(0, 0.75, -0.4)
		2:                                   # one lies still: it comes, smells one's face, and goes on
			if new:
				_at = Vector3(0.15, 0, 3.4)
				_yaw = 0.0
				_bear.put(_at, 0.0)
			eye = Vector3(0.0, hill(0, -1.2) + 0.22, -1.2)
			var stop := 0.72
			_v = 1.0 if _at.z > stop and t < 5.0 else 0.0
			_bear.look_at_ = eye + Vector3(0.06, 0.13, 0.40)
			if now.call(3.0):
				_bear.act("smell")
			for s: float in [3.8, 5.0, 6.0]:
				if now.call(s):
					_say("sniff", eye + Vector3(0, 0.2, 0.4), 0.0)
			to = Vector3(0.10, lerpf(0.72, 0.62, smoothstep(3.0, 4.0, t)), 0.4)
			_cam.fov = 66
		3:                                   # it strikes
			if new:
				_at = Vector3(0.1, 0, 0.2)
				_bear.act("none")
				_bear.put(_at, 0.0)
			if now.call(0.2):
				_say("growl", _at + Vector3(0, 1, -1.2), 2.0)
				_bear.act("growl")
			if now.call(1.9):
				_bear.act("strike_right")
				_say("roar", _at + Vector3(0, 1, -1.2), 4.0)
			if now.call(3.05):
				_bear.act("strike_left")
			eye = Vector3(1.6, hill(1.6, -3.1) + 1.25, -3.1)
			_bear.look_at_ = eye
			to = _at + Vector3(0, 0.95, -0.8)
		4:                                   # hit, it turns and runs
			if new:
				_at = Vector3(0, 0, -1.0)
				_yaw = 0.0
				_bear.act("none")
				_bear.put(_at, 0.0)
				_bear.look_at_ = Vector3.INF
			if now.call(0.5):
				_bear.act("hit_right")
				_say("huff", _at + Vector3(0, 1, -1), 4.0)
			if now.call(1.2):
				_bear.act("flee")
			_yaw = PI * 0.93 * smoothstep(1.1, 2.7, t)
			_v = 8.5 * smoothstep(1.7, 3.2, t) + 1.4 * smoothstep(1.1, 1.4, t) * (1.0 - smoothstep(1.7, 3.2, t))
			eye = Vector3(3.0, hill(3.0, -3.0) + 1.35, -3.0)
			to = _at + Vector3(0, 0.8, 0)
		5:                                   # it sleeps
			if new:
				_at = Vector3(0, 0, 0)
				_bear.put(_at, 0.35)
				_yaw = 0.35
				_bear.act("sleep")
				for i in 120:
					_bear.go(1.0 / 30.0, _at, _yaw)
			eye = Vector3(lerpf(2.1, 1.2, t / 6.0), 0, -2.9)
			eye.y = hill(eye.x, eye.z) + 1.0
			to = _at + Vector3(0, 0.42, -0.5)
			if t > 6.0:
				get_tree().quit()
	if _v > 0.0:
		_at += Basis(Vector3.UP, _yaw) * Vector3(0, 0, -_v) * dt
	_bear.go(dt, _at, _yaw)
	_shake *= exp(-dt * 7.0)
	eye += Vector3(sin(_s * 0.9) * 0.012, sin(_s * 1.3) * 0.010, 0) + Vector3(sin(_s * 61.0), sin(_s * 73.0), 0) * _shake
	to.y += hill(to.x, to.z)
	_cam.look_at_from_position(eye, to if new or _s < 0.1 else to)


static func hill(x: float, z: float) -> float:
	return 0.16 * sin(x * 0.7 + z * 0.35) + 0.12 * sin(z * 0.9 - x * 0.3) + 0.02 * sin(x * 4.1) * sin(z * 3.7)


func _night(l: DirectionalLight3D, e: Environment, g: MeshInstance3D) -> void:
	_dark = true
	for c in get_children():
		if c is MeshInstance3D and c != g:
			c.hide()
	_bear.ground = hill
	l.light_color = Color(0.62, 0.74, 1.0)
	l.light_energy = 0.20
	e.background_color = Color(0.020, 0.028, 0.045)
	e.ambient_light_color = Color(0.40, 0.52, 0.80)
	e.ambient_light_energy = 0.12
	e.fog_enabled = true
	e.fog_light_color = Color(0.035, 0.050, 0.080)
	e.fog_density = 0.035
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 160
	for i in n + 1:
		for k in n + 1:
			var x := (i - n / 2) * 0.35
			var z := (k - n / 2) * 0.35
			st.set_normal(Vector3(hill(x - 0.1, z) - hill(x + 0.1, z), 0.2, hill(x, z - 0.1) - hill(x, z + 0.1)).normalized())
			st.add_vertex(Vector3(x, hill(x, z), z))
	for i in n:
		for k in n:
			var q := i * (n + 1) + k
			for w in [q, q + n + 1, q + 1, q + 1, q + n + 1, q + n + 2]:
				st.add_index(w)
	g.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.80, 0.84, 0.90)
	m.roughness = 0.9
	g.material_override = m
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(2.6, 1.1, -3.6)
	lamp.light_color = Color(1.0, 0.62, 0.30)
	lamp.light_energy = 1.1
	lamp.omni_range = 9.0
	lamp.shadow_enabled = true
	add_child(lamp)
	var snow := CPUParticles3D.new()
	snow.amount = 700
	snow.lifetime = 5.0
	snow.preprocess = 5.0
	snow.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	snow.emission_box_extents = Vector3(9, 0.5, 14)
	snow.position = Vector3(0, 5, -4)
	snow.direction = Vector3(-0.5, -1, 0.2)
	snow.spread = 12
	snow.gravity = Vector3(-0.3, -0.2, 0)
	snow.initial_velocity_min = 0.9
	snow.initial_velocity_max = 1.6
	var flake := SphereMesh.new()
	flake.radius = 0.010
	flake.height = 0.020
	flake.radial_segments = 4
	flake.rings = 2
	snow.mesh = flake
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(0.9, 0.93, 1.0)
	snow.material_override = fm
	add_child(snow)
