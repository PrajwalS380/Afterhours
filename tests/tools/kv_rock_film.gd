extends Node
## The rock that rises (K-40), from inside with a hand on the stick: from the quay at 0 s of the great storm to its top.
##   xvfb-run -a godot --path . --resolution 1280x576 --fixed-fps 30 --write-movie film.avi res://tests/tools/kv_rock_film.tscn -- [--tier 1] [--from 0] [--to 134]
## Pictures instead of a film: --shots "s,x,z,look x,look y,look z,name[,y12.5];…" --out <dir> [--plain]
## With hands: --climb ledges|masts|chimney --from 56: a figure goes that way as computers do, the camera close behind it.
##   --climb fall: it stands beside the ship when that slides and falls.
## Staged: a scripted player, nobody else is there, you can't die.

## until s: where to stand (x, z), what to look at
const WAITS := [[5.2, Vector2(-16.0, 91.0), Vector3(-29, 0.6, 93)], [16.0, Vector2(-14.5, 88.0), Vector3(-90, 11.0, 88)], [19.5, Vector2(-8.0, 73.0), Vector3(-2, 7.0, 60)],
	[33.0, Vector2(-7.0, 74.0), Vector3(-42, 6.0, 84)], [46.0, Vector2(-6.0, 75.0), Vector3(-42, 17.0, 83)], [53.0, Vector2(-4.0, 77.0), Vector3(-34, 11.0, 82)], [57.0, Vector2(-1.5, 81.0), Vector3(-20, 4.5, 82)]]

var _n := KvSurviveNight.new()
var _from := 0.0
var _to := 134.0
var _start := 0.0
var _way := PackedVector2Array()
var _next := 2
var _s := 0.0
var _shots := []
var _who: KvRunner                       ## of --climb
var _cam := Camera3D.new()
var _back := Vector3(1, 0, 0)
var _steps := []
var _fall := false
var _told := 0


func _ready() -> void:
	var a: Dictionary = preload("res://game/core/cmdline.gd").current()
	_from = float(a.get("from", 0.0))
	_to = float(a.get("to", 134.0))
	Graphics.force_tier(int(a.get("tier", 1)))
	KvSurfaces.unpack = true
	KvSurviveNight.level = 25
	KvSurviveNight.opening_wanted = false
	KvRuinSounds.wait()
	_n.seed_ = 5
	add_child(_n)
	Graphics.set_process(false)
	_n._awake = 20.0
	_n.feel.lids = 0.0
	_n.walker.hold_eye = false
	_n.walker.unseen = false
	_n.walker.rest = false
	_n._wear("oilskin")
	_n._others_go(false)
	if not "--crew" in OS.get_cmdline_user_args():      # the wreck's, and those of the lane
		_n.stopped.new_night(0, 0)
	_n.walker.eye.first_person = true
	var r := _n.rules
	_start = r.long * KvSurvive.STILL + KvSurvive.STILL_S
	r.t = _start - 0.2 + _from
	r.step(0.001)
	for i in 30:
		_n._process(0.5)
	r.t = _start - 0.2 + _from
	_way = KvRockPlan.way()
	for step: Dictionary in KvRockWay.all()[str(a.get("way", "chimney"))]:      # its climbs need real hands: look at pictures there
		_way.append(Vector2(KvRockPlan.AT.x + step.at.x, -KvRockPlan.AT.y - step.at.z))
	if "--plain" in OS.get_cmdline_user_args():
		_n.rock.get_node("RockLook").queue_free()
	if a.has("shots"):
		_pictures(str(a.shots), str(a.get("out", "user://")))
		return
	if a.has("climb"):
		_climb(str(a.climb))
		return
	_n.walker.place(Vector3(-14.0, _n.lane.plan.level(-14.0, 92.0) + 0.05, 92.0), 0.0)
	_look(WAITS[0][2], 1.0)


func _look(to: Vector3, k: float) -> void:
	var e := _n.walker.eye
	var d := to - e.global_position
	e.yaw = lerp_angle(e.yaw, atan2(-d.x, -d.z), k)
	e.pitch = lerpf(e.pitch, atan2(d.y, Vector2(d.x, d.z).length()), k)


func _go(to: Vector2, hard := 1.0) -> bool:
	var w := _n.walker
	var d := to - Vector2(w.body.global_position.x, w.body.global_position.z)
	var turn := w.eye.yaw
	var push := Vector2(d.dot(Vector2(cos(turn), -sin(turn))), d.dot(Vector2(-sin(turn), -cos(turn))))
	w.screen.move = Vector2.ZERO if d.length() < 0.3 else (push * 3.0).limit_length(hard)
	return d.length() < 0.6


func _climb(way: String) -> void:
	_fall = way == "fall"
	var rock := _n.rock
	rock._stand()                                # it stands where this moment wants it
	rock._hold()
	var all: Array = KvRockWay.all()["masts" if _fall else way]
	_steps = all.filter(func(q: Dictionary) -> bool: return q.at.y > 24.0 and not q.wreck and q.at.x < 5.0) if _fall else all.duplicate()
	if _fall:
		_steps = _steps.slice(0, 1)
	_n.walker.hide()
	_n.walker.process_mode = Node.PROCESS_MODE_DISABLED
	_n.walker.body.collision_layer = 0
	_n.walker.body.collision_mask = 0
	_who = KvRunner.new()
	_who.who = "gopi"
	_who.ways = rock.ways
	add_child(_who)
	var before := rock.riders
	rock.riders = func() -> Array: return before.call() + [_who.body]
	_who.body.pace.load_kg = 0.0
	_who.place(rock.body.position + KvRockWay.now_at(_steps[0], rock.since()) + Vector3(0, 0.05, 0), PI * 0.5)
	for step: Dictionary in _steps:
		_who.trail.append({"p": rock.body.position + step.at, "yaw": 0.0, "do": "", "rock": step, "slow": step.kind in KvSurvivor.SLOW})
	_cam.fov = 68.0
	_cam.near = 0.08
	add_child(_cam)
	_cam.make_current()
	_cam.global_position = _who.body.global_position + Vector3(4, 2.2, 0)


## Close behind and a little above; where the stone is in the way it comes nearer.
func _follow(dt: float) -> void:
	_cam.make_current()
	var b := _who.body
	var on := b.global_position
	var head := on + Vector3.UP * (0.55 if b.stance == PlayerBody.Stance.PRONE else 1.5)
	var rock := _n.rock
	var goal := _back
	var up := 0.35
	if _fall:
		goal = (on - (rock.body.position + KvTooth.wreck_at(rock.since()).origin)) * Vector3(1, 0, 1)
	elif b.is_climbing():
		goal = Vector3(b._ladder[2]) * 0.35 + Vector3(b._ladder[2]).cross(Vector3.UP)
		up = -0.30 if int(b.global_position.y / 5.0) % 2 else 0.30
	elif Vector2(b.velocity.x, b.velocity.z).length() > 0.8:
		goal = -Vector3(b.velocity.x, 0, b.velocity.z)
	if not b.is_climbing() and _n.rain.under_stone(on + Vector3.UP):      # below the beams
		up = 0.02
	_back = _back.lerp(goal.normalized(), 1.0 - exp(-dt * 2.2)).normalized()
	var aim := (_back + Vector3.UP * up).normalized() * (3.0 if not _fall else 3.6)
	var q := PhysicsRayQueryParameters3D.create(head, head + aim * 1.12, 1)
	q.exclude = [b.get_rid()]
	var hit := b.get_world_3d().direct_space_state.intersect_ray(q)
	if not hit.is_empty():
		aim = aim.normalized() * maxf(head.distance_to(hit.position) - 0.30, 0.35)
	_cam.global_position = _cam.global_position.lerp(head + aim, 1.0 - exp(-dt * 9.0))
	var to := head - _back * 1.6 + Vector3(0, 0.15, 0)
	if _fall:
		to = head - _back * 3.0 + Vector3(0, -0.9 - 2.6 * smoothstep(114.0, 121.0, rock.since()), 0)
	_cam.look_at(to)
	_n.walker.body.global_position = on + Vector3(0, 0.02, 0)


func _physics_process(_dt: float) -> void:
	_n.rules.people.me.life = 100.0
	_n.walker.needs.warmth = 80.0
	if _who:
		var s_ := _n.rock.since()
		_who._see_in = 1.0
		for i in range(maxi(_who.next - 1, 0), mini(_who.next + 3, _who.trail.size())):
			_who.trail[i].p = _n.rock.body.position + KvRockWay.now_at(_who.trail[i].rock, s_)
		var low: bool = _who.next < _who.trail.size() and _who.trail[_who.next].rock.kind == "crawl"
		if low != (_who.body.stance == PlayerBody.Stance.PRONE) and not _who.body.is_climbing():
			_who.body._set_stance(PlayerBody.Stance.PRONE if low else PlayerBody.Stance.STAND)
		_who.look.flat = move_toward(_who.look.flat, 1.0 if _who.body.stance == PlayerBody.Stance.PRONE else 0.0, _dt * 1.6)
		_follow(_dt)
		if int(s_ / 5.0) > _told:
			_told = int(s_ / 5.0)
			print("FILM s %.1f at %s, %d of %d%s" % [s_, _who.body.global_position - _n.rock.body.position, _who.next, _who.trail.size(), " LOST" if _who.lost else ""])
		return
	if not _shots.is_empty():
		return
	var s := _n.rock.since()
	if int(s / 10.0) > _told:
		_told = int(s / 10.0)
		print("FILM s %.1f at %s, %d of %d" % [s, _n.walker.body.global_position, _next, _way.size()])
	for w: Array in WAITS:
		if s < w[0]:
			_look(w[2], 0.05)
			_go(w[1], 0.6)
			return
	if _next >= _way.size():                       # on the top: round to the city, then up to the mountain
		var k := s - 124.0
		_look(Vector3(-20, 34, 20) if k < 0.0 else Vector3(-300, 90.0, 60), 0.03)
		_n.walker.screen.move = Vector2.ZERO
		return
	var me := _n.walker.body.global_position
	var ahead := _way[mini(_next + 2, _way.size() - 1)]
	_look(Vector3(ahead.x, me.y + 1.5 + 0.25 * sin(s * 0.6), -ahead.y), 0.08)
	if _go(Vector2(_way[_next].x, -_way[_next].y), 0.95):
		_next += 1


func _process(dt: float) -> void:
	_s += dt
	if _shots.is_empty() and _n.rock.since() > _to:
		print("FILM DONE %.1f" % _s)
		get_tree().quit()
		set_process(false)


func _pictures(text: String, out: String) -> void:
	_shots = Array(text.split(";", false))
	RenderingServer.render_loop_enabled = false
	print("ROCK at ", _n.rock.body.position, " floor ", _n.rock.floor_)
	for shot: String in _shots:
		var q := shot.split(",")
		_n.rules.t = _start + float(q[0]) - 1.4
		for i in 3:
			await get_tree().physics_frame
		var y: float = float(q[7].substr(1)) if q.size() > 7 else _n.lane.plan.level(float(q[1]), float(q[2]))
		_n.walker.place(Vector3(float(q[1]), y + 0.05, float(q[2])), 0.0)
		for i in 39:
			_look(Vector3(float(q[3]), float(q[4]), float(q[5])), 1.0)
			await get_tree().physics_frame
		RenderingServer.render_loop_enabled = true
		for i in 3:
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(out.path_join(q[6] + ".png"))
		var all := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
		var l := _n.rock.get_node_or_null("RockLook") as Node3D
		if l:
			l.visible = false
			for i in 3:
				await RenderingServer.frame_post_draw
			l.visible = true
			print("%s draws %d, of them the look's %d" % [q[6], all, all - RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
		else:
			print("%s draws %d" % [q[6], all])
		RenderingServer.render_loop_enabled = false
	RenderingServer.render_loop_enabled = true
	get_tree().quit()
