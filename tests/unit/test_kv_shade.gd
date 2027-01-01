extends "res://tests/test_case.gd"
## At night a simple body throws the shadow (D-1956); by the fire the whole one does.


func test_simple_at_night_whole_by_the_fire() -> void:
	var was := KvShade.wanted
	for simple: bool in [true, false]:
		KvShade.wanted = simple
		var b := KvBody.new()
		add_child(b)
		var thrown := 0
		for m: MeshInstance3D in b.skeleton.find_children("*", "MeshInstance3D", true, false):
			if m.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
				for s in m.mesh.get_surface_count():
					thrown += m.mesh.surface_get_array_index_len(s) / 3
		if simple:
			assert_between(thrown, 150, 1200, "triangles in the shadow")
		else:
			assert_true(thrown > 15000, "the whole body: %d" % thrown)
		b.queue_free()
	KvShade.wanted = was


func test_as_tall_and_wide_as_the_person() -> void:
	var was := KvShade.wanted
	KvShade.wanted = true
	var b := KvBody.new()
	add_child(b)
	var box: AABB = (b.skeleton.get_node("shade") as MeshInstance3D).mesh.get_aabb()
	var own := b.part("body").mesh.get_aabb()
	assert_near(box.end.y, own.end.y, 0.06, "its head")
	assert_near(box.size.x, own.size.x, 0.12, "from hand to hand")
	b.queue_free()
	KvShade.wanted = was
