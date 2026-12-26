extends "res://tests/test_case.gd"
## Two places on the strap, the cloth roll, things to use and to throw (chapter 68, S-35).


func _night(level := 5) -> KvSurviveNight:
	KvSurviveNight.level = level
	KvSurviveNight.opening_wanted = false
	var n := KvSurviveNight.new()
	n.seed_ = 5
	add_child(n)
	for i in 30:
		await get_tree().physics_frame
	n._awake = 99.0
	for o: KvSurvivor in n.others.values():
		o.set_physics_process(false)
	return n


func _end(n: Node) -> void:
	KvSurviveNight.opening_wanted = true
	n.queue_free()
	await get_tree().process_frame


func _lay(n: KvSurviveNight, kind: String, rounds := 0, spare := 0) -> Dictionary:
	var d := n.arms.drop(kind, n.where("me") + Vector3(0.5, 0, 0), n.where("me").y)
	d.rounds = rounds
	d.spare = spare
	return d


func test_two_guns_and_a_third() -> void:
	var n := await _night()
	var f := n.fists
	n.pick_up(_lay(n, "kestrel", 30, 60), "me")
	n.pick_up(_lay(n, "rifle", 5, 9), "me")
	assert_eq([f.of(0).kind, f.of(1).kind, f.arm], ["kestrel", "rifle", "rifle"], "each keeps its place, the new one is in the hand")
	assert_true(n.walker.look._slung[0] != null and n.walker.look._slung[1] == null, "the other hangs on the back")
	n.select("me", 0)
	assert_eq([f.arm, f.gun.rounds, f.gun.spare], ["kestrel", 30, 60], "with exactly its rounds")
	f.gun.single = true
	n.select("me", 0)
	assert_eq([f.arm, f.gun, f.of(0).kind], ["", null, "kestrel"], "once more: put away")
	n.select("me", 0)
	assert_true(f.gun.single, "single stays single")
	n.pick_up(_lay(n, "kestrel", 10, 10), "me")
	assert_eq(f.gun.spare, 80, "the same gun: only its rounds")
	n.pick_up(_lay(n, "rifle", 1, 2), "me")
	assert_eq(f.of(1).spare, 12, "also when it hangs on the back")
	var lay_before := n.arms.lies.filter(func(d: Dictionary) -> bool: return d.free).size()
	n.pick_up(_lay(n, "shotgun", 2, 6), "me")
	assert_eq([f.of(0).kind, f.of(1).kind], ["shotgun", "rifle"], "the one in the hand makes room")
	assert_eq(n.arms.lies.filter(func(d: Dictionary) -> bool: return d.free).size(), lay_before + 1, "and lies there")
	await _end(n)


func test_a_stick_makes_room_for_a_gun() -> void:
	var n := await _night()
	n.pick_up(_lay(n, "bat"), "me")
	n.pick_up(_lay(n, "kestrel", 30, 0), "me")
	assert_eq([n.fists.of(0).kind, n.fists.of(1).kind], ["bat", "kestrel"])
	n.pick_up(_lay(n, "rifle", 5, 0), "me")
	assert_eq([n.fists.of(0).kind, n.fists.of(1).kind], ["rifle", "kestrel"], "the stick goes, not the gun")
	await _end(n)


func test_supplies_are_found_kept_and_used() -> void:
	var n := await _night()
	var c: Dictionary = n.crates.all[0]
	c.holds = ["kit", "tea"]
	n.crates.open(c, "me")
	assert_eq(n.crates.options(100.0, n.fists.room).filter(func(o: Dictionary) -> bool: return str(o.id).begins_with("pick/")).size(), 3, "bandage, medkit, tea lie there")
	for k: String in ["wrap", "kit", "tea"]:
		assert_true(n.keep(c, k, "me"), k)
		assert_false(n.keep(c, k, "me"), k + " only once")
	var me: KvSurvive.Person = n.rules.people.me
	assert_false(n.mend("me", "wrap"), "nothing to mend")
	me.life = 20.0
	assert_true(n.mend("me", "wrap"))
	assert_near(me.life, 65.0, 0.5)
	assert_true(n.mend("me", "kit"))
	assert_near(me.life, 100.0, 0.5)
	n.walker.needs.warmth = 30.0
	assert_true(n.mend("me", "tea"))
	assert_near(n.walker.needs.warmth, 85.0, 1.0)
	assert_true(n.fists.pockets.is_empty())
	n.fists.pockets = {"wrap": KvSupplies.KINDS.wrap.most}
	assert_false(n.fists.room("wrap"), "a pocket is full")
	await _end(n)


func test_the_fallen_leave_both_guns_and_every_pocket() -> void:
	var n := await _night()
	var o: KvSurvivor = n.others.values()[0]
	n._take_in_hand(o.id, "kestrel", 12, 30)
	o.fists.sling(1, {"kind": "rifle", "rounds": 3, "spare": 4, "x": 0, "left": 0, "single": false})
	o.fists.pockets = {"boom": 2, "wrap": 1}
	n._packs(o.id)
	assert_true(o.fists.arm == "" and o.fists.slung[1].is_empty() and o.fists.pockets.is_empty())
	var has: Dictionary = n._leaves[-1][2]
	assert_eq([has.arm, has.back.kind, has.holds.size()], ["kestrel", "rifle", 3])
	var d := n.trunks.put(n.where("me") + Vector3(1.5, 0, 0), 0.0, has)
	var before := n.arms.lies.size()
	n.trunks.open(d, "me")
	assert_eq(n.arms.lies.size(), before + 2)
	assert_true(n.keep(d, "boom", "me") and n.keep(d, "boom", "me") and n.keep(d, "wrap", "me") and n.keep(d, "wrap", "me"))
	assert_false(n.keep(d, "wrap", "me"), "theirs and the one in the lid, no more")
	await _end(n)


## A tin hurts who stands near, less who stands farther, and nobody behind a wall.
func test_the_tin_and_the_wall() -> void:
	var n := await _night()
	var ids: Array = n.others.keys()
	var at := n.where("me")
	for i in ids.size():
		n.others[ids[i]].place(at + Vector3(60.0 + i * 2.0, 0, 0), 0.0)
	n.others[ids[0]].place(at + Vector3(2.0, 0, 0), 0.0)
	n.others[ids[1]].place(at + Vector3(5.0, 0, 0), 0.0)
	n.others[ids[2]].place(at + Vector3(0, 0, 3.0), 0.0)
	var wall := StaticBody3D.new()
	var c := CollisionShape3D.new()
	c.shape = BoxShape3D.new()
	c.shape.size = Vector3(4.0, 4.0, 0.2)
	wall.add_child(c)
	n.add_child(wall)
	wall.global_position = at + Vector3(0, 1.0, 1.5)
	n.walker.place(at + Vector3(-30.0, 0, 0), 0.0)
	await get_tree().physics_frame
	await get_tree().physics_frame
	n._bursts("me", "boom", at + Vector3(0, 0.05, 0))
	var life := func(i: int) -> float: return n.rules.people[ids[i]].life
	assert_true(life.call(0) < life.call(1) and life.call(1) < 100.0, "near %.0f, farther %.0f" % [life.call(0), life.call(1)])
	assert_near(life.call(2), 100.0, 0.5, "a wall is a wall")
	if n.rules.people[ids[0]].state != "up":
		assert_eq([n.rules.people[ids[0]].by, n.rules.people[ids[0]].with], ["me", "boom"])
	await _end(n)


func test_it_flies_bounces_and_goes_off_and_fog_hides() -> void:
	var n := await _night()
	n.fists.pockets = {"boom": 1, "fog": 1}
	var went := []
	n.burst.connect(func(_w: String, kind: String, at: Vector3) -> void: went.append([kind, at]))
	n.toss("me", "boom", Vector3(1, 0, 0))
	n.toss("me", "boom", Vector3(1, 0, 0))
	assert_eq(n.tosses.air.size(), 1, "one tin, one throw")
	n.toss("me", "fog", Vector3(0.2, -0.9, 0).normalized())
	for i in 240:
		await get_tree().physics_frame
	assert_eq(went.map(func(w: Array) -> String: return w[0]), ["fog", "boom"])
	assert_true(went[1][1].y > n.where("me").y - 1.5, "it didn't fall through the ground")
	var f: Dictionary = n.tosses.fog[0]
	assert_true(n.tosses.hides(f.at + Vector3(-8, 1, 0), f.at + Vector3(8, 1, 0)), "nobody sees through")
	assert_false(n.tosses.hides(f.at + Vector3(-8, 1, 9), f.at + Vector3(8, 1, 9)), "but past it")
	await _end(n)


## The fingers: cards, single and automatic, out of the roll, into it, and one that stays on a bandage.
func test_fingers_on_the_roll() -> void:
	var s := KvScreen.new()
	add_child(s)
	s.set_anchors_preset(Control.PRESET_TOP_LEFT)
	s.size = Vector2(1200, 540)
	await get_tree().process_frame
	s.places.fresh()
	var asked := []
	s.bag.asks.connect(func(w: String, _o: Dictionary) -> void: asked.append(w))
	var modes := [0]
	s.mode_pressed.connect(func() -> void: modes[0] += 1)
	var gun := {"kind": "kestrel", "rounds": 20, "spare": 60, "x": 0, "left": 0, "single": false}
	s.gun = {"kind": "kestrel", "rounds": 20, "holds": 30, "spare": 60, "aim": false, "up": 1.0, "ads": 0.0, "spread": 9.0, "loading": false, "modes": true}
	s.bag.has = {"slots": [gun, {"kind": "rifle", "rounds": 5, "spare": 9, "x": 0, "left": 0}], "hand": 0, "pockets": {"wrap": 2, "boom": 1}, "coat": "wool", "near": [], "helps": ["wrap"]}
	s._place_bag()
	var tap := func(p: Vector2) -> void:
		s.finger_down(3, p)
		s.finger_up(3, p)
	tap.call(s.guns_card(1).get_center())
	tap.call(s.guns_card(0).position + Vector2(20, 20))
	assert_eq(asked, ["slot/1", "slot/0"])
	tap.call(s.mode_chip(0).get_center())
	assert_eq([modes[0], asked.size()], [1, 2], "its corner is single or automatic")
	tap.call(s.spot("bag"))
	assert_true(s.bag.open)
	await get_tree().process_frame
	asked.clear()
	var gun_at := s.bag._r(KvBag.GUNS[1]).get_center()
	s.finger_down(3, gun_at)
	s.finger_move(3, Vector2(600, 100), Vector2.ZERO)
	s.finger_up(3, Vector2(600, 100))
	assert_eq(asked, ["lay/1"], "out of the cloth is down on the ground")
	asked.clear()
	s.finger_down(3, s.bag._r(s.bag._pocket_at(0)).get_center())
	s.bag._process(1.0)
	assert_eq(asked, ["mend/on"], "not before its time")
	s.bag._process(1.1)
	assert_eq(asked, ["mend/on", "mend/do/wrap"])
	s.finger_up(3, Vector2.ZERO)
	asked.clear()
	s.finger_down(3, s.bag._r(s.bag._pocket_at(0)).get_center())
	s.bag.runs = true
	s.bag._process(3.0)
	assert_eq(asked, ["mend/on"], "not while running")
	s.let_go()
	s.bag.open = false
	var thrown := []
	s.toss_wanted.connect(func(k: String) -> void: thrown.append(k))
	s.finger_down(4, s.spot("toss"))
	assert_true(s.tosses_now() and thrown.is_empty(), "it flies when the finger goes")
	s.finger_up(4, Vector2(500, 200))
	assert_eq(thrown, ["boom"])
	s.queue_free()


func test_others_throw_and_run_from_it() -> void:
	var n := await _night()
	var ids: Array = n.others.keys()
	for i in ids.size():
		n.others[ids[i]].place(n.where("me") + Vector3(40.0 + i, 0, 0), 0.0)
	var o: KvSurvivor = n.others[ids[0]]
	for i in 24:                             # somewhere they can see each other: the lane has corners
		o.place(n.where("me") + Vector3(12.0 if i % 2 == 0 else -12.0, 0, 0).rotated(Vector3.UP, 0.05 * (i / 2 - 6)), 0.0)
		await get_tree().physics_frame
		await get_tree().physics_frame
		if n.sees(o.id, "me"):
			break
	assert_true(n.sees(o.id, "me"))
	o.foe = "me"
	o.fists.pockets = {"boom": 1}
	for i in 60:
		o._toss_in = 0.0
		o._hold = 0.0
		o._throws(0.1)
	assert_eq([n.tosses.air.size(), o.fists.many("boom")], [1, 0])
	for i in 200:
		if n.tosses.air.is_empty():
			break
		n.tosses._moves(n.tosses.air[0], 1.0 / 30.0)
		if n.tosses.air[0].v.y < -2.0 and n.tosses.air[0].at.y < n.where("me").y + 0.4:
			break
	assert_true((n.tosses.air[0].at - n.where("me")).length() < 4.0, "it comes down near me: %.1f" % (n.tosses.air[0].at - n.where("me")).length())
	n.tosses.air[0].left = 2.0
	n.tosses.air[0].at = o.at() + Vector3(1.5, 0.1, 0)
	o._from_the_tin()
	assert_true(o._flees and (o.nudge != Vector2.ZERO or o.flat_s > 0.0), "run, or flat on the ground")
	n.tosses.air.clear()
	o._from_the_tin()
	assert_eq([o._flees, o.nudge], [false, Vector2.ZERO], "and on with the night")
	await _end(n)
