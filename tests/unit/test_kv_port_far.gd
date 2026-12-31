extends "res://tests/test_case.gd"
## The port from a distance (chapter 70): near parts are real, far ones a light picture, and nothing is ever drawn as neither.


func test_each_part_is_real_or_far() -> void:
	var f := KvPortFar.new()
	var real := Node3D.new()
	add_child(real)
	var pieces := []
	for i in KvPortFar.PARTS.x * KvPortFar.PARTS.y:
		var m := MeshInstance3D.new()
		m.mesh = BoxMesh.new()
		real.add_child(m)
		m.global_position = KvPortFar.box_of(i).get_center()
		assert_eq(KvPortFar.part_of(m.global_position), i, "its own part")
		pieces.append(m)
	f.setup([real] as Array[Node])
	add_child(f)
	for eye: Vector3 in [Vector3(300, 10, 120), Vector3(40, 2, 40), Vector3(100, 2, 220), Vector3(40, 2, 40), Vector3(400, 30, -200), Vector3(118, 2, 60)]:
		f.see(eye)
		for i in pieces.size():
			assert_true(f.parts[i].far == (pieces[i].layers == 0), "part %d from %s" % [i, eye])
			var shown: Array = f.parts[i].nodes.filter(func(m: MeshInstance3D) -> bool: return m.visible)
			assert_eq(shown.size(), f.parts[i].nodes.size() / 2 if f.parts[i].far else 0, "its picture, the fine or the coarse one")
			if KvPortFar.away(eye, KvPortFar.box_of(i)) < KvPortFar.BACK:
				assert_false(f.parts[i].far, "what is near is real")
		assert_eq(f.far, eye.x > 250.0, "all of it from the hills only")
	f.see(Vector3(400, 30, -200))
	var late := MeshInstance3D.new()          # made later: hidden too, soon
	late.mesh = BoxMesh.new()
	real.add_child(late)
	late.global_position = Vector3(30, 2, 100)
	for i in KvPortFar.LOOKS_AGAIN:
		f.see(Vector3(400, 30, -200))
	assert_eq(late.layers, 0, "a piece that came later")
	f.see(Vector3(30, 2, 100))
	assert_eq(late.layers, 1, "and it comes back")
	f.queue_free()
	real.queue_free()
