extends "res://tests/test_case.gd"
## Shapes that lie small in the phone file (K-61).


func test_what_was_pressed_comes_out_the_same() -> void:
	var box := SphereMesh.new()
	var a := box.get_mesh_arrays()
	var n: int = a[Mesh.ARRAY_VERTEX].size()
	var colour := PackedColorArray()
	var bytes := PackedByteArray()
	for i in n:
		colour.append(Color8(i % 256, 7, 200, 255))
		bytes.append_array([i % 256, 3, 255, 0])
	a[Mesh.ARRAY_COLOR] = colour
	a[Mesh.ARRAY_TEX_UV2] = a[Mesh.ARRAY_TEX_UV]
	a[Mesh.ARRAY_CUSTOM0] = bytes
	a[Mesh.ARRAY_CUSTOM1] = bytes
	var q := KvPressed.press(a, KvPressed.HOUSE, KvPressed.STREET, {0.5: PackedInt32Array([0, 1, 2]), 2.0: PackedInt32Array([5, 3, 4, 4, 3, 9])})
	var got := q.arrays()
	var b: Array = got[0]
	assert_eq(got[1], {0.5: PackedInt32Array([0, 1, 2]), 2.0: PackedInt32Array([5, 3, 4, 4, 3, 9])}, "the coarser versions")
	assert_eq(b[Mesh.ARRAY_INDEX], a[Mesh.ARRAY_INDEX])
	assert_eq(b[Mesh.ARRAY_CUSTOM0], bytes)
	assert_eq(b[Mesh.ARRAY_CUSTOM1], bytes)
	var far := 0.0
	var off := 0.0
	for i in n:
		far = maxf(far, b[Mesh.ARRAY_VERTEX][i].distance_to(a[Mesh.ARRAY_VERTEX][i]))
		off = maxf(off, absf(b[Mesh.ARRAY_COLOR][i].r8 - colour[i].r8))
	assert_true(far < 0.001, "no corner moved by a millimetre: %f" % far)
	assert_eq(off, 0.0)
	var m := ArrayMesh.new()
	q.called = "wall"
	q.add_to(m)
	assert_eq(m.surface_get_name(0), "wall")
	assert_eq(m.get_surface_count(), 1)
	assert_eq(m.surface_get_array_index_len(0), a[Mesh.ARRAY_INDEX].size())
	assert_true(q.bytes.size() * 3 < q.size, "%d of %d bytes" % [q.bytes.size(), q.size])


func test_two_streets_of_one_kind_share_their_shapes() -> void:
	var a := KvStreet.new(false)
	var b := KvStreet.new(false)
	assert_true(a.far.mesh == b.far.mesh)
	assert_true(a.far.mesh.get_surface_count() == 1)
	a.free()
	b.free()


func test_all_of_them_at_once_are_the_same_as_one_by_one() -> void:
	var dir := "res://game/kv/world/lane/houses/N4/"
	var paths := Array(ResourceLoader.list_directory(dir)).filter(func(f: String) -> bool: return f.ends_with(".res")).map(func(f: String) -> String: return dir + f)
	var got := KvPressedMesh.all(paths)
	assert_eq(got.keys(), paths)
	var corners := 0
	for path: String in paths:
		var one: ArrayMesh = ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE)
		var m: ArrayMesh = got[path]
		assert_true(one is KvPressedMesh, path)
		assert_eq(m.get_surface_count(), one.get_surface_count())
		for i in one.get_surface_count():
			assert_eq(m.surface_get_name(i), one.surface_get_name(i))
			assert_eq(m.surface_get_array_index_len(i), one.surface_get_array_index_len(i))
			corners += m.surface_get_array_len(i)
	assert_true(corners > 10000, "%d corners" % corners)


## An unpacked house in the game's file would be the old, twice as large kind: somebody packed it anew and forgot kv_press.
func test_every_house_lies_pressed() -> void:
	for quarter: String in ["lane", "quarter"]:
		var dir := "res://game/kv/world/%s/houses/" % quarter
		for h in DirAccess.get_directories_at(dir):
			for f in DirAccess.get_files_at(dir + h):
				if f.ends_with(".res"):
					assert_true(load(dir + h + "/" + f) is KvPressedMesh, h + "/" + f + ": run tests/tools/kv_press.tscn -- --all " + dir + h)
