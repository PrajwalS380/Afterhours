class_name KvStandstill
extends Node
## 3:17 (K-22, chapter 49): the world stands. The rain, the wet ground and the lamps have their own clocks and stop by
## themselves (`quiet_minute` of contract 3, `lane.line.still`). Here is the rest: colours lose a third, steam, sparks and the
## far sea stand. KvFog owns it and tells it `quiet_minute`, so nobody has to call anything.
## It has no clock of its own: when that minute begins and ends is KvMoment's.

const COLOUR := 0.667                    ## a third is gone
const FADE_S := 0.8

var on := false
var _deep := 0.0                         ## how far the colours are gone
var _far: Node
var _air: Environment
var _own := {}                           ## the picture's colours before, and what we wrote last
var _steam := {}                         ## particles that stand, and how fast they were


func setup(air: Environment, far: Node = null) -> void:
	name = "Standstill"
	_air = air
	_far = far


func hold(now: bool) -> void:
	if now == on:
		return
	on = now
	if _far:
		_far.set_process(not on)             # the sea and its lights
	if on and is_inside_tree():
		for p: CPUParticles3D in get_parent().get_parent().find_children("*", "CPUParticles3D", true, false):
			if not p.get_parent() is KvBreath:       # your own breath goes on
				_steam[p] = p.speed_scale
				p.speed_scale = 0.0
	elif not on:
		for p: Variant in _steam:
			if is_instance_valid(p):
				p.speed_scale = _steam[p]
		_steam = {}


func _process(dt: float) -> void:
	var goal := 1.0 if on else 0.0
	if _air and (_deep != goal or goal == 0.0 and not _own.is_empty()):
		_deep = move_toward(_deep, goal, dt / FADE_S)
		_colours()


## KvPast has colours of its own. As long as it has them, we keep our hands off.
func _colours() -> void:
	if _own.is_empty():
		_own = {"full": _air.adjustment_saturation, "used": _air.adjustment_enabled, "wrote": _air.adjustment_saturation}
	if not is_equal_approx(_air.adjustment_saturation, _own.wrote):
		return
	_air.adjustment_enabled = _deep > 0.0 or _own.used
	_air.adjustment_saturation = _own.full * lerpf(1.0, COLOUR, smoothstep(0.0, 1.0, _deep))
	_own.wrote = _air.adjustment_saturation
	if _deep == 0.0:
		_own = {}


func _exit_tree() -> void:
	hold(false)
