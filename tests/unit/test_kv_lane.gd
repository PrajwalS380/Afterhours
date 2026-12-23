extends "res://tests/test_case.gd"
## K-04: the grey lane has the sizes of chapter 47, and bodies of 1.45 to 1.95 m can use all of it.

static var _plan: KvLanePlan
static var _walks := {}


func plan() -> KvLanePlan:
	if _plan == null:
		_plan = KvLanePlan.make()
	return _plan


## A body that walked from the middle of the street, and then used every move over the roofs that it can make.
func walk(tall: float) -> KvLaneWalk:
	if not _walks.has(tall):
		var w := KvLaneWalk.body(plan(), tall)
		w.walk_from(Vector3(50, plan().street(50), 0))
		_walks[tall] = w
	return _walks[tall]


func test_the_numbers_are_those_of_the_plan() -> void:
	assert_eq(plan().data.made_from, FileAccess.get_sha256("res://docs/kaalvansh/bible/lane.py"), "run python3 tools/kv/lane_export.py")
	assert_near(plan().street(0), 2.4, 0.001)
	assert_near(plan().street(102.99), 4.97, 0.01)
	assert_near(plan().street(120), 8.98, 0.01)
	assert_eq(plan().data.plots.size(), 14)


func test_every_living_floor_is_above_the_flood() -> void:
	for h: Dictionary in plan().data.plots:
		if h.id != "S1":
			assert_true(h.floor > plan().data.flood, h.id)
	for r in plan().rooms:
		if r.name.begins_with("N") and " floor " in r.name or r.name.begins_with("S") and " floor " in r.name:
			assert_true(r.at.y > plan().data.flood, r.name)


func test_every_place_is_reached_on_foot() -> void:
	for tall: float in [1.45, 1.95]:
		var w := KvLaneWalk.body(plan(), tall)        # a fresh one, that has used no move over the roofs
		w.walk_from(Vector3(50, plan().street(50), 0))
		for r in plan().rooms:
			if not r.get("by_roof", false):
				assert_true(w.been(r.at), "%.2f m: %s" % [tall, r.name])


func test_every_move_over_the_roofs_can_be_made() -> void:
	for tall: float in [1.45, 1.7, 1.95]:
		var w := walk(tall)
		for m in plan().route:                        # one chain: each move starts where the body really got to
			assert_true(w.been(m.from), "%.2f m never comes to the start of: %s" % [tall, m.name])
			assert_eq(w.move(m), "", "%.2f m: %s" % [tall, m.name])
			w.walk_from(m.to)
		for r in plan().rooms:
			assert_true(w.been(r.at), "%.2f m: %s" % [tall, r.name])


func test_every_mark_can_be_touched() -> void:
	for tall: float in [1.45, 1.95]:
		var w := walk(tall)
		for m in plan().route:
			w.walk_from(m.to)
		for m in plan().marks:
			var at := Vector3(m.at[0], m.at[1], m.at[2])
			if m.mark.kind in ["spot", "power", "water", "hold", "rope", "seat", "door", "life"]:
				assert_true(w.touches(at), "%.2f m: %s at %s" % [tall, m.mark.id, at])
			elif m.mark.kind == "way" and m.mark.what != "boat":
				assert_true(w.been(at, 0.9), "%.2f m: %s at %s" % [tall, m.mark.id, at])


func test_the_marks_are_right_and_enough() -> void:
	var need := {}
	for h: Dictionary in plan().data.plots:
		need[h.id] = "enter" if h.enter else "front"
	assert_eq(KvContracts.check_marks(plan().marks.map(func(m: Dictionary) -> Dictionary: return m.mark), need), PackedStringArray())
	var spots := plan().marks.filter(func(m: Dictionary) -> bool: return m.mark.kind == "spot").size()
	assert_true(spots >= 52, "%d hiding places" % spots)
	var kinds := {}
	for m in plan().marks:
		kinds[m.mark.kind] = true
	assert_eq(kinds.size(), 12)


func test_stairs_and_doors_have_the_right_sizes() -> void:
	var r: float = plan().data.storey / KvLanePlan.RISERS
	assert_between(r, 0.16, 0.19)
	for m in plan().marks:
		if m.mark.kind == "door" and m.mark.width < 1.7:
			assert_between(m.mark.width, 0.75, 1.65, m.mark.id)
			assert_between(m.mark.height, 2.0, 2.2, m.mark.id)
	var t: Array = plan().data.top
	assert_near(t[1].x1 - t[1].x0, 4.2, 0.001)
	assert_near(t[3].x1 - t[3].x0, 1.1, 0.001)


func test_the_street_stays_wide_enough() -> void:
	# at every half metre: how much of the 3.2 m is free of steps between knee and head
	for i in 200:
		var x := 0.25 + i * 0.5
		var z0 := -KvLanePlan.HALF
		var z1 := KvLanePlan.HALF
		for b in plan().blocks:
			if b.lo.x < x and b.hi.x > x and b.name == "door step":
				if b.hi.z <= 0:
					z0 = maxf(z0, b.hi.z)
				else:
					z1 = minf(z1, b.lo.z)
		assert_true(z1 - z0 >= 2.09, "%.2f m wide at %.1f m" % [z1 - z0, x])


func test_wrong_moves_are_refused() -> void:
	var w := walk(1.45)
	var from := Vector3(50, plan().street(50), 0)
	assert_true("wide" in w.move({"how": "jump", "from": from, "to": from + Vector3(1, 0, 0), "gap": 2.8}))
	assert_true("high" in w.move({"how": "jump", "from": Vector3(46.8, plan().data.heights.S5, 4.6), "to": from, "gap": 1.0}))
	assert_true("before" in w.move({"how": "jump", "from": Vector3(65, 30, 0), "to": from, "gap": 1.0}))
	assert_true("starts" in w.move({"how": "pipe", "from": from, "to": Vector3(58.8, plan().data.heights.S6, 1.83), "hold": {"a": from + Vector3(0, 2.2, 0), "b": Vector3(58, 13, 0)}}))
	assert_false(w.touches(Vector3(50, plan().street(50) + 3.0, 0)), "too high for a hand")


## The walker of the lab, with real physics: does it get up a stair, over a roof edge and through the window?
func test_the_walker_really_walks_the_lane() -> void:
	var t: Node3D = load("res://game/kv/lab/lane_try.tscn").instantiate()
	add_child(t)
	var body: CharacterBody3D = t._body
	var go := func(want: Vector2, turn: float, frames: int) -> void:
		t._move = want
		t._turn = turn
		for i in frames:
			await get_tree().physics_frame
		t._move = Vector2.ZERO
	await go.call(Vector2.ZERO, 0.0, 30)
	assert_true(body.is_on_floor(), "stands in the lane")
	t.go_to(6)
	await go.call(Vector2(0, -1), -PI * 0.5, 135)     # up the tram steps, 24 of them, to the tram street
	assert_true(body.position.x > 118.0 and body.position.y > 8.7, "tram steps: %s" % body.position)
	t.go_to(1)
	body.position = Vector3(18.95, 12.45, -4.6)
	await go.call(Vector2(0, -1), 0.0, 20)
	t.jump()                                           # out of the back window of 3-A
	await get_tree().physics_frame
	assert_true(body.position.z < -5.4, "through the window: %s" % body.position)
	body.position = Vector3(36.5, 3.1, -11.1)          # the ladder to N5's roof
	await go.call(Vector2.ZERO, PI, 5)
	t.climb()
	await go.call(Vector2(0, -1), t._turn, 260)
	assert_true(body.position.y > lane_roof("N5") - 0.1, "N5's roof: %s" % body.position)
	t.free()
	Engine.max_fps = 0
	Graphics.set_process(true)


func lane_roof(id: String) -> float:
	return plan().data.heights[id]


func test_every_clue_place_of_the_server_has_its_own_mark() -> void:
	var ts := FileAccess.get_file_as_string("res://server/src/kv/level1_pieces.ts")
	var find := RegEx.create_from_string("\\{ house: \"(\\w+)\", kind: \"(\\w+)\", where:")
	var found := find.search_all(ts)
	assert_eq(found.size(), KvLaneMarks.PLACES.size(), "places of the server")
	var used := {}
	for i in mini(found.size(), KvLaneMarks.PLACES.size()):
		var id := KvLaneMarks.place_id(i)
		assert_true(not used.has(id), id + " is used twice")
		used[id] = true
		var m: Array = plan().marks.filter(func(q: Dictionary) -> bool: return q.mark.id == id)
		assert_eq(m.size(), 1, id)
		if m.size() == 1:
			assert_true(id.begins_with(found[i].get_string(1) + "/") and m[0].mark.what == found[i].get_string(2), "place %d is %s in %s, the mark %s is %s" % [i, found[i].get_string(2), found[i].get_string(1), id, m[0].mark.what])


func test_a_fall_from_the_burnt_wall_ends_on_the_awning() -> void:
	var a: KvLanePlan.Block = plan().blocks.filter(func(b: KvLanePlan.Block) -> bool: return b.name == "awning")[0]
	var top: float = plan().data.heights.burnt
	assert_near(top - a.top(60, KvLanePlan.HALF), 2.2, 0.03, "metres to fall")
	assert_true(a.lo.y - plan().street(65.2) >= 2.4, "people walk under it")
	assert_true(a.lo.x < 59.3 and a.hi.x > 60.5, "it lies where the jump ends")
