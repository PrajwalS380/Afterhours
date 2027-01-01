extends "res://tests/test_case.gd"
## The shared survival night: what the server lets a phone do, and what a phone is told (D-1817 to D-1821).

func _host(seed_ := 5) -> KvSurviveHost:
	KvSurviveNight.level = 1
	var h := KvSurviveHost.new()
	h.seed_ = seed_
	add_child(h)
	return h


func _end(h: Node) -> void:
	KvSurvivor.far_m = 40.0
	KvSurviveNight.level = 1
	h.queue_free()
	await get_tree().process_frame


func _ticks(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _in(h: KvSurviveHost, ticket: String) -> KvGuest:
	var g := h.join(77, ticket)
	g._heard = true
	g.peer = 0                               # no line to write to in a test
	return g


func _press(g: KvGuest, tick: int, move: Vector2, buttons := 0) -> void:
	var c := InputCommand.new()
	c.tick = tick
	c.move = move
	c.buttons = buttons
	c.yaw = g.last.yaw
	g.packet(NetProtocol.encode_commands([c] as Array[InputCommand]))


func test_a_player_takes_the_place_of_a_computer() -> void:
	var h := _host()
	assert_eq(h.others.size(), 12, "twelve people, none of them the phone's")
	assert_false(h.rules.people.has("me"))
	var g := _in(h, "a")
	assert_eq(h.others.size(), 12)
	assert_true(h.real(g.id))
	var again := h.join(78, "a")
	assert_eq(again, g, "the same person finds the same body")
	h.rules.t = h.rules.long * 0.5
	assert_true(h.join(79, "b") == null, "halfway through nobody wakes up new")
	assert_eq(h.join(80, "a"), g, "but whoever was here may come back")
	h.rules.people[g.id].state = "out"
	h.rules.t = 5.0
	assert_true(h.join(81, "a") == null, "out is out")
	assert_true(h.was_out("a") and not h.was_out("") and not h.was_out("nobody"), "and the server can say why")
	await _end(h)


## In the port quarter a coat could be 160 m from where a player woke up (K-39).
func test_a_coat_waits_for_each_player() -> void:
	for level: int in [1, 7, 12]:
		KvSurviveNight.level = level
		var h := KvSurviveHost.new()
		h.level = level
		h.seed_ = 17
		add_child(h)
		var ids := {}
		for i in 4:
			var g := _in(h, "t%d" % i)
			var mine := h.clothes.hang.filter(func(c: Dictionary) -> bool: return c.get("kept", "") == g.id)
			assert_eq(mine.size(), 1, "level %d: one coat waits for player %d" % [level, i])
			if mine.is_empty():
				continue
			ids[mine[0].id] = true
			assert_true(mine[0].at.distance_to(g.at()) < KvSurviveHost.COAT_M, "and it's near")
			assert_true(KvSurvivor.kept_from(mine[0], "p99", h.rules.t), "computers leave it alone")
			assert_false(KvSurvivor.kept_from(mine[0], g.id, h.rules.t))
			assert_false(KvSurvivor.kept_from(mine[0], "p99", h.rules.t + KvSurvivor.YOURS_S + 1.0), "but not for ever")
		assert_eq(ids.size(), 4, "each has their own")
		await _end(h)


func test_nobody_takes_what_is_far_away() -> void:
	var h := _host()
	var g := _in(h, "a")
	await _ticks(3)
	g.away_s = 0.0
	var c: Dictionary = h.clothes.hang[0]
	g.place(Vector3(c.at.x + 6.0, g.at().y, 0), 0.0)
	h.wants(g, {"do": "take", "id": c.id})
	assert_eq(g.wear, "", "six metres away")
	assert_true(c.free)
	g.place(Vector3(c.at.x, h.lane.plan.level(c.at.x, c.at.z) + 0.05, c.at.z), 0.0)
	h.wants(g, {"do": "take", "id": c.id})
	assert_eq(g.wear, str(c.kind))
	assert_false(c.free)
	h.wants(g, {"do": "take", "id": "coat/999"})
	h.wants(g, {"do": "take", "id": "strip/999"})
	h.wants(g, {"do": "take", "id": "strip/%d" % g.num})
	h.wants(g, {"do": 5, "id": []})
	h.wants(g, {"do": "fire", "at": "x"})
	h.wants(g, {"do": "blow", "foe": "nobody"})
	assert_eq(g.wear, str(c.kind), "nonsense changes nothing")
	await _end(h)


func test_a_lid_takes_its_time() -> void:
	var h := _host()
	var g := _in(h, "a")
	await _ticks(3)                          # they are put down on the first ticks
	var c: Dictionary = h.crates.all[0]
	g.place(c.stand, 0.0)
	h.wants(g, {"do": "take", "id": c.id})
	assert_false(c.open, "not without work")
	h.wants(g, {"do": "pry", "id": c.id})
	assert_true(g._pries(), "the others see you kneel")
	await _ticks(10)
	h.wants(g, {"do": "take", "id": c.id})
	assert_false(c.open, "nor after a third of a second")
	h.wants(g, {"do": "pry", "id": c.id})
	for i in ceili(KvCrates.takes(c) * 0.8 * Engine.physics_ticks_per_second) + 1:
		g.away_s = 0.0
		h.rules.people[g.id].life = 100.0
		h.rules.people[g.id].state = "up"
		await get_tree().physics_frame
	h.wants(g, {"do": "take", "id": c.id})
	assert_true(c.open)
	await _end(h)


func test_the_line_is_gone() -> void:
	var h := _host()
	var g := _in(h, "a")
	assert_false(g.gone())
	g.away_s = KvGuest.AWAY_S + 0.1
	assert_true(g.gone())
	var from := g.at()
	var far_ := 0.0
	for i in 200:
		await get_tree().physics_frame
		far_ = maxf(far_, g.at().distance_to(from))
	assert_true(far_ > 1.5, "they look after themselves: %.1f m %s" % [far_, [g.want, g._hold, g.trail.size(), g.next, g.person().state, g.at(), g.nudge]])
	h.join(82, "a")
	assert_false(g.gone(), "back in your own hands")
	assert_eq(g.want, "")
	await _end(h)


func test_a_slow_phone_finds_its_body_where_it_was_told() -> void:
	var h := _host()
	var g := h.join(77, "slow")
	var at: Vector3 = h.all_of(g).at
	g.away_s = KvGuest.AWAY_S + 1.0          # still building the lane
	g._think_in = 0.0
	for i in 90:
		h.rules.people[g.id].state = "up"
		await get_tree().physics_frame
	assert_true(g.at().distance_to(at) < 0.3, "moved %.2f m" % g.at().distance_to(at))
	g.peer = 0
	assert_true(g.gone(), "without a line it is another matter")
	await _end(h)


## The server gave the line up and its goodbye was lost: after five seconds without a word the phone tries again by itself.
func test_a_silent_line_is_given_up() -> void:
	var l := KvSurviveLink.new()
	var h := _host()
	l.night = h
	var gave := [0]
	l.give_up = func() -> void: gave[0] += 1
	l.on = true
	for i in 60:
		l._process(0.066)
	assert_eq(gave[0], 0, "four seconds may be a tunnel")
	l._process(30.0)
	assert_eq(gave[0], 0, "one long picture isn't silence")
	for i in 30:
		l._process(0.066)
	assert_eq(gave[0], 1)
	l.on = false
	for i in 200:
		l._process(0.066)
	assert_eq(gave[0], 1, "who isn't on a line waits for none")
	l.free()
	await _end(h)


func test_steps_are_counted_once() -> void:
	var h := _host()
	var g := _in(h, "a")
	for k in 3:
		_press(g, 1, Vector2(0, 1))
	assert_eq(g.queue.size(), 1, "the same command three times is one")
	_press(g, 5000000, Vector2(0, 1))
	assert_eq(g.queue.size(), 1, "nobody jumps ahead in time")
	for k in range(2, 40):
		_press(g, k, Vector2(0, 1), InputCommand.Flag.SPRINT)
	assert_true(g.queue.size() <= KvGuest.QUEUE, "nor saves up steps to run faster")
	await _end(h)


## The line stands still for half a second, then everything comes at once: no step is lost, and it is caught up within a second.
## But never more steps than ticks (D-2016).
func test_a_bunch_of_late_steps_is_caught_up_not_thrown_away() -> void:
	var h := _host()
	var g := _in(h, "a")
	g.set_physics_process(false)
	var done := [0]
	var tick := 0
	var sent := 0
	for i in 90:
		tick += 1
		if i < 30 or i >= 45:
			while sent < tick:                       # after the hole all of it at once
				sent += 1
				_press(g, sent, Vector2(0, 1), InputCommand.Flag.SPRINT)
		var was := g.ack
		g._tick += 1
		g._commands(1.0 / 30.0)
		assert_true(g.ack - was <= 2, "two in a tick at most, not %d" % (g.ack - was))
		assert_true(g.ack <= tick, "never ahead of the time")
		done[0] += g.ack - was
		await get_tree().physics_frame
	assert_eq(g.ack, done[0], "every step was done, one after the other")
	assert_true(tick - g.ack <= KvGuest.FEW + 1, "and it is caught up: %d behind" % (tick - g.ack))
	await _end(h)


func test_packet() -> void:
	var h := _host()
	var g := _in(h, "a")
	var o: KvSurvivor = h.others.values().filter(func(x: KvSurvivor) -> bool: return x != g)[0]
	o.hands = 1.0
	o.pitch = -0.5
	o.place(Vector3(41.23, 3.5, -1.02), 2.0)
	o.own_lean = -1
	o.gaze_s = 1.0
	o.gaze = o.at() + Vector3(sin(o.facing + 1.2), 0.2, cos(o.facing + 1.2)) * 5.0
	h.rules.people[g.id].life = 63.0
	var data := KvSurviveWire.encode(900, 77, 123.5, g, [KvSurviveWire.person(o)])
	assert_eq(data.size(), KvSurviveWire.HEAD + KvSurviveWire.EACH)
	var s := KvSurviveWire.decode(data)
	assert_eq([s.tick, s.ack, s.state], [900, 77, "up"])
	assert_true(absf(s.life - 63.0) < 0.01 and absf(s.t - 123.5) < 0.01)
	var p: Dictionary = s.others[o.num]
	assert_true(p.at.distance_to(o.at()) < 0.02 and absf(p.pitch + 0.5) < 0.02)
	assert_near(p.head, 1.2, 0.03, "where the head is turned")
	assert_eq(p.lean, -1, "and that they lean to the left")
	for sent: Array in [[1, 1], [-9, -1], ["x", 0], [NAN, 0], [0, 0]]:      # whatever a phone sends
		h.wants(g, {"do": "lean", "to": sent[0]})
		assert_eq(g.own_lean, sent[1])
	assert_true(p.bits & KvSurviveWire.Flag.HANDS != 0 and p.bits & KvSurviveWire.Flag.GUARD == 0)
	for cut in [0, 1, 20, data.size() - 1]:
		assert_true(KvSurviveWire.decode(data.slice(0, cut)).is_empty(), "cut at %d" % cut)
	data[0] = 3
	assert_true(KvSurviveWire.decode(data).is_empty())
	await _end(h)


func test_you_are_told_only_of_whom_you_could_see() -> void:
	var h := _host()
	var g := _in(h, "a")
	var o: KvSurvivor = h.others.values().filter(func(x: KvSurvivor) -> bool: return x != g)[0]
	g.place(Vector3(30, h.lane.plan.level(30, 0) + 0.05, 0), PI / 2)
	o.place(Vector3(36, h.lane.plan.level(36, 0) + 0.05, 0), 0.0)
	await _ticks(2)
	assert_true(h._may_know(g, o, h._eyes(g)), "near in the lane")
	var house: Vector2 = KvShelters.of("S3")[5]
	o.place(KvShelters.world(house, h.lane.plan), 0.0)
	g.place(Vector3(90, h.lane.plan.level(90, 0) + 0.05, 0), PI / 2)
	await _ticks(2)
	assert_false(h._may_know(g, o, h._eyes(g)), "behind walls, far away: a cheating phone can't show them")
	await _end(h)


func test_shots_are_looked_back_at() -> void:
	var h := _host()
	var g := _in(h, "a")
	var o: KvSurvivor = h.others.values().filter(func(x: KvSurvivor) -> bool: return x != g)[0]
	var was := Vector3(50, h.lane.plan.level(50, 0), 0)
	h._past[100] = {o.id: was}
	g.shown = 100
	var then: Array = h._people_for(g.id).filter(func(p: Array) -> bool: return p[0] == o.id)[0]
	assert_true(then[1].distance_to(was) < 0.01, "where they stood on the shooter's picture")
	assert_true(absf(then[2].y - was.y - (h.head_of(o.id).y - o.at().y)) < 0.01, "and their head with them")
	g.shown = 7
	then = h._people_for(g.id).filter(func(p: Array) -> bool: return p[0] == o.id)[0]
	assert_true(then[1].distance_to(o.at()) < 0.01, "too long ago: where they are now")
	await _end(h)


## Two guns, pockets and tins: the phone asks, the server decides (chapter 68).
func test_the_server_rules_the_bag() -> void:
	var h := _host()
	var g := _in(h, "a")
	await _ticks(3)
	var free := func() -> void: g.busy_until = 0
	var c: Dictionary = h.crates.all[0]
	c.holds = ["kit", "boom"]
	h.wants(g, {"do": "take", "id": "pick/%s/kit" % c.id})
	assert_eq(g.fists.many("kit"), 0, "nothing out of a shut crate")
	h.crates.open(c, g.id)
	g.place(c.stand + Vector3(9, 0, 0), 0.0)
	h.wants(g, {"do": "take", "id": "pick/%s/kit" % c.id})
	assert_eq(g.fists.many("kit"), 0, "nor from nine metres")
	g.place(c.stand, 0.0)
	for k: String in ["kit", "boom", "kit", "gold", ""]:
		free.call()
		h.wants(g, {"do": "take", "id": "pick/%s/%s" % [c.id, k]})
	assert_eq(g.fists.pockets, {"kit": 1, "boom": 1}, "each once, and nothing invented")
	h.rules.people[g.id].life = 30.0
	free.call()
	h.wants(g, {"do": "take", "id": "mend/on"})
	h.wants(g, {"do": "take", "id": "mend/do/kit"})
	assert_near(h.rules.people[g.id].life, 30.0, 1.0, "a medkit takes its time")
	g.mend_from = h.tick - 60 * 6
	free.call()
	h.wants(g, {"do": "take", "id": "mend/do/kit"})
	assert_near(h.rules.people[g.id].life, 100.0, 1.0)
	assert_eq(g.fists.many("kit"), 0)
	h._take_in_hand(g.id, "kestrel", 9, 20)
	g.fists.sling(1 - g.fists.place, {"kind": "rifle", "rounds": 2, "spare": 3, "x": 0, "left": 0, "single": false})
	free.call()
	h.wants(g, {"do": "take", "id": "slot/%d" % (1 - g.fists.place)})
	assert_eq([g.fists.arm, g.fists.gun.rounds], ["rifle", 2])
	free.call()
	h.wants(g, {"do": "take", "id": "lay/%d" % g.fists.place})
	assert_eq(g.fists.arm, "", "laid down")
	free.call()
	for way: Variant in [Vector3.ZERO, "x", Vector3(NAN, 0, 0), null]:
		h.wants(g, {"do": "toss", "what": "boom", "way": way})
	h.wants(g, {"do": "toss", "what": "wrap", "way": Vector3.FORWARD})
	assert_eq(h.tosses.air.size(), 0, "only what flies, only a real way")
	h.wants(g, {"do": "toss", "what": "boom", "way": Vector3(0, 5, 0)})
	free.call()
	h.wants(g, {"do": "toss", "what": "boom", "way": Vector3(0, 1, 0)})
	assert_eq(h.tosses.air.size(), 1, "one tin, one throw")
	assert_near(h.tosses.air[0].v.length(), KvSupplies.SPEED, 0.5, "and not faster than an arm")
	await _end(h)


func test_the_server_lets_a_deep_leap_hurt() -> void:
	var h := _host()
	var g := _in(h, "a")
	await _ticks(2)
	h.rules._safe.clear()
	h.rules.people[g.id].life = 100.0
	g.body.came_down.emit(3.0)
	assert_near(h.rules.people[g.id].life, 100.0, 0.01, "one storey is free")
	g.body.came_down.emit(8.0)
	assert_near(h.rules.people[g.id].life, 100.0 - KvWays.hurts(8.0), 0.5)
	await _end(h)


func test_others_see_how_your_gun_looks() -> void:
	var h := _host()
	var g := _in(h, "a")
	h.dresses(g, KvWakings.clean({"kestrel": "cloudburst|voice,nest|0", "vesper": "rubbish"}))
	h._take_in_hand(g.id, "kestrel", 30, 60)
	var me: Dictionary = h._all_of(g).people.filter(func(p: Dictionary) -> bool: return p.n == g.num)[0]
	assert_eq(me.l, ["cloudburst|voice,nest|0", "", "", ""])
	assert_true(g.look.living() == null, "the server dresses nothing")
	assert_eq(h.look_on(g.id, "kestrel"), "cloudburst|voice,nest|0", "but the nest of who falls by it is right")
	assert_eq(h.look_on("p99", "kestrel"), "")
	var seen := {}                           # what a phone makes of it
	assert_true(KvSurviveNight.dress_from(seen, me), "another look: take it in the hand again")
	assert_false(KvSurviveNight.dress_from(seen, me))
	assert_eq(seen, {"kestrel": "cloudburst|voice,nest|0"})
	assert_true(KvSurviveNight.dress_from(seen, {"what": "kestrel", "slung": [{}, {}], "l": ["", "", ""]}), "and plain again")
	assert_eq(seen, {})
	await _end(h)


## The line is bad: a sign, never a word. It comes when nothing was heard for a second and doesn't flicker (D-2020).
func test_a_bad_line_has_a_sign() -> void:
	var l := KvSurviveLink.new()
	assert_eq(l.bad(), 0.0, "playing alone: no line, no sign")
	l.on = true
	l._quiet_s = 0.2
	assert_eq(l.bad(), 0.0, "a wavering line is nothing to show")
	l._quiet_s = 1.1
	assert_eq(l.bad(), 1.0)
	l._cut_s = 3.0
	assert_eq(l.bad(), 2.0, "gone")
	var s := KvScreen.new()
	s.line_bad = 1.0
	for i in 10:
		s._line(0.1)
	assert_near(s._line_k, 1.0, 0.01)
	s.line_bad = 0.0
	for i in 15:
		s._line(0.1)
	assert_near(s._line_k, 1.0, 0.01, "stays a moment")
	for i in 15:
		s._line(0.1)
	assert_eq(s._line_k, 0.0, "and goes")
	s.free()
	l.free()
