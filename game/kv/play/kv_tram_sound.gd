class_name KvTramSound
extends Node3D
## What you hear of the tram: iron on iron, growing long before you see it, a hand bell with two strokes, and doors that
## breathe. Made here. It moves with the tram.

const RATE := 22050
const LOOP_S := 2.0

var line: KvTramLine
var _roll := AudioStreamPlayer3D.new()
var _bell := AudioStreamPlayer3D.new()
var _door := AudioStreamPlayer3D.new()
static var _bank := {}


func _ready() -> void:
	if _bank.is_empty():
		_bank = {"roll": roll(), "bell": bell(), "door": door()}
	for q: Array in [[_roll, "roll", 7.0, 75.0], [_bell, "bell", 9.0, 90.0], [_door, "door", 3.0, 30.0]]:
		var p: AudioStreamPlayer3D = q[0]
		p.stream = _bank[q[1]]
		p.bus = KvSound.WORLD
		p.unit_size = q[2]
		p.max_distance = q[3]
		add_child(p)
	line.rang.connect(_bell.play)
	line.doors_moved.connect(func(_open: bool) -> void: _door.play())


func _process(_dt: float) -> void:
	var here := line.state != KvTramLine.AWAY
	if here:
		global_position = line.body.global_position + Vector3.UP
	if here != _roll.playing:
		if here:
			_roll.play()
		else:
			_roll.stop()
	var share := clampf(line.speed / KvTramLine.TOP, 0.0, 1.0)
	_roll.volume_db = linear_to_db(maxf(share * (0.55 + 0.45 * share), 0.001)) - 2.0
	_roll.pitch_scale = 0.62 + 0.38 * share


static func roll() -> AudioStreamWAV:
	var n := int(RATE * LOOP_S)
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	var low := 0.0
	var iron := 0.0
	for i in n * 2:                           # the second round fits its own beginning
		low += (rng.randf_range(-1, 1) - low) * 0.03
		iron += (rng.randf_range(-1, 1) - iron) * 0.25
		if i < n:
			continue
		var t := float(i - n) / RATE
		var v := low * 3.2 + iron * 0.10 + 0.10 * sin(TAU * 55.0 * t) + 0.05 * sin(TAU * 110.0 * t)
		for k: float in [0.0, 0.17, 1.0, 1.17]:            # two axles over a joint, twice
			var s := fposmod(t - k - 0.2, LOOP_S)
			if s < 0.25:
				v += 0.7 * exp(-s * 38.0) * sin(TAU * 92.0 * s) + 0.12 * exp(-s * 60.0) * sin(TAU * 1210.0 * s)
		out[i - n] = v
	return _wav(out, true)


static func bell() -> AudioStreamWAV:
	var out := PackedFloat32Array()
	out.resize(int(RATE * 1.9))
	for i in out.size():
		var t := float(i) / RATE
		var v := 0.0
		for k: float in [0.0, 0.34]:
			var s := t - k
			if s >= 0.0:
				for h: Array in [[1.0, 0.5, 3.0], [2.02, 0.32, 4.2], [2.74, 0.26, 5.5], [5.38, 0.14, 11.0]]:
					v += h[1] * exp(-s * h[2]) * sin(TAU * 905.0 * h[0] * s)
		out[i] = v * (1.0 - smoothstep(1.6, 1.9, t))
	return _wav(out, false)


static func door() -> AudioStreamWAV:
	var out := PackedFloat32Array()
	out.resize(int(RATE * 1.5))
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var air := 0.0
	for i in out.size():
		var t := float(i) / RATE
		var hiss := rng.randf_range(-1, 1)
		air += (hiss - air) * 0.5
		var knock := t - 1.25
		out[i] = (hiss - air) * 0.35 * smoothstep(0.0, 0.05, t) * exp(-t * 2.6) + (0.9 * exp(-knock * 40.0) * sin(TAU * 105.0 * knock) if knock > 0.0 else 0.0)
	return _wav(out, false)


static func _wav(v: PackedFloat32Array, loop: bool) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(v.size() * 2)
	for i in v.size():
		data.encode_s16(i * 2, int(tanh(v[i]) * 30000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.data = data
	if loop:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_end = v.size()
	return w
