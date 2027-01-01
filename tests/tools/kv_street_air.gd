extends Node3D
## The air over the proof street for pictures and films (K-55): sky, sun or moon, haze, exposure for one hour.

const HOURS := {
	"day": {"high": Color(0.09, 0.24, 0.62), "low": Color(0.48, 0.66, 0.88), "cloud": Color(1.25, 1.18, 1.06), "dark": Color(0.50, 0.57, 0.66), "cover": 0.42, "sun": Color(1.0, 0.87, 0.68), "energy": 3.3, "shadow": 1.0},
	"rain": {"high": Color(0.34, 0.39, 0.44), "low": Color(0.50, 0.55, 0.59), "cloud": Color(0.52, 0.57, 0.62), "dark": Color(0.27, 0.31, 0.36), "cover": 1.0, "sun": Color(0.8, 0.9, 1.0), "energy": 0.0, "shadow": 0.0},
	"night": {"high": Color(0.006, 0.010, 0.020), "low": Color(0.030, 0.029, 0.034), "cloud": Color(0.040, 0.036, 0.036), "dark": Color(0.012, 0.014, 0.020), "cover": 0.75, "sun": Color(0.55, 0.70, 1.0), "energy": 0.075, "shadow": 1.0}}

var env := Environment.new()
var sun := DirectionalLight3D.new()
var sky := ShaderMaterial.new()


func _ready() -> void:
	sky.shader = load("res://game/kv/world/street/kv_street_sky.gdshader")
	var ball := SphereMesh.new()                 # the engine's own sky stayed grey in some runs here
	ball.radius = 20.0
	ball.height = 40.0
	ball.radial_segments = 32
	ball.rings = 16
	ball.material = sky
	var dome := MeshInstance3D.new()
	dome.mesh = ball
	dome.custom_aabb = AABB(Vector3.ONE * -5000.0, Vector3.ONE * 10000.0)
	dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(dome)
	env.background_mode = Environment.BG_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_white = 6.0
	env.glow_enabled = true
	env.glow_intensity = 0.5
	env.glow_bloom = 0.02
	env.glow_hdr_threshold = 1.3
	var w := WorldEnvironment.new()
	w.environment = env
	add_child(w)
	sun.look_at_from_position(KvStreet.SUN * 10.0, Vector3.ZERO)
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 42.0
	sun.shadow_bias = 0.04
	sun.shadow_normal_bias = 1.2
	sun.shadow_blur = 1.2
	add_child(sun)


func hour(name_: String) -> void:
	var h: Dictionary = HOURS[name_]
	var k: Dictionary = KvStreet.HOURS[name_]
	for q: Array in [["high", "high"], ["low", "low"], ["cloud", "cloud"], ["cloud_dark", "dark"], ["cover", "cover"]]:
		sky.set_shader_parameter(q[0], Vector3(h[q[1]].r, h[q[1]].g, h[q[1]].b) if h[q[1]] is Color else h[q[1]])
	sky.set_shader_parameter("sun_colour", Vector3(h.sun.r, h.sun.g, h.sun.b) * h.energy)
	sun.light_color = h.sun
	sun.light_energy = h.energy
	sun.visible = h.energy > 0.0
	env.background_color = Color(h.low.r, h.low.g, h.low.b).linear_to_srgb()
	env.tonemap_exposure = k.shown
	env.ambient_light_color = Color(k.sky.r, k.sky.g, k.sky.b).linear_to_srgb()
	env.ambient_light_energy = 0.55 if h.energy > 1.0 else 1.1
	var low := Color(h.low.r, h.low.g, h.low.b) * (0.8 if h.energy > 0.0 else 0.55)
	KvFog.thick = KvFog.LEFT / float(k.fog)
	KvFog.tell({"fog_colour": Vector3(low.r, low.g, low.b), "fog_thick": KvFog.thick})


var rain: KvRain


## Real drops, that know the roofs of this street.
func falls(world: Node3D, name_: String, street := 0) -> void:
	if rain == null and name_ == "rain":
		var plan := KvLanePlan.new()
		for b: Array in KvStreet.blocks(street):
			if b[2] in ["floor", "roof", "lid", "canopy", "landing"]:
				var a: Vector3 = b[0] - b[1] * 0.5
				var z: Vector3 = b[0] + b[1] * 0.5
				plan.block("roof", a.x, z.x, a.y, z.y, a.z, z.z)
		if street == 0:
			plan.block("roof", -1.95, 17.6, 6.9, 7.2, 0.0, 2.05)
		plan.block("ground", -30, 45, -1, 0, -40, 40)
		rain = KvRain.new()
		rain.sky = KvSky.of(plan)
		rain.sky_light = Color(0.24, 0.27, 0.30)
		rain.glass = false
		world.add_child(rain)
	if rain:
		rain.weather({"rain": 1.0 if name_ == "rain" else 0.0, "wind": 3.0, "wind_dir": 0.6})
