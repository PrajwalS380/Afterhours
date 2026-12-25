class_name KvTremors
extends Node3D
## Level 24 (S-16): the ground shakes, each time a little harder, and far out over the sea stands a light that comes nearer.
## On level 25 one sees what it was. All from the clock of the night: no word between server and phones.

signal begins(hard: float)               ## once each time
signal jolts(hard: float)                ## while it lasts, several a second

const LEVEL := 24
const LONG_S := 3.6
const JOLT_S := 0.17
const EVERY_S := [44.0, 62.0]
const FALLS := 0.62                      ## from this hardness nobody who runs stays on their feet
const LIGHT_FROM := Vector3(-900.0, 34.0, 90.0)
const LIGHT_TO := Vector3(-330.0, 52.0, 70.0)

static var _sound: AudioStreamWAV

var rules: KvSurvive
var all: Array[Dictionary] = []          ## {t, hard}
var light := MeshInstance3D.new()
var _next := -1
var _jolt := 0.0
var _voice := AudioStreamPlayer.new()
var _glow := ShaderMaterial.new()


static func tonight(level: int) -> bool:
	return level == LEVEL


func setup(rules_: KvSurvive, seed_: int) -> void:
	rules = rules_
	all = times(rules.long, seed_)


static func times(long: float, seed_: int) -> Array[Dictionary]:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_ * 23 + 5
	var out: Array[Dictionary] = []
	var still := long * KvSurvive.STILL
	var storm := still + KvSurvive.STILL_S
	var t := long * KvSurvive.FIRST * 0.6
	while t < long - 6.0:
		if t + LONG_S > still and t < storm:
			t = storm + 9.0                  # while time stands, the ground stands too
			continue
		out.append({"t": t, "hard": lerpf(0.22, 1.0, pow(t / long, 1.4))})
		t += rng.randf_range(EVERY_S[0], EVERY_S[1])
	return out


## How hard it shakes now, 0…1: it swells quickly and dies away.
func now() -> float:
	for q in all:
		var s: float = rules.t - q.t
		if s >= 0.0 and s < LONG_S:
			return q.hard * smoothstep(0.0, 0.35, s) * smoothstep(LONG_S, LONG_S * 0.35, s)
	return 0.0


## 0: a star over the sea, 1: right before the harbour.
func near() -> float:
	return clampf((rules.t - rules.long * KvSurvive.SECOND) / (rules.long * (1.0 - KvSurvive.SECOND)), 0.0, 1.0)


func _ready() -> void:
	name = "Tremors"
	if _sound == null:
		_sound = make()
	_voice.stream = _sound
	_voice.bus = KvSound.WORLD
	add_child(_voice)
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	light.mesh = q
	_glow.shader = load("res://game/kv/survive/news/kv_far_light.gdshader")
	light.material_override = _glow
	light.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	light.custom_aabb = AABB(Vector3.ONE * -1.0, Vector3.ONE * 2.0)
	light.visible = false
	add_child(light)


func _physics_process(dt: float) -> void:
	if _next < 0:
		_next = 0
		while _next < all.size() and all[_next].t < rules.t:
			_next += 1
	if _next < all.size() and rules.t >= all[_next].t:
		_voice.volume_db = lerpf(-14.0, 3.0, all[_next].hard)
		_voice.play()
		begins.emit(all[_next].hard)
		_next += 1
	var hard := now()
	_jolt -= dt
	if hard > 0.03 and _jolt <= 0.0:
		_jolt = JOLT_S
		jolts.emit(hard)
	var k := near()
	light.visible = k > 0.0 and rules.phase != "search"
	light.position = LIGHT_FROM.lerp(LIGHT_TO, k * k)
	light.scale = Vector3.ONE * lerpf(44.0, 120.0, k)
	_glow.set_shader_parameter("strength", smoothstep(0.0, 0.12, k) * lerpf(0.5, 1.3, k) * (1.0 + 0.8 * hard))


## Stone on stone, deep below: a rolling rumble with single knocks in it.
static func make() -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 24
	var v := [0.0, 0.0, 0.0]
	return KvShelters._wav(int(KvShelters.RATE * (LONG_S + 1.0)), func(i: int) -> float:
		var s := i / float(KvShelters.RATE)
		v[0] = lerpf(v[0], rng.randf_range(-1.0, 1.0), 0.018)
		v[1] = lerpf(v[1], v[0], 0.05)
		if rng.randf() < 0.0004:
			v[2] = rng.randf_range(0.3, 0.8)
		v[2] *= 0.9988
		var body: float = v[1] * 9.0 + v[0] * v[2] * 4.0 + 0.22 * sin(TAU * (31.0 + 4.0 * sin(s * 3.0)) * s)
		return clampf(body, -1.0, 1.0) * smoothstep(0.0, 0.5, s) * smoothstep(LONG_S + 1.0, LONG_S * 0.5, s))
