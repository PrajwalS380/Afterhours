extends "res://tests/test_case.gd"
## K-02: our own stored light is read, goes off in 80 ms, and says the same as the calculator.

const ROOM := "res://tests/data/kv_light/room"


func test_a_place_is_read() -> void:
	var l := KvStoredLight.read(ROOM)
	assert_eq(l.groups(), ["bulb", "oil", "street"])
	assert_true(l.data.faces.size() > 50, "%d faces" % l.data.faces.size())
	var img := l.picture.get_image()
	for f: Array in l.data.faces:
		assert_true(f[8] >= 1 and f[9] >= 1 and f[8] + f[10] < img.get_width() and f[9] + f[11] < img.get_height(), "a face lies inside the picture with a border")
	var slots := l.edges.get_width() / 64 * l.edges.get_height() / 10
	for f: Array in l.data.faces:
		for s in 4:
			assert_true(f[16 + s] < slots, "strip %d of %d" % [f[16 + s], slots])


func test_a_group_goes_off_in_80_ms() -> void:
	var l := KvStoredLight.read(ROOM)
	var m := ShaderMaterial.new()
	l.give_to(m)
	l.step(0.02)
	l.set_level("bulb", 0.0)
	l.step(0.04)
	assert_near(l.levels[0], 0.5, 0.01, "half after 40 ms")
	assert_eq(l.levels[1], 1.0, "the oil lamp doesn't care")
	l.step(0.04)
	assert_eq(l.levels[0], 0.0, "dark after 80 ms")
	var v: PackedVector4Array = m.get_shader_parameter("group_light")
	assert_eq(v[0], Vector4(0, 0, 0, 0), "the shader knows")
	assert_true(v[1].x > 0.0)
	l.set_level("street", 0.0)
	l.step(0.0)
	l.set_level("street", 1.0, 240.0)
	l.step(24.0)
	assert_true(l.levels[2] > 0.0 and l.levels[2] <= 1.0, "a sodium lamp takes its time")


func test_light_for_people() -> void:
	var l := KvStoredLight.read(ROOM)
	var p := Vector3(1.6, 1.3, -1.2)                  # below the bulb, a little to the side
	var six := l.at(p)
	assert_eq(six.size(), 6)
	var bright := func(c: Color) -> float: return c.r * 0.2126 + c.g * 0.7152 + c.b * 0.0722
	assert_true(bright.call(six[2]) > bright.call(six[3]), "more light from above than from below")
	l.set_level("bulb", 0.0)
	l.set_level("oil", 0.0)
	l.set_level("street", 0.0)
	l.step(1.0)
	assert_eq(bright.call(l.at(p)[2]), 0.0, "and none when all lamps are off")


func test_lamps_of_the_engine_match() -> void:
	assert_near(KvStoredLight.energy(4.0 * PI), KvStoredLight.SCALE, 1e-5, "1 candela is 1 lux in 1 m")
	assert_near(KvStoredLight.energy(100.0, true), KvStoredLight.energy(200.0), 1e-5, "a hood sends all light down")
	for k: float in [1850.0, 1900.0, 2700.0, 4000.0, 5500.0, 8000.0]:
		var c := KvStoredLight.colour_of(k)
		assert_near(c.r * 0.2126 + c.g * 0.7152 + c.b * 0.0722, 1.0, 0.001, "%d K is as bright as the others" % k)
	assert_true(KvStoredLight.colour_of(1900.0).r > KvStoredLight.colour_of(2700.0).r, "an oil lamp is redder than a bulb")
	assert_true(KvStoredLight.colour_of(5500.0).b > 1.0, "a tube looks blue at night")
	var o := OmniLight3D.new()
	KvStoredLight.dress(o, 450.0, 2700.0)
	var c := o.light_color.srgb_to_linear() * o.light_energy
	var want := KvStoredLight.colour_of(2700.0) * KvStoredLight.energy(450.0)
	assert_near(c.r, want.r, 0.005)
	assert_near(c.g, want.g, 0.005)
	assert_near(o.omni_attenuation, 2.0, 0.0)
	o.free()


func test_the_mesh_carries_what_the_shader_reads() -> void:
	var l := KvStoredLight.read(ROOM)
	var place: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ROOM + ".json"))
	var meshes := l.mesh_of(place.blocks, {"": "lime_wash", "floor": "boards"})
	assert_eq(meshes.keys().size(), 2)
	for what: String in meshes:
		var m: ArrayMesh = meshes[what]
		var a := m.surface_get_arrays(0)
		var n: int = a[Mesh.ARRAY_VERTEX].size()
		assert_eq(a[Mesh.ARRAY_TEX_UV2].size(), n)
		for c in 3:
			assert_eq(a[Mesh.ARRAY_CUSTOM0 + c].size(), n * 4)
		for i in range(0, n, 3):                          # no triangle looks into the wall
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var out := (v[i + 2] - v[i]).cross(v[i + 1] - v[i])
			assert_true(out.dot(a[Mesh.ARRAY_NORMAL][i]) > 0.0, "%s, triangle %d" % [what, i / 3])
