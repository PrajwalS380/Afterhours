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
	# D-1485: a city night sky, not black: deep navy overhead and the city's sodium-and-neon glow low down. The wet
	# roof's puddles reflect it (they mirrored black before and read as stains).
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color("04060e")
	sky_mat.sky_horizon_color = Color("2a1d2a")
	sky_mat.sky_curve = 0.09
	sky_mat.ground_bottom_color = Color("05060a")
	sky_mat.ground_horizon_color = Color("2a1d2a")
	sky_mat.sun_angle_max = 0.0
	sky_mat.sun_curve = 0.0
	sky_mat.energy_multiplier = 1.0
	var sky := Sky.new()
	sky.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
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
	var roof := Node3D.new()          # D-1457: the tank, coping, AC unit, dish, clothesline and hut part by part
	roof.name = "Rooftop"
	_viewport.add_child(roof)
	var k := PartKit.new(false)
	if not PartKit.cached("lobby_rooftop"):
		rooftop(k)
	k.commit(roof, "Look", 80.0, "lobby_rooftop")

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


## The rooftop's things (D-1457; the parapet's face at z −3.05, its top at 1.0; the hut's face at z −1.4 from x 4.4
## to 6.8): a ribbed black water tank on an angle-steel stand with its lid, outlet and overflow, grey pipes run along
## the parapet, a concrete coping with a drip, an AC unit on its feet with a fan grille and lagged pipes, a dish on
## a bracket, a clothesline with three wet cloths, and the hut's slab overhang, door and frame.
static func rooftop(k: PartKit) -> void:
	# water tank on its stand
	var t := Vector3(-4.2, 0, -1.8)
	for c: Vector2 in [Vector2(-0.7, -0.7), Vector2(0.7, -0.7), Vector2(-0.7, 0.7), Vector2(0.7, 0.7)]:
		k.box("metal_dark", Color(0.12, 0.12, 0.12), t + Vector3(c.x, 0.25, c.y), Vector3(0.06, 0.5, 0.06))
	for s: float in [-0.7, 0.7]:
		k.box("metal_dark", Color(0.12, 0.12, 0.12), t + Vector3(0, 0.5, s), Vector3(1.46, 0.05, 0.05))
		k.box("metal_dark", Color(0.12, 0.12, 0.12), t + Vector3(s, 0.5, 0), Vector3(0.05, 0.05, 1.46))
		k.box("metal_dark", Color(0.12, 0.12, 0.12), t + Vector3(0, 0.52, s * 0.45), Vector3(1.46, 0.03, 0.05))
	var prof := PackedVector2Array([Vector2(0.0, 0.53), Vector2(0.78, 0.53), Vector2(0.82, 0.56)])
	for i in 7:
		var y := 0.6 + i * 0.2
		prof.append(Vector2(0.84, y))
		prof.append(Vector2(0.87, y + 0.05))
		prof.append(Vector2(0.87, y + 0.12))
		prof.append(Vector2(0.84, y + 0.17))
	prof.append(Vector2(0.84, 2.0))
	prof.append(Vector2(0.7, 2.14))
	prof.append(Vector2(0.3, 2.22))
	prof.append(Vector2(0.0, 2.24))
	k.lathe("polymer", Color(0.05, 0.05, 0.055), t, Vector3.UP, prof, 28)
	k.lathe("polymer", Color(0.07, 0.07, 0.075), t + Vector3(0, 2.2, 0), Vector3.UP, PackedVector2Array([Vector2(0.27, 0.0),
		Vector2(0.27, 0.06), Vector2(0.24, 0.09), Vector2(0.0, 0.1)]), 20)
	var pvc := Color(0.62, 0.62, 0.6)
	k.tube("polymer", pvc, PackedVector3Array([t + Vector3(0.6, 0.7, 0.55), t + Vector3(0.95, 0.7, 0.9), t + Vector3(0.95, 0.06, 0.9),
		t + Vector3(0.95, 0.06, -1.05), Vector3(4.2, 0.06, -2.85)]), 0.03, 8)
	k.tube("polymer", pvc, PackedVector3Array([t + Vector3(-0.8, 2.0, 0.0), t + Vector3(-1.0, 2.0, 0.0), t + Vector3(-1.0, 0.1, 0.0)]), 0.022, 8)
	k.cyl("metal_bright", Color(0.6, 0.5, 0.25), t + Vector3(0.95, 0.4, 0.9), t + Vector3(0.95, 0.46, 0.9), 0.045, -1.0, 10)
	k.box("paint", Color(0.6, 0.12, 0.1), t + Vector3(1.03, 0.43, 0.9), Vector3(0.1, 0.02, 0.025))
	# parapet coping with a drip, pipe clips, a spout
	k.box("raw", Color(0.36, 0.35, 0.33), Vector3(0, 1.04, -3.2), Vector3(16.1, 0.08, 0.44))
	k.box("raw", Color(0.2, 0.2, 0.2), Vector3(0, 0.995, -2.99), Vector3(16.1, 0.012, 0.012))
	for i in 15:
		k.box("raw", Color(0.25, 0.25, 0.24), Vector3(-7.5 + i * 1.07, 1.081, -3.2), Vector3(0.008, 0.002, 0.44))
	for x: float in [-2.0, 0.0, 2.0, 3.6]:
		k.box("metal", Color(0.4, 0.4, 0.4), Vector3(x, 0.06, -2.97), Vector3(0.03, 0.09, 0.06))
	k.box("raw", Color(0.3, 0.3, 0.29), Vector3(-1.2, 0.08, -2.95), Vector3(0.25, 0.12, 0.2))
	# AC outdoor unit against the parapet
	var ac := Vector3(1.8, 0.12, -2.8)
	for sx: float in [-0.3, 0.3]:
		k.box("metal_dark", Color(0.15, 0.15, 0.15), Vector3(ac.x + sx, 0.06, ac.z), Vector3(0.06, 0.12, 0.34))
	k.box("plastic_gloss", Color(0.78, 0.78, 0.75), ac + Vector3(0, 0.28, 0), Vector3(0.82, 0.56, 0.3))
	k.cyl("metal_dark", Color(0.06, 0.06, 0.06), ac + Vector3(-0.12, 0.28, 0.15), ac + Vector3(-0.12, 0.28, 0.152), 0.21, -1.0, 24)
	for r: float in [0.07, 0.12, 0.17, 0.21]:
		k.torus("metal", Color(0.3, 0.3, 0.3), ac + Vector3(-0.12, 0.28, 0.158), Vector3.BACK, r, 0.004, 24)
	k.box("metal", Color(0.3, 0.3, 0.3), ac + Vector3(-0.12, 0.28, 0.158), Vector3(0.42, 0.008, 0.006))
	k.box("metal", Color(0.3, 0.3, 0.3), ac + Vector3(-0.12, 0.28, 0.158), Vector3(0.008, 0.42, 0.006))
	for i in 8:
		k.box("metal_dark", Color(0.3, 0.3, 0.3), ac + Vector3(0.28, 0.08 + i * 0.05, 0.151), Vector3(0.18, 0.012, 0.003))
	k.tube("polymer", Color(0.85, 0.85, 0.82), PackedVector3Array([ac + Vector3(0.38, 0.3, -0.05), ac + Vector3(0.48, 0.3, -0.1),
		ac + Vector3(0.48, 0.9, -0.38), Vector3(2.28, 1.15, -3.2), Vector3(2.28, 1.15, -3.6)]), 0.03, 8)
	k.tube("polymer", Color(0.2, 0.2, 0.2), PackedVector3Array([ac + Vector3(-0.38, 0.02, 0.05), ac + Vector3(-0.5, -0.1, 0.12),
		ac + Vector3(-0.9, -0.11, 0.3)]), 0.008, 6)
	# a dish on a bracket at the parapet
	var d := Vector3(3.4, 1.08, -3.2)
	k.box("metal", Color(0.5, 0.5, 0.5), d + Vector3(0, 0.02, 0), Vector3(0.12, 0.04, 0.2))
	k.cyl("metal", Color(0.5, 0.5, 0.5), d, d + Vector3(0, 0.45, 0), 0.02, -1.0, 8)
	var dish_axis := Vector3(0.3, 0.45, 1.0).normalized()
	k.lathe("paint", Color(0.7, 0.7, 0.68), d + Vector3(0, 0.55, 0.04), dish_axis, PackedVector2Array([Vector2(0.0, 0.0),
		Vector2(0.15, 0.015), Vector2(0.3, 0.06), Vector2(0.3, 0.07), Vector2(0.15, 0.025), Vector2(0.0, 0.01)]), 20)
	var lnb := d + Vector3(0, 0.55, 0.04) + dish_axis * 0.38
	k.tube("metal", Color(0.4, 0.4, 0.4), PackedVector3Array([d + Vector3(0, 0.33, 0.06), lnb - dish_axis * 0.03]), 0.008, 6)
	k.cyl("polymer", Color(0.15, 0.15, 0.15), lnb - dish_axis * 0.05, lnb + dish_axis * 0.04, 0.025, 0.02, 10)
	# clothesline with three wet cloths
	for x: float in [-3.0, 2.7]:
		k.cyl("metal", Color(0.35, 0.36, 0.37), Vector3(x, 0, -2.5), Vector3(x, 1.95, -2.5), 0.022, -1.0, 8)
		k.cyl("metal", Color(0.35, 0.36, 0.37), Vector3(x - 0.2, 1.9, -2.5), Vector3(x + 0.2, 1.9, -2.5), 0.015, -1.0, 6)
	var line := PackedVector3Array()
	for i in 13:
		var f := float(i) / 12.0
		line.append(Vector3(lerpf(-3.0, 2.7, f), 1.9 - 0.16 * sin(PI * f), -2.5))
	k.tube("polymer", Color(0.5, 0.48, 0.4), line, 0.004, 4)
	# D-1474: real washing on the line, not three cloth tiles: a T-shirt pegged at the shoulders, a towel folded over
	# the line with its fringe, pyjama trousers pegged at the waist; each hangs a little turned, creased, its pegs on.
	var line_y := func(x: float) -> float: return 1.9 - 0.16 * sin(PI * (x + 3.0) / 5.7)
	var peg := func(at: Vector3) -> void:
		k.box("plastic_gloss", Color(0.7, 0.3, 0.6), at + Vector3(0, -0.01, 0.008), Vector3(0.012, 0.07, 0.01))
		k.box("plastic_gloss", Color(0.7, 0.3, 0.6), at + Vector3(0, -0.01, -0.008), Vector3(0.012, 0.07, 0.01))
		k.box("metal", Color(0.5, 0.5, 0.5), at + Vector3(0, -0.005, 0), Vector3(0.014, 0.012, 0.024))
	var tee := Color(0.45, 0.16, 0.14)
	var tx := -1.9
	var ty: float = line_y.call(tx)
	k.plate("cloth", tee, Vector3(tx, ty, -2.5), Vector3(cos(0.12), 0, sin(0.12)), Vector3.UP, PackedVector2Array([
		Vector2(-0.07, 0.0), Vector2(-0.2, -0.01), Vector2(-0.31, -0.1), Vector2(-0.26, -0.19), Vector2(-0.19, -0.14),
		Vector2(-0.2, -0.62), Vector2(0.2, -0.62), Vector2(0.19, -0.14), Vector2(0.26, -0.19), Vector2(0.31, -0.1),
		Vector2(0.2, -0.01), Vector2(0.07, 0.0), Vector2(0.0, -0.05)]), 0.006)
	k.tube("cloth", tee.darkened(0.15), PackedVector3Array([Vector3(tx - 0.07, ty, -2.497), Vector3(tx, ty - 0.05, -2.497),
		Vector3(tx + 0.07, ty, -2.497)]), 0.006, 5, false)                                     # neck rib
	for cx: float in [-0.08, 0.05, 0.12]:                                                       # damp creases
		k.box("cloth", tee.darkened(0.25), Vector3(tx + cx, ty - 0.38, -2.493), Vector3(0.006, 0.4, 0.002), Basis(Vector3.BACK, cx * 0.6))
	for px: float in [-0.17, 0.17]:
		peg.call(Vector3(tx + px, line_y.call(tx + px) + 0.01, -2.5))
	var towel := Color(0.18, 0.25, 0.4)
	var wx := 0.4
	var wy: float = line_y.call(wx)
	for side: float in [-1.0, 1.0]:                                                             # both halves over the line
		var hang := 0.42 if side > 0.0 else 0.36
		k.box("cloth", towel.darkened(0.05 if side > 0.0 else 0.15), Vector3(wx, wy - hang * 0.5, -2.5 + side * 0.012),
			Vector3(0.46, hang, 0.008), Basis(Vector3.RIGHT, side * 0.05))
		k.box("cloth", towel.lightened(0.25), Vector3(wx, wy - hang + 0.05, -2.5 + side * 0.018), Vector3(0.46, 0.025, 0.004))   # woven band
		for i in 14:                                                                             # fringe
			var fx := wx - 0.22 + i * 0.034
			k.box("cloth", towel.lightened(0.1), Vector3(fx, wy - hang - 0.02, -2.5 + side * 0.014), Vector3(0.006, 0.04, 0.003))
	k.cyl("cloth", towel, Vector3(wx - 0.23, wy + 0.004, -2.5), Vector3(wx + 0.23, wy + 0.004, -2.5), 0.014, -1.0, 8)       # the fold
	var pj := Color(0.55, 0.52, 0.42)
	var jx := 1.5
	var jy: float = line_y.call(jx)
	k.plate("cloth", pj, Vector3(jx, jy, -2.5), Vector3(cos(-0.08), 0, sin(-0.08)), Vector3.UP, PackedVector2Array([
		Vector2(-0.2, 0.0), Vector2(0.2, 0.0), Vector2(0.22, -0.82), Vector2(0.05, -0.82), Vector2(0.0, -0.28),
		Vector2(-0.05, -0.82), Vector2(-0.22, -0.82)]), 0.006)
	k.box("cloth", pj.darkened(0.12), Vector3(jx, jy - 0.03, -2.496), Vector3(0.4, 0.05, 0.004))                       # waistband
	for i in 6:                                                                                    # its stripes
		k.box("cloth", Color(0.3, 0.33, 0.42), Vector3(jx - 0.18 + i * 0.072, jy - 0.45, -2.4955), Vector3(0.008, 0.8, 0.002))
	k.tube("cloth", Color(0.85, 0.85, 0.8), PackedVector3Array([Vector3(jx - 0.02, jy - 0.04, -2.493), Vector3(jx - 0.03, jy - 0.16, -2.493),
		Vector3(jx - 0.01, jy - 0.22, -2.493)]), 0.003, 4, false)                                    # drawstring
	for px: float in [-0.16, 0.16]:
		peg.call(Vector3(jx + px, line_y.call(jx + px) + 0.01, -2.5))
	# the hut: slab overhang, door, frame
	k.box("raw", Color(0.36, 0.35, 0.33), Vector3(5.6, 2.84, -1.4), Vector3(2.8, 0.1, 0.7))
	k.box("raw", Color(0.2, 0.2, 0.2), Vector3(5.6, 2.785, -1.06), Vector3(2.8, 0.012, 0.012))
	k.box("paint", Color(0.16, 0.26, 0.22), Vector3(4.95, 1.0, -1.385), Vector3(0.88, 2.0, 0.04))
	for p: float in [0.55, 1.45]:
		k.box("paint", Color(0.13, 0.22, 0.18), Vector3(4.95, p, -1.36), Vector3(0.7, 0.7, 0.01))
	for sx: float in [-1.0, 1.0]:
		k.box("paint", Color(0.1, 0.1, 0.1), Vector3(4.95 + sx * 0.475, 1.02, -1.37), Vector3(0.07, 2.08, 0.06))
	k.box("paint", Color(0.1, 0.1, 0.1), Vector3(4.95, 2.07, -1.37), Vector3(1.02, 0.07, 0.06))
	k.cyl("metal_bright", Color(0.62, 0.52, 0.28), Vector3(5.3, 1.0, -1.365), Vector3(5.3, 1.0, -1.32), 0.012, -1.0, 8)
	k.box("metal_bright", Color(0.62, 0.52, 0.28), Vector3(5.24, 1.0, -1.315), Vector3(0.13, 0.018, 0.018))
	k.box("metal", Color(0.4, 0.4, 0.4), Vector3(5.3, 1.25, -1.36), Vector3(0.12, 0.05, 0.02))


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
