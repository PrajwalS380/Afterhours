extends "res://tests/test_case.gd"
## The sounds of the island (AD-3): nothing crackles, nothing rings, no loop has a seam, nothing comes back so that one hears it.

const DIR := "res://game/kv/sound/island/"


func _names() -> Array:
	var out := []
	for f in ResourceLoader.list_directory(DIR):
		if f.ends_with(".wav"):
			out.append(f.get_basename())
	return out


## The sound as it comes out of the import, −1…1.
func _floats(name_: String, from := 0.0, s := 100.0) -> PackedFloat32Array:
	var w := KvGrounds.sound(name_)
	var p := w.instantiate_playback()
	p.start(from)
	var out := PackedFloat32Array()
	var n := int(minf(s, w.get_length() - from) * AudioServer.get_mix_rate())
	for v: Vector2 in p.mix_audio(1.0, n):
		out.append(v.x)
	return out


func test_all_of_it_is_there_and_small() -> void:
	var names := _names()
	var bytes := 0
	for n: String in names:
		var f := FileAccess.open(DIR + n + ".wav", FileAccess.READ)
		bytes += f.get_length() if f else 0
	assert_true(bytes < 3_000_000, "%.2f MB" % (bytes / 1e6))
	for kind: String in KvGrounds.OF:
		assert_true(KvGrounds.DB.has(kind), kind)
		for i in KvGrounds.TAKES:
			assert_true("%s_%d" % [kind, i] in names, "%s %d" % [kind, i])
	assert_eq(KvGrounds.OF.size(), KvGroundPlan.UNDER_FOOT.size(), "one for each ground")


func test_nothing_crackles() -> void:
	for n: String in _names():
		var a := _floats(n)
		var top := 0.0
		for v in a:
			top = maxf(top, absf(v))
		assert_true(top > 0.15 and top < 0.97, "%s: loud enough, never cut: %.2f" % [n, top])
		if n.begins_with("palms") or n == "sea_bed":
			continue
		assert_true(absf(a[0]) < 0.06 and absf(a[-1]) < 0.02, "%s begins and ends quietly: %.3f %.3f" % [n, a[0], a[-1]])


## Played on past its end, a loop makes no jump there that is larger than any other in it.
func test_loops_have_no_seam() -> void:
	for n: String in ["palms_0", "palms_1", "sea_bed"]:
		var w := KvGrounds.loop(n)
		assert_eq(w.loop_mode, AudioStreamWAV.LOOP_FORWARD)
		assert_near(w.loop_end, w.get_length() * w.mix_rate, 2.0, n)
		var p := w.instantiate_playback()
		p.start(0.0)
		var rate := AudioServer.get_mix_rate()
		var a := p.mix_audio(1.0, int((w.get_length() + 1.0) * rate))
		var seam := int(w.get_length() * rate)
		var most := 0.0
		var there := 0.0
		for i in range(200, a.size()):
			var d := absf(a[i].x - a[i - 1].x)
			if absi(i - seam) < 300:
				there = maxf(there, d)
			else:
				most = maxf(most, d)
		assert_true(there > 0.0 and there <= most, "%s: %.3f at the seam, %.3f elsewhere" % [n, there, most])


func test_no_step_twice_in_a_row() -> void:
	for kind: String in KvGrounds.OF:
		var was: AudioStream = null
		var seen := {}
		for i in 60:
			var now := KvGrounds.take(kind)
			assert_true(now != was, kind)
			was = now
			seen[now] = true
		assert_eq(seen.size(), KvGrounds.TAKES, kind + ": all of them come")


## Each ground can be told from the others: soft ones are quiet, and none is as bright as another and as loud.
func test_grounds_differ() -> void:
	assert_true(KvGrounds.DB.sand < KvGrounds.DB.grass and KvGrounds.DB.grass < KvGrounds.DB.red and KvGrounds.DB.red < KvGrounds.DB.pebbles, "sand hides you, pebbles give you away")
	var seen := []
	for kind: String in KvGrounds.OF:
		var bright := 0.0
		for i in KvGrounds.TAKES:
			var a := _floats("%s_%d" % [kind, i])
			var d := 0.0
			var s := 0.0
			for k in range(1, a.size()):
				d += (a[k] - a[k - 1]) ** 2
				s += a[k] ** 2
			bright += sqrt(d / s) / KvGrounds.TAKES
		seen.append([kind, bright])
	seen.sort_custom(func(a: Array, b: Array) -> bool: return a[1] < b[1])
	print("  brightness: ", seen)
	assert_eq(seen[0][0], "marsh", "mud is the dullest")
	assert_true(seen[-1][1] > 2.0 * seen[0][1], "and the brightest is far from it")


func test_what_lies_under_a_foot() -> void:
	var g := KvGroundPlan.the()
	var seen := {}
	for x in range(int(KvGroundPlan.X0), int(KvGroundPlan.X0 + KvGroundPlan.SIZE), 9):
		for z in range(int(KvGroundPlan.Z0), int(KvGroundPlan.Z0 + KvGroundPlan.SIZE), 9):
			if KvGroundPlan.beyond(x, z) and g.off_shore(x, z) < 1.5:
				var at := Vector3(x, g.level(x, z), z)
				seen[KvGrounds.under(at, 0.0)] = true
				assert_false(KvGrounds.under(at, 1.0) in ["straw", "pans"], "the rain has laid it down")
	for kind: String in KvGrounds.OF + ["water_ankle"]:
		assert_true(seen.has(kind), "%s lies somewhere" % kind)


func _box(at: Vector3, size: Vector3) -> StaticBody3D:
	var b := StaticBody3D.new()
	var c := CollisionShape3D.new()
	c.shape = BoxShape3D.new()
	c.shape.size = size
	b.add_child(c)
	add_child(b)
	b.global_position = at
	return b


func _room(at: Vector3, wide: float, high: float) -> Array:
	return [_box(at + Vector3(0, -0.1, 0), Vector3(wide, 0.2, wide)), _box(at + Vector3(0, high, 0), Vector3(wide, 0.2, wide)), _box(at + Vector3(wide / 2, high / 2, 0), Vector3(0.2, high, wide)),
		_box(at + Vector3(-wide / 2, high / 2, 0), Vector3(0.2, high, wide)), _box(at + Vector3(0, high / 2, wide / 2), Vector3(wide, high, 0.2)), _box(at + Vector3(0, high / 2, -wide / 2), Vector3(wide, high, 0.2))]


func test_a_room_sounds_like_its_size() -> void:
	var all := _room(Vector3(0, 500, 0), 3.5, 2.8) + _room(Vector3(60, 500, 0), 16.0, 7.0) + [_box(Vector3(120, 499.9, 0), Vector3(40, 0.2, 40))]
	await get_tree().physics_frame
	await get_tree().physics_frame
	var space := get_viewport().world_3d.direct_space_state
	var small := KvRoomSound.measure(space, Vector3(0, 501.6, 0))
	var hall := KvRoomSound.measure(space, Vector3(60, 501.6, 0))
	var out := KvRoomSound.measure(space, Vector3(120, 501.6, 0))
	assert_eq([small.open, hall.open], [0.0, 0.0])
	assert_true(hall.size > small.size * 2.5, "%.1f m and %.1f m" % [small.size, hall.size])
	assert_true(KvRoomSound.echo(hall) > KvRoomSound.echo(small) * 1.5 and KvRoomSound.echo(small) > 0.04, "a hall answers more than a chamber")
	assert_eq(KvRoomSound.echo(out), 0.0, "nothing twangs in the open")
	all.append_array([_box(Vector3(182, 504, 0), Vector3(0.4, 9, 40)), _box(Vector3(185, 504, 0), Vector3(0.4, 9, 40)), _box(Vector3(183, 499.9, 0), Vector3(6, 0.2, 40))])
	await get_tree().physics_frame
	await get_tree().physics_frame
	assert_eq(KvRoomSound.echo(KvRoomSound.measure(space, Vector3(183.5, 501.6, 0))), 0.0, "nor in a lane between high walls (D-1869)")
	var r := KvRoomSound.new()
	for i in 60:
		r.step(1.0 / 30.0, space, Vector3(60, 501.6, 0), [])
	r.on(KvStepSound.BUS)
	var b := AudioServer.get_bus_index(KvStepSound.BUS)
	assert_true(AudioServer.is_bus_effect_enabled(b, 0) and AudioServer.get_bus_effect(b, 0) is AudioEffectReverb)
	var many := AudioServer.get_bus_effect_count(b)
	for i in 120:
		r.step(1.0 / 30.0, space, Vector3(120, 501.6, 0), [])
		r.on(KvStepSound.BUS)
	assert_false(AudioServer.is_bus_effect_enabled(b, 0), "outside it is off")
	assert_eq(AudioServer.get_bus_effect_count(b), many, "and only ever one")
	for x: Node in all:
		x.queue_free()
	await get_tree().physics_frame


func test_a_far_shot_comes_back_from_the_fronts() -> void:
	var o := Vector3(0, 700, 0)              # a street 80 m long, two rows of houses, and one across it between them
	var all := [_box(o + Vector3(40, 5, 8), Vector3(120, 10, 2)), _box(o + Vector3(40, 5, -8), Vector3(120, 10, 2))]
	await get_tree().physics_frame
	await get_tree().physics_frame
	var space := get_viewport().world_3d.direct_space_state
	var ear := o + Vector3(0, 1.6, 2)
	var gun := o + Vector3(70, 1.6, 0)
	var f := KvFarShot.fronts(space, gun, ear)
	assert_true(f.size() >= 1 and f.size() <= KvFarShot.MOST, "%d fronts answer" % f.size())
	for e: Dictionary in f:
		assert_true(e.far > gun.distance_to(ear) + 5.9 and absf(absf(e.at.z) - 7.0) < 0.5, "from a front, and later: %s" % e)
	var k := KvFarShot.new()
	add_child(k)
	assert_eq(k.heard("p1", gun, ear, 1.0), 0.0, "nothing between")
	var waits := k._later.size()
	assert_true(waits >= 1)
	k.heard("p1", gun, ear, 1.0)
	assert_eq(k._later.size(), waits, "a burst has one answer")
	assert_eq(k.heard("p2", ear + Vector3(6, 0, 0), ear, 1.0), 0.0)
	assert_eq(k._later.size(), waits, "so near no front is needed")
	all.append(_box(o + Vector3(35, 5, 0), Vector3(4, 10, 14)))
	await get_tree().physics_frame
	await get_tree().physics_frame
	assert_eq(k.heard("p3", gun, ear, 1.0), 1.0, "a house between makes it dull")
	k.free()
	for x: Node in all:
		x.queue_free()
	await get_tree().physics_frame
