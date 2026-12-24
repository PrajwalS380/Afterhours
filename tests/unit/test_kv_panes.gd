extends "res://tests/test_case.gd"
## The camera stays in the lane: open shop windows stop it, doors don't (D-1823).

func _told(id: String) -> Array:
	return JSON.parse_string(FileAccess.get_file_as_string(KvLanePlan.HOUSES + id + "/house.json")).blocks


func test_a_counter_has_a_pane_and_a_door_has_none() -> void:
	var p := KvLane.panes(_told("S5"))
	assert_eq(p.size(), 1, str(p))
	assert_true(absf(p[0].position.x - 2.0) < 0.01 and absf(p[0].end.x - 4.0) < 0.01, "the window: %s" % p[0])
	assert_true(absf(p[0].position.y - 0.9) < 0.01 and absf(p[0].end.y - 2.1) < 0.01, "from the sill to the lintel: %s" % p[0])


func test_every_house() -> void:
	var n := 0
	for id in ["N1", "N2", "N3", "N4", "N5", "N6", "N7", "N8", "S1", "S2", "S3", "S4", "S5", "S6"]:
		for p in KvLane.panes(_told(id)):
			n += 1
			assert_true(p.size.x > 0.0 and p.size.y > 0.3 and p.position.y >= 0.5, "%s %s" % [id, p])
	assert_true(n >= 8, "%d windows" % n)


func test_the_eye_stays_outside() -> void:
	var lane := KvLane.new()
	lane.lamps = false
	lane.dressed = true
	add_child(lane)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var eye := KvEye.new()
	add_child(eye)
	var tried := 0
	for id: String in lane.houses:
		var h: KvHouse = lane.houses[id]
		for p in KvLane.panes(h.told.blocks):
			if p.size.x < 0.8:
				continue
			tried += 1
			var mid: Vector3 = h.transform * Vector3(p.get_center().x, 0.0, 0.9)
			mid.y = lane.plan.level(mid.x, mid.z)
			var out := h.transform.basis * Vector3(0, 0, 1)
			eye.yaw = atan2(-out.x, -out.z)          # looks away from the window, so the camera wants to be in the shop
			eye.pitch = 0.0
			eye._at = Vector3.INF
			for i in 30:
				eye.follow(mid, mid + Vector3.UP * 1.6, 0.0, 0.0, 0.033)
			var there := h.transform.affine_inverse() * eye.global_position
			assert_true(there.z > -0.12, "%s: the camera is %.2f m inside" % [id, -there.z])
	assert_true(tried > 3, "%d tried" % tried)
	eye.queue_free()
	lane.queue_free()
	await get_tree().process_frame
