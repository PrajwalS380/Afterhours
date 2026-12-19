extends "res://tests/test_case.gd"
## MM-007 (D-1068): private rooms with a code — the screen against a fake server, and a room match without bot teams.


class FakeApi:
	extends RefCounted
	var calls: Array = []
	var room: Variant = null
	var owner := true

	func _view() -> Dictionary:
		return {"ok": true, "data": {"room": room}}

	func _make(me_owner: bool) -> void:
		room = {"id": "r1", "code": "K7QP2M", "mine": me_owner, "bots": true, "max": 12, "match": null, "members": [
			{"user_id": BackendService.user_id, "username": "me", "team": 0, "owner": me_owner, "here": true},
			{"user_id": "friend", "username": "nova", "team": 1, "owner": not me_owner, "here": false}]}

	func room_get() -> Dictionary:
		calls.append(["get"])
		return _view()

	func room_create(bots := true) -> Dictionary:
		calls.append(["create", bots])
		_make(true)
		return _view()

	func room_join(code: String) -> Dictionary:
		calls.append(["join", code])
		_make(false)
		return _view()

	func room_set(changes: Dictionary) -> Dictionary:
		calls.append(["set", changes])
		if changes.has("bots"):
			room.bots = changes.bots
		if changes.has("team"):
			room.members[0].team = changes.team
		if changes.has("mode"):
			room.mode = changes.mode
			room.teams = 2 if changes.mode == "territory" else 6
			room.team_size = 6 if changes.mode == "territory" else 2
		return _view()

	func room_kick(uid: String) -> Dictionary:
		calls.append(["kick", uid])
		room.members = room.members.slice(0, 1)
		return _view()

	func room_new_code() -> Dictionary:
		calls.append(["code"])
		room.code = "ABCDEF"
		return _view()

	func room_start() -> Dictionary:
		calls.append(["start"])
		room.match = {"host": "h", "port": 7777, "token": "tok%d" % randi(), "cert": "", "ticket": "t", "duo": "", "mode": "last_call"}
		return _view()

	func room_leave() -> Dictionary:
		calls.append(["leave"])
		room = null
		return {"ok": true, "data": {"ok": true}}


func _screen(api: FakeApi) -> PrivateRoomScreen:
	var s := PrivateRoomScreen.new()
	s.api = api
	s.poll_s = 0.0
	s.size = Vector2(1280, 720)
	add_child(s)
	return s


func test_make_a_room_and_share_the_code() -> void:
	var api := FakeApi.new()
	var s := _screen(api)
	await get_tree().process_frame
	assert_true(s.find_child("Create", true, false) != null, "not in a room: make or join")
	await s.create()
	assert_eq(api.calls[-1], ["create", true])
	var code := s.find_child("Code", true, false) as Label
	assert_eq(code.text, "K7Q P2M", "spaced to read out")
	assert_true(s.find_child("Start", true, false) != null, "the owner can start")
	assert_true(s.find_child("Bots", true, false) != null, "the owner switches bots (AC2)")
	assert_true(s.find_child("Kick", true, false) != null, "the owner can remove someone")
	assert_eq((s.find_child("Teams", true, false) as GridContainer).get_child_count(), 6)
	await s.new_code()
	assert_eq((s.find_child("Code", true, false) as Label).text, "ABC DEF")
	await s.set_bots(false)
	assert_eq(api.calls[-1], ["set", {"bots": false}])
	await s.kick("friend")
	assert_eq(api.room.members.size(), 1)
	s.free()


func test_territory_zero_room() -> void:
	var api := FakeApi.new()
	var s := _screen(api)
	await get_tree().process_frame
	await s.create()
	assert_true(s.find_child("Mode", true, false) != null, "the owner picks the mode (FUT-007)")
	await s.set_mode("territory")
	assert_eq(api.calls[-1], ["set", {"mode": "territory"}])
	assert_eq((s.find_child("Teams", true, false) as GridContainer).get_child_count(), 2, "two teams of six")
	assert_true(s.find_child("Bots", true, false) == null, "bots always fill TERRITORY ZERO's empty seats")
	var texts := s.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)
	assert_true(texts.has("5 more seats: bots"))
	s.free()


func test_join_with_a_code() -> void:
	var api := FakeApi.new()
	var s := _screen(api)
	await get_tree().process_frame
	await s.join("k7q")
	assert_eq(api.calls.filter(func(c: Array) -> bool: return c[0] == "join").size(), 0, "short codes never sent")
	await s.join(" k7q p2m ")
	assert_eq(api.calls[-1], ["join", "K7QP2M"], "spaces and case don't matter (AC1)")
	assert_true(s.find_child("Start", true, false) == null, "only the owner starts")
	assert_true(s.find_child("Bots", true, false) == null)
	assert_true(s.find_child("Kick", true, false) == null)
	await s.set_team(3)
	assert_eq(s.my_team(), 3)
	await s.leave()
	assert_true(s.room.is_empty())
	assert_true(s.find_child("Create", true, false) != null)
	s.free()


func test_start_joins_each_match_once() -> void:
	var api := FakeApi.new()
	var s := _screen(api)
	await get_tree().process_frame
	var got: Array = []
	s.start.connect(func(m: Dictionary) -> void: got.append(m))
	await s.create()
	await s.start_match()
	assert_eq(got.size(), 1)
	await s.reload()
	assert_eq(got.size(), 1, "the same match isn't joined twice (it stays in the room for a minute)")
	s.free()


func test_bots_off_spawns_only_the_rooms_teams() -> void:
	var m := LastCallMatch.new()
	m.with_environment = false
	m.fill_bots = false
	m.human_seats = {0: "A", 1: "B", 2: "C"}
	add_child(m)
	m.setup(11)
	assert_eq(m.team_count(), 2)
	assert_eq(m.bodies.size(), 4, "two teams; C's empty seat is a partner bot")
	assert_eq(m.brains.size(), 1, "only C's partner bot")
	assert_eq(m.brain_of[m.bodies[3]].leader, m.bodies[2], "the partner bot follows C")
	var rep := MatchReport.new()
	rep.setup(m.bodies, {m.bodies[0]: "a.sig"})
	var out := rep.build({"teams": [{"team": 0, "place": 1}, {"team": 1, "place": 2}], "time": 60.0}, "m", "tok", {}, {})
	assert_eq(out.teams, 2, "the report counts the real teams")
	m.fill_bots = true
	assert_eq(m.team_count(), LastCallConfig.TEAMS, "bots on: all teams")
	m.free()
