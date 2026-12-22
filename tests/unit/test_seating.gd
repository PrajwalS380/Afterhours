extends "res://tests/test_case.gd"
## D-1606: people sit in vehicles properly: hips on the seat, feet down, hands on the wheel, bars or tiller.

const KINDS := ["saranga", "pikoo", "dabba", "garuda", "tez", "tuk", "bijli", "doonga"]


func _look(id: String) -> VehicleLook:
	var d: VehicleData = load("res://game/data/vehicles/%s.tres" % id)
	var look: VehicleLook = BoatLook.build(d) if d.kind == "boat" else VehicleLook.build(d)
	add_child(look)
	return look


func test_every_seat_can_be_sat_in() -> void:
	for id: String in KINDS:
		var look := _look(id)
		var v := Vehicle.create(look.data, false)
		if look is BoatLook:
			(look as BoatLook)._motor.rotation = (look as BoatLook).motor_pose(0.0, 0.0)     # lowered: somebody is driving
		for seat in look.data.seats.size():
			var s := look.seating(seat, v)
			var hips: Vector3 = s.hips
			for i in 2:
				var side := -1.0 if i == 0 else 1.0
				var knee_room := hips.distance_to(s.feet[i])
				assert_true(knee_room > 0.3 and knee_room < 0.85, "%s seat %d: the feet are within a leg's reach (%.2f)" % [id, seat, knee_room])
				var shoulder := hips + Basis(Vector3.RIGHT, float(s.recline)) * Vector3(side * 0.2, 0.52, 0)
				assert_true(shoulder.distance_to(s.hands[i]) < 0.66, "%s seat %d: the hands are within an arm's reach (%.2f)" % [id, seat, shoulder.distance_to(s.hands[i])])
			assert_true(s.grip > 0.5 or seat > 0, "%s: whoever drives holds on" % id)
		v.free()
		look.free()


func test_nobody_sits_through_the_roof() -> void:
	for id: String in ["saranga", "pikoo", "dabba", "garuda"]:
		var look := _look(id) as CarLook
		var v := Vehicle.create(look.data, false)
		for seat in look.data.seats.size():
			var hips: Vector3 = look.seating(seat, v).hips
			assert_true(hips.y + 0.86 < look._roof_at(hips.z), "%s seat %d: headroom" % [id, seat])
		v.free()
		look.free()


func test_hands_follow_the_wheel() -> void:
	var look := _look("saranga")
	var v := Vehicle.create(look.data, false)
	var straight: Vector3 = look.seating(0, v).hands[1]
	v.steer = 0.15                                      # turning left: the right hand goes up
	assert_true(look.seating(0, v).hands[1].y > straight.y + 0.03, "the right hand rises as the wheel turns left")
	v.free()
	look.free()


func test_the_palms_reach_what_they_hold() -> void:
	var look := _look("tez")
	var v := Vehicle.create(look.data, false)
	var s := look.seating(0, v)
	var h := StandInHuman.new()
	add_child(h)
	h.driven = true
	h.pose = StandInHuman.Pose.SIT
	h.seating = s
	for i in 60:
		h._pose(0.1)
	for i in 2:
		var side := "l" if i == 0 else "r"
		var palm := (s.hips as Vector3) + Basis(Vector3.RIGHT, float(s.recline)) * h.palm(side)
		assert_true(palm.distance_to(s.hands[i]) < 0.06, "%s hand on its grip (%.3f m off)" % [side, palm.distance_to(s.hands[i])])
	assert_true(h._cur.grip_l > 0.9, "fingers closed")
	h.free()
	v.free()
	look.free()


func test_people_move_with_the_vehicle_and_get_up_again() -> void:      # D-1608
	var look := _look("tez")
	var v := Vehicle.create(look.data, false)
	var h := StandInHuman.new()
	add_child(h)
	look.global_position = Vector3(5, 0, -40)
	look.reset_physics_interpolation()
	look.seat_person(h, 0, v)
	assert_true(h.global_position.distance_to(look.global_position) < 1.0, "on the bike wherever it is")
	assert_eq(h.pose, StandInHuman.Pose.SIT)
	VehicleLook.unseat(h)
	assert_true(h.seating.is_empty() and not h.top_level and h.position == Vector3.ZERO, "and back on their feet afterwards")
	h.free()
	v.free()
	look.free()


func test_city_drivers_are_shared_out() -> void:                          # D-1608
	var t := Traffic.new()
	add_child(t)
	t.set_process(false)
	t._hire(3)
	assert_eq(t.drivers.size(), 3)
	for d in t.drivers:
		assert_false(d.visible, "drivers wait out of sight until they have a vehicle")
	t._hire(2)
	assert_eq(t.drivers.size(), 2, "starting again replaces them")
	t.queue_free()
