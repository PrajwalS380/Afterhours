class_name KvBreath
extends Node3D
## What the cold and the rain do around a person: breath you can see, drops falling from hands and hem.
## Made for the few people near the camera. KvBody owns it and moves it.

var _puff := CPUParticles3D.new()
var _drops := CPUParticles3D.new()
var _next := 1.0

static var _soft: ImageTexture


func _ready() -> void:
	top_level = true
	if _soft == null:
		_soft = _wisp()
	_setup(_puff, 12, 1.4, Vector2(0.17, 0.17), Color(0.82, 0.86, 0.90, 0.13))
	_puff.one_shot = true
	_puff.explosiveness = 0.35
	_puff.spread = 13.0
	_puff.angle_max = 360.0
	_puff.angular_velocity_min = -35.0
	_puff.angular_velocity_max = 35.0
	_puff.scale_amount_min = 0.6
	_puff.scale_amount_max = 1.2
	_puff.gravity = Vector3(0, 0.10, 0)
	_puff.damping_min = 0.6
	_puff.damping_max = 0.9
	_puff.scale_amount_curve = _curve(0.25, 1.6)
	_puff.color_ramp = _fade()
	_setup(_drops, 10, 0.55, Vector2(0.004, 0.022), Color(0.75, 0.82, 0.90, 0.55))
	_drops.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_drops.emission_box_extents = Vector3(0.22, 0.10, 0.12)
	_drops.spread = 0.0
	_drops.gravity = Vector3(0, -9.8, 0)
	_drops.randomness = 0.8


func _setup(p: CPUParticles3D, n: int, life: float, size: Vector2, c: Color) -> void:
	p.emitting = false
	p.amount = n
	p.lifetime = life
	p.local_coords = false
	var q := QuadMesh.new()
	q.size = size
	var m := StandardMaterial3D.new()
	m.albedo_texture = _soft
	m.albedo_color = c
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES if p == _puff else BaseMaterial3D.BILLBOARD_FIXED_Y
	m.billboard_keep_scale = true
	q.material = m
	p.mesh = q
	add_child(p)


## `steam` and `drip` 0…1; `hard` 0 calm … 1 out of breath.
func run(dt: float, mouth: Vector3, ahead: Vector3, hem: Vector3, going: Vector3, steam: float, drip: float, hard: float) -> void:
	_puff.global_position = mouth
	_drops.global_position = hem
	_drops.emitting = drip > 0.05
	_drops.speed_scale = lerpf(0.4, 1.0, drip)
	_next -= dt
	if _next > 0.0:
		return
	_next = lerpf(3.6, 1.1, hard)
	if steam > 0.05:
		var v := ahead * lerpf(0.35, 0.8, hard) + going * 0.85
		_puff.direction = v.normalized() if v.length() > 0.01 else ahead
		_puff.initial_velocity_min = v.length() * 0.45
		_puff.initial_velocity_max = v.length() * 1.2
		_puff.color = Color(1, 1, 1, steam)
		_puff.restart()


static func _curve(a: float, b: float) -> Curve:
	var c := Curve.new()
	c.max_value = maxf(a, b)
	c.add_point(Vector2(0, a))
	c.add_point(Vector2(1, b))
	return c


static func _fade() -> Gradient:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.15, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	return g


## A small torn cloud, made here: soft at the rim, uneven inside.
static func _wisp() -> ImageTexture:
	var n := FastNoiseLite.new()
	n.seed = 317
	n.frequency = 0.045
	n.fractal_octaves = 3
	var im := Image.create(48, 48, false, Image.FORMAT_RGBA8)
	for y in 48:
		for x in 48:
			var r := Vector2(x - 23.5, y - 23.5).length() / 23.5
			var a := pow(clampf(1.0 - r, 0.0, 1.0), 1.3) * smoothstep(-0.25, 0.45, n.get_noise_2d(x, y))
			im.set_pixel(x, y, Color(1, 1, 1, a))
	return ImageTexture.create_from_image(im)
