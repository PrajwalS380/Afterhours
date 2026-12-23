extends "res://tests/test_case.gd"
## The hidden director: rhythm, a budget, never into a danger.


## A night of 27 minutes. `busy` s between two decisions.
func _play(busy: float, danger: float, seed_: int) -> KvDirector:
	var d := KvDirector.new()
	d.start_night(seed_)
	for s in 27 * 60:
		if busy > 0.0 and fmod(s, busy) < 1.0:
			d.decided()
		d.second(s / 60.0, 0.45, danger, KvDirector.OFFERS.keys())
	return d


func test_only_when_nothing_happens() -> void:
	assert_eq(_play(60.0, 0.0, 1).log_, [], "who is busy is left alone")
	var d := _play(0.0, 0.0, 1)
	assert_true(d.log_.size() >= 6, "a quiet night gets %d offers" % d.log_.size())
	assert_true(d.budget >= 0, "never more than 12 points")
	for i in d.log_.size() - 1:
		assert_true(d.log_[i + 1].s - d.log_[i].s >= 90.0, "with room between")
		assert_true(d.log_[i + 1].what != d.log_[i].what, "never the same twice in a row")


func test_danger_is_left_alone_then_relieved() -> void:
	var d := _play(0.0, 0.95, 2)
	assert_true(d.log_.all(func(l: Dictionary) -> bool: return l.what == "relief"), "nothing is added to a danger")
	assert_true(d.log_.size() >= 1 and absf(d.log_[0].s - 180.0) < 2.0, "after three minutes there's a way out")
	var f := KvDirector.new()
	f.start_night(3)
	f.falls = 2
	assert_eq(f.second(5.0, 0.3, 0.0, []), "relief", "two falls: a kind street")


func test_it_learns_a_little() -> void:
	var likes := KvDirector.new()
	var not_ := KvDirector.new()
	for night in 8:
		likes.start_night(night)
		not_.start_night(night)
		for s in 1500:
			if likes.second(s / 60.0, 0.45, 0.0, KvDirector.OFFERS.keys()) != "":
				likes.decided()
			not_.second(s / 60.0, 0.45, 0.0, KvDirector.OFFERS.keys())
	assert_true(likes.offset > 0.05 and likes.offset <= 0.15 and not_.offset < -0.05 and not_.offset >= -0.15, "%.2f %.2f" % [likes.offset, not_.offset])


func test_every_night_differs() -> void:
	var seen := {}
	for i in 20:
		seen[str(_play(0.0, 0.0, i).log_.map(func(l: Dictionary) -> String: return l.what))] = true
	assert_true(seen.size() >= 18, "%d of 20 different" % seen.size())


func _night(x: float) -> KvNight:
	await get_tree().process_frame
	var n := KvNight.new()
	n.case.book.file = "user://test_kv_night.json"
	get_tree().root.add_child(n)
	n.offers.on = false
	for i in 4:
		await get_tree().physics_frame
	n.walker.place(Vector3(x, n.lane.plan.street(x) + 0.05, 0.0), -PI / 2)
	n.minute = 8.0
	for i in 20:
		await get_tree().physics_frame
	return n


func test_the_lane_can_do_them_all() -> void:
	var n: KvNight = await _night(40.0)
	var o := n.offers
	var can := o.possible()
	for what: String in ["whistle", "knock", "telephone", "clocks", "clatter", "lamp", "power_cut"]:
		assert_true(what in can, what + " is possible")
		o.offer(what)
		assert_eq(o.doing.what, what)
		if what in ["knock", "clatter"]:
			assert_true(not o._in_sight(o.doing.at) and o.doing.at.distance_to(n.walker.body.global_position) >= 5.0, what + ": not before your eyes")
	assert_true(n.case.where.values().any(func(p: Vector3) -> bool: return p.distance_to(o._clue_place()) < 0.01), "the noise comes from a clue")
	var full := o._flicker.map(func(f: Dictionary) -> float: return f.full)
	var lamps := o._flicker.map(func(f: Dictionary) -> OmniLight3D: return f.lamp)
	for i in 120:
		await get_tree().physics_frame
	assert_true(lamps.filter(func(l: OmniLight3D) -> bool: return l.light_energy == 0.0).size() >= lamps.size() - 1, "dark")
	for i in 700:
		await get_tree().physics_frame
	assert_eq(lamps.map(func(l: OmniLight3D) -> float: return l.light_energy), full, "and light again")
	n.free()


func test_somebody_comes_to_you() -> void:
	var n: KvNight = await _night(40.0)
	var o := n.offers
	var id: String = n.folk.people.keys()[0]
	for k: String in n.folk.people:
		if n.folk.at(k).distance_to(n.walker.body.global_position) > 14.0 and n.folk.at(k).distance_to(n.walker.body.global_position) < 40.0:
			id = k
	n.case.told_by = {"c6": id}
	assert_true("visitor" in o.possible(), id + " could come")
	o.offer("visitor")
	for i in 1500:
		await get_tree().physics_frame
		if o._guest == "":
			break
	assert_eq(o._guest, "", id + " is here")
	assert_true("word" in n.case.say.text or n.case.say._next.any(func(l: Array) -> bool: return "word" in l[1]), "and speaks")
	n.free()


func test_their_sounds() -> void:
	for what in ["knock", "telephone", "whistle", "clocks", "clatter"]:
		var w := KvOffers.make(what)
		var top := 0
		var torn := 0
		for i in w.data.size() >> 1:
			var v := absi(w.data.decode_s16(i * 2))
			top = maxi(top, v)
			torn += 1 if v >= 31990 else 0
		assert_true(top > 7000 and torn < 30, "%s %d %d" % [what, top, torn])
