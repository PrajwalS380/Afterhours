class_name KvSteps
extends RefCounted
## Where the feet go (chapter 14: "Feet meet real surfaces"; chapter 37, piece 10). Looks only: PlayerBody does the moving.
##
## A foot is either planted on one spot of the world, and then it doesn't move, or on its way to the next spot. The spot
## is chosen on the real ground: on a stair it takes the middle of the tread, never the edge. Walking, running, stairs,
## slopes, turning on the spot and stopping are all the same rule. No animation files.
##
## Facing: forward is (sin yaw, 0, cos yaw); +x is the person's left at yaw 0. feet[0] is the left foot.

class Foot:
	var side := 1.0
	var planted := true
	var spot := Vector3.ZERO             ## the ground under the ankle
	var yaw := 0.0
	var normal := Vector3.UP
	var roll := 0.0                      ## + heel up over the ball, − toes up on the heel
	var bend := 0.0                      ## the toes against the foot
	var lift := 0.0                      ## m of the sole above `spot`
	var t := 1.0                         ## 0…1 through the air
	var time := 0.4                      ## s this step takes
	var from := Vector3.ZERO
	var from_yaw := 0.0
	var from_normal := Vector3.UP
	var from_roll := 0.0
	var to := Vector3.ZERO
	var to_normal := Vector3.UP
	var over := -INF                     ## the highest ground on the way
	var line := [0.0, 0.0, 0.0, 0.0]       ## the ground under its way
	var land := 0.0                      ## the roll it comes down with: heel first, or ball first going down
	var load := 0.5                      ## share of the body's weight, for sound and wet prints

## Speed m/s → length of two steps in m, and the share of it a foot stays down. People walk like this; 1.6 m/s is
## 2.1 steps a second.
const STRIDE := [[0.0, 0.50], [0.6, 0.86], [1.1, 1.22], [1.6, 1.52], [2.2, 1.80], [3.4, 2.45], [5.8, 3.90], [7.0, 4.40]]
const DOWN := [[0.0, 0.72], [1.1, 0.65], [1.6, 0.61], [2.2, 0.50], [3.4, 0.37], [4.6, 0.28], [5.8, 0.225]]
const KICK := [[0.0, 0.035], [0.6, 0.075], [1.3, 0.105], [2.2, 0.15], [3.4, 0.22], [5.8, 0.33]]        ## how high a foot is carried
const PUSH := [[0.0, 0.20], [0.6, 0.66], [1.3, 0.98], [2.2, 0.92], [3.4, 0.74], [5.8, 0.80]]           ## rad the heel is up at the end
const MOVING := 0.12
const LINE := [0.2, 0.4, 0.6, 0.8]       ## where on its way a foot in the air looks at the ground
const TREAD_MISS := 0.035                ## m of difference under heel and ball that isn't the slope: an edge

signal stepped(foot: int, spot: Vector3, weight: float)

## (point near the ground) → {"y": height, "n": normal} or {} where there is no ground within reach.
var ground := Callable()                 ## none: level ground at the height of the body
var size := 1.0                          ## shorter legs take shorter steps, and more of them
var hip_out := 0.105                     ## half the distance between the feet when standing
var heel := 0.065                        ## m behind the ankle
var ball := 0.13                         ## m before the ankle
var toe_out := 0.13
var stance := 0.0                        ## 0…1: stands to fight, the left foot before the right

var feet: Array[Foot] = [Foot.new(), Foot.new()]
var pos := Vector3.ZERO
var yaw := 0.0
var vel := Vector3.ZERO
var speed := 0.0
var phase := 0.0                         ## 0…1 over two steps; the left foot comes down at 0
var stride := 1.0
var down := 0.6
var moving := false
var _turning := 0.0
var _whips := 0.0                        ## the same, hardly softened: it knows at once that the turn is over
var turned := 0.0                        ## rad: hips and feet go with a way that isn't straight ahead, the shoulders stay (D-1868)
var _way := Vector3.ZERO                 ## the way until now
var _backs := false
var _short := 1.0
var _stairs_near := false                ## on them in a step or two
var _under: Array[float] = [0.0, 0.0]   ## the ground a foot in the air is lifted from
var on_stairs := 0.0                     ## 0…1
var real := false                        ## move as recorded people do (KvMotion); on stairs and in a fist fight the feet are still worked out here
var motion: KvMotion                     ## while it does
var rifle := false                       ## a long gun in both hands: then the body goes as people with one do
var low := false                         ## … crouched
var leg := 0.84                          ## m, hip to ankle
var _settle := 0.0

func _init() -> void:
	feet[1].side = -1.0


## Puts the feet under the body at once (spawning, teleporting).
func reset(at: Vector3, facing: float) -> void:
	pos = at
	yaw = facing
	vel = Vector3.ZERO
	speed = 0.0
	moving = false
	motion = null
	turned = 0.0
	_way = Vector3.ZERO
	for f in feet:
		_choose(f, _home(f), facing)
		f.spot = f.to
		f.yaw = facing + f.side * toe_out
		f.planted = true
		f.t = 1.0
		f.roll = 0.0
		f.bend = 0.0
		f.lift = 0.0


func step(dt: float, at: Vector3, facing: float, velocity: Vector3) -> void:
	if dt <= 0.0:
		return
	if at.distance_to(pos) > 2.0:
		reset(at, facing)
	_turning = lerpf(_turning, wrapf(facing - yaw, -PI, PI) / dt, 1.0 - exp(-16.0 * dt))
	_whips = lerpf(_whips, wrapf(facing - yaw, -PI, PI) / dt, 1.0 - exp(-38.0 * dt))
	pos = at
	yaw = facing
	vel = Vector3(velocity.x, 0, velocity.z)
	speed = vel.length()
	var back := vel.dot(_forward()) < -0.3 * speed
	_short = lerpf(_short, lerpf(0.80, 0.60, smoothstep(1.2, 3.0, speed)) if back else 1.0, 1.0 - exp(-9.0 * dt))
	stride = along(STRIDE, speed) * size * _short      # backwards people take short, quick steps
	_turn_hips(dt)
	on_stairs = lerpf(on_stairs, 1.0 if speed > MOVING and _on_stairs() else 0.0, 1.0 - exp(-9.0 * dt))
	stride = lerpf(stride, minf(stride, 0.58 if speed < 1.4 else 1.14), on_stairs)      # one tread, or two when hurrying
	down = maxf(along(DOWN, speed), 0.44) if back else along(DOWN, speed)
	down = lerpf(down, minf(down, 0.66 if speed < 1.4 else 0.42), on_stairs)
	if speed > MOVING:
		if not moving:                        # the foot that is farther behind goes first
			var way := vel / speed
			var other_way := _way != Vector3.ZERO and _way.dot(way) < 0.4
			_way = way
			var first := 0 if (feet[0].spot - feet[1].spot).dot(way) < 0.0 else 1
			var across := way.dot(Vector3(cos(yaw), 0, -sin(yaw)))
			if absf(across) > 0.7 and feet[0].planted and feet[1].planted:      # shoved to the side: that foot opens, legs don't cross
				first = 0 if across > 0.0 else 1
			phase = down - 0.5 * first
			if other_way and not (feet[0].planted and feet[1].planted):
				_again(way)
		moving = true
		if _way.dot(vel / speed) < 0.4:       # the other way, all of a sudden
			_again(vel / speed)
		_way = _way.lerp(vel / speed, 1.0 - exp(-12.0 * dt)).normalized()
		phase = fposmod(phase + speed * dt / stride, 1.0)
	else:
		moving = false
	if _recorded(dt):
		return
	for i in 2:
		_one(i, dt)


## The feet as a recorded person puts them. false: not now.
func _recorded(dt: float) -> bool:
	_settle = 0.0 if moving else _settle + dt
	var wanted := real and on_stairs < 0.25 and not _stairs_near and stance < 0.3
	if motion == null:
		if not wanted or not moving:
			return false
		motion = KvMotion.new()
		motion.leg = leg
		motion.begin(pos, yaw + turned, vel, feet[0].spot, feet[1].spot, feet[0].yaw, feet[1].yaw)
		for i in 2:
			motion.take(i, feet[i], pos)
	var stands: bool = motion.on[0] and motion.on[1]
	if not wanted or _settle > 0.5 or (_settle > 0.12 and stands and motion.clip_speed < 0.35):      # back to the worked-out feet, from where they are
		motion = null
		for f in feet:
			if not f.planted:
				var up := f.lift
				_lift(f, 0.26)
				f.from.y += up
		if moving:
			_again(vel / speed)
		return false
	var mid := minf((feet[0].spot.y + feet[1].spot.y) * 0.5, minf(feet[0].spot.y, feet[1].spot.y) + 0.12)
	motion.low = [mid - feet[0].spot.y, mid - feet[1].spot.y]
	# starting, stopping and creeping come from the large collection, going steadily from those with a rifle. Only they also go
	# sideways and back while they look ahead: so whoever has a pistol or nothing in the hands takes their legs for that (D-2015)
	var aside := absf(wrapf(atan2(vel.x, vel.z) - yaw, -PI, PI)) if speed > 0.3 else 0.0
	if (rifle or aside > (0.35 if motion.armed() else 0.6)) and speed > (0.5 if low else 1.2) * (0.75 if motion.armed() else 1.0):
		motion.use(KvMotion.LOW if low else KvMotion.RIFLE)
	else:
		motion.use(KvMotion.FREE)
	motion.step(dt, pos, yaw + turned, vel)
	for i in 2:
		var f := feet[i]
		var was := f.planted
		f.planted = motion.on[i]
		f.yaw = motion.foot_yaw[i]
		f.roll = motion.roll(i)
		f.bend = (maxf(f.roll, 0.0) - 4.0 * tip(f.roll)) * (1.0 if f.planted else 0.35)
		f.load = (0.5 if motion.on[1 - i] else 1.0) if f.planted else 0.0
		f.time = maxf(motion.air[i] + motion.left[i], 0.05)
		f.t = 1.0 if f.planted else clampf(motion.air[i] / f.time, 0.0, 0.99)
		if was and f.planted:
			f.lift = 0.0
			continue
		var at := Vector3(motion.spot[i].x, pos.y, motion.spot[i].y)
		var g: Dictionary = _ground(at)
		var n := Vector3.UP
		if not g.is_empty():
			at.y = g.y
			n = g.n if (g.n as Vector3).y > 0.1 else Vector3.UP
		var under := at.y                    # over a kerb in time, and not through the ground behind it
		if not f.planted:
			var toes: Dictionary = _ground(at + vel * minf(motion.left[i], 0.12))
			if not toes.is_empty() and float(toes.y) > at.y + 0.02 and float(toes.y) < at.y + 0.5:
				under = float(toes.y) + 0.05
			if was:
				_under[i] = f.spot.y
			_under[i] = lerpf(_under[i], under, 1.0 - exp(-(38.0 if under > _under[i] else 14.0) * dt))
			under = _under[i]
		var high := maxf(under + motion.lift(i), at.y)
		f.spot = at
		f.to = at
		f.normal = f.normal.slerp(n, 1.0 - exp(-20.0 * dt)) if f.normal.dot(n) < 0.9999 else n
		f.to_normal = n
		f.lift = 0.0 if f.planted else maxf(high - at.y, 0.0)
		if f.planted and not was:
			stepped.emit(i, f.spot, clampf(0.35 + speed * 0.2, 0.35, 1.5))
	return true


func _one(i: int, dt: float) -> void:
	var f := feet[i]
	var other := feet[1 - i]
	var p := fposmod(phase + 0.5 * i, 1.0)
	if f.planted:
		if moving:
			var far := (pos - f.spot).dot(vel / speed) > stride * down * 0.72 + 0.12      # a sudden start or turn left it behind
			var aside := absf((pos - f.spot).cross(vel / speed).y) > 0.45
			if (p >= down and p < down + (1.0 - down) * 0.6) or ((far or aside) and other.planted):
				_lift(f, (1.0 - down) * stride / speed)
		elif other.planted:
			_shift(f, other)
	var want := 0.0
	if f.planted:
		if moving and p < down:
			var s := p / down
			want = lerpf(f.land, 0.0, smoothstep(0.0, 0.16, s)) + along(PUSH, speed) * smoothstep(0.60, 1.0, s)
		elif not moving and _around() != 0.0 and f.side != _around() and other.planted:      # the heel of the outer foot leaves first, it turns on its ball
			want = 0.34 * smoothstep(0.18, 0.5, _behind(f))
		if not moving:
			_swivel(f)
		f.roll = move_toward(f.roll, want, dt * (maxf(9.0, 4.0 * speed) if moving else 3.2))
		f.bend = maxf(f.roll, 0.0) - 4.0 * tip(f.roll)
		f.lift = 0.0
		f.load = 0.5 if other.planted else 1.0
		return
	# in the air
	if moving:
		f.time = minf(f.time, (1.0 - down) * stride / speed) if speed > 0.6 else f.time
	f.t = minf(f.t + dt / f.time, 1.0)
	var lead := Vector3.ZERO
	if moving:
		lead = vel * ((1.0 - f.t) * f.time) + vel / speed * minf(stride * down * 0.37, 0.36 * size)
	_choose(f, _home(f) + lead, yaw + _turning * (1.0 - f.t) * f.time)
	var u := f.t
	var g := smoothstep(0.0, lerpf(0.95, 1.0, smoothstep(2.2, 4.0, speed)), u)      # the shin swings out before the heel comes down
	g = lerpf(g, u * u * (2.2 - 1.2 * u), 0.55 * smoothstep(2.0, 4.0, speed))       # a runner's foot is still on its way when it lands
	f.spot = f.from.lerp(f.to, g)
	if not moving:                           # round the leg that stands, never through it: nobody's legs cross in a quick turn (D-2018)
		var left := Vector3(cos(yaw), 0, -sin(yaw)) * f.side
		f.spot += left * maxf(0.17 * size - (f.spot - other.spot).dot(left), 0.0) * smoothstep(0.0, 0.15, u) * (1.0 - smoothstep(0.8, 1.0, u))
	var rise := f.to.y - f.from.y
	var hy := lerpf(f.from.y, f.to.y, smoothstep(0.0, 0.55, u) if rise > 0.0 else smoothstep(0.35, 1.0, u))
	var kick := along(KICK, speed) * lerpf(1.0, 0.55, inverse_lerp(1.0, 0.6, _short)) * (1.0 - 0.65 * on_stairs) if moving else _kick(f)      # on stairs the edge says how high
	hy += kick * sin(PI * pow(u, 0.62))
	if f.over > -INF:                        # over whatever lies between, edge after edge, not straight up to the highest one
		var x := g * (f.line.size() + 1)
		var k := floori(x)
		var a: float = f.from.y if k == 0 else f.line[mini(k, f.line.size()) - 1] + 0.06
		var b_: float = f.to.y if k >= f.line.size() else f.line[k] + 0.06
		hy = maxf(hy, lerpf(a, b_, minf(x - k, 1.0)))
	f.lift = maxf(hy - f.spot.y, 0.0)
	f.spot.y = minf(f.spot.y, hy)
	f.normal = f.from_normal.slerp(f.to_normal, g) if f.from_normal.dot(f.to_normal) < 0.9999 else f.to_normal
	f.yaw = lerp_angle(f.from_yaw, yaw + (turned if moving else _further(f)) + f.side * toe_out * (1.0 if speed < 2.0 else 0.5), g)
	var land := _strike() if moving else 0.0
	if rise < -0.08:                         # down a step: the ball of the foot reaches first
		land = 0.38
	elif rise > 0.08:
		land = 0.0
	f.land = land
	f.roll = lerpf(f.from_roll, 0.12 if speed > 2.5 else 0.0, smoothstep(0.0, 0.5, u)) if u < 0.5 else lerpf(0.12 if speed > 2.5 else 0.0, land, smoothstep(0.5, 0.95, u))
	f.bend = (maxf(f.roll, 0.0) - 4.0 * tip(f.roll)) * (1.0 - smoothstep(0.0, 0.25, u))
	f.load = 0.0
	if f.t >= 1.0:
		f.planted = true
		f.spot = f.to
		f.normal = f.to_normal
		f.lift = 0.0
		stepped.emit(i, f.spot, clampf(0.35 + speed * 0.2, 0.35, 1.5))


const TWIST := 0.48                      ## rad a foot on the ground may point away from the hips: no leg turns further in itself

## The body turns faster than the feet follow: then the foot goes round on its ball, and the knee stays over it (D-2006).
func _swivel(f: Foot) -> void:
	var off := wrapf(f.yaw - f.side * toe_out - yaw - turned, -PI, PI)
	var over := off - clampf(off, -TWIST, TWIST)
	if over == 0.0:
		return
	var to := f.yaw - over
	var on := f.spot + Vector3(sin(f.yaw), 0, cos(f.yaw)) * ball      # this point stays where it is
	var at := on - Vector3(sin(to), 0, cos(to)) * ball
	var g: Dictionary = _ground(at)
	if g.is_empty() or absf(float(g.y) - f.spot.y) > 0.02 or on_stairs > 0.02:      # on a tread it stays as it is: the heel would hang over the edge
		return
	f.spot = at
	f.yaw = wrapf(to, -PI, PI)


## Standing: when a foot takes a new place. Who turns on the spot puts the inner foot first, well round into the turn, and the
## outer one follows when it is a third of a right angle behind. So did the recorded people, 16 times of 16 (tools/kv/moves/turns.py).
func _shift(f: Foot, other: Foot) -> void:
	var home := _home(f)
	var off := Vector2(f.spot.x - home.x, f.spot.z - home.z).length()
	var quick := clampf((absf(_turning) - 1.0) / 2.5, 0.0, 1.0)      # who turns fast steps fast
	if _around() != 0.0:
		var inner := f.side == _around()
		var late := _behind(f)
		if off > 0.20 or late > (0.16 if inner else lerpf(0.56, 0.40, quick)) and (inner or _behind(other) < 0.16):
			_lift(f, (0.35 if inner else 0.24) * lerpf(1.0, 0.52, quick) * lerpf(1.0, 0.62, smoothstep(6.0, 11.0, absf(_turning))))
		return
	var twist := absf(wrapf(f.yaw - f.side * toe_out - yaw, -PI, PI))
	var other_off := Vector2(other.spot.x - _home(other).x, other.spot.z - _home(other).z).length() \
		+ absf(wrapf(other.yaw - other.side * toe_out - yaw, -PI, PI)) * 0.2
	if (off > 0.11 or twist > 0.5) and off + twist * 0.2 >= other_off:
		_lift(f, clampf(0.30 + off * 0.35, 0.30, 0.46))


## Standing and turning: + to the left, − to the right, which is also the side of the inner foot; 0 hardly at all.
func _around() -> float:
	return signf(_turning) if absf(_turning) > 0.45 else 0.0


## rad that this foot is behind the turn.
func _behind(f: Foot) -> float:
	return wrapf(yaw - f.yaw + f.side * toe_out, -PI, PI) * signf(_turning)


## m a foot is lifted standing. Slow turns keep low, as recorded; who whips round or sets a foot far lifts it, or it looks as if it slid (D-2010).
func _kick(f: Foot) -> float:
	var low := 0.03 if f.side == _around() or _around() == 0.0 else 0.016
	return low + 0.055 * clampf((absf(_turning) - 1.5) / 3.0, 0.0, 1.0) * smoothstep(0.05, 0.25, maxf(f.from.distance_to(f.to), 0.12 * absf(wrapf(f.yaw - f.from_yaw, -PI, PI))))


## rad that a foot comes down further round than the hips are: they still have the way to go.
func _further(f: Foot) -> float:
	return clampf((_turning if absf(_turning) < absf(_whips) else _whips) * (0.34 if f.side == signf(_turning) else 0.12), -0.48, 0.48)


## Level treads at different heights, a little before and after the body.
func _on_stairs() -> bool:
	var way := vel / speed
	var last := {}
	var edges := 0
	var here := 0
	for d: float in [-0.35, -0.21, -0.07, 0.07, 0.21, 0.35, 0.49, 0.63, 0.77]:
		var g: Dictionary = _ground(pos + way * d)
		if g.is_empty():
			continue
		if not last.is_empty() and (g.n as Vector3).y > 0.97 and absf(float(g.y) - float(last.y)) > 0.09:
			edges += 1
		last = g
		if d < 0.5:
			here = edges
	_stairs_near = edges >= 2
	return here >= 2


## Nobody runs sideways with the hips square: they turn into the way and the shoulders stay with the gun. Backwards they turn
## the other way round. Standing, they go along with feet that haven't stepped yet, so no leg is wrung.
func _turn_hips(dt: float) -> void:
	var want := 0.0
	if speed > 0.25:
		var off := wrapf(atan2(vel.x, vel.z) - yaw, -PI, PI)
		_backs = absf(off) > (1.75 if _backs else 1.95)
		stride *= 1.0 - 0.27 * absf(sin(off))
		if _backs:
			off = wrapf(off - PI, -PI, PI)
		want = clampf(off * 0.60, -0.80, 0.80) * smoothstep(0.3, 1.4, speed) * (1.0 - stance)
		if motion:                           # people were recorded going sideways up to 2 m/s: slowly the hips stay square, fast they turn into the way
			want = clampf(off * lerpf(0.30, 0.88, smoothstep(1.3, 3.2, speed)), -1.15, 1.15) * smoothstep(0.3, 1.4, speed)
			if motion.armed():    # they look ahead and only their hips turn, as recorded for each direction
				want = 0.0
	else:
		for f in feet:
			want += 0.5 * clampf(wrapf(f.yaw - f.side * toe_out - yaw, -PI, PI), -0.8, 0.8) * 0.6
	turned = lerpf(turned, want, 1.0 - exp(-13.0 * dt))


## The way changed under the feet: the one that stands carries on from where it is, the one in the air starts a new step
## from its place. Without this the old step ends far behind and pulls the body into the splits.
func _again(way: Vector3) -> void:
	_way = way
	var on := 0
	for i in 2:
		if feet[i].planted and (not feet[on].planted or (pos - feet[i].spot).dot(way) < (pos - feet[on].spot).dot(way)):
			on = i
	var f := feet[on]
	if f.planted:
		phase = clampf(down * 0.5 + (pos - f.spot).dot(way) / maxf(stride, 0.3), 0.0, down * 0.85) - 0.5 * on
	for i in 2:
		if not feet[i].planted:
			var up := feet[i].lift
			var time := feet[i].time
			_lift(feet[i], minf(time, 0.26))
			feet[i].from.y += up


func _lift(f: Foot, time: float) -> void:
	f.planted = false
	f.t = 0.0
	f.time = clampf(time, 0.18, 0.6)
	f.from = f.spot
	f.from_yaw = f.yaw
	f.from_normal = f.normal
	f.from_roll = f.roll


## A spot the whole sole fits on, as near as possible to `want`. Also notes the highest ground on the way there.
func _choose(f: Foot, want: Vector3, facing: float) -> void:
	var fw := Vector3(sin(facing), 0, cos(facing))
	var way := vel / speed if speed > MOVING else fw
	var best := {}
	var best_miss := INF
	for d: float in [0.0, 0.06, -0.06, 0.12, -0.12, 0.17]:
		var p := want + way * d
		var g: Dictionary = _ground(p)
		if g.is_empty():
			continue
		var a: Dictionary = _ground(p + fw * ball)
		var b: Dictionary = _ground(p - fw * heel)
		var n: Vector3 = g.n if (g.n as Vector3).y > 0.1 else Vector3.UP      # a ray that began inside a wall has no normal
		var tilt := -(n.x * fw.x + n.z * fw.z) / maxf(n.y, 0.3)
		var miss := 0.0
		for q: Array in [[a, ball], [b, -heel]]:
			miss = maxf(miss, absf(float(q[0].y) - float(g.y) - tilt * float(q[1])) if not q[0].is_empty() else 0.3)
		if miss < best_miss - 0.005:
			best_miss = miss
			best = {"p": Vector3(p.x, g.y, p.z), "n": n}
		if miss <= TREAD_MISS:
			break
	if best.is_empty():
		best = {"p": Vector3(want.x, pos.y, want.z), "n": Vector3.UP}
	f.to = best.p
	f.to_normal = best.n
	f.over = -INF
	if not f.planted:
		var low := minf(f.from.y, f.to.y)
		var toe := (f.to - f.from) * Vector3(1, 0, 1)
		toe = toe.normalized() * minf(ball + 0.07, toe.length() * 0.25)
		for i in LINE.size():                # under the toes, they come first; and under the heel, it leaves last
			var here := f.from.lerp(f.to, LINE[i])
			var g: Dictionary = _ground(here + toe)
			var back: Dictionary = _ground(here - toe * 1.1) if on_stairs > 0.02 and f.to.y < f.from.y else {}
			var y := maxf(low if g.is_empty() else float(g.y), low if back.is_empty() else float(back.y))
			f.line[i] = minf(y, maxf(f.from.y, f.to.y) + 0.25)
			if y > low + 0.02:
				f.over = maxf(f.over, y)


func _strike() -> float:
	return -lerpf(0.05, 0.32, clampf(speed / 1.6, 0.0, 1.0)) * (1.0 - smoothstep(2.2, 4.5, speed))


## Where this foot belongs under the standing body. Faster feet come down closer to the middle line.
func _home(f: Foot) -> Vector3:
	var out := hip_out * lerpf(1.0, 0.55, clampf(speed / 1.6, 0.0, 1.0)) * (1.0 - 0.5 * smoothstep(2.0, 5.0, speed))
	var apart := stance * f.side * (1.0 - clampf(speed / 2.2, 0.0, 1.0))
	var hips := yaw + (turned if moving else 0.0)
	return pos + Vector3(cos(hips), 0, -sin(hips)) * f.side * (out + 0.03 * stance) + _forward() * 0.17 * apart


func _forward() -> Vector3:
	return Vector3(sin(yaw), 0, cos(yaw))


## Over the ball first, then over the tips of the toes: how far before the ball the shoe turns, in m.
static func tip(roll: float) -> float:
	return 0.055 * smoothstep(0.55, 1.05, roll)


static func along(table: Array, x: float) -> float:
	for i in table.size() - 1:
		if x <= table[i + 1][0]:
			return lerpf(table[i][1], table[i + 1][1], clampf(inverse_lerp(table[i][0], table[i + 1][0], x), 0.0, 1.0))
	return table[-1][1]


func _ground(p: Vector3) -> Dictionary:
	return ground.call(p) if ground.is_valid() else {"y": pos.y, "n": Vector3.UP}
