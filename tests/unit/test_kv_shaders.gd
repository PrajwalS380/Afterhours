extends "res://tests/test_case.gd"
## The night never freezes while it loads (D-1831). The lock-up itself needs a drawn picture and bad luck; these rules
## are what keeps it away.


func _scripts(dir: String) -> PackedStringArray:
	var out := PackedStringArray()
	for n in ResourceLoader.list_directory(dir):
		if n.ends_with("/"):
			out.append_array(_scripts(dir + n))
		elif n.ends_with(".gd"):
			out.append(dir + n)
	return out


func test_every_drawing_program_is_found_beforehand() -> void:
	var f := KvShaders.files()
	assert_true(f.size() >= 45, "%d found" % f.size())
	for p in ["people/kv_skin", "things/clothes/kv_piece", "water/storm/kv_storm_air", "world/surfaces/kv_surface"]:
		assert_true(f.has(KvShaders.DIR + p + ".gdshader"), p)
	for m: Array in KvShaders.MADE:
		var s := KvShaders.with(load(KvShaders.DIR + m[0]), m[1])
		assert_true(s.code.contains(m[1]), m[0])
		assert_true(s == KvShaders.with(load(KvShaders.DIR + m[0]), m[1]), "made once")


func test_nobody_makes_programs_or_slow_jobs_of_their_own() -> void:
	for p in _scripts("res://game/kv/"):
		if p.contains("/lab/") or p.ends_with("kv_shaders.gd"):
			continue
		var t := FileAccess.get_file_as_string(p)
		assert_false(t.contains("Shader.new()\n") and t.contains(" Shader.new()"), p + ": use KvShaders.with()")
		assert_false(t.contains("WorkerThreadPool.add_task(") and not (t.contains(", true)") or t.contains(", true, \"")), p + ": a job in the slow queue can wait for ever")


func test_people_bring_no_materials() -> void:
	var some := 0
	for f in ResourceLoader.list_directory(KvBody.DIR):
		if not f.ends_with(".glb"):
			continue
		var n: Node = (load(KvBody.DIR + f) as PackedScene).instantiate()
		for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			for i in m.mesh.get_surface_count():
				assert_true(m.mesh.surface_get_material(i) == null, f + "/" + m.name)
				some += 1
		n.free()
	assert_true(some > 100, "all people looked at")
