extends "res://tests/test_case.gd"
## The light of the streets' big faces (K-62): kept exactly, each street has one, and the shader gets it.


func test_every_street_has_its_light() -> void:
	for s: Dictionary in KvStreet.STREETS:
		var i := KvStreetLight.of(KvStreet.DIR + s.looks + "light.res").get_image()
		assert_eq(i.get_width(), 2048, s.looks)
		assert_true(i.get_height() > 200 and not i.is_compressed(), s.looks)
		var lamps := 0.0
		for k in 400:
			lamps = maxf(lamps, i.get_pixel((k * 97) % 2048, (k * 31) % i.get_height()).b)
		assert_true(lamps > 0.2, "%s: lamps shine in it, %.2f" % [s.looks, lamps])


func test_what_is_packed_comes_back_point_for_point() -> void:
	var a := Image.create(8, 4, false, Image.FORMAT_RGB8)
	for y in 4:
		for x in 8:
			a.set_pixel(x, y, Color8(x * 30, y * 60, 255 if x % 2 else 0))      # what a chip's packing can't keep
	var b := KvStreetLight.make(a.save_webp_to_buffer(false)).texture().get_image()
	b.convert(Image.FORMAT_RGB8)
	assert_eq(b.get_data(), a.get_data())
