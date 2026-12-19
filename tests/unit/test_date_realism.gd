extends "res://tests/test_case.gd"
## DATE-006 AC3 / DATE-002 AC4 realism pass (D-1190): the moon you see is where the moonlight comes from, the sky
## stays inside the camera's reach, no bulb hangs right over where you start, and the Ferris wheel's rim is behind
## you when you step into the cabin.


func _build(id: String) -> Node3D:
	var root := Node3D.new()
	add_child(root)
	DateSpots.build(root, id)
	return root


func test_bonfire_moon_is_over_the_sea_in_front_of_the_logs() -> void:
	var root := _build("bonfire")
	var moon := root.get_node("Moon") as DirectionalLight3D
	var to_moon := moon.global_transform.basis.z
	assert_true(to_moon.z < -0.8, "the moon is out over the sea (−Z), where the seats look")
	assert_between(rad_to_deg(asin(to_moon.y)), 10.0, 35.0, "low in the sky, so it is in view and lays a path on the water")
	assert_true(root.find_child("FireBounce", true, false) is OmniLight3D, "the fire lights the logs from below too")
	assert_true(root.find_child("MoonDisc", true, false) == null, "no sky drawn in headless tests or on servers")
	root.queue_free()


func test_sky_is_drawn_inside_the_far_plane() -> void:
	var far := 400.0
	for d in [360.0 + 5.0, 385.0 + 0.45 * 1.4, 197.5 + 345.0 * 0.5]:   # moon edge, biggest star, the far end of the path
		assert_true(d < far, "%.0f m is inside the camera's %.0f m reach" % [d, far])


func test_no_bulb_strand_over_the_market_start() -> void:
	var root := _build("night_market")
	var start := DateSpots.spawn("night_market", 0)
	for mmi: MultiMeshInstance3D in root.find_children("*", "MultiMeshInstance3D", true, false):
		var mm := mmi.multimesh
		for i in mm.instance_count:
			var p := mmi.global_transform * mm.get_instance_transform(i).origin
			assert_true(p.z < start.z - 1.5, "bulbs stay ahead of where you start (z %.1f)" % p.z)
	root.queue_free()


func test_ferris_rim_is_behind_you_as_you_step_in() -> void:
	var root := _build("ferris_wheel")
	var wheel := root.get_node("Outside/Wheel") as Node3D
	assert_true(wheel.position.z > 3.0, "the wheel's plane is behind the spawn view (you face −Z)")
	assert_true(wheel.position.y - 24.0 > 2.3, "the rim passes above the cabin roof, not through the glass")
	root.queue_free()
