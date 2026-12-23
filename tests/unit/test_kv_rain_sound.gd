extends "res://tests/test_case.gd"
## Rain sounds like what it falls on, near you, and never more than a few places at once.


func test_each_thing_has_its_own_rain() -> void:
	var bright := {}
	for kind: String in KvRainSound.SOUND:
		var w := KvRainSound.loop(kind)
		var n := w.data.size() >> 1
		assert_eq([n, w.loop_end], [int(KvRainSound.RATE * KvRainSound.LONG), n], kind + ": a loop")
		var over := 0
		var flips := 0
		var loud := 0.0
		var was := 0.0
		for i in n:
			var v := w.data.decode_s16(i * 2) / 32768.0
			over += int(absf(v) > 0.91)
			flips += int(v * was < 0.0)
			loud += v * v
			was = v
		assert_true(over < n * 0.002, kind + ": hardly ever too loud (%d)" % over)
		assert_true(sqrt(loud / n) > 0.02, kind + ": can be heard (%.3f)" % sqrt(loud / n))
		assert_true(absf(w.data.decode_s16(0) - w.data.decode_s16((n - 1) * 2)) < 12000, kind + ": no click at the seam")
		bright[kind] = flips / float(n)
	assert_true(bright.tin > bright.cloth and bright.tile > bright.cloth, "tin and tiles are bright, cloth is dull: %s" % str(bright))


func test_the_nearest_places_sound() -> void:
	await get_tree().process_frame
	var n := KvNight.new()
	get_tree().root.add_child(n)
	KvRainSound.finish()
	for k in 3:
		await get_tree().physics_frame
	var r := n.patter
	assert_true(r.places.size() > 30, "roofs, drums, tin and cloth of the real lane: %d" % r.places.size())
	var cloth: Array = r.places.filter(func(p: Dictionary) -> bool: return p.kind == "cloth")
	var b: KvLanePlan.Block = cloth[0].block
	var under := (b.lo + b.hi) * 0.5 - Vector3(0, 1.0, 0)
	var near := r.near(under)
	assert_eq(near[0].place.kind, "cloth", "below the tarpaulin you hear cloth first")
	assert_true(near.size() <= KvRainSound.VOICES, "a few at once")
	assert_eq(r.near(Vector3(0, 500, 0)), [], "nothing far away")
	n.walker.body.global_position = under
	n.walker.eye.global_position = under
	r._look()
	assert_true(r._voices.any(func(v: Dictionary) -> bool: return v.place.get("kind") == "cloth" and v.db > -20.0), "it plays")
	n.free()
