extends "res://tests/test_case.gd"
## Somebody at your door: once a night, only in your room, and it always ends.


func _night() -> KvNight:
	var n := KvNight.new()
	n.case.book.file = "user://test_kv_doorway.json"
	get_tree().root.add_child(n)
	return n


func _run(d: KvDoorway, s: float) -> void:
	for i in int(s / 0.05):
		d._process(0.05)


func test_he_comes_and_was_never_there() -> void:
	await get_tree().process_frame
	var n := _night()
	await get_tree().physics_frame
	await get_tree().physics_frame
	var d := n.doorway
	d.set_process(false)
	d.start()
	assert_true(d.on)
	_run(d, KvDoorway.WAIT_S + KvDoorway.COMES_S + 1.0)
	assert_true(d.figure != null and d.figure.visible and d._light.visible, "he stands there, light behind")
	assert_true(n.lane.bulb < 0.2, "your bulb is weak")
	assert_true(absf(d.figure.global_position.y - n.walker.body.global_position.y) < 0.2, "on the same floor")
	_run(d, KvDoorway.LONG_S + 2.0)
	assert_true(not d.on and d.figure == null and not d._light.visible, "gone by itself")
	assert_eq(n.lane.bulb, 1.0, "the bulb burns as before")
	d.start()
	assert_true(not d.on, "once a night")
	d.new_night()
	n.walker.place(Vector3(40, n.lane.plan.street(40) + 0.05, 0), 0.0)
	d.start()
	assert_true(not d.on, "nobody comes when you're not in your room")
	n.free()


func test_going_near_ends_it() -> void:
	await get_tree().process_frame
	var n := _night()
	await get_tree().physics_frame
	var d := n.doorway
	d.set_process(false)
	d.start()
	_run(d, KvDoorway.WAIT_S + KvDoorway.COMES_S + 1.0)
	n.walker.place(Vector3(18.3, 12.4, -3.25), PI / 2)
	_run(d, 0.6)
	assert_true(not d.on, "nobody was there")
	n.free()
