class_name KvWake
extends Control
## The first minute of the first night (chapter 44, 0:00 to 0:50). Black. Rain on tin. A telephone shakes on wood, and so
## does the one in your hand. You touch it; Meera speaks; lightning shows your room once; you open your eyes.
## Nobody has to wait and nobody can get stuck: a touch goes on, and without one it goes on by itself.

signal woke

const THIN_LIGHT_S := 0.3                 ## a line of light at the telephone: never only black, some play without sound (D-1783)
const LOUDER_S := 6.0                     ## then it rings louder and a ring shows where to touch
const BY_ITSELF_S := 24.0
const RATE := 22050
const RING_S := 2.4
const SHAKES := [[0.0, 0.42], [0.62, 0.42]]                ## s: when, how long
const LINES := ["Don't hang up.", "You're the last of them.", "Say something. Or don't. Just stay."]      ## the third only if you never touched
const FLASHES := [[0.0, 0.16], [0.42, 0.34]]               ## never more than three a second
const THUNDER_S := 0.85                  ## close by. Longer would be only black again (D-1783)
const OPEN_S := 2.6
const WEAK := 0.10                        ## the lightning took the power: the bulb is almost out when you wake
const POWER_S := 11.0                     ## and comes back slowly
const PHONE := Vector2(0.25, 0.70)        ## of the screen: beside your left ear

static var wanted := false                ## the next night begins here

var night: KvNight
var step := ""                            ## "" off · ring · speak · flash · open
var _t := 0.0                             ## s in this step
var _line := 0
var _touched := false
var _rung := -1
var _glow := 0.0
var _ring := AudioStreamPlayer.new()
var _far := AudioStreamPlayer.new()       ## the line: like water a long way off
var _thunder := AudioStreamPlayer.new()
var _soft := GradientTexture2D.new()
var _first := false
var _power := 1.0                         ## 0…1 of the way back


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	for p in [_ring, _far, _thunder]:
		add_child(p)
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	g.add_point(0.35, Color(1, 1, 1, 0.32))
	_soft.gradient = g
	_soft.fill = GradientTexture2D.FILL_RADIAL
	_soft.fill_from = Vector2(0.5, 0.5)
	_soft.fill_to = Vector2(1.0, 0.5)


func begin() -> void:
	wanted = false
	visible = true
	_touched = false
	_ring.stream = ring()
	_far.stream = far_water()
	_far.volume_db = -26.0
	night.walker.screen.enabled = false
	_first = night.walker.eye.first_person
	night.walker.eye.first_person = true
	_go("ring")


func is_on() -> bool:
	return step != ""


func _go(to: String) -> void:
	step = to
	_t = 0.0
	match to:
		"ring":
			_rung = -1
		"speak":
			_ring.stop()
			_far.play()
			_line = 0
			_speak()
		"flash":
			_far.stop()
			night.lane.bulb = 0.0             # only the lightning shows the room
			night.case.say.line("", "")
			_thunder.stream = KvEdge._bank.get("thunder")
		"open":
			if night.lane.room:
				night.lane.room.flash(0.0)
			_power = 0.0
			night.walker.eye.pitch = 0.62     # you lie on your back
			night.walker.screen.enabled = true
			night.case.say.line("Meera", tr("Look under the floor. Not fast. Carefully."), true, ["board"])
		"":
			visible = false
			night.walker.eye.first_person = _first
			woke.emit()


func _speak() -> void:
	night.case.say.line("Meera", [tr("Don't hang up."), tr("You're the last of them."), tr("Say something. Or don't. Just stay.")][_line], true, [])      # the scene itself says it: _family()


func _input(e: InputEvent) -> void:
	if step in ["ring", "speak", "flash"] and e is InputEventScreenTouch and e.pressed:
		touch()
		get_viewport().set_input_as_handled()


func touch() -> void:
	_touched = true
	match step:
		"ring":
			_go("speak")
		"speak":
			if _t > 0.5:                      # the same finger twice isn't meant
				_next_line()


func _next_line() -> void:
	_t = 0.0
	_line += 1
	if _line < (2 if _touched else 3):
		_speak()
	else:
		_go("flash")


func _exit_tree() -> void:
	_power = 1.0


func _process(dt: float) -> void:
	if _power < 1.0:
		_power = minf(_power + dt / POWER_S, 1.0)
		var shiver := 0.06 * sin(_power * 170.0) * sin(_power * 61.0) * (1.0 - _power)
		night.lane.bulb = clampf(lerpf(WEAK, 1.0, _power * _power) + shiver, 0.03, 1.0)
	if step == "":
		return
	_t += dt
	match step:
		"ring":
			var n := int(_t / RING_S)
			if n != _rung:
				_rung = n
				_ring.volume_db = -4.0 if _t > LOUDER_S - RING_S else -11.0
				_ring.play()
				_shake()
			_glow = move_toward(_glow, 1.0 if _t > THIN_LIGHT_S else 0.0, dt / 0.6)
			if _t > BY_ITSELF_S:
				_go("speak")
		"speak":
			_glow = move_toward(_glow, 1.0, dt / 0.4)
			if _t > KvSay.seconds(LINES[_line]) + 0.7:
				_next_line()
		"flash":
			_glow = move_toward(_glow, 0.0, dt / 0.5)
			if night.lane.room:
				night.lane.room.flash(1.0 - dark_at(_t))
			if _t - dt < THUNDER_S and _t >= THUNDER_S:
				_thunder.play()
			if _t > THUNDER_S + 0.45:
				_go("open")
		"open":
			var k := smoothstep(0.3, 1.0, _t / OPEN_S)
			if _t < OPEN_S:
				night.walker.eye.pitch = lerpf(0.62, -0.10, k)      # you sit up
			else:
				_go("")
	queue_redraw()


## The telephone in your hand shakes with the one in the story.
func _shake() -> void:
	Haptics.buzz(int(SHAKES[0][1] * 1000), 0.6)
	var second := _rung
	await get_tree().create_timer(SHAKES[1][0]).timeout
	if step == "ring" and _rung == second:
		Haptics.buzz(int(SHAKES[1][1] * 1000), 0.6)


## How black it is, 0…1, in the moment of the lightning.
static func dark_at(t: float) -> float:
	var out := 1.0
	for f: Array in FLASHES:
		var s: float = t - f[0]
		if s >= 0.0:
			out = minf(out, clampf(s / f[1], 0.0, 1.0))
	return out


func _draw() -> void:
	match step:
		"ring", "speak":
			draw_rect(Rect2(Vector2.ZERO, size), Color.BLACK)
			_family()
			_phone()
		"flash":
			var b := dark_at(_t)
			draw_rect(Rect2(Vector2.ZERO, size), Color(0.62, 0.74, 0.95, 0.08 * (1.0 - b)))
			draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, b))
			_phone()
		"open":
			_lids(smoothstep(0.0, 0.75, _t / OPEN_S))


## It lies on its face: only a line of light around it. In your hand it lights your fingers' side of the night.
func _phone() -> void:
	if _glow <= 0.0:
		return
	var h := size.y
	var at := PHONE * size
	var talks := step == "speak"
	var beat := 1.0 + (0.10 * sin(_t * 9.0) if talks else 0.0)
	var r := h * (0.62 if talks else 0.30) * beat
	draw_texture_rect(_soft, Rect2(at - Vector2(r, r * 0.8), Vector2(r, r * 0.8) * 2.0), false, Color(0.42, 0.66, 0.80, (0.34 if talks else 0.22) * _glow))
	draw_set_transform(at, -0.16)
	if talks:
		var box := StyleBoxFlat.new()
		box.bg_color = Color(0.62, 0.82, 0.90, 0.92 * _glow)
		box.set_corner_radius_all(int(h * 0.018))
		box.border_color = Color(0.03, 0.05, 0.06, _glow)
		box.set_border_width_all(int(h * 0.008))
		draw_style_box(box, Rect2(Vector2(-0.062, -0.125) * h, Vector2(0.124, 0.25) * h))
		for i in 9:                               # a voice, no name
			var tall := h * (0.006 + 0.024 * absf(sin(_t * (5.0 + i * 0.7) + i * 1.9)))
			var x := (i - 4) * h * 0.0105
			draw_line(Vector2(x, -tall), Vector2(x, tall), Color(0.05, 0.14, 0.18, 0.9 * _glow), h * 0.0045, true)
	else:
		draw_line(Vector2(-0.085, 0) * h, Vector2(0.085, 0) * h, Color(0.75, 0.92, 1.0, _glow), h * 0.005, true)
	draw_set_transform(Vector2.ZERO)
	if step == "ring" and _t > LOUDER_S:
		var k := fmod(_t, 1.4) / 1.4
		draw_arc(at, h * (0.06 + 0.07 * k), 0, TAU, 48, Color(KvScreen.INK, 0.55 * (1.0 - k)), h * 0.004, true)


## What the voice says, without words: five people stand there, one after the other goes out, and one is left. You.
func _family() -> void:
	if step != "speak":
		return
	var h := size.y
	for i in 5:
		var gone := 0.0
		if i != 2:
			var turn: int = [0, 2, 9, 3, 1][i]
			gone = 1.0 if _line > 1 else smoothstep(0.0, 0.5, _t - 0.25 - turn * 0.42) if _line == 1 else 0.0
		var up := minf(_t / 0.8, 1.0) if _line == 0 else 1.0
		var a := up * (1.0 - gone) * (0.50 if i != 2 else 0.50 + 0.30 * (1.0 if _line > 1 else clampf((_t - 1.6), 0.0, 1.0) if _line == 1 else 0.0))
		var tall: float = h * [0.30, 0.34, 0.25, 0.32, 0.28][i]
		var foot := Vector2(size.x * 0.62 + (i - 2) * h * 0.17, h * 0.74)
		var ink := Color(0.86, 0.72, 0.52, a)
		draw_circle(foot - Vector2(0, tall * 0.88), tall * 0.115, ink)
		var w := tall * 0.17
		draw_colored_polygon(PackedVector2Array([foot + Vector2(-w * 0.75, 0), foot + Vector2(-w, -tall * 0.62), foot + Vector2(-w * 0.55, -tall * 0.74), foot + Vector2(w * 0.55, -tall * 0.74), foot + Vector2(w, -tall * 0.62), foot + Vector2(w * 0.75, 0)]), ink)


## Eyelids: two curved edges that part.
func _lids(k: float) -> void:
	var w := size.x
	var h := size.y
	for side: float in [-1.0, 1.0]:
		var p := PackedVector2Array()
		var edge := h * 0.5 + side * h * 0.75 * k
		for i in 25:
			var u := i / 24.0
			p.append(Vector2(u * w, edge - side * h * 0.22 * k * pow(absf(u - 0.5) * 2.0, 2.0)))
		p.append(Vector2(w, h * (0.5 + side * 1.5)))
		p.append(Vector2(0, h * (0.5 + side * 1.5)))
		draw_colored_polygon(p, Color.BLACK)


## A telephone that shakes on a wooden box, on your left. Once; it's played again for each ring.
static func ring() -> AudioStreamWAV:
	var n := int(RATE * 1.3)
	var data := PackedByteArray()
	data.resize(n * 4)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var wood := 0.0
	var speed := 0.0
	for i in n:
		var t := float(i) / RATE
		var on := 0.0
		for s: Array in SHAKES:
			on = maxf(on, smoothstep(0.0, 0.03, t - s[0]) * (1.0 - smoothstep(s[1] - 0.05, s[1] + 0.02, t - s[0])))
		var motor := signf(sin(TAU * 158.0 * t)) * 0.35 + sin(TAU * 158.0 * t) * 0.5
		var knock := on * (motor + rng.randf_range(-0.5, 0.5) * maxf(sin(TAU * 79.0 * t), 0.0))
		speed += (knock - wood) * 0.055 - speed * 0.085      # the box answers at its own pitch
		wood += speed
		var v := tanh(wood * 0.75 + knock * 0.14) * 0.8
		data.encode_s16(i * 4, int(v * 30000.0))
		data.encode_s16(i * 4 + 2, int(v * 9500.0))
	return _wav(data, false)


## The line itself: slow noise that comes and goes twice in each loop.
static func far_water() -> AudioStreamWAV:
	var n := RATE * 3
	var data := PackedByteArray()
	data.resize(n * 4)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var low := PackedFloat32Array()
	low.resize(n)
	var v := 0.0
	for i in n * 2:                           # the second time round it fits its own beginning
		v += (rng.randf_range(-1, 1) - v) * 0.09
		if i >= n:
			var k := smoothstep(0.0, 2000.0, i - n)
			low[i - n] = v * k
	for i in n:
		var swell := 0.6 + 0.4 * sin(TAU * 2.0 * i / n)
		var q := int(clampf(low[i] * swell * 2.0, -1.0, 1.0) * 26000.0)
		data.encode_s16(i * 4, q)
		data.encode_s16(i * 4 + 2, q / 3)
	return _wav(data, true)


static func _wav(data: PackedByteArray, loop: bool) -> AudioStreamWAV:
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = true
	w.data = data
	if loop:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_end = data.size() >> 2
	return w
