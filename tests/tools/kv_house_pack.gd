extends Node
## Packs finished houses for the phone (K-11): each piece in its own small file, corners squeezed, and thinner versions of
## people's things for further away.
##   python3 tools/kv/house/make.py <inputs> --out /tmp/houses
##   godot --headless --path . res://tests/tools/kv_house_pack.tscn -- --in /tmp/houses --out /tmp/packed
## Afterwards press what it wrote (K-61): xvfb-run -a godot --path . res://tests/tools/kv_press.tscn -- --all DIR …
## KvHouse.read("/tmp/packed/N4") reads a packed house as it reads a glTF one.


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var from: String = args[args.find("--in") + 1]
	var to: String = args[args.find("--out") + 1]
	for f in DirAccess.get_files_at(from):
		if f.ends_with(".glb"):
			var id := f.get_basename()
			var told := pack(from + "/" + id, to + "/" + id)
			print("PACKED %s: %d files, %d KB, largest %s" % [id, told[0], told[1], told[2]])
	get_tree().quit()


const CORNERS := 11000


static func pack(from: String, to: String) -> Array:
	DirAccess.make_dir_recursive_absolute(to)
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	doc.append_from_file(from + ".glb", state)
	var scene := doc.generate_scene(state)
	var files := 0
	var sum := 0
	var largest := [0, ""]
	for m: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		var n := String(m.name)
		for piece: Array in _pieces(m.mesh, n):
			var path: String = to + "/" + piece[0] + ".res"
			ResourceSaver.save(piece[1], path, ResourceSaver.FLAG_COMPRESS)
			var kb := FileAccess.get_file_as_bytes(path).size() / 1024
			files += 1
			sum += kb
			if kb > largest[0]:
				largest = [kb, piece[0]]
	scene.free()
	FileAccess.open(to + "/house.json", FileAccess.WRITE).store_string(JSON.stringify(JSON.parse_string(FileAccess.get_file_as_string(from + ".json")), "", false))
	return [files, sum, "%d KB (%s)" % [largest[0], largest[1]]]


## The finest version is cut into files by its surfaces, so none is over 200 KB. "house" and "house~1" are drawn as one.
static func _pieces(mesh: ArrayMesh, n: String) -> Array:
	var out := []
	var im := ImporterMesh.new()
	var corners := 0
	for i in mesh.get_surface_count():
		if corners > 0 and corners + mesh.surface_get_array_len(i) > CORNERS:
			out.append(im)
			im = ImporterMesh.new()
			corners = 0
		corners += mesh.surface_get_array_len(i)
		im.add_surface(Mesh.PRIMITIVE_TRIANGLES, mesh.surface_get_arrays(i), [], {}, null, mesh.surface_get_material(i).resource_name, Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
	out.append(im)
	return range(out.size()).map(func(k: int) -> Array:
		if n.begins_with("furniture") or n.begins_with("small") or n == "outside":
			out[k] = _thinner(out[k])
		var m: ArrayMesh = out[k].get_mesh()
		m.resource_name = n
		return [n + ("~%d" % k if k > 0 else ""), m])


## The engine's thinner versions, and one more: pieces under 9 cm (knobs, hinges, feet) are left out of the thinnest.
static func _thinner(im: ImporterMesh) -> ImporterMesh:
	im.generate_lods(25.0, 60.0, [])
	var out := ImporterMesh.new()
	for i in im.get_surface_count():
		var a := im.get_surface_arrays(i)
		var lods := {}
		var last: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		var size := 0.5
		for k in im.get_surface_lod_count(i):
			size = im.get_surface_lod_size(i, k)
			last = im.get_surface_lod_indices(i, k)
			lods[size] = last
		var less := _without_crumbs(a[Mesh.ARRAY_VERTEX], a[Mesh.ARRAY_INDEX], last, 0.09)
		if not less.is_empty() and less.size() < last.size():
			lods[size * 1.5] = less
		out.add_surface(Mesh.PRIMITIVE_TRIANGLES, a, [], lods, null, im.get_surface_name(i), Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
	return out


static func _without_crumbs(at: PackedVector3Array, all: PackedInt32Array, keep: PackedInt32Array, size: float) -> PackedInt32Array:
	var up := PackedInt32Array(range(at.size()))
	var first := {}
	for i in at.size():                                # corners at one place belong together, whatever their colour
		up[i] = first.get_or_add(at[i].snappedf(0.0002), i)
	var find := func(i: int) -> int:
		while up[i] != i:
			up[i] = up[up[i]]
			i = up[i]
		return i
	for k in range(0, all.size(), 3):
		for j: int in [1, 2]:
			var p: int = find.call(all[k])
			var q: int = find.call(all[k + j])
			if p != q:
				up[q] = p
	var box := {}
	for i in all:
		var r: int = find.call(i)
		box[r] = (box[r] as AABB).expand(at[i]) if box.has(r) else AABB(at[i], Vector3.ZERO)
	var out := PackedInt32Array()
	for k in range(0, keep.size(), 3):
		if (box[find.call(keep[k])] as AABB).size.length() >= size:
			out.append_array([keep[k], keep[k + 1], keep[k + 2]])
	return out
