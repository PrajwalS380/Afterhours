extends Node
## Cuts the finished houses by the side one can see them from (K-64): what faces or hangs on the back can't be seen from the front
## and the other way round, so KvHouse leaves it out. Nothing of a house changes. Run after kv_house_pack or kv_quarter_pack:
##   godot --headless --path . res://tests/tools/kv_house_sides.tscn [-- --dry]
## near.res keeps its name and is sorted by side; KvPressedMesh makes three meshes of it while it loads. The lane's finest version (many materials) only loses its back.

const DIRS := {"res://game/kv/world/quarter/houses/": ["near", "middle", "house"], "res://game/kv/world/lane/houses/": ["house"]}
const OVER := 0.4                        ## m under the roof: higher things on the other side one sees over it

var _sum := {"front": 0, "back": 0, "rest": 0}


func _ready() -> void:
	var dry := "--dry" in OS.get_cmdline_user_args()
	for dir: String in DIRS:
		for id: String in DirAccess.get_directories_at(dir):
			var told: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(dir + id + "/house.json"))
			if told.size.has("open"):
				continue
			for f: String in DirAccess.get_files_at(dir + id):
				var n := f.get_basename()
				if f.get_extension() != "res" or "_" in n or n.get_slice("~", 0) not in DIRS[dir]:
					continue
				_cut(dir + id + "/", n, told.size, "quarter" in dir, dry)
	print("SIDES ", _sum)
	get_tree().quit()


func _cut(at: String, n: String, size: Dictionary, both: bool, dry: bool) -> void:
	var m: ArrayMesh = load(at + n + ".res")
	var out := {"rest": [], "front": [], "back": []}
	for i in m.get_surface_count():
		var a := m.surface_get_arrays(i)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		var lists := {"rest": PackedInt32Array(), "front": PackedInt32Array(), "back": PackedInt32Array()}
		for t in range(0, idx.size(), 3):
			var s := _side(v[idx[t]], v[idx[t + 1]], v[idx[t + 2]], size)
			if s == "front" and not both:
				s = "rest"
			lists[s].append_array(idx.slice(t, t + 3))
		for s: String in lists:
			if not lists[s].is_empty():
				out[s].append([i, _only(a, lists[s])])
				_sum[s] += lists[s].size() / 3
	if dry or out.back.is_empty() and out.front.is_empty():
		return
	var uid := ResourceLoader.get_resource_uid(at + n + ".res")
	var list: Array[KvPressed] = []
	for i in m.get_surface_count():
		var all := []
		var sides := PackedInt32Array()
		for s: String in ["rest", "front", "back"]:
			var mine: Array = out[s].filter(func(q: Array) -> bool: return q[0] == i)
			if mine.is_empty():
				sides.append_array([0, 0])
				continue
			var a: Array = mine[0][1]
			sides.append_array([a[Mesh.ARRAY_VERTEX].size(), a[Mesh.ARRAY_INDEX].size()])
			if all.is_empty():
				all = a
				continue
			for k in Mesh.ARRAY_MAX:
				if a[k] != null:
					all[k].append_array(a[k])
		var keep := Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES
		for c in 4:                                        # the paint's layers lie in numbers of their own
			keep |= Mesh.ARRAY_FORMAT_CUSTOM_MASK << (Mesh.ARRAY_FORMAT_CUSTOM_BASE + c * Mesh.ARRAY_FORMAT_CUSTOM_BITS)
		var q := KvPressed.press(all, KvPressed.HOUSE, m.surface_get_format(i) & keep)
		q.sides = sides
		q.called = m.surface_get_name(i)
		q.material = m.surface_get_material(i)
		list.append(q)
	KvPressedMesh.packing = true
	var p := KvPressedMesh.new()
	p.pressed = list
	p.resource_name = m.resource_name
	ResourceSaver.save(p, at + n + ".res")
	if uid != ResourceUID.INVALID_ID:
		ResourceSaver.set_uid(at + n + ".res", uid)
	KvPressedMesh.packing = false
	var now: KvPressedMesh = ResourceLoader.load(at + n + ".res", "", ResourceLoader.CACHE_MODE_IGNORE_DEEP)
	var was := {}
	for i in m.get_surface_count():
		was[m.surface_get_name(i)] = [m.surface_get_format(i), m.surface_get_array_index_len(i)]
	for part: ArrayMesh in [now] + now.sides.values():
		for i in part.get_surface_count():
			var q: Array = was[part.surface_get_name(i)]
			if part.surface_get_format(i) != q[0]:
				push_error("another format: %s %s, %x and %x" % [at + n, part.surface_get_name(i), part.surface_get_format(i), q[0]])
			q[1] -= part.surface_get_array_index_len(i)
	for k: String in was:
		if was[k][1] != 0:
			push_error("lost triangles: %s %s %d" % [at + n, k, was[k][1]])


## From which side alone this triangle is seen. z = 0 is the front, −deep the back.
static func _side(a: Vector3, b: Vector3, c: Vector3, size: Dictionary) -> String:
	var deep: float = size.deep
	var roof: float = size.storeys * size.storey - OVER
	var out := -(b - a).cross(c - a).normalized()
	var least := minf(a.z, minf(b.z, c.z))
	var most := maxf(a.z, maxf(b.z, c.z))
	var low := maxf(a.y, maxf(b.y, c.y)) < roof
	if out.z < -0.995 and most <= 0.02 or low and most <= -deep + 0.005:
		return "back"
	if out.z > 0.995 and least >= -deep - 0.02 or low and least >= -0.005:
		return "front"
	return "rest"


## The same arrays with only the corners that these triangles need.
static func _only(a: Array, list: PackedInt32Array) -> Array:
	var at := {}
	var order := PackedInt32Array()
	var idx := PackedInt32Array()
	for i in list:
		if not at.has(i):
			at[i] = order.size()
			order.append(i)
		idx.append(at[i])
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	var corners: int = a[Mesh.ARRAY_VERTEX].size()
	for k in Mesh.ARRAY_INDEX:
		if a[k] == null or a[k].is_empty():
			continue
		var each: int = a[k].size() / corners
		var to: Variant = a[k].slice(0, 0)
		for i in order:
			to.append_array(a[k].slice(i * each, (i + 1) * each))
		out[k] = to
	out[Mesh.ARRAY_INDEX] = idx
	return out
