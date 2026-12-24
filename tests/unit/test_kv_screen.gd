extends "res://tests/test_case.gd"
## The almost empty screen and its one button (piece 14).

const DT := 1.0 / 30.0
const EYE := Vector3.ZERO
const AHEAD := Vector3(0, 0, -1)
var log: Array = []


func _hand() -> KvHand:
	log = []
	var h := KvHand.new()
	h.done.connect(func(o: Dictionary) -> void: log.append("done " + str(o.id)))
	h.refused.connect(func(o: Dictionary, why: String) -> void: log.append(why + " " + str(o.id)))
	h.chosen_changed.connect(func(o: Dictionary) -> void: log.append("now " + str(o.get("id", "-"))))
	return h


func _o(id: String, at: Vector3, more := {}) -> Dictionary:
	var o := {"id": id, "verb": "take", "at": at}
	o.merge(more, true)
	return o


func _run(h: KvHand, options: Array, seconds: float) -> void:
	for i in roundi(seconds / DT):
		h.update(options, EYE, AHEAD, DT)


func test_what_is_ahead_and_near_wins() -> void:
	var h := _hand()
	_run(h, [_o("side", Vector3(1, 0, -.6)), _o("ahead", Vector3(0, 0, -1.2)), _o("behind", Vector3(0, 0, 1)), _o("far", Vector3(0, 0, -3))], .1)
	assert_eq(h.chosen.id, "ahead")
	_run(h, [_o("behind", Vector3(0, 0, 1))], .1)
	assert_eq(h.chosen, {}, "nothing behind you")
	_run(h, [_o("feet", Vector3(0, -1.6, .3))], .1)
	assert_eq(h.chosen.id, "feet", "what you stand on counts from every side")
	_run(h, [_o("roof", Vector3(0, 3, -1))], .1)
	assert_eq(h.chosen, {}, "a floor above isn't near")


func test_a_tap_does_it_once() -> void:
	var h := _hand()
	var here := [_o("tea", Vector3(0, 0, -1))]
	_run(h, here, .1)
	h.press()
	_run(h, here, .1)
	h.release()
	h.release()
	assert_eq(log, ["now tea", "done tea"])
	h.press()
	_run(h, here, 1.5)
	h.release()
	assert_eq(log.size(), 2, "a resting finger isn't a tap")


func test_never_changes_under_the_finger() -> void:
	var h := _hand()
	var tea := _o("tea", Vector3(0, 0, -1.2))
	_run(h, [tea], .1)
	h.press()
	_run(h, [tea, _o("gun", Vector3(0, 0, -.5), {"first": 3})], .5)
	assert_eq(h.chosen.id, "tea")
	h.release()
	assert_eq(log.back(), "done tea")


func test_a_finger_that_came_first_sets_nothing_off() -> void:
	var h := _hand()
	h.press()
	_run(h, [_o("door", Vector3(0, 0, -1), {"hold": .3})], 1.0)
	h.release()
	assert_eq(log, [])


func test_gone_when_the_finger_lifts() -> void:
	var h := _hand()
	_run(h, [_o("man", Vector3(0, 0, -1))], .1)
	h.press()
	_run(h, [_o("man", Vector3(0, 0, -4))], .1)
	h.release()
	assert_eq(log, ["now man", "now -", "gone man"])


func test_holding() -> void:
	var h := _hand()
	var brick := [_o("brick", Vector3(0, 0, -1), {"hold": .6})]
	_run(h, brick, .1)
	h.press()
	_run(h, brick, .3)
	assert_near(h.progress(), .5, .06)
	h.release()
	assert_eq(log.back(), "early brick")
	h.press()
	_run(h, brick, 3.0)
	h.release()
	assert_eq(log.count("done brick"), 1, "once for each press, however long")
	h.press()
	_run(h, brick, .3)
	h.release(true)
	assert_eq(log.back(), "slid brick")


func test_two_things_side_by_side_dont_flicker() -> void:
	var h := _hand()
	for i in 90:
		var wobble := .06 if i % 2 == 0 else -.06
		h.update([_o("a", Vector3(-.2 + wobble, 0, -1)), _o("b", Vector3(.2 + wobble, 0, -1))], EYE, AHEAD, DT)
	assert_eq(log.size(), 1, "changed %d times" % log.size())
	_run(h, [_o("a", Vector3(-1, 0, -.9)), _o("b", Vector3(0, 0, -1))], .4)
	assert_eq(h.chosen.id, "b", "turning to it changes the button")


func test_a_falling_friend_comes_first() -> void:
	var h := _hand()
	var tea := _o("tea", Vector3(0, 0, -1))
	_run(h, [tea], .3)
	h.update([tea, KvOptions.of_person("kaveri", Vector3(.8, 0, -.9), true)], EYE, AHEAD, DT)
	h.update([tea, KvOptions.of_person("kaveri", Vector3(.8, 0, -.9), true)], EYE, AHEAD, DT)
	assert_eq(h.chosen.verb, "help")


func test_marks_become_options() -> void:
	var at := Vector3(1, 2, 3)
	assert_eq(KvOptions.of_mark({"kind": "door", "id": "N4/door/1", "opens": "in"}, at).verb, "open")
	assert_eq(KvOptions.of_mark({"kind": "door", "id": "N4/door/1", "opens": "none"}, at), {})
	assert_eq(KvOptions.of_mark({"kind": "hold", "id": "N4/hold/1", "strength": 40.0}, at), {}, "too weak to climb")
	assert_near(KvOptions.of_mark({"kind": "spot", "id": "N4/spot/1", "opens_with": "tool"}, at).hold, 1.2, .001)
	for kind in ["dry", "hide", "life", "power", "way", "past", "nonsense"]:
		assert_eq(KvOptions.of_mark({"kind": kind, "id": "x"}, at), {}, kind)
	for v: String in KvOptions.VERBS:
		assert_true(KvSigns.LINES.has(v), "no sign for " + v)
		assert_true(KvSigns.word(v) != "", "no word for " + v)


func _screen() -> KvScreen:
	var s := KvScreen.new()
	add_child(s)
	s.set_anchors_preset(Control.PRESET_TOP_LEFT)
	s.size = Vector2(1600, 720)
	_hand()                                        # empties the log
	s.hand.done.connect(func(o: Dictionary) -> void: log.append("done " + str(o.id)))
	return s


func test_three_fingers_at_once() -> void:
	var s := _screen()
	_run(s.hand, [_o("tea", Vector3(0, 0, -1))], .1)
	s._process(.2)
	s.finger_down(0, Vector2(300, 500))
	s.finger_move(0, Vector2(300, 420), Vector2(0, -80))
	assert_near(s.move.y, 1.0, .01)
	s.finger_down(1, Vector2(1000, 200))
	s.finger_move(1, Vector2(1010, 205), Vector2(10, 5))
	s.finger_down(2, s.big_at())
	_run(s.hand, [_o("tea", Vector3(0, 0, -1))], .1)
	s.finger_up(2, s.big_at())
	assert_eq(log, ["done tea"])
	assert_eq(s.take_look(), Vector2(10, 5))
	assert_eq(s.take_look(), Vector2.ZERO)
	assert_near(s.move.y, 1.0, .01, "the stick isn't disturbed")
	s.finger_up(0, Vector2.ZERO)
	assert_eq(s.move, Vector2.ZERO)
	s.queue_free()


func test_a_call_comes_in() -> void:
	var s := _screen()
	_run(s.hand, [_o("tea", Vector3(0, 0, -1))], .1)
	s._process(.2)
	s.finger_down(0, Vector2(300, 500))
	s.finger_move(0, Vector2(300, 300), Vector2(0, -200))
	s.finger_down(2, s.big_at())
	s.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	assert_eq(s.move, Vector2.ZERO)
	assert_false(s.sprinting)
	s.finger_up(2, s.big_at())
	assert_eq(log, [], "nothing goes off by itself")
	s.queue_free()


func test_an_empty_corner_is_just_the_screen() -> void:
	var s := _screen()
	s.finger_down(4, s.big_at())
	s.finger_move(4, s.big_at() + Vector2(9, 0), Vector2(9, 0))
	assert_eq(s.take_look(), Vector2(9, 0), "with nothing near you can look around there")
	s.queue_free()


func test_left_handed_and_notch() -> void:
	var s := _screen()
	var right := s.big_at()
	s.mirrored = true
	assert_near(s.big_at().x, 1600 - right.x, .5)
	s.finger_down(0, Vector2(1300, 300))
	s.finger_move(0, Vector2(1300, 200), Vector2(0, -100))
	assert_true(s.move.y > .9)
	s.mirrored = false
	SafeArea.override = {"left": 0.0, "top": 0.0, "right": 120.0, "bottom": 0.0}
	assert_true(s.low_at().x + s.rad("low") <= 1600 - 120 + 60, "clear of the notch")
	SafeArea.override = {}
	s.queue_free()


func test_level_clock() -> void:
	assert_eq(KvScreen.level_clock(1), "3:17")
	assert_eq(KvScreen.level_clock(25), "3:41")
	assert_eq(KvScreen.level_clock(524), "12:00")
	assert_eq(KvScreen.level_clock(720), "3:16")
	var all := {}
	for n in range(1, 721):
		all[KvScreen.level_clock(n)] = true
	assert_eq(all.size(), 720, "every level has its own minute")


func test_a_tap_and_a_hold_on_the_same_thing() -> void:
	var h := _hand()
	var got: Array = []
	h.done.connect(func(o: Dictionary) -> void: got.append(o.get("quick", false)))
	var o := _o("fist", Vector3(0, 0, -1), {"hold": 0.34, "tap": true})
	var tick := func(n: int) -> void:
		for i in n:
			h.update([o], Vector3.ZERO, Vector3.FORWARD, 1.0 / 30.0)
	tick.call(3)
	h.press()
	tick.call(3)
	h.release()
	assert_eq(got, [true], "a tap is the quick one")
	h.press()
	tick.call(14)
	h.release()
	assert_eq(got, [true, false], "a hold is the heavy one, once")
	h.press()
	h.release(true)
	assert_eq(got.size(), 2, "sliding off does nothing")


## Every button can go anywhere and grow, and nothing ends up on something else (D-1837).
func test_you_put_the_buttons_where_you_like_them() -> void:
	var was: Variant = Settings.get_value("hud", "kv_places")
	var s := _screen()
	s.places.fresh()
	s.arranging = true
	var from := s.spot("jump")
	var to := Vector2(s.size.x * 0.30, s.size.y * 0.75)
	s.finger_down(0, from + Vector2(3, 2))
	s.finger_move(0, to + Vector2(3, 2), Vector2.ZERO)
	assert_true(s.spot("jump").distance_to(to) < 1.5, "it goes with the finger")
	s.finger_down(1, to + Vector2(100, 0))                # the second finger: bigger
	s.finger_move(1, to + Vector2(150, 0), Vector2.ZERO)
	assert_true(s.places.big("jump") > 1.3, "%.2f" % s.places.big("jump"))
	s.finger_up(1, to)
	s.finger_up(0, to)
	assert_true(s.spot("jump").distance_to(to) < 4.0)
	# not on another one
	s.finger_down(0, s.spot("eye"))
	s.finger_move(0, s.spot("aim") + Vector2(4, 4), Vector2.ZERO)
	s.finger_up(0, s.spot("aim"))
	assert_true(s.places.where("eye").distance_to(KvButtons.OF.eye[0]) < 0.01, "back to where it was")
	# never off the screen
	s.finger_down(0, s.spot("eye"))
	s.finger_move(0, Vector2(s.size.x + 300, -300), Vector2.ZERO)
	s.finger_up(0, Vector2.ZERO)
	assert_true(Rect2(Vector2.ZERO, s.size).encloses(Rect2(s.spot("eye") - Vector2.ONE * s.rad("eye"), Vector2.ONE * 2.0 * s.rad("eye"))))
	s.arranging = false
	# kept, and it works there
	var next := _screen()
	assert_true(next.spot("jump").distance_to(to) < 4.0, "the next night too")
	var hops := [0]
	next.jump_pressed.connect(func() -> void: hops[0] += 1)
	next.finger_down(0, to)
	next.finger_up(0, to)
	next.finger_down(0, from)
	next.finger_up(0, from)
	assert_eq(hops[0], 1, "there, and no longer here")
	# the signs above
	next.arranging = true
	next.finger_down(0, next.top_at(1))
	next.finger_up(0, next.top_at(1))
	assert_true(next.places.at.is_empty(), "as new")
	next.finger_down(0, next.top_at(2))
	next.finger_up(0, next.top_at(2))
	assert_true(next.mirrored and next.spot("jump").x < next.size.x * 0.5, "for the left hand")
	next.finger_down(0, next.top_at(2))
	next.finger_up(0, next.top_at(2))
	var ends := []
	next.arranged.connect(func() -> void: ends.append("on"))
	next.leaves.connect(func() -> void: ends.append("out"))
	for k in [0, 3]:
		next.finger_down(0, next.top_at(k))
		next.finger_up(0, next.top_at(k))
	assert_eq(ends, ["on", "out"])
	next.arranging = false
	Settings.set_value("hud", "kv_places", {"jump": ["x", 1, 2], "nothing": [1, 1, 1], "aim": [9.0, 0.5, 40.0]})
	var p := KvButtons.saved()
	assert_false(p.at.has("jump") or p.at.has("nothing"), "broken things are left out")
	assert_eq([p.where("aim").x, p.big("aim")], [1.0, KvButtons.BIG])
	Settings.set_value("hud", "kv_places", was)
	for x: Node in [s, next]:
		x.queue_free()
