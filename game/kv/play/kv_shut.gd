class_name KvShut
extends Node3D
## Wrong three times (chapter 44, "If it goes another way", D-1778): Baba Kale closes his stall. The bulb goes out, the
## slats come down one by one, the last line of light dies, and sixty clocks fall silent. Then 3:17 comes.
## It stays shut until the next night. Nobody says a word.

const LASTS := 6.4
const BULB_S := 1.0
const FALLS_S := 1.5
const DOWN_S := 4.0
const LAST_S := 4.7                      ## the line of light below it
const NO_SKIP_S := 1.0
const HOUSE := "N6"
const WIDE := 4.06
const HIGH := 1.36
const SLATS := 13
const RATE := 22050

static var _bank := {}

var night: KvNight
var on := false
var shut := false
var _t := 0.0
var _heard := 0
var _then := Callable()
var _cam := Camera3D.new()
var _dark := ColorRect.new()
var _slats: Array[MeshInstance3D] = []
var _shut := Node3D.new()
var _line := OmniLight3D.new()
var _voice := AudioStreamPlayer3D.new()
var _sill := Vector3.ZERO                ## the middle of the window's sill


func _ready() -> void:
	var plot := night.lane.plan.plot(HOUSE)
	var hole: Array = KvLanePlan.FRONTS[HOUSE][0]
	_sill = Vector3(plot.x0 + hole[1] + hole[2] * 0.5, plot.floor + hole[3], -KvLanePlan.HALF + 0.05)
	_shut.position = _sill
	add_child(_shut)
	var b := KvBuild.new()
	b.uv2 = Vector2(KvBuild.PAINT, 0)
	var h := HIGH / SLATS
	b.box(KvBuild.at(Vector3(0, h * 0.5, 0)), Vector3(WIDE, h * 0.90, 0.016), Color(0.11, 0.21, 0.20, 0.45))
	b.box(KvBuild.at(Vector3(0, h * 0.93, 0.004)), Vector3(WIDE, h * 0.16, 0.026), Color(0.16, 0.27, 0.25, 0.40))
	var slat := b.mesh()
	for i in SLATS:
		var m := MeshInstance3D.new()
		m.mesh = slat
		m.material_override = KvThings.material()
		m.set_instance_shader_parameter("dust", 0.35)
		_shut.add_child(m)
		_slats.append(m)
	_cam.near = 0.05
	_cam.far = 200.0
	_cam.fov = 46.0
	add_child(_cam)
	_line.light_color = Color(1.0, 0.72, 0.40)
	_line.omni_range = 2.4
	_line.position = _sill + Vector3(0, 0.12, 0.22)
	_line.visible = false
	_line.add_to_group("kv_scene_light")
	add_child(_line)
	_dark.color = Color(0, 0, 0, 0)
	_dark.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dark.visible = false
	night.case.layer.add_child(_dark)
	_voice.bus = KvSound.WORLD
	_voice.unit_size = 5.0
	_voice.position = _sill + Vector3.UP * 0.6
	add_child(_voice)
	if _bank.is_empty():
		_bank = {"slat": make_slat(), "bang": make_bang()}
	_place(0.0)


func new_night() -> void:
	if shut:
		night.lane.lights.dim("house/" + HOUSE, 1.0)
		for i in KvClocks.COUNT:
			if night.lane.clocks and i != night.lane.clocks.wrong:
				night.lane.clocks.go(i)
	shut = false
	_place(0.0)


func play(then: Callable) -> void:
	on = true
	_t = 0.0
	_heard = 0
	_then = then
	night.walker.screen.enabled = false
	night.walker.screen.visible = false
	_dark.color.a = 1.0
	_dark.visible = true
	_cam.global_position = _sill + Vector3(-2.3, 0.75, 3.15)
	_cam.look_at(_sill + Vector3(0.15, 0.50, 0))
	_cam.make_current()
	var away := _cam.global_position - _sill
	night.folk.face["kale"] = atan2(away.x, away.z)          # he looks at you once more


func _process(dt: float) -> void:
	if not on:
		return
	_t += dt
	var k := _t / LASTS
	_cam.global_position = _sill + Vector3(-2.3 + 0.25 * k, 0.75 - 0.10 * k, 3.15 - 0.45 * k)
	_cam.look_at(_sill + Vector3(0.15, 0.50 - 0.25 * smoothstep(FALLS_S, DOWN_S, _t), 0))
	_dark.color.a = maxf(1.0 - smoothstep(0.05, 0.7, _t), smoothstep(LASTS - 0.6, LASTS, _t))
	if _t > BULB_S and not shut:
		shut = true
		night.lane.lights.dim("house/" + HOUSE, 0.0, 0.25)
		night.sound.tick()
	var down := clampf((_t - FALLS_S) / (DOWN_S - FALLS_S), 0.0, 1.0)
	_place(down)
	_line.visible = _t > FALLS_S and _t < LAST_S
	_line.light_energy = 0.9 * smoothstep(FALLS_S, FALLS_S + 0.8, _t) * lerpf(1.0, 0.45, down)
	var n := int(down * SLATS)
	if n > _heard:
		_heard = n
		_play("bang" if n >= SLATS else "slat", 0.92 + 0.02 * (n % 5))
		if n >= SLATS:
			Haptics.buzz(60, 0.8)
	if _t >= LAST_S and _t - dt < LAST_S and night.lane.clocks:
		night.lane.clocks.stop_all()
	if _t >= LASTS:
		finish()


func finish() -> void:
	if not on:
		return
	on = false
	_place(1.0)
	_line.visible = false
	night.folk.face.erase("kale")
	if night.lane.clocks:
		night.lane.clocks.stop_all()
	_cam.clear_current(false)
	var w := night.walker
	w.eye.make_current()
	w.screen.enabled = true
	w.screen.visible = true
	create_tween().tween_property(_dark, "color:a", 0.0, 0.8)
	var f := _then
	_then = Callable()
	if f.is_valid():
		f.call()


func _input(e: InputEvent) -> void:
	if on and _t > NO_SKIP_S and e is InputEventScreenTouch and e.pressed and _t < LASTS - 0.6:
		if not shut:
			shut = true
			night.lane.lights.dim("house/" + HOUSE, 0.0, 0.25)
		_t = LASTS - 0.6


## 0: rolled up above the window. 1: it stands on the sill. It falls in small steps, as a hand pulls a chain.
func _place(down: float) -> void:
	var n := down * SLATS
	var steps := floorf(n) + smoothstep(0.55, 1.0, n - floorf(n))
	var h := HIGH / SLATS
	_shut.visible = down > 0.0
	for i in SLATS:                          # slat 0 is the lowest
		var y := HIGH - steps * h + i * h
		_slats[i].visible = y < HIGH - h * 0.5
		_slats[i].position = Vector3(0, y, 0)


func _play(what: String, pitch: float) -> void:
	_voice.stream = _bank[what]
	_voice.pitch_scale = pitch
	_voice.play()


static func make_slat() -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 13
	return KvHome._wave(0.22, func(t: float) -> float:
		return 0.30 * rng.randf_range(-1.0, 1.0) * exp(-t * 60.0) + 0.30 * sin(TAU * 610.0 * t) * exp(-t * 34.0) + 0.18 * sin(TAU * 1430.0 * t) * exp(-t * 48.0))


static func make_bang() -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 14
	var low := [0.0]
	return KvHome._wave(1.1, func(t: float) -> float:
		low[0] += (rng.randf_range(-1.0, 1.0) - low[0]) * 0.35
		return 0.85 * low[0] * exp(-t * 14.0) + 0.55 * sin(TAU * 96.0 * t) * exp(-t * 16.0) + 0.22 * sin(TAU * 540.0 * t) * exp(-t * 9.0) + 0.12 * sin(TAU * 1310.0 * t) * exp(-t * 7.0))
