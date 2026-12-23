class_name KvHouse
extends Node3D
## A house from the house maker (tools/kv/house, K-06): reads the glTF and the marks, and puts our surfaces on it.
##   var house := KvHouse.read("user://houses/N4")      # N4.glb and N4.json
## Seen from the street x runs to the right, -Z into the house, and y = 0 is the ground floor.

## Surfaces that chapter 48 has but K-05 didn't make yet: a similar one stands in, with a tint. K-08 takes these out.
const STAND_IN := {
	"beam_adze": ["boards", Color(0.7, 0.64, 0.6)], "teak_door": ["boards", Color(0.72, 0.95, 0.82)], "patched_concrete": ["lime_wash", Color(0.5, 0.5, 0.49)],
	"painted_steel": ["kerb", Color(0.5, 0.5, 0.52)], "cast_iron": ["kerb", Color(0.6, 0.55, 0.52)],
}

var marks: KvMarks
var triangles := 0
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
			m.set_surface_override_material(i, surface(m.mesh.surface_get_material(i).resource_name))
			h.triangles += (m.mesh as ArrayMesh).surface_get_array_index_len(i) / 3
	var told: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path + ".json"))
	h.marks = KvMarks.from_json(told.marks)
	return h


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
