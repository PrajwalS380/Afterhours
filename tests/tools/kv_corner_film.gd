extends Node
## Round two corners at a full sprint, one in the lane and one in the port, and twice right round in 0.3 s (K-65): is anything in sight
## missing because KvSeen left it out? Film it once as it is and once with --all, where everything is drawn, and compare the pictures.
##   xvfb-run -a godot --path . --resolution 1280x576 --fixed-fps 30 --write-movie film.avi res://tests/tools/kv_corner_film.tscn -- [--all]
## Staged: nobody else is there, you can't die, and the film jumps once.

const WAYS := [[Vector2(24, 0), Vector2(46.5, 0), Vector2(46.5, -8)], [Vector2(52, 37.4), Vector2(28, 37.4), Vector2(28, 62)]]
const TURN_S := 0.3

var _n := KvSurviveNight.new()
var _way := 0
var _at := 1
var _turn := -1.0
var _turns := 0
var _rest := 0.0
var _s := 0.0
var _long := 0.0


func _ready() -> void:
	KvSeen.off = "--all" in OS.get_cmdline_user_args()
	Graphics.force_tier(1)
	KvSurfaces.unpack = true
	KvSurviveNight.level = 6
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
	_n.walker.screen.enabled = true
	_n._others_go(false)
	_n.stopped.new_night(0, 0)
	_start()


func _start() -> void:
	var a: Vector2 = WAYS[_way][0]
	_at = 1
	_n.walker.place(Vector3(a.x, _n.lane.plan.level(a.x, a.y) + 0.05, a.y), _to(WAYS[_way][1]))
	_n.walker.eye.yaw = _to(WAYS[_way][1])


func _to(p: Vector2) -> float:
	var here := _n.walker.body.global_position
	return atan2(here.x - p.x, here.z - p.y)


func _physics_process(dt: float) -> void:
	_n.rules.people.me.life = 100.0
	_n.walker.needs.warmth = 80.0
	var w := _n.walker
	w.eye.pitch = 0.0
	if _rest > 0.0:
		_rest -= dt
		w.screen.move = Vector2.ZERO
		return
	if _turn >= 0.0:                                        # right round, as fast as a thumb can
		w.screen.move = Vector2.ZERO
		w.eye.yaw += PI / TURN_S * minf(dt, _turn)
		_turn -= dt
		if _turn <= 0.0:
			_turns += 1
			_turn = -1.0
			_rest = 0.5
			if _turns % 2 == 0:
				_way += 1
				if _way == WAYS.size():
					print("FILM DONE %.1f" % _s)
					get_tree().quit()
					set_physics_process(false)
					return
				_start()
		return
	if _turns % 2 == 1:
		_turn = TURN_S
		return
	var to: Vector2 = WAYS[_way][_at]
	w.eye.yaw = lerp_angle(w.eye.yaw, _to(to), 0.35)
	w.screen.move = Vector2(0, 1)
	w.screen.sprinting = true
	_long += dt
	var here := w.body.global_position
	if Vector2(here.x, here.z).distance_to(to) < 0.9 or _long > 9.0:
		print("FILM %.1f at %s, %.1f m/s" % [_s, here, Vector2(w.body.velocity.x, w.body.velocity.z).length()])
		_long = 0.0
		_at += 1
		if _at == WAYS[_way].size():
			_turn = TURN_S


func _process(dt: float) -> void:
	_s += dt
