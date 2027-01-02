extends "res://tests/test_case.gd"
## S-30: the room page: a code with six letters, seats, rules, keys, invitations; a room on this phone without a server;
## and back into the same room after a match (chapter 66).


class FakeApi:
	extends RefCounted
	var calls: Array = []
	var dressed: Array = []
	var room: Variant = null
	var line := true
	var refuse := ""

	func signed_in() -> bool:
		return line

	func _view() -> Dictionary:
		return {"ok": true, "data": {"room": room}} if refuse == "" else {"ok": false, "error": refuse}

	func make(mine: bool, key := "none") -> void:
		room = {"id": "r1", "code": "K7QP2M", "mine": mine, "bots": true, "max": 10, "match": null, "mode": "kv_survive", "teams": 50, "team_size": 1,
			"kv": {"level": 1, "rules": KvMatch.checked({}), "changed": [], "key": key, "key_until": 0, "helper": false},
			"members": [{"user_id": "me", "username": "me", "team": 0, "owner": mine, "here": true}, {"user_id": "friend", "username": "nova", "team": 1, "owner": not mine, "here": true}]}

	func room_get() -> Dictionary: return _view()
	func room_create(_b := true) -> Dictionary: calls.append(["create"]); make(true); return _view()
	func room_join(code: String) -> Dictionary:
		calls.append(["join", code])
		if refuse == "":
			make(false)
		return _view()

	func room_join_invite(id: String) -> Dictionary: calls.append(["invite_in", id]); make(false); return _view()
	func room_leave() -> Dictionary: calls.append(["leave"]); room = null; return {"ok": true, "data": {}}
	func room_kick(id: String) -> Dictionary: calls.append(["kick", id]); return _view()
	func room_new_code() -> Dictionary: calls.append(["code"]); return _view()
	func room_invite(id: String) -> Dictionary: calls.append(["ask", id]); return {"ok": true, "data": {}}
	func room_invites() -> Dictionary: return {"ok": true, "data": {"invites": [{"id": "i1", "from": {"username": "nova"}, "mode": "kv_ladder", "people": 3}]}}
	func room_keys() -> Dictionary: return {"ok": true, "data": {"keys": {"room": 1, "master": 0}}}
	func connection_list() -> Dictionary: return {"ok": true, "data": {"connections": [{"user_id": "a", "username": "asleep", "status": "offline"}, {"user_id": "b", "username": "awake", "status": "online"}]}}
	func room_use_key(kind: String, order: String) -> Dictionary: calls.append(["key", kind, order]); room.kv.key = kind; return _view()

	func room_start() -> Dictionary:
		calls.append(["start"])
		room.match = {"host": "h", "port": 1, "token": "t%d" % Time.get_ticks_usec(), "mode": "kv_survive"}
		return _view()

	func room_set(w: Dictionary) -> Dictionary:
		if w.has("dress"):                   # said by itself, whatever was touched
			dressed.append(w.dress)
			return _view()
		calls.append(["set", w])
		for k: String in w:
			if k == "rules":
				room.kv.rules.merge(w.rules, true)
			elif k == "level":
				room.kv.level = w.level
			elif k == "team":
				room.members[0].team = w.team
			else:
				room[k] = w[k]
		return _view()


func _lobby(api: FakeApi) -> KvLobby:
	var r := KvLobby.new()
	r.api = api
	r._signs = func() -> void: pass
	return r


func _home(api: FakeApi) -> KvFireside:
	KvLobby._kept = _lobby(api)
	KvStory.news = {}
	KvHomeFace._shown_once = true
	var h := KvFireside.new()
	add_child(h)
	h.face.set_anchors_preset(Control.PRESET_TOP_LEFT)
	h.face.size = Vector2(1600, 720)
	h.face.show_page("room")
	h.face._in = 1.0
	return h


func _done(h: KvFireside) -> void:
	h.free()
	KvLobby._kept = null
	KvMatch.wanted = {}


func _frames(h: KvFireside, n := 3) -> void:
	for i in n:
		h.face.queue_redraw()
		await get_tree().process_frame


func _ids(h: KvFireside) -> Array:
	return h.face._hits.map(func(q: Array) -> String: return q[1])


func test_a_code_is_cleaned_and_sent_only_when_it_is_whole() -> void:
	var api := FakeApi.new()
	var r := _lobby(api)
	assert_eq(KvLobby.clean(" k7q-p2m "), "K7QP2M")
	assert_eq(KvLobby.clean("O0I1L"), "", "letters that look alike don't exist")
	assert_false(await r.join("K7Q"))
	assert_eq(api.calls.size(), 0)
	assert_true(await r.join("k7qp2m"))
	assert_eq(api.calls[-1], ["join", "K7QP2M"])
	assert_true(r.inside())
	assert_false(r.leads(), "a guest changes nothing")
	await r.set_mode("kv_ladder")
	assert_eq(api.calls.size(), 1)


func test_the_wrong_code_says_so_and_stays_outside() -> void:
	var api := FakeApi.new()
	api.refuse = "No room"
	var r := _lobby(api)
	var heard: Array = []
	r.said.connect(func(w: String, good: bool) -> void: heard.append([w, good]))
	assert_false(await r.join("K7QP2M"))
	assert_eq(heard, [["No room", false]])
	assert_false(r.inside())


func test_rules_of_a_master_key_are_shut_without_it() -> void:
	var api := FakeApi.new()
	api.make(true)
	var r := _lobby(api)
	await r.reload()
	assert_true(r.shut("damage"))
	await r.turn("damage")
	assert_eq(api.calls.size(), 0, "not even asked")
	await r.use_key("master")
	assert_eq(api.calls[-1][1], "master")
	assert_false(r.shut("damage"))
	await r.turn("damage")
	assert_eq(api.calls[-1][0], "set")
	assert_false(r.as_usual("damage"), "gold")
	await r.turn("damage", -1)
	assert_true(r.as_usual("damage"))


func test_friends_who_are_awake_come_first() -> void:
	var r := _lobby(FakeApi.new())
	await r.look_round()
	assert_eq(r.friends.map(func(p: Dictionary) -> String: return p.username), ["awake", "asleep"])
	assert_eq(r.invites.size(), 1)
	assert_eq(int(r.keys.room), 1)


func test_the_match_starts_once_for_everybody() -> void:
	var api := FakeApi.new()
	var r := _lobby(api)
	var got: Array = []
	r.starts.connect(func(m: Dictionary) -> void: got.append(m))
	await r.make()
	assert_false(await r.start(), "the server answers with the place")
	assert_eq(got.size(), 1)
	await r.reload()
	assert_eq(got.size(), 1, "the room remembers the match for a while: nobody goes twice")


func test_without_a_line_the_room_is_on_this_phone() -> void:
	var api := FakeApi.new()
	api.line = false
	var r := _lobby(api)
	await r.make("kv_deathmatch")
	assert_true(r.local and r.leads())
	assert_eq(api.calls.size(), 0)
	assert_false(r.shut("damage"), "every rule is free here")
	r.as_new()
	for q: String in r.rules_here():
		for i in KvMatch.RULES[q].of.size():
			await r.turn(q)
		assert_true(q == "level" or q == "team_size" or r.as_usual(q), q + " comes round")
	for m: String in KvRoomPage.MODES:
		await r.set_mode(m)
		assert_true(r.many() == 1 if m == "kv_armoury" else r.many() > 1, m)      # there you're alone with the guns
		assert_true(FileAccess.file_exists(KvHomeFace.LOOKS + KvRoomPage.SIGN[m] + ".webp"), "a picture of its own")
	await r.set_mode("kv_armoury")
	assert_eq(r.rules_here(), [])
	await r.set_mode("kv_duel")
	await r.turn("team_size")
	assert_eq(int(r.value("team_size")), 2)
	await r.turn("team_size")
	assert_eq(int(r.value("team_size")), 1, "no squads in a duel")
	await r.set_mode("kv_ladder")
	r.sit(3)
	assert_eq(r.room.members[0].team, 3)
	assert_true(await r.start())
	assert_eq(KvMatch.wanted.mode, "kv_ladder")
	KvMatch.wanted = {}
	r.leave()
	assert_false(r.inside())


func test_the_page_everything_is_large_enough_and_nothing_overlaps() -> void:
	var api := FakeApi.new()
	var h := _home(api)
	for size: Vector2 in [Vector2(1600, 720), Vector2(1280, 720), Vector2(960, 720), Vector2(1680, 720)]:
		h.face.size = size
		h.face._l = size.y * 0.055
		h.face._r = size.x - size.y * 0.055
		for state in 5:
			match state:
				0: h.face.room.r.room = {}
				1: api.make(true); await h.face.room.r.reload()
				2: api.room.mode = "kv_deathmatch"; api.room.teams = 2; api.room.team_size = 8; await h.face.room.r.reload()
				3: h.face.room.asks = true
				4: h.face.room.asks = false; api.make(false); await h.face.room.r.reload()
			await _frames(h)
			var hits := h.face._hits.filter(func(q: Array) -> bool: return q[1] != "back")
			assert_true(hits.size() >= (8 if state < 4 else 3), "%s state %d: %d" % [size, state, hits.size()])
			for i in hits.size():
				var a: Rect2 = hits[i][0]
				assert_true(a.position.x >= 0.0 and a.end.x <= size.x + 0.5 and a.end.y <= size.y, "%s in the picture %s" % [hits[i][1], a])
				assert_true(minf(a.size.x, a.size.y) >= size.y * 0.055, "%s large enough %s" % [hits[i][1], a])
				for j in range(i + 1, hits.size()):
					if str(hits[i][1]).begins_with("room:sit") or str(hits[j][1]).begins_with("room:sit"):
						continue                 # the small sign lies on the team's plate on purpose
					assert_false(a.grow(-1.0).intersects((hits[j][0] as Rect2).grow(-1.0)), "%s over %s at %s" % [hits[i][1], hits[j][1], size])
	_done(h)


func test_touches_do_what_they_say() -> void:
	var api := FakeApi.new()
	var h := _home(api)
	await _frames(h)
	var p := h.face.room
	for c in "K7QP2":
		h.face.choose("room:key:" + c)
	h.face.choose("room:rub")
	assert_eq(p.typed, "K7QP")
	h.face.choose("room:key:2")
	h.face.choose("room:key:M")
	await _frames(h)
	assert_eq(api.calls[-1], ["join", "K7QP2M"])
	assert_eq(p.typed, "")
	assert_false("room:start" in _ids(h), "only the host starts")
	h.face.choose("room:leave")
	await _frames(h)
	assert_true(p.r.inside(), "one touch isn't enough")
	h.face.choose("room:leave")
	await _frames(h)
	assert_false(p.r.inside())
	h.face.choose("room:accept:i1")
	await _frames(h)
	assert_eq(api.calls[-1], ["invite_in", "i1"])
	h.face.back()
	assert_eq(h.face.page, "")
	assert_true(h.face.room == null)
	_done(h)


func test_a_slip_of_the_finger_throws_nobody_out() -> void:
	var api := FakeApi.new()
	var h := _home(api)
	h.face.choose("room:make")
	await _frames(h)
	api.room.members.append({"user_id": "third", "username": "ash", "team": 0, "owner": false, "here": true})
	h.face.choose("room:kick:friend")
	await _frames(h)
	assert_false(["kick", "friend"] in api.calls, "the first touch only lights it up")
	h.face.choose("room:kick:third")
	h.face.choose("room:copy")
	h.face.choose("room:kick:third")
	assert_false(["kick", "third"] in api.calls, "another face or another button puts it out")
	h.face.room.step(KvRoomPage.OUT_S + 0.1)
	h.face.choose("room:kick:third")
	assert_false(["kick", "third"] in api.calls, "and so do three seconds")
	h.face.choose("room:kick:third")
	assert_true(["kick", "third"] in api.calls)
	_done(h)


func test_after_the_match_the_room_is_open_again() -> void:
	var api := FakeApi.new()
	api.line = false
	KvHomeFace.opens = "room"
	var h := _home(api)
	await _frames(h)
	assert_eq(h.face.page, "room")
	assert_eq(KvHomeFace.opens, "")
	_done(h)


## D-1933: whoever is in the room stands on the ferry's deck, and the shore comes back when they leave.
func test_the_room_waits_on_the_ferry() -> void:
	var p := func(id: String, here: bool) -> Dictionary: return {"user_id": id, "username": id, "here": here}
	var some := [p.call("a", true), p.call("b", false), p.call("me", true), p.call("c", true)]
	assert_eq(KvDeckWait.in_order(some, 9).map(KvDeckWait.who_is), ["me", "a", "c"], "you first; without a line nobody stands there")
	assert_eq(KvDeckWait.in_order(some, 2).size(), 2)
	assert_eq(KvDeckWait.body_of("a"), KvDeckWait.body_of("a"))
	var api := FakeApi.new()
	KvDeckWait.wanted = true
	var h := _home(api)
	h.face.room.step(0.1)
	assert_true(h.face.room.deck == null, "in none yet")
	api.make(true)
	await h.face.room.r.reload()
	h.face.room.step(0.1)
	var d: KvDeckWait = h.face.room.deck
	assert_true(d != null)
	for i in 400:
		await get_tree().process_frame
		if d.shine >= 1.0 and d.there.size() == 2:
			break
	assert_eq(d.there.keys(), ["me", "friend"])
	assert_true(d.size.x > 100.0 and d.size.y > 100.0, "its picture fills the page")
	assert_true(get_viewport().disable_3d, "the shore isn't drawn behind it")
	h.face.go_room()
	h.face.set_process(false)
	assert_near(h.face._stays(), KvDeckWait.LEAVES_S, 0.001)
	assert_true(d.leaves(), "she casts off")
	api.room = null
	await h.face.room.r.reload()
	h.face.room.step(0.1)
	for i in 200:
		if not is_instance_valid(d):
			break
		await get_tree().process_frame
	assert_false(is_instance_valid(d))
	assert_false(get_viewport().disable_3d, "and the shore is back")
	KvDeckWait.wanted = false
	_done(h)


## LB-5: the others stand there in what they wear, and somebody who changes is seen changed.
func test_everybody_wears_their_own_on_the_deck() -> void:
	var nova := {"user_id": "nova", "here": true}
	assert_eq(KvDeckWait.dress_of(nova).who, KvDeckWait.body_of("nova"), "an older phone says nothing")
	assert_eq(KvDeckWait.dress_of(nova).wear.size(), 1)
	nova.dress = {"who": "meera", "wear": ["oilskin", "crown_of_lies", 7], "set": "rainkeeper,nothing"}
	assert_eq(KvDeckWait.dress_of(nova), {"who": "meera", "wear": ["oilskin"], "set": "rainkeeper"})
	nova.dress = {"who": "the_lead", "wear": "x"}
	assert_eq(KvDeckWait.dress_of(nova).who, KvDeckWait.body_of("nova"), "nobody the game doesn't know")
	var api := FakeApi.new()
	var h := _home(api)
	api.make(true)
	await h.face.room.r.reload()
	await h.face.room.r.reload()
	assert_eq(api.dressed.size(), 1, "said once")
	assert_eq(api.dressed[0].who, h.story.who)
	h.story.who = "meera" if h.story.who != "meera" else "p_dev"
	await h.face.room.r.reload()
	assert_eq(api.dressed.size(), 2, "and again when it is another")
	_done(h)
