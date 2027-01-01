extends "res://tests/test_case.gd"
## Guns (chapter 59, S-07): rounds, loading one by one, where a bullet lands, what a gun does to people nearby.


func _body() -> KvBody:
	var b := KvBody.new()
	b.who = "arjun"
	add_child(b)
	return b


func _run(g: KvGun, s: float) -> void:
	for i in ceili(s / 0.02):
		g.step(0.02)


func test_rounds_go_out_and_in_one_by_one() -> void:
	var b := _body()
	b.hold("revolver")
	var g := KvGun.of("revolver", b, 2, 3)
	var said := []
	g.shot.connect(func() -> void: said.append("bang"))
	g.clicked.connect(func() -> void: said.append("click"))
	assert_true(g.pull(), "it answers in the same moment")
	assert_true(not g.pull(), "not twice in one moment")
	assert_eq(said, ["bang"])
	_run(g, 0.30)
	assert_eq(g.rounds, 1, "a finger that was much too early is forgotten")
	g.pull()                                 # a little early: remembered
	_run(g, 0.12)
	assert_eq(said, ["bang", "bang"])
	assert_eq(g.rounds, 0)
	_run(g, 0.4)
	assert_true(not g.pull())
	assert_eq(said[-1], "click")
	assert_eq(g.loading, "open", "and the hands begin by themselves")
	_run(g, 0.45 + 0.5)
	assert_eq(g.rounds, 1)
	assert_eq(g.spare, 2)
	assert_true(not g.pull(), "it has to be shut first")
	_run(g, 0.4)
	assert_eq(said[-1], "bang", "then it fires")
	_run(g, 0.4)
	g.reload()
	_run(g, 4.0)
	assert_eq([g.rounds, g.spare, g.loading], [2, 0, ""], "all that was there")
	assert_true(not g.reload(), "nothing left to load")
	b.free()


func test_nothing_is_lost_and_nothing_appears() -> void:
	var b := _body()
	b.hold("revolver")
	var g := KvGun.of("revolver", b, 6, 6)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	for i in 3000:
		match rng.randi() % 12:
			0, 1: g.pull()
			2: g.reload()
			3: g.aiming = not g.aiming
			4: if rng.randf() < 0.2: g.stop()
		g.step(0.033)
		assert_eq(g.rounds + g.spare + g.fired, 12)
		assert_true(g.rounds >= 0 and g.rounds <= 6 and g.spare >= 0)
	b.free()


func test_a_bullet_finds_the_nearest() -> void:
	var people := [["me", Vector3.ZERO, Vector3(0, 1.62, 0)], ["a", Vector3(0, 0, 10), Vector3(0, 1.62, 10)], ["b", Vector3(0, 0, 14), Vector3(0, 1.62, 14)]]
	var from := Vector3(0, 1.62, 0)
	var t := KvGuns.trace(null, from, Vector3(0, 0, 1), people, "me")
	assert_eq([t.who, t.part], ["a", "head"])
	assert_near(t.far, 9.87, 0.05)
	t = KvGuns.trace(null, from, (Vector3(0, 1.15, 10) - from).normalized(), people, "me")
	assert_eq([t.who, t.part], ["a", "body"])
	t = KvGuns.trace(null, from, (Vector3(0, 0.4, 10) - from).normalized(), people, "me")
	assert_eq([t.who, t.part], ["a", "legs"])
	t = KvGuns.trace(null, from, (Vector3(0.5, 1.2, 10) - from).normalized(), people, "me")
	assert_eq(t.who, "", "beside is beside")
	t = KvGuns.trace(null, from, Vector3(0, 0, -1), people, "me")
	assert_eq(t.who, "", "nobody behind")


func test_numbers_are_fair() -> void:
	for kind: String in KvGuns.KINDS:
		var k: Dictionary = KvGuns.KINDS[kind]
		assert_true(KvArms.KINDS.has(kind), "it can be held: " + kind)
		assert_true(int(k.holds) + int(k.spare) <= {"pistol": 30, "smg": 64, "ar": 90, "dmr": 30, "lmg": 120}.get(k["class"], 20), "rounds are few: " + kind)
		assert_true(KvGuns.hurts(kind, "head", 0.0) > KvGuns.hurts(kind, "body", 0.0))
		assert_true(KvGuns.hurts(kind, "body", 0.0) > KvGuns.hurts(kind, "legs", 0.0))
		assert_true(KvGuns.hurts(kind, "body", 500.0) > 0.0)
		assert_near(KvGuns.hurts(kind, "body", 5.0), k.body, 0.01)
	var rng := RandomNumberGenerator.new()
	for i in 300:
		assert_true(rad_to_deg(KvGuns.scatter(Vector3(0, 0, 1), 2.0, rng).angle_to(Vector3(0, 0, 1))) <= 2.01)


func test_the_circle() -> void:
	var b := _body()
	b.hold("revolver")
	var g := KvGun.of("revolver", b, 6, 0)
	var still := g.spread(0.0, 0.0)
	assert_true(g.spread(3.0, 0.0) > still, "walking is worse")
	assert_true(g.spread(0.0, 1.0) > still, "cold hands are worse")
	assert_true(g.spread(0.0, 0.0, 2) < g.spread(0.0, 0.0, 1) and g.spread(0.0, 0.0, 1) < still, "low is calmer, lying is calmest")
	g.pull()
	assert_true(g.spread(0.0, 0.0) > still, "one after another is worse")
	g.aiming = true
	_run(g, 3.0)
	assert_near(g.spread(0.0, 0.0), KvGuns.KINDS.revolver.ads, 0.01, "over the sights, calm: where they point")
	b.free()


func test_sounds_are_there() -> void:
	KvGuns.warm()
	for w: String in ["shot", "chip", "past", "click", "open", "round", "shut"]:
		var d := KvGuns.sound(w).data
		var most := 0
		for i in range(0, d.size(), 2):
			most = maxi(most, absi(d.decode_s16(i)))
		assert_true(most > 4000 and most <= 32000, "%s %d" % [w, most])


## A flash is still there after one very long picture.
func test_a_slow_phone_sees_the_flash() -> void:
	var g := KvGuns.new()
	add_child(g)
	g.shots.set_process(false)
	g._flash(Vector3.ZERO, Vector3.FORWARD, 1.0)
	g.shots._process(0.2)
	assert_true(g.shots._flames[0].flame.visible and g.shots._flames[0].light.visible, "one long picture must not put it out")
	for i in 4:
		g.shots._process(0.2)
	assert_true(g.shots._flames.all(func(f: Dictionary) -> bool: return not f.flame.visible and not f.light.visible), "and then it is out")
	g.queue_free()


## Aim, recoil and the arm are soft at both ends, and the same with 30 pictures a second as with 120 (D-1865).
func test_aiming_and_firing_are_smooth_at_every_frame_rate() -> void:
	var at_ := {}
	for hz: int in [30, 60, 120]:
		var g := KvGun.of("revolver", null, 6, 6)
		g.aiming = true
		var was := 0.0
		var v := 0.0
		var worst := 0.0
		for i in int(0.6 * hz):
			g.step(1.0 / hz)
			worst = maxf(worst, absf(g.ads - was - v) * hz * hz / 3600.0)
			v = g.ads - was
			was = g.ads
			if i == int(0.2 * hz) - 1:
				at_[hz] = g.ads
		assert_true(g.ads > 0.99, "it arrives at %d" % hz)
		assert_true(worst < 0.05, "no jolt at %d: %.3f" % [hz, worst])
		assert_true(g.pull(), "and the finger never waits for it")
		assert_eq(g.kick, 0.0, "the hand moves after the shot, not before it")
		g.step(1.0 / hz)
		assert_true(g.kick > 0.3, "but within one picture you see it")
	assert_near(at_[30], at_[120], 0.10, "as fast on a slow phone")


func test_an_automatic_gun_fires_as_long_as_the_finger_stays() -> void:
	var counts := []
	for fps: float in [30.0, 60.0]:
		var g := KvGun.of("bagula", null, 24, 24)
		g.up = 1.0
		g.held = true
		var n := 0
		var way := Vector2.ZERO
		for i in int(fps):
			var was := g.rounds
			g.step(1.0 / fps)
			n += was - g.rounds
			if was != g.rounds:
				way += g.throws()
		counts.append(n)
		assert_true(way.y > 6.0 and absf(way.x) < way.y, "it climbs in a way one can learn: %s" % way)
		g.held = false
		g.step(0.2)
		var left := g.rounds
		g.step(0.2)
		assert_eq(g.rounds, left, "the finger is gone")
	assert_true(absi(counts[0] - counts[1]) <= 1 and counts[0] >= 10, "as fast on every phone: %s" % [counts])


func test_a_burst_over_the_net_loses_no_shot_and_wins_no_speed() -> void:
	var g := KvGun.of("bagula", null, 24, 0)
	for burst in 4:                          # three at once, then nothing for a while
		for i in 3:
			g.owe()
		for i in 12:
			g.step(1.0 / 30.0)
	assert_eq(g.fired, 12, "all of them")
	var c := KvGun.of("bagula", null, 24, 0)
	for i in 30:                             # somebody who sends thirty in a second
		c.owe()
		c.step(1.0 / 30.0)
	assert_true(c.fired <= 12, "%d in a second" % c.fired)


## Quick taps are as fast on a slow phone as on a fast one (measured before: 7 % slower with 30 pictures a second).
func test_taps_are_as_fast_on_every_phone() -> void:
	for kind: String in ["revolver", "vesper", "longshot"]:
		var n := {}
		for fps: int in [30, 120]:
			var g := KvGun.of(kind, null, KvGun.holds_of(kind, 0), 0)
			var t := 0.0
			while g.rounds > 0 and t < 9.0:
				if int(t * fps + 0.5) % maxi(fps / 30, 1) == 0:
					g.pull()
				g.step(1.0 / fps)
				t += 1.0 / fps
			n[fps] = t
		assert_near(n[30], n[120], 0.035 * n[120], "%s %s" % [kind, n])


func test_one_or_many() -> void:
	var g := KvGun.of("kestrel", null, 30, 60)
	g.single = true
	g.pull()
	g.held = true
	_run(g, 1.0)
	assert_eq(g.rounds, 29, "one for each touch")
	g.single = false
	_run(g, 1.0)
	assert_true(g.rounds <= 20, "and now it goes on")
	for kind: String in KvGuns.KINDS:
		assert_true(not KvGuns.KINDS[kind].has("one") or KvGuns.KINDS[kind].has("auto"), kind)
		assert_true(KvGuns.KINDS[kind]["class"] in ["pistol", "smg", "ar", "dmr", "sr", "lmg", "shotgun"], kind)


func test_a_longer_and_a_quicker_magazine() -> void:
	var g := KvGun.of("kestrel", null, 0, 90, KvGun.LONG_MAG)
	g.reload()
	_run(g, 3.0)
	assert_eq([g.rounds, g.spare], [40, 50])
	var s := {}
	for x: int in [0, KvGun.QUICK_MAG]:
		g = KvGun.of("kestrel", null, 0, 90, x)
		g.reload()
		s[x] = 0.0
		while g.loading != "":
			g.step(0.01)
			s[x] += 0.01
	assert_near(s[KvGun.QUICK_MAG] / s[0], 0.7, 0.03)
	assert_eq(KvGun.holds_of("rifle", KvGun.LONG_MAG), 5, "nothing hangs under a rifle with a bolt")
	var n := KvGuns.make("kestrel", 3)
	assert_true(n.has_node("Magazine/Loop"), "one sees it")
	n.free()


## Both hands are where they belong, on every gun: carried, aimed; and while it's loaded the magazine is in the left one.
func test_hands_hold_every_gun() -> void:
	var b := _body()
	var at := Vector3.ZERO
	for kind: String in KvGuns.KINDS:
		b.hold(kind)
		var g := KvGun.of(kind, b, 3, 30)
		for how: String in ["low", "aimed", "loaded"]:
			g.aiming = how == "aimed"
			if how == "loaded":
				g.rounds = 1
				g.reload()
			var worst := 0.0
			for i in 40:
				g.step(1.0 / 60.0)
				g.pose(at, 0.0, at + Vector3(0, 1.62, 0.10), Vector3(0, 0, 1))
				b.move(1.0 / 60.0, at, 0.0, Vector3.ZERO)
				if i > 25:
					worst = maxf(worst, (b.global_transform * b._palm).distance_to(b.held_at))
			assert_true(worst < 0.03, "%s %s: the right hand is %.3f m beside it" % [kind, how, worst])
			g.stop()
	b.free()


## The quick look that saves most of the work never loses a hit (D-1998).
func test_the_quick_look_loses_no_hit() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 3
	var hits := 0
	for i in 3000:
		var feet := Vector3(dice.randf_range(-3, 3), dice.randf_range(-1, 1), dice.randf_range(2, 30))
		var head := feet + Vector3(dice.randf_range(-0.9, 0.9), dice.randf_range(0.2, 1.65), dice.randf_range(-0.9, 0.9))
		var way := (feet.lerp(head, dice.randf()) + Vector3(dice.randfn(0, 0.25), dice.randfn(0, 0.25), 0)).normalized()
		var near := false
		for b: Array in [[head, head + Vector3.UP * 0.03, 0.135], [feet.lerp(head, 0.55), feet.lerp(head, 0.86), 0.215], [feet + Vector3.UP * 0.1, feet.lerp(head, 0.5), 0.15]]:
			var c := Geometry3D.get_closest_points_between_segments(Vector3.ZERO, way * 120.0, b[0], b[1])
			near = near or c[0].distance_to(c[1]) <= b[2]
		assert_eq(KvGuns.trace(null, Vector3.ZERO, way, [["p", feet, head]], "me").who == "p", near, "person %d" % i)
		hits += int(near)
	assert_true(hits > 500, "enough of them were hit: %d" % hits)
