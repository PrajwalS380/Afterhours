extends "res://tests/test_case.gd"
## City life (SYS-W11): ambient traffic stays under its cap, keeps a gap, drives off the end, never collides and can't
## be driven.


func _traffic(cap: int) -> Traffic:
	var t := Traffic.new()
	t.lanes = [{"from": Vector3(-60, 0, 0), "to": Vector3(60, 0, 0)}, {"from": Vector3(60, 0, 4), "to": Vector3(-60, 0, 4)}]
	add_child(t)
	t.set_process(false)
	t.start(3, cap)
	return t


func test_cap_gap_and_leaving() -> void:
	var t := _traffic(4)
	var most := 0
	var closest := INF
	var left := 0
	var seen := {}
	for i in 30 * 60:
		t.step(1.0 / 30.0)
		most = maxi(most, t.cars.size())
		for c: Dictionary in t.cars:
			seen[c.vehicle] = true
			for o: Dictionary in t.cars:
				if o != c and o.lane == c.lane:
					closest = minf(closest, absf(float(o.t) - float(c.t)))
	left = seen.size() - t.cars.size()
	assert_true(most <= 4, "never more than the cap (%d)" % most)
	assert_true(most >= 2, "the road is used (%d)" % most)
	assert_true(closest > Traffic.GAP * 0.6, "keeps a gap (closest %.1f m)" % closest)
	assert_true(left >= 4, "cars drive off the end (%d)" % left)
	t.free()


func test_traffic_is_not_solid_or_drivable() -> void:
	var t := _traffic(2)
	for i in 30 * 8:
		t.step(1.0 / 30.0)
	assert_true(not t.cars.is_empty())
	for c: Dictionary in t.cars:
		var v: Vehicle = c.vehicle
		assert_eq(v.collision_layer, 0)
		assert_eq(v.free_seat(), -1, "nobody gets in")
		assert_true(not v.is_in_group(Vehicle.GROUP))
	t.free()
