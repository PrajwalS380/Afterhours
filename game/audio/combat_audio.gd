class_name CombatAudio
extends Node3D
## Positional combat sound for a scene (UX-001): every body's gunshots and footsteps as 3D sound with
## distance falloff, a distant "crack" layer for far shots, surface-based footsteps, rain ambience,
## thunder after lightning, and reverb when the listener is indoors.

const POOL := 24
const GUNSHOT_RANGE := 180.0
const FOOTSTEP_RANGE := 28.0
const WEAPON_PITCH := {"vesper9": 1.25, "mamba": 1.35, "kestrel_ar": 1.0, "longshot": 0.8, "breaker": 0.7}

var listener_body: PlayerBody      ## whose ears we use (the local player)
var _pool: Array[AudioStreamPlayer3D] = []
var _next := 0
var _rain: AudioStreamPlayer
var _bus := 0
var _indoor_timer := 0.0
var indoor := false                  ## the listener has a roof overhead (CityAmbience ducks with it)


func _ready() -> void:
	_bus = _world_bus()
	for i in POOL:
		var p := AudioStreamPlayer3D.new()
		p.bus = "World"
		p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
		add_child(p)
		_pool.append(p)
	_rain = AudioStreamPlayer.new()
	_rain.stream = SoundBank.rain_loop
	_rain.volume_db = -14.0
	add_child(_rain)
	_rain.play()


## Hooks up every player body in the scene (call after spawning them).
func watch(bodies: Array) -> void:
	for b in bodies:
		var body := b as PlayerBody
		body.shot_fired.connect(func(r: Dictionary) -> void: _on_shot(body, r))
		body.footstep.connect(func(surface: String, loud: float) -> void: _on_step(body, surface, loud))


func watch_weather(weather: Weather) -> void:
	weather.lightning.connect(func(distance: float) -> void:
		get_tree().create_timer(distance / 343.0).timeout.connect(func() -> void:   # speed of sound
			var p := AudioStreamPlayer.new()
			p.stream = SoundBank.thunder
			p.volume_db = lerpf(-2.0, -14.0, clampf(distance / 1200.0, 0.0, 1.0))
			add_child(p)
			p.play()
			p.finished.connect(p.queue_free)))


func _on_shot(body: PlayerBody, r: Dictionary) -> void:
	_announce(body, "gunshot", GUNSHOT_RANGE)
	var pitch: float = WEAPON_PITCH.get(r.weapon, 1.0)
	var far := listener_body != null and listener_body.global_position.distance_to(body.global_position) > 60.0
	var takes: Array = SoundBank.gunshots_far if far else SoundBank.gunshots
	_play(takes[randi() % takes.size()] if not takes.is_empty() else SoundBank.gunshot, body.global_position + Vector3(0, 1.4, 0),
		pitch * randf_range(0.96, 1.04), 6.0, GUNSHOT_RANGE)


func _on_step(body: PlayerBody, surface: String, loud: float) -> void:
	_announce(body, "step", FOOTSTEP_RANGE * loud)
	var kind := surface
	if kind == "hard" and Weather.rain_now > 0.3:
		kind = "wet"                    # the street is wet: every step splashes (D-1290)
	var takes: Array = SoundBank.footsteps.get(kind, SoundBank.footsteps.get("hard", [SoundBank.footstep_hard]))
	var stream: AudioStream = takes[randi() % takes.size()]
	_play(stream, body.global_position, randf_range(0.93, 1.07), linear_to_db(loud) - 4.0, FOOTSTEP_RANGE * loud)


## Tells the HUD about a sound someone else made within hearing range (visual sound indicators, UX-003).
func _announce(body: PlayerBody, kind: String, reach: float) -> void:
	if listener_body == null or body == listener_body or not listener_body.is_inside_tree():
		return
	var d := listener_body.global_position.distance_to(body.global_position)
	if d <= reach:
		EventBus.sound_heard.emit(body.global_position, kind, 1.0 - d / maxf(reach, 0.01))


func _play(stream: AudioStream, at: Vector3, pitch: float, volume_db: float, max_distance: float) -> void:
	var p := _pool[_next]
	_next = (_next + 1) % POOL
	p.stream = stream
	p.global_position = at
	p.pitch_scale = pitch
	p.volume_db = volume_db
	p.max_distance = max_distance
	p.unit_size = 6.0
	p.play()


func _process(delta: float) -> void:
	_indoor_timer -= delta
	if _indoor_timer > 0.0 or listener_body == null or not listener_body.is_inside_tree():
		return
	_indoor_timer = 0.5
	# Indoors = something solid above your head: more reverb, quieter rain.
	var from := listener_body.global_position + Vector3(0, 1.0, 0)
	var q := PhysicsRayQueryParameters3D.create(from, from + Vector3(0, 25, 0), 1)
	indoor = not listener_body.get_world_3d().direct_space_state.intersect_ray(q).is_empty()
	var reverb := AudioServer.get_bus_effect(_bus, 0) as AudioEffectReverb
	if reverb:
		reverb.wet = 0.35 if indoor else 0.08
		reverb.room_size = 0.6 if indoor else 0.3
	_rain.volume_db = -22.0 if indoor else -14.0


static func _world_bus() -> int:
	var idx := AudioServer.get_bus_index("World")
	if idx == -1:
		AudioServer.add_bus()
		idx = AudioServer.bus_count - 1
		AudioServer.set_bus_name(idx, "World")
		AudioServer.set_bus_send(idx, "Master")
		AudioServer.add_bus_effect(idx, AudioEffectReverb.new(), 0)
	return idx
