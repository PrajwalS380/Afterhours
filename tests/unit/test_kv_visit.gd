extends "res://tests/test_case.gd"
## The Armoury as a room's mode (D-1930): alone and on the server.

const FRIENDS := [{"id": "u1", "name": "Asha", "team": 0}, {"id": "u2", "name": "Bina", "team": 0}]


func _ticks(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _end(h: Node) -> void:
	KvSurvivor.far_m = 40.0
	KvSurviveNight.level = 1
	h.queue_free()
	await get_tree().process_frame


func test_nobody_fights_and_no_clock_ends_it() -> void:
	var m := KvMatch.of({"mode": "kv_armoury", "seats": FRIENDS, "rules": {"friendly_fire": true}}, 5)
	assert_eq(m.people(20), 2, "nobody of the computer")
	m.seat("me", 0)
	m.seat("p0", 1)
	assert_false(m.may_hurt("me", "p0"), "whatever the room says")
	for i in 40:
		m.step(60.0)
	assert_false(m.over)
	assert_eq(m.kit("me", 3)[0], "kestrel")


func test_alone_you_take_and_shoot() -> void:
	KvSurviveNight.opening_wanted = false
	KvMatch.wanted = {"mode": "kv_armoury", "level": 1, "rules": {}, "seats": [FRIENDS[0]]}
	var n := KvSurviveNight.new()
	n.seed_ = 5
	add_child(n)
	await _ticks(4)
	var v := n.room.visit
	assert_eq(n.others.size(), 0)
	assert_true(n.walker.body.global_position.y > KvVisit.AT.y - 0.2, "in the hall, not in the lane")
	for place: String in v.guns:             # all of it can be reached from somewhere, and is somebody's gun
		assert_true(KvGuns.is_gun(v.guns[place][0]), place)
		assert_true(v.looks[place] == "" or KvWakings.is_living(v.looks[place]) or not KvGunLook.table(v.looks[place]).is_empty(), place)
	var mine := KvPurse.kept().worn().duplicate()
	n._done({"id": "hall/living/0"})
	assert_eq(n.fists.arm, "kestrel")
	assert_true(n.walker.look.living() != null, "it lives in your hand")
	assert_eq(KvPurse.kept().worn(), mine, "but it isn't yours")
	n._done({"id": "hall/gun/kestrel"})
	assert_true(n.walker.look.living() == null, "and the plain one is plain")
	n._done({"id": "hall/part/6"})
	assert_eq(n.fists.gun.kind, "longshot")
	assert_eq(n.fists.gun.rounds, KvGun.holds_of("longshot", KvGun.LONG_MAG))
	n._done({"id": "hall/nothing/9"})
	assert_eq(n.fists.gun.kind, "longshot")
	n._done({"id": "hall/gun/kestrel"})
	var s: Array = v.people()[1]
	var from: Vector3 = s[1] + Vector3(0, 1.2, 9.0)
	var hit := KvGuns.trace(n.get_world_3d().direct_space_state, from, Vector3(0, 0, -1), n._people_for("me"), "me")
	assert_eq(hit.who, "straw/1", "the straw can be hit")
	n.fired.emit("me", "kestrel", from, Vector3(0, 0, -1), [hit])
	assert_true(v.hall.straw[1]._pace.length() > 0.5, "and sways")
	n.fists.gun.spare = 1
	await _ticks(2)
	assert_eq(n.fists.gun.spare, 60, "rounds for ever")
	await _end(n)


func test_the_server_gives_only_what_is_near() -> void:
	KvSurviveNight.level = 1
	var h := KvSurviveHost.new()
	h.seed_ = 5
	h.match_ = {"mode": "kv_armoury", "level": 1, "rules": {}, "seats": FRIENDS}
	add_child(h)
	var g := h.join(77, "ta", "p0")
	g._heard = true
	g.peer = 0
	await _ticks(3)
	assert_true(h.room.visit.hall == null, "nobody looks at a server")
	assert_true(g.at().y > KvVisit.AT.y - 0.2)
	assert_eq(h.fists_of("p0").arm, "kestrel")
	h._takes(g, "hall/gun/winch")
	assert_eq(h.fists_of("p0").arm, "kestrel", "too far away")
	g.body.global_position = h.room.visit.spot("gun/winch") * Vector3(1, 0, 1) + Vector3(1.0, KvVisit.AT.y + 0.05, 0)
	h._takes(g, "hall/gun/winch")
	assert_eq(h.fists_of("p0").arm, "winch")
	h._takes(g, "hall/rubbish")
	h._takes(g, "hall/")
	assert_eq(h.fists_of("p0").arm, "winch")
	h.rules._safe.clear()
	h._shot("straw/2", 50.0, Vector3.FORWARD, {"at": Vector3.ZERO, "part": "body"}, "p0")
	await _ticks(30)
	assert_true(g.at().y > KvVisit.AT.y - 0.2, "the server has a floor there too")
	await _end(h)
