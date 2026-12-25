class_name KvFur
extends RefCounted
## Fur for animals (K-45): one mesh that holds its skin and so many coats of hair over it, one draw. See kv_fur.gdshader.
##   mesh = KvFur.coat("res://….res", 10); material = KvFur.material()

static var _coats := {}
static var _hairs: ImageTexture
static var _spots: ImageTexture


## The mesh again and again, each time one coat further out. Kept, so that five wolves share it.
static func coat(path: String, coats: int) -> ArrayMesh:
	var key := "%s %d" % [path, coats]
	if _coats.has(key):
		return _coats[key]
	var from: Array = (load(path) as ArrayMesh).surface_get_arrays(0)
	var n: int = from[Mesh.ARRAY_VERTEX].size()
	var tone: PackedColorArray = from[Mesh.ARRAY_COLOR]
	var idx: PackedInt32Array = from[Mesh.ARRAY_INDEX]
	# bare skin, claws and eyes have no coats over them
	var hairy := PackedInt32Array()
	for q in range(0, idx.size(), 3):
		if maxf(maxf(tone[idx[q]].r, tone[idx[q + 1]].r), tone[idx[q + 2]].r) > 0.03:
			hairy.append_array(idx.slice(q, q + 3))
	var to := []
	to.resize(Mesh.ARRAY_MAX)
	for k: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TANGENT, Mesh.ARRAY_COLOR, Mesh.ARRAY_CUSTOM0, Mesh.ARRAY_BONES, Mesh.ARRAY_WEIGHTS]:
		to[k] = from[k].duplicate()
		for i in coats:
			to[k].append_array(from[k])
	var uv := PackedVector2Array()
	var all := idx.duplicate()
	for i in coats + 1:
		var one := PackedVector2Array()
		one.resize(n)
		one.fill(Vector2(float(i) / coats, 0))
		uv.append_array(one)
		if i > 0:
			var more := hairy.duplicate()
			for e in more.size():
				more[e] += n * i
			all.append_array(more)
	to[Mesh.ARRAY_TEX_UV] = uv
	to[Mesh.ARRAY_INDEX] = all
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, to, [], {}, Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	_coats[key] = m
	return m


## "bear", "wolf" or "leopard". `which`: no two of a pack have quite the same coat.
static func material(kind := "bear", which := 0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://game/kv/world/animals/kv_fur.gdshader")
	m.set_shader_parameter("hairs", hairs())
	if kind == "bear":
		return m
	var r := RandomNumberGenerator.new()
	r.seed = 91 + which
	var own := r.randf_range(0.82, 1.12) if which > 0 else 1.0
	var warm := r.randf_range(-0.5, 0.5) if which > 0 else 0.0
	var set_ := func(n: String, c: Color) -> void: m.set_shader_parameter(n, Color(c.r * own * (1.0 + 0.08 * warm), c.g * own, c.b * own * (1.0 - 0.12 * warm)))
	m.set_shader_parameter("tones", 1.0)
	m.set_shader_parameter("longest", 0.080 if kind == "wolf" else 0.052)
	if kind == "wolf":
		set_.call("pale", Color(0.80, 0.76, 0.69))
		set_.call("tips", Color(0.56, 0.52, 0.46))
		set_.call("old_tone", Color(0.17, 0.155, 0.15))
		set_.call("roots", Color(0.42, 0.38, 0.34))
		m.set_shader_parameter("iris", Color(0.78, 0.52, 0.16))
		m.set_shader_parameter("eye_at", 0.903)
		m.set_shader_parameter("soaked_to", 0.40)
	else:
		set_.call("pale", Color(0.86, 0.84, 0.79))
		set_.call("tips", Color(0.52, 0.49, 0.44))
		set_.call("old_tone", Color(0.13, 0.12, 0.115))
		set_.call("roots", Color(0.40, 0.37, 0.33))
		m.set_shader_parameter("iris", Color(0.62, 0.68, 0.52))
		m.set_shader_parameter("eye_at", 0.655)
		m.set_shader_parameter("soaked_to", 0.30)
		m.set_shader_parameter("spotted", 1.0)
		m.set_shader_parameter("spots", spots())
	m.set_shader_parameter("eye_big", 0.0205)
	return m


## 256 × 256 for 0.6 m of a snow leopard: r broken rings with a grey middle, g full spots for its legs, neck and head.
static func spots() -> ImageTexture:
	if _spots:
		return _spots
	var size := 256
	var r := RandomNumberGenerator.new()
	r.seed = 46
	var img := Image.create(size, size, false, Image.FORMAT_RG8)
	for kind: int in [0, 1]:
		var many := 6 if kind == 0 else 12
		var cell := float(size) / many
		for i in many:
			for k in many:
				var at := Vector2((i + 0.5 * (k % 2) + r.randf_range(0.30, 0.70)) * cell, (k + r.randf_range(0.30, 0.70)) * cell)
				var big := cell * (r.randf_range(0.34, 0.43) if kind == 0 else r.randf_range(0.20, 0.32))
				var gaps := r.randi_range(2, 4)
				var turn := r.randf() * TAU
				var long := r.randf_range(0.78, 1.0)
				var tip := r.randf() * PI
				var reach := ceili(big * 1.35)
				for x in range(-reach, reach + 1):
					for y in range(-reach, reach + 1):
						var q := Vector2(x, y).rotated(tip) / Vector2(big, big * long)
						var a := q.angle()
						var d := q.length() + 0.10 * sin(a * 3.0 + turn) + 0.06 * sin(a * 7.0 + tip)
						var ink := 1.0 - smoothstep(0.86, 1.10, d)
						if kind == 0:
							ink *= maxf(smoothstep(0.50, 0.72, d) * smoothstep(-0.80, -0.35, sin(a * gaps + turn)), 0.24)
						if ink > 0.0:
							var u := posmod(int(at.x) + x, size)
							var v := posmod(int(at.y) + y, size)
							var c := img.get_pixel(u, v)
							img.set_pixel(u, v, Color(maxf(c.r, ink), c.g, 0) if kind == 0 else Color(c.r, maxf(c.g, ink), 0))
	img.generate_mipmaps()
	_spots = ImageTexture.create_from_image(img)
	return _spots


## 256 × 256: r how far each hair grows, g the locks they lie in. Made by numbers, the same each time.
static func hairs() -> ImageTexture:
	if _hairs:
		return _hairs
	var size := 256
	var rng := RandomNumberGenerator.new()
	rng.seed = 317
	var one := PackedByteArray()
	one.resize(size * size)
	for i in size * size / 4:
		one.encode_u32(i * 4, rng.randi())
	var noise := FastNoiseLite.new()
	noise.seed = 5
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.035
	noise.fractal_octaves = 3
	var locks := noise.get_seamless_image(size, size)
	locks.convert(Image.FORMAT_L8)
	var two := locks.get_data()
	var both := PackedByteArray()
	both.resize(size * size * 2)
	for i in size * size:
		both[i * 2] = one[i]
		both[i * 2 + 1] = two[i]
	var img := Image.create_from_data(size, size, false, Image.FORMAT_RG8, both)
	img.generate_mipmaps()
	_hairs = ImageTexture.create_from_image(img)
	return _hairs


## A cloud of breath, as animals have it in the cold. Set where, which way and when (`emitting`).
static func breath() -> CPUParticles3D:
	var c := CPUParticles3D.new()
	c.name = "breath"
	c.emitting = false
	c.amount = 16
	c.lifetime = 1.3
	c.local_coords = false
	c.spread = 14.0
	c.initial_velocity_min = 0.5
	c.initial_velocity_max = 1.0
	c.damping_min = 0.9
	c.damping_max = 1.3
	c.gravity = Vector3(0.05, 0.16, 0)
	c.scale_amount_min = 0.7
	c.scale_amount_max = 1.2
	c.scale_amount_curve = Curve.new()
	c.scale_amount_curve.add_point(Vector2(0, 0.16))
	c.scale_amount_curve.add_point(Vector2(1, 1.0))
	c.color_ramp = Gradient.new()
	c.color_ramp.set_color(0, Color(1, 1, 1, 0.20))
	c.color_ramp.set_color(1, Color(1, 1, 1, 0.0))
	c.mesh = QuadMesh.new()
	c.mesh.size = Vector2(0.55, 0.55)
	c.mesh.material = _steam()
	c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return c


static func _steam() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	m.albedo_color = Color(0.80, 0.86, 0.95)
	m.roughness = 1.0
	var g := GradientTexture2D.new()
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0.5, 0.5)
	g.fill_to = Vector2(1.0, 0.5)
	g.width = 48
	g.height = 48
	g.gradient = Gradient.new()
	g.gradient.set_color(0, Color(1, 1, 1, 1))
	g.gradient.set_color(1, Color(1, 1, 1, 0))
	m.albedo_texture = g
	return m
