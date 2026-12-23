extends "res://tests/test_case.gd"
## The tram has the night's clock, is heard, and stands still at 3:17. A flood is there only when asked for.


func test_the_tram_lives_in_the_night() -> void:
	await get_tree().process_frame
	KvNight.water = 0.0
	var n := KvNight.new()
	n.case.book.file = "user://test_kv_tram.json"
	get_tree().root.add_child(n)
	await get_tree().physics_frame
	assert_true(n.flood == null, "no flood on a usual night")
	n.minute = KvTramLine.FIRST + 0.01
	for i in 5:
		await get_tree().physics_frame
	var line := n.lane.line
	assert_eq(line.state, KvTramLine.COMES, "the first tram comes at minute 2")
	await get_tree().process_frame
	assert_true(n.tram_sound._roll.playing, "you hear it")
	n.moment.on = true
	await get_tree().physics_frame
	await get_tree().physics_frame
	var at := line.at
	for i in 5:
		await get_tree().physics_frame
	assert_true(line.still and line.at == at, "at 3:17 it stands")
	n.moment.on = false
	assert_true(n._on_the_rails().size() >= 1, "it brakes for you")
	n.free()


func test_a_flood_when_asked_for() -> void:
	await get_tree().process_frame
	KvNight.water = 3.2
	var n := KvNight.new()
	n.case.book.file = "user://test_kv_tram.json"
	get_tree().root.add_child(n)
	KvNight.water = 0.0
	await get_tree().process_frame
	for i in 60:
		n.flood.step(0.1)
	assert_true(n.flood.level > 0.1 and n.flood.level < 3.2, "it rises slowly: %.2f" % n.flood.level)
	n.free()


func test_tram_sounds() -> void:
	for w: AudioStreamWAV in [KvTramSound.roll(), KvTramSound.bell(), KvTramSound.door()]:
		var loud := 0.0
		var top := 0
		for i in w.data.size() >> 1:
			var v := absi(w.data.decode_s16(i * 2))
			loud += v
			top = maxi(top, v)
		assert_true(top > 8000 and top < 30001 and loud / (w.data.size() >> 1) > 300.0, "%d %.0f" % [top, loud])
