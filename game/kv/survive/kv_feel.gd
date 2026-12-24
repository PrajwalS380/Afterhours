class_name KvFeel
extends Control
## How your own body feels, without a word (chapter 58, S-03): frost creeps in from the edges when you're cold, the picture
## beats with your heart when life goes, a push from the side a blow came from. Also your eyes, when you wake or go out.

const RATE := 22050

static var _bank := {}

var cold := 0.0                          ## 0…1
var life := 1.0
var lids := 0.0                          ## 0 open … 1 shut
var _frost := ColorRect.new()
var _m := ShaderMaterial.new()
var _beat := AudioStreamPlayer.new()
var _thud := AudioStreamPlayer.new()
var _t := 0.0
var _beat_in := 0.0
var _pulse := 0.0
var _push := Vector2.ZERO


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	if _bank.is_empty():
		_bank = {"beat": make_beat(), "thud": make_thud(), "whoosh": make_whoosh()}
	_m.shader = preload("res://game/kv/survive/kv_feel.gdshader")
	_frost.material = _m
	_frost.mouse_filter = MOUSE_FILTER_IGNORE
	_frost.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(_frost)
	_beat.stream = _bank.beat
	add_child(_beat)
	add_child(_thud)


func hit(from_side: Vector2, much := 0.6) -> void:
	_push = from_side.normalized() if from_side.length() > 0.01 else Vector2(0, 1)
	_pulse = maxf(_pulse, clampf(0.35 + 0.65 * much, 0.0, 1.0))
	sound("thud", lerpf(-10.0, 1.0, much))
	Haptics.buzz(int(30 + 60 * much), 0.8)


func sound(what: String, db := 0.0) -> void:
	_thud.stream = _bank[what]
	_thud.volume_db = db
	_thud.pitch_scale = randf_range(0.9, 1.1)
	_thud.play()


func _process(dt: float) -> void:
	_t += dt
	_pulse = move_toward(_pulse, 0.0, dt * 2.6)
	var weak := smoothstep(0.55, 0.05, life)
	_beat_in -= dt
	if weak > 0.0 and _beat_in <= 0.0 and lids < 0.95:
		_beat_in = lerpf(1.1, 0.55, weak)
		_beat.volume_db = lerpf(-20.0, -3.0, weak)
		_beat.play()
		_m.set_shader_parameter("beat_at", _t)
	_m.set_shader_parameter("now", _t)
	_m.set_shader_parameter("cold", cold)
	_m.set_shader_parameter("weak", weak)
	_m.set_shader_parameter("push", _push * _pulse)
	_m.set_shader_parameter("lids", lids)
	_frost.visible = cold > 0.01 or weak > 0.01 or _pulse > 0.0 or lids > 0.0


static func make_beat() -> AudioStreamWAV:
	return KvShelters._wav(int(RATE * 0.5), func(i: int) -> float:
		var s := i / float(RATE)
		var out := 0.8 * sin(TAU * 52.0 * s) * exp(-16.0 * s)
		if s > 0.17:
			out += 0.55 * sin(TAU * 46.0 * (s - 0.17)) * exp(-18.0 * (s - 0.17))
		return out * smoothstep(0.0, 0.008, s))


## A fist on wet cloth.
static func make_thud() -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var low := [0.0]
	return KvShelters._wav(int(RATE * 0.28), func(i: int) -> float:
		var s := i / float(RATE)
		low[0] = lerpf(low[0], rng.randf_range(-1, 1), 0.22)
		return 0.9 * sin(TAU * (118.0 - 160.0 * s) * s) * exp(-22.0 * s) + 1.3 * low[0] * exp(-34.0 * s))


static func make_whoosh() -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var low := [0.0, 0.0]
	return KvShelters._wav(int(RATE * 0.26), func(i: int) -> float:
		var s := i / float(RATE)
		var x := rng.randf_range(-1, 1)
		low[0] = lerpf(low[0], x, 0.25)
		low[1] = lerpf(low[1], low[0], 0.05)
		return 1.1 * (low[0] - low[1]) * sin(PI * clampf(s / 0.26, 0, 1)) ** 2.0)
