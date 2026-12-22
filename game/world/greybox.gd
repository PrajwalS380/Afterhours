class_name Greybox
extends RefCounted
## Helpers to build greybox levels from code (simple boxes + a few lights). Phone-friendly:
## a level is a list of boxes you can read and edit as text. Real art replaces these later (GFX-002).
## Realism pass (LC-002, D-1055): on Medium/High the same boxes get procedural, world-space materials — wet roads
## that mirror the lamps, brick and render with lit windows, corrugated containers with rust, stained concrete — and
## the intro's night sky, fog and glow. Low keeps plain colours (AC1); servers and headless runs never build shaders.

const CORRUGATED := preload("res://game/art/shaders/corrugated.gdshader")
const WALL_CONCRETE := preload("res://game/art/shaders/wall_concrete.gdshader")
const WATER := preload("res://game/art/shaders/harbour_water.gdshader")

var root: Node3D
var realistic := false                ## procedural materials + night sky (see above)
var sea_dir := Vector2.ZERO           ## where the sea is (x, z): less city glow in the sky that way (D-1271)
var _materials := {}


func _init(parent: Node3D) -> void:
	root = parent
	realistic = use_realism()


## Medium/High tier on a real screen. Servers, tests and Low phones get the plain look.
static var force_realism := false   ## the impostor bake tool builds the realistic map without a screen


static func use_realism() -> bool:
	if force_realism:
		return true
	if DisplayServer.get_name() == "headless":
		return false
	var g: Node = Engine.get_main_loop().root.get_node_or_null("/root/Graphics") if Engine.get_main_loop() else null
	return g == null or int(g.get("tier")) != 0


func box(node_name: String, pos: Vector3, size: Vector3, material: String, rot_deg := Vector3.ZERO) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = node_name
	body.position = pos
	body.rotation_degrees = rot_deg
	body.collision_layer = 1
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = size
	shape.shape = b
	shape.set_meta("mat", material)   # what a bullet strikes here (D-1270)
	body.add_child(shape)
	var mesh := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mesh.mesh = bm
	mesh.material_override = material_for(material)
	body.add_child(mesh)
	root.add_child(body)
	return body


func light(pos: Vector3, color: Color, energy := 2.0, light_range := 9.0) -> void:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = color
	l.light_energy = energy
	l.omni_range = light_range
	root.add_child(l)


## Night sky, moonlight, ambient fill and a little fog — readable but moody.
func night_environment() -> void:
	if realistic:
		_real_night()
		return
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("070912")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("5b6b94")
	env.ambient_light_energy = 1.6
	env.fog_enabled = true
	env.fog_light_color = Color("141a2b")
	env.fog_density = 0.008
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	root.add_child(world_env)
	var moon := DirectionalLight3D.new()
	moon.light_color = Color("9fb4ff")
	moon.light_energy = 0.55
	moon.shadow_enabled = true
	moon.rotation_degrees = Vector3(-50.0, 30.0, 0.0)
	root.add_child(moon)


## D-1359: the night's ambient floor in every realistic match map (it was 2.8; open yards away from lamps measured a
## median of 5/255 on screen). Raised so shadows hold detail; exposure is unchanged, so lamp pools keep their contrast.
const NIGHT_AMBIENT := 3.6


## The intro's rainy night (NightKit): cloud sky lit orange by the city, AgX tone mapping, glow on neon and lamps,
## humid fog (volumetric on High), screen-space reflections on wet ground where the tier allows.
func _real_night() -> void:
	var g: Node = root.get_node_or_null("/root/Graphics") if root.is_inside_tree() else null
	var env := NightKit.environment("steady rain", g.call("profile") if g else {})
	env.ambient_light_energy = NIGHT_AMBIENT   # gameplay: people must read against walls in every sector (GFX-002)
	env.tonemap_exposure = 1.7
	# D-1551: no contrast boost here. It turns about mid grey, so it took some 8/255 off every dark pixel: the road, dark
	# trousers and anything out of the lamps' reach clipped to pure black whatever light fell on them.
	env.adjustment_contrast = 1.0
	if env.sky and env.sky.sky_material is ShaderMaterial:
		(env.sky.sky_material as ShaderMaterial).set_shader_parameter("sea_dir", sea_dir)
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	root.add_child(world_env)
	var moon := DirectionalLight3D.new()
	moon.light_color = Color("8fa3e8")
	moon.light_energy = 0.35
	moon.shadow_enabled = true
	moon.rotation_degrees = Vector3(-50.0, 30.0, 0.0)
	root.add_child(moon)
	var feeder := RoadLights.new()
	feeder.roads = [material_for("road"), material_for("floor")]
	root.add_child(feeder)


func material_for(kind: String) -> Material:
	if _materials.has(kind):
		return _materials[kind]
	if realistic:
		var real := _real_material(kind)
		if real:
			_materials[kind] = real
			return real
	var m := StandardMaterial3D.new()
	match kind:
		"floor": m.albedo_color = Color("4a505e"); m.roughness = 0.22; m.metallic = 0.15   # rain-wet sheen (GFX-002)
		"wall": m.albedo_color = Color("5c6476")
		"crate": m.albedo_color = Color("8a7253")
		"container_red": m.albedo_color = Color("8c3b35")
		"container_blue": m.albedo_color = Color("2f4f7a")
		"container_green": m.albedo_color = Color("3d6b4f")
		"neon_cyan", "neon_pink":
			var c := Color("3de0ff") if kind == "neon_cyan" else Color("ff3d7f")
			m.albedo_color = c
			m.emission_enabled = true
			m.emission = c
			m.emission_energy_multiplier = 2.0
		"warehouse": m.albedo_color = Color("5a5248")
		"station": m.albedo_color = Color("6a6f7a")
		"tower": m.albedo_color = Color("545b6b")
		"curtain_glass", "curtain_far": m.albedo_color = Color("22303a"); m.roughness = 0.1
		"club": m.albedo_color = Color("2a2236")
		"shop_a": m.albedo_color = Color("5f7a74")   # shop-house rows: faded teal paint (D-1280)
		"shop_b": m.albedo_color = Color("8a7650")   # and old ochre
		"market_hall": m.albedo_color = Color("6b6457")
		"road": m.albedo_color = Color("26292f"); m.roughness = 0.12; m.metallic = 0.25
		"water": m.albedo_color = Color("0a1424"); m.roughness = 0.05; m.metallic = 0.3
		"rail": m.albedo_color = Color("3a3a3a")
		"train": m.albedo_color = Color("9aa3b5"); m.emission_enabled = true; m.emission = Color("3de0ff"); m.emission_energy_multiplier = 0.3
		"car": m.albedo_color = Color("3b4252")
		"stall": m.albedo_color = Color("7a5a3a")
		"awning": m.albedo_color = Color("8c3b35")
		"crane": m.albedo_color = Color("b8862b")
		"pier": m.albedo_color = Color("5e4a36")
		"boat": m.albedo_color = Color("d8dde6")
		"safe": m.albedo_color = Color("2b2f36"); m.metallic = 0.6
		"shop_floor": m.albedo_color = Color("6d6e6e")
		"tile": m.albedo_color = Color("8c8a84"); m.roughness = 0.3            # indoor floors: polished, dry (DR-055)
		"wet_tile": m.albedo_color = Color("5f6461"); m.roughness = 0.2
		"pavement": m.albedo_color = Color("5c5b57"); m.roughness = 0.3        # footway slabs round buildings (D-1508)
		"plaster": m.albedo_color = Color("8f8a80")                            # indoor painted walls
		"fort_stone": m.albedo_color = Color("8a7f6c"); m.roughness = 0.9       # the old Fort (DR-021)
		"timber": m.albedo_color = Color("4a3526"); m.roughness = 0.8
		"iron": m.albedo_color = Color("2e2f33"); m.metallic = 0.7; m.roughness = 0.45
		"sandbag": m.albedo_color = Color("7d7258"); m.roughness = 1.0
		"earth": m.albedo_color = Color("3a3128"); m.roughness = 0.85
		"flagstone": m.albedo_color = Color("5e574c"); m.roughness = 0.6
		"fight_mat": m.albedo_color = Color("2a3646"); m.roughness = 0.95      # the cage's navy canvas (DR-019)
		"rope": m.albedo_color = Color("b9a27a"); m.roughness = 1.0
		"prison_paint": m.albedo_color = Color("5f6f5f"); m.roughness = 0.55   # institutional green gloss (DR-061)
		_: m.albedo_color = Color("777777")
	_materials[kind] = m
	return m


## Procedural stand-ins for the photoscans (no downloads: everything is maths + noise, so the APK stays small).
## null → the plain material (neon, glass-like and moving things keep theirs).
func _real_material(kind: String) -> Material:
	match kind:
		"road":
			var road := NightKit.wet_road(0.56)   # D-1551: about a third of the street under puddles (it was two thirds)
			road.set_shader_parameter("base_color", Color(0.15, 0.15, 0.155))   # D-1551: worn city tarmac, darkened by the wet in its shader
			return road
		"floor":   # yards and plazas: older, lighter tarmac with more standing water than the roads
			var yard := NightKit.wet_road(0.61)   # L-518: fewer, larger-spaced puddles than the road
			yard.set_shader_parameter("base_color", Color(0.18, 0.177, 0.172))
			return yard
		"water":   # wind waves, Fresnel sky glow and lamp glints (D-1490)
			var sea := ShaderMaterial.new()
			sea.shader = WATER
			sea.set_shader_parameter("wave_noise", NightKit.noise(0.02, 256))
			return sea
		"wall": return _concrete(Color("6d6e6c"), 0.7)
		"station": return _concrete(Color("7a7b7d"), 0.5)
		"tower":
			var t := NightKit.brick(Color("4a4f5a"), 0.38)
			t.set_shader_parameter("brick_size", Vector2(0.6, 0.3))   # grey block, not red brick
			return t
		"curtain_glass", "curtain_far":   # D-1579: office towers (the far ones have more lights on)
			var cg := ShaderMaterial.new()
			cg.shader = preload("res://game/art/shaders/curtain_glass.gdshader")
			cg.set_shader_parameter("cloud_noise", NightKit.noise(0.02, 256))
			cg.set_shader_parameter("lit_share", 0.34 if kind == "curtain_glass" else 0.42)
			return cg
		"warehouse": return NightKit.brick(Color("6b3324"), 0.12)
		"club": return NightKit.brick(Color("3a2638"), 0.25)
		"market_hall": return NightKit.plaster(Color("7d6f55"), 0.0, 0.45, 1.0)
		"shop_a", "shop_b":   # shop-house rows (D-1280): teal distemper or ochre lime wash, a little peeled
			var paint := NightKit.plaster(Color("6e9089") if kind == "shop_a" else Color("a08a5c"), 0.0, 0.25, 1.0)
			paint.set_shader_parameter("room_h", 99.0)   # outside: no ceiling stain band on the upper floors
			return paint
		"container_red": return _metal(Color("a4553a"), 0.4)
		"container_blue": return _metal(Color("3f648c"), 0.3)
		"container_green": return _metal(Color("3f807a"), 0.32)
		"crane": return _metal(Color("b8862b"), 0.6)
		"wet_tile":   # the fish hall (D-1491): small grey tiles, hosed down, water standing in the low spots
			var wt := _concrete(Color("5f6461"), 0.15)
			wt.set_shader_parameter("panel", Vector2(0.3, 0.3))
			wt.set_shader_parameter("puddle_rough", 0.22)   # under a roof: no sky to mirror (it showed as red specks)
			wt.set_shader_parameter("puddle_metal", 0.0)
			return wt
		"pavement":   # D-1508: the footway round a building, 60 cm concrete slabs, wet, a little lighter than the tarmac
			var pv := _concrete(Color("605d55"), 0.5)
			pv.set_shader_parameter("panel", Vector2(0.6, 0.6))
			return pv
		"plaza":   # D-1572: Market Square's worn basalt and sandstone flags, wet
			var pz := _concrete(Color("7a7263"), 0.35)
			pz.set_shader_parameter("panel", Vector2(1.1, 0.75))
			return pz
		"tile":   # indoor floors (heist interiors, DR-055): big polished tiles, dry, a little grime in the joints
			var tile := _concrete(Color("8b8880"), 0.12)
			tile.set_shader_parameter("panel", Vector2(1.2, 1.2))
			tile.set_shader_parameter("puddles", 0.0)
			return tile
		"plaster": return NightKit.plaster(Color("b4ad9e"), 0.0, 0.08)
		"fort_stone":   # weathered sandstone blocks, no windows (DR-021)
			var st := NightKit.brick(Color("75695a"), 0.0, false)
			st.set_shader_parameter("brick_size", Vector2(0.9, 0.45))
			return st
		"earth":   # the Fort's hill: packed mud with a few puddles, not a lake
			var mud := NightKit.wet_road(0.22)
			mud.set_shader_parameter("base_color", Color(0.085, 0.07, 0.055))
			return mud
		"flagstone":   # worn courtyard flags
			var fl := _concrete(Color("3b362f"), 0.3)
			fl.set_shader_parameter("panel", Vector2(0.9, 0.6))
			return fl
		"fight_mat":   # navy canvas over boards (DR-019): big seams, scuffs where feet go (never red: no gore)
			var fm := _concrete(Color("1f2a38"), 0.25)
			fm.set_shader_parameter("panel", Vector2(1.8, 1.8))
			fm.set_shader_parameter("puddles", 0.0)
			return fm
		"shop_floor":   # sealed concrete indoors (garage, workshop, warehouse, D-1584): worn, never wet
			var sf := _concrete(Color("6d6e6e"), 0.35)
			sf.set_shader_parameter("puddles", 0.0)
			return sf
		"prison_paint":   # gloss green paint to shoulder height, chipped, scuffed where shoulders lean (DR-061)
			var pp := NightKit.plaster(Color("5d6d5c"), 0.0, 0.18)
			return pp
		"pier":
			var pier := _concrete(Color("5a4a3c"), 0.5)
			pier.set_shader_parameter("panel", Vector2(0.25, 3.0))   # deck boards
			return pier
	return null


func _concrete(color: Color, grime: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = WALL_CONCRETE
	m.set_shader_parameter("base_color", color)
	m.set_shader_parameter("grime", grime)
	m.set_shader_parameter("grain_noise", NightKit.noise(0.1, 256))
	return m


func _metal(color: Color, rust: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = CORRUGATED
	m.set_shader_parameter("paint", color)
	m.set_shader_parameter("rust_amount", rust)
	m.set_shader_parameter("grain_noise", NightKit.noise(0.1, 256))
	return m
