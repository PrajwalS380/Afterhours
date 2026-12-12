extends "res://tests/test_case.gd"
## The monsoon sky (D-1271): a layered cloud deck lit from below, rain shafts, less glow over the sea, dithered.


func test_the_sky_knows_where_the_sea_is() -> void:
	var sky := preload("res://game/art/shaders/night_sky.gdshader")
	var names := []
	for u: Dictionary in sky.get_shader_uniform_list():
		names.append(u.name)
	for n: String in ["sea_dir", "glow", "flash", "dawn", "cloud_noise"]:
		assert_true(n in names, "the sky has '%s'" % n)
	for word: String in ["fbm", "shaft", "dither", "under"]:
		assert_true(word in sky.code, "the sky has its %s" % word)
	var root := Node3D.new()
	add_child(root)
	var g := Greybox.new(root)
	assert_eq(g.sea_dir, Vector2.ZERO, "maps without a sea: city all round")
	var map := HarbourMap.new()
	add_child(map)
	map.build(2026)
	assert_eq(map.palette.sea_dir, Vector2(0, 1), "the Harbour's sea is to the south (+Z)")
	assert_true(HarbourMap.WATER_Z > 0.0, "and the shore really is at +Z")
	map.queue_free()
	root.queue_free()
