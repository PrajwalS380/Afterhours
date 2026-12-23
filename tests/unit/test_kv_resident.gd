extends "res://tests/test_case.gd"
## The people of the lane: their night, their bags, what they think of you (piece 15).


func test_the_ten_are_complete_and_grown_up() -> void:
	var all := KvLanePeople.all()
	assert_eq(all.size(), 10, "ten, the same as in the case factory")
	for id: String in all:
		var d: Dictionary = all[id].data
		assert_eq((d.habits as Array).size(), 3, id + " three habits")
		assert_eq((d.friends as Array).size(), 2, id + " two friends")
		for f: String in d.friends:
			assert_true(all.has(f) and f != id, id + " knows " + f)
		assert_true(d.enemy == "" or (all.has(d.enemy) and d.enemy not in d.friends), id + " enemy")
		assert_true(int(d.body.age) >= 21 and str(d.fear) != "", id + " adult, with a fear")
		var odd: Array = all[id].bag.filter(func(t: Dictionary) -> bool: return t.odd)
		assert_eq(odd.size(), 1, id + " carries one odd thing")
		assert_true(all[id].bag_grams() < 1500, id + " bag")


func test_names_and_odd_things_match_the_server() -> void:
	var src := FileAccess.get_file_as_string("res://server/src/kv/level1_pieces.ts")
	if src == "":
		src = FileAccess.get_file_as_string(ProjectSettings.globalize_path("res://") + "server/src/kv/level1_pieces.ts")
	assert_true(src != "", "server file found")
	for p: Dictionary in KvLanePeople.ALL:
		assert_true(src.contains('id: "%s", name: "%s", hand: "%s", item: "%s"' % [p.id, p.name, p.hand, p.bag[-1][0]]), p.id + " is the same person on the server")


func test_everyone_can_walk_their_night() -> void:
	for r: KvResident in KvLanePeople.all().values():
		var day: Array = r.data.day
		assert_eq(day[0][0], 0, r.id + " starts at 0")
		for i in range(1, day.size()):
			var way := KvResident.path(day[i - 1][1], day[i][1], r.data.gates)
			var far := 0.0
			for k in way.size() - 1:
				far += way[k].distance_to(way[k + 1])
			var there := float(day[i][0]) + far / float(r.data.get("pace", KvResident.PACE)) / 60.0
			var next := float(day[i + 1][0]) if i + 1 < day.size() else 40.0
			assert_true(next - there > 0.8, "%s has time at %s (%.1f min)" % [r.id, day[i][2], next - there])
			assert_eq(r.where(there + 0.01).doing, day[i][2], r.id + " arrives")


func test_nobody_jumps_and_the_lane_lives() -> void:
	var all := KvLanePeople.all()
	var last := {}
	for s in 2400:                                 # each second of the night
		var m := s / 60.0
		var outside := 0
		for r: KvResident in all.values():
			var w := r.where(m)
			if last.has(r.id):
				assert_true((w.at as Vector2).distance_to(last[r.id]) < 2.4, "%s at %.2f" % [r.id, m])
			last[r.id] = w.at
			outside += 1 if absf((w.at as Vector2).y) < 3.0 else 0      # in the lane, or behind an open front
		assert_true(outside >= 2, "somebody to see in the lane at %.2f" % m)


func test_nobody_stands_inside_another() -> void:
	var all: Array = KvLanePeople.all().values()
	for m in 160:
		var at := {}
		for r: KvResident in all:
			var w := r.where(m / 4.0)
			if w.walking:
				continue
			for other: String in at:
				assert_true((at[other] as Vector2).distance_to(w.at) >= 0.5, "%s and %s at %.2f" % [r.id, other, m / 4.0])
			at[r.id] = w.at


func test_a_shot_sends_them_away_and_they_come_back() -> void:
	var r: KvResident = KvLanePeople.all().farid
	r.send(5.0, Vector2(18.5, 3.4), "hide", 2.0)
	assert_eq(r.where(4.9).doing, "serve", "before")
	assert_eq(r.where(6.5).doing, "hide", "hidden")
	assert_eq(r.where(10.0).doing, "serve", "back at the kettle")


func test_trust_and_manner() -> void:
	var r: KvResident = KvLanePeople.all().farid
	assert_eq(r.manner("me"), "polite", "a stranger")
	for i in 30:
		r.remember("talked", "me", i)
	assert_near(r.trust("me"), 2.0, 0.01, "talking a lot doesn't buy a heart")
	r.remember("helped", "me", 31)
	r.remember("gave", "me", 32)
	assert_eq(r.manner("me"), "warm", "help does")
	r.remember("robbed", "me", 33)
	assert_eq(r.manner("me"), "avoids", "one robbery breaks more")
	assert_eq(r.manner("other"), "polite", "nobody else pays for it")


func test_news_travels_to_friends_once() -> void:
	var all := KvLanePeople.all()
	all.kale.remember("threatened", "me", 10.0)
	KvResident.gossip(all, 11.0)
	assert_eq(all.farid.trust("me"), 0.0, "not yet")
	KvResident.gossip(all, 13.5)
	KvResident.gossip(all, 20.0)
	assert_near(all.farid.trust("me"), -20.0, 0.01, "half, and once")
	assert_near(all.sohan.trust("me"), 0.0, 0.01, "a friend of a friend hasn't heard")


func test_twenty_memories_and_the_big_ones_stay() -> void:
	var r: KvResident = KvLanePeople.all().hari
	r.remember("robbed", "thief", 0.0)
	for i in 60:
		r.remember("helped" if i % 2 else "bought", "p%d" % i, i)
	assert_eq(r.memory.size(), 20, "no more than twenty")
	assert_eq(r.trust("thief"), -60.0, "the robbery isn't forgotten")


func test_bag_and_save() -> void:
	var r: KvResident = KvLanePeople.all().bharucha
	assert_eq(r.hand_over("Purse").coins, 38, "the purse")
	assert_true(r.hand_over("Purse").is_empty(), "only once")
	r.remember("robbed", "me", 3.0)
	var again: KvResident = KvLanePeople.all().bharucha
	again.restore(JSON.parse_string(JSON.stringify(r.save())))
	assert_eq(again.trust("me"), -60.0, "remembers tomorrow")
	assert_eq(again.bag.size(), 3, "and the purse stays gone")
	again.restore({"memory": [5, {"deed": "made up", "who": "me"}, null], "bag": "x", "calm": -4})
	assert_true(again.memory.is_empty(), "broken saves do no harm")


func test_a_new_night_keeps_what_you_did() -> void:
	var r: KvResident = KvLanePeople.all().farid
	r.remember("robbed", "me", 10.0)
	r.send(12.0, Vector2(100, 0.5), "hide", 5.0)
	r.new_night()
	assert_eq(r.where(14.0).doing, "serve", "back at the kettle")
	assert_true(r.trust("me") < -30.0, "but not a friend")
