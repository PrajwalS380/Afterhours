class_name NightKit
extends RefCounted
## Shared building blocks for realistic rainy Kalapur nights (Realism Book Ch 9, 11, 13, 15, 17, 19), so every
## screen (intro, lobby, maps) gets the same look from the same code: the environment (AgX colour, exposure,
## glow, fog by visibility), street lamps with halos and light cones, the wet road with light streaks, the night
## sky, plaster and brick. On the Mobile renderer there are no volumetric fog or screen-space reflections, so the
## Mobile tricks from the book are used; on Forward+ (ultra) the real ones are switched on as well.

const SKY := preload("res://game/art/shaders/night_sky.gdshader")
const WET_ROAD := preload("res://game/art/shaders/wet_road.gdshader")
const HALO := preload("res://game/art/shaders/halo.gdshader")
const SHAFT := preload("res://game/art/shaders/light_shaft.gdshader")
const PLASTER := preload("res://game/art/shaders/plaster.gdshader")
const BRICK := preload("res://game/art/shaders/brick.gdshader")
const CONCRETE := preload("res://game/art/shaders/concrete.gdshader")
const OLD_GROUND := preload("res://game/art/shaders/old_ground.gdshader")
const GLASS := preload("res://game/art/shaders/rain_glass.gdshader")

const SODIUM := Color(1.0, 0.56, 0.24)
const LED := Color(0.86, 0.92, 1.0)
const CITY_GLOW := Color(0.2, 0.12, 0.07)
const MAX_ROAD_LIGHTS := 12

## Visibility in metres per weather (Ch 17.3). The same number on every tier (fairness, Ch 17.4).
const VISIBILITY := {"clear": 2500.0, "humid haze": 900.0, "drizzle": 1200.0, "steady rain": 700.0,
	"heavy rain": 350.0, "monsoon storm": 180.0, "after rain": 800.0, "sea fog": 120.0}

static var _noise_cache := {}


## Exponential fog: contrast falls to 5 % at `metres` when density = ln(20) / metres.
static func fog_density(metres: float) -> float:
	return log(20.0) / maxf(metres, 1.0)


## Halo radius in humid air (Ch 17.5): 1.5 m × (1 + 2 × haze).
static func halo_radius(haze: float) -> float:
	return 1.5 * (1.0 + 2.0 * clampf(haze, 0.0, 1.0))


static func forward_plus() -> bool:
	return RenderingServer.get_current_rendering_method() == "forward_plus"


## Seamless noise made in code (no texture files to download or store).
static func noise(freq: float, size := 256, as_normal := false) -> NoiseTexture2D:
	var key := "%s/%d/%s" % [freq, size, as_normal]
	if _noise_cache.has(key):
		return _noise_cache[key]
	var fn := FastNoiseLite.new()
	fn.frequency = freq
	fn.fractal_octaves = 4
	var t := NoiseTexture2D.new()
	t.noise = fn
	t.seamless = true
	t.width = size
	t.height = size
	t.as_normal_map = as_normal
	t.bump_strength = 6.0
	_noise_cache[key] = t
	return t


## The night environment. `weather` is a key of VISIBILITY; `profile` is Graphics.profile().
static func environment(weather := "heavy rain", profile: Dictionary = {}) -> Environment:
	var env := Environment.new()
	var sky_mat := ShaderMaterial.new()
	sky_mat.shader = SKY
	sky_mat.set_shader_parameter("cloud_noise", noise(0.012, 256))
	sky_mat.set_shader_parameter("city_glow", CITY_GLOW)
	var sky := Sky.new()
	sky.sky_material = sky_mat
	sky.radiance_size = Sky.RADIANCE_SIZE_64
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_color = Color(0.22, 0.2, 0.24)                # silhouette floor: walls never go pure black (Ch 11)
	env.ambient_light_sky_contribution = 0.4
	env.ambient_light_energy = 1.4
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX                 # Ch 9.2
	env.tonemap_exposure = 1.1
	env.glow_enabled = true                                         # Ch 9.6: neon and lamps bleed in wet air
	env.glow_hdr_threshold = 1.2
	env.glow_intensity = 0.9
	env.glow_bloom = 0.06
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	env.fog_enabled = true                                          # Ch 17: visibility is the same on all tiers
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_density = fog_density(float(VISIBILITY.get(weather, 700.0)))
	env.fog_light_color = Color(0.07, 0.065, 0.07)
	env.fog_light_energy = 1.0
	env.fog_sun_scatter = 0.0
	env.fog_sky_affect = 0.35
	env.fog_height = 6.0                                            # thicker humid haze near the ground
	env.fog_height_density = 0.04
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.06
	env.adjustment_saturation = 1.05
	var vol: bool = profile.get("volumetric", true)
	if forward_plus() and vol:
		env.volumetric_fog_enabled = true
		env.volumetric_fog_density = env.fog_density * 0.5
		env.volumetric_fog_albedo = Color(0.62, 0.58, 0.54)
		env.volumetric_fog_anisotropy = 0.45
		env.volumetric_fog_length = 90.0
	if forward_plus() and bool(profile.get("ssr", true)):
		env.ssr_enabled = true
		env.ssr_max_steps = 64
	return env


## C-10 (D-3014): one moon. Its light comes from where you see it, in every place that has no reason of its own (the date
## spots, D-1600). Behind the bank, the prison and Pier Zero as you arrive, so its light runs over the wet ground to you;
## low enough to be in the picture. `night_sky` and `skyline` start from it.
const MOON_TURN := Vector3(-30.0, 150.0, 0.0)


## The way from anywhere to the moon.
static func moon_dir() -> Vector3:
	return Basis.from_euler(MOON_TURN * (PI / 180.0)).z


static func moonlight(root: Node3D, energy: float, color := Color("8fa3e8"), shadows := false) -> DirectionalLight3D:
	var m := DirectionalLight3D.new()
	m.name = "Moon"
	m.light_color = color
	m.light_energy = energy
	m.shadow_enabled = shadows
	m.rotation_degrees = MOON_TURN
	root.add_child(m)
	return m


static func set_sky(env: Environment, glow: float, flash: float, dawn := 0.0) -> void:
	if env and env.sky and env.sky.sky_material is ShaderMaterial:
		var m := env.sky.sky_material as ShaderMaterial
		m.set_shader_parameter("glow", glow)
		m.set_shader_parameter("flash", flash)
		m.set_shader_parameter("dawn", dawn)


static func wet_road(puddle_level := 0.5) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = WET_ROAD
	m.set_shader_parameter("puddle_noise", noise(0.03, 256))
	m.set_shader_parameter("grain_noise", noise(0.2, 256))
	m.set_shader_parameter("ripple_normal", noise(0.08, 256, true))
	m.set_shader_parameter("puddle_level", puddle_level)
	m.set_shader_parameter("sky_glow", CITY_GLOW)
	return m


## Feed the road the brightest lights near it (up to MAX_ROAD_LIGHTS). Each entry: {pos, color, energy}.
static func set_road_lights(m: ShaderMaterial, lights: Array) -> void:
	var pos := PackedVector4Array()
	var col := PackedVector4Array()
	for l: Dictionary in lights:
		if pos.size() >= MAX_ROAD_LIGHTS:
			break
		var e: float = l.get("energy", 1.0)
		if e <= 0.0:
			continue
		var p: Vector3 = l.pos
		var c: Color = l.color
		pos.append(Vector4(p.x, p.y, p.z, e))
		col.append(Vector4(c.r, c.g, c.b, 1.0))
	var n := pos.size()
	while pos.size() < MAX_ROAD_LIGHTS:
		pos.append(Vector4.ZERO)
		col.append(Vector4.ZERO)
	m.set_shader_parameter("light_pos", pos)
	m.set_shader_parameter("light_col", col)
	m.set_shader_parameter("light_count", n)


static func plaster(paint: Color, floor_y: float, peel := 0.35, outdoor := 0.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = PLASTER
	m.set_shader_parameter("outdoor", outdoor)
	m.set_shader_parameter("paint", paint)
	m.set_shader_parameter("floor_y", floor_y)
	m.set_shader_parameter("peel", peel)
	m.set_shader_parameter("grain_noise", noise(0.05, 256))
	return m


static func brick(color: Color, lit_chance := 0.35, windows := true) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = BRICK
	m.set_shader_parameter("brick_color", color)
	m.set_shader_parameter("grain_noise", noise(0.1, 256))
	m.set_shader_parameter("windows", windows)
	m.set_shader_parameter("lit_chance", lit_chance)
	m.set_shader_parameter("lit_energy", 1.4)
	return m


## An indoor polished floor (red oxide, IPS): seamless and glossy, worn lighter where people walk (D-1370).
static func polished_floor(color: Color) -> ShaderMaterial:
	var m := concrete(color)
	m.set_shader_parameter("polished", true)
	return m


static func concrete(color: Color) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = CONCRETE
	m.set_shader_parameter("base_color", color)
	m.set_shader_parameter("grain_noise", noise(0.1, 256))
	return m


## Old earth or worn flagstones (the Fort, D-1588).
static func old_ground(color: Color, flags: bool) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = OLD_GROUND
	m.set_shader_parameter("base_color", color)
	m.set_shader_parameter("flags", flags)
	m.set_shader_parameter("grain_noise", noise(0.1, 256))
	return m


## Concrete under a roof: no puddles (D-1576).
static func dry_concrete(color: Color) -> ShaderMaterial:
	var m := concrete(color)
	m.set_shader_parameter("indoor", true)
	return m


static var _roofed := 0


## C-09 (D-3013): `place` tells every shader where its roofs are ([{c, w, d, top}], in the world), so no drop is drawn and
## no floor is wet under them, whoever looks and from wherever: from the street in through a door as well. Until now only
## LAST CALL did; the other places hid all rain when the player stood inside. Forgotten when the place goes.
static func roofs(place: Node, list: Array) -> void:
	RainCover.build(list)
	var id := place.get_instance_id()
	_roofed = id
	place.tree_exiting.connect(func() -> void:
		if _roofed == id:                      # not when the next place has already told its own
			RainCover.clear(), CONNECT_ONE_SHOT)


static func rain_glass() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = GLASS
	return m


static func glow_mat(c: Color, energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c * 0.3
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = energy
	return m


static func paint(c: Color, rough := 0.5, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	return m


static func mesh(parent: Node, m: Mesh, mat: Material, pos: Vector3, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	return mi


static func halo(color: Color, radius: float, energy := 1.0) -> MeshInstance3D:
	var q := QuadMesh.new()
	q.size = Vector2(radius * 2.0, radius * 2.0)
	var m := ShaderMaterial.new()
	m.shader = HALO
	m.set_shader_parameter("color", color)
	m.set_shader_parameter("energy", energy)
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


static func shaft(color: Color, height: float, radius: float, energy := 0.16) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.top_radius = 0.12
	c.bottom_radius = radius
	c.height = height
	c.radial_segments = 20
	c.rings = 1
	c.cap_top = false
	c.cap_bottom = false
	var m := ShaderMaterial.new()
	m.shader = SHAFT
	m.set_shader_parameter("color", color)
	m.set_shader_parameter("energy", energy)
	m.set_shader_parameter("height", height)
	var mi := MeshInstance3D.new()
	mi.mesh = c
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## A street lamp: pole, arm, lamp head, the light, its halo and the cone of lit rain. `on(false)` turns it all off.
static func street_lamp(parent: Node3D, pos: Vector3, color := SODIUM, height := 7.0, facing := 1.0, haze := 0.6) -> Dictionary:
	var root := Node3D.new()
	root.position = pos
	parent.add_child(root)
	var metal := paint(Color(0.16, 0.17, 0.18), 0.45, 0.6)
	var pole := CylinderMesh.new()
	pole.top_radius = 0.06
	pole.bottom_radius = 0.09
	pole.height = height
	mesh(root, pole, metal, Vector3(0, height / 2.0, 0))
	var arm := BoxMesh.new()
	arm.size = Vector3(0.06, 0.06, 1.6)
	mesh(root, arm, metal, Vector3(0, height - 0.1, 0.8 * facing))
	var head_mat := glow_mat(color, 6.0)
	var head := BoxMesh.new()
	head.size = Vector3(0.32, 0.1, 0.55)
	var head_at := Vector3(0, height - 0.18, 1.5 * facing)
	mesh(root, head, head_mat, head_at)
	var light := OmniLight3D.new()
	light.light_color = color
	light.light_energy = 2.2
	light.omni_range = 14.0
	light.omni_attenuation = 1.6
	light.position = head_at - Vector3(0, 0.25, 0)
	root.add_child(light)
	var h := halo(color, halo_radius(haze), 0.6)
	h.position = head_at - Vector3(0, 0.1, 0)
	root.add_child(h)
	var s := shaft(color, height - 0.3, 2.6)
	s.position = Vector3(0, (height - 0.3) / 2.0, 1.5 * facing)
	root.add_child(s)
	var lamp := {"root": root, "light": light, "halo": h, "shaft": s, "head": head_mat, "color": color,
		"pos": root.position + head_at, "energy": 1.0}
	root.add_to_group("street_lamps")   # DR-049: PhaseLook switches the city's lamps with the night clock
	root.set_meta("lamp", lamp)
	return lamp


static func lamp_on(lamp: Dictionary, on: bool) -> void:
	lamp.light.visible = on
	lamp.halo.visible = on
	lamp.shaft.visible = on
	(lamp.head as StandardMaterial3D).emission_energy_multiplier = 6.0 if on else 0.0
	lamp.energy = 1.0 if on else 0.0
