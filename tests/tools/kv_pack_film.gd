extends Node3D
## The wolves and the snow leopard (K-46) on the bear's mountain at night, as somebody there would see them:
##   … --write-movie film.avi res://tests/tools/kv_pack_film.tscn -- [--tier 1]
##   … -- --shots "3.5,a;5,b" --out <dir>          pictures at these seconds
## Staged: where each one goes and when it does something. Their steps, bodies and the ground are what a night would have.

const N := "bear"
const FIELD := Vector2(3.0, 221.0)
const WALL := Vector3(-13.5, 38.5, 168.0)
const WAY := Vector3(-19.4, 34.0, 168.6)
const SCENES := [0.0, 8.0, 16.5, 23.5, 33.0, 38.5]

var _m: KvMountain
var _who := KvRunner.new()
var _cam := Camera3D.new()
var _lamp := OmniLight3D.new()
var _tracks := KvTracks.new()
var _pack: Array[KvBeast] = []
var _cat: KvBeast
var _pos := {}
var _yaw := {}
var _v := {}
var _s := 0.0
var _scene := -1
var _ready_ := false
var _pics := false
var _from := Vector3.ZERO
var _to := Vector3.ZERO


func _ready() -> void:
	var a: Dictionary = preload("res://game/core/cmdline.gd").current()
	Graphics.force_tier(int(a.get("tier", 1)))
	Graphics.set_process(false)
	KvSurfaces.unpack = true
	_m = KvMountain.make(N, 1 | 1 << (KvWalker.FEET_LAYER - 1))
	add_child(_m)
	_night()
	add_child(_tracks)
	_tracks.up_at = func(x: float, z: float) -> Vector3:
		var h := ground(x, z)
		return Vector3(h - ground(x + 0.4, z), 0.4, h - ground(x, z + 0.4)).normalized()
	_who.who = "gopi"
	add_child(_who)
	_who.set_physics_process(false)
	_lamp.light_color = Color(1.0, 0.68, 0.38)
	_lamp.light_energy = 1.7
	_lamp.omni_range = 15.0
	_lamp.shadow_enabled = true
	add_child(_lamp)
	_cam.far = 900.0
	add_child(_cam)
	_cam.make_current()
	for i in 3:
		await get_tree().physics_frame
	for i in 5:
		_pack.append(_new("wolf", i))
	_cat = _new("leopard", 0)
	_ready_ = true
	if a.has("shots"):
		_pictures(str(a.shots), str(a.get("out", "user://")))


func _new(kind: String, which: int) -> KvBeast:
	var b := KvBeast.make(kind, which)
	add_child(b)
	b.ground = ground
	b.hide()
	b.steps.connect(func(p: Vector3, front: bool) -> void:
		if not b.visible:
			return
		if KvMountain.snow_at(N, p.x, p.y, p.z) > 0.3:
			_tracks.paw(p, b.rotation.y, 0.11 if front else 0.095, 0.07)
		_say("run" if b.speed > 4.0 else "step", p, -12.0 if kind == "wolf" else -20.0))
	return b


func ground(x: float, z: float) -> float:
	var r := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x, 260, z), Vector3(x, -9, z), 1))
	return 0.0 if r.is_empty() else r.position.y


func on(x: float, z: float, up := 0.0) -> Vector3:
	return Vector3(x, ground(x, z) + up, z)


func _say(n: String, p: Vector3, db: float) -> void:
	var s := AudioStreamPlayer3D.new()
	s.stream = KvBeastVoice.sound(n)
	s.volume_db = db - 9.0
	s.unit_size = 9.0
	s.pitch_scale = randf_range(0.96, 1.04) if not n.begins_with("howl") else 1.0
	add_child(s)
	s.global_position = p
	s.play()
	s.finished.connect(s.queue_free)


func _stand(b: KvBeast, p: Vector3, yaw: float, v := 0.0) -> void:
	b.show()
	b.act("none")
	b.stalks = 0.0
	b.look_at_ = Vector3.INF
	_pos[b] = p
	_yaw[b] = yaw
	_v[b] = v
	b.put(p, yaw)


static func toward(a: Vector3, b: Vector3) -> float:
	return atan2(a.x - b.x, a.z - b.z)


## It turns towards `to` as fast as it can, and goes on at `v`.
func _drive(b: KvBeast, to: Vector3, v: float, dt: float) -> void:
	var p: Vector3 = _pos[b]
	_v[b] = move_toward(_v[b], v, dt * 5.0)
	if v > 0.0:
		var turn := angle_difference(_yaw[b], toward(p, to))
		_yaw[b] += clampf(turn, -2.4 * dt, 2.4 * dt)
	p += Basis(Vector3.UP, _yaw[b]) * Vector3(0, 0, -_v[b]) * dt
	p.y = ground(p.x, p.z)
	_pos[b] = p
	b.go(dt, p, _yaw[b])


func _process(dt: float) -> void:
	if not _ready_:
		return
	_s += dt
	var n := SCENES.size() - 2
	while n > 0 and _s < SCENES[n]:
		n -= 1
	var t: float = _s - SCENES[n]
	var new := n != _scene
	_scene = n
	var was := t - dt
	var now := func(at: float) -> bool: return was < at and t >= at
	var me := on(FIELD.x, FIELD.y)
	if new:
		for b: KvBeast in _pack + [_cat]:
			b.hide()
		_who.visible = n != 2
	var eye := Vector3.ZERO
	var to := Vector3.ZERO
	_cam.fov = 58.0
	match n:
		0:                                          # one stands with a lantern. Then there are five
			var ahead := Vector2(0.35, -0.94)
			if new:
				_who.place(me + Vector3.UP * 0.05, atan2(-ahead.x, -ahead.y))
				for i in 5:
					var side: float = [-1.6, 1.5, -4.4, 4.1, 0.2][i]
					var far: float = [7.6, 8.6, 9.8, 10.6, 12.2][i]
					var q := FIELD + ahead * far + Vector2(-ahead.y, ahead.x) * side
					_stand(_pack[i], on(q.x, q.y), toward(on(q.x, q.y), me) + [0.35, -0.3, -0.7, 0.6, 0.0][i])
			var order := [4, 2, 1, 3, 0]
			for i in 5:
				var b := _pack[order[i]]
				b.look_at_ = me + Vector3.UP * 1.5
				if now.call([0.7, 1.9, 2.9, 3.6, 99.0][i]):
					b.act("howl")
					_say("howl%d" % [2, 0, 3, 1, 0][i], b.global_position + Vector3.UP, 3.0)
				var goes: bool = order[i] == 0 and t > 4.0 or t > 6.6
				_drive(b, me + Vector3(5.0 if i % 2 else -5.0, 0, 0), 1.05 if goes else 0.0, dt)
			var back := Vector3(-ahead.x, 0, -ahead.y)
			eye = me + back * (2.5 - 0.05 * t) + Vector3(-0.85, 1.75, 0)
			to = me - back * 6.0 + Vector3(0, 0.75, 0)
			to.y = ground(to.x, to.z) + 0.75
		1:                                          # they go round, and count
			for i in 5:
				var b := _pack[i]
				var r: float = 4.4 + 0.75 * (i % 3)
				var a: float = 2.35 - i * 0.62
				if new:
					var q := on(FIELD.x + cos(a) * r, FIELD.y + sin(a) * r)
					_stand(b, q, toward(q, on(FIELD.x + cos(a + 0.3) * r, FIELD.y + sin(a + 0.3) * r)), 2.4)
					for k in 40:
						_drive(b, _ahead_on_ring(b, r), 2.4, 1.0 / 60.0)
				b.look_at_ = me + Vector3.UP * 1.4
				_drive(b, _ahead_on_ring(b, r), 2.4 + 0.15 * sin(t + i) if not (i == 1 and t > 5.2) else 0.0, dt)
				if i == 1 and now.call(6.0):
					b.act("snarl")
					_say("snarl", b.global_position + Vector3.UP, 2.0)
				if now.call(0.6 + i * 1.1):
					_say("pant", b.global_position + Vector3.UP, -8.0)
			eye = on(FIELD.x + 5.6, FIELD.y + 3.3, 0.80)
			to = me + Vector3(0, 0.75, 0)
			_cam.fov = 52.0
		2:                                          # it comes at you
			var b := _pack[0]
			var other := _pack[3]
			var line := Vector3(0.25, 0, 1).normalized()
			if new:
				var q := me - line * 5.6
				_stand(b, on(q.x, q.z), toward(q, me))
				q = me - line * 6.8 + Vector3(2.4, 0, 0)
				_stand(other, on(q.x, q.z), toward(q, me))
			eye = on(me.x + line.x * 0.6 + 0.3, me.z + line.z * 0.6, 0.80)
			for w: KvBeast in [b, other]:
				w.look_at_ = eye
				w.stalks = 1.0
			if now.call(0.4):
				_say("growl", b.global_position, 3.0)
			if now.call(2.4):
				b.act("snarl")
				_say("snarl", b.global_position, 5.0)
			if now.call(4.0):
				b.act("leap")
				_from = _pos[b]
				_to = on(me.x - line.x * 1.15, me.z - line.z * 1.15)
			if now.call(4.0 + KvBeast.CROUCH_S):
				_say("snarl", b.global_position, 6.0)
			if now.call(4.0 + KvBeast.CROUCH_S + KvBeast.FLIES_S):
				_say("thump", _to, 4.0)
			if now.call(5.6):
				b.act("bite")
			if now.call(5.6 + KvBeast.BITES_S):
				_say("snap", b.global_position + Vector3.UP, 6.0)
			if b.doing == "leap":
				_pos[b] = KvBeast.flight(_from, _to, b.did + dt)
				b.go(dt, _pos[b], _yaw[b])
			else:
				_drive(b, me, 0.62 if t < 2.3 else 0.0, dt)
			_drive(other, me, 0.5 if t < 3.6 else 0.0, dt)
			to = b.global_position + Vector3(0, 0.66, 0)
			eye += line * 0.45 * smoothstep(4.4, 5.0, t)
			_cam.fov = 50.0
		3:                                          # above you, never behind
			if new:
				_who.place(WAY + Vector3(-0.4, 0.05, 1.6), 0.5)
				var y := toward(WALL, WAY)
				_stand(_cat, _edge(), y + 0.35)
				_cat.act("lie")
				for i in 90:
					_cat.go(1.0 / 30.0, _pos[_cat], _yaw[_cat])
				_from = _pos[_cat]
				_to = on(WAY.x + 0.4, WAY.z - 2.4)
			_cat.look_at_ = _who.look.global_position + Vector3.UP * 1.5
			if now.call(3.4):
				_cat.act("none")
			if now.call(5.4):
				_cat.stalks = 1.0
			if now.call(6.2):
				_say("hiss", _cat.global_position, 2.0)
			if now.call(6.9):
				_cat.stalks = 0.0
				_cat.act("leap")
			if now.call(6.9 + KvBeast.CROUCH_S + KvBeast.FLIES_S):
				_say("thump", _to, 2.0)
			_yaw[_cat] = lerp_angle(_yaw[_cat], toward(_from, _to), clampf(dt * 2.5, 0.0, 1.0) if t > 4.2 else 0.0)
			if _cat.doing == "leap":
				_pos[_cat] = KvBeast.flight(_from, _to, _cat.did + dt)
			_cat.go(dt, _pos[_cat], _yaw[_cat])
			eye = Vector3(WAY.x - 1.3, WAY.y + 1.7, WAY.z + 2.6)
			to = _cat.global_position + Vector3(0, 0.35, 0)
			_cam.fov = lerpf(24.0, 60.0, smoothstep(6.4, 7.5, t))
		4:                                          # and there it is
			if new:
				_stand(_cat, on(WAY.x + 0.4, WAY.z - 2.4), toward(Vector3(WAY.x + 0.4, 0, WAY.z - 2.4), Vector3(WAY.x - 0.9, 0, WAY.z + 0.5)))
				_cat.act("none")
				for i in 60:
					_cat.go(1.0 / 30.0, _pos[_cat], _yaw[_cat])
				_who.visible = false
			eye = Vector3(WAY.x - 0.6, 0, WAY.z - 0.45)
			eye.y = ground(eye.x, eye.z) + 0.95
			_cat.look_at_ = eye
			if now.call(1.6):
				_cat.act("snarl")
				_say("yowl", _cat.global_position + Vector3.UP * 0.6, 4.0)
			_cat.go(dt, _pos[_cat], _yaw[_cat])
			to = _cat.global_position + Basis(Vector3.UP, _yaw[_cat]) * Vector3(0, 0.52, -0.5)
			_cam.fov = 46.0
	if _s >= SCENES[-1] and not _pics:
		get_tree().quit()
	_lamp.global_position = _who.look.global_position + Vector3(0.0, 1.05, 0.0) + Basis(Vector3.UP, _who.facing) * Vector3(-0.45, 0, -0.35)
	if n == 2 or n == 4:
		_lamp.global_position = eye + Vector3(-0.55, -0.15, 0.1)
	_cam.look_at_from_position(eye + Vector3(sin(_s * 0.9) * 0.012, sin(_s * 1.3) * 0.010, 0), to if new else (_cam.get_meta("to", to) as Vector3).lerp(to, 1.0 - exp(-dt * 9.0)))
	_cam.set_meta("to", to if new else (_cam.get_meta("to", to) as Vector3).lerp(to, 1.0 - exp(-dt * 9.0)))


## The last point of the ledge before it falls away.
func _edge() -> Vector3:
	var on_ := WALL
	for i in 40:
		var p := WALL.lerp(WAY, i / 40.0)
		p.y = ground(p.x, p.z)
		if p.y < WALL.y - 0.7:
			break
		on_ = p
	return on_


func _ahead_on_ring(b: KvBeast, r: float) -> Vector3:
	var p: Vector3 = _pos[b]
	var a := atan2(p.z - FIELD.y, p.x - FIELD.x) + 0.42
	return Vector3(FIELD.x + cos(a) * r, 0, FIELD.y + sin(a) * r)


func _night() -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-34, 58, 0)
	sun.light_color = Color(0.60, 0.72, 1.0)
	sun.light_energy = 0.24
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 60.0
	add_child(sun)
	var e := WorldEnvironment.new()
	e.environment = Environment.new()
	e.environment.background_mode = Environment.BG_COLOR
	e.environment.background_color = Color(0.030, 0.042, 0.066)
	e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.environment.ambient_light_color = Color(0.62, 0.72, 0.86)
	e.environment.ambient_light_energy = 0.27
	e.environment.tonemap_mode = Environment.TONE_MAPPER_ACES
	add_child(e)
	KvMountain.skin(N).set_shader_parameter("fog_colour", Vector3(0.022, 0.030, 0.045))
	KvMountain.skin(N).set_shader_parameter("fog_thick", 0.016)


func _pictures(shots: String, out: String) -> void:
	_pics = true
	for q: String in shots.split(";"):
		var p := q.split(",")
		while _s < float(p[0]):
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(out.path_join(p[1] + ".png"))
		print("%s at %.1f s, draws %d" % [p[1], _s, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
	get_tree().quit()
