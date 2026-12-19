extends "res://tests/test_case.gd"
## D-1292: festoon strings over the market square: well above heads, sagging, bulbs that glow, no shadows.


func test_strings_hang_above_heads_and_the_bulbs_glow() -> void:
	var root := Node3D.new()
	add_child(root)
	var top := Vector3(0, 3.1, 0)
	var ends := []
	for i in 12:
		var a := i * TAU / 12.0
		ends.append(Vector3(cos(a) * 32, 2.65, sin(a) * 32))
	var node := MarketLights.add(root, top, ends)
	var low := 99.0
	var glow := false
	for mi: MeshInstance3D in node.find_children("*", "MeshInstance3D", false, false):
		assert_eq(mi.cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "no shadow cost")
		low = minf(low, mi.mesh.get_aabb().position.y)
		for s in mi.mesh.get_surface_count():
			var m := mi.get_surface_override_material(s)
			if m is StandardMaterial3D and (m as StandardMaterial3D).emission_enabled:
				glow = true
	assert_true(low > 2.0, "nothing hangs lower than 2 m (%.2f m)" % low)
	assert_true(glow, "the bulbs glow")
	var mid := MarketLights.point(Vector3(0, 3, 0), Vector3(10, 3, 0), 0.5)
	assert_near(mid.y, 3.0 - MarketLights.SAG, 0.001, "the rope sags at its middle")
	root.queue_free()
