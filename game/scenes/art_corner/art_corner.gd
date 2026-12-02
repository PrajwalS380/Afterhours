extends Node3D
## G1 art test corner (D-43, realism half of the engine review). One ~60 m harbour street at night in the
## rain, built only from code and shader text, nothing downloaded:
##   wet asphalt with puddles and ripples, brick and plaster fronts with lit windows, concrete pavements,
##   sodium street lamps, neon signs (fictional names), a parked car, rubbish bags and stand-in people.
## It shows 4 camera shots at Low, Medium and High quality ("take a screenshot now"), measures FPS and
## ends with a Copy results table, like the look test.
## Headless check: godot --headless --path . res://game/scenes/art_corner/art_corner.tscn -- --quick

const Cmdline := preload("res://game/core/cmdline.gd")
const BuildInfo := preload("res://game/core/build_info.gd")
const LookTest := preload("res://game/scenes/look_test/look_test.gd")
const AsphaltShader := preload("res://game/art/shaders/wet_asphalt.gdshader")
const BrickShader := preload("res://game/art/shaders/brick.gdshader")
const ConcreteShader := preload("res://game/art/shaders/concrete.gdshader")

const HOLD := 3.0
## [camera position, look-at, name]
const SHOTS := [
	[Vector3(0.6, 1.65, 26.0), Vector3(-0.5, 2.2, -10.0), "Street at eye level: puddles, lamps, rain"],
	[Vector3(1.8, 1.6, 9.5), Vector3(-6.5, 2.6, -1.0), "Shop front, neon, person"],
	[Vector3(-1.6, 0.45, 13.0), Vector3(-1.2, 1.9, -6.0), "Low angle: reflections in the puddles"],
	[Vector3(-3.7, 1.55, -11.0), Vector3(-5.6, 1.2, -12.2), "Stand-in person close up"],
]

var quick := false
var results: Array[Dictionary] = []

var _cam: Camera3D
var _label: Label
var _out_dir := "user://art_corner"
var _shots := true
var _walkers: Array[StandInHuman] = []
var _probe: ReflectionProbe
var _grain: NoiseTexture2D


func _ready() -> void:
	EventBus.back_requested.connect(func() -> void:   # Android back: leave the test
		get_tree().change_scene_to_file.call_deferred("res://game/scenes/boot/boot.tscn"))
	var args := Cmdline.current()
	quick = args.has("quick")
	_shots = not quick or args.has("shots")
	if args.has("out"):
		_out_dir = str(args["out"])
	_grain = _noise(0.05, false)
	_environment()
	_street()
	_buildings()
	_lamps()
	_signs()
	_props()
	_people()
	_cam = Camera3D.new()
	_cam.fov = 70.0
	_cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_cam)
	_cam.current = true
	var follow := Node3D.new()
	_cam.add_child(follow)
	SceneFx.install(self, follow, null, [])
	_build_ui()
	DirAccess.make_dir_recursive_absolute(_out_dir)
	_run.call_deferred()


func _exit_tree() -> void:
	Graphics.force_tier(-1)


func _process(_dt: float) -> void:
	for w in _walkers:   # walk the length of the street, then start again at the far end
		if w.position.z < -29.0:
			w.position.z = 29.0
		elif w.position.z > 29.0:
			w.position.z = -29.0


# ---------------------------------------------------------------- the test run

func _run() -> void:
	var saved_cap := Engine.max_fps
	for t in [Graphics.Tier.LOW, Graphics.Tier.MEDIUM, Graphics.Tier.HIGH]:
		Graphics.force_tier(t)
		_probe.visible = bool(Graphics.profile().probes) or t == Graphics.Tier.MEDIUM
		Engine.max_fps = 0
		results.append(await _shoot_tier(t))
	Engine.max_fps = saved_cap
	Graphics.force_tier(-1)
	_finish()


func _shoot_tier(t: int) -> Dictionary:
	var frames := PackedFloat32Array()
	var draws := 0
	var name := Graphics.tier_name(t)
	for i in SHOTS.size():
		var s: Array = SHOTS[i]
		_cam.global_position = s[0]
		_cam.look_at(s[1])
		_label.text = UiKit.t("ART CORNER · %s · shot %d/%d: %s — take a screenshot now") % [name, i + 1, SHOTS.size(), s[2]]
		var held := 0.0
		while held < HOLD * (0.1 if quick else 1.0):
			await get_tree().process_frame
			held += get_process_delta_time()
			if held > 0.5 * (0.1 if quick else 1.0):
				frames.append(get_process_delta_time() * 1000.0)
				draws = maxi(draws, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
		if _shots:
			_label.visible = false
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(_out_dir.path_join("art_%s_%d.png" % [name.to_lower(), i + 1]))
			_label.visible = true
	return LookTest.summarize(t, frames, draws)


func report() -> String:
	var lines := PackedStringArray()
	lines.append("AFTERHOURS art corner · build %s · %s" % [BuildInfo.BUILD_NUMBER, Time.get_date_string_from_system()])
	lines.append("Phone: %s · %s" % [OS.get_model_name(), Graphics.detected_reason])
	for r in results:
		lines.append("%-6s  avg %5.1f FPS · 1%% low %5.1f · median %4.1f ms · %d draw calls" % [
			Graphics.tier_name(r.tier), r.avg_fps, r.low_fps, r.median_ms, r.draws])
	return "\n".join(lines)


func _finish() -> void:
	var text := report()
	print(text)
	print("ART CORNER DONE")
	if quick:
		get_tree().quit(0 if results.size() == 3 else 1)
		return
	_label.text = UiKit.t("ART CORNER · done — free look: the camera slowly circles the street")
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.04, 0.05, 0.09, 0.9)
	style.set_corner_radius_all(16)
	style.set_content_margin_all(18)
	panel.add_theme_stylebox_override("panel", style)
	panel.position = Vector2(24, 60)
	var box := VBoxContainer.new()
	panel.add_child(box)
	var body := Label.new()
	body.text = text
	body.add_theme_font_size_override("font_size", 16)
	box.add_child(body)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	box.add_child(row)
	var copy := Button.new()
	copy.text = UiKit.t("Copy results")
	copy.custom_minimum_size = Vector2(220, 64)
	copy.pressed.connect(func() -> void:
		DisplayServer.clipboard_set(text)
		copy.text = UiKit.t("Copied ✓"))
	row.add_child(copy)
	var back := Button.new()
	back.text = UiKit.t("Back to menu")
	back.custom_minimum_size = Vector2(220, 64)
	back.pressed.connect(func() -> void: get_tree().change_scene_to_file.call_deferred("res://game/scenes/boot/boot.tscn"))
	row.add_child(back)
	_label.get_parent().add_child(panel)
	var t := 0.0
	while is_inside_tree():
		await get_tree().process_frame
		t += get_process_delta_time() * 0.08
		_cam.global_position = Vector3(sin(t) * 3.0, 2.0 + sin(t * 0.7) * 0.6, cos(t) * 20.0)
		_cam.look_at(Vector3(0, 1.8, cos(t) * 20.0 - 12.0))


# ---------------------------------------------------------------- building the street (north = -Z)

func _environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("04060c")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("3a4668")
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.1
	env.glow_enabled = true
	env.glow_intensity = 0.7
	env.glow_bloom = 0.05
	env.glow_hdr_threshold = 1.0
	env.fog_enabled = true
	env.fog_light_color = Color("121829")
	env.fog_density = 0.018
	env.fog_sky_affect = 0.4
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var moon := DirectionalLight3D.new()
	moon.light_color = Color("8ea4ff")
	moon.light_energy = 0.12
	moon.rotation_degrees = Vector3(-35, 140, 0)
	add_child(moon)
	_probe = ReflectionProbe.new()   # wet-surface reflections (Medium/High)
	_probe.size = Vector3(16, 16, 64)
	_probe.position = Vector3(0, 6, 0)
	_probe.origin_offset = Vector3(0, -4.4, 0)   # capture from eye height
	_probe.box_projection = true
	_probe.update_mode = ReflectionProbe.UPDATE_ONCE
	_probe.ambient_mode = ReflectionProbe.AMBIENT_DISABLED
	add_child(_probe)


func _street() -> void:
	var asphalt := ShaderMaterial.new()
	asphalt.shader = AsphaltShader
	asphalt.set_shader_parameter("puddle_noise", _noise(0.02, false))
	asphalt.set_shader_parameter("grain_noise", _grain)
	asphalt.set_shader_parameter("ripple_normal", _noise(0.12, true))
	_box(Vector3(0, -0.05, 0), Vector3(8.2, 0.1, 64), asphalt)
	var concrete := ShaderMaterial.new()
	concrete.shader = ConcreteShader
	concrete.set_shader_parameter("grain_noise", _grain)
	for side in [-1.0, 1.0]:
		_box(Vector3(side * 5.55, 0.075, 0), Vector3(2.9, 0.15, 64), concrete)            # pavement
		_box(Vector3(side * 4.15, 0.075, 0), Vector3(0.22, 0.17, 64), _std(Color("6c6c6e"), 0.5))   # kerb
	# Road markings: worn white dashes down the middle.
	var paint := _std(Color("b9b6aa"), 0.45)
	for z in range(-30, 31, 6):
		_box(Vector3(0, 0.003, z), Vector3(0.14, 0.006, 3.0), paint)


func _buildings() -> void:
	# West side: three brick buildings of different heights and colours; east side: plaster and brick.
	_building(-1.0, -32.0, -12.0, 13.0, Color("5c2418"))
	_building(-1.0, -12.0, 10.0, 10.0, Color("4a2a20"))
	_building(-1.0, 10.0, 32.0, 16.0, Color("613022"))
	_building(1.0, -32.0, -4.0, 12.0, Color("5a5a5c"), 0.2)
	_building(1.0, -4.0, 32.0, 14.0, Color("57302a"))


func _building(side: float, z0: float, z1: float, height: float, color: Color, lit := 0.32) -> void:
	var m := ShaderMaterial.new()
	m.shader = BrickShader
	m.set_shader_parameter("grain_noise", _grain)
	m.set_shader_parameter("brick_color", color)
	m.set_shader_parameter("lit_chance", lit)
	m.set_shader_parameter("top", height - 1.0)
	m.set_shader_parameter("lit_energy", 0.35)
	var depth := 10.0
	_box(Vector3(side * (7.0 + depth * 0.5), height * 0.5, (z0 + z1) * 0.5), Vector3(depth, height, z1 - z0 - 0.3), m)
	# Ground floor shop: lit glass front, dark frame, awning.
	var mid := (z0 + z1) * 0.5
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color("05060a")
	glass.roughness = 0.08
	glass.metallic = 0.0
	glass.metallic_specular = 0.25
	glass.emission_enabled = true
	glass.emission = Color("ffcf9a") if lit > 0.25 else Color("9adcff")
	glass.emission_energy_multiplier = 0.09
	_box(Vector3(side * 6.97, 1.55, mid), Vector3(0.06, 2.3, minf(6.0, z1 - z0 - 4.0)), glass)
	_box(Vector3(side * 6.95, 2.85, mid), Vector3(0.1, 0.25, minf(6.4, z1 - z0 - 3.6)), _std(Color("1a1a1c"), 0.4))
	var awning := _std(Color("2b1418") if side < 0 else Color("14262b"), 0.3)
	var aw := _box(Vector3(side * 6.4, 3.25, mid), Vector3(1.3, 0.06, minf(6.6, z1 - z0 - 3.4)), awning)
	aw.rotation.z = side * 0.18


func _lamps() -> void:
	var metal := _std(Color("2a2c30"), 0.35, 0.8)
	var bulb := StandardMaterial3D.new()
	bulb.albedo_color = Color("ffd7a0")
	bulb.emission_enabled = true
	bulb.emission = Color("ffb46b")
	bulb.emission_energy_multiplier = 6.0
	for z in [-22.0, -4.0, 14.0]:
		for side in [1.0, -1.0]:
			var x: float = side * 4.6
			var zz: float = z + (0.0 if side > 0 else 9.0)
			_cylinder(Vector3(x, 3.0, zz), 0.07, 6.0, metal)
			_box(Vector3(x - side * 0.7, 5.95, zz), Vector3(1.5, 0.08, 0.1), metal)
			_box(Vector3(x - side * 1.35, 5.85, zz), Vector3(0.45, 0.12, 0.25), bulb)
			var l := SpotLight3D.new()
			l.light_color = Color("ffb46b")
			l.light_energy = 7.0
			l.spot_range = 14.0
			l.spot_angle = 58.0
			l.spot_attenuation = 0.9
			l.position = Vector3(x - side * 1.35, 5.75, zz)
			l.rotation_degrees = Vector3(-90, 0, 0)
			l.shadow_enabled = true
			add_child(l)


## Neon signs with fictional names (no real brands).
func _signs() -> void:
	_neon("KOI 24/7", Vector3(-6.85, 3.9, 1.0), Color("ff3d7f"), -1.0)
	_neon("LAST ORDERS", Vector3(-6.85, 3.9, 21.0), Color("3dd6ff"), -1.0)
	_neon("PHARMACY +", Vector3(6.85, 3.8, 14.0), Color("5dff9a"), 1.0)
	_neon("NIGHT NOODLES", Vector3(6.85, 3.9, -18.0), Color("ffb03d"), 1.0)


func _neon(text: String, pos: Vector3, color: Color, side: float) -> void:
	var label := Label3D.new()
	label.text = text
	label.font_size = 96
	label.outline_size = 0
	label.pixel_size = 0.006
	label.modulate = color * 2.2   # brighter than white → picked up by glow
	label.shaded = false
	label.double_sided = false
	label.position = pos
	label.rotation.y = -side * PI * 0.5
	add_child(label)
	var tube := StandardMaterial3D.new()
	tube.albedo_color = color
	tube.emission_enabled = true
	tube.emission = color
	tube.emission_energy_multiplier = 3.5
	_box(pos + Vector3(side * 0.03, -0.42, 0), Vector3(0.04, 0.04, text.length() * 0.42), tube)
	var spill := OmniLight3D.new()
	spill.light_color = color
	spill.light_energy = 2.2
	spill.omni_range = 7.0
	spill.position = pos + Vector3(-side * 1.2, -0.8, 0)
	add_child(spill)


func _props() -> void:
	# A parked hatchback (fictional "Ravo"), deep red paint with clear coat.
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color("5a0f14")
	paint.metallic = 0.6
	paint.roughness = 0.28
	paint.clearcoat_enabled = true
	paint.clearcoat = 1.0
	paint.clearcoat_roughness = 0.05
	var glass := _std(Color("06080c"), 0.02, 0.5)
	var tyre := _std(Color("0c0c0d"), 0.7)
	var car := Node3D.new()
	car.position = Vector3(2.7, 0, 4.0)
	add_child(car)
	_box(Vector3(0, 0.62, 0), Vector3(1.75, 0.62, 4.1), paint, car)
	_box(Vector3(0, 1.17, 0.35), Vector3(1.55, 0.5, 2.3), glass, car)
	_box(Vector3(0, 1.43, 0.35), Vector3(1.5, 0.05, 2.1), paint, car)
	var tail := StandardMaterial3D.new()
	tail.albedo_color = Color("400000")
	tail.emission_enabled = true
	tail.emission = Color("ff1010")
	tail.emission_energy_multiplier = 0.8
	for x in [-0.65, 0.65]:
		_box(Vector3(x, 0.8, 2.06), Vector3(0.35, 0.12, 0.03), tail, car)
		for z in [-1.35, 1.35]:
			var w := _cylinder(Vector3(x * 1.32, 0.33, z), 0.33, 0.24, tyre, car)
			w.rotation.z = PI * 0.5
	# Rubbish bags and a bollard row.
	var bag := _std(Color("0a0a0b"), 0.15)
	for p in [Vector3(-6.6, 0.4, -9.0), Vector3(-6.3, 0.35, -8.3), Vector3(6.5, 0.4, 2.0)]:
		var mi := MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radius = 0.38
		s.height = 0.66
		mi.mesh = s
		mi.material_override = bag
		mi.position = p
		add_child(mi)
	for z in range(-8, 9, 4):
		_cylinder(Vector3(-4.4, 0.55, z * 1.0), 0.09, 0.8, _std(Color("1c1c1e"), 0.4, 0.6))


func _people() -> void:
	var a := StandInHuman.new()
	a.walking = true
	a.position = Vector3(-5.2, 0.15, 18.0)
	add_child(a)
	_walkers.append(a)
	var b := StandInHuman.new()
	b.walking = true
	b.jacket = Color("3a2a1f")
	b.accent = Color("3dd6ff")
	b.skin = Color("7a5238")
	b.position = Vector3(5.8, 0.15, -14.0)
	b.rotation.y = PI
	add_child(b)
	_walkers.append(b)
	var c := StandInHuman.new()   # waiting under the KOI sign
	c.jacket = Color("2a1730")
	c.accent = Color("ffb03d")
	c.skin = Color("b98866")
	c.position = Vector3(-5.6, 0.15, -12.2)
	c.rotation.y = -PI * 0.5
	add_child(c)
	var d := StandInHuman.new()
	d.jacket = Color("111a24")
	d.position = Vector3(-6.1, 0.15, 2.6)
	d.rotation.y = -PI * 0.35
	add_child(d)


# ---------------------------------------------------------------- helpers

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	_label = Label.new()
	_label.position = Vector2(24, 16)
	_label.add_theme_font_size_override("font_size", 22)
	_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	_label.add_theme_constant_override("outline_size", 6)
	layer.add_child(_label)
	layer.add_child(PerfOverlay.new())


func _noise(freq: float, normal: bool) -> NoiseTexture2D:
	var n := FastNoiseLite.new()
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = freq
	n.fractal_octaves = 4
	var t := NoiseTexture2D.new()
	t.width = 256
	t.height = 256
	t.seamless = true
	t.noise = n
	t.as_normal_map = normal
	t.bump_strength = 6.0
	t.generate_mipmaps = true
	return t


func _std(c: Color, rough: float, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	return m


func _box(pos: Vector3, size: Vector3, m: Material, parent: Node3D = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.material_override = m
	mi.position = pos
	(parent if parent else self).add_child(mi)
	return mi


func _cylinder(pos: Vector3, r: float, h: float, m: Material, parent: Node3D = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = h
	c.radial_segments = 16
	mi.mesh = c
	mi.material_override = m
	mi.position = pos
	(parent if parent else self).add_child(mi)
	return mi
