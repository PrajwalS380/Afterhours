extends "res://tests/test_case.gd"
## D-1274 / D-1275: the beach bonfire part by part — stones, ash, glowing char, a teepee of split logs, flames that face you,
## faint smoke, driftwood seats — and still looks only: the fire's footprint and the seats are unchanged.


func test_fire_is_built_from_parts_with_glowing_char() -> void:
	var root := Node3D.new()
	add_child(root)
	var k := PartKit.new(false)
	CampfireParts.build_fire(k)
	var made := k.commit(root, "Campfire")
	var mesh := (made[0] as MeshInstance3D).mesh as ArrayMesh
	var names := []
	for i in mesh.get_surface_count():
		names.append(mesh.surface_get_name(i))
	assert_true("ember" in names, "burning char and charcoal have their own glowing surface")
	assert_true("solid" in names, "stones, bark, ash and end grain")
	assert_true(mesh.get_faces().size() / 3 > 2500, "eleven stones, six split logs, kindling, a heap of charcoal")
	var box := mesh.get_aabb()
	assert_true(box.size.x < 2.1 and box.size.z < 2.1 and box.end.y < 0.9, "inside its ring, knee height")
	assert_true(box.position.y > -0.05, "nothing sunk below the sand")
	root.queue_free()


func test_flames_turn_to_face_you_and_never_cast_shadows() -> void:
	var root := Node3D.new()
	add_child(root)
	var made := CampfireParts.flames(root, Vector3(0, 0, -2))
	assert_eq(made.size(), 7, "six tongues and the smoke")
	for n in made:
		var mi := n as MeshInstance3D
		assert_true(mi.material_override is ShaderMaterial, "shaped by a shader, not a glowing cone")
		assert_eq(mi.cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		assert_true(absf(mi.position.x) < 0.3 and absf(mi.position.z + 2.0) < 0.3, "over the fire")
	root.queue_free()


func test_bonfire_spot_uses_the_parts_and_keeps_its_seats() -> void:
	var root := Node3D.new()
	add_child(root)
	DateSpots.build(root, "bonfire")
	for nm in ["Campfire", "Driftwood", "Flame0", "Smoke", "FireLight", "Seat0", "Seat1"]:
		assert_true(root.find_child(nm, true, false) != null, nm)
	for nm in ["Campfire", "Driftwood", "Flame0", "Smoke"]:
		var n := root.find_child(nm, true, false)
		assert_eq(n.find_children("*", "CollisionObject3D", true, false).size(), 0, "%s is looks only" % nm)
	var drift := (root.find_child("Driftwood", true, false) as MeshInstance3D).mesh.get_aabb()
	assert_true(drift.end.y < 0.5 and drift.size.x > 3.0, "two seat logs either side, at sitting height")
	root.queue_free()


func test_night_market_stalls_are_part_models_outside_the_lane() -> void:
	# D-1275: the date lane's stalls are the market's part-built stalls, drawn as instances, behind the lane wall.
	var root := Node3D.new()
	add_child(root)
	DateSpots.build(root, "night_market")
	var count := 0
	for n in root.find_children("BuildingParts_date_stall_*", "MultiMeshInstance3D", true, false):
		count += (n as MultiMeshInstance3D).multimesh.instance_count
	assert_eq(count, 12, "six stalls each side, fruit and veg")
	# D-1386: the shop houses behind them (and both lane ends) have shutters pulled down under name boards.
	var shut := 0
	var boards := 0
	for n in root.find_children("BuildingParts_date_*", "MultiMeshInstance3D", true, false):
		var c := (n as MultiMeshInstance3D).multimesh.instance_count
		if n.name.ends_with("door_shutter_down"):
			shut += c
		elif n.name.contains("shop_sign_"):
			boards += c
	assert_eq(shut, 14, "a shutter on each of the twelve shop houses and the two lane ends")
	assert_eq(boards, 14, "each with its name board")
	var h := DateSpots.half("night_market")
	for b in root.find_children("*", "StaticBody3D", true, false):
		var p := (b as Node3D).position
		if p.y > 0.3 and p.y < 0.7 and absf(p.x) > h.x + 0.5 and absf(p.x) < h.x + 1.5:
			assert_true(absf(p.x) >= h.x + 0.9, "stall counters stand outside the lane")
	root.queue_free()
