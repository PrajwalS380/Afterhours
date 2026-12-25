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
	var land := 0.0                      ## the roll it comes down with: heel first, or ball first going down
	var load := 0.5                      ## share of the body's weight, for sound and wet prints

## Speed m/s → length of two steps in m, and the share of it a foot stays down. People walk like this; 1.6 m/s is
## 2.1 steps a second.
const STRIDE := [[0.0, 0.50], [0.6, 0.86], [1.1, 1.22], [1.6, 1.52], [2.2, 1.80], [3.4, 2.45], [5.8, 3.90], [7.0, 4.40]]
const DOWN := [[0.0, 0.72], [1.1, 0.65], [1.6, 0.61], [2.2, 0.50], [3.4, 0.37], [4.6, 0.28], [5.8, 0.225]]
const KICK := [[0.0, 0.035], [0.6, 0.075], [1.3, 0.105], [2.2, 0.15], [3.4, 0.22], [5.8, 0.33]]        ## how high a foot is carried
const PUSH := [[0.0, 0.20], [0.6, 0.66], [1.3, 0.98], [2.2, 0.92], [3.4, 0.74], [5.8, 0.80]]           ## rad the heel is up at the end
const MOVING := 0.12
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
var on_stairs := 0.0                     ## 0…1


func _init() -> void:
	feet[1].side = -1.0


## Puts the feet under the body at once (spawning, teleporting).
func reset(at: Vector3, facing: float) -> void:
	pos = at
	yaw = facing
	vel = Vector3.ZERO
	speed = 0.0
	moving = false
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
	_turning = lerpf(_turning, wrapf(facing - yaw, -PI, PI) / dt, 1.0 - exp(-10.0 * dt))
	pos = at
	yaw = facing
	vel = Vector3(velocity.x, 0, velocity.z)
	speed = vel.length()
	var back := vel.dot(_forward()) < -0.3 * speed
	stride = along(STRIDE, speed) * size * (0.8 if back else 1.0)
	on_stairs = lerpf(on_stairs, 1.0 if speed > MOVING and _on_stairs() else 0.0, 1.0 - exp(-9.0 * dt))
	stride = lerpf(stride, minf(stride, 0.58 if speed < 1.5 else 1.14), on_stairs)      # one tread, or two when hurrying
	down = along(DOWN, speed)
	if speed > MOVING:
		if not moving:                        # the foot that is farther behind goes first
			var way := vel.normalized()
			var first := 0 if (feet[0].spot - feet[1].spot).dot(way) < 0.0 else 1
			phase = down - 0.5 * first
		moving = true
		phase = fposmod(phase + speed * dt / stride, 1.0)
	else:
		moving = false
	for i in 2:
		_one(i, dt)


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
			var off := Vector2(f.spot.x - _home(f).x, f.spot.z - _home(f).z).length()
			var twist := absf(wrapf(f.yaw - f.side * toe_out - yaw, -PI, PI))
			var other_off := Vector2(other.spot.x - _home(other).x, other.spot.z - _home(other).z).length() \
				+ absf(wrapf(other.yaw - other.side * toe_out - yaw, -PI, PI)) * 0.2
			if (off > 0.11 or twist > 0.5) and off + twist * 0.2 >= other_off:
				_lift(f, clampf(0.30 + off * 0.35, 0.30, 0.46))
	var want := 0.0
	if f.planted:
		if moving and p < down:
			var s := p / down
			want = lerpf(f.land, 0.0, smoothstep(0.0, 0.16, s)) + along(PUSH, speed) * smoothstep(0.60, 1.0, s)
		f.roll = move_toward(f.roll, want, dt * maxf(9.0, 4.0 * speed))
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
	var rise := f.to.y - f.from.y
	var hy := lerpf(f.from.y, f.to.y, smoothstep(0.0, 0.55, u) if rise > 0.0 else smoothstep(0.35, 1.0, u))
	var kick := along(KICK, speed) if moving else 0.03
	hy += kick * sin(PI * pow(u, 0.62))
	if f.over > -INF:                        # over whatever lies between
		var clear := f.over + 0.045
		hy = maxf(hy, lerpf(minf(f.from.y, clear), clear, smoothstep(0.0, 0.35, u)) if u < 0.65 else lerpf(clear, minf(f.to.y, clear), smoothstep(0.65, 1.0, u)))
	f.lift = maxf(hy - f.spot.y, 0.0)
	f.spot.y = minf(f.spot.y, hy)
	f.normal = f.from_normal.slerp(f.to_normal, g) if f.from_normal.dot(f.to_normal) < 0.9999 else f.to_normal
	f.yaw = lerp_angle(f.from_yaw, yaw + f.side * toe_out * (1.0 if speed < 2.0 else 0.5), g)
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


## Level treads at different heights, a little before and after the body.
func _on_stairs() -> bool:
	var way := vel / speed
	var last := {}
	var edges := 0
	for d: float in [-0.35, -0.21, -0.07, 0.07, 0.21, 0.35, 0.49]:
		var g: Dictionary = _ground(pos + way * d)
		if g.is_empty():
			continue
		if not last.is_empty() and (g.n as Vector3).y > 0.97 and absf(float(g.y) - float(last.y)) > 0.09:
			edges += 1
		last = g
	return edges >= 2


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
		for u: float in [0.3, 0.5, 0.7]:
			var g: Dictionary = _ground(f.from.lerp(f.to, u))
			if not g.is_empty() and g.y > minf(f.from.y, f.to.y) + 0.02:
				f.over = maxf(f.over, g.y)


func _strike() -> float:
	return -lerpf(0.05, 0.32, clampf(speed / 1.6, 0.0, 1.0)) * (1.0 - smoothstep(2.2, 4.5, speed))


## Where this foot belongs under the standing body. Faster feet come down closer to the middle line.
func _home(f: Foot) -> Vector3:
	var out := hip_out * lerpf(1.0, 0.55, clampf(speed / 1.6, 0.0, 1.0)) * (1.0 - 0.5 * smoothstep(2.0, 5.0, speed))
	var apart := stance * f.side * (1.0 - clampf(speed / 2.2, 0.0, 1.0))
	return pos + Vector3(cos(yaw), 0, -sin(yaw)) * f.side * (out + 0.03 * stance) + _forward() * 0.17 * apart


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
