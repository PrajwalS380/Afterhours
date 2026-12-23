class_name KvSteam
extends CPUParticles3D
## Thin steam from hot steel in the rain (K-23): two dozen soft patches, one draw.

static var _soft: GradientTexture2D


func _init() -> void:
	amount = 26
	lifetime = 1.3
	emitting = false
	local_coords = false
	direction = Vector3.UP
	spread = 14.0
	gravity = Vector3(0.0, 0.10, 0.0)
	initial_velocity_min = 0.05
	initial_velocity_max = 0.10
	scale_amount_min = 0.05
	scale_amount_max = 0.10
	var grow := Curve.new()
	grow.add_point(Vector2(0, 0.25))
	grow.add_point(Vector2(1, 1.0))
	scale_amount_curve = grow
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 0))
	fade.set_color(1, Color(1, 1, 1, 0))
	fade.add_point(0.25, Color(1, 1, 1, 1))
	color_ramp = fade
	if _soft == null:
		_soft = GradientTexture2D.new()
		_soft.width = 32
		_soft.height = 32
		_soft.fill = GradientTexture2D.FILL_RADIAL
		_soft.fill_from = Vector2(0.5, 0.5)
		_soft.fill_to = Vector2(1.0, 0.5)
		_soft.gradient = Gradient.new()
		_soft.gradient.set_color(0, Color(1, 1, 1, 1))
		_soft.gradient.set_color(1, Color(1, 1, 1, 0))
		_soft.gradient.add_point(0.45, Color(1, 1, 1, 0.38))
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = _soft
	m.roughness = 1.0
	m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	m.albedo_color = Color(0.8, 0.84, 0.88, 0.0)
	var q := QuadMesh.new()
	q.material = m
	mesh = q
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## From a to b, in the gun's own space.
func along(a: Vector3, b: Vector3) -> void:
	position = (a + b) * 0.5
	emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	emission_box_extents = Vector3(0.004, 0.003, absf(b.z - a.z) * 0.5)


func modulate_much(much: float) -> void:
	((mesh as QuadMesh).material as StandardMaterial3D).albedo_color.a = 0.075 * much
