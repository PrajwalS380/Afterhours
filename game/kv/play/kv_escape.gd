class_name KvEscape
extends Node3D
## After the stranger at your door (chapter 44, 3:00 to 3:40, D-1766): heavy steps come up the stairs and a light grows in
## the hall. The wind throws your back window open. Outside is a ledge as wide as a foot, and one foot slips. From the
## wing's roof you hear three knocks, a pause, one, behind you now: somebody stands on the ledge, where you just stood,
## and looks at you.
## Nothing is forced. Stay, or go out by the door, and the steps stop and go down again. Nobody can fall or be hurt.

signal ended(how: String)                ## seen, away, stayed, door

const FIRST_S := 1.6                     ## quiet after the stranger
const STEP_S := 0.72
const STEPS := 15
const BANG_S := 5.2                      ## the window
const HERE_S := FIRST_S + STEP_S * STEPS ## they stand at your door
const WAITS_S := 4.0
const DOWN := 9                          ## steps you hear going down again
const SEEN_S := 1.3
const LOOKS_S := 25.0                    ## he doesn't stand there for ever
const GONE_M := 17.0
const DARK_S := 2.4
const STAIRS := Vector3(16.6, 0.0, -3.0)
const HALL := Vector3(16.1, 1.75, -3.25)              ## a light in a hand, seen through your door
const WINDOW := Vector3(18.95, 0.0, -5.45)                 ## the middle of its sill, seen from above
const STANDS := Vector3(20.35, 0.0, -5.66)                  ## on the ledge
const SLIP_X := 21.0
const WEAK := 0.28                       ## your bulb while they come
const RATE := 22050

static var _bank := {}

var night: KvNight
var state := ""                          ## "", steps, down, ledge, wing, dark
var figure: KvBody
var slipped := false
var _t := 0.0
var _n := 0
var _seen := 0.0
var _bulb := 1.0
var _top := 0.0
var _hall := OmniLight3D.new()
var _out: OmniLight3D                    ## the street lamp that went out
var _cold := OmniLight3D.new()
var _behind := OmniLight3D.new()
var _voice := AudioStreamPlayer3D.new()


func _ready() -> void:
	_top = night.lane.plan.data.heights.wing
	for l: OmniLight3D in [_hall, _cold, _behind]:
		l.visible = false
		add_child(l)
	_hall.light_color = Color(1.0, 0.78, 0.46)
	_hall.omni_range = 7.0
	_hall.omni_attenuation = 0.8
	_hall.shadow_enabled = true               # only through the door, never through your wall
	_hall.shadow_bias = 0.04
	_hall.position = HALL + Vector3.UP * _top
	_cold.light_color = Color(0.55, 0.74, 1.0)
	_cold.omni_range = 2.6
	_cold.position = WINDOW + Vector3(0, _top + 1.35, 0.45)
	_behind.light_color = Color(1.0, 0.80, 0.50)
	_behind.omni_range = 4.0
	_behind.shadow_enabled = true
	_behind.position = WINDOW + Vector3(0.25, _top + 1.55, -0.75)      # the light of your window, on his side
	_voice.bus = KvSound.WORLD
	_voice.unit_size = 5.0
	add_child(_voice)
	if _bank.is_empty():
		_bank = {"bang": make_bang(), "tile": make_tile(), "knocks": KvDoorway.knocks()}
	night.doorway.gone.connect(func() -> void:
		if is_inside_tree() and night.doorway.on == false and night.doorway.in_room():
			start())


func new_night() -> void:
	_end("")


func is_on() -> bool:
	return state != ""


func start() -> void:
	if state != "" or not night.doorway.in_room() or not night.is_inside_tree():
		return
	state = "steps"
	slipped = false
	_t = 0.0
	_n = 0
	_seen = 0.0
	_bulb = maxf(night.lane.bulb, 0.6)
	# The lamp in the lane below dies first. A phone lights each mesh with 8 lamps only, and the house has 8 already.
	for l in night.lane.lamp_nodes:
		if l.visible and (_out == null or l.global_position.distance_squared_to(_hall.global_position) < _out.global_position.distance_squared_to(_hall.global_position)):
			_out = l
	if _out:
		_out.visible = false


func on_ledge() -> bool:
	var p := night.walker.body.global_position
	return absf(p.y - _top) < 0.35 and p.x > 19.6 and p.x < 22.6 and p.z < -5.3 and p.z > -6.5


func on_wing() -> bool:
	var p := night.walker.body.global_position
	return absf(p.y - _top) < 0.7 and p.x > 22.5 and p.x < 27.3 and p.z < -5.7 and p.z > -11.2


func _process(dt: float) -> void:
	if state == "":
		return
	if night.moment.on or night.past.on:
		_end("away")
		return
	var was := _t
	_t += dt
	match state:
		"steps":
			_come_up(was)
			_leaving()
		"down":
			while _n < DOWN and _t > STEP_S * 0.8 * _n:
				_foot(float(STEPS - _n * 1.5) / STEPS, 0.8 - 0.06 * _n)
				_n += 1
			_hall.light_energy = 5.0 * maxf(1.0 - _t / 4.0, 0.0)
			_breathe()
			if _n >= DOWN and _t > STEP_S * DOWN:
				_end("stayed")
			else:
				_leaving()
		"ledge":
			_hall.visible = false
			_cold.visible = false
			if not slipped and on_ledge() and night.walker.body.global_position.x > SLIP_X:
				_slip()
			if on_wing():
				_stand_on_ledge()
			elif night.doorway.in_room() and _t > 1.0:
				_end("stayed")                   # back in: nobody is there
			elif not on_ledge() and not night.walker.limbs.busy(night.walker.body) and _t > 4.0 and not _by_window():
				_end("away")
		"wing":
			_look_back(dt)
		"dark":
			night.lane.bulb = 0.0 if _t < DARK_S else minf(_bulb, (_t - DARK_S) / 1.5)
			if _t > DARK_S + 1.5:
				_end("seen")


## Heavier and nearer with each step, and with a light in the hand.
func _come_up(was: float) -> void:
	while _n < STEPS and _t > FIRST_S + STEP_S * _n:
		_foot(float(_n) / STEPS, lerpf(0.55, 1.25, float(_n) / STEPS))
		_n += 1
	_hall.visible = _t > FIRST_S
	night.lane.bulb = lerpf(_bulb, _bulb * WEAK, smoothstep(0.3, 2.5, _t)) * (1.0 + 0.12 * sin(_t * 31.0) * sin(_t * 7.0))
	_hall.light_energy = 5.0 * smoothstep(FIRST_S, HERE_S, _t) * (1.0 + 0.10 * sin(_t * 17.0) * sin(_t * 5.0))
	if was < BANG_S and _t >= BANG_S:
		_play("bang", WINDOW + Vector3.UP * (_top + 1.4), 2.0)
		Haptics.buzz(60, 0.7)
		night.case.say.line("Meera", tr("The window. Run."), true, ["window", "run"])
		if not Settings.reduced_motion():
			night.lane.room.flash(1.0)
			create_tween().tween_method(night.lane.room.flash, 1.0, 0.0, 0.5)
	_breathe()
	if _t > HERE_S + WAITS_S:                # they stand there, and nothing happens. That is the worst part
		state = "down"
		_t = 0.0
		_n = 0


## The way out glows until you take it or it's over.
func _breathe() -> void:
	_cold.visible = state == "down" or _t > BANG_S
	_cold.light_energy = 1.2 + 3.2 * pow(0.5 - 0.5 * cos(TAU * _t / 2.4), 2.0)


func _leaving() -> void:
	var b := night.walker.body
	if b.is_mantling() and b.way_now == "window" or on_ledge():
		state = "ledge"
		_t = 0.0
	elif not night.doorway.in_room() and not _by_window():
		_end("door")


func _by_window() -> bool:
	var p := night.walker.body.global_position
	return Vector2(p.x - WINDOW.x, p.z - WINDOW.z).length() < 1.3 and absf(p.y - _top) < 1.6


## `up`: 0 a floor below, 1 at your door.
func _foot(up: float, weight: float) -> void:
	var at := STAIRS + Vector3(0.5 * clampf(up * 3.0 - 2.0, 0.0, 1.0), _top - 3.0 * (1.0 - minf(up * 1.2, 1.0)), 0.25 * sin(up * 9.0))
	night.steps._play("stairs", "wood", at, weight, at.distance_to(night.walker.eye.global_position), night.walker.eye.global_position)


func _slip() -> void:
	slipped = true
	night.walker.stumble(0.55)
	Haptics.buzz(90, 1.0)
	_play("tile", night.walker.body.global_position, 0.0)


func _to_you() -> float:
	var d := night.walker.body.global_position - STANDS
	return atan2(d.x, d.z)


func _stand_on_ledge() -> void:
	state = "wing"
	_t = 0.0
	_seen = 0.0
	figure = KvBody.new()
	figure.who = "arjun"                      # an outline, as at the door
	figure.steps.ground = night.ground
	add_child(figure)
	var dark := StandardMaterial3D.new()      # wet and black: a shape with an edge of light, never a face
	dark.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dark.albedo_color = Color(0.006, 0.007, 0.010, 0.97)
	dark.roughness = 0.6
	for m: MeshInstance3D in figure.skeleton.find_children("*", "MeshInstance3D", true, false):
		if m.material_overlay == null:            # over his own skin, which still moves and blinks. The coat stays a coat
			m.material_overlay = dark
	figure.put_on(Color(0.05, 0.055, 0.06))
	figure.place(STANDS + Vector3.UP * _top, _to_you())
	_behind.visible = true
	_play("knocks", WINDOW + Vector3.UP * (_top + 1.2), 6.0)


func _look_back(dt: float) -> void:
	_behind.light_energy = 3.0 * smoothstep(0.0, 0.6, _t)
	figure.look_at_point = night.walker.look.bone_at("head")
	figure.move(dt, figure.global_position, _to_you(), Vector3.ZERO)
	var head := figure.global_position + Vector3.UP * 1.5
	var eye := night.walker.eye
	if eye.is_position_in_frustum(head) and get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(eye.global_position, head, 1, [night.walker.body.get_rid()])).is_empty():
		_seen += dt
	var far := head.distance_to(night.walker.body.global_position)
	if _seen > SEEN_S or _t > LOOKS_S or far > GONE_M or far < 2.0:
		if _seen > 0.0:
			Haptics.buzz(40, 0.5)
		if not Settings.reduced_motion():
			night.far.lightning(Vector3(-0.6, 0, -1), 1.2)
		_away_with_him()
		night.lane.bulb = 0.0
		state = "dark"                        # your window goes out
		_t = 0.0


func _away_with_him() -> void:
	_behind.visible = false
	if is_instance_valid(figure):
		figure.queue_free()
	figure = null


func _end(how: String) -> void:
	if state == "":
		return
	night.lane.bulb = _bulb
	if _out:
		_out.visible = true
	_out = null
	state = ""
	_hall.visible = false
	_cold.visible = false
	_away_with_him()
	if how != "":
		ended.emit(how)


func _play(what: String, at: Vector3, db: float) -> void:
	_voice.stream = _bank[what]
	_voice.global_position = at
	_voice.volume_db = db
	_voice.play()
	night.heard.hear("knock" if what == "knocks" else "clatter", at, 0.9)


# ---------------------------------------------------------------- the sounds, made here

## A wooden shutter thrown against the wall, and once more, weaker.
static func make_bang() -> AudioStreamWAV:
	return _make(1.3, [[0.0, 1.0], [0.33, 0.45], [0.52, 0.2]], [[118.0, 17.0, 0.9], [231.0, 24.0, 0.55], [402.0, 36.0, 0.35], [910.0, 70.0, 0.2]], 60.0, 0.9)


## Something loose breaks off below your foot, falls and lands a long way down.
static func make_tile() -> AudioStreamWAV:
	return _make(2.4, [[0.0, 0.75], [0.09, 0.4], [0.17, 0.3], [1.62, 0.32], [1.70, 0.2], [1.79, 0.1]], [[640.0, 40.0, 0.4], [1310.0, 55.0, 0.3], [2240.0, 80.0, 0.2], [170.0, 45.0, 0.5]], 38.0, 0.7)


static func _make(long: float, hits: Array, rings: Array, dust: float, noise: float) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(int(long * RATE) * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	for i in data.size() >> 1:
		var t := float(i) / RATE
		var v := 0.0
		for q: Array in hits:
			var s: float = t - q[0]
			if s >= 0.0 and s < 0.6:
				for r: Array in rings:
					v += q[1] * r[2] * sin(TAU * r[0] * s) * exp(-s * r[1])
				v += q[1] * noise * rng.randf_range(-1, 1) * exp(-s * dust)
		data.encode_s16(i * 2, int(tanh(v * 0.8) * 31000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.data = data
	return w
