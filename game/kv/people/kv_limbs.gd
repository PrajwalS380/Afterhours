class_name KvLimbs
extends RefCounted
## Where hands and feet are while a body isn't walking (piece 21): on the real pipe or rungs, on the edge, in the air.
## Reads PlayerBody, writes KvBody. A limb holds its place until the body has moved on, then goes to the next one.

const RUNG := 0.28

## Something is touched so that you hear it: pipe, rung, edge, leap (the push), land. `weight` as for a step.
signal touched(what: String, at: Vector3, weight: float)

var off := 0.0                           ## 0…1, how much this is shown instead of walking
var air := false                         ## neither on the ground nor on a hold: whoever moves the body says so
var _hands: Array[Vector3] = [Vector3.INF, Vector3.INF]
var _soles: Array[Vector3] = [Vector3.INF, Vector3.INF]
var _kind := ""
var _holds := [0, 0, 0, 0]                 ## which hold each hand and foot is on
var _from_y := 0.0
var _heard := ""
var _air_s := 0.0                        ## s without ground
var _top_y := 0.0
var _down_s := 9.0                       ## s since it was over
var _left_pushes := false
var _drawn := 0.0                        ## 0…1, how far the knees are drawn up: most at the top of a leap, not at all in a long fall
var _went := 0.0                         ## m/s along the ground, as it left it


## true while the body faces the way given by facing(), not the way it walks.
func busy(b: PlayerBody) -> bool:
	return b.is_climbing() or b.is_mantling()


## Really in the air, not just between two stairs.
func aloft() -> bool:
	return air and _air_s > 0.06


## Where the chest points while climbing: to the wall, or along the flight. INF: as before.
func facing(b: PlayerBody) -> float:
	if b.is_climbing():
		var out: Vector3 = b._ladder[2]
		return atan2(-out.x, -out.z)
	if b.is_mantling():
		if b.way_now == "down":
			var o: Vector3 = b._then_ladder[2] if not b._then_ladder.is_empty() else Vector3.BACK
			return atan2(-o.x, -o.z)
		var d := b._mantle_path[b._mantle_path.size() - 1] - b._mantle_path[0]
		if Vector2(d.x, d.z).length() > 0.05:
			return atan2(d.x, d.z)
	return INF


func update(b: PlayerBody, look: KvBody, at: Vector3, dt: float) -> void:
	var held := busy(b)
	_flight(b, look, at, dt, held)
	_leap(b, look, dt, held)
	var on := held or aloft() and look.flat < 0.2 and look.slid < 0.2 and look.lie <= 0.0
	off = move_toward(off, 1.0 if on else 0.0, dt * ((7.0 if held else 13.0) if on else 5.0 if held or _kind != "air" else 9.0))
	look.off_ground = off
	_hear(b, at)
	if not on:
		if off <= 0.0 and _kind != "":
			_kind = ""
			look.reach_k = [0.0, 0.0]
			look.reach = [Vector3.INF, Vector3.INF]
			look.grip = 0.0
			look.foot_at = [Vector3.INF, Vector3.INF]
		elif _kind != "":
			look.reach_k = [off if _hands[0] != Vector3.INF else 0.0, off if _hands[1] != Vector3.INF else 0.0]
		return
	var hands: Array[Vector3] = [Vector3.INF, Vector3.INF]
	var soles: Array[Vector3] = [Vector3.INF, Vector3.INF]
	var tuck := 0.0
	var face := Vector3(sin(look.steps.yaw), 0, cos(look.steps.yaw))
	var left := Vector3(cos(look.steps.yaw), 0, -sin(look.steps.yaw))
	var closed := 0.0
	if not held:
		_fly(look, at, left, face, soles)
	elif b.is_climbing() or b.way_now in ["down", "up"] and not (b._ladder if b.is_climbing() else b._then_ladder).is_empty():
		var l: Array = b._ladder if b.is_climbing() else b._then_ladder
		var kind: String = l[3] if l.size() > 3 else "ladder"
		closed = 1.0
		for i in 2:
			var side := 1.0 if i == 0 else -1.0
			var wide := 0.035 if kind == "pipe" else 0.17
			hands[i] = _hold(l, at.y + 1.45, 0.0 if i == 0 else 0.5, kind) + left * side * wide - face * 0.075
			if kind == "edge":                 # both hands on it, the shoes look for something on the wall
				hands[i] = (l[1] as Vector3) + left * side * 0.21 + face * 0.03 + Vector3.UP * 0.01
				soles[i] = Vector3(l[1].x, at.y + (0.16 if i == 0 else 0.34), l[1].z) + left * side * 0.12 - face * 0.10
				continue
			soles[i] = _hold(l, at.y + 0.28, 0.5 if i == 0 else 0.0, kind) + left * side * (0.10 if kind == "pipe" else 0.13) - face * 0.10
	elif b.is_mantling():
		var path := b._mantle_path
		var share := clampf(b._mantle_done / maxf(b._mantle_times[-1], 0.01), 0.0, 1.0) if not b._mantle_times.is_empty() else 0.5
		if b.way_now in ["jump", "drop"]:
			tuck = sin(PI * share)
			var ahead := lerpf(-0.10, 0.42, share)
			soles[0] = at + face * ahead + left * 0.11 + Vector3.UP * (0.30 * tuck)
			soles[1] = at + face * lerpf(-0.45, 0.20, share) - left * 0.11 + Vector3.UP * (0.42 * tuck)
			hands[0] = at + face * (0.30 + 0.25 * tuck) + left * (0.34 + 0.20 * tuck) + Vector3.UP * (0.95 + 0.42 * tuck)
			hands[1] = at + face * (0.42 * (1.0 - share) + 0.12) - left * (0.36 + 0.22 * tuck) + Vector3.UP * (0.95 + 0.30 * tuck)
		else:                                  # over an edge, out of a window: hands on it, one knee after the other
			var edge := path[mini(1, path.size() - 1)]
			var top := edge.y
			var pressed := 1.0 - smoothstep(0.55, 0.95, share)
			for i in 2:
				var side := 1.0 if i == 0 else -1.0
				var on_edge := Vector3(path[0].x, top, path[0].z) + face * 0.42
				hands[i] = (on_edge + left * side * 0.22 + Vector3.UP * 0.02).lerp(at + left * side * 0.30 + face * 0.15 + Vector3.UP * 0.85, 1.0 - pressed)
				var turn := smoothstep(0.15, 0.55, share) if i == 0 else smoothstep(0.45, 0.85, share)
				soles[i] = at + left * side * 0.12 + face * lerpf(-0.18, 0.12, turn) + Vector3.UP * 0.34 * sin(PI * turn)
	var first := _kind == ""
	_kind = b.way_now if b.is_mantling() else "hold" if held else "air"
	for i in 2:
		if hands[i] == Vector3.INF:            # the arms of a leap aren't at a place, they swing (KvLeap)
			_hands[i] = Vector3.INF
			look.reach_k[i] = 0.0
			continue
		look.reach_k[i] = off
		_hands[i] = hands[i] if first or _hands[i] == Vector3.INF else _hands[i].lerp(hands[i], 1.0 - exp(-16.0 * dt))
	for i in 2:
		_soles[i] = soles[i] if first or _soles[i] == Vector3.INF else _soles[i].lerp(soles[i], 1.0 - exp(-18.0 * dt))
	look.reach = _hands.duplicate()
	look.grip = move_toward(look.grip, closed, dt * 5.0)
	look.foot_at = _soles.duplicate()


## Off the ground and back on it: heard both times, and the knees give the more the deeper it was.
func _flight(b: PlayerBody, look: KvBody, at: Vector3, dt: float, held: bool) -> void:
	if air and not held:
		if _air_s <= 0.0:
			_top_y = at.y
			_went = Vector2(b.velocity.x, b.velocity.z).length()
			var f := look.steps.feet                       # the leg that still stands is the one that pushes
			_left_pushes = f[0].planted if f[0].planted != f[1].planted else f[0].spot.distance_squared_to(at) < f[1].spot.distance_squared_to(at)
			if b.velocity.y > 1.5:
				look.strain = 0.45
				touched.emit("leap", at, 0.8)
		_air_s += dt
		_top_y = maxf(_top_y, at.y)
	else:
		if _air_s > 0.06 and not held:
			var deep := _top_y - at.y
			if deep > 0.12:
				look.sunk = clampf(0.45 + 0.35 * deep, 0.0, 1.0)
				_down_s = 0.0
				touched.emit("land", at, clampf(0.75 + 0.3 * deep, 0.8, 1.5))
		_air_s = 0.0


## How trunk, head and arms go through a leap, and half a second on.
func _leap(b: PlayerBody, look: KvBody, dt: float, held: bool) -> void:
	_down_s += dt
	var up := aloft() and not held
	var on := up or _down_s < KvLeap.after_s and not held
	look.leap_k = move_toward(look.leap_k, 1.0 if on else 0.0, dt * (12.0 if up else 4.0))
	if up:
		_drawn = sin(PI * clampf(0.5 - b.velocity.y / 7.2, 0.0, 1.0)) if b.velocity.y > -4.2 else 0.0
		look.leap = KvLeap.at(0.5 - b.velocity.y / 7.2, -1.0, _went, _left_pushes)      # 0 just off the ground, 0.5 at the top, 1 coming down
	elif _down_s < 9.0:
		look.leap = KvLeap.at(1.0, _down_s, _went, _left_pushes)


## A leap without a hold: the feet as real people have them, seen from the hips, but never under the ground it left.
func _fly(look: KvBody, at: Vector3, left: Vector3, face: Vector3, soles: Array[Vector3]) -> void:
	if look.leap.is_empty():
		return
	var tall := look.hip_height
	for i in 2:
		var p: Vector3 = look.leap["footL" if i == 0 else "footR"]
		# the people with a rifle draw both knees up, one shoe ahead (jump up, jump loop, jump down; D-2004)
		var ahead := clampf(p.z, -0.40, 0.40) if _went > 1.5 else (0.16 if i == 0 else -0.08)      # running, one leg leads and the other trails
		var high := Vector3(0.10 if i == 0 else -0.13, -0.56 if i == 0 else -0.50, ahead)
		p = p.lerp(high, 0.8 * smoothstep(0.1, 0.95, _drawn))
		soles[i] = at + left * p.x * tall + face * p.z * tall + Vector3.UP * maxf(tall * 0.98 + p.y * tall, 0.0)


## Says when a limb arrives. A landing is louder the deeper it was.
func _hear(b: PlayerBody, at: Vector3) -> void:
	var now := "hold" if b.is_climbing() else b.way_now if b.is_mantling() else ""
	if now != _heard:
		if now in ["jump", "drop"]:
			_from_y = at.y
			touched.emit("leap", at, 0.9)
		elif now in ["over", "window", "down"] or now == "hold" and b._ladder.size() > 3 and b._ladder[3] == "edge":
			touched.emit("edge", at + Vector3.UP * 0.9, 0.7)
		if _heard in ["jump", "drop"]:
			touched.emit("land", at, clampf(1.1 + 0.25 * (_from_y - at.y), 0.9, 1.5))
		_heard = now
	if now != "hold":
		return
	var l: Array = b._ladder
	if l.size() > 3 and l[3] == "edge":
		return
	var kind: String = l[3] if l.size() > 3 else "ladder"
	var step := RUNG * 2.0 if kind == "ladder" else 0.52
	for i in 4:
		var near := at.y + (1.45 if i < 2 else 0.28)
		var n := floori((near - (l[0] as Vector3).y) / step + (0.0 if i in [0, 3] else 0.5))
		if n != _holds[i]:
			_holds[i] = n
			touched.emit("pipe" if kind == "pipe" else "rung", Vector3(l[0].x, near, l[0].z), 0.45 if i < 2 else 0.8)


## The place one limb holds on a pipe or ladder: it stays, then moves on by two steps while the other one carries.
func _hold(l: Array, near: float, phase: float, kind: String) -> Vector3:
	var a: Vector3 = l[0]
	var step := RUNG * 2.0 if kind == "ladder" else 0.52
	var u := (near - a.y) / step + phase
	var n := floorf(u)
	var y := a.y + (n + smoothstep(0.55, 1.0, u - n) - phase) * step
	y = clampf(y, a.y + 0.1, (l[1] as Vector3).y + 0.05)
	var on := KvWays.beside(l, y)
	return Vector3(on.x, y, on.z)
