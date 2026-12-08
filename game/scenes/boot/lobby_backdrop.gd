class_name LobbyBackdrop
extends SubViewportContainer
## The lobby's living background (HUB-001): a rooftop at night in the rain, the city glowing below, a neon sign,
## and your own avatar standing there. Small on purpose (~20 draw calls) so the menu opens fast on phones.
## Built from code (no assets) with the art-corner shaders.

const BrickShader := preload("res://game/art/shaders/brick.gdshader")
const ConcreteShader := preload("res://game/art/shaders/concrete.gdshader")

var person: StandInHuman
var _viewport: SubViewport
var _pivot: Node3D
var party: PartyLineup
var _grain: NoiseTexture2D


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_viewport = SubViewport.new()
	_viewport.own_world_3d = true
	add_child(_viewport)
	_grain = NoiseTexture2D.new()
	var n := FastNoiseLite.new()
	n.frequency = 0.05
	_grain.noise = n
	_grain.seamless = true
	_build()
	var city := CityAmbience.new()   # UX-002: the city below the rooftop
	city.district = "rooftop"
	add_child(city)
	show_avatar(str(Settings.get_value("profile", "avatar")))


func _build() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("05070e")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("39456a")
	env.ambient_light_energy = 0.7
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.glow_enabled = true
	env.glow_intensity = 0.8
	env.fog_enabled = true
	env.fog_light_color = Color("101626")
	env.fog_density = 0.012
	var we := WorldEnvironment.new()
	we.environment = env
	_viewport.add_child(we)
	var moon := DirectionalLight3D.new()
	moon.light_color = Color("8ea4ff")
	moon.light_energy = 0.25
	moon.rotation_degrees = Vector3(-30, -150, 0)
	_viewport.add_child(moon)

	# Roof: concrete floor, a brick parapet behind, a water tank, a door hut.
	var concrete := ShaderMaterial.new()
	concrete.shader = ConcreteShader
	concrete.set_shader_parameter("grain_noise", _grain)
	concrete.set_shader_parameter("base_color", Color(0.2, 0.2, 0.22))
	_box(Vector3(0, -0.1, 0), Vector3(16, 0.2, 12), concrete)
	var brick := ShaderMaterial.new()
	brick.shader = BrickShader
	brick.set_shader_parameter("grain_noise", _grain)
	brick.set_shader_parameter("brick_color", Color("4a2219"))
	brick.set_shader_parameter("windows", false)
	_box(Vector3(0, 0.5, -3.2), Vector3(16, 1.0, 0.3), brick)
	_box(Vector3(5.6, 1.4, -2.6), Vector3(2.4, 2.8, 2.4), brick)
	var metal := StandardMaterial3D.new()
	metal.albedo_color = Color("2b2e34")
	metal.metallic = 0.7
	metal.roughness = 0.35
	var tank := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.9
	cyl.bottom_radius = 0.9
	cyl.height = 1.8
	tank.mesh = cyl
	tank.material_override = metal
	tank.position = Vector3(-4.2, 0.9, -1.8)
	_viewport.add_child(tank)

	# The city across the street: tall blocks with lit windows (the brick shader draws them), far away.
	var city := ShaderMaterial.new()
	city.shader = BrickShader
	city.set_shader_parameter("grain_noise", _grain)
	city.set_shader_parameter("brick_color", Color("1a1c24"))
	city.set_shader_parameter("lit_chance", 0.35)
	city.set_shader_parameter("lit_energy", 0.9)
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026
	for i in 9:
		var h := rng.randf_range(24.0, 48.0)
		_box(Vector3(-36.0 + i * 9.5, h * 0.5 - 14.0, rng.randf_range(-60, -42)), Vector3(8.0, h, 8.0), city)

	# Neon sign on the hut + its glow on the wet roof.
	var neon := Label3D.new()
	neon.text = UiKit.t("AFTERHOURS")
	neon.font_size = 96
	neon.pixel_size = 0.0032
	neon.modulate = Color("ff3d7f") * 2.4
	neon.shaded = false
	neon.position = Vector3(5.6, 2.45, -1.38)
	_viewport.add_child(neon)
	var glow := OmniLight3D.new()
	glow.light_color = Color("ff3d7f")
	glow.light_energy = 2.5
	glow.omni_range = 6.0
	glow.position = Vector3(4.8, 2.0, -0.4)
	_viewport.add_child(glow)
	var lamp := SpotLight3D.new()
	lamp.light_color = Color("ffcf9a")
	lamp.light_energy = 4.0
	lamp.spot_range = 9.0
	lamp.spot_angle = 40.0
	lamp.position = Vector3(-1.5, 5.0, 2.5)
	lamp.rotation_degrees = Vector3(-70, -20, 0)
	_viewport.add_child(lamp)

	var cam := Camera3D.new()
	cam.fov = 46.0
	var eye := Vector3(1.1, 1.5, 4.6)
	cam.transform = Transform3D(Basis.looking_at(Vector3(0.6, 1.0, 0) - eye), eye)
	_viewport.add_child(cam)
	_pivot = Node3D.new()
	_pivot.position = Vector3(-0.9, 0, 0.6)
	_pivot.rotation.y = PI - 0.35   # facing the camera, slightly turned
	_viewport.add_child(_pivot)

	# Rain (the gameplay weather, following this camera).
	var weather := Weather.new()
	weather.camera = cam
	weather.environment = env
	_viewport.add_child(weather)


## Shows (or changes) the avatar standing on the roof (AvatarRecipe code; "" = default look).
## Party members beside you (HUB-001): party_get's members; `me` (user id or username) is left out.
func show_party(members: Array, me: String) -> void:
	if party == null:
		party = PartyLineup.new()
		party.name = "Party"
		party.spots = [Vector3(-1.0, 0.0, 0.1), Vector3(-1.9, 0.0, 0.45), Vector3(-2.8, 0.0, 0.8)]   # to your right on screen
		_pivot.add_child(party)
	party.show_members(members, me)
## AVA-009: my avatar on the rooftop plays a solo emote.
func play_emote(id: String) -> bool:
	return person != null and is_instance_valid(person) and Emotes.solo().has(id) and person.play_emote(id)


func show_avatar(code: String) -> void:
	if person and is_instance_valid(person):
		person.queue_free()
	person = StandInHuman.new()
	if code != "":
		AvatarRecipe.from_code(code).apply_to(person)
	_pivot.add_child(person)


func _box(pos: Vector3, size: Vector3, m: Material) -> void:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.material_override = m
	mi.position = pos
	_viewport.add_child(mi)
