class_name RobotLegs
extends RefCounted
## Who carries a long gun and goes straight ahead has hips and knees pointing ahead, and no leg crosses the other (D-2000).
## It watches you and everybody near you, in every part the robot plays, second by second. Measured as tests/tools/kv_legs.gd does.

const Ruler := preload("res://tests/tools/kv_legs.gd")
const HIPS := 14.0                       ## degrees off ahead, over one second. In a good walk 6, because the gun lies across the chest
const KNEES := 18.0
const CROSSED := 0.12                    ## part of that second with one foot on the other one's side
const STRAIGHT := 0.2                    ## rad between the way you go and the way you look
const SETTLE_S := 0.5                    ## a turn of the body needs so long to reach the legs
const NEAR_M := 12.0

var r: Node                              ## robot.gd
var seen := {}                           ## "you, walk" → {s, hips, left, right, crossed, worst}
var _now := {}                           ## who → the second that is being measured


func look() -> void:
	var w: KvWalker = r.walker
	_one("me", "you", w.look, w.body, w.facing)
	for id: String in r.night.others:
		var o: KvSurvivor = r.night.others[id]
		if o.look.visible and o.at().distance_to(r.feet()) < NEAR_M and o.fists.gun != null:
			_one(id, "others", o.look, o.body, o.facing)
		else:
			_now.erase(id)


func _one(id: String, who: String, l: KvBody, b: PlayerBody, facing: float) -> void:
	var v := Vector2(b.velocity.x, b.velocity.z)
	var q: Dictionary = _now.get_or_add(id, {"t": 0.0, "facing": facing, "sum": [0.0, 0.0, 0.0, 0.0, 0.0], "n": 0})
	var turns: float = absf(angle_difference(q.facing, facing)) / r.DT
	q.facing = facing
	if not l.steps.rifle or v.length() < 0.8 or not b.is_on_floor() or b.is_sliding() or l.flat > 0.1 or l.slid > 0.1 or l.lie > 0.0 or l.kneel > 0.1 or l.fight > 0.1 \
			or turns > 0.8 or absf(angle_difference(atan2(v.x, v.y), facing)) > STRAIGHT:
		_now.erase(id)
		return
	q.t += r.DT
	if q.t < SETTLE_S:
		return
	var m: Array = Ruler.measure(l, facing)
	for k in 3:                              # from the world to what is ahead
		m[k] = rad_to_deg(angle_difference(facing, deg_to_rad(m[k])))
	for k in 5:
		q.sum[k] += m[k]
	q.n += 1
	if q.t < SETTLE_S + 1.0:
		return
	var a := (q.sum as Array).map(func(x: float) -> float: return x / q.n)
	var pace := "low" if l.crouch > 0.5 else "walk" if v.length() < 2.6 else "run" if v.length() < KvPace.RUNS else "sprint"
	var k := "%s, %s%s" % [who, pace, ", gun up" if l.aim > 0.5 else ""]
	var s: Dictionary = seen.get_or_add(k, {"s": 0, "hips": 0.0, "left": 0.0, "right": 0.0, "crossed": 0.0, "worst": 0.0})
	s.s += 1
	for e: Array in [["hips", 0], ["left", 1], ["right", 2], ["crossed", 4]]:
		s[e[0]] += a[e[1]]
	s.worst = maxf(s.worst, maxf(absf(a[0]), maxf(absf(a[1]), absf(a[2]))))
	if absf(a[0]) > HIPS or absf(a[1]) > KNEES or absf(a[2]) > KNEES or a[4] > CROSSED:
		r.fault("crooked legs", b.global_position, "%s with the %s at %.1f m/s: hips %.0f, left knee %.0f, right knee %.0f degrees, crossed %.0f %%" % [k, l.held_kind, v.length(), a[0], a[1], a[2], a[4] * 100.0], 1.0)
	_now[id] = {"t": SETTLE_S, "facing": facing, "sum": [0.0, 0.0, 0.0, 0.0, 0.0], "n": 0}


func said() -> Array:
	var out := []
	for k: String in seen:
		var s: Dictionary = seen[k]
		out.append("LEGS %-20s %4d s: hips %3.0f, left knee %3.0f, right knee %3.0f degrees, crossed %2.0f %%, worst second %3.0f degrees" % [k, s.s, s.hips / s.s, s.left / s.s, s.right / s.s, s.crossed / s.s * 100.0, s.worst])
	return out
