class_name KvEscape
extends Node3D
## After the stranger at your door (chapter 44, 3:00 to 3:40, D-1766): heavy steps come up the stairs and a light grows in
## the hall. The wind throws your back window open. Outside is a ledge as wide as a foot, and one foot slips. From the
## wing's roof you hear three knocks, a pause, one, behind you now: somebody stands on the ledge, where you just stood,
## and looks at you.
## Nothing is forced. Stay, and the steps go down again. Open the door instead (D-1776): nobody is there. Wet prints, and
## a light that hurries down the stairs, always one turn ahead of you, and out by the back door. Nobody can fall or be hurt.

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
const FLEES := 2.7                       ## m/s down the stairs …
const AHEAD := 2.3                       ## … never nearer than this below you
const CHASE_S := 24.0
const LANTERN := 1.0
const BACK_DOOR := Vector3(17.13, 1.3, -5.0)          ## y above the ground floor
const WEAK := 0.28                       ## your bulb while they come
const RATE := 22050

static var _bank := {}

var night: KvNight
var state := ""                          ## "", steps, down, stairs, ledge, wing, dark
var figure: KvBody
var slipped := false
var _t := 0.0
var _n := 0
var _seen := 0.0
var _bulb := 1.0
var _low := 0.0                          ## how high the fleeing light is
var _out := 0.0                          ## and how far on its way to the back door, 0…1
var _prints: MeshInstance3D
var _dark := false                       ## the house has no light
var _top := 0.0
var _hall := OmniLight3D.new()
var _cold := OmniLight3D.new()
var _behind := OmniLight3D.new()
var _voice := AudioStreamPlayer3D.new()


func _ready() -> void:
	_top = night.lane.plan.data.heights.wing
	for l: OmniLight3D in [_hall, _cold, _behind]:
		l.visible = false
		l.add_to_group("kv_scene_light")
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
	if _prints:
		_prints.queue_free()
		_prints = null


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


func on_ledge() -> bool:
	var p := night.walker.body.global_position
	return absf(p.y - _top) < 0.35 and p.x > 19.6 and p.x < 22.6 and p.z < -5.3 and p.z > -6.5


func on_wing() -> bool:
	var p := night.walker.body.global_position
	return absf(p.y - _top) < 0.7 and p.x > 22.5 and p.x < 27.3 and p.z < -5.7 and p.z > -11.2


func _process(dt: float) -> void:
	if state == "":
		return
	if night.moment.on or night.in_past():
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
		"stairs":
			_after_the_light(dt)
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
		_nobody_there()


## You opened the door. The landing is empty and wet, and somebody runs down.
func _nobody_there() -> void:
	state = "stairs"
	_t = 0.0
	_n = 0
	_low = _top + 0.2
	_out = 0.0
	_cold.visible = false
	_hall.visible = true
	_hall.light_energy = LANTERN
	night.lane.bulb = _bulb
	_house_dark(true)
	Haptics.buzz(50, 0.6)
	if _prints == null:
		_prints = MeshInstance3D.new()
		_prints.mesh = wet_feet()
		var wet := StandardMaterial3D.new()
		wet.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		wet.albedo_color = Color(0.015, 0.018, 0.022, 0.62)
		wet.roughness = 0.06
		wet.cull_mode = BaseMaterial3D.CULL_DISABLED
		wet.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_ALWAYS      # one puddle, not circles over circles
		_prints.material_override = wet
		_prints.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_prints.position = Vector3(17.42, _top + 0.006, -3.25)
		add_child(_prints)


## All lamps of D'Souza Building. When they come back, the tubes flash first (KvLamps).
func _house_dark(on: bool) -> void:
	if on != _dark and night.lane.lights:
		_dark = on
		night.lane.lights.dim("house/N3", 0.0 if on else 1.0, 0.12)


func _after_the_light(dt: float) -> void:
	var ground: float = night.lane.plan.plot("N3").floor
	var you := night.walker.body.global_position
	var least := ground + 0.15
	_low = move_toward(_low, maxf(minf(_low, you.y - AHEAD), least), FLEES * dt) if _t > 0.35 else _low
	if _low <= least + 0.01 and you.y < ground + 4.0:
		_out = move_toward(_out, 1.0, dt / 0.7)
	var way := HALL.lerp(BACK_DOOR, _out)
	_hall.position = Vector3(way.x + 0.22 * sin(_t * 5.1) * (1.0 - _out), _low + 1.2, way.z + 0.18 * cos(_t * 5.1) * (1.0 - _out))      # it swings in a hand
	_hall.light_energy = LANTERN * (1.0 + 0.14 * sin(_t * 19.0) * sin(_t * 7.0))
	var runs := _out > 0.0 or _low > maxf(you.y - AHEAD, least) + 0.02
	if runs and _t > 0.30 * (_n + 1):
		_n = int(_t / 0.30)
		night.steps._play("stairs", "wood", _hall.position + Vector3.DOWN, 1.1, _hall.position.distance_to(night.walker.eye.global_position), night.walker.eye.global_position)
	if _out >= 1.0:
		_play("bang", BACK_DOOR + Vector3.UP * ground, 0.0)
		_end("door")
	elif _t > CHASE_S or (_t > 5.0 and night.doorway.in_room()):
		_end("stayed" if night.doorway.in_room() else "door")


## Two bare, wet feet that turned round at your door.
static func wet_feet() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for q: Array in [[0.10, 0.09, PI], [0.12, -0.10, PI - 0.15], [-0.22, 0.12, 0.35], [-0.46, -0.07, 0.10]]:      # to the right is your door
		var foot := Transform3D(Basis(Vector3.UP, q[2]), Vector3(q[0], 0, q[1]))
		var side := signf(q[1])
		var spots := [[-0.085, 0.0, 0.034, 0.030], [0.045, 0.004 * side, 0.052, 0.042], [-0.022, -0.016 * side, 0.066, 0.021]]
		for k in 5:
			spots.append([0.122 - 0.011 * k, side * (0.032 - 0.018 * k), 0.017 - 0.0016 * k, 0.0125 - 0.0010 * k])
		for j in spots.size():
			var s: Array = spots[j]
			for i in 10:
				for a: float in [-1.0, float(i + 1), float(i)]:
					st.set_normal(Vector3.UP)
					st.add_vertex(foot * (Vector3(-s[0], -0.0004 * j, s[1]) + (Vector3.ZERO if a < 0.0 else Vector3(cos(TAU * a / 10.0) * s[2], 0, sin(TAU * a / 10.0) * s[3]))))
	return st.commit()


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
	state = ""
	_hall.visible = false
	_hall.position = HALL + Vector3.UP * _top
	_house_dark(false)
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
