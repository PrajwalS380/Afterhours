extends "res://tests/test_case.gd"
## Helping a teammate up in a shared night: the phone says when its finger goes down and up, the server does the rest.

const TEAM := [{"id": "u1", "name": "Asha", "team": 0}, {"id": "u2", "name": "Bina", "team": 0}, {"id": "u3", "name": "Chand", "team": 0}, {"id": "u4", "name": "Devi", "team": 1}]
const HELP := {"do": "pry", "id": "lift/p1"}
const LET_GO := {"do": "pry", "id": ""}
const HELD := {"do": "take", "id": "lift/p1"}

var h: KvSurviveHost
var a: KvGuest                           ## helps
var b: KvGuest                           ## lies
var c: KvGuest                           ## a second helper
var d: KvGuest                           ## of the other team
var _n := 100


func _begin() -> void:
	KvSurviveNight.level = 1
	h = KvSurviveHost.new()
	h.seed_ = 5
	h.match_ = {"mode": "kv_survive", "level": 1, "team_size": 4, "rules": {"bots": "off"}, "seats": TEAM}
	add_child(h)
	var got := []
	for i in 4:
		var g := h.join(77 + i, "t%d" % i, "p%d" % i)
		g._heard = true
		g.peer = 0                           # no line to write to in a test
		got.append(g)
	a = got[0]
	b = got[1]
	c = got[2]
	d = got[3]
	await _ticks(3)
	b.place(a.at() + Vector3(1.2, 0, 0), 0.0)
	c.place(a.at() + Vector3(0.6, 0, 0.9), 0.0)
	d.place(a.at() + Vector3(0.6, 0, -0.9), 0.0)
	await _ticks(2)
	h.rules.hurt("p1", 500.0, "p3", "fist")
	assert_eq(_b().state, "down")


func _b() -> KvSurvive.Person:
	return h.rules.people.p1


func _end() -> void:
	KvSurvivor.far_m = 40.0
	KvSurviveNight.level = 1
	h.queue_free()
	await get_tree().process_frame


## `quiet`: whose line is gone.
func _ticks(n: int, quiet: KvGuest = null) -> void:
	for i in n:
		_n += 1
		for g: KvGuest in [a, b, c, d]:
			if g and g != quiet:
				g.away_s = 0.0
				var k := InputCommand.new()
				k.tick = _n
				k.yaw = g.last.yaw
				g.packet(NetProtocol.encode_commands([k] as Array[InputCommand]))
		await get_tree().physics_frame


func _s(seconds: float) -> int:
	return roundi(seconds * Engine.physics_ticks_per_second)


func test_up_after_six_seconds_and_no_time_is_lost_meanwhile() -> void:
	await _begin()
	await _ticks(_s(2.0))
	var lost := _b().down_s
	assert_near(lost, 2.0, 0.2, "nobody helps: time runs")
	h.wants(a, HELP)
	assert_true(a._pries(), "the others see them kneel")
	await _ticks(_s(5.7))
	assert_eq(_b().state, "down", "not before its time")
	assert_near(_b().down_s, lost, 0.1, "the clock stood")
	await _ticks(_s(0.5))
	assert_eq(_b().state, "up")
	assert_eq(a.prying, "", "both hands free again")
	assert_near(_b().life, KvSurvive.LIFTED_LIFE, 0.5)
	await _end()


## It was told when somebody fell, never when they were up again: they lay there for everybody else.
func test_everybody_hears_that_they_are_up() -> void:
	await _begin()
	var heard: Array = []
	h.say = func(peer: int, e: Dictionary) -> void:
		for x: Dictionary in e.get("l", []):
			if x.k == "state":
				heard.append([peer, x.n, x.s])
	h.deliver = func(_p: int, _b: PackedByteArray) -> void: pass
	d.peer = 80                              # one of the other team, on a phone
	d.ready_ = true
	h.wants(a, HELP)
	await _ticks(_s(6.3))
	assert_eq(_b().state, "up")
	assert_true([80, 1, "up"] in heard, str(heard))
	heard.clear()
	h.rules.phase = "storm"                  # the same for a computer player who makes room in the last shelter
	h.rules.people.p2.state = "in"
	h.rules.give_back("p2")
	h._send_news()
	assert_true([80, 2, "up"] in heard, str(heard))
	d.peer = 0
	await _end()


func test_a_wish_alone_lifts_nobody() -> void:
	await _begin()
	h.wants(a, HELD)
	await _ticks(5)
	assert_eq(_b().state, "down", "nobody knelt")
	for id: Variant in ["lift/p0", "lift/p9", "lift/", "lift/p", "lift/me", "lift/-1", 7]:
		h.wants(a, {"do": "pry", "id": id})
		assert_eq(a.prying, "", str(id))
	h.wants(d, HELP)
	assert_eq(d.prying, "", "the other team doesn't help")
	h.wants(b, HELP)
	assert_eq(b.prying, "", "nobody helps themselves")
	a.place(b.at() + Vector3(4, 0, 0), 0.0)
	h.wants(a, HELP)
	assert_eq(a.prying, "", "too far away")
	await _end()


func test_letting_go_begins_again() -> void:
	await _begin()
	h.wants(a, HELP)
	await _ticks(_s(4.0))
	h.wants(a, LET_GO)
	await _ticks(_s(0.5))
	assert_eq(_b().lifted, 0.0, "from the beginning")
	h.wants(a, HELP)
	await _ticks(_s(4.0))
	assert_eq(_b().state, "down")
	await _ticks(_s(2.3))
	assert_eq(_b().state, "up")
	await _end()


func test_hit_gone_or_down_lets_go() -> void:
	await _begin()
	h.wants(a, HELP)
	await _ticks(5)
	h.struck.emit("p0", "p3", {"hurt": 3.0, "way": Vector3.FORWARD, "heavy": false, "how": "fist", "guard": false, "at": a.at()})
	assert_eq(a.prying, "", "hit")
	h.wants(a, HELP)
	await _ticks(5)
	a.place(a.at() + Vector3(-1.0, 0, 0), 0.0)
	await _ticks(2)
	assert_eq(a.prying, "", "a step away")
	h.wants(a, HELP)
	assert_eq(a.prying, "lift/p1")
	h.rules.hurt("p0", 500.0, "p3", "fist")
	await _ticks(2)
	assert_eq(a.prying, "", "lies there too")
	assert_eq(_b().state, "down")
	await _end()


func test_a_blow_of_your_own_lets_go() -> void:
	await _begin()
	h.wants(a, HELP)
	h.wants(a, {"do": "blow", "foe": 3})
	assert_eq(a.prying, "")
	await _end()


func test_two_helpers_are_not_faster() -> void:
	await _begin()
	h.wants(a, HELP)
	h.wants(c, HELP)
	await _ticks(_s(3.5))
	assert_near(_b().lifted, 3.5, 0.15, "one second is one second")
	h.wants(a, LET_GO)
	await _ticks(_s(2.2))
	assert_eq(_b().state, "down")
	await _ticks(_s(0.5))
	assert_eq(_b().state, "up", "the second goes on where both were")
	await _end()


## The start came late over a bad line, the finger was lifted at the end: the server's clock isn't done yet, and goes on alone.
func test_a_slow_line_loses_nothing() -> void:
	await _begin()
	h.wants(a, HELP)
	await _ticks(_s(5.3))
	h.wants(a, HELD)
	h.wants(a, LET_GO)
	await _ticks(_s(0.9), a)                 # and the last packets never came
	assert_eq(_b().state, "up")
	await _end()


func test_the_end_never_arrives() -> void:
	await _begin()
	h.wants(a, HELP)
	await _ticks(_s(5.5))
	await _ticks(_s(0.7), a)
	assert_eq(_b().state, "up", "six seconds here are six seconds")
	await _end()


## After a silence of 2 s the word about the finger comes before the steps: it is news as well (AD-6, 9).
func test_the_word_comes_before_the_steps() -> void:
	await _begin()
	await _ticks(_s(2.0), a)
	assert_true(a.silent(KvSurviveHost.SILENT_S), "nothing was heard")
	h.wants(a, HELP)
	await _ticks(2, a)
	assert_eq(a.prying, "lift/p1", "they kneel")
	await _ticks(_s(6.3))
	assert_eq(_b().state, "up")
	await _end()


func test_the_helpers_line_is_gone_in_the_middle() -> void:
	await _begin()
	h.wants(a, HELP)
	await _ticks(_s(2.0))
	await _ticks(_s(0.6), a)
	assert_eq(a.prying, "lift/p1", "a gap is no end")
	await _ticks(_s(0.6), a)
	assert_eq(a.prying, "", "but a second is: nobody knows where that finger is")
	var lost := _b().down_s
	await _ticks(_s(1.0), a)
	assert_true(_b().down_s > lost + 0.5, "time runs again")
	a.again_here(0)
	a._heard = true
	h.wants(a, HELP)
	await _ticks(_s(6.3))
	assert_eq(_b().state, "up", "back again, and from the beginning")
	await _end()


## Nobody lies there for ever because of hands that come and go.
func test_alone_the_time_runs_out() -> void:
	await _begin()
	_b().down_s = KvSurvive.DOWN_S - 1.0
	h.wants(a, HELP)
	await _ticks(_s(2.0))
	assert_eq(_b().state, "down", "held")
	h.wants(a, LET_GO)
	await _ticks(_s(1.5))
	assert_eq(_b().state, "out")
	await _end()


## Cold fingers need twice as long, on the phone and here.
func test_cold_hands() -> void:
	await _begin()
	h.wants(a, HELP)
	for i in _s(7.0):
		a.needs.warmth = 5.0
		await _ticks(1)
	assert_eq(_b().state, "down")
	assert_near(_b().lifted, 3.5, 0.2)
	await _end()


class Line extends KvSurviveLink:
	var told := []

	func _ready() -> void:
		pass

	func _process(_dt: float) -> void:
		pass

	func _physics_process(_dt: float) -> void:
		pass

	func pry(id: String) -> void:
		told.append(id)


## The phone's half: it tells once when the finger goes down on somebody, and once when it is off them.
func test_the_phone_tells_when_it_begins_and_ends() -> void:
	KvSurviveNight.level = 1
	KvSurviveNight.opening_wanted = false
	var n := KvSurviveNight.new()
	n.seed_ = 5
	add_child(n)
	await get_tree().process_frame
	var line := Line.new()
	n.link = line
	var hand := n.walker.screen.hand
	hand.chosen = {"id": "lift/p3", "at": n.walker.body.global_position, "verb": "people", "hold": KvSurvive.LIFT_S}
	hand.press()
	hand.held_s = 1.0
	n._work(0.03)
	n._work(0.03)
	assert_eq(line.told, ["lift/p3"])
	hand._down = false
	n._work(0.03)
	n._work(0.03)
	assert_eq(line.told, ["lift/p3", ""])
	n.link = null
	line.free()
	n.rules.people.p3.state = "down"
	n.rules.t = 30.0
	hand._down = true
	hand._locked = hand.chosen
	hand.held_s = 1.0
	n._work(0.03)
	assert_eq(n.rules.people.p3.helped, 30.0, "in a night of your own they lose no time either")
	n.queue_free()
	await get_tree().process_frame


## A teammate runs into somebody who stands and loads, dead centre: nobody is carried along (D-2024). By the speed of the bodies
## who was shoved soon counted as a runner too, and went 1.2 m in 0.7 s and ever faster.
func test_who_stands_is_not_carried_along() -> void:
	await _begin()
	h.rules.people.p1.state = "up"
	h.rules.people.p1.life = 100.0
	var from := Vector3(38, 3.4, 0)
	c.place(from + Vector3(0, 0, 12), 0.0)
	d.place(from + Vector3(6, 0, 12), 0.0)
	a.place(from, PI * 0.5)
	b.place(from + Vector3(2.5, 0, 0), PI * 0.5)
	await _ticks(5)
	from = a.at()
	for i in 60:
		_n += 1
		for g: KvGuest in [a, b, c, d]:
			g.away_s = 0.0
			var k := InputCommand.new()
			k.tick = _n
			k.yaw = PI * 0.5
			if g == b:
				k.move = Vector2(0, 1)
				k.buttons = InputCommand.Flag.SPRINT
			g.packet(NetProtocol.encode_commands([k] as Array[InputCommand]))
		await get_tree().physics_frame
	assert_true(a.at().distance_to(from) < 0.3, "moved %.2f m" % a.at().distance_to(from))
	await _end()
