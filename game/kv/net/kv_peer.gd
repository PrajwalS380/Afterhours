class_name KvPeer
extends KvSurvivor
## Anybody else on a phone in a shared survival night, player or computer: a body that walks through the places the
## server told, a little in the past. It decides nothing.

const GONE := 15                         ## ticks without news: out of sight
const LEAPS := 0.7                       ## m from one picture to the next: nobody runs that fast
const GLIDES_MS := 9.0                   ## m/s at most on top of their own pace: the first tick of a long way was a leap of 2 m (AD-6)
const GLIDES := 10.0                     ## m, further than that they simply are somewhere else

var spots: Array = []                    ## as KvOther has them
var heard_at := -1000                    ## tick
var _doing := KvWire.Doing.WALK
var _bits := 0
var _lid_k := 0.0
var _head := 0.0
var _shown_at := Vector3.INF
var _slip := Vector3.ZERO


func _ready() -> void:
	super()
	body.authority = false
	body.puppet = true
	body.pace.load_kg = 0.0


func hear(tick: int, s: Dictionary) -> void:
	s.tick = tick
	if not spots.is_empty() and tick - int(spots[-1].tick) > GONE:
		spots.clear()
	if spots.is_empty() and not _shown_at.is_finite():      # or they glide there from where they stood
		place(s.at, s.yaw - PI)
	spots.append(s)
	heard_at = tick
	while spots.size() > 12:
		spots.pop_front()


## What is left of the way they still have to make up.
static func glided(slip: Vector3, dt: float) -> Vector3:
	return slip.move_toward(Vector3.ZERO, minf(slip.length() * (1.0 - exp(-dt * 7.0)), GLIDES_MS * dt))


## They came back at another place: nobody glides through the lane.
func stands_elsewhere() -> void:
	look.lie = 0.0
	gone_away = false
	_shown_at = Vector3.INF
	_slip = Vector3.ZERO
	spots.clear()
	heard_at = -1000


func known() -> bool:
	return not spots.is_empty() and night.link.latest - heard_at < GONE


func _pries() -> bool:
	return _bits & KvSurviveWire.Flag.KNEELS != 0 and person().state == "up"


func _physics_process(dt: float) -> void:
	if not known():
		body.global_position = Vector3(0, -90, 0)      # nobody can say where
		_was = body.global_position
		_now = _was
		return
	foe_near = ""
	if _bits & KvSurviveWire.Flag.FIGHTS != 0:
		var near := 4.0
		for o: Array in night.everybody():
			var d: float = o[1].distance_to(at())
			if o[0] != id and d < near:
				near = d
				foe_near = o[0]
	if fists.gun:
		if _bits & KvSurviveWire.Flag.RAISED:
			fists.gun.point()
		fists.gun.aiming = _bits & KvSurviveWire.Flag.SIGHTS != 0
		fists.gun.step(dt)
	fists.guard = _bits & KvSurviveWire.Flag.GUARD != 0


func _process(dt: float) -> void:
	var p := person()
	if not known() or p == null:
		look.visible = false
		_shown_at = Vector3.INF
		_slip = Vector3.ZERO
		return
	var s := KvOther.between(spots, night.link.shown())
	var now: Dictionary = s.now
	_bits = now.bits
	pitch = now.pitch
	own_lean = now.lean
	if _shown_at.is_finite() and _shown_at.distance_to(s.at) > LEAPS and _shown_at.distance_to(s.at) < GLIDES:
		_slip += _shown_at - s.at            # the line was silent, and they went on: they glide there, quickly
	_shown_at = s.at
	_slip = glided(_slip, dt)
	body.global_position = s.at + _slip
	body.velocity = s.v
	body.pace.breath = 1.0 - now.tired
	body.stance = now.stance
	_was = body.global_position
	_now = _was
	if now.doing != _doing:
		_doing = now.doing
		KvOther.does(body, ways, _doing, s.at, s.v, facing)
	elif body.is_mantling():
		body._mantle_done = minf(body._mantle_done + dt, body._mantle_times[-1] * 0.99)
	facing = lerp_angle(facing, s.yaw, 1.0 - exp(-14.0 * dt))
	hands = 1.0 if _bits & KvSurviveWire.Flag.HANDS else 0.0
	needs.wet = now.wet * 100.0
	needs.warmth = 100.0
	gaze_s = 0.3 if absf(now.head) > 0.06 else 0.0
	if gaze_s > 0.0:
		_head = lerp_angle(_head, now.head, 1.0 - exp(-10.0 * dt))
		var way := facing + _head
		gaze = at() + Vector3(sin(way) * 8.0, 1.5, cos(way) * 8.0)
	else:
		_head = 0.0
	low_ = now.doing == KvWire.Doing.SLIDE
	limbs.air = now.doing == KvWire.Doing.AIR
	look.crouch = move_toward(look.crouch, 1.0 - 0.84 * look.rise if now.stance == PlayerBody.Stance.CROUCH else 0.0, dt * 3.5)
	look.lie = move_toward(look.lie, 1.0 if p.state in ["down", "out"] else 0.0, dt / 0.9)
	_lid(dt)
	super(dt)
	look.cold = move_toward(look.cold, now.cold, dt * 0.5)


## Their chest is told, not guessed. Only the feet are worked out.
func _turn(_dt: float, _here: Vector3) -> Vector3:
	return Vector3.ZERO if limbs.facing(body) != INF else Vector3(body.velocity.x, 0, body.velocity.z)


## The crate they work at creaks and moves here too.
func _lid(dt: float) -> void:
	if not _pries():
		_lid_k = 0.0
		return
	if _lid_k == 0.0:
		goal = night.crates.nearest(at(), 3.0)
	_lid_k = minf(_lid_k + dt / (KvCrates.takes(goal) if goal is Dictionary and goal.has("kind") else KvCrates.OPEN_S), 1.0)
	if goal is Dictionary and not goal.is_empty():
		night.crates.pry(goal, _lid_k)
	else:
		goal = null


func hears(_where: Vector3, _may := true) -> bool:
	return false


func hears_shot(_where: Vector3) -> void:
	pass


func at_gunpoint(_who: String, _seconds: float) -> void:
	pass


func hit_by(_who: String) -> void:
	pass
