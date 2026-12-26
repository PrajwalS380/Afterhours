extends Node3D
## The film of the island's edge (O-3): from above, then in your own eyes down the steps, into the sea, and back by the swell.
## With sound:   xvfb-run -a godot --path . --resolution 1280x576 --fixed-fps 24 --write-movie film.avi res://tests/tools/kv_shore_film.tscn -- [--tier 1] [--wind 14]
## Staged: the camera of the first part and the hand that steers. The sea, the steps and what they do to the body are the game.

const ABOVE := 6.5
const RUNS := 21.0
const LONG := 27.0

var n := KvSurviveNight.new()
var cam := Camera3D.new()
var _t := 0.0
var _wind := 14.0


func _ready() -> void:
	var a: Dictionary = preload("res://game/core/cmdline.gd").current()
	Graphics.force_tier(int(a.get("tier", 1)))
	_wind = float(a.get("wind", 14))
	KvSurfaces.unpack = true
	KvSurviveNight.level = 6
	KvSurviveNight.opening_wanted = false
	KvRuinSounds.wait()
	n.seed_ = 5
	add_child(n)
	Graphics.set_process(false)
	n._awake = 20.0
	n.feel.lids = 0.0
	n._others_go(false)
	n.walker.hold_eye = false
	n.walker.unseen = false
	n.walker.rest = false
	n.walker.place(Vector3(98, KvQuarterPlan.height(n.lane.plan, 98) + 0.05, 150.3), -PI / 2)
	n.walker.eye.first_person = true
	n.walker.drive = _steer
	cam.far = 9000.0
	cam.fov = 58.0
	add_child(cam)
	cam.make_current()


func _steer(c: InputCommand) -> void:
	var s := _t - ABOVE
	c.move = Vector2.ZERO
	n.walker.eye.pitch = lerpf(n.walker.eye.pitch, -0.20 if s < 6.0 else -0.06, 0.05)
	if s < 0.0:
		return
	c.yaw = -PI / 2
	if s < 11.0:
		c.move = Vector2(0, 1)
		c.buttons = InputCommand.Flag.SPRINT
	elif s < RUNS - ABOVE:                                       # lets go, turns round: the swell brings you home
		n.walker.eye.yaw = lerp_angle(n.walker.eye.yaw, PI / 2 + 0.25, 0.035)
		c.yaw = n.walker.eye.yaw


func _process(dt: float) -> void:
	_t += dt
	n._now[1] = _wind
	if _t < ABOVE:
		var k := _t / ABOVE
		var turn := lerpf(-0.5, 0.25, k)
		var mid := Vector3(48, 4, 100)
		cam.look_at_from_position(mid + Vector3(cos(turn) * lerpf(210, 120, k), lerpf(74, 26, k), sin(turn) * lerpf(210, 120, k)), mid + Vector3(0, lerpf(0, 6, k), 0))
	elif _t < RUNS:
		if cam.current:
			n.walker.eye.yaw = -PI / 2
			n.walker.eye.make_current()
	else:                                                      # along the breakers
		cam.make_current()
		var k := (_t - RUNS) / (LONG - RUNS)
		cam.look_at_from_position(Vector3(125, lerpf(2.6, 4.2, k), lerpf(214, 176, k)), Vector3(114, 2.2, lerpf(196, 150, k)))
	if _t > LONG:
		print("FILM DONE at %s" % n.walker.body.global_position)
		get_tree().quit()
