class_name Weather
extends Node3D
## Rain-night atmosphere (GFX-002): rain that follows the camera (density per quality tier),
## lightning flashes that briefly light the city, and thunder a moment later.
## SYS-C4 (D-1167): the world's weather from the server (`weather_now`, set with `Weather.apply_shared`) changes the
## look: rain amount and slant, snow, blowing sand or dust, fog and its colour, and lightning only in heavy rain.
## Changes blend over 30 s from the server's change time, so every phone in a region looks the same at the same
## moment (AC1). Gameplay effects (visibility, grip, wind) are server rules and never read these looks (AC2).
## With no server weather yet, a scene keeps the look it was built with (heavy rain).

const LIGHTNING_MIN := 22.0
const LIGHTNING_MAX := 48.0

var camera: Node3D                 ## rain follows this
var auto_lightning := true         ## false: the scene decides when lightning strikes (the intro)
var lit_streaks := false           ## true: streaks are lit by nearby lamps, so rain shows only where light is (Ch 15.1)
var environment: Environment       ## brightened during flashes
var indoors := false               ## under a roof: no rain drawn around the camera
var _rain: GPUParticles3D
var _flash: DirectionalLight3D
var _next_flash := 15.0
var _flash_left := 0.0
var _base_ambient := 1.0
var _rng := RandomNumberGenerator.new()
var follow_world := true           ## false: the scene keeps its own weather whatever the server says
var _snow: GPUParticles3D
var _dust: GPUParticles3D
var _rain_pm: ParticleProcessMaterial
var _base_fog := -1.0              ## the scene's own fog (built for heavy rain); weather scales it
var _base_fog_color := Color.BLACK
var _look := {}                    ## the look drawn now (blended)

## Looks per server weather type. rain/snow/dust: share of the tier's particle count; fog_m: how far you see in this
## weather (for the look only); wind: m/s for the slant; tint: fog colour mixed in.
const LOOKS := {
	"clear": {"rain": 0.0, "snow": 0.0, "dust": 0.0, "fog_m": 900.0, "wind": 2.0, "tint": 0.0, "lightning": false},
	"rain": {"rain": 0.45, "snow": 0.0, "dust": 0.0, "fog_m": 600.0, "wind": 4.0, "tint": 0.0, "lightning": false},
	"heavy_rain": {"rain": 1.0, "snow": 0.0, "dust": 0.0, "fog_m": 350.0, "wind": 7.0, "tint": 0.0, "lightning": true},
	"fog": {"rain": 0.0, "snow": 0.0, "dust": 0.0, "fog_m": 110.0, "wind": 1.0, "tint": 0.35, "lightning": false},
	"wind": {"rain": 0.12, "snow": 0.0, "dust": 0.35, "fog_m": 700.0, "wind": 14.0, "tint": 0.0, "lightning": false},
	"snow": {"rain": 0.0, "snow": 0.8, "dust": 0.0, "fog_m": 220.0, "wind": 6.0, "tint": 0.5, "lightning": false},
	"whiteout": {"rain": 0.0, "snow": 1.0, "dust": 0.0, "fog_m": 35.0, "wind": 18.0, "tint": 0.9, "lightning": false},
	"sandstorm": {"rain": 0.0, "snow": 0.0, "dust": 1.0, "fog_m": 45.0, "wind": 16.0, "tint": 0.9, "lightning": false},
}
const TINTS := {"fog": Color(0.16, 0.17, 0.19), "snow": Color(0.3, 0.32, 0.36), "whiteout": Color(0.42, 0.44, 0.48),
	"sandstorm": Color(0.34, 0.24, 0.13)}
const BLEND_MS := 30000.0          ## a change takes 30 s

## The last weather_now reply: {type, changes_at (server ms), next_type}. Empty = none yet.
static var shared := {}
static var rain_now := 0.0   ## the rain on screen now, 0–1 (footsteps splash in it, D-1290)


## A weather_now reply arrived (the night clock card asks with each poll).
static func apply_shared(d: Dictionary) -> void:
	if d.has("type") and LOOKS.has(str(d.type)):
		shared = d.duplicate()


## Which weather to draw at server time `now_ms`: {from, to, t (0…1 into the blend)}. The next type takes over at
## changes_at and blends in over 30 s, the same moment on every phone; before the reply is a slot old, no blend.
static func blend_at(now_ms: float, d: Dictionary = shared) -> Dictionary:
	if d.is_empty():
		return {}
	var at := float(d.get("changes_at", 0))
	var nxt := str(d.get("next_type", ""))
	if at > 0.0 and now_ms >= at and LOOKS.has(nxt):
		return {"from": str(d.type), "to": nxt, "t": clampf((now_ms - at) / BLEND_MS, 0.0, 1.0)}
	return {"from": str(d.type), "to": str(d.type), "t": 1.0}


static func look_of(b: Dictionary) -> Dictionary:
	var a: Dictionary = LOOKS[b.from]
	var z: Dictionary = LOOKS[b.to]
	var t := float(b.t)
	var out := {}
	for k in a:
		if a[k] is bool:
			out[k] = z[k] if t >= 0.5 else a[k]
		elif k == "fog_m":                  # blend the fog's density, not its distance (a smooth thickening)
			out[k] = log(20.0) / lerpf(NightKit.fog_density(a[k]), NightKit.fog_density(z[k]), t)
		else:
			out[k] = lerpf(float(a[k]), float(z[k]), t)
	out["tint_color"] = (TINTS.get(b.from, Color.BLACK) as Color).lerp(TINTS.get(b.to, Color.BLACK), t)
	return out

signal lightning(distance: float)


## DR-049: the night clock changes the ambient light; flashes brighten from this new base.
func set_base_ambient(v: float) -> void:
	_base_ambient = v


func _ready() -> void:
	_rng.randomize()
	_rain = GPUParticles3D.new()
	_rain.amount = int(Graphics.profile().rain)
	_rain.lifetime = 0.9
	_rain.local_coords = false
	_rain.visibility_aabb = AABB(Vector3(-20, -20, -20), Vector3(40, 40, 40))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(14, 1, 14)
	pm.direction = Vector3(0.08, -1, 0.04)
	pm.spread = 3.0
	pm.initial_velocity_min = 16.0
	pm.initial_velocity_max = 20.0
	pm.gravity = Vector3(0, -9.8, 0)
	_rain.process_material = pm
	_rain_pm = pm
	var streak := QuadMesh.new()
	streak.size = Vector2(0.011, 0.46)
	# Soft streaks: bright at the drop, fading up the tail, none at the lens (D-1230).
	var m := ShaderMaterial.new()
	m.shader = preload("res://game/art/shaders/rain_streak.gdshader")
	m.set_shader_parameter("tint", Color(0.8, 0.85, 0.95, 0.5) if lit_streaks else Color(0.72, 0.8, 0.95, 0.38))
	streak.material = m
	_rain.draw_pass_1 = streak
	add_child(_rain)
	_flash = DirectionalLight3D.new()
	_flash.light_color = Color("dfe7ff")
	_flash.light_energy = 0.0
	_flash.rotation_degrees = Vector3(-70, -30, 0)
	_flash.set_meta("flash", true)
	add_child(_flash)
	if environment:
		_base_ambient = environment.ambient_light_energy
		_base_fog = environment.fog_density
		_base_fog_color = environment.fog_light_color
	Graphics.tier_changed.connect(_on_tier)


func _process(delta: float) -> void:
	if camera:
		_rain.global_position = camera.global_position + Vector3(0, 9, 0)
	_rain.visible = not indoors
	_follow_world()
	if auto_lightning and bool(_look.get("lightning", true)):
		_next_flash -= delta
	if _next_flash <= 0.0:
		_next_flash = _rng.randf_range(LIGHTNING_MIN, LIGHTNING_MAX)
		_flash_left = 0.35
		lightning.emit(_rng.randf_range(300.0, 1200.0))
	if _flash_left > 0.0:
		_flash_left -= delta
		# Two quick flickers, like real lightning.
		var on := _flash_left > 0.25 or (_flash_left > 0.05 and _flash_left < 0.15)
		_flash.light_energy = 2.2 if on else 0.0
		if environment:
			environment.ambient_light_energy = _base_ambient * (2.2 if on else 1.0)
	elif _flash.light_energy > 0.0:
		_flash.light_energy = 0.0
		if environment:
			environment.ambient_light_energy = _base_ambient


func _server_ms() -> float:
	var c: NightClock = NightClock.current
	if c != null and c.synced():
		return c.server_now(Time.get_ticks_msec())
	return Time.get_unix_time_from_system() * 1000.0


func _follow_world() -> void:
	if not follow_world:
		return
	var b := blend_at(_server_ms())
	if b.is_empty():
		return
	show_look(look_of(b))


## Draws a look (from look_of). Particles are made the first time a look needs them.
func show_look(look: Dictionary) -> void:
	_look = look
	var wind := float(look.wind)
	_rain.amount_ratio = clampf(float(look.rain), 0.0, 1.0)
	RenderingServer.global_shader_parameter_set("rain_amount", clampf(float(look.rain), 0.0, 1.0))   # roof drips (D-1253)
	rain_now = clampf(float(look.rain), 0.0, 1.0)
	_rain.emitting = look.rain > 0.01
	_rain_pm.direction = Vector3(0.08 + wind * 0.03, -1, 0.04 + wind * 0.01).normalized()
	if look.snow > 0.01 and _snow == null:
		_snow = _flakes(false)
	if look.dust > 0.01 and _dust == null:
		_dust = _flakes(true)
	for pair in [[_snow, look.snow], [_dust, look.dust]]:
		var p: GPUParticles3D = pair[0]
		if p == null:
			continue
		p.amount_ratio = clampf(float(pair[1]), 0.0, 1.0)
		p.emitting = float(pair[1]) > 0.01
		p.visible = not indoors
		if camera:
			p.global_position = camera.global_position + Vector3(0, 4, 0)
		var pm := p.process_material as ParticleProcessMaterial
		pm.gravity = Vector3(wind * (1.4 if p == _dust else 0.35), -1.6 if p == _snow else -0.3, wind * 0.1)
	if environment and _base_fog >= 0.0:
		environment.fog_density = _base_fog * NightKit.fog_density(float(look.fog_m)) / NightKit.fog_density(350.0)
		environment.fog_light_color = _base_fog_color.lerp(look.tint_color, clampf(float(look.tint), 0.0, 1.0))


## Snowflakes (soft round flakes drifting down) or blowing sand (thin streaks flying with the wind).
func _flakes(dust: bool) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = maxi(64, int(Graphics.profile().rain * (0.5 if dust else 0.7)))
	p.lifetime = 1.6 if dust else 4.0
	p.local_coords = false
	p.visibility_aabb = AABB(Vector3(-24, -24, -24), Vector3(48, 48, 48))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(16, 4, 16) if dust else Vector3(14, 1, 14)
	pm.direction = Vector3(1, 0, 0.1) if dust else Vector3(0, -1, 0)
	pm.spread = 12.0 if dust else 25.0
	pm.initial_velocity_min = 8.0 if dust else 0.4
	pm.initial_velocity_max = 14.0 if dust else 1.0
	pm.turbulence_enabled = not dust
	pm.turbulence_noise_strength = 0.6
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.5, 0.03) if dust else Vector2(0.05, 0.05)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.62, 0.48, 0.3, 0.28) if dust else Color(0.9, 0.92, 1.0, 0.75)
	m.albedo_texture = VehicleLook._puff()
	m.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y if dust else BaseMaterial3D.BILLBOARD_ENABLED
	q.material = m
	p.draw_pass_1 = q
	add_child(p)
	return p


## A method of its own, no lambda: it ends with this node.
func _on_tier(_t: int) -> void:
	_rain.amount = int(Graphics.profile().rain)
