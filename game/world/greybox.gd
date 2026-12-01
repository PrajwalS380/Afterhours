class_name Greybox
extends RefCounted
## Helpers to build greybox levels from code (simple boxes + a few lights). Phone-friendly:
## a level is a list of boxes you can read and edit as text. Real art replaces these later (GFX-002).

var root: Node3D
var _materials := {}


func _init(parent: Node3D) -> void:
	root = parent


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


func material_for(kind: String) -> StandardMaterial3D:
	if _materials.has(kind):
		return _materials[kind]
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
		"club": m.albedo_color = Color("2a2236")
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
		_: m.albedo_color = Color("777777")
	_materials[kind] = m
	return m
