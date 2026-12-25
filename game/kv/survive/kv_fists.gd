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
signal broke(kind: String)

var owner := ""
var look: KvBody
var others := func() -> Array: return []  ## [[id, position, …]]
var guard := false                       ## the arms are up
var slip_s := 0.0                        ## slipping aside just now: nothing hits
var open_s := 0.0                        ## hit the air: open
var blows := 0
var arm := ""                            ## what the hand holds (KvArms), "" = bare
var gun: KvGun                           ## when it is a gun
var left := 0                            ## blows it still stands
var slung := [{}, {}]                    ## the two places on the strap (chapter 68): {kind, rounds, spare, x, left, single}; the hand's own place is empty meanwhile
var place := 0                           ## which of the two the thing in the hand belongs to
var pockets := {}                        ## KvSupplies kind → how many
var _heavy := false
var _now := {}
var _t := 0.0
var _hand := 1
var _done := true
var _side := 0.0
var _dir := Vector3.ZERO
var _up := 0.0


## Takes a thing in the hand, or lets it go with "".
func hold(kind: String, stands := -1, x := 0) -> void:
	stop()
	arm = kind
	gun = null
	left = 0 if kind == "" else int(KvArms.KINDS[kind].holds) if stands < 0 else stands
	look.hold(kind, x)


## What is in the hand, as it would hang on the strap. {} = nothing.
func packed() -> Dictionary:
	return {} if arm == "" else {"kind": arm, "rounds": gun.rounds if gun else 0, "spare": gun.spare if gun else 0, "x": gun.x if gun else 0, "left": left, "single": gun.single if gun else false}


## What belongs to place 0 or 1, in the hand or not.
func of(i: int) -> Dictionary:
	return packed() if i == place and arm != "" else slung[i]


func free_place() -> int:
	return -1 if not of(0).is_empty() and not of(1).is_empty() else 0 if of(0).is_empty() else 1


func sling(i: int, d: Dictionary) -> void:
	slung[i] = d
	look.sling(i, str(d.get("kind", "")), int(d.get("x", 0)))


func many(kind: String) -> int:
	return int(pockets.get(kind, 0))


func room(kind: String) -> bool:
	return many(kind) < int(KvSupplies.KINDS[kind].most)


func put_in(kind: String, n := 1) -> void:
	pockets[kind] = many(kind) + n
	if pockets[kind] <= 0:
		pockets.erase(kind)


## m further than with bare hands.
func more() -> float:
	return 0.0 if arm == "" else float(KvArms.KINDS[arm].more)


## It hit something. In the end it breaks.
func wear_out() -> void:
	if arm == "":
		return
	left -= 1
	if left <= 0:
		var was := arm
		broke.emit(was)
		hold("")


func ready_() -> bool:
	return _now.is_empty() and open_s <= 0.0 and slip_s <= 0.0


## A heavy one is on its way and hasn't arrived.
func winding() -> bool:
	return _heavy and not _now.is_empty() and not _done


## Any blow that hasn't arrived.
func coming() -> bool:
	return not _now.is_empty() and not _done


func blow(heavy := false) -> bool:
	if not ready_():
		return false
	guard = false
	_heavy = heavy
	_now = (HEAVY if heavy else QUICK) if arm == "" else KvArms.KINDS[arm]["heavy" if heavy else "quick"]
	_t = 0.0
	_done = false
	_hand = 1 if heavy or arm != "" and KvArms.KINDS[arm].has("stab") else 1 - _hand      # with a thing in the hand: from the right, then back from the left
	blows += 1
	look.strain = 1.0 if heavy else 0.6
	swung.emit(heavy)
	return true


## How fast the feet go so that the hand gets there. ZERO: near enough, or nobody there.
func step_in(at: Vector3, foe: Vector3) -> Vector3:
	var to := (foe - at) * Vector3(1, 0, 1)
	if _now.is_empty() or to.length() <= CLOSE + more() or to.length() > STEP_IN + more():
		return Vector3.ZERO
	return to.normalized() * minf((to.length() - CLOSE - more()) / float(_now.wind) * 1.15, 3.4)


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


## Between two blows: up before the chest and ready. Guarding: across, before the face. No fight: carried.
func _hold_it(dt: float, at: Vector3, way: Vector3) -> void:
	var left_ := Vector3(way.z, 0, -way.x)
	if look.fight < 0.3 and _now.is_empty():
		look.held_way = Vector3.ZERO
		look.reach_k = [0.0, 0.0]
		return
	if _now.is_empty():
		var ready__ := (way * 0.55 + Vector3.UP * 0.95 + left_ * 0.30).normalized().slerp((left_ + Vector3.UP * 0.25).normalized(), _up)
		_dir = _dir.slerp(ready__, 1.0 - exp(-12.0 * dt)).normalized() if _dir != Vector3.ZERO else ready__
		look.reach[1] = at + Vector3.UP * lerpf(1.12, 1.46, _up) + way * 0.36 - left_ * lerpf(0.10, 0.24, _up)
		look.reach_k[1] = look.fight
		look.held_way = _dir
	_other_hand()


## The left hand holds a long one too, nearer to its end.
func _other_hand() -> void:
	var two: float = KvArms.KINDS[arm].two
	look.other_hand = lerpf(-two, 0.62, _up)


## With the point: from beside the hip straight on, the heavy one from further back with the whole shoulder behind it.
func _stab(at: Vector3, way: Vector3, foe: Vector3, k: float) -> void:
	var left_ := Vector3(way.z, 0, -way.x)
	var pull := smoothstep(0.0, 0.45, k)
	var hit := pow(clampf(inverse_lerp(0.45, 1.0, k), 0.0, 1.0), 1.5)
	var home := smoothstep(0.10, 0.9, (_t - _now.wind) / float(_now.back))
	var deep := 1.0 if _heavy else 0.45
	var ready__ := Vector3.UP * 1.12 + way * 0.34 - left_ * 0.12
	var back := Vector3.UP * lerpf(1.10, 1.02, deep) + way * lerpf(0.20, -0.12, deep) - left_ * lerpf(0.20, 0.30, deep)
	var goal := Vector3.UP * 1.20 + way * 0.62 - left_ * 0.03      # the body, never the face
	if foe.is_finite():
		goal.y = clampf(foe.y - at.y - 0.40, 0.9, 1.5)
	look.reach[1] = at + ready__.lerp(back, pull).lerp(goal, hit).lerp(ready__, home)
	_dir = (way + Vector3.UP * lerpf(0.55, 0.05, hit) * (1.0 - 0.2 * home) + left_ * 0.12 * (1.0 - hit)).normalized()
	look.held_way = _dir
	look.reach_k[1] = 1.0


## One blow with a thing. A quick one comes from the side, the next one back the same way; a heavy one from over the head.
func _swing(at: Vector3, way: Vector3, foe: Vector3, k: float) -> void:
	var left_ := Vector3(way.z, 0, -way.x)
	var from := -1.0 if _hand == 1 else 1.0      # the side it comes from: −1 the right
	var pull := smoothstep(0.0, 0.55, k)
	var hit := pow(clampf(inverse_lerp(0.55, 1.0, k), 0.0, 1.0), 1.7)
	var after := smoothstep(0.0, 0.45, (_t - _now.wind) / float(_now.back))
	var home := smoothstep(0.45, 1.0, (_t - _now.wind) / float(_now.back))
	var high := foe.y - at.y - 1.62 if foe.is_finite() else 0.0
	var hand: Vector3
	if _heavy:
		var up := lerpf(lerpf(1.05, 2.45, pull), 0.32 + high * 0.4, hit) - 0.75 * after      # rad above straight ahead
		_dir = (way * cos(up) + Vector3.UP * sin(up) - left_ * 0.12 * (1.0 - hit)).normalized()
		hand = Vector3.UP * (lerpf(lerpf(1.15, 1.72, pull), 1.32, hit) - 0.34 * after) + way * lerpf(lerpf(0.34, 0.10, pull), 0.56, hit) - left_ * 0.08
	else:
		var round_ := lerpf(lerpf(0.5, 2.25, pull), 0.06, hit) - 1.05 * after                  # rad to the side it comes from
		var up := lerpf(lerpf(0.95, 0.70, pull), 0.24 + high * 0.4, hit) - 0.30 * after
		_dir = (way * cos(round_) + left_ * from * sin(round_)).normalized() * cos(up) + Vector3.UP * sin(up)
		hand = Vector3.UP * lerpf(1.18, 1.30, hit) + way * lerpf(lerpf(0.34, 0.20, pull), 0.52, hit) + left_ * (from * 0.22 * sin(round_) - 0.06)
	if float(KvArms.KINDS[arm].two) > 0.0:
		hand += way * 0.10 * hit                 # both arms go forward, or the lower end is in the belly
	look.reach[1] = (at + hand).lerp(at + Vector3.UP * 1.12 + way * 0.36 - left_ * 0.10, home)
	look.held_way = _dir
	look.reach_k[1] = 1.0
	_other_hand()
	look.other_hand = lerpf(look.other_hand, -0.17, hit * (1.0 - home))


## `facing`: where the chest points. `foe`: the head of the one you fight, INF = nobody.
func step(dt: float, at: Vector3, facing: float, foe := Vector3.INF) -> void:
	slip_s = maxf(slip_s - dt, 0.0)
	open_s = maxf(open_s - dt, 0.0)
	_up = move_toward(_up, 1.0 if guard else 0.0, dt * 9.0)
	look.guard = _up
	look.dip = move_toward(look.dip, _side if slip_s > 0.08 else 0.0, dt * 9.0)
	var way := Vector3(sin(facing), 0, cos(facing))
	if arm != "" and gun == null:
		_hold_it(dt, at, way)
	if _now.is_empty():
		look.twist = move_toward(look.twist, 0.0, dt * 4.0)
		return
	_t += dt
	var side := Vector3(cos(facing), 0, -sin(facing)) * (0.10 if _hand == 0 else -0.10)
	var k := _t / float(_now.wind)
	var heavy := _heavy
	var out := smoothstep(0.45, 1.0, k) if k < 1.0 else 1.0 - smoothstep(0.15, 0.95, (_t - _now.wind) / float(_now.back))
	var pull := smoothstep(0.0, 0.4, k) * (1.0 - smoothstep(0.45, 0.85, k))
	if arm != "":
		if KvArms.KINDS[arm].has("stab"):
			_stab(at, way, foe, k)
		else:
			_swing(at, way, foe, k)
	var goal := at + Vector3.UP * 1.47 + way * 0.72
	if foe.is_finite() and ((foe - at) * Vector3(1, 0, 1)).length() < 1.5:
		goal = foe + Vector3(0, -0.02, 0) - way * 0.13
	var rest := at + Vector3.UP * (1.40 - (0.22 if heavy else 0.04) * pull) + side * (1.0 + 1.6 * pull) + way * (0.26 - (0.34 if heavy else 0.10) * pull)
	if arm == "":
		look.reach[_hand] = rest.lerp(goal, out) + side * (2.2 * sin(PI * out) if heavy else 0.0)      # a heavy one comes round
		look.reach_k[_hand] = 1.0 if k < 1.0 else clampf((_now.wind + _now.back - _t) / 0.10, 0.0, 1.0)
		look.reach_k[1 - _hand] = 0.0
	look.grip = 1.0
	look.twist = float(_now.turn) * (out - 0.75 * pull) * (1.0 if _hand == 1 else -1.0)
	if not _done and k >= 1.0:
		_done = true
		var best := ""
		var near := REACH + more()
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
