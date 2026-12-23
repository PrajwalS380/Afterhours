extends "res://tests/test_case.gd"
## The hold-up: all five answers, both sides, and everything that must never happen (piece 16).


func _thing(n: String, coins: int, kind := "thing", grams := 100, mine := false) -> Dictionary:
	return {"name": n, "coins": coins, "kind": kind, "grams": grams, "mine": mine}


func _who(id: String, bag := [], level := 9) -> Dictionary:
	return {"id": id, "level": level, "player": true, "bag": bag, "room_grams": 5000}


func _rich() -> Array:
	return [_thing("Purse", 60, "cash"), _thing("Radio", 30), _thing("Coat", 20, "coat", 900), _thing("Torn note", 0), _thing("The watch", 0, "thing", 50, true)]


func _worth(bag: Array) -> int:
	return bag.reduce(func(s: int, t: Dictionary) -> int: return s + int(t.coins), 0)


func test_who_can_be_asked() -> void:
	var h := KvHoldup.new()
	var a := _who("a")
	var b := _who("b", _rich())
	assert_eq(h.demand(a, b, "cash", 12.5, true, 0.0), "far", "12 m")
	assert_eq(h.demand(a, b, "cash", NAN, true, 0.0), "far", "a broken number is far")
	assert_eq(h.demand(a, b, "cash", 5.0, false, 0.0), "blocked", "a wall between")
	assert_eq(h.demand(a, _who("c", [], 2), "cash", 5.0, true, 0.0), "new_here", "level 2 is safe")
	assert_eq(h.demand(a, a, "cash", 0.0, true, 0.0), "wrong", "not yourself")
	assert_eq(h.demand(a, b, "life", 5.0, true, 0.0), "wrong", "only the four words")
	b.at_door_m = 4.0
	assert_eq(h.demand(a, b, "cash", 5.0, true, 0.0), "home", "own front door")
	b.at_door_m = 40.0
	assert_eq(h.demand(a, b, "cash", 5.0, true, 0.0), "", "now it's possible")
	assert_eq(h.demand(_who("c"), b, "bag", 5.0, true, 0.1), "busy", "one at a time")


func test_give() -> void:
	var h := KvHoldup.new()
	var a := _who("a")
	var b := _who("b", _rich())
	h.demand(a, b, "cash", 5.0, true, 0.0)
	var id := h.deal_of("b")
	assert_true(not h.answer(id, "a", "give", 1.0), "the robber can't answer for them")
	assert_true(h.answer(id, "b", "give", 1.0), "hands up")
	assert_true(h.decide(id, "a", "take", 2.0), "taken")
	assert_eq(_worth(a.bag), 55, "half of 110, the cash is split")
	assert_eq(_worth(b.bag), 55, "nothing is made or lost")
	assert_true(not h.decide(id, "a", "take", 2.1), "not twice")
	assert_eq(h.demand(_who("c"), b, "bag", 5.0, true, 15.0), "peace", "twenty seconds of peace")
	assert_eq(h.demand(a, b, "bag", 5.0, true, 60.0), "tonight", "and not by the same one tonight")
	assert_eq(h.demand(_who("c"), b, "bag", 5.0, true, 60.0), "", "but by another")


func test_bluff_believed_and_not_believed() -> void:
	for believed in [true, false]:
		var h := KvHoldup.new()
		var a := _who("a")
		var b := _who("b", _rich())
		h.demand(a, b, "bag", 5.0, true, 0.0)
		var id := h.deal_of("b")
		h.answer(id, "b", "bluff", 1.0, ["Radio", "A crown"])
		assert_eq(h.deals[id].shown.size(), 1, "only what they really have")
		if believed:
			h.decide(id, "a", "take", 2.0)
			assert_eq(a.bag.map(func(t: Dictionary) -> String: return t.name), ["Radio"], "the purse is saved")
		else:
			h.decide(id, "a", "search", 2.0)
			h.tick(7.9)
			assert_eq(a.bag.size(), 0, "six seconds, with your back open")
			h.tick(8.1)
			assert_true(_worth(a.bag) == 55, "found, but never more than half: %d" % _worth(a.bag))
			assert_true(b.bag.any(func(t: Dictionary) -> bool: return t.name == "The watch"), "never the watch")


func test_stall_once_then_silence() -> void:
	var h := KvHoldup.new()
	var a := _who("a")
	var b := _who("b", _rich())
	h.demand(a, b, "cash", 5.0, true, 0.0)
	var id := h.deal_of("b")
	assert_true(h.answer(id, "b", "stall", 3.5), "talk")
	assert_true(not h.answer(id, "b", "stall", 4.0), "only once")
	h.tick(7.0)
	assert_eq(h.deals[id].state, "asked", "four more seconds")
	h.tick(7.6)
	assert_eq(h.deals[id].state, "hands_up", "silence: hands go up, nothing is said")
	h.decide(id, "a", "take", 8.0)
	assert_eq(a.bag.size(), 0, "and nothing was held out")


func test_run_and_fight_end_the_talk() -> void:
	for how: String in ["run", "fight"]:
		var h := KvHoldup.new()
		var b := _who("b", _rich())
		var ends := []
		h.ended.connect(func(d: Dictionary) -> void: ends.append(d.how))
		h.demand(_who("a"), b, "cash", 5.0, true, 0.0)
		h.answer(h.deal_of("b"), "b", how, 1.0)
		assert_eq(ends, ["ran" if how == "run" else "fought"], how)
		assert_eq(b.bag.size(), 5, "nothing moved")
		assert_true(not h.safe_until.has("b"), "whoever runs chose the danger")


func test_letting_go_is_remembered() -> void:
	var h := KvHoldup.new()
	var b := _who("b", _rich())
	h.demand(_who("a"), b, "coat", 5.0, true, 0.0)
	var id := h.deal_of("b")
	h.answer(id, "b", "give", 1.0)
	h.decide(id, "a", "let_go", 2.0)
	assert_eq(h.mercy.a, 1, "mercy")
	assert_eq(b.bag.size(), 5, "keeps the coat")


func test_the_only_coat_stays() -> void:
	var bag := [_thing("Coat", 5, "coat"), _thing("Purse", 100, "cash")]
	assert_true(KvHoldup.fair(bag, KvHoldup.wish(bag, "coat")).is_empty(), "nobody goes home without coat and gun")
	bag.append(_thing("Pistol", 50, "gun"))
	assert_eq(KvHoldup.fair(bag, KvHoldup.wish(bag, "coat")).size(), 1, "with a gun left, the coat can go")


func test_a_lost_phone_moves_nothing() -> void:
	var h := KvHoldup.new()
	var b := _who("b", _rich())
	h.demand(_who("a"), b, "cash", 5.0, true, 0.0)
	h.broken("a", 1.0)
	assert_eq(b.bag.size(), 5, "nothing moved")
	assert_eq(h.deal_of("b"), 0, "over")
	h.demand(_who("c"), b, "cash", 5.0, true, 30.0)
	h.broken("b", 31.0)
	assert_eq(h.deals.size(), 0, "the other way round too")


func test_raised_hands_are_protected() -> void:
	var h := KvHoldup.new()
	var shame := []
	h.shame.connect(func(w: String, v: String) -> void: shame.append([w, v]))
	var b := _who("b", _rich())
	h.demand(_who("a"), b, "cash", 5.0, true, 0.0)
	assert_true(not h.hurt("a", "b", 0.5), "before the answer it's an ordinary shot")
	h.answer(h.deal_of("b"), "b", "give", 1.0)
	assert_true(h.hurt("c", "b", 1.5), "by anybody")
	assert_eq(shame, [["c", "b"]], "the whole street knows")


func test_three_times_a_week() -> void:
	var h := KvHoldup.new()
	h.start_night({"a>b": 3})
	assert_eq(h.demand(_who("a"), _who("b", _rich()), "cash", 5.0, true, 0.0), "week", "enough")


func test_too_heavy_stays() -> void:
	var h := KvHoldup.new()
	var a := _who("a")
	a.room_grams = 50
	var b := _who("b", [_thing("Anvil", 10, "thing", 9000), _thing("Ring", 10, "thing", 5), _thing("Lamp", 90)])
	h.demand(a, b, "bag", 5.0, true, 0.0)
	h.answer(h.deal_of("b"), "b", "give", 1.0)
	h.decide(1, "a", "take", 2.0)
	assert_eq(a.bag.map(func(t: Dictionary) -> String: return t.name), ["Ring"], "only what fits")
	assert_eq(_worth(a.bag) + _worth(b.bag), 110, "nothing is lost")


func test_a_thousand_robberies_make_and_lose_nothing() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 317
	for n in 1000:
		var h := KvHoldup.new()
		var bag := []
		for i in rng.randi_range(0, 6):
			bag.append(_thing("t%d" % i, rng.randi_range(0, 90), ["cash", "coat", "gun", "thing"][rng.randi() % 4], rng.randi_range(1, 3000), rng.randf() < 0.1))
		var a := _who("a")
		var b := _who("b", bag)
		var before := _worth(bag)
		var mine := bag.filter(func(t: Dictionary) -> bool: return t.mine).size()
		h.demand(a, b, KvHoldup.ASKS[rng.randi() % 4], 3.0, true, 0.0)
		h.answer(1, "b", KvHoldup.ANSWERS[rng.randi() % 5], 1.0, ["t0", "t2"])
		h.decide(1, "a", ["take", "search", "let_go"][rng.randi() % 3], 2.0)
		for t in 40:
			h.tick(2.0 + t)
		assert_eq(_worth(a.bag) + _worth(b.bag), before, "sum, round %d" % n)
		assert_true(_worth(a.bag) <= ceili(before * 0.5), "half at most, round %d" % n)
		assert_eq(b.bag.filter(func(t: Dictionary) -> bool: return t.mine).size(), mine, "protected things, round %d" % n)
		assert_true(h.deals.is_empty(), "always comes to an end, round %d" % n)


func test_residents_answer_in_their_own_way() -> void:
	var all := KvLanePeople.all()
	var count := func(id: String, near: Dictionary) -> Dictionary:
		var c := {"give": 0, "bluff": 0, "stall": 0, "fight": 0, "run": 0}
		for i in 200:
			c[KvHoldup.resident_answers(all[id], "me", "bag", near, i / 200.0).how] += 1
		return c
	var kale: Dictionary = count.call("kale", {"meters": 1.5})
	assert_eq(kale.fight, 0, "a man of 74 doesn't fight")
	var bharucha: Dictionary = count.call("bharucha", {"meters": 4.0})
	assert_true(bharucha.bluff > kale.bluff, "who has a silver box hides it: %s" % bharucha)
	var alone: Dictionary = count.call("farid", {"meters": 4.0})
	var friends: Dictionary = count.call("farid", {"meters": 4.0, "friends": 2})
	assert_true(friends.stall > alone.stall * 2, "with friends near he talks: %s %s" % [alone, friends])
	assert_true(count.call("gopi", {"meters": 9.0}).run > count.call("gopi", {"meters": 2.0}).run, "far away, the young run")
	for how: String in alone:
		if how != "fight":
			assert_true(alone[how] > 0, "every answer can happen: " + how)
