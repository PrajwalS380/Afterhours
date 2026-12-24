extends "res://tests/test_case.gd"
## A whole case in the real lane, played with the real hand.


func _night(first := 0) -> KvNight:
	await get_tree().process_frame
	var n := KvNight.new()
	n.case.judge = KvPractice.new(first)
	n.case.book.file = "user://test_kv_night.json"
	get_tree().root.add_child(n)
	n.case._rng.seed = 5
	for i in 4:
		await get_tree().physics_frame
	return n


## Stands near this place, looks at it and uses the big button until it's done.
func _use(n: KvNight, id: String, at: Vector3) -> bool:
	for turn in 12:
		var a := TAU * turn / 12.0
		for far: float in [0.55, 0.9, 1.3]:
			var p := at + Vector3(sin(a), 0, cos(a)) * far
			p.y = _floor(n, p, at.y)
			if is_nan(p.y):
				continue
			n.walker.place(p, atan2(-(at.x - p.x), -(at.z - p.z)))
			for i in 3:
				await get_tree().physics_frame
			if str(n.walker.screen.hand.chosen.get("id", "")) != id:
				continue
			n.walker.screen.hand.press()
			for i in 50 if n.walker.screen.hand.chosen.has("hold") else 2:
				await get_tree().physics_frame
			n.walker.screen.hand.release()
			await get_tree().physics_frame
			return true
	print("   can't use ", id, " at ", at)
	return false


## A floor to stand on, near below this height and with room for a body.
func _floor(n: KvNight, p: Vector3, y: float) -> float:
	var space := n.get_world_3d().direct_space_state
	var r := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(p.x, y + 0.5, p.z), Vector3(p.x, y - 2.0, p.z), 16))
	if r.is_empty() or r.normal.y < 0.7:
		return NAN
	var q := PhysicsShapeQueryParameters3D.new()
	var c := CapsuleShape3D.new()
	c.radius = 0.24
	c.height = 1.5
	q.shape = c
	q.collision_mask = 16
	q.transform.origin = r.position + Vector3.UP * 0.85
	return r.position.y + 0.02 if space.intersect_shape(q, 1).is_empty() else NAN


func test_every_place_can_be_touched() -> void:
	var lane := KvLane.new()
	lane.solid = false
	add_child(lane)
	var w := KvLaneWalk.body(lane.plan, 1.7)
	w.walk_from(Vector3(19, lane.plan.street(19), 0))
	for m: Dictionary in lane.plan.route:                # and over the roofs (test_kv_ways proves each move)
		w.walk_from(m.to)
	for p: String in KvPlaces.SMALL + KvPlaces.BIG:
		var at := KvPlaces.at(p, "c3", lane)
		assert_true(at != Vector3.INF and w.touches(at), "%s: %s" % [p, at])
	for i in 9:
		var at := KvPlaces.at(KvPlaces.ROOM, "c%d" % i, lane)
		assert_true(w.touches(at), "in the room, c%d: %s" % [i, at])
	lane.free()


func test_no_two_clues_in_one_place() -> void:
	var lane := KvLane.new()
	lane.solid = false
	add_child(lane)
	var j := KvPractice.new()
	for k in j.cases.size():
		j.n = k
		for by in 3:
			j.moved = by
			var at := []
			for q: Dictionary in j.places().places:
				if q.sense != "heard" and not q.carried:
					var p := KvPlaces.at(q.place.where, q.clue_id, lane)
					if p != Vector3.INF:
						assert_true(at.all(func(o: Vector3) -> bool: return o.distance_to(p) > 0.4), "case %d, %s apart" % [k, q.clue_id])
						at.append(p)
	lane.free()


func test_practice_cases_can_be_solved_and_never_by_one_proof() -> void:
	var j := KvPractice.new()
	assert_eq(j.cases.size(), 24, "24 nights")
	for c: Dictionary in j.cases:
		var cleared := {}
		for q: Dictionary in c.clues:
			assert_true(q.clears.size() < 3, "one clue doesn't say it all")
			assert_true(c.truth.who not in q.clears, "nothing clears the one who did it")
			for w: String in q.clears:
				cleared[w] = true
		assert_eq(cleared.size(), 3, "three people can be ruled out")


func test_a_whole_night() -> void:
	var n: KvNight = await _night()
	var c := n.case
	assert_eq(c.book.suspects.size(), 4, "four faces")
	assert_true("floor" in c.say.text, "one hint")
	assert_true(await _use(n, "clue/c0", c.where["c0"]), "the board")
	assert_eq(c.book.clues.size(), 1, "the first paper")
	assert_true(await _use(n, "watch", KvPlaces.at(KvPlaces.ROOM, "c0", n.lane)), "the watch")
	assert_true(n.past.on, "eight seconds of the past")
	for i in 250:
		await get_tree().physics_frame
	for i in 12:                                   # everything that lies somewhere
		var left := c.where.keys()
		if left.is_empty():
			break
		assert_true(await _use(n, "clue/" + left[0], c.where[left[0]]), "found " + left[0])
	assert_true(c.where.is_empty(), "nothing left lying: %s" % [c.where])
	for id: String in c.told_by.values():          # everybody who knows something
		n.folk.still = true
		assert_true(await _use(n, id, n.folk.at(id) + Vector3.UP), "talk to " + id)
	assert_true(c.told_by.is_empty(), "all told: %s" % [c.told_by])
	var who := c.carrier
	assert_true(who != "" and c.book.suspect_name(who) == "", "a stranger has the note")
	for ask in 2:
		assert_true(await _use(n, who, n.folk.at(who) + Vector3.UP), "talk to the stranger")
		assert_true(c.round_.is_open(), "three ways")
		c._choose("talk")
		c.round_.close()
	assert_eq(c.book.clues.size(), 9, "all nine")
	# two proofs that clear two different people, and the right face
	var truth: Dictionary = c.judge.cases[0].truth
	var proofs := []
	var seen := {}
	for q: Dictionary in c.judge.cases[0].clues:
		if q.clears.size() > 0 and not seen.has(q.clears[0]) and proofs.size() < 2:
			seen[q.clears[0]] = true
			proofs.append(q.id)
	c.open_wall()
	assert_true(c.page is KvWall and not n.walker.screen.enabled, "the wall")
	c.page.accuse_pressed.emit(truth.who)
	assert_true(c.page is KvAccuse, "the table")
	c.page.proofs = proofs
	await c.page.say()
	assert_eq(c.page.result, "right", "solved")
	c.page.closed.emit()
	for i in 3:
		await get_tree().physics_frame
	assert_true(c.page == null and n.reveal.on and not n.moment.on, "first the film (D-1775)")
	assert_eq(n.reveal.figure.who, truth.who, "with the one who did it")
	n.reveal._t = KvReveal.LASTS
	for i in 4:
		await get_tree().process_frame
	assert_true(c.page == null and n.walker.screen.enabled, "back in the lane")
	assert_true(n.moment.on, "and it is 3:17")
	n.moment._stop()
	for i in 240:
		await get_tree().physics_frame
	assert_eq(n.home.state, "home", "at home, and the lamp burns (D-1777)")
	assert_eq(c.judge.n, 0, "still the same night until you lie down")
	n.home.sleep()
	for i in 90:
		await get_tree().physics_frame
	assert_true(n.minute < 1.0 and n.walker.body.global_position.distance_to(KvNight.START) < 0.6 and n.walker.screen.enabled, "at home again")
	assert_true(c.judge.n == 1 and c.book.state == "open" and c.book.clues.is_empty(), "another night")
	n.free()


func test_holding_somebody_up() -> void:
	var ends := {}
	for k in 14:
		var n: KvNight = await _night(k)
		var c := n.case
		n.folk.still = true
		c._rng.seed = k * 77
		var who := c.carrier
		if who == "":
			n.free()
			continue
		for again in 4:                            # they may have something to tell first
			if not c.round_.is_open():
				await _use(n, who, n.folk.at(who) + Vector3.UP)
		c.round_.close()
		c._choose("take")
		assert_true(c.holdup.deal_of("you") > 0, "it begins")
		var how := []
		c.holdup.ended.connect(func(d: Dictionary) -> void: how.append(d.how))
		for i in 700:
			await get_tree().physics_frame
			if c.round_.is_open():
				var pick: String = "take" if "take" in c.round_.choices and k % 2 == 0 else "search" if k % 3 else "let_go"
				c.round_.close()
				c._choose(pick)
			if not how.is_empty():
				break
		assert_eq(how.size(), 1, "it always ends, night %d" % k)
		ends[how[0] if how else "?"] = true
		assert_eq(c._busy_with, "", "free again")
		assert_true(n.folk.hands_up.is_empty(), "hands down")
		assert_true(how != ["given"] or c.carried == "", "the note is read")
		assert_true(n.folk.people[who].trust("you") < 0.0, "and it's remembered")
		assert_true(n.folk.people[who].bag.all(func(t: Dictionary) -> bool: return t.name != "A folded note"), "no paper left behind")
		n.free()
	assert_true(ends.size() >= 3, "it goes differently: %s" % [ends.keys()])
