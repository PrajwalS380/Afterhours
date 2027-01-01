extends "res://tests/test_case.gd"
## What the Stopped do in the great storm (chapter 58, D-1833).

const DT := 1.0 / 10.0
var _plan: KvLanePlan


func _mind(many := 12) -> KvStoppedMind:
	_plan = KvLanePlan.make()
	var m := KvStoppedMind.new()
	m.begin(KvStopped.who(7, many, _plan), _plan)
	return m


func _p(id: String, x: float, speed := 0.0, low := false, warmth := 60.0, out := true) -> Dictionary:
	return {"id": id, "at": Vector3(x, 0, 0), "speed": speed, "low": low, "warmth": warmth, "out": out}


func test_they_stand_until_the_storm_and_then_go_up_the_lane() -> void:
	var m := _mind()
	var was: Array = m.all.map(func(o: KvStoppedMind.Mind) -> Vector2: return o.at)
	for i in 50:
		assert_true(m.step(DT, -20.0, [_p("a", m.all[3].at.x, 5.0)]).is_empty())
	assert_eq(m.all.map(func(o: KvStoppedMind.Mind) -> Vector2: return o.at), was, "before the storm nobody moves, whatever they hear")
	for i in 900:
		m.step(DT, i * DT, [])
	for k in m.all.size():
		assert_true(m.all[k].at.x > was[k].x + 2.0, "%d came along: %.1f to %.1f" % [k, was[k].x, m.all[k].at.x])


func test_a_runner_is_heard_and_a_low_one_is_not() -> void:
	for quiet in [false, true]:
		var m := _mind()
		m.step(DT, 60.0, [])
		var o := m.all[5]
		m.step(DT, 60.0, [_p("a", o.at.x + 8.0, 1.0 if quiet else 5.0, quiet)])
		assert_eq(o.who, "" if quiet else "a")


func test_nobody_is_followed_into_a_house_and_the_warm_one_is_taken_first() -> void:
	var m := _mind()
	m.step(DT, 60.0, [])
	var o := m.all[5]
	m.step(DT, 60.0, [_p("in", o.at.x + 1.0, 5.0, false, 90.0, false)])
	assert_eq(o.who, "")
	m.step(DT, 60.0, [_p("cold", o.at.x + 3.0, 5.0, false, 5.0), _p("warm", o.at.x - 3.0, 5.0, false, 95.0)])
	assert_eq(o.who, "warm")


func test_slow_in_twos_fast_in_tens_and_held_by_light() -> void:
	var m := _mind()
	m.step(DT, 60.0, [])
	for i in 12:
		m.all[i].at = Vector2(20.0 + (i * 0.3 if i < 2 else 30.0 + i * 0.3), 0.0)
	assert_near(m.pace(m.all[0]), KvStoppedMind.SLOW, 0.01)
	assert_near(m.pace(m.all[6]), KvStoppedMind.FAST, 0.01)
	m.lit = func(_at: Vector3) -> bool: return true
	assert_true(m.pace(m.all[6]) < 1.3)


func test_hands_on_you_never_more_than_three_and_a_blow_puts_one_off() -> void:
	var m := _mind()
	m.step(DT, 60.0, [])
	for i in 6:
		m.all[i].at = Vector2(30.0 + 0.1 * i, 0.0)
	assert_eq(m.step(DT, 60.0, [_p("a", 30.2)]), {"a": 3})
	for i in 6:
		m.struck(i, Vector3.RIGHT)
	assert_true(m.step(DT, 60.0, [_p("a", 30.2)]).is_empty(), "all are put off")
	for i in 40:
		m.step(DT, 60.0, [_p("a", 30.2)])
	assert_true(not m.step(DT, 60.0, [_p("a", 30.2)]).is_empty(), "and come again")


func test_they_never_stand_in_a_wall_or_in_each_other() -> void:
	var m := _mind(20)
	var t := 0.0
	for i in 1200:
		t += DT
		m.step(DT, t, [_p("a", 45.0 + 25.0 * sin(t * 0.13), 3.6)])
	for a in m.all:
		assert_true(m._free(a.at), "in the open")
		for b in m.all:
			assert_true(a == b or a.at.distance_to(b.at) > 0.25, "%.2f apart" % a.at.distance_to(b.at))


func test_a_lamp_outside_holds_them_and_the_dark_does_not() -> void:
	var m := _mind()
	assert_true(m.lit.call(Vector3(46.0, 1, 0.0)), "the sodium lamp")
	assert_false(m.lit.call(Vector3(80.0, 1, 0.0)), "78 to 86 m is dark")


func test_phones_hear_where_they_are() -> void:
	var m := _mind(20)
	for i in 300:
		m.step(DT, 20.0 + i * DT, [_p("a", 40.0, 5.0)])
	var s := KvSurviveWire.pale_in(KvSurviveWire.pale(77, m))
	assert_eq(s.tick, 77)
	assert_eq(s.all.size(), 20)
	for i in 20:
		assert_true((s.all[i].at as Vector2).distance_to(m.all[i].at) < 0.03, "%d" % i)
		assert_true(absf(angle_difference(s.all[i].yaw, m.all[i].yaw)) < 0.03)
		assert_eq(s.all[i].awake, m.all[i].awake)
	assert_true(KvSurviveWire.pale_in(PackedByteArray([12, 1, 2])).is_empty(), "cut short")
	assert_true(KvSurviveWire.pale(1, m).size() < 200, "small")


## A server names a lamp by its number, a phone by its id: whichever it is, a street lamp that is out holds nobody back (K-37).
func test_a_street_lamp_of_the_quarter_that_is_out_holds_nobody_back() -> void:
	var plan := KvLanePlan.make(true)
	var m := KvStoppedMind.new()
	var nobody: Array[KvStopped.One] = []
	m.begin(nobody, plan)
	for l in KvLamps.table(plan):
		if int(l.n) < KvQuarterLamps.FROM or int(l.n) >= KvTownLamps.FROM:
			continue
		for id: String in [l.id, "lane/lamp/%d" % l.n]:
			m.out = {}
			assert_true(m._by_a_lamp(l.at), "%s shines" % l.id)
			m.out[id] = true
			assert_false(m._by_a_lamp(l.at), "%s is out, told as %s" % [l.id, id])
