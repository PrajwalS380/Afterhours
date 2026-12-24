class_name KvMoment
extends Node3D
## 3:17 (piece 22, chapters 24 and 44). For up to a minute no sound, no rain, nobody moves, except you and Farid.
## Somewhere in the lane stands a man with your face. He is never seen to come or go. When you see him, he lays a finger
## on his lips. Come too near, look away, or wait: one tick, and the city goes on as if nothing had been.

signal began
signal seen
signal ended

const LONG := 60.0
const FADE := 0.7
const HIDDEN_S := 22.0                    ## after this he may stand far ahead of you, where the lamps don't reach
const TOO_NEAR := 3.5

var folk: KvFolk
var walker: KvWalker
var sound: KvSound
var ground := func(p: Vector3) -> Dictionary: return {"y": p.y, "n": Vector3.UP}
var street := func(_x: float) -> float: return 0.0
var on := false
var shared := false                      ## others are here: the world stands the whole minute for everybody, he may go earlier
var since := Callable()                   ## with others: seconds since it began, as the server counts them
var man: KvBody
var _t := 0.0
var _seen_s := 0.0
var _look_in := 0.0
var _at := Vector3.ZERO
var _over := 0.0


func start() -> void:
	if on:
		return
	on = true
	_t = 0.0
	_seen_s = 0.0
	_over = 0.0
	folk.stopped = true
	began.emit()


func _exit_tree() -> void:
	if on:
		_stop()


func _process(dt: float) -> void:
	if not on:
		return
	var told: float = since.call() if since.is_valid() else -1.0
	_t = told if told >= 0.0 else _t + dt
	sound.hush = _t / FADE
	if _t > 4.0 and man == null and _seen_s == 0.0:
		_look_in -= dt
		if _look_in <= 0.0:
			_look_in = 0.4
			_find_place()
	if man:
		_stand(dt)
	if _t >= LONG or (_over > 0.0 and _t >= _over):
		_stop()


## He is there before you look: behind you or round the corner. Later also far ahead.
func _find_place() -> void:
	var me := walker.body.global_position
	var from := walker.eye.global_position
	for far: float in [9.0, 12.0, 7.0, 15.0]:
		for way: float in [1.0, -1.0]:
			var x := clampf(me.x + way * far, 1.0, 118.0)
			for z: float in [0.6, -0.6]:
				var p := Vector3(x, street.call(x), z)
				if p.distance_to(me) < 6.0 or not _clear(from, p + Vector3.UP * 1.6):
					continue
				if walker.eye.is_position_in_frustum(p + Vector3.UP * 1.5) and (_t < HIDDEN_S or far < 12.0):
					continue
				_at = p
				man = KvBody.new()
				man.who = walker.who
				man.steps.ground = ground
				add_child(man)
				man.place(p, atan2(me.x - p.x, me.z - p.z))
				return


func _stand(dt: float) -> void:
	var me := walker.body.global_position
	man.look_at_point = walker.look.bone_at("head")
	man.move(dt, _at, atan2(me.x - _at.x, me.z - _at.z), Vector3.ZERO)
	var sees := walker.eye.is_position_in_frustum(_at + Vector3.UP * 1.5) and _clear(walker.eye.global_position, _at + Vector3.UP * 1.6)
	if sees:
		if _seen_s == 0.0:
			seen.emit()
		_seen_s += dt
	man.hush = move_toward(man.hush, 1.0 if _seen_s > 0.9 else 0.0, dt * 1.1)
	if _seen_s > 0.0 and _over == 0.0:
		if me.distance_to(_at) < TOO_NEAR or _seen_s > 6.5:
			_gone()
			_over = INF if shared else _t
		elif not sees and _seen_s > 1.8:      # you looked away: he is gone, a moment later the rain is back
			_gone()
			_over = INF if shared else _t + 2.5


func _clear(a: Vector3, b: Vector3) -> bool:
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, 1, [walker.body.get_rid()])).is_empty()


func _gone() -> void:
	if man:
		man.queue_free()
		man = null


func _stop() -> void:
	on = false
	_gone()
	KvBody.still = false
	if is_instance_valid(folk):
		folk.stopped = false
	if is_instance_valid(sound):
		sound.tick()
		sound.hush = 0.0
		sound.land()
	ended.emit()
