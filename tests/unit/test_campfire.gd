extends "res://tests/test_case.gd"
## D-1274: the beach bonfire part by part — stones, ash, glowing char, a teepee of split logs, flames that face you,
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
