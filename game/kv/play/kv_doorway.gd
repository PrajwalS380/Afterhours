class_name KvDoorway
extends Node3D
## The picture of our logo, once a night (chapter 44, 2:46): you have just come back from the past. Three knocks, a pause,
## one. The bulb dies for a moment, and a stranger in a long coat stands in your door with light behind. Go near, look away
## or wait, and nobody was there. Nobody is hurt, and your hands stay yours.

signal gone

const WAIT_S := 3.0                       ## after the past: first you read what you saw
const KNOCKS := [0.0, 0.42, 0.84, 1.90]   ## s
const COMES_S := 2.9                      ## the bulb dies
const DARK_S := 0.28
const WORDS_S := 4.4
const LONG_S := 15.0
const TOO_NEAR := 1.2                     ## m
const AWAY_S := 0.7                       ## looked away this long after having seen
const RATE := 22050
const AT := Vector3(17.42, 0.0, -3.25)    ## just behind the frame of 3-A
const LIGHT := Vector3(16.1, 1.75, -3.25)
const FROM_ROOM := Rect2(17.9, -5.3, 4.3, 3.6)             ## x, z of 3-A: only who is here gets the visit

var night: KvNight
var on := false
var done := false                         ## tonight
var figure: KvBody
var _light := OmniLight3D.new()
var _knock := AudioStreamPlayer3D.new()
var _t := 0.0
var _seen := false
var _away := 0.0
var _out := -1.0                          ## s since it began to end
var _bulb := 1.0
var _said := false


func _ready() -> void:
	_knock.bus = KvSound.WORLD
	_knock.unit_size = 4.0
	_knock.position = Vector3(17.8, 13.5, -2.8)
	add_child(_knock)
	_light.light_color = Color(1.0, 0.80, 0.50)
	_light.omni_range = 7.0
	_light.shadow_enabled = true              # one light, a few seconds: his shadow reaches into your room
	_light.shadow_bias = 0.04
	_light.omni_attenuation = 0.8
	_light.visible = false
	_light.add_to_group("kv_scene_light")
	add_child(_light)


func new_night() -> void:
	_stop()
	done = false


func _exit_tree() -> void:
	_stop()


func in_room() -> bool:
	var p := night.walker.body.global_position
	return FROM_ROOM.has_point(Vector2(p.x, p.z)) and p.y > 12.0


func start() -> void:
	if on or done or not in_room():
		return
	on = true
	done = true
	_t = -WAIT_S
	_seen = false
	_away = 0.0
	_out = -1.0
	_said = false
	_knock.stream = knocks()


func _process(dt: float) -> void:
	if not on:
		return
	var was := _t
	_t += dt
	if was < 0.0 and _t >= 0.0:
		_bulb = night.lane.bulb
		_knock.play()
	if _t < COMES_S:
		return
	if was < COMES_S:
		_come()
	if not _said and _t >= WORDS_S:
		_said = true
		night.case.say.line("Meera", tr("How many knocks? … The window. Now."), true, ["knock", "window"])
	if _out >= 0.0:
		_out += dt
		_light.visible = false
		night.lane.bulb = 0.0 if _out < DARK_S else _bulb
		if _out >= DARK_S:
			_stop()
		return
	var k := _t - COMES_S
	night.lane.bulb = 0.0 if k < DARK_S else minf(_bulb, 0.12)
	_light.visible = k >= DARK_S
	_light.light_energy = 5.0 * smoothstep(DARK_S, DARK_S + 0.5, k) * (1.0 + 0.05 * sin(k * 23.0) * sin(k * 7.0))
	figure.visible = k >= DARK_S
	figure.look_at_point = night.walker.look.bone_at("head")
	figure.move(dt, figure.global_position, PI / 2, Vector3.ZERO)
	var eye := night.walker.eye
	var chest := figure.global_position + Vector3.UP * 1.2
	if k > DARK_S and eye.is_position_in_frustum(chest):
		_seen = true
		_away = 0.0
	elif _seen:
		_away += dt
	if k > LONG_S or _away > AWAY_S or night.walker.body.global_position.distance_to(figure.global_position) < TOO_NEAR and k > DARK_S + 0.4 or not in_room():
		_out = 0.0
		figure.visible = false


func _come() -> void:
	var y: float = night.lane.plan.data.heights.wing
	figure = KvBody.new()
	figure.who = "arjun"                      # only an outline: nobody can say who it was
	figure.steps.ground = night.ground
	add_child(figure)
	figure.put_on(Color(0.07, 0.075, 0.08))
	figure.place(Vector3(AT.x, y, AT.z), PI / 2)
	figure.visible = false
	_light.position = Vector3(LIGHT.x, y + LIGHT.y, LIGHT.z)


func _stop() -> void:
	if not on:
		return
	on = false
	_light.visible = false
	if is_instance_valid(figure):
		figure.queue_free()
	figure = null
	if is_instance_valid(night) and is_instance_valid(night.lane):
		night.lane.bulb = _bulb
	gone.emit()


## Knuckles on an old door frame.
static func knocks() -> AudioStreamWAV:
	var n := int(RATE * (KNOCKS[-1] + 0.5))
	var data := PackedByteArray()
	data.resize(n * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	for i in n:
		var t := float(i) / RATE
		var v := 0.0
		for k in KNOCKS.size():
			var s: float = t - KNOCKS[k]
			if s >= 0.0 and s < 0.4:
				var hard: float = [0.8, 0.9, 1.0, 0.75][k]
				v += hard * (sin(TAU * 142.0 * s) * exp(-s * 26.0) + 0.55 * sin(TAU * 311.0 * s) * exp(-s * 44.0) + 0.35 * sin(TAU * 720.0 * s) * exp(-s * 95.0) + 0.5 * rng.randf_range(-1, 1) * exp(-s * 420.0))
		data.encode_s16(i * 2, int(tanh(v * 0.9) * 30000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.data = data
	return w
