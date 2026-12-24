extends "res://tests/test_case.gd"
## The last shelter as it looks (K-30): seen from every roof, doors with weight, three ways in, a yard without a hiding
## place, room for 25.

func _hall(lane: KvLane, places := 25) -> KvBoatHall:
	var h := KvBoatHall.new()
	h.setup(lane.plan, places)
	add_child(h)
	return h


func _lane() -> KvLane:
	var lane := KvLane.new()
	lane.lamps = false
	add_child(lane)
	return lane


func _end(a: Array) -> void:
	for n: Node in a:
		n.queue_free()
	await get_tree().process_frame


func _free_line(from: Vector3, to: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(from, to, 1)
	return get_viewport().world_3d.direct_space_state.intersect_ray(q).is_empty()


func test_the_lamps_are_seen_from_every_roof_and_the_whole_lane() -> void:
	var lane := _lane()
	var hall := _hall(lane)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var plan := lane.plan
	var low := []                                        # roofs beside a higher house: from there only the beam shows
	for h: Dictionary in plan.data.plots:                # somebody who stands anywhere up there finds a spot where most lamps show
		var side := -1.0 if h.side == "N" else 1.0
		var most := 0
		var beam := false
		for ix in 4:
			for iz in 4:
				var x := lerpf(h.x0 + 0.5, h.x1 - 0.5, ix / 3.0)
				var z := side * (KvLanePlan.HALF + lerpf(0.5, float(h.depth) - 0.5, iz / 3.0))
				var y := plan.roof_at(h.id, x, z)
				if y < 3.0:
					continue
				var n := 0
				for i in 25:
					n += 1 if _free_line(Vector3(x, y + 1.6, z), hall.lamp_at(i) + Vector3(0, 0, -0.15)) else 0
				most = maxi(most, n)
				for up: float in [2.0, 20.0, 45.0]:
					beam = beam or _free_line(Vector3(x, y + 1.6, z), hall.tip() + Vector3(0, up, 0))
		assert_true(beam, "the beam from the roof of %s" % h.id)
		if most < 20:
			low.append(h.id)
	assert_eq(low, ["N1", "N2", "N4", "S1"], "roofs with fewer than 20 of 25 lamps")
	for x in range(2, 84, 4):
		var best := 0
		for z: float in [-1.1, -0.4, 0.4, 1.1]:
			var n := 0
			for i in 25:
				n += 1 if _free_line(Vector3(x, plan.street(x) + 1.6, z), hall.lamp_at(i) + Vector3(0, 0, -0.15)) else 0
			best = maxi(best, n)
		assert_true(best >= 18, "in the lane at %d m one sees %d of 25" % [x, best])
	await _end([hall, lane])


func test_doors_take_three_seconds_and_hit() -> void:
	var lane := _lane()
	var hall := _hall(lane, 8)
	var hits := [0]
	hall.slammed.connect(func() -> void: hits[0] += 1)
	hall.set_process(false)
	hall.open(true)
	for i in 100:
		hall._process(1.0 / 30.0)
	assert_true(hall.shut < 0.001, "wide open after 3 s")
	hall.open(false)
	var half := -1.0
	var done := -1.0
	var back := 0.0
	for i in 160:
		hall._process(1.0 / 30.0)
		var s := (i + 1) / 30.0
		if half < 0.0 and hall.shut >= 0.5:
			half = s
		if done < 0.0 and hits[0] > 0:
			done = s
		if done > 0.0:
			back = maxf(back, 1.0 - hall.shut)
	assert_true(absf(done - 3.0) < 0.05, "the blow comes after 3 s")
	assert_eq(hits[0], 1)
	assert_true(half > 2.0, "slow first, then fast: half shut only after %.1f s" % half)
	assert_true(back > 0.008 and back < 0.04, "it springs back a little: %.3f" % back)
	assert_eq(hall.shut, 1.0)
	assert_true(hall._bar.position.y < hall.floor_ + 1.24, "the bar lies in its irons")
	await _end([hall, lane])


func test_three_ways_in_and_none_when_shut() -> void:
	var lane := _lane()
	var hall := _hall(lane, 8)
	var ways := [[hall.at(87, 1.0, -0.8), hall.at(87, 1.0, 4.0)], [hall.at(76.6, 1.0, 5.6), hall.at(80.5, 1.0, 5.6)], [hall.at(98.0, 1.2, 5.6), hall.at(93.4, 1.0, 5.6)]]
	for i in 3:
		await get_tree().physics_frame
	for w: Array in ways:
		assert_false(_free_line(w[0], w[1]), "shut")
	hall.set_process(false)
	hall.open(true)
	for i in 100:
		hall._process(1.0 / 30.0)
	for i in 3:
		await get_tree().physics_frame
	for w: Array in ways:
		assert_true(_free_line(w[0], w[1]), "open")
	await _end([hall, lane])


func test_room_for_25_and_nobody_sits_in_a_thing() -> void:
	var lane := _lane()
	var hall := _hall(lane)
	for i in 3:
		await get_tree().physics_frame
	var ball := SphereShape3D.new()
	ball.radius = 0.24
	for i in 25:
		var a := KvBoatHall.seat(i)
		for j in i:
			assert_true(a.distance_to(KvBoatHall.seat(j)) > 0.9, "%d and %d sit apart: %.2f m" % [i, j, a.distance_to(KvBoatHall.seat(j))])
		var q := PhysicsShapeQueryParameters3D.new()
		q.shape = ball
		q.transform.origin = hall.at(a.x, 0.5, a.y)
		assert_true(get_viewport().world_3d.direct_space_state.intersect_shape(q, 1).is_empty(), "place %d is free" % i)
	hall.light_up(25)
	for i in 60:
		hall._process(0.1)
	assert_true(hall.lit.min() > 0.99)
	hall.light_up(24)
	for i in 60:
		hall._process(0.1)
	assert_true(hall.lit[24] < 0.01 and hall.lit[23] > 0.99, "a place that was given back goes out")
	await _end([hall, lane])


## From the door and the lane before it a crouching body (0.95 m) shows anywhere in the yard.
func test_the_yard_hides_nobody() -> void:
	var lane := _lane()
	for i in 3:
		await get_tree().physics_frame
	var plan := lane.plan
	var eyes := [Vector3(99.6, 0, 0.0), Vector3(96.6, 0, 7.2), Vector3(102.0, 0, 3.0)]
	for ix in 12:
		for iz in 12:
			var p := Vector3(lerpf(96.4, 102.6, ix / 11.0), 0, lerpf(2.2, 9.2, iz / 11.0))
			p.y = plan.street(p.x)
			var q := PhysicsPointQueryParameters3D.new()
			q.position = p + Vector3(0, 0.6, 0)
			if not get_viewport().world_3d.direct_space_state.intersect_point(q).is_empty():
				continue                                     # inside a cart
			var seen := false
			for e: Vector3 in eyes:
				var eye := Vector3(e.x, plan.street(e.x) + 1.6, e.z)
				seen = seen or _free_line(eye, p + Vector3(0, 0.75, 0))
			assert_true(seen, "somebody crouching at %.1f, %.1f is seen" % [p.x, p.z])
	await _end([lane])
