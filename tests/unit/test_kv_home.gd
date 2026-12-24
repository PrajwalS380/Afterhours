extends "res://tests/test_case.gd"
## How a night ends (chapter 44, D-1777 and D-1778): home, a lamp, 3:18, the bed. Or a stall that shuts, and half a key.

const KEPT := "user://test_kv_home_key.json"


func _night() -> KvNight:
	await get_tree().process_frame
	KvWake.wanted = false
	var n := KvNight.new()
	n.corner.file = "user://test_kv_corner_home.json"
	n.case.book.file = "user://test_kv_home.json"
	n.home.file = KEPT
	get_tree().root.add_child(n)
	for i in 5:
		await get_tree().physics_frame
	return n


func _frames(k: int) -> void:
	for i in k:
		await get_tree().process_frame


func _ids(n: KvNight) -> Array:
	return n.home.options().map(func(o: Dictionary) -> String: return o.id)


func test_home_and_the_bed() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(KEPT))
	var n: KvNight = await _night()
	n.case.book.state = "solved"
	n.minute = 24.0
	n._sleep()
	assert_eq(n.home.state, "coming")
	n.home._t = KvHome.COMES_S
	await _frames(60)
	assert_eq(n.home.state, "home")
	assert_true(n.doorway.in_room() and n.home._light.visible and n.lane.bulb == 0.0, "your room, by the lamp alone")
	assert_true(not n.offers.on, "nobody offers anything now")
	assert_between(n.home.shows(), 3 * 3600 + 18 * 60, 3 * 3600 + 18 * 60 + 30, "3:18, and it goes")
	assert_true(not n.home.key.visible, "no key: you were right")
	n.home._t = KvHome.SAYS_S + 0.1
	await _frames(2)
	assert_eq(n.case.say.signs, ["clocks", "moon"], "it moved, now sleep")
	assert_eq(_ids(n), ["home/tea", "home/bed"])
	for o: Dictionary in n.home.options():
		assert_true(KvSigns.LINES.has(o.verb) and KvSigns.word(o.verb) != "", o.verb)
	n.home._chosen({"id": "home/tea"})
	assert_eq(_ids(n), ["home/bed"], "one glass")
	n.home._t = 40.0
	await _frames(3)
	assert_eq(n.home.state, "home", "nobody sends you to bed")
	n.home._chosen({"id": "home/bed"})
	for i in 80:
		await get_tree().physics_frame
	assert_eq(n.home.state, "")
	assert_true(n.minute < 1.0 and n.lane.bulb == 1.0 and not n.home._light.visible, "another night")
	n.free()


func test_wrong_three_times() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(KEPT))
	var n: KvNight = await _night()
	n.walker.place(Vector3(24.0, n.lane.plan.street(24.0) + 0.05, 0.0), 0.0)
	n.case._show(n.case._table("dsouza"))
	n.case.page.result = "wrong_person"
	n.case.book.state = "unsolved"
	n.case.page.closed.emit()
	await _frames(2)
	assert_true(n.shut.on and n.shut._cam.current and not n.moment.on, "first his stall")
	assert_true(n.rain.visible, "tonight's rain, not the past")
	n.shut._t = KvShut.LAST_S - 0.01
	await _frames(3)
	assert_true(n.shut._slats.all(func(m: MeshInstance3D) -> bool: return m.visible), "all slats are down")
	assert_eq(n.lane.lights.power("house/N6"), 0.0, "his bulb is out")
	assert_true(range(KvClocks.COUNT).all(func(i: int) -> bool: return not n.lane.clocks.is_going(i)), "sixty clocks stand")
	n.shut._t = KvShut.LASTS
	await _frames(3)
	assert_true(not n.shut.on and n.walker.eye.current and n.moment.on, "then 3:17")
	n.moment._stop()
	await _frames(2)
	assert_eq(n.home.state, "coming")
	assert_true(n.home.lost)
	n.home._t = KvHome.COMES_S
	await _frames(60)
	n.home._t = KvHome.SAYS_S + 1.0
	await _frames(2)
	assert_true("home/bed" not in _ids(n), "not yet: somebody is at the door")
	n.home._t = KvHome.KNOCK_S
	await _frames(2)
	n.home._t = KvHome.KNOCK_S + 3.0
	await _frames(2)
	assert_true(n.home.key.visible and n.home.key.position.distance_to(KvHome.LIES) < 0.02, "half a key lies there")
	assert_true("home/key" in _ids(n))
	n.home._chosen({"id": "home/key"})
	assert_true(n.home.half and "home/bed" in _ids(n))
	assert_eq(n.case.say.speaker_id, "kale", "you know whose it is")
	n.home.sleep()
	for i in 80:
		await get_tree().physics_frame
	assert_true(not n.shut.shut and n.lane.lights.power("house/N6") == 1.0 and n.lane.clocks.is_going((n.lane.clocks.wrong + 1) % 60), "he opens again")
	assert_true(not n.lane.clocks.is_going(n.lane.clocks.wrong), "but one still stands")
	n.free()
	n = await _night()
	assert_true(n.home.half and n.home.key.visible and n.home.key.position == KvHome.TABLE, "it lies on your table from now on")
	n.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(KEPT))


func test_what_the_wrong_one_answers() -> void:
	for id: String in KvAccuse.WRONG:
		assert_true(KvLanePeople.ALL.any(func(q: Dictionary) -> bool: return q.id == id), id)
		for s: String in KvAccuse.WRONG[id]:
			assert_true(KvSigns.LINES.has(s) or KvSigns.LINES.has(s.trim_prefix("x")), s)
	var n: KvNight = await _night()
	n.fire.here = true
	n.fire.met = true
	n.fire._t = KvFire.READY_S + 1.0
	assert_true(n.fire._pours(), "tea")
	n.folk.people.farid.remember("accused_wrongly", KvCaseNight.ME, 5.0)
	assert_true(not n.fire._pours(), "no tea tonight")
	n.free()
