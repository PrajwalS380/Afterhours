extends "res://tests/test_case.gd"
## What a mountain does (K-44): snow that comes down, stones, ice that breaks. The same for everybody, from the seed and the clock.

const LINE := [Vector3(0, 60, -90), Vector3(4, 40, -50), Vector3(0, 12, 0), Vector3(-6, 0, 40), Vector3(-6, 0, 70)]


func _line() -> PackedVector3Array:
	return PackedVector3Array(LINE)


func _ground(_x: float, z: float) -> float:
	for i in range(1, LINE.size()):
		if z <= LINE[i].z:
			return lerpf(LINE[i - 1].y, LINE[i].y, clampf(inverse_lerp(LINE[i - 1].z, LINE[i].z, z), 0.0, 1.0))
	return LINE[-1].y


func test_an_avalanche_warns_then_runs_and_comes_to_rest() -> void:
	var l := _line()
	var end := KvAvalanche.far(l)
	assert_between(KvAvalanche.WARNS, 1.5, 4.0, "chapter 64, rule 5")
	assert_eq(KvAvalanche.front(l, KvAvalanche.WARNS), 0.0)
	var was := 0.0
	var fastest := 0.0
	for i in 600:
		var f := KvAvalanche.front(l, i * 0.05)
		assert_true(f >= was - 0.0001, "never back")
		fastest = maxf(fastest, (f - was) * 20.0)
		was = f
	assert_between(fastest, 20.0, 30.0)
	assert_near(was, end, 0.5)
	var p := Vector3(0, 12, 0)
	var d := LINE[0].distance_to(LINE[1]) + LINE[1].distance_to(LINE[2])
	var s := 0.0
	while KvAvalanche.front(l, s) < d + 5.0:
		assert_eq(KvAvalanche.push(l, 9.0, p, s) if KvAvalanche.front(l, s) < d else Vector3.ZERO, Vector3.ZERO, "nobody is pushed before it's there")
		s += 0.1
	assert_true(KvAvalanche.push(l, 9.0, p, s).length() > 15.0)
	assert_eq(KvAvalanche.push(l, 9.0, p + Vector3(12, 0, 0), s), Vector3.ZERO, "to the side it's safe")
	assert_eq(KvAvalanche.push(l, 9.0, p, 40.0), Vector3.ZERO, "it lies still in the end")


func test_stones_say_the_same_everywhere_and_touch_the_ground() -> void:
	var a := KvStones.new()
	add_child(a)
	a.on(_line(), 5.0, 9, _ground)
	var b := KvStones.new()
	add_child(b)
	b.on(_line(), 5.0, 9, _ground)
	assert_eq(a.lands, b.lands)
	var first := INF
	for l: Array in a.lands:
		if l[2] > 0.3:
			first = minf(first, l[0])
		assert_near(l[1].y, _ground(l[1].x, l[1].z) + l[2] * 0.42, 0.001)
	assert_between(first, 1.5, 4.0, "small ones click before a big one comes")
	var hit := 0
	for i in 400:
		var s := i * 0.05
		for k in a._hops.size():
			var w := a._where(k, s)
			assert_true(w[0].y > _ground(w[0].x, w[0].z) - 0.6, "never far inside the ground")
		if a.hits(Vector3(0, 13, 0), s, 2.0):
			hit += 1
	assert_true(hit > 0 and hit < 200, "they come past, with room between them: %d" % hit)
	a.queue_free()
	b.queue_free()


func test_ice_cracks_first_and_stays_open() -> void:
	assert_between(KvIceHole.BREAKS, 1.5, 4.0)
	assert_false(KvIceHole.open(Vector3.ZERO, 1.8, Vector3(1, 0, 0), KvIceHole.BREAKS - 0.1))
	assert_true(KvIceHole.open(Vector3.ZERO, 1.8, Vector3(1, 0, 0), KvIceHole.BREAKS + 500.0))
	assert_false(KvIceHole.open(Vector3.ZERO, 1.8, Vector3(2, 0, 0), 9.0))
	var h := KvIceHole.new()
	add_child(h)
	h.on(Vector3.ZERO, 4)
	h.stand(1.0)
	assert_false(h.plates.visible)
	h.stand(3.0)
	assert_true(h.plates.visible)
	h.queue_free()


func test_tracks_are_one_draw_and_the_oldest_goes() -> void:
	var t := KvTracks.new()
	add_child(t)
	var many := t.multimesh.instance_count
	for i in many + 5:
		t.boot(Vector3(i, 0, 0), 0.0, i % 2 == 0)
	assert_eq(t.multimesh.visible_instance_count, many)
	assert_near(t.spots[4].x, many + 4.0, 0.01)
	assert_near(t.spots[5].x, 5.0, 0.01)
	t.wipe(func(p: Vector3) -> bool: return p.x < 8.0)         # the snow there fell in: no step hangs in the air
	assert_eq(t.spots[5], Vector3.INF)
	assert_eq(t.spots[7], Vector3.INF)
	assert_near(t.spots[8].x, 8.0, 0.01)
	assert_near(t.spots[4].x, many + 4.0, 0.01)
	t.queue_free()


func test_all_of_it_can_be_heard() -> void:
	for a: AudioStreamWAV in [KvAvalanche.sound("crack"), KvAvalanche.sound("roar"), KvStones.sound("click"), KvStones.sound("knock"), KvStones.sound("slam"), KvIceHole.sound("sing"), KvIceHole.sound("crack"), KvIceHole.sound("break"), KvCrevasse.sound("whump"), KvCrevasse.sound("falls")]:
		var top := 0
		for i in range(0, a.data.size(), 2):
			top = maxi(top, absi(a.data.decode_s16(i)))
		assert_between(top, 25000, 32767)
		assert_true(a.get_length() < 6.1)
