class_name KvThings
extends RefCounted
## The first 120 things of KAALVANSH (K-10, chapter 53): shape, weight, where hands go, what a fall sounds like.
##   add_child(KvThings.make("kettle"))
##   KvThings.hands("kettle").mass        ## contract 5
##   KvThings.wet(node, 0.8)              ## 0 dry … 1 soaked: cloth and paper get dark, tin and glass carry drops
##   KvThings.grip("kettle", 0)           ## Transform3D: -y is where the palm looks, -z where the thumb is
## One thing is one draw, or two if it has glass in it.

const DIR := "res://game/kv/things/"
static var _table := {}
static var _made := {}


static func table() -> Dictionary:
	if _table.is_empty():
		_table = (load(DIR + "things.json") as JSON).data
	return _table


static func names(group := "") -> PackedStringArray:
	var out := PackedStringArray()
	for n: String in table():
		if group == "" or _table[n].group == group:
			out.append(n)
	return out


## Everything contract 5 asks for. Its size is a Vector3 here.
static func hands(name: String) -> Dictionary:
	var h: Dictionary = table()[name].hands.duplicate(true)
	h.size = Vector3(h.size[0], h.size[1], h.size[2])
	return h


static func shape(name: String) -> ArrayMesh:
	return load(DIR + "shapes/" + name + ".res")


static func make(name: String) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.name = name
	n.mesh = shape(name)
	n.lod_bias = 4.0                                       # round things stay round before your eyes; further away it thins out
	for i in n.mesh.get_surface_count():
		n.set_surface_override_material(i, material(n.mesh.surface_get_name(i) == "glass"))
	n.set_meta("thing", name)
	return n


static func wet(thing: MeshInstance3D, share: float) -> void:
	thing.set_instance_shader_parameter("wet", clampf(share, 0.0, 1.0))


## It lies under the open sky: in frost nights white grows on it, as on roofs and stones.
## `share`: less for what hasn't stood there long.
static func outside(thing: MeshInstance3D, share := 1.0) -> void:
	thing.set_instance_shader_parameter("outside", share)


## Where a palm goes, in the thing's own space.
static func grip(name: String, i := 0) -> Transform3D:
	var g: Dictionary = table()[name].hands.grips[i]
	var up := -_v(g.palm)
	var back := -_v(g.along)
	back = (back - up * back.dot(up)).normalized()
	return Transform3D(Basis(up.cross(back), up, back), _v(g.at))


## `fading`: comes dot by dot, for things in houses (K-11). The instance shader parameter "share" says how much is there.
static func material(glass := false, fading := false) -> ShaderMaterial:
	var key := "glass" if glass else "fade" if fading else "solid"
	if not _made.has(key):
		var m := ShaderMaterial.new()
		m.shader = load(DIR + ("kv_things_glass.gdshader" if glass else "kv_things.gdshader"))
		if key == "fade":
			m.shader = KvShaders.with(m.shader, "#define KV_FADE")
		m.set_shader_parameter("grain_tex", KvSurfaces.material("lime_wash").get_shader_parameter("grain_tex"))
		KvFog.join(m)
		_made[key] = m
	return _made[key]


static func _v(a: Array) -> Vector3:
	return Vector3(a[0], a[1], a[2])
