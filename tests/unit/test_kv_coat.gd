extends "res://tests/test_case.gd"
## The raincoat (D-1734): cloth that stays whole, hangs, swings, and lets no leg through.


func _dressed(who := "arjun") -> KvBody:
	KvBody.wind = Vector3.ZERO
	KvBody.rain = 0.0
	var b := KvBody.new()
	b.who = who
	b.steps.ground = func(_p: Vector3) -> Dictionary: return {"y": 0.0, "n": Vector3.UP}
	get_tree().root.add_child(b)
	b.place(Vector3.ZERO, 0.0)
	return b


## The worst that happens to the cloth while somebody goes at this speed for four seconds: [stretch, m inside a leg, m under the ground].
func _worst(b: KvBody, speed: float) -> Array:
	var out := [0.0, 0.0, 0.0]
	var z := 0.0
	for k in 120:
		z += speed / 30.0
		b.move(1.0 / 30, Vector3(0, 0, z), 0.0, Vector3(0, 0, speed))
		if k < 10:
			continue
		var c := b.coat
		for i in KvCoat.STRANDS:
			for j in range(1, KvCoat.POINTS):
				var p := c.points[i * KvCoat.POINTS + j]
				assert_true(p.is_finite(), "no point is lost")
				out[0] = maxf(out[0], p.distance_to(c.points[i * KvCoat.POINTS + j - 1]) / c._drop - 1.0)
				out[2] = maxf(out[2], -p.y)
				for l: Array in [["upperleg01_L", "lowerleg01_L"], ["upperleg01_R", "lowerleg01_R"]]:
					out[1] = maxf(out[1], KvCoat._out_of(p, c._way[i], b.bone_local(l[0]), b.bone_local(l[1]), c.thigh * 0.6, c.thigh * 0.5))
	return out


func test_the_cloth_holds_together() -> void:
	await get_tree().process_frame
	for who: String in ["arjun", "sohan", "bharucha"]:
		var b := _dressed(who)
		assert_true(b.coat != null, who + " wears a coat")
		for speed: float in [0.0, 1.4, 5.5]:
			var w := _worst(b, speed)
			assert_true(w[0] < 0.02, "%s at %.1f m/s: not stretched (%.3f)" % [who, speed, w[0]])
			assert_true(w[1] < (0.03 if speed < 3.0 else 0.10), "%s at %.1f m/s: hardly a leg among the strands (the shader pushes the surface off it) (%.3f m)" % [who, speed, w[1]])
			assert_true(w[2] < 0.001, "%s at %.1f m/s: not under the ground" % [who, speed])
		b.queue_free()


func test_it_flies_back_when_running_and_hangs_when_standing() -> void:
	await get_tree().process_frame
	var b := _dressed()
	_worst(b, 0.0)
	var back := (KvCoat.STRANDS / 2) * KvCoat.POINTS + KvCoat.POINTS - 1      # the hem in the middle of the back
	var still := b.coat.points[back].z
	_worst(b, 5.5)
	assert_true(b.coat.points[back].z < still - 0.08, "behind you when you run (%.2f, %.2f)" % [b.coat.points[back].z, still])
	_worst(b, 0.0)
	assert_near(b.coat.points[back].z, still, 0.05, "and it comes to rest")
	b.place(Vector3.ZERO, 0.0)
	_worst(b, 0.0)
	KvBody.wind = Vector3(9, 0, 0)
	var front := KvCoat.POINTS * 2 - 1           # the hem beside the front edge
	var side := b.coat.points[front].x
	for k in 60:
		b.move(1.0 / 30, b.global_position, 0.0, Vector3.ZERO)
	assert_true(b.coat.points[front].x > side + 0.05, "wind moves it (%.2f, %.2f)" % [b.coat.points[front].x, side])
	KvBody.wind = Vector3.ZERO
	b.queue_free()


func test_coats_go_on_and_off() -> void:
	await get_tree().process_frame
	var b := _dressed("farid")
	assert_true(b.coat == null, "Farid stands under his roof")
	b.queue_free()
	var c := _dressed()
	c.put_on(Color(0, 0, 0, 0))
	assert_true(c.coat == null and c._shirt.material_overlay == null, "taken off")
	c.move(1.0 / 30, Vector3.ZERO, 0.0, Vector3.ZERO)
	c.put_on(Color(0.2, 0.1, 0.1))
	c.move(1.0 / 30, Vector3.ZERO, 0.0, Vector3.ZERO)
	assert_true(c.coat != null and c.coat.points[5].y < c.coat.points[0].y - 0.3, "and on again, hanging at once")
	c.queue_free()


func test_the_figure_of_the_past_wears_none() -> void:
	await get_tree().process_frame
	assert_true("b.put_on(Color(0, 0, 0, 0))" in FileAccess.get_file_as_string("res://game/kv/play/kv_past.gd"), "a coat would say who it was")


func test_everybody_a_player_can_be() -> void:
	var tall := {}
	for who: String in KvBody.PLAYERS:
		assert_true(ResourceLoader.exists(KvBody.DIR + who + "_face.jpg"), who + " has a face of their own")
	var b := KvBody.new()
	b.steps.ground = func(_p: Vector3) -> Dictionary: return {"y": 0.0, "n": Vector3.UP}
	add_child(b)
	b.place(Vector3(2, 0, 3), 0.7)
	for who: String in KvBody.PLAYERS:
		b.become(who)
		b.put_on(KvOther.coat_of(3))
		for k in 5:
			b.move(1.0 / 30, Vector3(2, 0, 3), 0.7, Vector3.ZERO)
		assert_true(b.coat != null and b.coat.points[5].is_finite(), who + " wears a coat")
		tall[snappedf(b.bone_at("head").y, 0.005)] = true
		assert_true(b.bone_at("head").distance_to(Vector3(2, 1.5, 3)) < 0.3, who + " stands where the last one stood")
	assert_true(tall.size() >= 5, "bodies differ: %s" % [tall.keys()])
	assert_eq(KvOther.who_is(1), KvOther.who_is(1 + KvBody.PLAYERS.size()), "the seat decides")
	b.queue_free()
