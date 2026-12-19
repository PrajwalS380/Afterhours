extends "res://tests/test_case.gd"
## SYS-W11 stations (D-1185): the train calls at Sodium Bay on the shared timetable, you board only while its
## doors are open, and the ride is a short scene that brings you back to the Night Market.

const LINE := Vector2(-150.0, 150.0)


func _t1() -> float:
	var tb := Train.SPEED / Train.BRAKE
	return (0.0 + Train.LENGTH * 0.5 - LINE.x - Train.SPEED * tb * 0.5) / Train.SPEED + tb   # stops, pass 0


func test_train_stops_with_its_middle_at_the_platform() -> void:
	var stop := _t1()
	var p := Train.stopping(stop + 5.0, LINE, 0.0)
	assert_true(p.at_station)
	assert_near(float(p.head_x) - Train.LENGTH * 0.5, 0.0, 0.01)
	assert_eq(float(p.speed), 0.0)
	assert_true(p.doors_open)
	assert_false(Train.stopping(stop + 0.5, LINE, 0.0).doors_open, "doors open a moment after stopping")
	assert_false(Train.stopping(stop + Train.DWELL - 0.5, LINE, 0.0).doors_open, "and close before it leaves")
	var before := Train.stopping(stop - 3.0, LINE, 0.0)
	assert_between(float(before.speed), 0.1, Train.SPEED - 0.1)   # braking in
	assert_false(before.at_station)
	var away := Train.stopping(stop + Train.DWELL + 6.0, LINE, 0.0)
	assert_true(float(away.head_x) > 60.0, "pulled away east")
	# The way back stops at the same place, heading west.
	var back_stop := Train.PERIOD + _t1()
	var b := Train.stopping(back_stop + 5.0, LINE, 0.0)
	assert_eq(int(b.dir), -1)
	assert_near(float(b.head_x) + Train.LENGTH * 0.5, 0.0, 0.01)
	# Never moves backwards, and the position is continuous (no jumps).
	var last := -INF
	var s := 0.0
	while s < Train.PERIOD - 1.0:
		var q := Train.stopping(s, LINE, 0.0)
		if q.is_empty():
			break
		assert_true(float(q.head_x) >= last - 0.001 and float(q.head_x) - last < 2.0 or last == -INF)
		last = float(q.head_x)
		s += 0.1


func test_next_doors_in() -> void:
	var opens := _t1() + Train.DOOR_MARGIN
	assert_near(Train.next_doors_in(0.0, LINE, 0.0), opens, 0.01)
	assert_eq(Train.next_doors_in(opens + 3.0, LINE, 0.0), 0.0)
	var after := opens + Train.DWELL
	assert_near(Train.next_doors_in(after, LINE, 0.0), Train.PERIOD + _t1() + Train.DOOR_MARGIN - after, 0.01)


func test_ride_plan() -> void:
	var stops := TrainRide.stop_dists()
	assert_eq(stops.size(), 2)
	var end := TrainRide.at(TrainRide.total_s())
	assert_eq(str(end.phase), "open")
	assert_near(float(end.dist), float(stops[1]), 0.05)
	assert_eq(float(end.speed), 0.0)
	var dwell_s := 2.5 + 8.0 + 9.0 + 8.0 + 1.0
	var d := TrainRide.at(dwell_s)
	assert_eq(str(d.phase), "dwell")
	assert_near(float(d.dist), float(stops[0]), 0.05)
	assert_eq(float(TrainRide.at(14.0).speed), TrainRide.TOP)


func test_ride_scene_skips_and_lets_you_off() -> void:
	var r := TrainRide.new()
	add_child(r)
	await get_tree().process_frame
	assert_eq(r._board.text, "LINE 1 · NEXT: HARBOUR ROAD")
	assert_false(r._get_off.visible, "no getting off between stations")
	r.skip()
	await get_tree().process_frame
	assert_true(r._get_off.visible)
	assert_eq(r._caption.text, "Sodium Bay, for the Night Market. Doors open.")
	var got := [false]
	r.finished.connect(func() -> void: got[0] = true)
	r.get_off()
	assert_true(got[0])
	r.free()


func test_hub_station_card_and_boarding() -> void:
	var s := HubScene.new()
	s.auto_connect = false
	s.leave_to = ""
	s.send_every = 0.0
	s.send_event = func(_ev: Dictionary) -> void: pass
	s.send_packet = func(_peer: int, _data: PackedByteArray) -> void: pass
	var now := [0.0]
	s.station_clock = func() -> float: return now[0]
	add_child(s)
	await get_tree().process_frame
	s.player.global_position = Vector3(0, 0, 10)
	s.update_station()
	assert_false(s._station_card.visible, "only near the north arch")
	s.player.global_position = Vector3(0, 0, -22)
	s.update_station()
	assert_true(s._station_card.visible)
	assert_true(s._station_btn.disabled, "no train yet")
	assert_true(s._station_text.text.begins_with("Sodium Bay · next train in 0:"))
	s.board_train()
	assert_eq(s.ride, null, "can't board without a train")
	now[0] = _t1() + 6.0
	s.update_station()
	assert_false(s._station_btn.disabled)
	s.board_train()
	assert_true(s.ride != null and s.ride.is_inside_tree())
	assert_false(s.touch.visible)
	s.ride.skip()
	s.ride.get_off()
	assert_eq(s.ride, null)
	assert_true(s.touch.visible)
	assert_true(s.player.global_position.z < -20.0, "back under the north arch")
	s.free()
