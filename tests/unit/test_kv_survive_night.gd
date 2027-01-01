extends "res://tests/test_case.gd"
## The first survival level in the real lane (chapter 58, S-02 to S-06, S-09).

func _night() -> KvSurviveNight:
	KvSurviveNight.level = 1
	KvSurviveNight.tries = 0
	KvSurviveNight.opening_wanted = false
	KvSurvivor.far_m = -1.0
	var n := KvSurviveNight.new()
	n.seed_ = 2
	add_child(n)
	return n


func _end(n: KvSurviveNight) -> void:
	KvSurvivor.far_m = 40.0
	n.queue_free()
	await get_tree().process_frame


func _s(seconds: float) -> void:
	for i in int(seconds * 30.0):
		await get_tree().physics_frame


func test_you_wake_with_nothing_and_find_a_coat() -> void:
	var n := _night()
	assert_eq(n.others.size(), 11)
	assert_true(n.walker.look.coat == null, "you have nothing")
	assert_false(n.walker.screen.enabled, "first the eyes open")
	await _s(KvSurviveNight.LYING_S + 0.3)
	assert_true(n.walker.screen.enabled)
	assert_true(n.feel.lids < 0.001, "the eyes are open")
	var c: Dictionary = n.clothes.hang[0]
	n.walker.place(Vector3(c.at.x, n.lane.plan.level(c.at.x, c.at.z) + 0.05, c.at.z + 0.7), 0.0)
	await _s(0.4)
	assert_eq(str(n.walker.screen.hand.chosen.get("id", "")), "coat/0", "the button offers it")
	n._done(n.walker.screen.hand.chosen)
	assert_eq(n.wear, "cotton")
	assert_eq(n.deeds.coats, 1, "the week's task counts it")
	assert_true(n.walker.look.coat != null)
	assert_eq(n.walker.needs.coat, KvClothes.KEEPS.cotton)
	await _end(n)


func test_a_roof_that_came_down_is_none() -> void:
	var n := _night()
	var p := KvShelters.world(KvShelters.of("S3")[5], n.lane.plan)
	assert_eq(KvShelters.at(p), "S3")
	assert_eq(n.shelters.around(p, {}).roof, 1.0)
	n.rules.shelters.S3.fails_at = n.rules.t + 61.0
	n.rules.t += 0.0
	n.speed = 20.0
	var stages := {}
	for i in 100:
		await get_tree().physics_frame
		stages[n.shelters.here.S3.stage] = true
	assert_true(stages.has(1) and stages.has(2) and stages.has(3) and stages.has(4), "three signs, then it falls: %s" % [stages])
	assert_eq(n.shelters.around(p, {"walls": 1.0}).roof, 0.25)
	await _end(n)


func test_a_blow_counts_when_the_hand_arrives() -> void:
	var n := _night()
	await _s(KvSurviveNight.LYING_S + 0.2)
	var o: KvSurvivor = n.others.p0
	o._think_in = 99.0
	var at := KvShelters.world(Vector2(74, 0), n.lane.plan) + Vector3(0, 0.05, 0)
	n.walker.place(at, -PI / 2)
	n.walker.facing = PI / 2
	o.place(at + Vector3(1.0, 0, 0), 0.0)
	assert_true(n.fists.blow(false))
	assert_eq(n.rules.people.p0.life, 100.0, "not when the finger touches")
	assert_false(n.fists.blow(true), "one after the other")
	await _s(0.6)
	assert_eq(n.rules.people.p0.life, 100.0 - KvFists.QUICK.hurt)
	assert_eq(o.foe, "me")
	o.place(at + Vector3(2.4, 0, 0), 0.0)
	n.fists.blow(false)
	await _s(0.6)
	assert_eq(n.rules.people.p0.life, 100.0 - KvFists.QUICK.hurt, "too far away")
	await _end(n)


func test_the_last_door() -> void:
	var n := _night()
	await _s(KvSurviveNight.LYING_S + 0.2)
	var up := [0]
	n.over.connect(func(u: bool) -> void: up[0] = 1 if u else -1)
	var hall := n.hall.fire_at() + Vector3(0, 0.05, -3.0)
	n.walker.place(hall, PI)
	await _s(0.2)
	assert_eq(n.rules.people.me.state, "up", "before the storm it's only a cold hall")
	n.rules.t = n.rules.long * KvSurvive.STILL + 0.1
	await _s(0.2)
	assert_true(n.still())
	assert_eq(n.others.p1.process_mode, Node.PROCESS_MODE_DISABLED, "only you can move")
	n.rules.t = n.rules.long * KvSurvive.STILL + KvSurvive.STILL_S
	await _s(0.3)
	assert_eq(n.rules.people.me.state, "in")
	assert_true(n.hall.look.lit[0] > 0.9 and n.hall.look.lit[1] < 0.1, "a lamp for your place")
	n.rules.t = n.rules.long
	await _s(0.2)
	assert_eq(up[0], 1)
	await _end(n)


func test_warmth_kills_slowly_and_clothes_save() -> void:
	var minutes := func(kind: String, phase: String) -> float:
		var b := KvNeeds.new()
		var sky: Array = KvSurviveNight.SKY[phase]
		b.harsh = sky[4]
		b.coat = KvClothes.KEEPS[kind]
		b.wet = 90.0 if kind == "" else 10.0
		var s := 0.0
		while b.warmth > 0.0 and s < 1800.0:
			b.step(0.5, {"rain": sky[0], "wind": sky[1], "temperature": sky[2]})
			s += 0.5
		return s / 60.0
	var bare: float = minutes.call("", "first")
	assert_true(bare > 2.0 and bare < 4.5, "without a coat in the first wave: %.1f min" % bare)
	assert_true(minutes.call("", "storm") < 1.8, "in the great storm: %.1f min" % minutes.call("", "storm"))
	assert_true(minutes.call("wool", "first") > 2.0 * bare, "wool: %.1f min" % minutes.call("wool", "first"))
	assert_true(minutes.call("oilskin", "storm") > 2.0, "oilskin in the storm: %.1f" % minutes.call("oilskin", "storm"))


func test_slipping_aside_guarding_and_falling() -> void:
	var n := _night()
	await _s(KvSurviveNight.LYING_S + 0.2)
	var o: KvSurvivor = n.others.p0
	var at := KvShelters.world(Vector2(40, 0), n.lane.plan) + Vector3(0, 0.05, 0)
	for x: KvSurvivor in n.others.values():
		x._think_in = 99.0
		x.want = ""
	n.walker.place(at, -PI / 2)
	o.place(at + Vector3(1.0, 0, 0), PI / 2)
	o.facing = -PI / 2
	n._foe = "p0"
	n._foe_s = 9.0
	o.fists.blow(true)
	await _s(0.30)
	assert_true(o.fists.winding(), "you see it coming")
	n._flick(Vector2.RIGHT)
	await _s(0.35)
	assert_eq(n.rules.people.me.life, 100.0, "slipped aside")
	assert_true(o.fists.open_s > 0.0, "and the other is open")
	assert_false(o.fists.blow(false))
	n.walker.place(at, -PI / 2)
	o.place(at + Vector3(1.0, 0, 0), PI / 2)
	o.facing = -PI / 2
	await _s(1.0)
	o.fists.blow(true)
	await _s(0.1)
	n._flick(Vector2.DOWN)
	assert_true(n.fists.guard)
	await _s(0.6)
	assert_near(n.rules.people.me.life, 100.0 - KvFists.HEAVY.hurt * KvFists.GUARDED, 0.2)
	assert_true(absf(angle_difference(n.walker.facing, PI / 2)) < 0.6, "a blow never turns you away from the other")
	KvSurvivor.far_m = 40.0
	n.rules.hurt("p0", 200.0)
	await _s(1.6)
	assert_eq(n.rules.people.p0.state, "out")
	assert_true(o.look.visible, "nobody vanishes")
	assert_true(o.look.bone_at("head").y - o.at().y < 0.5, "lies on the ground: %.2f" % (o.look.bone_at("head").y - o.at().y))
	await _end(n)


func test_the_roof_comes_before_the_first_night() -> void:
	KvSurviveNight.level = 1
	KvSurviveNight.opening_wanted = true
	KvSurvivor.far_m = -1.0
	var n := KvSurviveNight.new()
	n.seed_ = 2
	add_child(n)
	assert_false(KvSurviveNight.opening_wanted, "once")
	assert_true(n.opening.is_on())
	var s := 0.0
	var stood := false
	while n._awake < 0.0 and s < 60.0:
		await get_tree().physics_frame
		s += 1.0 / 30.0
		stood = stood or n.still()
	assert_true(stood, "time stopped up there")
	assert_true(s < 40.0, "it goes on without a finger: %.1f s" % s)
	assert_eq(n.rules.t, 0.0, "the night waited")
	for o: KvSurvivor in n.others.values():
		assert_eq(o.wear, "", "nobody was faster than you")
	await _s(KvSurviveNight.LYING_S + 0.3)
	assert_true(n.walker.body.global_position.distance_to(KvSurviveNight.WAKE) < 5.0, "you wake below")
	assert_true(n.walker.screen.enabled and not n.still())
	await _end(n)


## A beginner who hits and never guards wins most fights of the first night; far up the same way of fighting loses.
func test_the_others_fight_as_well_as_the_level() -> void:
	assert_near(KvSurvivor.sharp(1), 0.3, 0.001)
	assert_near(KvSurvivor.sharp(12), 1.0, 0.001)
	assert_true(KvSurvivor.sharp(720) > 1.3)
	var won := {1: 0, 60: 0}
	var left := {1: 0.0, 60: 0.0}
	for lv: int in won:
		for round_ in 3:
			var n := _night()
			await _s(3.2)
			KvSurviveNight.level = lv
			var o: KvSurvivor = n.others.p4
			o._rng.seed = 40 + round_
			for id: String in n.others:
				if id != "p4":
					n.rules.people[id].state = "out"
					n.others[id].process_mode = Node.PROCESS_MODE_DISABLED
			n.rules.t = 55.0
			n.walker.place(Vector3(45, n.lane.plan.level(45, 0) + 0.05, 0), 0.0)
			o.place(n.walker.body.global_position + Vector3(0, 0, 1.6), PI)
			o.hit_by("me")
			n._foe = "p4"
			n._foe_s = 4.0
			var next := 0.5
			for i in 30 * 40:
				await get_tree().physics_frame
				next -= 1.0 / 30.0
				n._foe_s = 4.0
				o._think_in = 0.5
				o.want = "person"
				o.goal = "me"
				if next <= 0.0 and n.fists.ready_():
					n.fists.blow(false)
					next = 0.7
				if n.rules.people.me.state != "up" or n.rules.people.p4.state != "up":
					break
			left[lv] += n.rules.people.me.life - n.rules.people.p4.life
			print("level %d: you %d, the other %d" % [lv, n.rules.people.me.life, n.rules.people.p4.life])
			if n.rules.people.me.life > n.rules.people.p4.life:
				won[lv] += 1
			await _end(n)
	KvSurviveNight.level = 1
	assert_true(won[1] >= 2 and won[60] <= won[1] and left[60] < left[1], "won %s, ahead by %s" % [won, left])


## Who got in goes to the fire and sits down, instead of standing in the doorway; and at the end so do you.
func test_the_last_ones_sit_round_the_fire() -> void:
	var n := _night()
	KvSurvivor.far_m = 40.0
	await _s(0.5)
	n.rules.t = n.rules.long * KvSurvive.STILL + KvSurvive.STILL_S + 1.0
	await _s(0.3)
	assert_eq(n.rules.phase, "storm")
	var o: KvSurvivor = n.others.p0
	o.place(KvShelters.world(n.hall.spot(true, o._rng), n.lane.plan), 0.0)
	o._think_in = 0.0                        # awake
	await _s(12.0)
	assert_eq(n.rules.people.p0.state, "in")
	assert_true(o.at().distance_to(n.hall.fire_at()) < 2.9, "at the fire: %.1f m" % o.at().distance_to(n.hall.fire_at()))
	assert_true(o.look.sit > 0.9, "sits: %.2f, next %d of %d" % [o.look.sit, o.next, o.trail.size()])
	n.rules.enter("me")
	n._finish(true)
	await _s(KvSurviveNight.GATE_SHUT_S + 0.5)
	assert_true(n.walker.body.global_position.distance_to(n.hall.fire_at()) < 2.0, "you too")
	assert_near(n.walker.look.sit, 1.0, 0.01)
	await _end(n)


## A stick reaches further than a fist, is slower, stops more, and breaks one day. It stands in a house, never on the road.
func test_a_thing_in_the_hand() -> void:
	var n := _night()
	await _s(3.3)
	assert_eq(n.arms.lies.filter(func(d: Dictionary) -> bool: return d.kind != "rifle").size(), ceili(12 * KvArms.FOR_EACH))
	assert_eq(n.arms.lies.filter(func(d: Dictionary) -> bool: return d.kind == "rifle").size(), 1, "one rifle in the whole lane")
	for d: Dictionary in n.arms.lies:
		assert_true(absf(d.at.z) > KvLanePlan.HALF, "in a house: %s" % d.at)
		assert_true(d.at.y - n.lane.plan.level(d.at.x, d.at.z) > 0.2, "it leans")
	var stick: Dictionary = n.arms.lies[0]
	n._done({"id": stick.id, "at": stick.at, "piece": stick})
	assert_eq(n.fists.arm, "bamboo")
	assert_true(n.walker.look.held != null and not stick.free)
	n.fists.left = 2
	var o: KvSurvivor = n.others.p0
	o._think_in = 99.0
	n.rules.t = 55.0
	n.walker.place(Vector3(30, n.lane.plan.level(30, 0) + 0.05, 0), PI)      # looks at them, on open ground
	var put := func() -> void:
		o.place(n.walker.body.global_position + Vector3(0, 0, 1.75), PI)
		o.trail = []
		n._foe = "p0"
		n._foe_s = 4.0
	put.call()
	await _s(0.5)
	put.call()
	assert_true(n.fists.blow(false))
	await _s(0.8)
	var after: float = n.rules.people.p0.life
	assert_near(after, 100.0 - KvArms.KINDS.bamboo.quick.hurt, 1.0, "from 1.75 m, where no fist gets")
	assert_eq(n.fists.left, 1)
	put.call()
	o.fists.guard = true
	o._guard_s = 9.0
	n.fists.blow(false)
	await _s(0.8)
	assert_true(after - n.rules.people.p0.life < 7.0, "bare arms stop some of it")
	assert_eq(n.fists.arm, "", "and now it's broken")
	assert_true(n.walker.look.held == null)
	await _end(n)


## A crate: shut, in a house, takes work, is heard, and what's in it lies there for whoever takes it.
func test_a_crate_is_heard() -> void:
	var n := _night()
	await _s(3.6)
	var inside := n.crates.all.filter(func(d: Dictionary) -> bool: return not d.sea)      # the others are the sea's: test_kv_sea_crates
	assert_eq(inside.size(), ceili(12 * KvCrates.FOR_EACH))
	for d: Dictionary in inside:
		assert_true(absf(d.at.z) > KvLanePlan.HALF, "in a house, not on the road")
		assert_true(absf(d.stand.z) > KvLanePlan.HALF - 0.2, "and one can stand before it")
		for a: Dictionary in n.arms.lies:
			assert_true(a.at.distance_to(d.at) > 0.5, "nothing leans in it")
	var c: Dictionary = n.crates.all[0]
	var near: KvSurvivor = n.others.p3        # a hunter
	var good: KvSurvivor = n.others.p0        # a careful one with a coat
	near.place(c.stand + Vector3(8, 0.1, 0), 0.0)
	near.want = ""
	good.place(c.stand + Vector3(9, 0.1, 0), 0.0)
	good.wear = "wool"
	good.want = ""
	var coats := n.clothes.hang.size()
	n._done({"id": c.id, "at": c.at, "piece": c})
	assert_true(c.open)
	assert_eq(near.want, "look", "the hunter comes")
	assert_true(good.want != "look", "the careful one turns the head and stays away")
	assert_eq(n.clothes.hang.size(), coats + (1 if c.coat != "" else 0))
	assert_true(n.arms.lies.any(func(a: Dictionary) -> bool: return a.kind == "knife" and a.free))
	n._done({"id": c.id, "at": c.at, "piece": c})
	assert_eq(n.arms.lies.filter(func(a: Dictionary) -> bool: return a.kind == "knife").size(), 1, "it opens once")
	n.rules.people.me.life = 40.0
	assert_true(n.crates.options(40.0).any(func(o: Dictionary) -> bool: return str(o.id).begins_with("wrap/")))
	n._done({"id": "wrap/0", "at": c.at, "piece": c})
	n._done({"id": "wrap/0", "at": c.at, "piece": c})
	assert_near(n.rules.people.me.life, 40.0 + KvCrates.HEALS, 1.5, "one bandage, once")
	await _end(n)


## A knife never breaks, stops nothing, and is stopped by wood.
func test_a_knife_and_a_stick() -> void:
	assert_true(not KvArms.wooden("knife") and not KvArms.wooden("") and KvArms.wooden("bat"))
	assert_true(KvArms.KINDS.knife.more < KvArms.KINDS.bat.more, "short")
	assert_true(KvArms.KINDS.knife.quick.hurt > KvArms.KINDS.bamboo.quick.hurt, "but bad")
	for k: String in KvArms.KINDS:
		assert_true(KvArms.KINDS[k].heavy.hurt < 50.0, "nobody falls from one blow: " + k)
		assert_true(KvArms.KINDS[k].heavy.wind > KvFists.SLIP_S, "a heavy one can be seen in time: " + k)


## With a gun: it hits what the middle of the picture shows, who looks into it gives up, the shot sends the others away.
func test_a_gun_in_the_lane() -> void:
	var n := _night()
	await _s(3.6)
	KvSurvivor.far_m = 40.0
	n.pick_up(n.arms.put("revolver", Transform3D.IDENTITY), "me")
	assert_eq([n.fists.gun.rounds, n.fists.gun.spare], [6, 6])
	n.rules.t = 55.0
	n.walker.place(Vector3(45, n.lane.plan.level(45, 0) + 0.05, 0), PI / 2.0)      # looks along −x, uphill behind
	for id: String in n.others:
		n.others[id]._think_in = 99.0
		n.others[id].place(Vector3(90, n.lane.plan.level(90, 0) + 0.05, 0.3), 0.0)
	var o: KvSurvivor = n.others.p0          # a careful one
	o.place(Vector3(39, n.lane.plan.level(39, 0) + 0.05, 0), 0.0)
	o.trail = []
	var aim := func() -> void:
		var d: Vector3 = o.at() + Vector3.UP * 1.18 - n.walker.eye.global_position
		n.walker.eye.yaw = atan2(-d.x, -d.z)
		n.walker.eye.pitch = asin(d.normalized().y)
	n.fists.gun.aiming = true
	for i in 40:
		aim.call()
		await _s(0.05)
	assert_true(n.fists.gun.ads > 0.95)
	assert_eq(n._points.me[0], "p0")
	assert_true(o.hands > 0.0, "who looks into it gives up")
	assert_true(n._options().is_empty() or not str(n._options()[0].id).begins_with("hit"), "too far for a fist")
	var before := n.fists.gun.rounds
	n._pull()
	assert_eq(n.fists.gun.rounds, before - 1)
	assert_true(n.rules.people.p0.life < 70.0, "life %s" % n.rules.people.p0.life)
	assert_true(n._rise.y > 0.0 or n._settle > 0.0, "it kicks")
	# a shot nearby sends an unarmed one away
	var c: KvSurvivor = n.others.p2
	c.place(Vector3(52, n.lane.plan.level(52, 0) + 0.05, 0), 0.0)
	c.want = ""
	c.hears_shot(Vector3(45, 0, 0))
	assert_eq(c.want, "away")
	assert_true(c.trail[-1].p.x > 60.0, "away from it")
	# out: the gun stays, with what is in it
	var left := n.fists.gun.rounds
	n.let_fall("me")
	assert_true(n.fists.gun == null)
	var d: Dictionary = n.arms.lies[-1]
	assert_eq([d.kind, d.rounds, d.spare, d.free], ["revolver", left, 6, true])
	KvSurvivor.far_m = -1.0
	await _end(n)


## Two people never stand in one place.
func test_elbows() -> void:
	var n := _night()
	await _s(3.6)
	var a: KvSurvivor = n.others.p0
	var b: KvSurvivor = n.others.p1
	for o: KvSurvivor in [a, b]:
		o._think_in = 99.0
		o.trail = []
		o.place(Vector3(45, n.lane.plan.level(45, 0) + 0.05, 0), 0.0)
	await _s(1.0)
	assert_true(a.at().distance_to(b.at()) > 0.40, "%.2f" % a.at().distance_to(b.at()))
	await _end(n)


## Back, or a call that comes in: a night alone waits, and goes on where it was (D-1837).
func test_the_night_waits_for_you() -> void:
	var n := _night()
	await _s(3.8)
	n._back()
	assert_true(n.set_page != null and n.get_tree().paused)
	var t := n.rules.t
	await _s(0.5)
	assert_near(n.rules.t, t, 0.001, "no clock runs")
	n._back()
	assert_true(n.set_page == null and not n.get_tree().paused and n.walker.screen.enabled, "back shuts the settings, never the night")
	n._settings(true)
	n.set_page.arrange.emit()
	assert_true(n.set_page == null and n.walker.screen.arranging and n.get_tree().paused, "from the settings to the moving of signs")
	n._back()
	assert_false(n.walker.screen.arranging or n.get_tree().paused)
	await _s(0.5)
	assert_true(n.rules.t > t + 0.3, "on it goes")
	n.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	assert_true(n.get_tree().paused, "the phone was put away")
	n.walker.screen.arranged.emit()
	assert_false(n.get_tree().paused)
	await _end(n)


## The first nights stay as they are, and by level 25 about every second crate more and most of them armed (D-1864).
func test_guns_grow_with_the_level() -> void:
	assert_eq(KvCrates.for_each(1), KvCrates.FOR_EACH)
	assert_eq(KvCrates.armed(2), 0.0)
	assert_true(KvCrates.for_each(15) > KvCrates.for_each(7) and KvCrates.armed(15) > KvCrates.armed(7))
	assert_eq(KvCrates.for_each(25), KvCrates.FOR_EACH_25)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var seen := {}
	for level: int in [1, 3, 8, 15]:         # every class turns up when its time has come, not before, and lies only where it fits
		for i in 900:
			var room := i % 4 - 1
			var kind := KvArms.gun_for(level, room, rng)
			assert_true(level >= int(KvArms.FOUND[kind][0]), "%s on level %d" % [kind, level])
			if room >= 0:
				assert_true(KvArms.LONG[kind] + KvArms.BACK[kind] < KvCrateShapes.SIZES[room].x + 0.03, "%s in crate %d" % [kind, room])
			seen["%s/%d" % [KvGuns.KINDS[kind]["class"], level]] = true
	assert_true(seen.has("ar/3") and not seen.has("ar/1") and seen.has("dmr/8") and not seen.has("lmg/8") and seen.has("lmg/15"), str(seen.keys()))
	assert_eq(KvCrates.for_each(700), KvCrates.FOR_EACH_25)


## The map (S-22): there when the eyes are open, opened while running, and a shot far away leaves a ring that isn't exact.
func test_the_map_in_a_night() -> void:
	var n := _night()
	var s := n.walker.screen
	assert_eq(s.chart.land, "lane")
	await _s(KvSurviveNight.LYING_S + 0.4)
	assert_true(s.chart.visible, "the small one")
	assert_eq(s.chart.facts.lamps.size(), n.rules.shelters.size())
	assert_eq(s.chart.facts.mates.size(), 0, "nobody else is shown: you can't know")
	s.runs_on = true
	s._run_on()
	s.map_pressed.emit()
	assert_true(n.big_map != null and not s.enabled and not get_tree().paused, "the night goes on")
	var was := n.walker.body.global_position
	await _s(0.8)
	assert_true(n.walker.body.global_position.distance_to(was) > 0.5, "and so do your legs")
	assert_eq(n.big_map.island, KvSigns.tr_s("Kalapur"))
	var at := n.walker.body.global_position + Vector3(30, 0, 1)
	n._on_map(at, 95.0)
	n._on_map(n.walker.body.global_position + Vector3(120, 0, 0), 95.0)
	assert_eq(n._heard_on_map.size(), 1, "only what one can hear")
	var d: float = n._heard_on_map[0][0].distance_to(Vector2(at.x, at.z))
	assert_true(d > 0.5 and d < n._heard_on_map[0][1], "somewhere in the ring: %.1f of %.1f" % [d, n._heard_on_map[0][1]])
	n._back()
	assert_true(n.big_map == null and s.enabled and s.runs_on)
	s.map_pressed.emit()
	n._finish(false)
	assert_true(n.big_map == null and not s.enabled, "it closes when it's over")
	await _end(n)


## It waits for the server, and is over before the answer: the lamps of the last shelter stayed behind once.
func test_a_night_that_never_began_leaves_nothing_behind() -> void:
	var had := Node.get_orphan_node_ids()
	var n := KvSurviveNight.new()
	n.free()
	var left := []
	for id in Node.get_orphan_node_ids():
		if id not in had:
			left.append(str(instance_from_id(id)))
	assert_eq(left, [])


## Who stands and loads isn't pushed along by a teammate who runs into them (D-2024).
func test_the_runner_gives_way() -> void:
	var stands := KvSurviveNight.gives_way(Vector3.ZERO, Vector3(0, 0, 5))
	var runs := KvSurviveNight.gives_way(Vector3(0, 0, 5), Vector3.ZERO)
	assert_true(stands < 0.15 and runs > 0.9, "%.2f %.2f" % [stands, runs])
	assert_near(KvSurviveNight.gives_way(Vector3.ZERO, Vector3.ZERO), 1.0, 0.01, "two who stand in one place both move")
