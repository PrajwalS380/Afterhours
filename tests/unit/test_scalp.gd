extends "res://tests/test_case.gd"
## The hair on the scalp (D-1260): it follows the head to a real hairline and thins into the skin there.


func test_the_hairline_goes_round_the_ears() -> void:
	var nape := HairCards.scalp_line(0.0)
	var over_ear := HairCards.scalp_line(90.0)
	var sideburn := HairCards.scalp_line(110.0)
	var forehead := HairCards.scalp_line(180.0)
	assert_true(nape > 105.0, "low at the nape (%.0f)" % nape)
	assert_true(over_ear < 80.0, "up and over the ear (%.0f)" % over_ear)
	assert_true(sideburn > over_ear + 12.0, "a sideburn in front of it (%.0f)" % sideburn)
	assert_true(forehead < 40.0, "high at the forehead (%.0f)" % forehead)
	assert_eq(HairCards.scalp_line(-110.0), sideburn, "the same on both sides")
	# The ear's top (head-local y ~0.135 at the side) stays clear: the hair over it ends above that.
	var d := HairCards.dir(over_ear, 90.0)
	assert_true(StandInFace.HEAD_C.y + d.y * StandInFace.HEAD_R.y > 0.13, "clear of the ear")


func test_each_style_has_its_scalp() -> void:
	var hair := Color(0.1, 0.07, 0.05)
	var skin := Color(0.55, 0.38, 0.27)
	assert_eq(HairCards.scalp("bald", hair, skin).get_surface_count(), 0, "bald: none")
	var buzz := HairCards.scalp("buzz", hair, skin)
	var curly := HairCards.scalp("curly", hair, skin)
	assert_true(buzz.has_meta("own_colors") and buzz.has_meta("own_uv"), "its own colours and strand UVs")
	assert_true(curly.get_aabb().size.y > buzz.get_aabb().size.y, "curly hair stands taller than a buzz cut")
	var arrays := buzz.surface_get_arrays(0)
	var cols: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var darkest := 1.0
	var lightest := 0.0
	for c in cols:
		darkest = minf(darkest, c.get_luminance())
		lightest = maxf(lightest, c.get_luminance())
	assert_true(lightest - darkest > 0.05, "hair colour thinning into the skin at the edge")
	assert_true(buzz == HairCards.scalp("buzz", hair, skin), "built once per style and colours")
