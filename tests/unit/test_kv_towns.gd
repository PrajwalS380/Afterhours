extends "res://tests/test_case.gd"
## The streets with houses to fight in, set down on the big island (chapters 70, 71).

func test_they_stand_on_level_ground() -> void:
	KvGroundPlan.wanted = true
	var land := KvGroundPlan.the()
	assert_eq(KvTowns.all().size(), 9, "streets")
	for t: Dictionary in KvTowns.all():
		var r: Rect2 = t.rect
		for i in 9:
			for j in 9:
				var p := r.position + r.size * Vector2(i, j) / 8.0
				assert_near(land.level(p.x, p.y), t.at.origin.y - KvTowns.UP, 0.12, "%s at %s" % [t.id, p])
	KvGroundPlan.wanted = true


func test_every_room_is_reached_from_each_gate() -> void:
	KvGroundPlan.wanted = true
	for k: int in [1, 5, 6, 7, 8]:
		await _gates_of(KvTowns.all()[k])
	KvGroundPlan.wanted = true


func _gates_of(t: Dictionary) -> void:
	for r: Array in KvTowns.KINDS[t.kind].rooms:
		var to := KvTowns._out(t, r[3])
		assert_eq(KvTowns.house_at(Vector3(to.x, t.at.origin.y + 1.0, -to.y)), t.id + r[0], "the room is in its house")
		for g: Vector2 in KvTowns.gates(t.kind):
			var on := KvTowns.way(t, KvTowns._out(t, g), to)
			assert_true(on.size() >= 2, "from %s to %s" % [g, r[0]])
			var long := 0.0
			for i in range(1, on.size()):
				long += on[i].distance_to(on[i - 1])
			assert_true(long < 125.0, "%s to %s: %d m" % [g, r[0], long])


func test_ways_from_everywhere_into_the_houses() -> void:
	KvGroundPlan.wanted = true
	var g := KvGround.at_level(6)
	var ends: Array = [Vector2(50, 0), Vector2(60, -120)] + KvLandFinds.the().wakes.slice(0, 30)
	for s: Array in KvTowns.shelters():
		for from: Vector2 in ends:
			var on := g.way(from, s[5])
			var jump := 0.0
			for i in range(1, on.size()):
				jump = maxf(jump, on[i].distance_to(on[i - 1]))
			assert_true(on.size() > 2 and on[-1].distance_to(s[5]) < 0.6 and jump < 69.0, "from %s to %s: %d points, longest %.0f m" % [from, s[0], on.size(), jump])
	KvGroundPlan.wanted = true


func test_shelters_know_who_is_inside() -> void:
	KvGroundPlan.wanted = true
	for s: Array in KvTowns.shelters():
		var t := KvTowns.of(s[5].x, -s[5].y)
		var p := Vector3(s[5].x, t.at.origin.y + 0.9, -s[5].y)
		assert_eq(KvShelters.at(p), s[0], "inside")
		assert_eq(KvShelters.at(p + Vector3.UP * 14.0), "", "on the roof the storm finds you")
	assert_eq(KvShelters.at(Vector3(200, 8, -90)), "", "open land")
	KvGroundPlan.wanted = true


func test_blocks_know_what_they_are() -> void:
	KvGroundPlan.wanted = true
	var plan := KvLanePlan.make(true)
	var names := {}
	for b in plan.blocks:
		if b.group.begins_with("street "):
			names[b.name] = int(names.get(b.name, 0)) + 1
	assert_true(names.get("house wall", 0) > 500 and names.get("furniture", 0) > 100 and names.get("iron thing", 0) > 50, "%s" % names)
	for n: String in names:
		assert_true(n in ["closed", "street", "base", "house wall"] or KvLaneDress.THINGS.has(n), "a surface for %s" % n)
	KvGroundPlan.wanted = true


## Every street is worth the way: a crate stands in one of its houses, by a wall and not in anybody's way.
func test_a_crate_waits_in_every_street() -> void:
	KvGroundPlan.wanted = true
	KvSurviveNight.level = 6
	KvSurviveNight.opening_wanted = false
	var n := KvSurviveNight.new()
	n.seed_ = 7
	add_child(n)
	n._others_go(false)
	for i in 4:
		await get_tree().physics_frame
	var by := {}
	for c: Dictionary in n.crates.all:
		var h := KvTowns.house_at(c.where.origin + Vector3.UP * 0.5)
		if h != "":
			by[h.left(2)] = int(by.get(h.left(2), 0)) + 1
	assert_true(by.size() == 9, "crates by street: %s" % by)
	n.queue_free()
	for i in 2:
		await get_tree().physics_frame
	KvSurviveNight.level = 1
	KvGroundPlan.wanted = true


## From wherever a body can stand on the ground floor there is a way out, and it doesn't begin through a wall.
func test_a_way_out_of_every_corner() -> void:
	KvGroundPlan.wanted = true
	for k: int in [0, 5, 6, 7, 8]:
		_corners_of(KvTowns.all()[k])
	KvGroundPlan.wanted = true


func _corners_of(t: Dictionary) -> void:
	var kind: int = t.kind
	var low: Rect2 = Rect2(-20, -17, 57, 48) if kind == 0 else Rect2(-16, -15, 64, 46) if kind == 1 else Rect2(-9, -27, 53, 32) if kind == 2 else Rect2(-2, -47, 34, 50) if kind == 3 else Rect2(-3, -28, 50, 32)
	KvTowns.net(kind)
	var bad := []
	var many := 0
	for i in int(low.size.x / 0.3):
		for j in int(low.size.y / 0.3):
			var p := low.position + Vector2(i, j) * 0.3
			if KvTowns._low[kind].any(func(q: Array) -> bool: return (q[0] as Rect2).grow(0.24).has_point(p)):
				continue
			if KvTowns._cell(p, kind).x < 0 or not KvTowns._step_to(p, KvTowns.net(kind).get_point_position(KvTowns._cell(p, kind)), kind):
				bad.append(p)
				continue
			many += 1
			if many % 40 == 0 and KvTowns.way(t, KvTowns._out(t, p), KvTowns._out(t, KvTowns.gates(kind)[0])).size() < 2:
				bad.append(p)
	assert_true(many > 6000, "%d places" % many)
	assert_true(bad.size() < 12, "%d places lead nowhere: %s" % [bad.size(), str(bad.slice(0, 12))])
	KvGroundPlan.wanted = true


## The plan's plain blocks lay over the houses' own walls once: black at night, and every wall drawn twice.
func test_no_plain_block_lies_over_a_street() -> void:
	await (Engine.get_main_loop() as SceneTree).process_frame
	var was := KvGroundPlan.wanted
	KvGroundPlan.wanted = true
	var lane := KvLane.new()
	lane.quarter = true
	lane.dressed = true
	lane.solid = false
	(Engine.get_main_loop() as SceneTree).root.add_child(lane)
	assert_true(lane.towns != null and lane.plan.wide != null, "the big island has its streets")
	var seen := 0
	for m: Node in lane.find_children("*", "MeshInstance3D", true, false):
		if m.has_meta("group"):
			seen += 1
			assert_true(not (str(m.get_meta("group")).begins_with("street ") and KvTowns.owns(str(m.get_meta("group")).trim_prefix("street "))), "%s is drawn by KvStreet alone" % m.get_meta("group"))
	assert_true(seen > 5, "other blocks are there")
	lane.free()
	KvGroundPlan.wanted = was



## The film's walker found them: outside stairs stand on bare ground, which is no block, and some floors begin a hand behind the last
## tread. There was no ramp in either place, and a player stood before an edge of 20 cm.
func test_every_stair_of_the_streets_can_be_walked_from_its_foot_to_its_floor() -> void:
	KvGroundPlan.wanted = true
	var ramps := KvRamps.of(KvLanePlan.make(true, "boat", "lies"))
	var n := 0
	for t: Dictionary in KvTowns.all():
		for house: String in KvTowns.KINDS[t.kind].houses.values():
			for s: Dictionary in KvStreet._plan(house).stairs:
				var mid: float = (s.c0 + s.c1) * 0.5
				var at: Callable = func(u: float, y: float) -> Vector3: return t.at * (KvStreet.at(house, mid, y, u) if s.axis == "d" else KvStreet.at(house, u, y, mid))
				var name_ := "%s, %s, stair %s" % [t.id, house, s.id]
				assert_true(_ramp(ramps, at.call(s.u - 0.15 * s.way, s.y0 + s.rise)), name_ + ": a ramp before its first step")
				var last: float = s.u + s.way * s.going * (s.steps - 1)
				assert_true(_ramp(ramps, at.call(last - 0.10 * s.way, s.y1)), name_ + ": a ramp up to its floor")
				n += 1
	assert_true(n >= 40, "%d stairs" % n)
	KvGroundPlan.wanted = true


## Is there a wedge over this point whose upper edge is this high?
func _ramp(ramps: Array[PackedVector3Array], p: Vector3) -> bool:
	for r in ramps:
		var b := AABB(r[0], Vector3.ZERO)
		for q in r:
			b = b.expand(q)
		if absf(b.end.y - p.y) < 0.02 and b.grow(0.02).has_point(Vector3(p.x, b.get_center().y, p.z)):
			return true
	return false
