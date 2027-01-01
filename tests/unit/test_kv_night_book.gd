extends "res://tests/test_case.gd"
## LB-3: what each player did in a shared night is counted by the server that saw it, and said to the brain once.

var told: Array = []
var answers := "ok"                       ## "ok", "busy", "lost"


func _brain(what: String, q: Dictionary) -> Dictionary:
	if what != "kv_night_said":
		return {}
	if answers == "lost":
		return {"lost": true}
	told.append(JSON.parse_string(JSON.stringify(q)))
	return {"of": q.of.map(func(_o: Dictionary) -> Dictionary: return {"ok": answers == "ok", "why": answers})}


func _night() -> Array:
	KvSurviveNight.level = 1
	told = []
	answers = "ok"
	var h := KvSurviveHost.new()
	h.seed_ = 5
	add_child(h)
	var b := KvNightBook.new()
	b.ask = _brain
	b.begin(h)
	h.book = b
	var out := [h, b]
	for t: String in ["a", "b"]:
		var g := h.join(77, t)
		g._heard = true
		g.peer = 0
		g.away_s = 0.0
		b.came(g, "tok")
		out.append(g)
	return out


func _end(h: Node) -> void:
	KvSurvivor.far_m = 40.0
	h.queue_free()
	await get_tree().process_frame


func test_each_has_their_own_takedowns() -> void:
	var n := await _night()
	var h: KvSurviveHost = n[0]
	var b: KvNightBook = n[1]
	var a: KvGuest = n[2]
	var c: KvGuest = n[3]
	h.rules.t = 100.0
	b.step(0.03)
	var foes := h.others.keys().filter(func(k: String) -> bool: return not h.real(k))
	var shot := {"hurt": 50.0, "how": "shot", "part": "head"}
	h.struck.emit(foes[0], a.id, shot)
	h.rules.went_down.emit(foes[0])
	h.struck.emit(foes[1], c.id, {"hurt": 20.0, "how": "fist"})
	h.rules.went_down.emit(foes[1])
	h.struck.emit(foes[2], foes[3], shot)
	h.rules.went_down.emit(foes[2])
	h.fired.emit(a.id, "kestrel", Vector3.ZERO, Vector3.FORWARD, [])
	h.struck.emit(a.id, c.id, {"hurt": 99.0, "how": "fist"})
	h.rules.went_down.emit(a.id)
	h.rules.people[a.id].state = "out"
	h.rules.people[a.id].out_at = 100.0
	h.rules.went_out.emit(a.id)
	await get_tree().process_frame
	b.step(0.03)
	assert_eq(told.size(), 1, "said as soon as their night is over")
	var d: Dictionary = told[0].of[0].night
	assert_eq([told[0].token, told[0].of[0].ticket, d.beaten, d.heads, d.shots, d.shots_hit, d.seconds, d.up, d.quit, d.with], ["tok", "a", 1.0, 1.0, 1.0, 1.0, 100.0, false, false, ["kestrel"]])
	h.rules.people[c.id].state = "in"
	h.rules.came_in.emit(c.id, 1)
	h.rules.t = h.rules.long
	h.rules.winner = h.rules.people[c.id].team
	h.rules.wave.emit("closed")
	b.step(0.03)
	assert_eq(told.size(), 2)
	d = told[1].of[0].night
	assert_eq([told[1].of.size(), d.beaten, d.hits, d.up, d.won, d.seconds, d.before], [1, 2.0, 2.0, true, true, 480.0, 1.0], "the other player counts as one of them")
	assert_true(told[0].night == told[1].night and str(told[0].night).length() > 8)
	for i in 50:
		b.step(0.03)
	assert_eq([told.size(), b.waits.size()], [2, 0], "and never again")
	await _end(h)


func test_what_the_computer_did_while_you_were_gone_is_not_yours() -> void:
	var n := await _night()
	var h: KvSurviveHost = n[0]
	var b: KvNightBook = n[1]
	var a: KvGuest = n[2]
	h.rules.t = 50.0
	b.step(0.03)
	a.away_s = 99.0                          # the line is gone: the computer walks on
	h.rules.t = 400.0
	b.step(0.03)
	h.fired.emit(a.id, "kestrel", Vector3.ZERO, Vector3.FORWARD, [])
	h.rules.people[a.id].state = "in"
	h.rules.came_in.emit(a.id, 1)
	h.rules.t = h.rules.long
	h.rules.wave.emit("closed")
	b.step(0.03)
	var d: Dictionary = told[0].of.filter(func(o: Dictionary) -> bool: return o.ticket == "a")[0].night
	assert_eq([d.up, d.shots, d.seconds], [false, 0.0, 56.0], "as long as you were there, and no shelter")
	await _end(h)


func test_who_leaves_is_said_and_may_not_come_twice() -> void:
	var n := await _night()
	var h: KvSurviveHost = n[0]
	var b: KvNightBook = n[1]
	h.rules.t = 30.0
	b.step(0.03)
	b.leaves(n[2])
	h.rules.wave.emit("closed")
	b.step(0.03)
	assert_eq(told[0].of.filter(func(o: Dictionary) -> bool: return o.ticket == "a").size(), 1)
	assert_true(told[0].of[0].night.quit)
	await _end(h)


func test_a_lost_call_is_made_again() -> void:
	var n := await _night()
	var h: KvSurviveHost = n[0]
	var b: KvNightBook = n[1]
	h.rules.wave.emit("closed")
	for how: String in ["lost", "busy"]:
		answers = how
		b._next_ms = 0
		b.step(0.03)
		assert_eq(b.waits.size(), 2, how)
		b.step(0.03)
	assert_eq(told.size(), 1, "not at once")
	answers = "ok"
	var first: String = told[0].night
	b._next_ms = 0
	b.step(0.03)
	assert_eq([b.waits.size(), b.said], [0, 2])
	await _end(h)
	b.step(0.03)                             # between two nights: no error
	h = (await _night())[0]
	b.begin(h)                               # the next night: another name
	assert_true(b.name_ != first)
	await _end(h)
