class_name KvHome
extends Node3D
## The end of a night (chapter 44, 29:00, D-1777): your room, the oil lamp, a kettle that begins to sing. The little clock on
## the table goes again, and it reads 3:18. Drink, look, lie down: the bed ends the night, nothing else does.
## Who was wrong three times hears two soft knocks. Half a key comes sliding under the door. The story goes on.

const COMES_S := 2.6                     ## the street first, then black
const SAYS_S := 4.5
const KNOCK_S := 7.0
const SLIDES_S := 1.1
const BED_S := 9.0                       ## then the bed calls
const OUT_S := 60.0                      ## whoever walks out again wakes up in bed all the same
const LAMP := Vector3(6.60, 0.905, -3.45)                  ## the flame, in the room's metres
const CLOCK := Vector3(6.33, 0.733, -3.40)
const SPOUT := Vector3(7.37, 0.66, -3.30)
const BED := Vector3(4.75, 0.6, -0.8)
const TABLE := Vector3(6.02, 0.738, -3.44)
const UNDER_DOOR := Vector3(3.62, 0.006, -1.72)
const LIES := Vector3(4.42, 0.006, -1.78)
const WEAK := 0.0                        ## the bulb is off: only the lamp
const RATE := 22050

static var _bank := {}

var night: KvNight
var state := ""                          ## "", coming, home, sleeps
var lost := false                        ## wrong three times
var half := false                        ## you have his half of the key
var drunk := false
var file := "user://kv_home.json"
var key: MeshInstance3D
var dial: MeshInstance3D
var _case: MeshInstance3D
var _t := 0.0
var _out := 0.0
var _step := 0                           ## what has happened already
var _tick := -1
var _light := OmniLight3D.new()
var _flame := MeshInstance3D.new()
var _steam := KvSteam.new()
var _ticks := AudioStreamPlayer3D.new()
var _kettle := AudioStreamPlayer3D.new()
var _voice := AudioStreamPlayer3D.new()


func _ready() -> void:
	if night.lane.room == null:
		return
	transform = night.lane.room.global_transform
	_light.light_color = Color(1.0, 0.66, 0.34)
	_light.light_energy = 1.5
	_light.omni_range = 6.0
	_light.omni_attenuation = 0.9
	_light.shadow_enabled = true
	_light.shadow_bias = 0.03
	_light.position = LAMP + Vector3(0, 0.16, 0.10)           # above its glass, or it would only light its own chimney
	_light.add_to_group("kv_scene_light")
	add_child(_light)
	_flame.mesh = _drop()
	_flame.position = LAMP
	_flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_flame)
	_make_clock()
	key = MeshInstance3D.new()
	key.mesh = half_a_key()
	key.material_override = KvThings.material()
	key.scale = Vector3.ONE * 1.35
	add_child(key)
	_steam.position = SPOUT
	_steam.direction = Vector3(-0.7, 0.8, 0.1)
	_steam.initial_velocity_min = 0.16
	_steam.initial_velocity_max = 0.26
	_steam.modulate_much(1.5)
	add_child(_steam)
	if _bank.is_empty():
		_bank = {"tick": make_tick(), "kettle": make_kettle(), "knocks": make_knocks(), "slide": make_slide()}
	for v: AudioStreamPlayer3D in [_ticks, _kettle, _voice]:
		v.bus = KvSound.WORLD
		add_child(v)
	_ticks.stream = _bank.tick
	_ticks.position = CLOCK
	_ticks.unit_size = 1.2
	_kettle.stream = _bank.kettle
	_kettle.position = SPOUT
	_kettle.unit_size = 1.4
	night.walker.screen.hand.done.connect(_chosen)
	var kept: Variant = JSON.parse_string(FileAccess.get_file_as_string(file)) if FileAccess.file_exists(file) else null
	half = kept is Dictionary and kept.get("half", false)
	_show()


func can() -> bool:
	return night.link == null and night.lane.room != null


func is_on() -> bool:
	return state != ""


## The case is closed and 3:17 has been.
func begin() -> void:
	if state != "":
		return
	state = "coming"
	lost = night.case.book.state == "unsolved"
	drunk = false
	_t = 0.0
	_out = 0.0
	_step = 0


func new_night() -> void:
	if state != "":
		night.lane.bulb = 1.0
	state = ""
	_kettle.stop()
	_show()


func options() -> Array:
	if state != "home":
		return []
	var out := []
	if key.visible and not half and _step >= 4:
		out.append({"id": "home/key", "at": to_global(key.position + Vector3.UP * 0.05), "verb": "take", "reach": 1.6, "hold": 0.3, "first": 1})
	if not drunk and _t > SAYS_S:
		out.append({"id": "home/tea", "at": to_global(SPOUT), "verb": "drink", "reach": 1.4, "hold": 0.6})
	if _t > SAYS_S and (not lost or half or _t > KNOCK_S + 20.0):
		out.append({"id": "home/bed", "at": to_global(BED), "verb": "moon", "reach": 1.9})
	return out


func _chosen(o: Dictionary) -> void:
	match str(o.id):
		"home/key":
			take()
		"home/tea":
			drunk = true
			night.walker.needs.warm_up(20.0)
			_kettle.stop()
			_steam.emitting = false
			Haptics.buzz(30, 0.4)
		"home/bed":
			sleep()


func take() -> void:
	if half or not key.visible:
		return
	half = true
	var f := FileAccess.open(file, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"half": true}))
	Haptics.buzz(40, 0.6)
	night.case.say.line(night.folk.people.kale.data.name, tr("The other half. It was his."), true, ["key", "clocks"])
	_show()


func sleep() -> void:
	if state != "home":
		return
	state = "sleeps"
	night.new_night()


func _process(dt: float) -> void:
	if state == "" or state == "sleeps":
		return
	_t += dt
	if state == "coming":
		if _t > COMES_S and _step == 0:
			_step = 1
			night.dark(1.2, _arrive)
		return
	var fl := 1.0 + 0.05 * sin(_t * 9.0) * sin(_t * 2.3) + 0.03 * sin(_t * 23.0)
	_light.light_energy = 1.5 * fl
	_flame.scale = Vector3(1.0, 0.94 + 0.10 * fl, 1.0)
	_set_clock()
	if int(_t) != _tick:
		_tick = int(_t)
		_ticks.pitch_scale = 1.0 if _tick % 2 else 0.94
		_ticks.play()
	if not drunk:
		_kettle.volume_db = lerpf(-34.0, -12.0, smoothstep(1.0, 14.0, _t))
	if _step == 1 and _t > SAYS_S:
		_step = 2
		night.case.say.line("Meera", tr("It moved one minute. … Sleep."), true, ["clocks", "moon"])
	if _step == 2 and lost and not half and _t > KNOCK_S:
		_step = 3
		_voice.position = Vector3(3.6, 1.2, -1.6)
		_voice.stream = _bank.knocks
		_voice.play()
		night.heard.hear("knock", to_global(_voice.position), 0.8)
	if _step >= 3 and not half:
		var s := clampf((_t - KNOCK_S - 1.6) / SLIDES_S, 0.0, 1.0)
		if s > 0.0 and not key.visible:
			key.visible = true
			_voice.stream = _bank.slide
			_voice.position = UNDER_DOOR
			_voice.play()
			_step = 4
		s = 1.0 - pow(1.0 - s, 3.0)
		key.position = UNDER_DOOR.lerp(LIES, s)
		key.rotation = Vector3(0, 0.35 + 2.2 * s, 0)              # it turns as it comes
	_out = 0.0 if night.doorway.in_room() else _out + dt
	if _out > OUT_S:
		sleep()


func _arrive() -> void:
	state = "home"
	_t = 0.0
	_step = 1
	_tick = -1
	night.lane.bulb = WEAK
	night.minute = maxf(night.minute, 28.0)                   # it has moved
	night._put(KvNight.START, 0.0)
	night.walker.eye.yaw = -PI / 4
	_kettle.play()
	_show()
	_steam.emitting = true
	_set_clock()


func _show() -> void:
	if key == null:
		return
	var on := state == "home"
	_light.visible = on
	_flame.visible = on
	_steam.emitting = on and not drunk
	key.visible = half
	if half:
		key.position = TABLE
		key.rotation = Vector3(0, 0.5, 0)


# ---------------------------------------------------------------- the clock

## By night's clock, but never before 3:18 here: the minute has moved.
func shows() -> float:
	return KvClocks.START + maxf(floorf(night.minute), 28.0) * 60.0 + _t


func _set_clock() -> void:
	(dial.material_override as ShaderMaterial).set_shader_parameter("clocks", [Vector4(0, shows(), 0, 0)])


func _make_clock() -> void:
	var b := KvBuild.new()
	b.uv2 = Vector2(KvBuild.PAINT, 0)
	var f := Transform3D(Basis(Vector3.UP, 0.12), CLOCK)
	b.turned(f * Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, 0.065, 0)), [[0.049, 0.058], [0.054, 0.056], [0.056, 0.046], [0.056, 0.008], [0.050, 0.0], [0.002, 0.0]], Color(0.05, 0.20, 0.17, 0.35), 24)
	b.uv2 = Vector2(KvBuild.METAL, 0)
	for s: float in [-1.0, 1.0]:
		b.turned(f * Transform3D(Basis(Vector3.BACK, -s * 0.45), Vector3(s * 0.030, 0.118, 0.026)), [[0.002, 0.020], [0.014, 0.017], [0.022, 0.008], [0.023, 0.0]], KvClocks.BRASS, 12)
		b.rod([f * Vector3(s * 0.034, 0.0, 0.030), f * Vector3(s * 0.026, 0.024, 0.028)], 0.004, KvClocks.BRASS, 5)
	b.rod([f * Vector3(-0.026, 0.136, 0.026), f * Vector3(-0.012, 0.150, 0.026), f * Vector3(0.012, 0.150, 0.026), f * Vector3(0.026, 0.136, 0.026)], 0.0025, KvClocks.BRASS, 5)
	_case = MeshInstance3D.new()
	_case.mesh = b.mesh()
	_case.material_override = KvThings.material()
	add_child(_case)
	var face := KvBuild.new()
	var at := f * Transform3D(Basis.IDENTITY, Vector3(0, 0.065, 0.057))
	face.uv2 = Vector2(0, 2.0)
	face.st.set_tangent(Plane(at.basis.x, 1.0))
	for k in 32:
		for s: Vector2 in [Vector2.ZERO, Vector2.from_angle(-TAU * k / 32), Vector2.from_angle(-TAU * (k + 1) / 32)]:
			face.corner(at * Vector3(s.x * 0.049, s.y * 0.049, 0), at.basis.z, Color(0.80, 0.78, 0.70), s)
	face.count += 32
	dial = MeshInstance3D.new()
	dial.mesh = face.mesh()
	var m := ShaderMaterial.new()
	m.shader = preload("res://game/kv/world/court/kv_dials.gdshader")
	KvFog.join(m)
	dial.material_override = m
	dial.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(dial)
	_set_clock()


# ---------------------------------------------------------------- made here

## A long iron key, sawn through the middle: his half has the ring.
static func half_a_key() -> ArrayMesh:
	var b := KvBuild.new()
	b.uv2 = Vector2(KvBuild.METAL, 1)
	var iron := Color(0.62, 0.46, 0.22, 0.24)
	var ring := []
	for k in 17:
		ring.append(Vector3(-0.038 + cos(TAU * k / 16.0) * 0.019, 0.004, sin(TAU * k / 16.0) * 0.015))
	b.rod(ring, 0.0036, iron, 6)
	b.rod([Vector3(-0.020, 0.004, 0), Vector3(0.030, 0.004, 0)], 0.0042, iron, 8)
	b.rod([Vector3(-0.014, 0.004, 0), Vector3(-0.008, 0.004, 0)], 0.0066, iron, 8)
	b.rod([Vector3(0.0298, 0.004, 0), Vector3(0.0304, 0.004, 0)], 0.0041, Color(0.72, 0.62, 0.45, 0.2), 8)      # where the saw went, it shines
	return b.mesh()


static func _drop() -> ArrayMesh:
	var b := KvBuild.new()
	b.turned(Transform3D.IDENTITY, [[0.002, 0.0], [0.0062, 0.007], [0.0058, 0.014], [0.0030, 0.026], [0.0004, 0.036]], Color(1, 0.7, 0.3), 8)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(1.0, 0.78, 0.42)
	m.emission_enabled = true
	m.emission = Color(1.0, 0.62, 0.22)
	m.emission_energy_multiplier = 2.5
	m.disable_fog = true
	return b.mesh(m)


static func _wave(seconds: float, f: Callable, loops := false) -> AudioStreamWAV:
	var n := int(RATE * seconds)
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		data.encode_s16(i * 2, int(clampf(f.call(float(i) / RATE), -1.0, 1.0) * 30000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.data = data
	if loops:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_end = n
	return w


static func make_tick() -> AudioStreamWAV:
	return _wave(0.07, func(t: float) -> float: return 0.5 * sin(TAU * 2350.0 * t) * exp(-t * 170.0) + 0.35 * sin(TAU * 880.0 * t) * exp(-t * 95.0))


## Water that is nearly boiling: a soft rush with small bubbles, and a thin note above.
static func make_kettle() -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 318
	var low := [0.0, 0.0]
	return _wave(2.0, func(t: float) -> float:
		var r := rng.randf_range(-1.0, 1.0)
		low[0] += (r - low[0]) * 0.30
		low[1] += (low[0] - low[1]) * 0.08
		var edge := minf(minf(t, 2.0 - t) / 0.08, 1.0)
		return edge * (0.55 * (low[0] - low[1]) * (0.75 + 0.25 * sin(TAU * 9.0 * t)) + 0.05 * sin(TAU * 1850.0 * t + 0.6 * sin(TAU * 5.0 * t))) + (1.0 - edge) * 0.5 * (low[0] - low[1]), true)


## An old man's hand: two, and not loud.
static func make_knocks() -> AudioStreamWAV:
	return _wave(1.2, func(t: float) -> float:
		var v := 0.0
		for at: float in [0.0, 0.55]:
			var s := t - at
			if s >= 0.0:
				v += sin(TAU * 128.0 * s) * exp(-s * 30.0) + 0.4 * sin(TAU * 290.0 * s) * exp(-s * 52.0)
		return 0.55 * v)


## Iron over boards, then it lies.
static func make_slide() -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var low := [0.0]
	return _wave(1.4, func(t: float) -> float:
		low[0] += (rng.randf_range(-1.0, 1.0) - low[0]) * 0.45
		var v: float = low[0] * 0.30 * maxf(1.0 - t / 0.9, 0.0) * (0.6 + 0.4 * sin(TAU * 31.0 * t))
		for at: float in [0.0, 0.62, 0.80]:
			var s := t - at
			if s >= 0.0:
				v += 0.28 * (sin(TAU * 2900.0 * s) + 0.6 * sin(TAU * 4300.0 * s)) * exp(-s * 26.0)
		return v)
