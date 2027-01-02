extends "res://tests/test_case.gd"
## Computer players on the upper floors of the big island's streets (O-4, K-55).


func test_every_upper_room_has_a_way_up_and_down() -> void:
	for k: int in [1, 5]:
		_rooms_of(KvTowns.all()[k])


func _rooms_of(t: Dictionary) -> void:
	var street: Vector3 = t.at * Vector3(8.5, 0.0, 3.75)
	assert_eq(KvTownFloors.up(street), "", "the street is no upper floor")
	var all: Array = KvTownFloors.spots("crates").filter(func(w: Transform3D) -> bool: return t.rect.has_point(Vector2(w.origin.x, w.origin.z)))
	assert_true(all.size() > (8 if t.kind == 0 else 2), "%d places for crates upstairs" % all.size())
	for w: Transform3D in all:
		var to: Vector3 = w * Vector3(0, 0, 0.9)
		assert_true(KvTownFloors.up(to) != "", "it is upstairs")
		var b := KvTownFloors.between(street, to)
		assert_true(b.has("up") and b.up.size() > 2 and b.down.is_empty(), "a way up to %s" % to)
		assert_true(absf(b.up[0].y - street.y) < 0.4, "it begins in the street or a room beside it")
		for i in range(1, b.up.size()):
			var step: Vector3 = b.up[i] - b.up[i - 1]
			assert_true(absf(step.y) < 0.4 or Vector2(step.x, step.z).length() > absf(step.y) * 0.9, "no jump between floors")
		var back := KvTownFloors.between(to, street)
		assert_true(back.down.size() > 2 and absf(back.down[-1].y - street.y) < 0.4, "and down again")


func test_from_room_to_room_nobody_goes_down() -> void:
	var one := []
	for w: Transform3D in KvTownFloors.spots("crates"):
		if KvTownFloors.up(w.origin) == "T1M":
			one.append(w * Vector3(0, 0, 0.9))
	var b := KvTownFloors.between(one[0], one[1])
	assert_true(b.down.is_empty() and b.up.size() > 1)


func test_a_window_to_watch_from() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	for i in 20:
		var t: Dictionary = KvTowns.all()[i % 2 * 5]
		var w := KvTownFloors.window(t.at * Vector3(8.5, 0, 3.75), rng)
		assert_true(KvTownFloors.up(w[0]) != "", "it is upstairs")
		assert_true(absf(w[1].y) < 0.01 and absf(w[1].length() - 1.0) < 0.05, "and one looks level out of it")
	assert_eq(KvTownFloors.window(Vector3(50, 2, 0), rng), [], "there are none in the lane")


## Standing, sitting down or jumping, in every room, on every landing: nobody is pressed through a floor.
func test_no_place_lets_anybody_through() -> void:
	var lane := KvLane.new()
	lane.quarter = true
	lane.lamps = false
	add_child(lane)
	var w := KvWalker.new()
	add_child(w)
	w.set_physics_process(false)
	w.set_process(false)
	for i in 3:
		await (Engine.get_main_loop() as SceneTree).physics_frame
	var many := 0
	for h: String in ["merchant", "works", "chawl", "godown", "tram_shed", "cinema", "school"]:
		var kind := 0 if h in ["merchant", "works"] else 2 if h == "tram_shed" else 3 if h == "cinema" else 4 if h == "school" else 1
		var t: Dictionary = KvTowns.all()[[0, 5, 6, 7, 8][kind]]
		var all: Array = KvStreet.ways(h).points
		for k in range(0, all.size(), 2):
			if KvTownFloors.walled(all[k][0], kind):
				continue
			many += 1
			var at: Vector3 = t.at * (all[k][0] as Vector3)
			w.place(at + Vector3(0, 0.05, 0), 0.0)
			var low := INF
			for i in 24:
				var c := InputCommand.new()
				c.tick = i
				if (k / 2) % 2 == 0 and i in [3, 12]:
					c.buttons |= InputCommand.Flag.CROUCH
				elif (k / 2) % 2 == 1 and i in [3, 14]:
					c.buttons |= InputCommand.Flag.JUMP
				w.body.apply_command(c, 1.0 / 30.0)
				low = minf(low, w.body.global_position.y)
			assert_true(low > at.y - 0.45, "%s at %s: down to %.1f" % [h, all[k][0], low - at.y])
	assert_true(many > 480, "%d places" % many)
	w.queue_free()
	lane.queue_free()
