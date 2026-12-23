extends "res://tests/test_case.gd"
## Sounds as pictures.


func _made() -> KvHeard:
	await get_tree().process_frame
	var h := KvHeard.new()
	h.eye = Camera3D.new()
	get_tree().root.add_child(h.eye)
	get_tree().root.add_child(h)
	h.on = true
	return h


func test_the_side_is_right() -> void:
	var h: KvHeard = await _made()
	assert_near(h.angle(Vector3(0, 0, -10)), 0.0, 0.01, "before you: up")
	assert_near(h.angle(Vector3(10, 0, 0)), PI / 2, 0.01, "right")
	assert_near(absf(h.angle(Vector3(0, 0, 10))), PI, 0.01, "behind you: down")
	h.eye.rotation.y = PI / 2                 # you turn left: what was before you is right of you now
	assert_near(h.angle(Vector3(0, 0, -10)), PI / 2, 0.01, "it turns with you")
	h.eye.free()
	h.free()


func test_one_bow_for_one_walker_and_never_too_many() -> void:
	var h: KvHeard = await _made()
	for i in 8:
		h.hear("step", Vector3(i, 0, 0), 0.6, "gopi")
	assert_eq(h.shown.size(), 1, "one person, one bow")
	for i in 12:
		h.hear("step", Vector3(i, 0, 0), 0.5, "p%d" % i)
	h.hear("whistle", Vector3(0, 9, -30), 1.0)
	assert_true(h.shown.size() <= KvHeard.MOST, "%d" % h.shown.size())
	assert_true(h.shown.any(func(s: Dictionary) -> bool: return s.what == "whistle"), "the strong one is there")
	h.shown = []
	h.on = false
	h.hear("whistle", Vector3.ZERO)
	assert_eq(h.shown.size(), 0, "off means off")
	h.eye.free()
	h.free()


func test_every_sound_has_a_sign() -> void:
	for what: String in ["step", "whistle", "knock", "telephone", "clocks", "clatter", "thunder"]:
		assert_true(KvSigns.LINES.has(what), what)


func test_the_night_shows_its_sounds() -> void:
	await get_tree().process_frame
	var n := KvNight.new()
	n.corner.file = "user://test_kv_corner5.json"
	get_tree().root.add_child(n)
	for i in 4:
		await get_tree().physics_frame
	n.heard.on = true
	n.offers.offer("whistle")
	assert_true(n.heard.shown.any(func(s: Dictionary) -> bool: return s.what == "whistle"), "the whistle over the roofs")
	n.free()
