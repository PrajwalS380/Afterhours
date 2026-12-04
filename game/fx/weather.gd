class_name Weather
extends Node3D
## Rain-night atmosphere (GFX-002): rain that follows the camera (density per quality tier),
## lightning flashes that briefly light the city, and thunder a moment later.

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
	var streak := QuadMesh.new()
	streak.size = Vector2(0.012, 0.42)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX if lit_streaks else BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.8, 0.85, 0.95, 0.5) if lit_streaks else Color(0.7, 0.8, 1.0, 0.35)
	m.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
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
	Graphics.tier_changed.connect(func(_t: int) -> void: _rain.amount = int(Graphics.profile().rain))


func _process(delta: float) -> void:
	if camera:
		_rain.global_position = camera.global_position + Vector3(0, 9, 0)
	_rain.visible = not indoors
	if auto_lightning:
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
