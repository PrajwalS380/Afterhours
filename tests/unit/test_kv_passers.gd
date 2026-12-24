extends "res://tests/test_case.gd"
## K-26: strangers in the lane. The long nights are in tests/integration/kv_passers_sim.tscn (--minutes 40).

const Sim := preload("res://tests/integration/kv_passers_sim.gd")


func test_a_part_of_the_night_goes_right() -> void:
	for from: float in [0.0, 8.0]:
		var r := Sim.run(1, 3.0, from)
		assert_eq(r.wrong, {}, "nobody comes in sight, jumps, or walks through walls, people or you: %s" % [r.said])
		assert_true(r.least >= 5, "never empty: %d" % r.least)
		assert_between(r.mean, 10.0, 15.0, "strangers at once")


func test_the_same_seed_is_the_same_night() -> void:
	var a := Sim.run(4, 1.0, 6.0)
	assert_eq(Sim.run(4, 1.0, 6.0).track, a.track, "same seed")
	assert_true(Sim.run(5, 1.0, 6.0).track != a.track, "another seed is another night")


func test_no_twins_and_no_children() -> void:
	var seen := {}
	for p: Dictionary in KvPasserLook.ALL:
		var as_text := str([p.body, p.load, p.get("on", ""), p.get("coat", ""), p.shirt])
		assert_false(seen.has(as_text), "%s has a twin" % p.id)
		seen[as_text] = true
	assert_between(KvPasserLook.ALL.size(), 12, 15, "different people")


func _crowd() -> KvPassers:
	var lane := KvLane.new()
	lane.solid = false
	lane.lamps = false
	add_child(lane)
	var c := KvPassers.new()
	c.setup(lane)
	add_child(c)
	c.on = true
	return c


func test_few_drawings_and_few_real_bodies() -> void:
	var c := _crowd()
	var x := 20.0
	var y := c.lane.plan.street(x)
	var most := 0
	for i in 600:
		c.update(1.0 / 30.0, 8.0 + i / 1800.0, Vector3(x, y + 1.6, 0), Vector3(x, y, 0))
		most = maxi(most, c.people.filter(func(o: KvPassers.One) -> bool: return o.body != null).size())
	assert_true(c.figures.find_children("*", "GeometryInstance3D", true, false).size() <= 3, "at most 3 drawings for all")
	assert_true(most <= c.most, "%d real bodies" % most)
	assert_true(most > 0, "who comes near is a real person")
	c.lane.free()
	c.free()


func test_at_317_all_stand_and_then_go_on() -> void:
	var c := _crowd()
	var eye := Vector3(20, c.lane.plan.street(20.0) + 1.6, 0)
	var you := eye + Vector3.DOWN * 1.6
	for i in 30:
		c.update(1.0 / 30.0, 27.0, eye, you)
	for i in 20:
		c.update(1.0 / 30.0, 27.0, eye, you, true)
	var was := c.people.map(func(o: KvPassers.One) -> Array: return [KvPassers.spot_of(o), o.yaw, o.walked, o.out])
	for i in 90:
		c.update(1.0 / 30.0, 27.0, eye, you, true)
	assert_eq(c.people.map(func(o: KvPassers.One) -> Array: return [KvPassers.spot_of(o), o.yaw, o.walked, o.out]), was, "nobody moves a finger")
	for i in 60:
		c.update(1.0 / 30.0, 27.0 + i / 1800.0, eye, you)
	assert_true(c.people.map(func(o: KvPassers.One) -> Array: return [KvPassers.spot_of(o), o.yaw, o.walked, o.out]) != was, "and then they go on")
	c.lane.free()
	c.free()


func test_heads_go_up_when_it_thunders() -> void:
	var c := _crowd()
	var eye := Vector3(20, c.lane.plan.street(20.0) + 1.6, 0)
	for i in 30:
		c.update(1.0 / 30.0, 8.0, eye, eye)
	c.thunder(1.0)
	for i in 60:
		c.update(1.0 / 30.0, 8.0, eye, eye)
	assert_eq(c.people.filter(func(o: KvPassers.One) -> bool: return o.up > 0.0).size(), 0, "not before you hear it: 3 s for a kilometre")
	for i in 60:
		c.update(1.0 / 30.0, 8.0, eye, eye)
	assert_true(c.people.filter(func(o: KvPassers.One) -> bool: return o.up > 0.5).size() >= 5, "most look up")
	c.lane.free()
	c.free()
