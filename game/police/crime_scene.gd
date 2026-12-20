class_name CrimeScene
extends Node3D
## A crime scene to work (DR-058 AC6, AC7; D-1097), without UI: the Glass Towers back alley behind the robbed kiosk,
## taped off, rain on the ground, a numbered yellow marker beside each item. Items come from the city's scene
## (online: ids and types only, never who they point to) or from a seeded practice scene. The officer starts at the
## tape with gloves off. Rules: CrimeSceneRules.

const PlayerScene := preload("res://game/actors/player.tscn")
const TASER := preload("res://game/data/weapons/volt_taser.tres")
const CENTRE := Vector3(14, 0.05, -40)          ## behind the kiosk, in the back alley
const START := Vector3(25.5, 0.1, -37)          ## the officer arrives at the tape's east gap, facing west
const START_YAW := PI / 2.0
const SPREAD := Vector2(9, 5)                   ## half size of the taped area
const TYPES := ["casing", "casing", "print", "camera", "dropped_item", "casing", "print"]

var with_environment := true
var map: GlassTowersMap
var rules: CrimeSceneRules
var officer: PlayerBody
var van: PoliceVan
var props := {}                                 ## id → {item: Node3D, marker: Node3D}


func setup(list: Array) -> void:
	map = GlassTowersMap.new()
	add_child(map)
	map.build(false, with_environment)
	if with_environment:
		map.palette.night_environment()
	van = PoliceVan.new()
	van.with_lights = with_environment
	add_child(van)
	van.build(map.palette, Vector3(-2, 0.05, -36))
	_tape(map.palette)
	officer = PlayerScene.instantiate()
	officer.display_name = "You"
	officer.team = PoliceCallMatch.POLICE_TEAM
	officer.shooter_id = 1
	add_child(officer)
	officer.global_position = START
	officer.reset_physics_interpolation()
	officer.set_visor_color(PoliceCallMatch.COLORS.police)
	officer.give_weapon(TASER)   # ADS frames the photos
	officer.inventory.add_ammo("taser", 6)
	rules = CrimeSceneRules.new()
	add_child(rules)
	rules.setup(officer, list)
	var n := 0
	for it in rules.items:
		n += 1
		props[it.id] = {"item": _item_mesh(it), "marker": _marker(it.pos + Vector3(0.45, 0, 0.3), n)}
	rules.bagged.connect(func(id: String, _care: float) -> void:
		var p: Dictionary = props.get(id, {})
		if p.has("item"):
			(p.item as Node3D).visible = false)


## Places the city's items ({id, type}) around the alley: the same spots every time for the same list.
static func place(list: Array, seed_value: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var out := []
	var taken: Array[Vector3] = []
	for raw in list:
		if not raw is Dictionary or out.size() >= 40:
			continue
		var pos := CENTRE
		for attempt in 20:
			pos = CENTRE + Vector3(rng.randf_range(-SPREAD.x, SPREAD.x), 0, rng.randf_range(-SPREAD.y, SPREAD.y))
			if taken.all(func(t: Vector3) -> bool: return t.distance_to(pos) >= 1.8):
				break
		taken.append(pos)
		out.append({"id": str(raw.get("id", "")), "type": str(raw.get("type", "")), "pos": pos})
	return out


## A practice scene: 5–7 items of the usual kinds.
static func practice_items(seed_value: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var list := []
	for i in 5 + rng.randi() % 3:
		list.append({"id": "p%d" % (i + 1), "type": TYPES[i % TYPES.size()]})
	return place(list, seed_value)


func _real() -> bool:
	return map != null and map.palette.realistic and DisplayServer.get_name() != "headless"


## A part-built look on its own node, cached by `key` (D-1446).
func _look(key: String, build: Callable, at: Vector3, yaw := 0.0) -> Node3D:
	var root := Node3D.new()
	add_child(root)
	root.global_position = at
	root.rotation.y = yaw
	var k := PartKit.new()
	if not PartKit.cached(key):
		build.call(k)
	k.commit(root, key, 80.0, key)
	return root


func _item_mesh(it: Dictionary) -> Node3D:
	if _real():
		var yaw := deg_to_rad(rng_angle(it.id))
		match str(it.type):
			"casing":
				var c := _look("cs_casing", CrimeSceneParts.casing, it.pos, yaw)
				c.scale = Vector3.ONE * 1.5   # big enough to spot in the rain beside its tent
				return c
			"print":
				return _look("cs_print", CrimeSceneParts.print_panel, it.pos, yaw)
			"camera":
				return _look("cs_doorbell", CrimeSceneParts.doorbell, it.pos, yaw)
			_:
				return _look("cs_dropped", CrimeSceneParts.dropped, it.pos, yaw)
	var m := MeshInstance3D.new()
	var mat := StandardMaterial3D.new()
	match str(it.type):
		"casing":
			var c := CylinderMesh.new()
			c.top_radius = 0.025
			c.bottom_radius = 0.025
			c.height = 0.09
			m.mesh = c
			m.rotation_degrees = Vector3(90, rng_angle(it.id), 0)
			mat.albedo_color = Color("c9a43a")
			mat.metallic = 0.9
			mat.roughness = 0.25
		"print":
			var b := BoxMesh.new()
			b.size = Vector3(0.5, 0.01, 0.35)                 # a dusted print on a dropped panel
			m.mesh = b
			mat.albedo_color = Color("d8d2c4")
		"camera":
			var b := BoxMesh.new()
			b.size = Vector3(0.35, 0.25, 0.25)                # a doorbell camera pulled off the wall
			m.mesh = b
			mat.albedo_color = Color("22262c")
			mat.emission_enabled = true
			mat.emission = Color("ff2a3d")
			mat.emission_energy_multiplier = 0.4
		_:
			var b := BoxMesh.new()
			b.size = Vector3(0.45, 0.12, 0.3)                 # a dropped glove, a phone, a bag strap
			m.mesh = b
			mat.albedo_color = Color("3b3f4a")
	m.material_override = mat
	add_child(m)
	m.global_position = it.pos + Vector3(0, 0.06, 0)
	return m


func _marker(at: Vector3, n: int) -> Node3D:
	var root := Node3D.new()
	add_child(root)
	root.global_position = at
	if _real():   # D-1446: a folded tent with the number in yellow on a black band, on both faces
		var k := PartKit.new()
		if not PartKit.cached("cs_tent"):
			CrimeSceneParts.tent(k)
		k.commit(root, "cs_tent", 80.0, "cs_tent")
		for side: float in [-1.0, 1.0]:
			var l := Label3D.new()
			l.text = str(n)
			l.font_size = 40
			l.pixel_size = 0.0018
			l.modulate = Color("ffcc1a")
			l.double_sided = false
			l.rotation = Vector3(-side * 0.42, 0.0 if side > 0 else PI, 0)
			l.position = Vector3(0, 0.17, side * 0.034)
			root.add_child(l)
		return root
	var tent := MeshInstance3D.new()
	var p := PrismMesh.new()
	p.size = Vector3(0.22, 0.2, 0.16)
	tent.mesh = p
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("ffcc1a")
	tent.material_override = mat
	tent.position.y = 0.1
	root.add_child(tent)
	var label := Label3D.new()
	label.text = str(n)
	label.font_size = 48
	label.pixel_size = 0.003
	label.modulate = Color("111111")
	label.position = Vector3(0, 0.1, 0.081)
	root.add_child(label)
	return root


## Yellow tape on short poles around the taped area, with a gap on the east side where the officer comes in.
func _tape(palette: Greybox) -> void:
	var g := Greybox.new(self)
	g.realistic = palette.realistic
	var x0 := CENTRE.x - SPREAD.x - 1.5
	var x1 := CENTRE.x + SPREAD.x + 1.5
	var z0 := CENTRE.z - SPREAD.y - 1.5
	var z1 := CENTRE.z + SPREAD.y + 1.5
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("ffcc1a")
	mat.emission_enabled = true
	mat.emission = Color("ffcc1a")
	mat.emission_energy_multiplier = 0.15
	for corner in [Vector3(x0, 0, z0), Vector3(x1, 0, z0), Vector3(x0, 0, z1), Vector3(x1, 0, z1),
			Vector3(x1, 0, START.z - 1.2), Vector3(x1, 0, START.z + 1.2)]:
		if _real():   # barricade posts at the corners and either side of the gap (D-1446)
			_look("cs_post", CrimeSceneParts.post, corner)
		elif corner.z != START.z - 1.2 and corner.z != START.z + 1.2:
			_strip(corner + Vector3(0, 0.55, 0), Vector3(0.08, 1.1, 0.08), mat)
	_strip(Vector3((x0 + x1) * 0.5, 0.95, z0), Vector3(x1 - x0, 0.06, 0.02), mat)
	_strip(Vector3((x0 + x1) * 0.5, 0.95, z1), Vector3(x1 - x0, 0.06, 0.02), mat)
	_strip(Vector3(x0, 0.95, (z0 + z1) * 0.5), Vector3(0.02, 0.06, z1 - z0), mat)
	var g0 := START.z - 1.2
	var g1 := START.z + 1.2
	_strip(Vector3(x1, 0.95, (z0 + g0) * 0.5), Vector3(0.02, 0.06, g0 - z0), mat)
	_strip(Vector3(x1, 0.95, (g1 + z1) * 0.5), Vector3(0.02, 0.06, z1 - g1), mat)


func _strip(at: Vector3, size: Vector3, mat: Material) -> void:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	m.mesh = b
	m.material_override = mat
	add_child(m)
	m.global_position = at


static func rng_angle(id: String) -> float:
	return float(hash(id) % 360)
