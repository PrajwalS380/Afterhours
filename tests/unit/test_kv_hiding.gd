extends "res://tests/test_case.gd"
## Computer players get behind something when guns speak (O-4, D-1937).


func _tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree


func test_they_fight_from_behind_something() -> void:
	await _tree().process_frame
	var h := KvSurviveHost.new()
	h.level = 8
	h.seed_ = 5
	_tree().root.add_child(h)
	for i in 10:
		await _tree().physics_frame
	var o: KvSurvivor = h.others.p0
	var foe: KvSurvivor = h.others.p1
	for id: String in h.others:
		var q: KvSurvivor = h.others[id]
		q._think_in = 10000.0
		q.want = ""
		q.trail = []
	# the first low thing on the quay with open ground on both sides
	var space := o.body.get_world_3d().direct_space_state
	var from := Vector3.INF
	var eye := Vector3.INF
	var spot := Vector3.INF
	for b: KvLanePlan.Block in h.lane.plan.blocks:
		if spot != Vector3.INF or not KvStreetThings.covers(b) or b.hi.x > 0.0:
			continue
		var c := (b.lo + b.hi) * 0.5
		for w: float in [-1.0, 1.0]:
			from = Vector3(c.x + 1.5, h.lane.plan.level(c.x, c.z), c.z + 4.0 * w)
			eye = Vector3(c.x, from.y + 1.5, c.z - 14.0 * w)
			if spot == Vector3.INF:
				var found := h.hiding().near(space, from, eye, 9.0)
				if not found.is_empty() and found[0] == found[1]:
					spot = found[0]
				if spot != Vector3.INF:
					break
	assert_true(spot != Vector3.INF, "there is something to hide behind")
	if spot == Vector3.INF:
		h.queue_free()
		return
	assert_true(KvHiding.hides(space, spot, eye))
	o.place(from + Vector3.UP * 0.05, 0.0)
	foe.place(eye - Vector3.UP * 1.45, 0.0)
	h.pick_up(h.arms.put("kestrel", Transform3D(Basis.IDENTITY, o.at())), "p0")
	assert_true(o.fists.gun != null, "has a gun")
	o.kind = "hunter"
	o.want = "person"
	o.goal = "p1"
	var there := false
	var low := false
	var seen_low := false
	var up := 0
	var shots := [0]
	o.shot_at.connect(func(_k: String) -> void: shots[0] += 1)
	for i in 420:
		await _tree().physics_frame
		foe.held_s = 1.0
		h.rules.people.p1.life = 100.0
		if i % 60 == 0:
			o._came = 0.0
			o._cover_s = minf(o._cover_s, 5.0)
		there = there or o._cover != Vector3.INF and o.at().distance_to(o._cover) < 0.4
		if there and o.body.stance == PlayerBody.Stance.CROUCH:
			low = true
			seen_low = seen_low or i % 5 == 0 and o.look.crouch > 0.9 and h.sees("p1", "p0")
		elif low:
			up += 1
	assert_true(there, "ran behind it")
	assert_true(low, "crouches there")
	assert_true(not seen_low, "and can't be seen")
	assert_true(up > 20 and shots[0] > 0, "comes up to shoot: %d frames, %d shots" % [up, shots[0]])
	h.queue_free()
	await _tree().process_frame


## In the lane there is nothing low, but there are doorways and corners.
func test_a_step_out_of_the_edge_of_a_wall() -> void:
	await _tree().process_frame
	var h := KvSurviveHost.new()
	h.level = 3
	h.seed_ = 5
	_tree().root.add_child(h)
	for i in 10:
		await _tree().physics_frame
	var space := h.get_world_3d().direct_space_state
	h.hiding()
	var many := 0
	var all := 0
	var most := 0
	for x in range(6, 98, 4):
		var me := Vector3(x, h.lane.plan.level(x, 0), 0)
		for side: float in [-1.0, 1.0]:
			var ex := clampf(x + 15.0 * side, 1.0, 102.0)
			var t := Time.get_ticks_usec()
			var found := h.hiding().near(space, me, Vector3(ex, h.lane.plan.level(ex, 0) + 1.5, 0), 9.0)
			most = maxi(most, Time.get_ticks_usec() - t)
			all += 1
			if not found.is_empty():
				many += 1
				assert_true(KvHiding.hides(space, found[0], Vector3(ex, h.lane.plan.level(ex, 0) + 1.5, 0), found[0] != found[1]))
	print("HIDING in the lane %d of %d, at most %d us" % [many, all, most])
	assert_true(many > all * 0.8, "%d of %d" % [many, all])
	h.queue_free()
	await _tree().process_frame


## Seen from an angle, the place behind a thing isn't beside one of its four sides but in its shadow (D-2030).
func test_the_place_lies_in_the_shadow_of_the_thing() -> void:
	var h := KvHiding.new(KvLanePlan.new())
	var box := Rect2(-0.6, -0.6, 1.2, 1.2)
	for k in 16:
		var eye := Vector3(sin(k * TAU / 16), 0, cos(k * TAU / 16)) * 20.0 + Vector3.UP * 1.5
		var list := []
		h._beside(list, [box, 0.0], Vector3(3, 0, 1), eye, 9.0)
		assert_true(list.size() == 1, "from everywhere there is one: %d" % k)
		for o: Array in list:
			var p: Vector3 = o[1]
			assert_true(not box.grow(KvHiding.OFF - 0.01).has_point(Vector2(p.x, p.z)), "beside it, not in it")
			assert_true(p.normalized().dot((eye * Vector3(1, 0, 1)).normalized()) < -0.95, "on the far side")
	var wall := Rect2(-6, -0.2, 12, 0.4)                 # a long low wall: near to where one is, not to its middle
	var list := []
	h._beside(list, [wall, 0.0], Vector3(5, 0, 2), Vector3(4, 1.5, -20), 9.0)
	assert_true(list.any(func(o: Array) -> bool: return o[1].distance_to(Vector3(5, 0, 2)) < 2.0), "at the near end")
	list = []
	h._beside(list, [Rect2(-0.1, -0.5, 0.2, 1.0), 0.0], Vector3(0, 0, 2), Vector3(0, 1.5, -20), 9.0)
	assert_true(list.is_empty(), "nobody hides behind the thin end of a plank")
