class_name KvZones
extends RefCounted
## One thing that reaches through the whole lane (all its lamps, say) drawn in pieces, one for each square of ground (K-64): what
## lies behind a house or behind you is left out by the engine.
##   var z := KvZones.new(24.0); z.at(p).box(…); z.hang_under(node)      # the pieces take the node's material

var side := 24.0                          ## m
var builds := {}                          ## Vector2i → KvBuild


func _init(side_: float) -> void:
	side = side_


func at(p: Vector3) -> KvBuild:
	var k := Vector2i(floori(p.x / side), floori(p.z / side))
	if not builds.has(k):
		builds[k] = KvBuild.new()
	return builds[k]


func hang_under(node: GeometryInstance3D) -> void:
	for k: Vector2i in builds:
		if builds[k].count == 0:
			continue
		var m := MeshInstance3D.new()
		m.name = "%d %d" % [k.x, k.y]
		m.mesh = builds[k].mesh()
		m.material_override = node.material_override
		m.cast_shadow = node.cast_shadow
		node.add_child(m)


static func triangles(node: Node) -> int:
	var n := 0
	for m: MeshInstance3D in node.get_children():
		n += (m.mesh as ArrayMesh).surface_get_array_index_len(0) / 3
	return n
