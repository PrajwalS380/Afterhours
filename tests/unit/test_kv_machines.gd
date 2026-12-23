extends "res://tests/test_case.gd"
## K-23: the first machines of chapter 50, and the tram that passes.

const LIMIT := {"gun": {"strong": 28000, "middle": 18000, "weak": 9000, "other": 4000, "far": 600},
	"bicycle": {"near": 14000, "middle": 5000, "far": 800}, "hand_cart": {"near": 10000, "middle": 4000, "far": 600}}
const TRAM := {"near": 60000, "middle": 20000, "far": 3000}
const SIZE := {"vesper_9": 0.190, "old_constable": 0.245, "bicycle": 1.80, "hand_cart": 2.20}      # metres, longest side


func _triangles(what: String, level: String) -> int:
	var m: Mesh = load(KvMachine.DIR + "shapes/%s_%s.res" % [what, level])
	var n := 0
	for i in m.get_surface_count():
		n += (m.surface_get_arrays(i)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
	return n


func test_sizes_and_triangles_are_those_of_chapter_50() -> void:
	var table := KvMachine.table()
	for n: String in SIZE:
		assert_true(absf(float(table[n].long) - SIZE[n]) < SIZE[n] * 0.02, "%s is %.3f m long" % [n, table[n].long])
		var most: Dictionary = LIMIT.get(n, LIMIT.gun)
		for l: String in most:
			var t := _triangles(n, l)
			assert_true(t <= most[l], "%s %s has %d triangles" % [n, l, t])
	for l: String in TRAM:
		var all := 2 * _triangles("tram_half", l) + 2 * _triangles("tram_bogie", l) + _triangles("tram_pole", l) + (2 * _triangles("tram_inside", l) if l == "near" else 0)
		assert_true(all <= TRAM[l], "the tram, %s, has %d triangles" % [l, all])


func test_no_file_is_over_200_kb() -> void:
	for f in DirAccess.get_files_at(KvMachine.DIR + "shapes"):
		if f.ends_with(".res"):
			assert_true(FileAccess.get_file_as_bytes(KvMachine.DIR + "shapes/" + f).size() <= 204800, f)


func test_every_version_has_the_same_parts() -> void:
	for n: String in KvMachine.table():
		var told: Dictionary = KvMachine.table()[n]
		for l: String in told.triangles:
			var m: Mesh = load(KvMachine.DIR + "shapes/%s_%s.res" % [n, l])
			var most := 0
			for i in m.get_surface_count():
				for b in m.surface_get_arrays(i)[Mesh.ARRAY_BONES]:
					most = maxi(most, b)
			assert_true(most < told.parts.size(), "%s %s asks for part %d of %d" % [n, l, most, told.parts.size()])


func test_you_see_how_many_rounds_are_left() -> void:
	for q: Array in [["vesper_9", 15], ["old_constable", 6]]:
		var gun := KvMachine.make(q[0], "middle")
		assert_eq(gun.capacity(), q[1])
		for left: int in [q[1], 3, 0]:
			gun.load_with(left, left > 0)
			var seen := 0
			for i in range(1, q[1] + 1):
				seen += 1 if gun.skeleton.get_bone_pose_scale(gun.parts["round_%d" % i]).x > 0.5 else 0
			assert_eq(seen, left, "%s shows %d rounds" % [q[0], seen])
		gun.free()


func test_the_sights_look_where_the_barrel_points() -> void:
	for n: String in ["vesper_9", "old_constable"]:
		var gun := KvMachine.make(n, "middle")
		var line := gun.place("sight_front").origin - gun.place("sight_back").origin
		assert_true(rad_to_deg(line.angle_to(Vector3.FORWARD)) < 0.6, "%s: %.2f degrees off" % [n, rad_to_deg(line.angle_to(Vector3.FORWARD))])
		assert_true(absf(line.x) < 0.0005, n)
		gun.free()


func test_a_place_goes_with_its_part() -> void:
	var b := KvMachine.make("bicycle", "far")
	var was := b.place("lamp").origin
	b.move("fork", 1.0)
	assert_true(b.place("lamp").origin.distance_to(was) > 0.05, "%s %s" % [was, b.place("lamp").origin])
	b.move("front_wheel", 3.25)                               # wheels turn on and on
	assert_near(b.share.front_wheel, 3.25, 0.001)
	b.move("fork", 7.0)
	assert_near(b.share.fork, 1.0, 0.001)
	b.free()


# --- the line ---------------------------------------------------------------------------------------------------------------------

func _line() -> KvTramLine:
	var lane := KvLane.new()
	lane.plan = KvLanePlan.make()
	var l := KvTramLine.new()
	l.setup(lane)
	lane.free()
	return l


func test_a_tram_comes_every_six_minutes_stops_and_goes() -> void:
	var l := _line()
	var trams := 0
	var stood := 0.0
	var fastest := 0.0
	var hurt := 0.0
	var before := 0.0
	var was := KvTramLine.AWAY
	const DT := 1.0 / 30.0
	for k in int(15 * 60 / DT):
		l.minute = k * DT / 60.0
		l.step(DT)
		if l.state != was:
			if was == KvTramLine.AWAY:
				trams += 1
				assert_true(absf(fposmod(l.minute - KvTramLine.FIRST, KvTramLine.EVERY)) < 0.01)
				before = l.speed
			was = l.state
		if l.state == KvTramLine.STOPS:
			stood += DT
			assert_true(absf(l.at) < 0.4, "stands at %.2f" % l.at)
		elif l.state != KvTramLine.AWAY:
			if l.doors > 0.0 and l.speed > 0.1:
				hurt += 1
			assert_true(absf(l.speed - before) <= 0.12, "jerks")
			var nose := l.at + KvTramLine.HALF_LONG
			if nose > -KvTramLine.GATE and l.at < KvTramLine.GATE:
				assert_true(l.gates > 0.9, "goes through a shut gate")
		before = l.speed
		fastest = maxf(fastest, l.speed)
	assert_eq(trams, 3)
	assert_eq(hurt, 0.0, "it drives with open doors")
	assert_near(stood, 3 * KvTramLine.STANDS, 1.0)
	assert_true(fastest * 3.6 <= 40.0 and fastest > 4.0, "%.1f km/h" % (fastest * 3.6))
	l.free()


func test_it_stays_on_the_rails_and_clear_of_the_gate_posts() -> void:
	var l := _line()
	for s: float in [1.0, -1.0]:
		l.side = s
		l.at = -44.0
		while l.at < 44.0:
			l._place()
			for i in 2:
				var p := l.body.transform * Vector3(0, 0, -KvTram.BOGIE if i == 0 else KvTram.BOGIE)
				var rail := KvTramLine.point((l.at + (KvTram.BOGIE if i == 0 else -KvTram.BOGIE)) * s)
				assert_true(p.distance_to(rail.origin) < 0.08, "off the rails by %.2f at %.1f" % [p.distance_to(rail.origin), l.at])
			for c: Vector3 in [Vector3(1.2, 0, -6.6), Vector3(-1.2, 0, -6.6), Vector3(1.2, 0, 6.6), Vector3(-1.2, 0, 6.6), Vector3(1.2, 0, 0), Vector3(-1.2, 0, 0)]:
				var p := l.body.transform * c
				if absf(absf(p.z) - KvTramLine.GATE) < 0.25:
					assert_true(absf(p.x) < 1.88, "touches the gate post: %.2f" % p.x)
			l.at += 0.1
	l.free()


func test_it_brakes_for_somebody_on_the_rails() -> void:
	var l := _line()
	var person: Array[Vector3] = [Vector3(KvTramLine.X, l.level_, -10.0)]
	var rings := [0]
	l.rang.connect(func() -> void: rings[0] += 1)
	l.people = func() -> Array: return person
	l.minute = KvTramLine.FIRST
	var least := INF
	for k in 30 * 70:
		l.step(1.0 / 30.0)
		if l.state != KvTramLine.AWAY:
			var q := l.body.transform.affine_inverse() * (person[0] - l.position)
			least = minf(least, -q.z - KvTramLine.HALF_LONG)
	assert_true(least > 0.8, "%.2f m from the person" % least)
	assert_true(l.state == KvTramLine.LEAVES and l.speed < 0.05, "it stands before them")
	assert_true(rings[0] > 3)
	person[0].x -= 4.0                                          # they go away
	for k in 30 * 30:
		l.step(1.0 / 30.0)
	assert_eq(l.state, KvTramLine.AWAY)
	l.free()


func test_at_3_17_it_stands_still() -> void:
	var l := _line()
	l.minute = KvTramLine.FIRST
	for k in 300:
		l.step(1.0 / 30.0)
	var was := l.body.transform
	l.still = true
	for k in 100:
		l.step(1.0 / 30.0)
	assert_eq(l.body.transform, was)
	l.free()


func test_a_wet_gun_steams_after_twenty_shots() -> void:
	var gun := KvMachine.make("vesper_9", "middle")
	var tree := Engine.get_main_loop() as SceneTree
	await tree.process_frame
	tree.root.add_child(gun)
	gun.wet(1.0)
	for k in 5:
		gun.shot()
	gun._process(0.03)
	assert_true(gun._steam == null, "five shots don't make it steam")
	for k in 16:
		gun.shot()
	gun._process(0.03)
	assert_true(gun._steam != null and gun._steam.emitting)
	for k in 60:
		gun._process(1.0)
	assert_true(not gun._steam.emitting and not gun.is_processing(), "it is cold again")
	gun.free()
	gun = KvMachine.make("vesper_9", "middle")                # a dry one doesn't
	for k in 21:
		gun.shot()
	gun._process(0.03)
	assert_true(gun._steam == null)
	gun.free()
