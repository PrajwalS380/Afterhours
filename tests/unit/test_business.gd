extends "res://tests/test_case.gd"
## Running a business through action (DR-070 part 2, D-1125): the five mini-games' rules, a shift played in the scene
## (practice and against a fake city that pays only after the minimum time), the fortify props in the room, and the
## phone's Business page.

const C := preload("res://game/business/business_config.gd")
const Scene := preload("res://game/business/business_scene.gd")


class FakeCity:
	var calls: Array = []
	var finish_tries := 0
	func property_list(_w: String) -> Dictionary:
		return {"ok": true, "data": {"properties": [{"id": "docks_garage", "name": "Crane Lane Garage", "kind": "garage", "owner": "me", "open": true},
			{"id": "oldport_cafe", "name": "Clocktower Cafe", "kind": "cafe", "owner": "someone", "open": true}]}}
	func business_life(_w: String, id: String) -> Dictionary:
		calls.append("life " + id)
		return {"ok": true, "data": {"kind": "garage", "owner": true, "closed": false,
			"loops": [{"id": "repair", "pay": 600, "min_s": 0, "max_s": 240, "left_today": 2}, {"id": "tune", "pay": 800, "min_s": 0, "max_s": 300, "left_today": 0}],
			"fortify": {"safe": true}, "upgrades": [{"id": "shutters", "price": 3000, "effect": "Steel shutters."}, {"id": "safe", "price": 3500, "effect": "A safe."}],
			"defence": null}}
	func business_loop_start(_w: String, id: String, loop: String) -> Dictionary:
		calls.append("start %s %s" % [id, loop])
		return {"ok": true, "data": {"loop_id": "L1"}}
	func business_loop_finish(_w: String, loop_id: String, done: bool) -> Dictionary:
		calls.append("finish %s %s" % [loop_id, done])
		finish_tries += 1
		if done and finish_tries == 1:
			return {"ok": false, "error": "Not finished yet."}
		return {"ok": true, "data": {"paid": 600 if done else 0, "to_owner": false}}
	func business_fortify(_w: String, id: String, up: String) -> Dictionary:
		calls.append("fortify %s %s" % [id, up])
		return {"ok": true, "data": {}}
	func business_raids(_w: String, _id: String) -> Dictionary:
		return {"ok": true, "data": {"raids": [{"kind": "police", "status": "lost", "evidence": true, "taken": 500}], "repair_due": 750}}
	func business_raid_call(_w: String, id: String, kind: String) -> Dictionary:
		calls.append("raid %s %s" % [id, kind])
		return {"ok": true, "data": {"fight": false, "search": {"evidence": true, "seized": 300}}}
	func business_repair(_w: String, id: String) -> Dictionary:
		calls.append("repair " + id)
		return {"ok": true, "data": {"paid": 750}}
	func business_defence(_w: String, id: String, f: int, t: int) -> Dictionary:
		calls.append("defence %s %d %d" % [id, f, t])
		return {"ok": true, "data": {}}


func test_every_kind_has_two_loops_and_every_loop_is_a_game() -> void:
	for k in C.LOOPS:
		assert_eq((C.LOOPS[k] as Dictionary).size(), 2, "AC3: two loops for " + k)
		for l in C.LOOPS[k]:
			var b := BusinessLoop.new()
			b.setup(k, l, 5)
			assert_true(b.game in ["fix", "collect", "deliver", "match", "round"], "%s/%s" % [k, l])
			assert_true(b.task_line() != "")
			assert_true(C.LOOP_NAMES.has(l))


func test_fix_needs_the_right_tool_and_a_wrong_one_costs_time() -> void:
	var b := BusinessLoop.new()
	b.setup("garage", "repair", 9)
	assert_eq(b.items.size(), C.FIX_COUNT)
	assert_eq(b.use(C.COUNTER), "", "nothing to fix at the counter")
	assert_eq(b.use(b.target()), "tools")
	var wrong := ""
	for t in b.tool_choices():
		if t != b.items[0][2]:
			wrong = t
	assert_false(b.pick_tool(wrong))
	assert_eq(b.t, C.FIX_WRONG_S)
	for i in C.FIX_COUNT:
		assert_true(b.pick_tool(str(b.items[b.step][2])))
	assert_true(b.done)


func test_collect_round_and_deliver() -> void:
	var c := BusinessLoop.new()
	c.setup("cafe", "supply", 3)
	assert_eq(c.targets().size(), C.COLLECT_COUNT)
	for p in c.items:
		assert_false(c.use_held(C.COLLECT_HOLD * 0.5, p))
		assert_true(c.use_held(C.COLLECT_HOLD * 0.6, p))
	assert_true(c.done)
	var r := BusinessLoop.new()
	r.setup("warehouse", "guard", 3)
	assert_false(r.use_held(5.0, C.ROUND[1]), "in order only")
	for p in C.ROUND:
		r.use_held(C.ROUND_HOLD + 0.1, p)
	assert_true(r.done)
	var d := BusinessLoop.new()
	d.setup("courier", "delivery", 3)
	d.tick(1.0, C.DROP)
	assert_false(d.done, "take the order first")
	d.use(C.COUNTER)
	assert_true(d.carrying)
	d.tick(1.0, C.DROP)
	assert_true(d.done)
	var late := BusinessLoop.new()
	late.setup("courier", "escort", 3)
	late.tick(C.DELIVER_TIME + 1.0, C.COUNTER)
	assert_true(late.failed, "the clock runs out")


func test_match_dresses_three_customers() -> void:
	var m := BusinessLoop.new()
	m.setup("shop", "tailor", 4)
	assert_eq(m.items.size(), C.MATCH_CUSTOMERS)
	m.pick("cut", "nothing")
	m.pick("colour", "nothing")
	assert_eq(m.pick("trim", "nothing"), "wrong")
	for i in C.MATCH_CUSTOMERS:
		var w: Dictionary = m.items[m.step]
		m.pick("cut", w.cut)
		m.pick("colour", w.colour)
		assert_eq(m.pick("trim", w.trim), "right")
	assert_true(m.done)


func test_a_practice_shift_is_played_in_the_garage() -> void:
	Scene.kind_next = "garage"
	Scene.fortify_next = {"shutters": true, "cameras": true, "hidden_room": true, "escape_exit": true, "safe": true}
	var s: Node3D = load("res://game/business/business.tscn").instantiate()
	add_child(s)
	await get_tree().physics_frame
	assert_true(s.practice)
	for id in ["shutters", "cameras", "hidden_room", "escape_exit", "safe"]:
		assert_true(s.venue.props.has(id), "AC4: %s stands in the room" % id)
	s.player.global_position = C.COUNTER + Vector3(0, 0.05, 0)
	await get_tree().physics_frame
	assert_eq(s.use_label(), "WORK")
	s.use()
	assert_true(s.find_child("Loop_repair", true, false) != null)
	(s.find_child("Loop_repair", true, false) as Button).pressed.emit()
	await get_tree().process_frame
	assert_true(s.loop != null)
	while s.loop != null and not s.loop.done:
		s.player.global_position = s.loop.target() + Vector3(0, 0.05, 0)
		s.use()
		var need := str(s.loop.items[s.loop.step][2])
		(s.find_child("Tool_" + need, true, false) as Button).pressed.emit()
		await get_tree().process_frame
	for i in 3:
		await get_tree().physics_frame
	assert_eq(s.shifts_done, 1)
	assert_true(s.loop == null, "ready for the next job")
	assert_true(s.clock_line().contains("1"))
	s.queue_free()
	await get_tree().process_frame


func test_a_real_shift_waits_for_the_city_then_pays_the_owner() -> void:
	var fake := FakeCity.new()
	Scene.kind_next = "garage"
	Scene.world_next = "kalapur"
	Scene.property_next = "docks_garage"
	Scene.loops_next = fake.business_life("", "").data.loops
	var s: Node3D = load("res://game/business/business.tscn").instantiate()
	s.api = fake
	add_child(s)
	await get_tree().physics_frame
	assert_false(s.practice)
	assert_true(await s.start_loop("repair"))
	assert_eq(s.loop_id, "L1")
	while not s.loop.done:
		s.loop.pick_tool(str(s.loop.items[s.loop.step][2]))
	await s.settle()
	assert_eq(fake.calls.filter(func(c: String) -> bool: return c.begins_with("finish L1 true")).size(), 2, "tried again after \"Not finished yet.\"")
	assert_eq(s.paid_total, 600)
	assert_true(Scene.paid_line(600, false).contains("600"))
	assert_true(Scene.paid_line(0, false).contains("isn't paid"))
	assert_true(Scene.loop_line({"id": "tune", "pay": 800, "left_today": 0}, false).contains("0 left"))
	s.queue_free()
	await get_tree().process_frame


func test_the_business_page_lists_mine_fortifies_and_sets_hours() -> void:
	var b := BusinessScreen.new()
	var fake := FakeCity.new()
	b.api = fake
	b.world_id = "kalapur"
	b.my_name = "me"
	var opened := []
	b.start_scene = func() -> void: opened.append(Scene.world_next)
	add_child(b)
	for i in 4:
		await get_tree().process_frame
	assert_true(b.find_child("Biz_docks_garage", true, false) != null, "my garage")
	assert_true(b.find_child("Biz_oldport_cafe", true, false) == null, "not someone else's")
	assert_true((b.find_child("Fortify_docks_garage_safe", true, false) as Button).disabled, "already built")
	(b.find_child("Fortify_docks_garage_shutters", true, false) as Button).pressed.emit()
	await get_tree().process_frame
	assert_true(fake.calls.has("fortify docks_garage shutters"))
	for i in 3:
		await get_tree().process_frame
	(b.find_child("Hours_docks_garage_20", true, false) as Button).pressed.emit()
	await get_tree().process_frame
	assert_true(fake.calls.has("defence docks_garage 20 2"))
	for i in 3:
		await get_tree().process_frame
	(b.find_child("Work_docks_garage", true, false) as Button).pressed.emit()
	assert_eq(opened, ["kalapur"])
	assert_eq(Scene.property_next, "docks_garage")
	assert_eq(Scene.fortify_next, {"safe": true})
	(b.find_child("Practice_cafe", true, false) as Button).pressed.emit()
	assert_eq(opened.back(), "")
	assert_true(BusinessScreen.defence_line({"from_h": 20, "to_h": 2}).contains("20:00"))
	Scene.kind_next = ""
	Scene.property_next = ""
	Scene.fortify_next = {}
	Scene.loops_next = []
	b.queue_free()


## D-1584: every trade's fittings stand clear of the work spots, the guard round and the doors, on the server too.
func test_the_fittings_keep_the_floor_clear() -> void:
	const C := preload("res://game/business/business_config.gd")
	var spots: Array = [C.ENTRY, C.COUNTER, C.BACK_DOOR, C.RAID_EVIDENCE]
	spots.append_array(C.COLLECT_SPOTS)
	spots.append_array(C.ROUND)
	spots.append_array(C.FIX_SPOTS.values())
	for kind: String in BusinessDressing.FLOOR:
		for f: Array in BusinessDressing.FLOOR[kind]:
			var box := AABB(f[0] - f[1] * 0.5, f[1])
			assert_true(absf(f[0].x) + f[1].x * 0.5 > 6.7 or f[0].z - f[1].z * 0.5 < -4.7, "%s: stands against a wall" % kind)
			for s: Vector3 in spots:
				var near := Vector2(maxf(maxf(box.position.x - s.x, s.x - box.end.x), 0.0), maxf(maxf(box.position.z - s.z, s.z - box.end.z), 0.0))
				assert_true(near.length() > 0.3, "%s: %s leaves room at %s" % [kind, str(f[0]), str(s)])
		var v := BusinessVenue.new()
		v.kind = kind
		add_child(v)
		v.build(false)
		var look := v.find_child("BizDress*", false, false)
		assert_true(look != null and look.get_child_count() <= 4, "%s: one merged look" % kind)
		v.free()


## D-1584: nothing solid stands in a safehouse's escape exit (the west gun rack used to).
func test_a_safehouse_exit_is_never_blocked() -> void:
	const C := preload("res://game/business/business_config.gd")
	for kind: String in BusinessVenue.SAFEHOUSES:
		var v := BusinessVenue.new()
		v.kind = kind
		add_child(v)
		v.build(false)
		await get_tree().physics_frame
		await get_tree().physics_frame
		var q := PhysicsShapeQueryParameters3D.new()
		var body := BoxShape3D.new()
		body.size = Vector3(1.5, 1.5, 0.9)
		q.shape = body
		q.transform = Transform3D(Basis(), C.BACK_DOOR + Vector3(0.96, 1.0, 0))   # inside, where SLIP OUT is
		var hits := v.get_world_3d().direct_space_state.intersect_shape(q, 4)
		assert_eq(hits.size(), 0, "%s: the way out is clear %s" % [kind, str(hits)])
		v.free()
