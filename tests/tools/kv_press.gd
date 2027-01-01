extends Node
## Stores meshes pressed (K-61), each in its own file under its old name. A file that is pressed already stays as it is.
##   xvfb-run -a godot --path . res://tests/tools/kv_press.tscn -- [--small] [--all] [--dry] DIR …
## --small: what one holds in a hand. --all: also those that gain less than 15 % (where KvPressedMesh.all reads them)
## It needs a real renderer: the headless one doesn't give back the coarser versions.


func _ready() -> void:
	var steps := KvPressed.HOUSE
	var dry := false
	var least := 0.85
	var sum := Vector3i.ZERO
	var bad := 0
	for dir: String in OS.get_cmdline_user_args():
		if dir.begins_with("--"):
			steps = KvPressed.SMALL if dir == "--small" else steps
			dry = dry or dir == "--dry"
			least = INF if dir == "--all" else least
			continue
		var here := Vector3i.ZERO
		for f in DirAccess.get_files_at(dir):
			if not f.ends_with(".res"):
				continue
			var path := dir.path_join(f)
			var m := load(path) as ArrayMesh
			if m == null or m is KvPressedMesh:
				continue
			if m.get_blend_shape_count() > 0 or m.shadow_mesh or m.custom_aabb.size != Vector3.ZERO:
				print("LEFT ", path)
				continue
			KvPressedMesh.packing = true
			var out := KvPressedMesh.new()
			var list: Array[KvPressed] = []
			for i in m.get_surface_count():
				if m.surface_get_primitive_type(i) != Mesh.PRIMITIVE_TRIANGLES or m.surface_get_array_index_len(i) == 0:
					list = []
					break
				list.append(of(m, i, steps))
			if list.is_empty():
				KvPressedMesh.packing = false
				print("LEFT ", path)
				continue
			out.pressed = list
			out.resource_name = m.resource_name
			var to := path.get_basename() + ".pressed.res"
			var was := FileAccess.get_file_as_bytes(path).size()
			var uid := ResourceLoader.get_resource_uid(path)
			ResourceSaver.save(out, to)
			if uid != ResourceUID.INVALID_ID:
				ResourceSaver.set_uid(to, uid)
			KvPressedMesh.packing = false
			var now := FileAccess.get_file_as_bytes(to).size()
			var far := _off(m, ResourceLoader.load(to, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP), 1.0 / steps[0])
			if far != "":
				print("DIFFERENT ", path, ": ", far)
				bad += 1
			if far == "" and now < was * least and not dry:       # for less it isn't worth the work of unpacking
				DirAccess.rename_absolute(to, path)
			else:
				DirAccess.remove_absolute(to)
				now = now if now < was * least and far == "" else was
			here += Vector3i(1, was, now)
		print("PRESSED %s: %d files, %d KB -> %d KB" % [dir, here.x, here.y / 1024, here.z / 1024])
		sum += here
	print("PRESSED all: %d files, %d KB -> %d KB, %d different" % [sum.x, sum.y / 1024, sum.z / 1024, bad])
	get_tree().quit(1 if bad else 0)


## What is not the same, or "".
func _off(a: ArrayMesh, b: ArrayMesh, far: float) -> String:
	if not b is KvPressedMesh or a.get_surface_count() != b.get_surface_count():
		return "surfaces"
	for i in a.get_surface_count():
		if a.surface_get_name(i) != b.surface_get_name(i) or a.surface_get_format(i) != b.surface_get_format(i) or a.surface_get_material(i) != b.surface_get_material(i):
			return "name, format or material"
		var p: Dictionary = a.get("_surfaces")[i]
		var q: Dictionary = b.get("_surfaces")[i]
		if p.index_data != q.index_data or p.get("lods", []) != q.get("lods", []):
			return "triangles"
		var x := a.surface_get_arrays(i)
		var y := b.surface_get_arrays(i)
		for k in x[Mesh.ARRAY_VERTEX].size():
			if x[Mesh.ARRAY_VERTEX][k].distance_to(y[Mesh.ARRAY_VERTEX][k]) > far * 1.8:
				return "a corner by %f m" % x[Mesh.ARRAY_VERTEX][k].distance_to(y[Mesh.ARRAY_VERTEX][k])
			if x[Mesh.ARRAY_NORMAL] and x[Mesh.ARRAY_NORMAL][k].dot(y[Mesh.ARRAY_NORMAL][k]) < 0.999:
				return "a direction %s %s, corner %d of %d" % [x[Mesh.ARRAY_NORMAL][k], y[Mesh.ARRAY_NORMAL][k], k, x[Mesh.ARRAY_NORMAL].size()]
	return ""


static func of(m: ArrayMesh, i: int, steps: Array) -> KvPressed:
	var raw: Dictionary = m.get("_surfaces")[i]               # as a file holds it: RenderingServer.mesh_get_surface gives the coarser versions as a list that holds itself (4.5.1)
	var wide: bool = raw.vertex_count > 65535
	var coarser := {}
	var all: Array = raw.get("lods", [])
	for n in range(0, all.size(), 2):
		var b: PackedByteArray = all[n + 1]
		var list := PackedInt32Array()
		if wide:
			list = b.to_int32_array()
		else:
			list.resize(b.size() / 2)
			for k in list.size():
				list[k] = b.decode_u16(k * 2)
		coarser[all[n]] = list
	var keep := Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES | Mesh.ARRAY_FLAG_USE_2D_VERTICES | Mesh.ARRAY_FLAG_USE_DYNAMIC_UPDATE | Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS
	for c in 4:
		keep |= Mesh.ARRAY_FORMAT_CUSTOM_MASK << (Mesh.ARRAY_FORMAT_CUSTOM_BASE + c * Mesh.ARRAY_FORMAT_CUSTOM_BITS)
	var q := KvPressed.press(m.surface_get_arrays(i), steps, m.surface_get_format(i) & keep, coarser)
	q.called = m.surface_get_name(i)
	q.material = m.surface_get_material(i)
	return q
