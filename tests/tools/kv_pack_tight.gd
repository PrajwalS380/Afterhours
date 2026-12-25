extends SceneTree
## Packs the made shapes (.res) as tightly as it goes: the same data, a quarter smaller in the APK, nothing slower to read
## (D-1863). The level stands in project.godot, so every maker does it from now on; this is for files made before.
##   godot --headless --path . --script res://tests/tools/kv_pack_tight.gd

func _init() -> void:
	var was := 0
	var now := 0
	var bad := 0
	for p in _files("res://game/kv"):
		var a := FileAccess.get_file_as_bytes(p).size()
		if a < 4096:
			continue
		var r := ResourceLoader.load(p, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP)
		var tmp := p.get_basename() + ".tight.res"
		var uid := ResourceLoader.get_resource_uid(p)
		if r == null or ResourceSaver.save(r, tmp, ResourceSaver.FLAG_COMPRESS) != OK:
			bad += 1
			continue
		if uid != ResourceUID.INVALID_ID:
			ResourceSaver.set_uid(tmp, uid)
		var b := FileAccess.get_file_as_bytes(tmp).size()
		var same := _same(r, ResourceLoader.load(tmp, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP))
		if not same:
			print("DIFFERENT ", p)
			bad += 1
		if same and b < a:
			DirAccess.rename_absolute(tmp, p)
		else:
			DirAccess.remove_absolute(tmp)
			b = a
		was += a
		now += b
	print("PACKED %.1f MB -> %.1f MB, %d bad" % [was / 1048576.0, now / 1048576.0, bad])
	quit(1 if bad else 0)


func _same(a: Resource, b: Resource) -> bool:
	if b == null or a.get_class() != b.get_class():
		return false
	for q in a.get_property_list():
		if q.usage & PROPERTY_USAGE_STORAGE and q.name not in ["resource_path", "resource_name", "resource_scene_unique_id"]:
			if q.type != TYPE_OBJECT and var_to_bytes(a.get(q.name)) != var_to_bytes(b.get(q.name)) and not str(q.name).begins_with("_"):
				return false
	if a is ArrayMesh:
		for s in (a as ArrayMesh).get_surface_count():
			if var_to_bytes(a.surface_get_arrays(s)) != var_to_bytes(b.surface_get_arrays(s)):
				return false
	return true


func _files(dir: String) -> PackedStringArray:
	var out := PackedStringArray()
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".res"):
			out.append(dir.path_join(f))
	for d in DirAccess.get_directories_at(dir):
		out.append_array(_files(dir.path_join(d)))
	return out
