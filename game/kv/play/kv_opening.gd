class_name KvOpening
extends Node3D
## The first half minute of the first night (chapter 58, D-1787). You're already running, over wet roofs, behind somebody.
## A gap, a jump, a tile that breaks, your hand on a coat: and time stops. Every drop hangs in the air and only you can
## walk. When you've almost seen the face, all of it falls, and you with it. Then you wake (KvWake).
## The run carries you; what is yours there is the view. In the stop everything is yours.

signal over

const FROM := Vector2(38.4, 3.0)          ## x, m from the house front: on the ration shop's roof
const EDGE := Vector2(46.8, 3.0)
const LAND := Vector2(49.4, 3.0)
const SLIP_X := 52.3
const END := Vector2(57.6, 3.4)
const AHEAD := 4.6                       ## m the other has at the start
const GRAB := 1.05
const ARM := 0.66
const BLACK_S := 0.45
const RUN_MOST_S := 12.0                 ## never longer, whatever stands in the way
const PULL_S := 0.75
const STILL_S := 9.0                    ## then it goes on, also when nobody touches the phone
const STILL_LEAST_S := 3.5
const FACE := 0.35                       ## how far before them you have to come: 1 is right before the face
const FALL_S := 1.5

static var bolts := 0                    ## for tests

var night: Node3D                        ## has lane, walker, far, folk, sound
var layer: CanvasLayer
var tile := func(_at: Vector3) -> void: pass      ## a tile breaks here
var back := Vector3.ZERO                 ## where you are afterwards
var step := ""                           ## "", run, pull, still, fall
var other: KvRunner
var slipped := false
var _t := 0.0
var _dark := ColorRect.new()
var _goal: Array[Vector3] = []
var _other_way := 0.0
var _coat := Vector3.ZERO
var _look := Vector2.ZERO                 ## where your thumb turned the view while you run
var _alone := 0.0                         ## s without a finger while time stands
var _fall_from := Vector3.ZERO
var _thunder := AudioStreamPlayer.new()
var _flash := DirectionalLight3D.new()
var _flash_s := -1.0
var _roll := KvEdge.make_thunder() if KvEdge._bank.is_empty() else null


func _ready() -> void:
	_dark.color = Color.BLACK
	_dark.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dark.visible = false
	layer.add_child(_dark)
	_thunder.bus = KvSound.WORLD
	add_child(_thunder)
	_flash.light_color = Color(0.72, 0.84, 1.0)
	_flash.light_energy = 0.0
	_flash.visible = false
	_flash.shadow_enabled = false
	_flash.rotation = Vector3(-0.55, 0.4, 0)
	add_child(_flash)


func is_on() -> bool:
	return step != ""


## The world stands: rain, water, people, sound.
func still() -> bool:
	return step == "still"


func _at(house: String, p: Vector2) -> Vector3:
	var z := KvLanePlan.HALF + p.y
	return Vector3(p.x, night.lane.plan.roof_at(house, p.x, z) + 0.05, z)


func begin() -> void:
	var w: KvWalker = night.walker
	var start := _at("S5", FROM)
	_goal = [_at("S5", EDGE), _at("S6", LAND), _at("S6", END)]
	w.place(start, _to(start, _goal[0]))
	w.eye.pitch = -0.12
	w.screen.let_go()
	w.screen.enabled = true
	w.drive = _drive
	other = KvRunner.new()
	other.ways = night.walker.ways
	other.who = "javed"
	add_child(other)
	other.look.put_on(Color(0.10, 0.10, 0.11))
	other.body.pace.load_kg = 4.0
	var a := start + (_goal[0] - start).normalized() * AHEAD
	other.place(a, _to(start, _goal[0]))
	other.trail = [{"p": _goal[0], "yaw": _to(start, _goal[0]), "do": "jump"}, {"p": _goal[1], "yaw": 0.0, "do": ""}, {"p": _goal[2] + Vector3(0.7, 0, 0), "yaw": 0.0, "do": ""}]
	_dark.visible = true
	_dark.color.a = 1.0
	slipped = false
	_look = Vector2.ZERO
	_go("run")


static func _to(a: Vector3, b: Vector3) -> float:
	return atan2(a.x - b.x, a.z - b.z)


func _go(to: String) -> void:
	step = to
	_t = 0.0


## The command while the run carries you (KvWalker.drive).
func _drive(c: InputCommand) -> void:
	c.move = Vector2.ZERO
	c.buttons = 0
	var me: Vector3 = night.walker.body.global_position
	if step == "pull" and is_instance_valid(other):      # the last step, until your arm is long enough
		c.yaw = _to(me, other.at())
		c.move = Vector2(0, clampf((other.at().distance_to(me) - ARM) * 2.0, 0.0, 1.0))
		return
	if step != "run":
		return
	while _goal.size() > 1 and (me.x > _goal[0].x + 0.3 or (_goal.size() == 2 and me.x > _goal[0].x - 0.4)):
		_goal.pop_front()
	var to := other.at() if _goal.size() == 1 and slipped else _goal[0]
	c.yaw = _to(me, to)
	if night.walker.stumbling > 0.0:
		return
	c.move = Vector2(0, 1)
	c.buttons |= InputCommand.Flag.SPRINT
	if _goal.size() == 3 and me.x > EDGE.x - 0.25:
		c.buttons |= InputCommand.Flag.JUMP


func _process(dt: float) -> void:
	_light(dt)
	if step == "":
		return
	_t += dt
	var w: KvWalker = night.walker
	match step:
		"run":
			_dark.color.a = smoothstep(BLACK_S, 0.0, _t)
			w.body.pace.breath = maxf(w.body.pace.breath, 0.55)
			_carry_view(dt)
			if not slipped and w.body.global_position.x > SLIP_X:
				slipped = true
				w.stumble(0.38)
				tile.call(w.body.global_position)
				Haptics.buzz(90, 0.8)
			_keep_near(dt)
			if other.at().distance_to(w.body.global_position) < GRAB + 0.25 and slipped or _t > RUN_MOST_S:
				_grab()
		"pull":
			_carry_view(dt)
			_hand(smoothstep(0.0, 0.35, _t))
			if _t > PULL_S:
				_stop_time()
		"still":
			var seen := _before_face()
			_hand(smoothstep(1.4, 0.7, _t))
			# no finger: the picture walks round the two by itself. Any finger has it at once
			_alone = 0.0 if w.screen.move != Vector2.ZERO or w.screen._look >= 0 else _alone + dt
			w.eye.yaw = wrapf(w.eye.yaw + 0.42 * smoothstep(0.5, 1.6, _alone) * dt, -PI, PI)
			w.eye.fight = 0.8
			if (_t > STILL_LEAST_S and seen > FACE) or _t > STILL_S:
				_let_fall()
		"fall":
			var k := _t / FALL_S
			w.eye.global_position = _fall_from + Vector3(1.0 * k, -0.6 * k - 5.5 * k * k, 0.0)
			w.eye.rotation = Vector3(lerpf(w.eye.pitch, 1.15, smoothstep(0.0, 0.7, k)), w.eye.yaw, 0.5 * k)
			_dark.color.a = smoothstep(0.55, 0.95, k)
			if k >= 1.0:
				_end()


## The view follows the run, your thumb turns it as far as it likes, and it comes back slowly.
func _carry_view(dt: float) -> void:
	var w: KvWalker = night.walker
	var want := _to(w.body.global_position, other.at())
	w.eye.yaw = lerp_angle(w.eye.yaw, want, 1.0 - exp(-3.0 * dt))
	w.eye.pitch = lerpf(w.eye.pitch, -0.10, 1.0 - exp(-2.0 * dt))


## The other one is never out of sight, and before the edge you get there.
func _keep_near(_dt: float) -> void:
	var gap: float = other.at().x - night.walker.body.global_position.x
	other.body.pace.load_kg = 34.0 if slipped and gap > 1.0 else 16.0 if gap > AHEAD + 0.8 else 4.0
	if other.next == 0 and other.body.is_mantling():
		other.did_it()


func _grab() -> void:
	var w: KvWalker = night.walker
	_other_way = other.facing
	_go("pull")
	other.hurry = false
	Haptics.buzz(60, 0.7)


## Your right hand on the coat, between the shoulders.
func _hand(k: float) -> void:
	var look: KvBody = night.walker.look
	if step == "pull":
		_coat = other.look.bone_at("upperarm01_L").lerp(other.look.bone_at("upperarm01_R"), 0.5) - Vector3(sin(other.facing), 0, cos(other.facing)) * 0.14 + Vector3.DOWN * 0.06
	look.reach[1] = _coat if k > 0.0 else Vector3.INF
	look.reach_k[1] = k
	look.grip = k


func _stop_time() -> void:
	night.walker.near_view = true
	_go("still")
	_flash_s = 0.0
	night.far.lightning(Vector3(1, 0, -0.35), 0.4, Settings.reduced_motion())
	other.process_mode = Node.PROCESS_MODE_DISABLED
	other.body.process_mode = Node.PROCESS_MODE_DISABLED
	night.folk.stopped = true
	night.walker.drive = Callable()
	night.walker.screen.let_go()
	night.sound.tick()
	Haptics.buzz(30, 1.0)


## How far round you've come: 1 right before the face, −1 behind.
func _before_face() -> float:
	var to: Vector3 = (night.walker.eye.global_position - other.look.global_position) * Vector3(1, 0, 1)
	return to.normalized().dot(Vector3(sin(_other_way), 0, cos(_other_way)))


func _let_fall() -> void:
	night.walker.near_view = false
	night.walker.eye.fight = 0.0
	_go("fall")
	_hand(0.0)
	night.sound.hush = 0.0
	night.sound.tick()
	night.folk.stopped = false
	_thunder.stream = KvEdge._bank.get("thunder", _roll)
	_thunder.play()
	Haptics.buzz(300, 1.0)
	var w: KvWalker = night.walker
	w.screen.let_go()
	w.screen.enabled = false
	w.drive = _drive
	_fall_from = w.eye.global_position
	w.eye.top_level = true
	w.hold_eye = true
	other.process_mode = Node.PROCESS_MODE_INHERIT
	other.body.process_mode = Node.PROCESS_MODE_INHERIT


## Lightning: two beats, never more than three a second. While time stands the light stands too, weaker.
func _light(dt: float) -> void:
	if _flash_s < 0.0:
		return
	_flash_s += dt
	var calm := Settings.reduced_motion()
	var peak := 0.0 if calm else maxf(exp(-_flash_s * 9.0), 0.8 * exp(-absf(_flash_s - 0.38) * 12.0))
	var held := 0.42 if step == "still" else 0.0
	_flash.light_energy = maxf(1.9 * peak, held)
	_flash.visible = _flash.light_energy > 0.01
	if step != "still" and _flash_s > 1.5:
		_flash_s = -1.0
		_flash.visible = false


func _end() -> void:
	stop()
	over.emit()


## Puts everything back, also when the night is left in the middle.
func stop() -> void:
	step = ""
	_dark.visible = false
	_flash_s = -1.0
	_flash.visible = false
	var w: KvWalker = night.walker
	w.drive = Callable()
	w.hold_eye = false
	w.look.reach[1] = Vector3.INF
	w.look.reach_k[1] = 0.0
	w.look.grip = 0.0
	w.screen.enabled = true
	night.folk.stopped = false
	if is_instance_valid(other):
		other.queue_free()
	other = null
	w.place(back, -PI / 2)
