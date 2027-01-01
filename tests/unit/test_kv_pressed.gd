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
	var q := KvPressed.press(a)
	var b := q.arrays()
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
	var m := q.mesh()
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
