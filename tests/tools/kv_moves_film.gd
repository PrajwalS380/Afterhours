extends Node3D
## What a mountain does (K-44), on the bear's mountain, to somebody who walks there as computer players do:
##   … --write-movie film.avi res://tests/tools/kv_moves_film.tscn -- --move steps|crevasse|avalanche|stones|ice [--tier 1] [--seconds 12]
##   … -- --move avalanche --shots "3.5,a;5,b" --out <dir>          pictures at these seconds
## Staged: the moment each thing begins, and nobody is hurt.

const N := "bear"
## where the figure starts on its way (m along it), when the thing begins (s), how fast it goes
const STAGE := {
	"steps": {"way": "long", "from": 306.0, "to": 332.0},
	"crevasse": {"way": "long", "from": 147.0, "to": 200.0},
	"ice": {"way": "steep", "from": 56.0, "to": 140.0},
	"avalanche": {"way": "long", "from": 189.0, "to": 275.0, "top": Vector2(-122, 34)},
	"stones": {"way": "long", "from": 332.6, "to": 369.3},
}

var _m: KvMountain
var _who := KvRunner.new()
var _cam := Camera3D.new()
var _sun: DirectionalLight3D
var _lamp := OmniLight3D.new()
var _tracks := KvTracks.new()
var _move := ""
var _s := 0.0
var _began := -1.0
var _it: Node
var _line := PackedVector3Array()
var _where := 0.0
var _back := Vector3.ZERO
var _seconds := 14.0
var _at := Vector3.ZERO
var _heard := {}


func _ready() -> void:
	var a: Dictionary = preload("res://game/core/cmdline.gd").current()
	Graphics.force_tier(int(a.get("tier", 1)))
	Graphics.set_process(false)
	KvSurfaces.unpack = true
	_move = str(a.get("move", "crevasse"))
	_seconds = float(a.get("seconds", 14))
	_m = KvMountain.make(N, 1 | 1 << (KvWalker.FEET_LAYER - 1))
	add_child(_m)
	_night()
	var lids := []
	for i in KvCrevasse.all(N).size():
		lids.append(KvCrevasse.make(N, i, _m.body.collision_layer))
		_m.add_child(lids[-1])
	add_child(_tracks)
	_tracks.up_at = func(x: float, z: float) -> Vector3:
		var h := _ground(x, z)
		return Vector3(h - _ground(x + 0.4, z), 0.4, h - _ground(x, z + 0.4)).normalized()
	_who.who = "gopi"
	add_child(_who)
	_who.set_physics_process(false)
	for i in 3:
		await get_tree().physics_frame
	var st: Dictionary = STAGE[_move]
	var way: Array = KvMountain.plan(N).ways[st.way]
	var gone := 0.0
	for i in range(1, way.size()):
		var p := Vector3(way[i][0], way[i][1], way[i][2])
		gone += p.distance_to(Vector3(way[i - 1][0], way[i - 1][1], way[i - 1][2]))
		if gone > st.from and gone < st.to:
			if way[i][4] == "jump" and not _who.trail.is_empty():
				var on: Vector3 = p - _who.trail[-1].p
				_who.trail[-1].do = "jump"
				_who.trail[-1].yaw = atan2(-on.x, -on.z)
			_who.trail.append({"p": p, "yaw": 0.0, "do": ""})
	_who.body.pace.load_kg = 0.0
	var d: Vector3 = _who.trail[1].p - _who.trail[0].p
	_who.place(_who.trail[0].p + Vector3.UP * 0.05, atan2(-d.x, -d.z))
	_who.set_physics_process(true)
	_who.look.steps.stepped.connect(func(foot: int, spot: Vector3, _w: float) -> void:
		if KvMountain.snow_at(N, spot.x, spot.y, spot.z) > 0.6:
			_tracks.boot(spot, _who.facing - PI, foot == 0, 0.30 if _move == "steps" else 0.16))
	_lamp.light_color = Color(1.0, 0.68, 0.38)
	_lamp.light_energy = 1.6
	_lamp.omni_range = 9.0
	_lamp.shadow_enabled = true
	add_child(_lamp)
	_cam.fov = 66.0
	_cam.far = 900.0
	add_child(_cam)
	_cam.make_current()
	_back = d.normalized() * (1.0 if _move == "avalanche" else -1.0)
	match _move:
		"steps":
			_it = self
			_bear_was_here()
		"crevasse":
			_it = lids[0]
			_at = Vector3(KvCrevasse.all(N)[0].mid[0], KvCrevasse.all(N)[0].mid[1], KvCrevasse.all(N)[0].mid[2])
		"ice":
			_it = KvIceHole.new()
			add_child(_it)
		"avalanche":
			_it = KvAvalanche.new()
			add_child(_it)
			var mid: Vector3 = _who.trail[_who.trail.size() / 2].p
			var top: Vector2 = st.top
			mid = Vector3(-73.0, 71.2, 63.6)
			for i in 16:
				var q := top.lerp(Vector2(mid.x, mid.z), i / 16.0)
				_line.append(Vector3(q.x, _ground(q.x, q.y), q.y))
			_line.append_array(KvAvalanche.down(mid, 60.0, _ground))
			print("LINE ", _line, " passes ", mid)
			_it.on(_line, 8.0, 5, _ground)
		"stones":
			_it = KvStones.new()
			add_child(_it)
			var mid: Vector3 = _who.trail[_who.trail.size() / 2].p
			_line = _across(11.0, 26.0)
			print("LINE ", _line, " passes ", mid)
			_it.on(_line, 1.5, 5, _ground, 15)
	_follow(1.0)
	set_process(true)
	if a.has("shots"):
		_pictures(str(a.shots), str(a.get("out", "user://")))


## A line across the way, from `up` m above it to `down` m below, where the figure will be half way.
func _across(up: float, down: float) -> PackedVector3Array:
	var k := 1
	for i in range(1, _who.trail.size() - 1):       # 4 m before the place where it stops
		if absf(_who.trail[i].p.distance_to(Vector3(-74.8, 116.3, -55.5)) - 4.2) < absf(_who.trail[k].p.distance_to(Vector3(-74.8, 116.3, -55.5)) - 4.2) and _who.trail[i].p.z < -56.0:
			k = i
	var mid: Vector3 = _who.trail[k].p
	var on: Vector3 = _who.trail[k].p - _who.trail[k - 1].p
	var side := Vector3(-on.z, 0, on.x).normalized()
	if _ground(mid.x + side.x * 9.0, mid.z + side.z * 9.0) < _ground(mid.x - side.x * 9.0, mid.z - side.z * 9.0):
		side = -side
	var out := PackedVector3Array()
	var d := up
	while d >= -down:
		var p := mid + side * d
		p.y = _ground(p.x, p.z)
		out.append(p)
		d -= 3.0
	return out


## The White Bear has gone there before: four paws, the hind one almost in the front one's step.
func _bear_was_here() -> void:
	var d := 0.0
	for i in range(1, _who.trail.size()):
		var a: Vector3 = _who.trail[i - 1].p
		var on: Vector3 = _who.trail[i].p - a
		var side := Vector3(-on.z, 0, on.x).normalized()
		while d < on.length():
			var left := int(roundf((a.x + a.z + d) * 3.0)) % 2 == 0
			var p := a + on * d / on.length() + side * (0.95 + (0.17 if left else -0.17))
			for k: float in [0.0, 0.24]:
				var q := p + on.normalized() * k
				q.y = _ground(q.x, q.z)
				_tracks.paw(q, atan2(-on.x, -on.z), 0.30 - k * 0.15, 0.20)
			d += 0.72
		d -= on.length()


func _ground(x: float, z: float) -> float:
	var r := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x, 260, z), Vector3(x, -9, z), 1))
	return 0.0 if r.is_empty() else r.position.y


func _night() -> void:
	_sun = DirectionalLight3D.new()
	_sun.rotation_degrees = Vector3(-34, 58, 0)
	_sun.light_color = Color(0.60, 0.72, 1.0)
	_sun.light_energy = 0.42
	_sun.shadow_enabled = true
	_sun.directional_shadow_max_distance = 120.0
	add_child(_sun)
	var e := WorldEnvironment.new()
	e.environment = Environment.new()
	e.environment.background_mode = Environment.BG_COLOR
	e.environment.background_color = Color(0.060, 0.078, 0.110)
	e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.environment.ambient_light_color = Color(0.62, 0.72, 0.86)
	e.environment.ambient_light_energy = 0.62
	e.environment.tonemap_mode = Environment.TONE_MAPPER_ACES
	add_child(e)
	KvMountain.skin(N).set_shader_parameter("fog_colour", Vector3(0.022, 0.030, 0.045))
	KvMountain.skin(N).set_shader_parameter("fog_thick", 0.010)


func _play(what: AudioStreamWAV, key: String, loud := 0.0) -> void:
	if _heard.has(key):
		return
	_heard[key] = true
	var p := AudioStreamPlayer.new()
	p.stream = what
	p.volume_db = loud
	add_child(p)
	p.play()


func _process(dt: float) -> void:
	if _it == null:
		return
	_s += dt
	var me := _who.body.global_position
	match _move:
		"crevasse":
			if _began < 0.0:
				_where = KvCrevasse.along(N, 0, me)
				if _where != INF:
					_began = _s
					_play(KvCrevasse.sound("whump"), "a")
			_it.stand(_s - _began if _began >= 0.0 else -1.0, _where if _where != INF else 0.0)
			if _began >= 0.0 and _s - _began > KvCrevasse.SINKS:
				_play(KvCrevasse.sound("falls"), "b")
				_tracks.wipe(func(p: Vector3) -> bool: return KvCrevasse.along(N, 0, p) != INF)
		"ice":
			if _began < 0.0 and _s > 2.2:
				_began = _s
				var ahead: Vector3 = _who.trail[mini(_who.next + 2, _who.trail.size() - 1)].p - me
				_at = me + ahead.normalized() * 0.6
				_at.y = _ground(_at.x, _at.z) + 0.005
				_it.on(_at, 7, 1.8)
				_play(KvIceHole.sound("sing"), "a", -6.0)
			if _began >= 0.0:
				_it.stand(_s - _began)
				_who.hurry = _s - _began < 1.55 or _s - _began > 7.0       # it turns round to look
				if _s - _began > 0.5:
					_play(KvIceHole.sound("crack"), "b")
				if _s - _began > KvIceHole.BREAKS:
					_play(KvIceHole.sound("break"), "c")
		"avalanche":
			_began = 1.5
			_it.stand(_s - _began)
			if _s > _began:
				_play(KvAvalanche.sound("crack"), "a")
			if _s > _began + KvAvalanche.WARNS:
				_play(KvAvalanche.sound("roar"), "b", -4.0)
		"stones":
			_began = 1.0
			_who.hurry = _s < 3.4 or _s > 10.4          # it hears the small ones and waits until all are down
			_it.stand(_s - _began)
			for i in _it.lands.size():
				if _it.lands[i][0] <= _s - _began:
					var size: float = _it.lands[i][2]
					_play(KvStones.sound("click" if size < 0.2 else "knock" if size < 0.6 else "slam"), "l%d" % i, -14.0 if size < 0.2 else -5.0)
	_follow(dt)
	if _s > _seconds and not _pics:
		get_tree().quit()


## Behind and a little above; in the last seconds it turns to what has happened.
func _follow(dt: float) -> void:
	var on := _who.look.global_position
	var head := on + Vector3.UP * 1.5
	_lamp.global_position = on + Vector3(0.0, 1.05, 0.0) + Basis(Vector3.UP, _who.facing) * (Vector3(-0.35, 0, 0.45) if _move == "avalanche" else Vector3(-0.45, 0, -0.35))
	var v := _who.body.velocity * Vector3(1, 0, 1)
	var goal := _back
	var to := head
	if v.length() > 0.6:
		goal = -v.normalized()
	match _move:
		"avalanche":
			var side := (_line[0] - _line[-1]) * Vector3(1, 0, 1)
			goal = -goal - side.normalized() * 0.35                   # from before the figure: what comes behind it is seen
			to = head + Vector3.UP * 1.9 + side.normalized() * 5.0
		"stones":
			to = head + Vector3.UP * 0.8
		"crevasse", "ice":
			if _began >= 0.0 and _s - _began > 1.3:
				goal = ((on - _at) * Vector3(1, 0, 1)).normalized()        # it looks back over the figure's shoulder at the hole
				to = _at.lerp(head, 0.35 if _move == "crevasse" else 0.12)
	_back = _back.lerp(goal.normalized(), 1.0 - exp(-dt * 1.9)).normalized()
	var aim := (_back + Vector3.UP * (0.30 if _move == "avalanche" else 0.45 if _move in ["crevasse", "ice"] else 0.16)).normalized() * (4.4 if _move != "avalanche" else 10.0)
	if _move == "steps":                           # low, over the snow it has just gone through
		aim = (_back + Vector3.UP * -0.18).normalized() * 3.4
		to = on + Vector3.UP * 0.30 + _back * 0.9
	var q := PhysicsRayQueryParameters3D.create(head, head + aim * 1.1, 1)
	var r := get_world_3d().direct_space_state.intersect_ray(q)
	var want := head + aim * (1.0 if r.is_empty() else clampf(head.distance_to(r.position) / aim.length() - 0.12, 0.25, 1.0))
	_cam.global_position = want if dt >= 1.0 else _cam.global_position.lerp(want, 1.0 - exp(-dt * 7.0))
	var b := _cam.global_basis.get_rotation_quaternion()
	_cam.look_at(to)
	if dt < 1.0:
		_cam.global_basis = Basis(b.slerp(_cam.global_basis.get_rotation_quaternion(), 1.0 - exp(-dt * 5.0)))


var _pics := false


func _pictures(shots: String, out: String) -> void:
	_pics = true
	DirAccess.make_dir_recursive_absolute(out)
	for q: String in shots.split(";"):
		var p := q.split(",")
		while _s < float(p[0]):
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(out.path_join(p[1] + ".png"))
		print("%s at %.1f s, figure %s, draws %d" % [p[1], _s, _who.body.global_position, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
	get_tree().quit()
