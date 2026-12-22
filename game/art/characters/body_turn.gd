class_name BodyTurn
extends RefCounted
## How a person's feet, hips and chest follow where they look and walk (L-517). Looks only: the PlayerBody turns at
## once with the camera, and this decides what the body under that look does.
##   • Standing: the feet stay planted; eyes and chest turn first. Past what a waist can twist, or after a short rest
##     in a twisted stance, the feet step round one after the other.
##   • Walking: the legs point where the body really goes, so sideways and diagonal steps don't slide; going
##     backwards, the legs step backwards.
##   • Starting, stopping and changing side: the body leans with the change of speed.

const TWIST_MAX := 1.15         ## rad: hips never lag further behind the look than this
const STEP_AT := 0.8            ## rad: past this the feet step at once
const SETTLE_AT := 0.2          ## rad: a smaller twist is stepped out after SETTLE_S
const SETTLE_S := 0.5
const STEP_S := 0.24            ## one foot's step
const BACK_ON := 1.9            ## rad off the look: from here on, walk backwards …
const BACK_OFF := 1.45          ## … and back to forwards only below this (no flicker near sideways)

var velocity := Vector3.ZERO    ## set by the owner every frame (world, m/s)
var hips := 0.0                 ## hips yaw relative to the look
var way := 1.0                  ## which way the walk cycle runs: 1 forwards, −1 backwards
var lean := Vector2.ZERO        ## x: roll, y: pitch (rad)

var _ready_once := false
var _look := 0.0
var _hips_w := 0.0              ## world yaws
var _foot := {"l": 0.0, "r": 0.0}
var _step := ""
var _step_t := 0.0
var _step_from := 0.0
var _rest := 0.0
var _slow_v := Vector3.ZERO


func update(delta: float, look: float, speed: float, upright: bool) -> void:
	_look = look
	if not _ready_once or not upright:
		_ready_once = true
		_hips_w = look
		_foot.l = look
		_foot.r = look
		_step = ""
		hips = 0.0
		way = 1.0
		lean = Vector2.ZERO
		_slow_v = velocity
		return
	var v := Vector3(velocity.x, 0, velocity.z).limit_length(9.0)
	_slow_v = _slow_v.lerp(v, 1.0 - exp(-5.0 * delta))
	var push := (v - _slow_v).rotated(Vector3.UP, -look)      # what the body hasn't caught up with yet
	var want := Vector2(clampf(-push.x * 0.045, -0.13, 0.13), clampf(push.z * 0.045, -0.13, 0.13))
	lean = lean.lerp(want, 1.0 - exp(-12.0 * delta))
	if speed > 0.35 and v.length() > 0.2:
		_walk(delta, atan2(-v.x, -v.z))
	else:
		_stand(delta)
	hips = clampf(angle_difference(look, _hips_w), -TWIST_MAX, TWIST_MAX)
	_hips_w = look + hips


func _walk(delta: float, course: float) -> void:
	_step = ""
	_rest = 0.0
	var a := angle_difference(_look, course)
	if way > 0.0 and absf(a) > BACK_ON:
		way = -1.0
	elif way < 0.0 and absf(a) < BACK_OFF:
		way = 1.0
	if way < 0.0:
		a = angle_difference(PI, a)
	var k := 1.0 - exp(-11.0 * delta)
	# The pelvis takes most of the angle, the legs the rest. Eased relative to the look, not through the back.
	hips = lerpf(clampf(angle_difference(_look, _hips_w), -TWIST_MAX, TWIST_MAX), a * 0.6, k)
	_hips_w = _look + hips
	for s: String in _foot:
		_foot[s] = _look + lerpf(angle_difference(_look, _foot[s]), a, k)


func _stand(delta: float) -> void:
	way = 1.0
	var off := maxf(absf(angle_difference(_look, _foot.l)), absf(angle_difference(_look, _foot.r)))
	_rest = _rest + delta if off > SETTLE_AT else 0.0
	if _step == "" and (off > STEP_AT or _rest > SETTLE_S):
		# The foot on the side I'm turning towards opens first; then the other follows.
		var l := angle_difference(_foot.l, _look)
		var r := angle_difference(_foot.r, _look)
		_start("l" if (absf(l) > absf(r) + 0.05) or (absf(l - r) <= 0.05 and l > 0.0) else "r")
	if _step != "":
		_step_t += delta / STEP_S * (1.0 + maxf(0.0, off - STEP_AT))      # a hard spin steps faster
		_foot[_step] = lerp_angle(_step_from, _look, smoothstep(0.0, 1.0, minf(_step_t, 1.0)))
		if _step_t >= 1.0:
			var other := "r" if _step == "l" else "l"
			_step = ""
			if absf(angle_difference(_foot[other], _look)) > 0.08:
				_start(other)
			else:
				_rest = 0.0
	var mid: float = _foot.l + angle_difference(_foot.l, _foot.r) * 0.5
	_hips_w = lerp_angle(_hips_w, mid, 1.0 - exp(-16.0 * delta))


func _start(side: String) -> void:
	_step = side
	_step_t = 0.0
	_step_from = _foot[side]


## The leg's own yaw against the hips.
func leg(side: String) -> float:
	return clampf(angle_difference(_look + hips, _foot[side]), -0.75, 0.75)


## 0 … 1 how far this foot is off the ground while stepping round.
func lift(side: String) -> float:
	return sin(PI * clampf(_step_t, 0.0, 1.0)) if _step == side else 0.0
