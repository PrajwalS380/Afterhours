class_name KvHouse
extends Node3D
## A house from the house maker (tools/kv/house, K-06): reads the glTF and the marks, and puts our surfaces on it.
##   var house := KvHouse.read("user://houses/N4")      # N4.glb and N4.json
##   house.stand([street block])                         # what bodies and feet touch: true treads, and KvRamps over them
## Seen from the street x runs to the right, -Z into the house, and y = 0 is the ground floor.

## Surfaces that chapter 48 has but K-05 didn't make yet: a similar one stands in, with a tint. K-08 takes these out.
const STAND_IN := {
	"beam_adze": ["boards", Color(0.7, 0.64, 0.6)], "teak_door": ["boards", Color(0.72, 0.95, 0.82)], "patched_concrete": ["lime_wash", Color(0.5, 0.5, 0.49)],
	"painted_steel": ["lime_wash", Color(0.3, 0.33, 0.33)], "cast_iron": ["lime_wash", Color(0.22, 0.19, 0.17)], "bakelite": ["lime_wash", Color(0.13, 0.1, 0.09)],
	"enamel": ["lime_wash", Color(0.95, 0.95, 0.9)], "brass": ["lime_wash", Color(0.85, 0.62, 0.3)], "drum_blue": ["lime_wash", Color(0.16, 0.36, 0.68)], "window_old": ["lime_wash", Color(0.5, 0.6, 0.6)],
}

var marks: KvMarks
var told := {}                           ## the JSON beside the shape: size, walk, blocks, marks
var triangles := 0
var walls: ShaderMaterial               ## painted walls: every house has its own colours
var bulbs: StandardMaterial3D
static var _made := {}


static func read(path: String) -> KvHouse:
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	if doc.append_from_file(path + ".glb", state) != OK:
		return null
	var h := KvHouse.new()
	h.name = path.get_file()
	var scene := doc.generate_scene(state)
	h.add_child(scene)
	for m: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		for i in m.mesh.get_surface_count():
			var n := m.mesh.surface_get_material(i).resource_name
			if n == "coats":
				h.walls = _coats()
				m.set_surface_override_material(i, h.walls)
			elif n == "lamp_glass":
				h.bulbs = _bulbs()
				m.set_surface_override_material(i, h.bulbs)
			else:
				m.set_surface_override_material(i, surface(n))
			h.triangles += (m.mesh as ArrayMesh).surface_get_array_index_len(i) / 3
	h.told = JSON.parse_string(FileAccess.get_file_as_string(path + ".json"))
	h._paint()
	h.marks = KvMarks.from_json(h.told.marks)
	return h


## The house as plain blocks. `more`: the street and whatever lies around, so the first step has something in front of it.
func blocks(more: Array[KvLanePlan.Block] = []) -> KvLanePlan:
	var p := KvLanePlan.new()
	p.blocks.append_array(more)
	for b: Array in told.blocks:
		p.block(b[0], b[1], b[2], b[3], b[4], b[5], b[6], 0.0, b[7], b[7] == 0.0)
	return p


## Adds what bodies (layer 1) and feet (layer 5) touch.
func stand(more: Array[KvLanePlan.Block] = []) -> void:
	var p := blocks(more)
	var solid := StaticBody3D.new()
	solid.collision_layer = 1 | 1 << (KvWalker.FEET_LAYER - 1)
	for b in p.blocks:
		var s := CollisionShape3D.new()
		if b.leans():
			var hull := ConvexPolygonShape3D.new()
			hull.points = b.corners()
			s.shape = hull
		else:
			var box := BoxShape3D.new()
			box.size = b.hi - b.lo
			s.shape = box
			s.position = (b.lo + b.hi) * 0.5
		solid.add_child(s)
	add_child(solid)
	var ramps := StaticBody3D.new()
	for points in KvRamps.of(p):
		var s := CollisionShape3D.new()
		var hull := ConvexPolygonShape3D.new()
		hull.points = points
		s.shape = hull
		ramps.add_child(s)
	add_child(ramps)


static func surface(n: String) -> ShaderMaterial:
	if not _made.has(n):
		var s: Array = STAND_IN.get(n, [n, Color.WHITE])
		var m := KvSurfaces.material(s[0], false, true)
		m.set_shader_parameter("tint", s[1])
		m.set_shader_parameter("painted", true)
		_made[n] = m
	return _made[n]


static func rain(wet: float) -> void:
	for m: ShaderMaterial in _made.values():
		m.set_shader_parameter("wet", wet)
	for w: WeakRef in _all_walls:
		if w.get_ref():
			w.get_ref().set_shader_parameter("wet", wet)


static var _all_walls: Array[WeakRef] = []


static func _coats() -> ShaderMaterial:
	var m := KvSurfaces.material("lime_wash", false, true)
	m.shader = load("res://game/kv/world/houses/kv_coats.gdshader")
	m.set_shader_parameter("painted", true)
	m.set_shader_parameter("brick_colour", load(KvSurfaces.DIR + "brick_colour.webp"))
	m.set_shader_parameter("brick_form", load(KvSurfaces.DIR + "brick_form.webp"))
	_all_walls = _all_walls.filter(func(w: WeakRef) -> bool: return w.get_ref() != null)
	_all_walls.append(weakref(m))
	return m


static func _bulbs() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.75, 0.74, 0.7)
	m.roughness = 0.15
	m.emission = Color(1.0, 0.8, 0.55)
	return m


func _paint() -> void:
	if walls == null:
		return
	var coats := PackedVector4Array()
	var lists := PackedVector4Array()
	coats.resize(40)
	lists.resize(8)
	for k in told.coats.size():
		var l: Dictionary = told.coats[k]
		lists[k] = Vector4(l.coats.size(), l.reach, 1.0 if l.tiles else 0.0, l.plaster)
		for j in l.coats.size():
			var c: Array = l.coats[j]
			coats[k * 5 + j] = Vector4(c[0], c[1], c[2], c[3])
	walls.set_shader_parameter("coats", coats)
	walls.set_shader_parameter("coat_lists", lists)


## The house's lamps as the engine's own, for looking at one house. In the lane KvLamps does it (K-16).
func lights(shadows := 1) -> Array[OmniLight3D]:
	var out: Array[OmniLight3D] = []
	for l: Dictionary in told.lamps:
		var o := OmniLight3D.new()
		KvStoredLight.dress(o, l.lumen, l.kelvin)
		o.position = Vector3(l.at[0], l.at[1], l.at[2])
		o.omni_range = l.reach
		o.shadow_enabled = l.shadow and out.size() < shadows
		o.set_meta("lamp", l)
		add_child(o)
		out.append(o)
	if bulbs:
		bulbs.emission_enabled = true
		bulbs.emission_energy_multiplier = 3.0
	return out
