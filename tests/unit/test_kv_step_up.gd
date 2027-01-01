extends "res://tests/test_case.gd"
## Something low beside one's feet holds nobody (D-2002): one steps onto it. What is higher is climbed, and nobody steps through a wall.


func _goes(high: float, roof: float = 0.0, ticks: int = 40) -> Array:
	var all := Node3D.new()
	add_child(all)
	var boxes := [[Vector3(0, -0.5, 0), Vector3(20, 1, 20)], [Vector3(0, high * 0.5, -3), Vector3(6, high, 4)]]
	if roof > 0.0:
		boxes.append([Vector3(0, roof + 0.2, -3), Vector3(6, 0.4, 4)])
	for b: Array in boxes:
		var s := StaticBody3D.new()
		var c := CollisionShape3D.new()
		c.shape = BoxShape3D.new()
		(c.shape as BoxShape3D).size = b[1]
		s.add_child(c)
		all.add_child(s)
		s.global_position = b[0] + Vector3(300, 0, 300)
	var p: PlayerBody = KvWalker.PlayerScene.instantiate()
	p.pace = KvPace.new()
	all.add_child(p)
	p.global_position = Vector3(300, 0.02, 300.0)
	var most := 0.0
	for i in ticks + 8:
		await get_tree().physics_frame
		var c := InputCommand.new()
		c.tick = i
		c.move = Vector2(0, 1) if i >= 8 else Vector2.ZERO
		p.apply_command(c, 1.0 / 30.0)
		most = maxf(most, p.stepped_up)
	var at := p.global_position - Vector3(300, 0, 300)
	all.queue_free()
	return [at, most]


func test_one_steps_onto_low_things() -> void:
	for high: float in [0.17, 0.35, 0.5]:
		var r: Array = await _goes(high)
		assert_near(r[0].y, high, 0.04, "stands on %.2f m" % high)
		assert_true(r[0].z < -1.6, "and goes on: %.2f" % r[0].z)
		assert_near(r[1], high, 0.06, "%.2f m told, so that the picture can rise softly" % high)


func test_high_things_and_low_roofs_hold() -> void:
	var r: Array = await _goes(0.7)
	assert_near(r[0].y, 0.0, 0.03, "0.7 m is climbed, not stepped on")
	assert_true(r[0].z > -0.9, "the box holds")
	r = await _goes(0.4, 1.5)
	assert_near(r[0].y, 0.0, 0.03, "no room above: one stays down")
