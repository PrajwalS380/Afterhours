class_name KvOther
extends Node3D
## Another player as your phone sees them: a body walking through the places the server told, a little in the past.

const COATS := [Color(0.115, 0.120, 0.085), Color(0.075, 0.095, 0.125), Color(0.17, 0.155, 0.125), Color(0.12, 0.055, 0.05), Color(0.055, 0.055, 0.052), Color(0.21, 0.13, 0.05), Color(0.09, 0.115, 0.105), Color(0.15, 0.15, 0.16)]

var seat := 0
var body: PlayerBody                      ## never moves by itself; for warmth beside you, aiming, and what KvLimbs reads
var look := KvBody.new()
var limbs := KvLimbs.new()
var ways: KvWays
var ground := Callable()
var spots: Array = []                     ## [{tick, at, yaw, stance, doing, tired}], oldest first
var _doing := KvWire.Doing.WALK
var _facing := 0.0
var _soaked := 0.0


func _ready() -> void:
	body = KvWalker.PlayerScene.instantiate()
	body.pace = KvPace.new()
	body.authority = false
	body.puppet = true
	add_child(body)
	body.top_level = true
	look.who = who_is(seat)                  # the ten of the lane stay themselves
	look.steps.ground = ground
	add_child(look)
	look.put_on(coat_of(seat))
	look.top_level = true
	look.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	body.global_position = spots[-1].at
	_facing = spots[-1].yaw + PI
	look.place(spots[-1].at, _facing)


static func who_is(at_seat: int) -> String:
	return KvBody.PLAYERS[at_seat % KvBody.PLAYERS.size()]


static func coat_of(at_seat: int) -> Color:
	return COATS[at_seat % COATS.size()]


func hear(tick: int, s: Dictionary) -> void:
	s.tick = tick
	if not spots.is_empty() and tick - int(spots[-1].tick) > 15:      # gone for a while: begin again here
		spots.clear()
		if look.is_inside_tree():
			_facing = s.yaw + PI
			body.global_position = s.at
			look.place(s.at, _facing)
	spots.append(s)
	while spots.size() > 12:
		spots.pop_front()


## Where they were at `tick` (between two snapshots) and how fast. Pure, for tests.
static func between(list: Array, tick: float) -> Dictionary:
	var a: Dictionary = list[0]
	var b: Dictionary = list[-1]
	for i in list.size() - 1:
		if list[i + 1].tick >= tick:
			a = list[i]
			b = list[i + 1]
			break
	if a == b or tick <= a.tick:
		return {"at": a.at, "yaw": a.yaw, "v": Vector3.ZERO, "now": a}
	var span := float(b.tick - a.tick)
	var t := minf((tick - a.tick) / span, 1.6)      # a lost packet: go on for a moment
	var v: Vector3 = (b.at - a.at) * Engine.physics_ticks_per_second / span
	return {"at": (a.at as Vector3).lerp(b.at, t), "yaw": lerp_angle(a.yaw, b.yaw, minf(t, 1.0)), "v": v if tick < b.tick + span * 0.6 else Vector3.ZERO, "now": b if t > 0.5 else a}


func update(tick: float, dt: float) -> void:
	var s := between(spots, tick)
	var now: Dictionary = s.now
	body.global_position = s.at
	body.rotation.y = s.yaw
	body.velocity = s.v
	body.pace.breath = 1.0 - now.tired
	body.stance = now.stance
	if now.doing != _doing:
		_does(now.doing, s)
	elif body.is_mantling():
		body._mantle_done = minf(body._mantle_done + dt, body._mantle_times[-1] * 0.99)
	var v := Vector3(s.v.x, 0, s.v.z)
	var held := limbs.facing(body)
	if now.get("sits", false):
		_facing = rotate_toward(_facing, s.yaw + PI, dt * 5.0)
		v = Vector3.ZERO
	elif held != INF:
		_facing = rotate_toward(_facing, held, dt * 9.0)
		v = Vector3.ZERO
	else:                                    # where they look, also when they walk backwards
		_facing = rotate_toward(_facing, s.yaw + PI, dt * 12.0)
	KvWalker.low_as(look, body, dt, now.doing == KvWire.Doing.SLIDE)
	look.crouch = move_toward(look.crouch, 1.0 if now.stance == PlayerBody.Stance.CROUCH else 0.0, dt * 3.5)
	look.out_of_breath = now.tired
	look.sit = move_toward(look.sit, 1.0 if now.get("sits", false) else 0.0, dt * 1.6)
	look.cold = move_toward(look.cold, now.get("cold", 0.0), dt * 0.5)
	if absf(now.get("wet", 0.0) - _soaked) > 0.04:
		_soaked = now.wet
		look.set_wet(_soaked)
	limbs.air = now.doing == KvWire.Doing.AIR
	limbs.update(body, look, s.at, dt)
	look.move(dt, s.at, _facing, v)


## The server only says that somebody climbs or leaps. On which pipe and which way is seen from where they are.
func _does(what: KvWire.Doing, s: Dictionary) -> void:
	_doing = what
	does(body, ways, what, s.at, s.v, _facing)


static func does(body: PlayerBody, ways: KvWays, what: KvWire.Doing, at: Vector3, vel: Vector3, facing: float) -> void:
	body.stop_climbing()
	body.way_now = ""
	var pipe := _pipe(ways, at) if what in [KvWire.Doing.HOLD, KvWire.Doing.DOWN] else []
	if what == KvWire.Doing.HOLD:
		if pipe.is_empty():                    # nothing one knows of: they hang from an edge
			var to_wall := Vector3(sin(facing), 0, cos(facing))
			var top := at + to_wall * (KvPace.RADIUS + 0.12) + Vector3(0, KvWays.HANG, 0)
			pipe = [top - Vector3(0, KvWays.HANG + 0.45, 0), top, -to_wall, "edge"]
		body._ladder = pipe
	elif what not in [KvWire.Doing.WALK, KvWire.Doing.SLIDE, KvWire.Doing.AIR]:
		body.way_now = {KvWire.Doing.LEAP: "jump", KvWire.Doing.DOWN: "down"}.get(what, "over")
		body._then_ladder = pipe
		var v := Vector3(vel.x, 0, vel.z)
		var way := v.normalized() if v.length() > 0.3 else Vector3(sin(facing), 0, cos(facing))
		body._mantle_path = PackedVector3Array([at, at + way * 0.5 + Vector3.UP * (1.0 if body.way_now == "over" else 0.0), at + way * 1.2])
		body._mantle_times = PackedFloat32Array([0.0, 0.4, 0.8])
		body._mantle_done = 0.0


static func _pipe(ways: KvWays, at: Vector3) -> Array:
	var best := []
	var near := 1.2
	for l: Array in ways.ladders if ways else []:
		var gap := Vector2(at.x - l[0].x, at.z - l[0].z).length()
		if gap < near and at.y > l[0].y - 1.0 and at.y < l[1].y + 1.5:
			near = gap
			best = l
	return best
