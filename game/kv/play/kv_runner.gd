class_name KvRunner
extends Node3D
## Somebody who follows a trail (piece 21): the same PlayerBody, breath and ways as a player, only the thumb is a rule.
## A trail is a list of {p, yaw, do}: places on the ground, and where something was done: "jump" (any way over or down) or "climb".

const REACHED := 0.4
const LOAD_KG := 17.0                    ## coats, lamps, sticks: a rested player is a little faster
const GIVE_UP_S := 7.0                   ## no progress for so long: this one stays behind

var who := ""
var ways: KvWays
var trail: Array = []                    ## shared with KvChase, it only grows
var next := 0
var first: Array = []                    ## places before the trail begins, when they come from elsewhere
var body: PlayerBody
var look: KvBody
var limbs := KvLimbs.new()
var hurry := true                        ## false: stands and looks around
var lost := false
var held_s := 0.0                        ## stands still for so long (dodged)
var facing := 0.0
var rival := Vector3.INF                   ## the head of the one they fight
var gaze := Vector3.INF                    ## what they turn their head to, for `gaze_s`
var gaze_s := 0.0
var nudge := Vector2.ZERO                ## x right, y forward: steps in a fight
var _tick := 0
var _was := Vector3.ZERO
var _now := Vector3.ZERO
var _stuck := 0.0
var _best := INF
var _jumped := 0
var _side := 1.0
var _see_in := 0.0
var _not_for := 4.0                      ## s without short ways after one that was none
var _sure := 0                           ## the last place of the trail we really stood at
var _back_at := 0.0


func _ready() -> void:
	body = preload("res://game/actors/player.tscn").instantiate()
	body.pace = KvPace.new()
	body.pace.load_kg = LOAD_KG
	body.ways = ways
	add_child(body)
	body.remove_from_group("players")
	body.collision_layer = 0
	body.collision_mask = 1                  # hunters don't block each other on a pipe, nor push anybody off
	look = KvBody.new()
	look.who = who
	look.steps.ground = _ground
	add_child(look)
	look.top_level = true
	look.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_side = 1.0 if hash(who) % 2 == 0 else -1.0


func place(at: Vector3, yaw: float) -> void:
	body.stop_climbing()
	body.global_position = at
	body.velocity = Vector3.ZERO
	facing = yaw + PI
	_was = at
	_now = at
	look.place(at, facing)


func at() -> Vector3:
	return body.global_position


func _physics_process(dt: float) -> void:
	var c := InputCommand.new()
	_tick += 1
	c.tick = _tick
	c.yaw = facing - PI
	held_s = maxf(held_s - dt, 0.0)
	if nudge != Vector2.ZERO and held_s <= 0.0:
		c.move = nudge
	elif hurry and not lost and held_s <= 0.0 and not trail.is_empty():
		_think(c, dt)
	_stoop(c, dt)
	c.quantize()
	_was = _now
	body.apply_command(c, dt)
	_now = body.global_position


func _think(c: InputCommand, dt: float) -> void:
	if body.is_mantling():
		_best = INF
		return
	var me := body.global_position
	if body.is_climbing():
		var to_y: float = trail[mini(next, trail.size() - 1)].p.y
		var out: Vector3 = body._ladder[2]
		c.yaw = atan2(out.x, out.z)
		c.move = Vector2(0, 1.0 if to_y > me.y - 0.3 else -1.0)
		_best = INF
		_stuck = 0.0
		return
	if first.is_empty():
		_shortcut(dt)
	if next >= trail.size():
		return
	var t: Dictionary = trail[next] if first.is_empty() else {"p": first[0], "yaw": 0.0, "do": ""}
	var gap: Vector3 = (t.p - me) * Vector3(1, 0, 1)
	var far := gap.length()
	if t.do == "" and far < REACHED:
		if first.is_empty():
			_sure = next
			next += 1
		else:
			first.pop_front()
		_best = INF
		_stuck = 0.0
		return
	if far < _best - 0.05:
		_best = far
		_stuck = 0.0
		_back_at = 0.0
	else:
		_stuck += dt
		if _stuck > GIVE_UP_S:
			lost = true
			return
		if t.do == "" and _stuck > _back_at + 1.8:      # the short way is no way: back to where we were, then step by step
			_back_at = _stuck
			if _plans_again():
				return
			_side = -_side
			next = clampi(_sure, 0, next)
			_see_in = _not_for
			_not_for = minf(_not_for * 2.0, 16.0)      # one sees through a window, but can't walk through it
			_best = INF
			return
	if t.do != "" and far < REACHED:
		c.yaw = t.yaw
		if t.do == "climb":
			c.move = Vector2(0, 1)
			if _tick % 3 == 0 and body.is_climbing():
				next += 1
		elif _tick - _jumped > 8:
			_jumped = _tick
			c.buttons |= InputCommand.Flag.JUMP
		if _stuck > 0.6:                     # not quite the right place: feel for it
			c.move = Vector2(0.3 * sin(_stuck * 7.0), 0.5)
		return
	var way := gap.normalized()
	if t.get("slow", false):                 # hands are full above: they wait their turn, right before it
		_back_at = _stuck
	if _stuck > _back_at + 0.4:              # something stands there: around it, or over it
		way = way.rotated(Vector3.UP, _side * minf(_stuck - _back_at, 1.2))
		if _stuck > _back_at + 1.0 and _tick - _jumped > 20:
			_jumped = _tick
			c.buttons |= InputCommand.Flag.JUMP
	c.yaw = atan2(-way.x, -way.z)
	c.move = Vector2(0, 1.0 if far > 0.9 or t.do == "" else 0.5)
	if far > 0.9 and _ahead() > 5.0 and not t.get("slow", false):
		c.buttons |= InputCommand.Flag.SPRINT


## Who goes low, says so here.
func _stoop(_c: InputCommand, _dt: float) -> void:
	pass


## After a way was taken the next place counts.
func did_it() -> void:
	if next < trail.size() and trail[next].do != "":
		next += 1


## m of trail still before us.
func _ahead() -> float:
	return body.global_position.distance_to(trail[-1].p)


## Who knows the place better than the eyes, says no here.
func _may(_from: Vector3, _to: Vector3) -> bool:
	return true


## Who sees the later part of the trail on the same floor goes there directly.
func _shortcut(dt: float) -> void:
	_see_in -= dt
	if _see_in > 0.0 or next >= trail.size():
		return
	_see_in = 0.25
	var me := body.global_position
	var space := get_world_3d().direct_space_state
	var last := next
	while last + 1 < trail.size() and last < next + 40 and trail[last].do == "" and absf(trail[last + 1].p.y - me.y) < 0.5:
		last += 1
	for j in range(last, next, -4):
		var p: Vector3 = trail[j].p
		var free := _may(me, p)
		var wide := (p - me).cross(Vector3.UP).normalized() * 0.33
		for h: float in [0.35, 1.2]:
			for s: float in [-1.0, 1.0]:
				if free:
					var ray := PhysicsRayQueryParameters3D.create(me + Vector3.UP * h + wide * s, p + Vector3.UP * h + wide * s, 1)
					ray.hit_from_inside = true       # a shoulder in the wall sees no way through it
					free = space.intersect_ray(ray).is_empty()
		for k in 5:                          # and there's a floor all the way
			var q := me.lerp(p, (k + 1) / 6.0) + Vector3.UP * 0.5
			free = free and not space.intersect_ray(PhysicsRayQueryParameters3D.create(q, q + Vector3.DOWN * 1.1, 1)).is_empty()
		if free:
			next = j
			_best = INF
			return


## Stuck: does whoever plans the way know a new one from right here?
func _plans_again() -> bool:
	return false


func _process(dt: float) -> void:
	var here := _was.lerp(_now, clampf(Engine.get_physics_interpolation_fraction(), 0.0, 1.0))
	var v := _turn(dt, here)
	look.out_of_breath = 1.0 - body.pace.breath
	look.fight = move_toward(look.fight, 1.0 if rival.is_finite() and look.flat < 0.2 and look.slid < 0.2 else 0.0, dt * 5.0)
	gaze_s -= dt
	look.look_at_point = rival if rival.is_finite() else gaze if gaze_s > 0.0 else Vector3.INF
	if not body.puppet:                      # of the others the server says it
		limbs.air = KvWire.doing(body) == KvWire.Doing.AIR
	limbs.update(body, look, here, dt)
	look.move(dt, here, facing, v)


## Where the chest points. Returns how the feet go.
func _turn(dt: float, here: Vector3) -> Vector3:
	var v := Vector3(body.velocity.x, 0, body.velocity.z)
	var held := limbs.facing(body)
	if held != INF:
		facing = rotate_toward(facing, held, dt * 9.0)
		v = Vector3.ZERO
	elif look.lie > 0.0:
		pass
	elif rival.is_finite():
		facing = rotate_toward(facing, atan2(rival.x - here.x, rival.z - here.z), dt * 11.0)
	elif v.length() > 0.25:
		facing = rotate_toward(facing, atan2(v.x, v.z), dt * 8.0)
	return v


func _ground(p: Vector3) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.65, p + Vector3.DOWN * 0.75, 1 << (KvWalker.FEET_LAYER - 1))
	var r := get_world_3d().direct_space_state.intersect_ray(q)
	return {} if r.is_empty() or (r.normal as Vector3).y < 0.5 else {"y": r.position.y, "n": r.normal}
