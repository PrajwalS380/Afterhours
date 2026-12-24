class_name KvFists
extends RefCounted
## Bare hands (chapter 59): the first weapon of every night. A quick one, a heavy one that can be seen coming. The feet
## go first, the hips turn it, and it counts at the moment the hand arrives, not when the finger touches. You and the
## others use the same.
## Two answers: slip aside in time, and the other hits the air and is open; or hold the arms up, and most of it stays there.

const REACH := 1.20                      ## m between two people when the hand arrives
const STEP_IN := 1.95                    ## m: from here a step brings you close enough
const CLOSE := 0.88                      ## m: a step ends here
const HALF_ANGLE := 0.95                 ## rad to each side
const QUICK := {"wind": 0.15, "back": 0.27, "hurt": 9.0, "push": 1.6, "turn": 0.55}
const HEAVY := {"wind": 0.46, "back": 0.50, "hurt": 22.0, "push": 3.6, "turn": 0.95}
const SLIP_S := 0.35
const OPEN_S := 0.75                     ## who hit the air can't do anything for so long
const GUARDED := 0.22                    ## of a blow on held-up arms

signal landed(who: String, hurt: float, way: Vector3, heavy: bool)
signal swung(heavy: bool)

var owner := ""
var look: KvBody
var others := func() -> Array: return []  ## [[id, position, …]]
var guard := false                       ## the arms are up
var slip_s := 0.0                        ## slipping aside just now: nothing hits
var open_s := 0.0                        ## hit the air: open
var blows := 0
var _now := {}
var _t := 0.0
var _hand := 1
var _done := true
var _side := 0.0
var _up := 0.0


func ready_() -> bool:
	return _now.is_empty() and open_s <= 0.0 and slip_s <= 0.0


## A heavy one is on its way and hasn't arrived.
func winding() -> bool:
	return _now == HEAVY and not _done


## Any blow that hasn't arrived.
func coming() -> bool:
	return not _now.is_empty() and not _done


func blow(heavy := false) -> bool:
	if not ready_():
		return false
	guard = false
	_now = HEAVY if heavy else QUICK
	_t = 0.0
	_done = false
	_hand = 1 if heavy else 1 - _hand
	blows += 1
	swung.emit(heavy)
	return true


## How fast the feet go so that the hand gets there. ZERO: near enough, or nobody there.
func step_in(at: Vector3, foe: Vector3) -> Vector3:
	var to := (foe - at) * Vector3(1, 0, 1)
	if _now.is_empty() or to.length() <= CLOSE or to.length() > STEP_IN:
		return Vector3.ZERO
	return to.normalized() * minf((to.length() - CLOSE) / float(_now.wind) * 1.15, 3.4)


## `side`: +1 to the right of the one who slips, −1 left.
func slip(side: float) -> bool:
	if slip_s > 0.0 or open_s > 0.0 or not _now.is_empty() and _done:
		return false
	stop()
	guard = false
	slip_s = SLIP_S
	_side = side
	return true


func miss() -> void:
	stop()
	open_s = OPEN_S


func stop() -> void:
	_now = {}
	look.reach_k = [0.0, 0.0]
	look.grip = 0.0
	look.twist = 0.0


## `facing`: where the chest points. `foe`: the head of the one you fight, INF = nobody.
func step(dt: float, at: Vector3, facing: float, foe := Vector3.INF) -> void:
	slip_s = maxf(slip_s - dt, 0.0)
	open_s = maxf(open_s - dt, 0.0)
	_up = move_toward(_up, 1.0 if guard else 0.0, dt * 9.0)
	look.guard = _up
	look.dip = move_toward(look.dip, _side if slip_s > 0.08 else 0.0, dt * 9.0)
	if _now.is_empty():
		look.twist = move_toward(look.twist, 0.0, dt * 4.0)
		return
	_t += dt
	var way := Vector3(sin(facing), 0, cos(facing))
	var side := Vector3(cos(facing), 0, -sin(facing)) * (0.10 if _hand == 0 else -0.10)
	var k := _t / float(_now.wind)
	var heavy := _now == HEAVY
	var out := smoothstep(0.45, 1.0, k) if k < 1.0 else 1.0 - smoothstep(0.15, 0.95, (_t - _now.wind) / float(_now.back))
	var pull := smoothstep(0.0, 0.4, k) * (1.0 - smoothstep(0.45, 0.85, k))
	var goal := at + Vector3.UP * 1.47 + way * 0.72
	if foe.is_finite() and ((foe - at) * Vector3(1, 0, 1)).length() < 1.5:
		goal = foe + Vector3(0, -0.02, 0) - way * 0.13
	var rest := at + Vector3.UP * (1.40 - (0.22 if heavy else 0.04) * pull) + side * (1.0 + 1.6 * pull) + way * (0.26 - (0.34 if heavy else 0.10) * pull)
	look.reach[_hand] = rest.lerp(goal, out) + side * (2.2 * sin(PI * out) if heavy else 0.0)      # a heavy one comes round
	look.reach_k[_hand] = 1.0 if k < 1.0 else clampf((_now.wind + _now.back - _t) / 0.10, 0.0, 1.0)
	look.reach_k[1 - _hand] = 0.0
	look.grip = 1.0
	look.twist = float(_now.turn) * (out - 0.75 * pull) * (1.0 if _hand == 1 else -1.0)
	if not _done and k >= 1.0:
		_done = true
		var best := ""
		var near := REACH
		for o: Array in others.call():
			if o[0] == owner:
				continue
			var to: Vector3 = (o[1] - at) * Vector3(1, 0, 1)
			if absf(o[1].y - at.y) < 1.2 and to.length() < near and (to.length() < 0.4 or way.angle_to(to) < HALF_ANGLE):
				near = to.length()
				best = o[0]
		if best != "":
			landed.emit(best, float(_now.hurt), way * float(_now.push), heavy)
		if _now.is_empty():                  # the answer to it ended it
			return
	if _t >= float(_now.wind) + float(_now.back):
		stop()
