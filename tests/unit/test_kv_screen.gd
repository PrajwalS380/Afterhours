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
	next.finger_down(0, next.top_at(KvScreen.TOPS.find("as_new")))
	next.finger_up(0, next.top_at(KvScreen.TOPS.find("as_new")))
	assert_true(next.places.at.is_empty(), "as new")
	next.finger_down(0, next.top_at(KvScreen.TOPS.find("left_hand")))
	next.finger_up(0, next.top_at(KvScreen.TOPS.find("left_hand")))
	assert_true(next.mirrored and next.spot("jump").x < next.size.x * 0.5, "for the left hand")
	next.finger_down(0, next.top_at(KvScreen.TOPS.find("left_hand")))
	next.finger_up(0, next.top_at(KvScreen.TOPS.find("left_hand")))
	var ends := []
	next.arranged.connect(func() -> void: ends.append("on"))
	next.leaves.connect(func() -> void: ends.append("out"))
	for k: int in [KvScreen.TOPS.find("go_on"), KvScreen.TOPS.find("leave")]:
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


## Every sign does its one thing, and can be made smaller, fainter, hidden, and brought back (D-1876, D-1877).
func test_each_sign_does_its_own_thing() -> void:
	var s := _screen()
	s.places.fresh()
	var did := []
	s.view_pressed.connect(func() -> void: did.append("view"))
	s.lie_pressed.connect(func() -> void: did.append("lie"))
	s.crouch_pressed.connect(func() -> void: did.append("sit"))
	s.wheel_pressed.connect(func() -> void: did.append("wheel"))
	s.fire_pressed.connect(func() -> void: did.append("fire"))
	s.finger_down(0, s.spot("eye"))
	s.finger_move(0, s.spot("eye") + Vector2(40, 0), Vector2(40, 0))
	assert_true(s.looks_round())
	assert_eq(s.take_round(), Vector2(40, 0))
	s.finger_up(0, s.spot("eye"))
	assert_eq(did, [], "the eye only looks, it never changes the view")
	for id: String in ["view", "lie", "low", "wheel", "fire2"]:
		s.finger_down(0, s.spot(id))
		s.finger_up(0, s.spot(id))
	assert_eq(did, ["view", "lie", "sit", "wheel"], "no left trigger without a gun")
	s.gun = {"rounds": 3, "holds": 6, "spare": 6, "aim": false, "up": 1.0, "ads": 0.0, "spread": 9.0, "loading": false}
	s.finger_down(0, s.spot("fire2"))
	assert_true(s.fire_held())
	s.finger_move(0, s.spot("fire2"), Vector2(5, 0))
	assert_eq(s.take_look(), Vector2(5, 0), "and that finger looks around")
	s.finger_up(0, s.spot("fire2"))
	assert_eq(did[-1], "fire")
	s.finger_down(0, s.spot("run"))
	s.finger_up(0, s.spot("run"))
	assert_true(s.sprinting and s.move == Vector2(0, 1), "runs on without a thumb")
	s.finger_down(0, Vector2(s.size.x * 0.2, s.size.y * 0.8))
	assert_false(s.sprinting, "until the thumb comes back")
	s.finger_up(0, Vector2.ZERO)
	s.queue_free()


func test_smaller_fainter_hidden_and_back() -> void:
	var was := {}
	for k: String in ["kv_places", "kv_places_1", "kv_places_2", "kv_places_3", "kv_set"]:
		was[k] = Settings.get_value("hud", k)
	Settings.set_value("hud", "kv_set", 0)
	var s := _screen()
	s.places.fresh()
	s.arranging = true
	s.finger_down(0, s.spot("lie"))
	s.finger_up(0, s.spot("lie"))
	assert_eq(s.chosen, "lie")
	var row := func(k: int, share: float) -> void:
		var b := s.wheel.bar(k)
		s.finger_down(0, b.position + b.size * Vector2(share, 0.5))
		s.finger_up(0, Vector2.ZERO)
	row.call(0, 0.0)
	assert_true(absf(s.places.big("lie") - KvButtons.SMALL) < 0.01, "%.2f" % s.places.big("lie"))
	row.call(1, 0.5)
	assert_between(s.places.clear("lie"), 0.5, 0.65)
	row.call(2, 0.5)
	assert_false(s.places.there("lie"))
	s.arranging = false
	var did := [0]
	s.lie_pressed.connect(func() -> void: did[0] += 1)
	s.finger_down(0, s.spot("lie"))
	s.finger_up(0, s.spot("lie"))
	assert_eq(did[0], 0, "what is hidden isn't there")
	assert_false(KvButtons.saved().there("lie"), "kept")
	s.arranging = true
	var tap := func(what: String) -> void:
		s.finger_down(0, s.top_at(KvScreen.TOPS.find(what)))
		s.finger_up(0, s.top_at(KvScreen.TOPS.find(what)))
	tap.call("undo")
	assert_true(s.places.there("lie"), "one step back")
	s.places.hide("wheel", true)
	assert_true(s.places.there("wheel"), "the wheel can't be hidden")
	tap.call("set")
	assert_eq(s.places.set_, 1)
	assert_true(s.places.big("lie") == 1.0, "another layout, its own places")
	for k in 3:
		tap.call("set")
	assert_true(s.places.big("lie") < 0.6, "and the first is as it was")
	s.arranging = false
	for k: String in was:
		Settings.set_value("hud", k, was[k])
	s.queue_free()


## No sign lies on another in any layout, on narrow and on long phones.
func test_every_layout_is_clear() -> void:
	for i in KvButtons.SETS:
		var p := KvButtons.new()
		p.set_ = i
		for wide: float in [1.6, 1.78, 2.0, 2.22, 2.4]:
			for id: String in KvButtons.OF:
				assert_eq(p.under(id, wide), "", "layout %d, %.2f: on %s" % [i, wide, id])
				var at := p.where(id) * Vector2(wide, 1.0)
				var r := p.radius(id)
				assert_true(at.x > r * 0.95 and at.x < wide - r * 0.95 and at.y > r * 0.95 and at.y < 1.0 - r * 0.95, "layout %d, %.2f: %s is cut off" % [i, wide, id])


## Beside a wall one can climb stood "climb" although somebody was 1.4 m in front (the robot player, AD-1).
func test_somebody_in_front_goes_before_a_way_up() -> void:
	var h := KvHand.new()
	var way := {"id": "way", "at": Vector3(0, 1, -1), "reach": 1.7, "first": -1, "verb": "climb"}
	var foe := {"id": "hit/p3", "at": Vector3(0.3, 1, -1.4), "reach": 2.3, "verb": "fight"}
	for i in 20:
		h.update([way], Vector3(0, 1, 0), Vector3.FORWARD, 1.0 / 30.0)
	assert_eq(h.chosen.id, "way", "nobody there: the way up")
	for i in 8:
		h.update([foe, way], Vector3(0, 1, 0), Vector3.FORWARD, 1.0 / 30.0)
	assert_eq(h.chosen.id, "hit/p3", "somebody there: first of all")
