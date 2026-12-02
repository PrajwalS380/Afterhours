extends Node3D
## R3 — the Docks hero block (Realism Book Ch 1.5, 11–34): one block of Kalapur's docks at 01:30 in heavy rain,
## built from CC0 photoscanned materials and models (tools/assets/polyhaven_fetch.py). Everything is placed by
## code so it can be built and rendered from a phone via CI. Missing assets (not downloaded) are skipped.

const PH := "res://game/art/third_party/polyhaven/"
const SURFACE := preload("res://game/art/shaders/kalapur_surface.gdshader")
const SODIUM := Color(1.0, 0.56, 0.24)
const LED := Color(0.86, 0.92, 1.0)
const NEON_PINK := Color(1.0, 0.25, 0.56)
const NEON_GREEN := Color(0.25, 1.0, 0.55)

## Container paints (Ch 2.6): oxide red, navy, teal, mustard, grey, faded white.
const PAINTS := [Color("8c3b2e"), Color("27384f"), Color("2f5f5c"), Color("8a6a24"), Color("55585c"), Color("a8a49a")]

@export var rain_amount := 1.0
@export var seed_value := 317

var _rng := RandomNumberGenerator.new()
var _noise_tex: NoiseTexture2D
var cameras: Dictionary = {}


func _ready() -> void:
	_rng.seed = seed_value
	_noise_tex = NoiseTexture2D.new()
	var fn := FastNoiseLite.new()
	fn.frequency = 0.02
	fn.fractal_octaves = 4
	_noise_tex.noise = fn
	_noise_tex.seamless = true
	_noise_tex.width = 512
	_noise_tex.height = 512
	_build_environment()
	_build_ground()
	_build_collision()
	_build_containers()
	_build_warehouse()
	_build_background()
	_build_lamps()
	_build_props()
	_build_tea_stall()
	_build_rain()
	_build_probes()
	_build_cameras()


# ---------------------------------------------------------------- materials

func _tex(id: String, map: String) -> Texture2D:
	var p := PH + "textures/%s/%s_%s.jpg" % [id, id, map]
	if ResourceLoader.exists(p):
		return load(p)
	return null


func _surface(id: String, uv_scale: float, opts: Dictionary = {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SURFACE
	var alb := _tex(id, "diff")
	if alb:
		m.set_shader_parameter("albedo_tex", alb)
	var nor := _tex(id, "nor_gl")
	if nor:
		m.set_shader_parameter("normal_tex", nor)
	var rough := _tex(id, "rough")
	if rough:
		m.set_shader_parameter("rough_tex", rough)
	var ao := _tex(id, "ao")
	if ao:
		m.set_shader_parameter("ao_tex", ao)
	m.set_shader_parameter("puddle_noise", _noise_tex)
	m.set_shader_parameter("uv_scale", uv_scale)
	m.set_shader_parameter("wetness", opts.get("wetness", 0.85))
	m.set_shader_parameter("porosity", opts.get("porosity", 0.5))
	m.set_shader_parameter("puddles", opts.get("puddles", 0.0))
	m.set_shader_parameter("metal", opts.get("metal", 0.0))
	m.set_shader_parameter("brightness", opts.get("brightness", 1.0))
	m.set_shader_parameter("normal_strength", opts.get("normal_strength", 1.0))
	if opts.has("tint"):
		m.set_shader_parameter("tint", opts["tint"])
		m.set_shader_parameter("tint_amount", opts.get("tint_amount", 0.85))
	m.set_shader_parameter("uv_offset", Vector2(_rng.randf() * 10.0, _rng.randf() * 10.0))
	return m


func _box(size: Vector3, pos: Vector3, mat: Material, rot_y: float = 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	mi.rotation.y = rot_y
	add_child(mi)
	return mi


func _emissive(color: Color, energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = energy
	return m


func _model(id: String, pos: Vector3, rot_y: float = 0.0, scale_f: float = 1.0) -> Node3D:
	var p := PH + "models/%s/%s_1k.gltf" % [id, id]
	if not ResourceLoader.exists(p):
		return null
	var n: Node3D = (load(p) as PackedScene).instantiate()
	n.position = pos
	n.rotation.y = rot_y
	n.scale = Vector3.ONE * scale_f
	add_child(n)
	return n


# ---------------------------------------------------------------- world

func _build_environment() -> void:
	var env := Environment.new()
	var hdr := PH + "hdris/rooftop_night/rooftop_night.hdr"
	if ResourceLoader.exists(hdr):
		var sky_mat := PanoramaSkyMaterial.new()
		sky_mat.panorama = load(hdr)
		sky_mat.energy_multiplier = 0.28
		var sky := Sky.new()
		sky.sky_material = sky_mat
		env.background_mode = Environment.BG_SKY
		env.sky = sky
		env.sky_rotation = Vector3(0, deg_to_rad(140), 0)
	else:
		env.background_mode = Environment.BG_COLOR
		env.background_color = Color("0b0d14")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.22
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.15
	env.glow_enabled = true
	env.glow_intensity = 0.9
	env.glow_bloom = 0.08
	env.glow_hdr_threshold = 1.1
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	env.ssr_enabled = OS.get_environment("HERO_SSR") != "0"
	env.ssr_max_steps = 96
	env.ssr_fade_in = 0.1
	env.ssr_fade_out = 2.0
	env.ssr_depth_tolerance = 0.25
	env.ssao_enabled = true
	env.ssao_radius = 1.2
	env.ssao_intensity = 1.6
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = 0.028
	env.volumetric_fog_albedo = Color(0.62, 0.58, 0.54)
	env.volumetric_fog_emission = Color(0.035, 0.028, 0.026)
	env.volumetric_fog_emission_energy = 0.6
	env.volumetric_fog_anisotropy = 0.45
	env.volumetric_fog_length = 90.0
	env.volumetric_fog_ambient_inject = 0.25
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.08
	env.adjustment_saturation = 1.05
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	# Faint moonlight through clouds (0.2 lux class) so silhouettes read.
	var moon := DirectionalLight3D.new()
	moon.light_color = Color(0.62, 0.7, 0.9)
	moon.light_energy = 0.08
	moon.rotation_degrees = Vector3(-38, 35, 0)
	moon.shadow_enabled = true
	add_child(moon)


func _build_ground() -> void:
	var road := _surface("asphalt_02", 0.28, {"puddles": 0.22, "porosity": 0.6, "wetness": 1.0})
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(120, 160)
	pm.subdivide_width = 4
	pm.subdivide_depth = 4
	mi.mesh = pm
	mi.material_override = road
	mi.position = Vector3(0, 0, -50)
	add_child(mi)
	# Concrete apron under the container stacks and the kerb.
	_box(Vector3(14, 0.12, 120), Vector3(-12, 0.06, -45), _surface("cracked_concrete", 0.25, {"puddles": 0.55, "porosity": 0.55}))
	_box(Vector3(0.25, 0.16, 120), Vector3(-4.9, 0.08, -45), _surface("dirty_concrete", 0.6, {"porosity": 0.5}))


func _build_collision() -> void:
	# A walkable floor so the real player body can stand in the scene (match shots).
	var sb := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = WorldBoundaryShape3D.new()
	sb.add_child(cs)
	add_child(sb)


func _container(pos: Vector3, rot_y: float, long := true) -> void:
	var size := Vector3(2.44, 2.59, 12.19 if long else 6.06)
	var paint: Color = PAINTS[_rng.randi() % PAINTS.size()]
	var m := _surface("container_side", 0.42, {"tint": paint, "tint_amount": 0.93, "metal": 0.25, "porosity": 0.05, "wetness": 0.9})
	_box(size, pos + Vector3(0, size.y * 0.5, 0), m, rot_y)
	# Rust streak variant layer on some
	if _rng.randf() < 0.35:
		var r := _surface("green_metal_rust", 0.5, {"tint": Color("6b3a22"), "tint_amount": 0.7, "metal": 0.4, "porosity": 0.1})
		_box(size * Vector3(1.002, 0.25, 1.002), pos + Vector3(0, 0.33, 0), r, rot_y)


func _build_containers() -> void:
	# Left side: a wall of stacked containers along the road, with a corridor (the maze entrance).
	var z := 6.0
	while z > -90.0:
		var long := _rng.randf() < 0.6
		var length := 12.19 if long else 6.06
		var cz := z - length * 0.5
		var stack := 1 + _rng.randi() % 4
		if absf(cz + 22.0) < 4.0:
			stack = 0   # corridor gap
		for k in stack:
			_container(Vector3(-7.0 + _rng.randf_range(-0.1, 0.1), k * 2.6, cz), 0.0, long)
		# second row behind, taller
		for k in (1 + _rng.randi() % 5):
			_container(Vector3(-10.2, k * 2.6, cz + _rng.randf_range(-1.0, 1.0)), 0.0, long)
		z -= length + _rng.randf_range(0.2, 1.5)


func _build_warehouse() -> void:
	# Right side: a long warehouse with corrugated iron walls, roller shutters and wall lamps.
	var wall := _surface("corrugated_iron_02", 0.5, {"metal": 0.3, "porosity": 0.05, "tint": Color("5c6266"), "tint_amount": 0.35, "normal_strength": 0.6})
	_box(Vector3(0.3, 9.0, 110), Vector3(9.5, 4.5, -45), wall)
	_box(Vector3(14, 0.4, 110), Vector3(16.5, 9.1, -45), _surface("green_metal_rust", 0.2, {"metal": 0.5}))
	var plinth := _surface("concrete_wall_008", 0.35, {"porosity": 0.6})
	_box(Vector3(0.45, 1.0, 110), Vector3(9.3, 0.5, -45), plinth)
	var z := 2.0
	var i := 0
	while z > -85.0:
		_model("rollershutter_door", Vector3(9.25, 0.0, z), deg_to_rad(-90))
		if i % 2 == 0:
			var lamp := _model("street_lamp_02", Vector3(9.3, 3.6, z - 3.5), deg_to_rad(-90))
			if lamp:
				var l := OmniLight3D.new()
				l.light_color = SODIUM
				l.light_energy = 2.2
				l.omni_range = 9.0
				l.shadow_enabled = true
				l.light_volumetric_fog_energy = 1.5
				l.position = Vector3(8.7, 3.35, z - 3.5)
				add_child(l)
				_box(Vector3(0.2, 0.05, 0.25), Vector3(8.75, 3.45, z - 3.5), _emissive(SODIUM, 8.0))
		z -= 9.0
		i += 1
	# Painted shop sign on the warehouse
	var sign := Label3D.new()
	sign.text = "SAGAR TRANSPORT  ·  सागर ट्रांसपोर्ट"
	sign.font_size = 160
	sign.pixel_size = 0.004
	sign.modulate = Color(0.92, 0.88, 0.78)
	sign.outline_size = 0
	sign.position = Vector3(9.3, 6.2, -14)
	sign.rotation_degrees = Vector3(0, -90, 0)
	sign.shaded = true
	add_child(sign)


func _build_background() -> void:
	# Distant brick/concrete buildings with lit windows, and cranes, beyond the yard.
	var brick := _surface("brick_wall_09", 0.25, {"porosity": 0.65, "brightness": 0.8})
	var conc := _surface("concrete_wall_008", 0.2, {"porosity": 0.6, "brightness": 0.7})
	var win_warm := _emissive(Color(1.0, 0.72, 0.42), 2.4)
	var win_cool := _emissive(Color(0.8, 0.9, 1.0), 2.0)
	for b in 9:
		var w := _rng.randf_range(10, 22)
		var h := _rng.randf_range(12, 34)
		var x := -40.0 + b * 11.0 + _rng.randf_range(-2, 2)
		var zz := -115.0 - _rng.randf_range(0, 25)
		_box(Vector3(w, h, 10), Vector3(x, h * 0.5, zz), brick if b % 2 == 0 else conc)
		var rows := int(h / 3.1)
		var cols := int(w / 2.6)
		for r in rows:
			for c in cols:
				if _rng.randf() < 0.42:
					_box(Vector3(1.1, 1.4, 0.05), Vector3(x - w * 0.5 + 1.3 + c * 2.6, 1.6 + r * 3.1, zz + 5.03), win_warm if _rng.randf() < 0.7 else win_cool)
	# Two crane silhouettes with red aviation lights.
	var steel := _surface("green_metal_rust", 0.3, {"tint": Color("6a5a3a"), "tint_amount": 0.6, "metal": 0.6})
	for cx in [-34.0, 26.0]:
		_box(Vector3(1.2, 46, 1.2), Vector3(cx, 23, -100), steel)
		_box(Vector3(1.2, 46, 1.2), Vector3(cx + 9, 23, -100), steel)
		_box(Vector3(48, 1.6, 1.6), Vector3(cx + 4.5, 46, -100), steel)
		_box(Vector3(0.4, 0.4, 0.4), Vector3(cx + 28, 47.2, -100), _emissive(Color(1, 0.1, 0.08), 12.0))
		var red := OmniLight3D.new()
		red.light_color = Color(1, 0.1, 0.08)
		red.light_energy = 2.0
		red.omni_range = 6
		red.position = Vector3(cx + 28, 47.2, -100)
		add_child(red)
	_model("modular_electricity_poles", Vector3(4.0, 0, -60), deg_to_rad(90), 1.0)


func _build_lamps() -> void:
	# Tall sodium poles on the container side (Ch 11: every ~30 m, one dead lamp for a dark pool).
	var z := -2.0
	var i := 0
	while z > -95.0:
		var pole := _model("street_lamp_01", Vector3(-4.4, 0, z), deg_to_rad(90), 2.3)
		var dead := i == 2
		var head := Vector3(-4.4 + 0.35, 3.78 * 2.3 - 0.35, z)
		if pole:
			_box(Vector3(0.5, 0.06, 0.35), head + Vector3(0, 0.12, 0), _emissive(SODIUM if not dead else Color(0.2, 0.15, 0.1), 14.0 if not dead else 0.0))
		if not dead:
			var s := SpotLight3D.new()
			s.light_color = SODIUM
			s.light_energy = 9.0
			s.spot_range = 26.0
			s.spot_angle = 62.0
			s.spot_attenuation = 0.9
			s.shadow_enabled = true
			s.light_volumetric_fog_energy = 2.2
			s.position = head
			s.rotation_degrees = Vector3(-90, 0, 0)
			add_child(s)
			var halo := OmniLight3D.new()
			halo.light_color = SODIUM
			halo.light_energy = 0.9
			halo.omni_range = 5.0
			halo.light_volumetric_fog_energy = 3.0
			halo.position = head + Vector3(0, -0.3, 0)
			add_child(halo)
		z -= 28.0
		i += 1
	# One cold LED flood light over the yard gate.
	var flood := _model("flood_lights", Vector3(-6.5, 0, -48), deg_to_rad(80))
	if flood:
		var f := SpotLight3D.new()
		f.light_color = LED
		f.light_energy = 2.5
		f.spot_range = 30
		f.spot_angle = 32
		f.shadow_enabled = true
		f.light_volumetric_fog_energy = 1.6
		f.position = Vector3(-6.5, 1.6, -48)
		f.rotation_degrees = Vector3(-25, -80, 0)
		add_child(f)


func _build_props() -> void:
	var placements := [
		["concrete_road_barrier", Vector3(-3.2, 0, -6), 0.2], ["concrete_road_barrier", Vector3(-3.0, 0, -7.8), -0.1],
		["barrel_03", Vector3(-4.3, 0, -12), 0.0], ["barrel_03", Vector3(-4.0, 0, -12.8), 1.0], ["barrel_03", Vector3(-4.6, 0, -13.4), 2.0],
		["wooden_crate_02", Vector3(-4.2, 0, -16), 0.3], ["wooden_crate_02", Vector3(-4.0, 0.46, -16.1), 0.1],
		["plastic_crate_01", Vector3(7.8, 0, -4), 0.4], ["plastic_crate_01", Vector3(7.9, 0.26, -4.1), 0.2],
		["old_tyre", Vector3(-3.9, 0.3, -19), 1.3], ["trashbag", Vector3(8.2, 0, -9.5), 0.0], ["trashbag", Vector3(8.5, 0, -10.2), 2.0],
		["metal_trash_can", Vector3(8.6, 0, -24), deg_to_rad(-90)], ["propane_tank", Vector3(7.6, 0, -6), 0.0],
		["utility_box_01", Vector3(8.9, 0, -18), deg_to_rad(-90)], ["hand_truck", Vector3(7.7, 0, -30), 0.6],
		["covered_car", Vector3(4.2, 0, -36), 0.08], ["barrel_03", Vector3(5.0, 0, -42), 0.0],
		["concrete_road_barrier", Vector3(0.5, 0, -55), 1.4], ["concrete_road_barrier", Vector3(2.2, 0, -55.5), 1.6],
	]
	for p in placements:
		_model(p[0], p[1], p[2])


func _build_tea_stall() -> void:
	# A tea stall under a blue tarp against the warehouse: warm bulb, steam, neon sign.
	var base := Vector3(7.6, 0, -13.0)
	var wood := _surface("cracked_concrete", 0.6, {"tint": Color("5a3d24"), "tint_amount": 0.8, "porosity": 0.6})
	_box(Vector3(1.0, 1.0, 2.4), base + Vector3(0, 0.5, 0), wood)
	var tarp := StandardMaterial3D.new()
	tarp.albedo_color = Color("1f4f9a")
	tarp.roughness = 0.32
	tarp.cull_mode = BaseMaterial3D.CULL_DISABLED
	var t := _box(Vector3(2.6, 0.03, 3.2), base + Vector3(-0.3, 2.45, 0), tarp)
	t.rotation_degrees = Vector3(0, 0, -11)
	_model("plastic_monobloc_chair_01", base + Vector3(-1.4, 0, 1.6), 2.4)
	_model("plastic_monobloc_chair_01", base + Vector3(-1.6, 0, -1.2), 0.9)
	var bulb := OmniLight3D.new()
	bulb.light_color = Color(1.0, 0.75, 0.45)
	bulb.light_energy = 3.0
	bulb.omni_range = 7.0
	bulb.shadow_enabled = true
	bulb.light_volumetric_fog_energy = 1.2
	bulb.position = base + Vector3(-0.3, 2.1, 0)
	add_child(bulb)
	_box(Vector3(0.12, 0.12, 0.12), base + Vector3(-0.3, 2.2, 0), _emissive(Color(1.0, 0.8, 0.5), 20.0))
	var neon := Label3D.new()
	neon.text = "SAGAR TEA"
	neon.font_size = 200
	neon.pixel_size = 0.0035
	neon.modulate = NEON_PINK * 3.0
	neon.outline_modulate = NEON_PINK
	neon.outline_size = 18
	neon.shaded = false
	neon.position = Vector3(9.25, 3.0, -13.0)
	neon.rotation_degrees = Vector3(0, -90, 0)
	add_child(neon)
	var nl := OmniLight3D.new()
	nl.light_color = NEON_PINK
	nl.light_energy = 2.6
	nl.omni_range = 9.0
	nl.light_volumetric_fog_energy = 2.0
	nl.position = Vector3(8.6, 3.0, -13.0)
	add_child(nl)
	var mob := Label3D.new()
	mob.text = "मोबाइल रिपेयर"
	mob.font_size = 170
	mob.pixel_size = 0.003
	mob.modulate = NEON_GREEN * 2.5
	mob.shaded = false
	mob.position = Vector3(9.25, 3.2, -31.0)
	mob.rotation_degrees = Vector3(0, -90, 0)
	add_child(mob)
	var gl := OmniLight3D.new()
	gl.light_color = NEON_GREEN
	gl.light_energy = 1.8
	gl.omni_range = 7.0
	gl.light_volumetric_fog_energy = 1.5
	gl.position = Vector3(8.6, 3.2, -31.0)
	add_child(gl)


func _build_rain() -> void:
	if rain_amount <= 0.0:
		return
	var p := GPUParticles3D.new()
	p.amount = int(24000 * rain_amount)
	p.lifetime = 1.4
	p.preprocess = 2.0
	p.visibility_aabb = AABB(Vector3(-40, -5, -60), Vector3(80, 40, 80))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(22, 1, 30)
	pm.direction = Vector3(0.12, -1, 0)
	pm.spread = 2.0
	pm.initial_velocity_min = 11.0
	pm.initial_velocity_max = 13.0
	pm.gravity = Vector3(0, -9.8, 0)
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.007, 0.38)
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.75, 0.78, 0.85, 0.2)
	m.roughness = 0.1
	m.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	m.billboard_keep_scale = true
	q.material = m
	p.draw_pass_1 = q
	p.position = Vector3(0, 16, -18)
	add_child(p)


func _build_probes() -> void:
	# Box-projected reflection probes along the street (Ch 13): puddles and wet walls mirror lamps and neon.
	var z := 4.0
	while z > -96.0:
		var rp := ReflectionProbe.new()
		rp.size = Vector3(20, 14, 22)
		rp.position = Vector3(1.5, 3.5, z - 11)
		rp.box_projection = true
		rp.update_mode = ReflectionProbe.UPDATE_ONCE
		rp.enable_shadows = true
		rp.max_distance = 120.0
		rp.intensity = 1.0
		add_child(rp)
		z -= 20.0


func _build_cameras() -> void:
	# Named shots used by the render tool (tests/tools/hero_render.gd).
	cameras = {
		"street": [Vector3(1.2, 1.65, 7.0), Vector3(-4, -2, 0)],
		"puddles": [Vector3(0.6, 0.45, 3.0), Vector3(3, 4, 0)],
		"tea_stall": [Vector3(3.0, 1.7, -4.0), Vector3(-4, -60, 0)],
		"yard": [Vector3(-1.0, 1.5, -4.0), Vector3(-6, 40, 0)],
		"high": [Vector3(2.0, 8.0, 10.0), Vector3(-18, 0, 0)],
	}
