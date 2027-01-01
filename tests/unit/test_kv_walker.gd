extends "res://tests/test_case.gd"
## The joined walker: thumb → body → feet → camera, on a slope, real steps and at a wall.

var _lane: KvGreyLane
var _w: KvWalker


func _start(at := Vector3(0, 0.02, 3)) -> void:
	await _tree().process_frame                # the very first test runs while the tree is still being built
	_lane = KvGreyLane.new()
	_tree().root.add_child(_lane)
	_w = KvWalker.new()
	_w.position = at
	_tree().root.add_child(_w)
	for i in 5:
		await _tree().physics_frame


func _stop() -> void:
	_w.free()
	_lane.free()


func _tree() -> SceneTree:
	return Engine.get_main_loop()


func _go(move: Vector2, s: float, sprint := false) -> void:
	_w.screen.move = move
	_w.screen.sprinting = sprint
	for i in int(s * 30.0):
		await _tree().physics_frame


func test_the_thumb_sets_the_pace() -> void:
	var p := KvPace.new()
	assert_near(p.speed(0.0, false, 0, 0.03), 0.0, 0.001, "still")
	assert_near(p.speed(0.55, false, 0, 0.03), 1.6, 0.001, "half: a walk")
	assert_near(p.speed(1.0, false, 0, 0.03), 4.5, 0.001, "all the way: a jog")
	assert_true(p.speed(1.0, false, PlayerBody.Stance.CROUCH, 0.03) <= KvPace.CROUCH, "low is slow")
	p.load_kg = 25.0
	assert_near(p.speed(1.0, false, 0, 0.03), 4.5 * 0.7, 0.01, "a heavy bag")
	p.load_kg = 30.0
	assert_true(p.speed(1.0, true, 0, 0.03) < KvPace.SPRINT * 0.7, "nobody sprints with 30 kg")


func test_breath_runs_out_and_returns() -> void:
	var p := KvPace.new()
	var t := 0.0
	while p.speed(1.0, true, 0, 0.1) > KvPace.RUNS and t < 30.0:
		t += 0.1
	assert_near(t, KvPace.SPRINT_S, 0.3, "nine seconds")
	assert_true(p.speed(1.0, true, 0, 0.1) < KvPace.RUNS, "no stutter: first rest a little")
	for i in 40:
		p.speed(0.0, false, 0, 0.1)
	assert_true(p.speed(1.0, true, 0, 0.1) > KvPace.RUNS, "again")


func test_up_the_lane_to_the_landing() -> void:
	await _start()
	assert_near(_w.body.global_position.y, 0.0, 0.03, "on the ground")
	var worst := 0.0
	var was := _w.body.global_position.y
	_w.screen.move = Vector2(0, 0.55)
	for i in 30 * 16:
		await _tree().physics_frame
		worst = maxf(worst, absf(_w.body.global_position.y - was))
		was = _w.body.global_position.y
	var top := 1.0 + KvGreyLane.STEPS * KvGreyLane.RISE
	assert_near(_w.body.global_position.y, top, 0.05, "up the slope and the stairs")
	assert_true(worst < 0.06, "the body rises smoothly, at most %.3f m a tick" % worst)
	for side: String in ["L", "R"]:
		var foot := _w.look.bone_at("foot_" + side)
		assert_true(foot.y > top - 0.03, "foot %s stands on the landing, not in it: %.2f" % [side, foot.y - top])
	_stop()


func test_feet_find_the_real_treads() -> void:
	await _start(Vector3(0, 1.0 + 3 * KvGreyLane.RISE + 0.05, KvGreyLane.STAIR_Z - 3.0 * KvGreyLane.GO))
	var at := Vector3(0, 2.0, KvGreyLane.STAIR_Z - 2.5 * KvGreyLane.GO)
	var g: Dictionary = _w._ground(at)
	assert_near(float(g.get("y", -9.0)), 1.0 + 3 * KvGreyLane.RISE, 0.001, "the third tread, not the ramp")
	assert_near((g.n as Vector3).y, 1.0, 0.001, "and it's flat")
	_stop()


func test_the_body_looks_where_you_look() -> void:
	await _start(Vector3(3, 0.02, 3))
	await _go(Vector2(-1, 0), 0.8)
	assert_true(_w.body.velocity.x < -2.5, "to the left")
	assert_near(absf(angle_difference(_w.facing, _w.eye.yaw + PI)), 0.0, 0.01, "a side step, the chest stays")
	_w.eye.yaw += PI * 0.5                  # along the lane
	await _go(Vector2(0, -1), 0.9)
	assert_near(absf(angle_difference(_w.facing, _w.eye.yaw + PI)), 0.0, 0.01, "backwards: the back stays to the camera")
	assert_true(_w.body.velocity.dot(-Basis(Vector3.UP, _w.eye.yaw).z) < -2.5, "and it goes back: %s, yaw %.2f at %s" % [_w.body.velocity, _w.eye.yaw, _w.body.global_position])
	_w.eye.yaw += 1.0
	await _go(Vector2.ZERO, 1.0)
	assert_near(_w.body.horizontal_speed(), 0.0, 0.01, "stands")
	_stop()


func test_camera_never_in_a_wall() -> void:
	await _start(Vector3(3.6, 0.02, 0))
	for step in 24:
		_w.eye.yaw = TAU * step / 24.0
		await _go(Vector2.ZERO, 0.3)
		assert_true(_w.eye.global_position.x < 4.0 - 0.1, "at %d°: %.2f" % [step * 15, _w.eye.global_position.x])
		assert_true(_w.eye.global_position.y > 0.1, "and above the ground")
	_stop()


func test_one_button_near_things() -> void:
	await _start()
	var got := []
	_w.options = func() -> Array: return [KvOptions.of_mark({"id": "tap1", "kind": "water", "what": "tap"}, Vector3(0, 1, 1.5))]
	_w.screen.hand.done.connect(func(o: Dictionary) -> void: got.append(o.id))
	assert_true(_w.screen.hand.chosen.is_empty(), "too far")
	await _go(Vector2(0, 0.55), 0.8)
	await _go(Vector2.ZERO, 0.5)
	assert_eq(_w.screen.hand.chosen.get("verb", ""), "drink", "near")
	_w.screen.hand.press()
	await _go(Vector2.ZERO, 1.2)
	assert_eq(got, ["tap1"], "held long enough")
	_stop()


func test_rain_a_roof_and_a_fire() -> void:
	await _start()
	_w.air = {"temperature": 19.0, "wind": 4.0, "rain": 1.0}
	await _go(Vector2.ZERO, 2.0)
	assert_true(_w.needs.wet > 0.3, "rain wets")
	assert_near(float(_w._place.roof), 0.0, 0.01, "open sky")
	_lane.box(Vector3(0, 3.0, 3), Vector3(6, 0.2, 6))
	var fire := Node3D.new()
	fire.add_to_group("kv_fire")
	_lane.add_child(fire)
	fire.position = Vector3(1, 0, 3)
	_w.needs.restore({"warmth": 20, "wet": 40})
	_w.screen.hand.slow = 1.0
	await _go(Vector2.ZERO, 1.2)
	assert_near(float(_w._place.roof), 1.0, 0.01, "under the roof")
	assert_true(float(_w._place.fire) > 0.9, "beside the fire")
	assert_true(_w.needs.wet < 40.0 and _w.needs.warmth > 20.0, "dries and warms")
	assert_eq(_w.screen.hand.slow, 2.0, "still cold hands")
	_stop()


func test_one_sign_at_a_time() -> void:
	var s := KvScreen.new()
	s.tell("cold")
	s.tell("wet")
	s.tell("cold")
	assert_eq(s._told, ["cold", "wet"], "in order, no repeats")
	s._process(KvScreen.TELL_S + 0.1)
	assert_eq(s._told, ["wet"], "then the next")
	s._process(KvScreen.TELL_S + 0.1)
	assert_true(s._told.is_empty(), "then an empty screen again")
	s.free()


## Pulled all the way and the low button: down on one hip, then up again by itself while the thumb still pulls (D-1825).
func test_a_slide() -> void:
	await _start()
	await _go(Vector2(0, 1), 1.0, true)
	assert_true(_w.body.horizontal_speed() > 5.0, "running")
	var breath := _w.body.pace.breath
	var from := _w.body.global_position
	_w.screen.finger_down(3, _w.screen.low_at())
	await _go(Vector2(0, 1), 0.3, true)
	assert_true(_w.body.is_sliding() and _w.look.slid > 0.9, "on one hip")
	assert_true(_w.body.pace.breath < breath - 0.08, "it costs breath")
	_w.screen.finger_up(3, _w.screen.low_at())
	await _go(Vector2(0, 1), 0.6, true)
	var far := from.distance_to(_w.body.global_position)
	assert_true(far > 2.4 and far < 5.0, "%.1f m" % far)
	await _go(Vector2(0, 1), 1.0, true)
	assert_eq(_w.body.stance, PlayerBody.Stance.STAND, "up again")
	assert_true(_w.look.slid <= 0.0 and _w.body.horizontal_speed() > 4.0, "and running: slid %.2f, %.1f m/s at %s" % [_w.look.slid, _w.body.horizontal_speed(), _w.body.global_position])
	_stop()


func test_lying_down_and_crawling() -> void:
	await _start()
	var low := _w.screen.spot("lie")
	var eye := _w.eye.global_position.y
	_w.screen.finger_down(3, low)
	await _go(Vector2.ZERO, 0.5)
	_w.screen.finger_up(3, low)
	await _go(Vector2.ZERO, 0.8)
	assert_eq(_w.body.stance, PlayerBody.Stance.PRONE, "on the belly")
	assert_true(_w.look.flat >= 1.0 and _w.eye.global_position.y < eye - 0.6, "the picture comes down too")
	var head := _w.look.bone_at("head") - _w.look.steps.pos
	assert_true(head.y > 0.12 and head.y < 0.55, "the head just above the ground: %.2f" % head.y)
	var from := _w.body.global_position
	await _go(Vector2(0, 1), 2.0)
	var far := from.distance_to(_w.body.global_position)
	assert_true(far > 1.0 and far < 1.7, "a crawl: %.2f m in 2 s" % far)
	for b in ["wrist_L", "wrist_R", "foot_L", "foot_R"]:
		var y: float = _w.look.bone_at(b).y - _w.look._ground_under()
		assert_true(y > -0.06 and y < 0.40, "%s at %.2f" % [b, y])
	_w.screen.finger_down(3, _w.screen.low_at())
	await _go(Vector2.ZERO, 0.1)
	_w.screen.finger_up(3, _w.screen.low_at())
	await _go(Vector2.ZERO, 0.8)
	assert_eq(_w.body.stance, PlayerBody.Stance.CROUCH, "the other sign: up on the knees")
	await _go(Vector2(0, 1), 1.0, true)
	assert_eq(_w.body.stance, PlayerBody.Stance.STAND, "whoever runs gets up")
	_stop()


## The server draws nobody, but knows how low you are.
func test_a_low_head_is_low_for_the_server_too() -> void:
	var b := PlayerBody.new()
	var high := {}
	for s: int in [PlayerBody.Stance.STAND, PlayerBody.Stance.CROUCH, PlayerBody.Stance.PRONE]:
		b.stance = s as PlayerBody.Stance
		high[s] = KvSurviveNight.unseen_head(b, 0.0).y
	assert_true(high[0] > 1.5 and high[1] < 1.15 and high[2] < 0.4, str(high))
	b.free()


## Lying down, the gun is still in the hands: it was 80 cm before them once.
func test_the_hands_reach_the_gun_when_lying() -> void:
	KvSurviveNight.level = 1
	var n := KvSurviveNight.new()
	_tree().root.add_child(n)
	for i in 5:
		await _tree().physics_frame
	while n._awake < KvSurviveNight.LYING_S + 0.7:      # on their feet first
		await _tree().physics_frame
	for kind: String in ["revolver", "rifle"]:
		n.pick_up(n.arms.put(kind, Transform3D.IDENTITY), "me")
		n.walker.body._set_stance(PlayerBody.Stance.PRONE)
		n.walker.look.flat = 1.0
		n.fists.gun.aiming = true
		for i in 40:
			await _tree().physics_frame
		var l := n.walker.look
		var gap := (l.global_transform * l._palm).distance_to(l.held_at)
		assert_true(gap < 0.10, "%s: %.2f m from the hand" % [kind, gap])
	n.free()


## The button in the corner: always there, whatever stands before you (D-1828).
func test_a_jump_leaves_the_ground_and_the_knees_take_the_landing() -> void:
	await _start()
	await _go(Vector2.ZERO, 0.6)
	var heard := []
	_w.limbs.touched.connect(func(what: String, _at: Vector3, _x: float) -> void: heard.append(what))
	var floor_y := _w.body.global_position.y
	var hips := _w.look.bone_at("root").y
	var top := 0.0
	var feet := 0.0
	var sunk := 0.0
	_w.screen.finger_down(4, _w.screen.jump_at())
	_w.screen.finger_up(4, _w.screen.jump_at())
	for i in 40:
		await _tree().physics_frame
		await _tree().process_frame
		var up := _w.body.global_position.y - floor_y
		if up > top:
			top = up
			feet = minf(_w.look.bone_at("foot_L").y, _w.look.bone_at("foot_R").y) - floor_y
		if up < 0.02:
			sunk = maxf(sunk, _w.look.sunk)
	assert_between(top, 0.50, 0.75, "m up")
	assert_true(feet > top + 0.05, "the feet come along, knees up: %.2f at %.2f" % [feet, top])
	assert_true(sunk > 0.4, "the knees give: %.2f" % sunk)
	assert_eq(heard, ["leap", "land"], "heard once each")
	await _go(Vector2.ZERO, 0.8)
	assert_near(_w.look.bone_at("root").y, hips, 0.05, "stands as before")
	assert_true(_w.look.off_ground <= 0.0 and _w.look.reach_k == [0.0, 0.0], "hands and feet are free again")
	_stop()


func test_hopping_all_the_time_tires_and_stairs_are_no_jump() -> void:
	var p := KvPace.new()
	var first := p.jump()
	for i in 12:
		p.jump()
	assert_true(p.breath <= 0.01 and p.jump() < first * 0.7, "tired legs")
	await _start()
	var flew := 0
	_w.screen.move = Vector2(0, 1)
	_w.screen.sprinting = true
	for i in 200:
		await _tree().physics_frame
		flew += int(_w.limbs.aloft())
	_w.eye.yaw += PI
	for i in 180:                            # after that the grey lane ends
		await _tree().physics_frame
		flew += int(_w.limbs.aloft())
	assert_true(flew < 8, "up and down the steps: %d of 380 pictures in the air" % flew)
	_stop()


## A tap on the eye: your own eyes, and back. Held or moved, it only looks around (D-1829).
func test_the_eye_only_looks_and_the_view_has_its_own_sign() -> void:
	await _start()
	var tap := func(long: int, far: float, id := "view") -> void:
		var eye := _w.screen.spot(id)
		_w.screen.finger_down(6, eye)
		if far > 0.0:
			_w.screen.finger_move(6, eye + Vector2(far, 0), Vector2(far, 0))
		for i in long:
			await _tree().process_frame
			await _tree().physics_frame
		_w.screen.finger_up(6, eye)
	await tap.call(2, 0.0)
	await _go(Vector2.ZERO, 0.6)
	assert_true(_w.eye.own() and _w.look.from_eyes, "from your own eyes")
	assert_true(_w.eye.global_position.distance_to(_w.look.bone_at("head")) < 0.4, "the picture is in the head")
	await tap.call(2, 90.0, "eye")
	await tap.call(2, 0.0, "eye")
	await tap.call(20, 0.0, "eye")
	assert_true(_w.eye.first_person, "the eye changes nothing (D-1877)")
	await tap.call(2, 0.0)
	await _go(Vector2.ZERO, 0.8)
	assert_true(not _w.eye.own() and _w.eye.global_position.distance_to(_w.look.bone_at("head")) > 1.0, "behind you again")
	_stop()


func test_a_face_shows_what_the_body_goes_through() -> void:
	await _tree().process_frame
	var b := KvBody.new()
	_tree().root.add_child(b)
	var rests := b.feelings(0.0)
	assert_true(rests.wince < 0.02 and rests.mouth_open < 0.02, "at rest: quiet")
	b.jolt(Vector3(0, 0, 2.5))
	var hurt := b.feelings(0.0)
	assert_true(hurt.wince > 0.8 and hurt.mouth_open > 0.4 and hurt.blink > 0.4, "struck: %s" % hurt)
	for i in 50:
		b._mind(1.0 / 30.0)
	assert_true(b.feelings(0.0).wince < 0.05, "and it goes by")
	b.out_of_breath = 1.0
	var most := 0.0
	var least := 1.0
	for i in 40:
		var m: float = b.feelings(i * 0.05).mouth_open
		most = maxf(most, m)
		least = minf(least, m)
	assert_true(most > 0.45 and least < 0.12, "panting: %.2f to %.2f" % [least, most])
	b.lie = 1.0
	assert_true(b.feelings(0.0).blink > 0.9 and b.feelings(0.0).wince == 0.0, "knocked out: slack")
	b.free()


func test_backwards_is_slower_and_nobody_sprints_that_way() -> void:
	assert_near(KvPace.toward(Vector2(0, 1)), 1.0, 0.001)
	assert_near(KvPace.toward(Vector2(0.7, 0.7)), 1.0, 0.001, "half to the side is still forward")
	assert_near(KvPace.toward(Vector2(-1, 0)), KvPace.SIDE, 0.001)
	assert_near(KvPace.toward(Vector2(0, -1)), KvPace.BACK, 0.001)
	var was := 1.0
	for i in 181:                            # no step anywhere while the thumb goes round
		var k := KvPace.toward(Vector2.from_angle(PI * 0.5 - deg_to_rad(i)))
		assert_true(was - k < 0.01 and k <= was + 0.0001, "at %d" % i)
		was = k


## Somebody who slips or comes down hard stumbles, the picture doesn't (the owner, 1 January: the screen never shakes).
func test_a_stumble_leaves_the_picture_still() -> void:
	await _start()
	for i in 30:
		await _tree().process_frame
	var was := _w.eye.global_position
	var most := 0.0
	_w.stumble(0.6)
	for i in 30:
		await _tree().process_frame
		most = maxf(most, _w.eye.global_position.distance_to(was))
	assert_true(most < 0.02, "the picture goes %.3f m" % most)
	_stop()
