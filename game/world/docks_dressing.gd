class_name DocksDressing
extends RefCounted
## Realism pass, Docks (D-1055 follow-up): the match map's Docks get the photoscanned CC0 materials and models that
## the Docks hero block (game/scenes/hero_docks/) proved out. Looks only:
##   • Medium/High on a real screen (Greybox.realistic). Low, servers, tests and sims keep the plain look.
##   • Nothing here collides or changes the nav mesh: phones and the game server must agree on every wall, so all
##     added models stand against walls, on the sea-wall edge or on top of existing boxes, never in open play space.
##   • Budget (GFX-005): a few dozen extra draw calls on top of the Docks' 250 (Medium) / 308 (High); CI's draw-call check runs.
## Assets: game/art/third_party/polyhaven (CC0, see each LICENSE.txt). A missing file is skipped, never an error.

const PH := "res://game/art/third_party/polyhaven/"
const SURFACE := preload("res://game/art/shaders/kalapur_surface.gdshader")
const SODIUM := Color(1.0, 0.56, 0.24)
const GROUND_TILES := 4                  ## the ground overlay in 4×4 pieces: each piece is lit by its nearby lamps
## Container-style paints for the cargo boxes (as in the hero block): oxide red, navy, teal, mustard, grey.
const PAINTS := [Color("8c3b2e"), Color("27384f"), Color("2f5f5c"), Color("8a6a24"), Color("55585c")]

var _noise: Texture2D
var _rng := RandomNumberGenerator.new()


## Per-sector materials for the Docks' boxes. Call before GreyboxBatch.finish().
static func materials(batch: GreyboxBatch) -> void:
	var d := DocksDressing.new()
	d._rng.seed = 317
	var put := func(kind: String, m: Material) -> void:
		if m:
			batch.set_chunk_material("docks", kind, m)
	# The warehouse keeps its procedural brick: it draws the windows (and the lit ones) on the facade, which the
	# photoscan can't. Checked in before/after shots (2026-12-08).
	put.call("wall", d.surface("concrete_wall_008", 0.3, {"wetness": 0.6, "porosity": 0.7}))
	put.call("pier", d.surface("cracked_concrete", 0.3, {"wetness": 0.9, "puddles": 0.45}))
	put.call("crate", d.surface("container_side", 0.4, {"wetness": 0.7, "metal": 0.6,
		"tint": PAINTS[d._rng.randi() % PAINTS.size()], "tint_amount": 0.8}))


## Adds the ground overlay, props and lights. `c` is the Docks' centre, `pier` the pier's base.
static func dress(map: Node3D, c: Vector3, pier: Vector3, water_z: float) -> Node3D:
	var d := DocksDressing.new()
	d._rng.seed = 317
	var root := Node3D.new()
	root.name = "DocksDressing"
	map.add_child(root)
	d._props(root, c, pier, water_z)
	d._lights(root, c, pier)
	return root


func surface(id: String, uv_scale: float, opts: Dictionary = {}) -> ShaderMaterial:
	var alb := _tex(id, "diff")
	if alb == null:
		return null
	var m := ShaderMaterial.new()
	m.shader = SURFACE
	m.set_shader_parameter("albedo_tex", alb)
	for pair in [["nor_gl", "normal_tex"], ["rough", "rough_tex"], ["ao", "ao_tex"]]:
		var t := _tex(id, pair[0])
		if t:
			m.set_shader_parameter(pair[1], t)
	if _noise == null:
		_noise = NightKit.noise(0.02, 256)
	m.set_shader_parameter("puddle_noise", _noise)
	m.set_shader_parameter("uv_scale", uv_scale)
	m.set_shader_parameter("wetness", opts.get("wetness", 0.8))
	m.set_shader_parameter("porosity", opts.get("porosity", 0.5))
	m.set_shader_parameter("puddles", opts.get("puddles", 0.0))
	m.set_shader_parameter("metal", opts.get("metal", 0.0))
	m.set_shader_parameter("brightness", opts.get("brightness", 1.0))
	if opts.has("tint"):
		m.set_shader_parameter("tint", opts.tint)
		m.set_shader_parameter("tint_amount", opts.get("tint_amount", 0.8))
	m.set_shader_parameter("uv_offset", Vector2(_rng.randf() * 10.0, _rng.randf() * 10.0))
	return m


func _tex(id: String, kind: String) -> Texture2D:
	var p := PH + "textures/%s/%s_%s.jpg" % [id, id, kind]
	return load(p) if ResourceLoader.exists(p) else null


## Not used: the procedural wet road mirrors the sodium lamps, which reads more like a rainy night than the
## photoscan asphalt (checked in before/after shots, 2026-12-08). Kept for a later pass with screen reflections.
## Old wet asphalt with standing water over the whole Docks yard, just above the plain ground (no collision).
func _ground(root: Node3D, c: Vector3, water_z: float) -> void:
	var mat := surface("asphalt_02", 0.25, {"wetness": 0.95, "puddles": 0.6, "porosity": 0.35})
	if mat == null:
		return
	var x0 := c.x - HarbourMap.SECTOR * 0.5
	var z0 := c.z - HarbourMap.SECTOR * 0.5
	var w := HarbourMap.SECTOR / GROUND_TILES
	var depth := (water_z - z0) / GROUND_TILES
	for ix in GROUND_TILES:
		for iz in GROUND_TILES:
			var mi := MeshInstance3D.new()
			var pm := PlaneMesh.new()
			pm.size = Vector2(w, depth)
			mi.mesh = pm
			mi.material_override = mat
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.position = Vector3(x0 + w * (ix + 0.5), 0.015, z0 + depth * (iz + 0.5))
			mi.name = "ground_%d_%d" % [ix, iz]
			root.add_child(mi)


## Props against the warehouse walls and along the sea wall (never in open space; see the header).
func _props(root: Node3D, c: Vector3, pier: Vector3, water_z: float) -> void:
	var wh := c + Vector3(-45, 0, -40)          # the warehouse (30 × 16) — its south face looks onto the yard
	var south := wh.z + 8.0 + 0.6
	var along: Array = [["barrel_03", -12.0], ["barrel_03", -11.1], ["propane_tank", -9.5], ["trashbag", 4.0],
		["trashbag", 4.8], ["plastic_crate_01", 9.0], ["old_tyre", 11.5], ["metal_trash_can", 13.0]]
	for a in along:
		_model(root, a[0], Vector3(wh.x + a[1], 0, south), _rng.randf_range(-0.6, 0.6))
	_model(root, "utility_box_01", Vector3(wh.x - 15.6, 0, wh.z + 3.0), PI * 0.5)
	# The sea wall: barriers and a parked hand truck along the quay edge, both sides of the pier.
	var quay := water_z - 1.2
	for x in [-60.0, -42.0, -24.0, 52.0, 70.0]:
		_model(root, "concrete_road_barrier", Vector3(c.x + x, 0, quay), _rng.randf_range(-0.1, 0.1))
	_model(root, "hand_truck", Vector3(pier.x - 5.4, 0, quay - 0.6), 0.4)
	_model(root, "wooden_crate_02", Vector3(pier.x + 5.6, 0, quay - 0.4), 0.2)


## A tall sodium pole at the pier with a glowing head. No new dynamic lights: the phone lights each 100 m ground
## piece with at most 8 lamps, and any extra light (even one set to skip the ground) pushed existing street lamps out
## of the yard, so their reflections vanished (measured in before/after shots, 2026-12-08). The LED flood-light tower
## (60 meshes) was dropped for the same draw-call reason.
func _lights(root: Node3D, c: Vector3, pier: Vector3) -> void:
	var p := Vector3(pier.x - 6.5, 0, pier.z - 16)
	if _model(root, "street_lamp_01", p, PI * 0.5, 2.3) == null:
		return
	var bulb := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.5, 0.06, 0.35)
	bulb.mesh = bm
	var glow := StandardMaterial3D.new()
	glow.albedo_color = SODIUM
	glow.emission_enabled = true
	glow.emission = SODIUM
	glow.emission_energy_multiplier = 14.0
	bulb.material_override = glow
	bulb.position = p + Vector3(0.35, 3.78 * 2.3 - 0.35 + 0.12, 0)
	bulb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(bulb)
	_light_pool(root, p + Vector3(0.35, 0, 0), Vector3(9, 9.5, 9), 1.6)   # the pier pole's own pool (hand truck, crate)
	# Two wall lamps over the props on the warehouse's south face, each with its pool.
	var wh := c + Vector3(-45, 0, -40)
	for x in [-10.5, 8.5]:
		var at := Vector3(wh.x + x, 0, wh.z + 8.0)
		_wall_lamp(root, at + Vector3(0, 3.4, 0.18))
		_light_pool(root, at + Vector3(0, 0, 1.6), Vector3(7, 4.2, 4.4), 1.3)


## A warm glow projected onto everything under a lamp (ground, wall, props) without a real light: a Decal with only
## an emission texture. Decals don't count towards the phone's 8 lights per mesh and add no draw calls; the
## Mobile renderer shows up to 8 per mesh (Medium/High only, like the rest of this file).
func _light_pool(root: Node3D, base: Vector3, size: Vector3, energy: float) -> void:
	var g := Gradient.new()
	g.set_color(0, Color(SODIUM, 1.0))
	g.set_color(1, Color(0, 0, 0, 0))
	g.add_point(0.45, Color(SODIUM * 0.45, 0.6))
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 64
	tex.height = 64
	var d := Decal.new()
	d.name = "LightPool"
	d.size = size
	d.texture_emission = tex
	d.emission_energy = energy
	d.modulate = Color(1, 1, 1, 1)
	d.normal_fade = 0.0              # walls and the sides of props catch it too
	d.upper_fade = 0.15
	d.lower_fade = 0.15
	d.cull_mask = 1
	d.position = base + Vector3(0, size.y * 0.5, 0)
	root.add_child(d)


## A small caged bulkhead lamp on a wall: an emissive box (no light of its own; the pool under it does the lighting).
func _wall_lamp(root: Node3D, pos: Vector3) -> void:
	var lamp := MeshInstance3D.new()
	var m := BoxMesh.new()
	m.size = Vector3(0.36, 0.22, 0.2)
	lamp.mesh = m
	var glow := StandardMaterial3D.new()
	glow.albedo_color = SODIUM
	glow.emission_enabled = true
	glow.emission = SODIUM
	glow.emission_energy_multiplier = 10.0
	lamp.material_override = glow
	lamp.position = pos
	lamp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(lamp)


func _model(root: Node3D, id: String, pos: Vector3, rot_y := 0.0, scale_f := 1.0) -> Node3D:
	var p := PH + "models/%s/%s_1k.gltf" % [id, id]
	if not ResourceLoader.exists(p):
		return null
	var n: Node3D = (load(p) as PackedScene).instantiate()
	n.name = id
	n.position = pos
	n.rotation.y = rot_y
	n.scale = Vector3.ONE * scale_f
	root.add_child(n)
	return n
