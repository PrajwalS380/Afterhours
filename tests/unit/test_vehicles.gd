extends "res://tests/test_case.gd"
## Vehicles (SYS-W12): the deterministic drive model (AC2), wet grip and handbrake slides, hits and wrecks, getting
## in and out through PlayerBody.apply_command (T-19), passengers can't drive, an empty vehicle rolls to a stop,
## water throws everyone out, and the five fictional models load (AC5).

const PlayerScene := preload("res://game/actors/player.tscn")
const DT := 1.0 / 30.0
const MODELS := ["pikoo", "saranga", "dabba", "tez", "tuk"]

var _world: Node3D


func _make_world() -> void:
	if _world:
		_world.free()
	_world = Node3D.new()
	add_child(_world)
	_add_box(Vector3(0, -0.5, 0), Vector3(800, 1, 800))


func _add_box(pos: Vector3, size: Vector3) -> void:
	var sb := StaticBody3D.new()
	sb.position = pos
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	cs.shape = box
	sb.add_child(cs)
	_world.add_child(sb)


func _vehicle(id: String, at: Vector3, manual := true) -> Vehicle:
	var v := Vehicle.create(load("res://game/data/vehicles/%s.tres" % id), false)
	v.position = at
	_world.add_child(v)
	v.set_physics_process(not manual)
	return v


func _cmd(move: Vector2, buttons := 0, action := 0) -> InputCommand:
	var c := InputCommand.new()
	c.move = move
	c.buttons = buttons
	c.action = action
	return c


func _drive(v: Vehicle, cmd: InputCommand, ticks: int) -> void:
	for i in ticks:
		v.drive(cmd, DT)
		await get_tree().physics_frame


func _body(at: Vector3) -> PlayerBody:
	var b: PlayerBody = PlayerScene.instantiate()
	b.position = at                 # placed before it joins the world, so it never overlaps a vehicle
	_world.add_child(b)
	return b


func _apply(b: PlayerBody, cmd: InputCommand, ticks := 1) -> void:
	for i in ticks:
		b.apply_command(cmd, DT)
		await get_tree().physics_frame


func test_models_load_with_fictional_names() -> void:
	for id: String in MODELS:
		var d: VehicleData = load("res://game/data/vehicles/%s.tres" % id)
		assert_true(d != null, id)
		assert_eq(d.id, id)
		assert_true(d.seats.size() >= 2, id + " has a driver and a passenger")
		assert_true(d.body_profile.size() >= 3, id + " has a shape")
		assert_true(Geometry2D.triangulate_polygon(d.body_profile).size() > 0, id + " profile is a simple polygon")
	assert_eq((load("res://game/data/vehicles/tez.tres") as VehicleData).kind, "bike")


func test_same_commands_same_path() -> void:
	_make_world()
	var a := _vehicle("saranga", Vector3(-100, 0.05, 0))
	var b := _vehicle("saranga", Vector3(100, 0.05, 0))
	var script := [[Vector2(0, 1), 0, 60], [Vector2(0.8, 1), 0, 30], [Vector2(-1, 0.6), InputCommand.Flag.JUMP, 15],
			[Vector2(0, -1), 0, 20]]
	for step: Array in script:
		for i in int(step[2]):
			a.drive(_cmd(step[0], step[1]), DT)
			b.drive(_cmd(step[0], step[1]), DT)
			await get_tree().physics_frame
	var pa := a.global_position - Vector3(-100, 0, 0)
	var pb := b.global_position - Vector3(100, 0, 0)
	assert_true(pa.distance_to(pb) < 0.001, "same path: %s vs %s" % [pa, pb])
	assert_eq(a.rotation.y, b.rotation.y)
	assert_eq(a.speed, b.speed)


func test_accelerates_to_its_top_speed_and_reverses_slowly() -> void:
	_make_world()
	var v := _vehicle("tuk", Vector3(0, 0.05, 300))
	await _drive(v, _cmd(Vector2(0, 1)), 30 * 20)
	assert_true(v.speed > v.data.max_speed * 0.9 and v.speed <= v.data.max_speed + 0.01, "near top: %.1f" % v.speed)
	assert_true(v.global_position.z < 200.0, "drives forward (−z): %.0f" % v.global_position.z)
	await _drive(v, _cmd(Vector2(0, -1)), 30 * 6)
	assert_true(v.speed < 0.0 and v.speed >= -v.data.reverse_speed, "brakes, then reverses: %.1f" % v.speed)


func test_wet_corner_slides_and_handbrake_turns_tighter() -> void:
	_make_world()
	var grip := _vehicle("saranga", Vector3(-150, 0.05, 0))
	var hand := _vehicle("saranga", Vector3(150, 0.05, 0))
	grip.speed = 25.0
	hand.speed = 25.0
	for i in 20:
		grip.drive(_cmd(Vector2(1, 0.5)), DT)
		hand.drive(_cmd(Vector2(1, 0.5), InputCommand.Flag.JUMP), DT)
		await get_tree().physics_frame
	assert_true(absf(grip.slip) > 0.1, "full lock at speed on a wet road slides: %.2f" % grip.slip)
	assert_true(grip.rotation.y < 0.0, "turns right")
	assert_true(hand.rotation.y < grip.rotation.y, "the handbrake swings the nose round further")


func test_hitting_a_wall_costs_speed_and_health() -> void:
	_make_world()
	_add_box(Vector3(0, 1.5, -40), Vector3(20, 3, 1))
	var v := _vehicle("pikoo", Vector3(0, 0.05, 0))
	v.speed = 20.0
	await _drive(v, _cmd(Vector2(0, 1)), 60)
	assert_true(v.global_position.z > -40.0, "stopped at the wall")
	assert_true(absf(v.speed) < 3.0, "speed gone: %.1f" % v.speed)
	assert_true(v.health < v.data.health, "damaged")
	v.health = 0.0
	v.speed = 0.0
	await _drive(v, _cmd(Vector2(0, 1)), 30)
	assert_eq(v.speed, 0.0, "a wreck won't drive")


func test_get_in_drive_and_get_out() -> void:
	_make_world()
	var v := _vehicle("saranga", Vector3(0, 0.05, 0), false)
	var b := _body(Vector3(2.3, 0.1, 0))
	await get_tree().physics_frame
	await _apply(b, _cmd(Vector2.ZERO, 0, InputCommand.Action.VEHICLE))
	assert_eq(b.vehicle, v, "in")
	assert_eq(b.vehicle_seat, 0, "driving")
	assert_eq(b.collision_layer, 0, "nothing bumps into me inside")
	var start := v.global_position
	await _apply(b, _cmd(Vector2(0, 1)), 60)
	assert_true(v.global_position.distance_to(start) > 5.0, "my commands drive it")
	assert_true(b.global_position.distance_to(v.seat_transform(0).origin) < 0.01, "I ride along")
	await _apply(b, _cmd(Vector2.ZERO, InputCommand.Flag.JUMP), 90)
	await _apply(b, _cmd(Vector2.ZERO, 0, InputCommand.Action.VEHICLE))
	assert_true(b.vehicle == null, "out")
	assert_true(b.collision_layer != 0, "solid again")
	assert_true(b.global_position.distance_to(v.global_position) < 3.5, "beside it")
	assert_true(v.occupants[0] == null, "seat free")


func test_passenger_cannot_drive() -> void:
	_make_world()
	var v := _vehicle("saranga", Vector3(0, 0.05, 0), false)
	var driver := _body(Vector3(2.3, 0.1, 0))
	var rider := _body(Vector3(-2.3, 0.1, 0))
	await get_tree().physics_frame
	await _apply(driver, _cmd(Vector2.ZERO, 0, InputCommand.Action.VEHICLE))
	await _apply(rider, _cmd(Vector2.ZERO, 0, InputCommand.Action.VEHICLE))
	assert_eq(rider.vehicle_seat, 1, "the next seat")
	var start := v.global_position
	await _apply(rider, _cmd(Vector2(0, 1)), 30)
	assert_true(v.global_position.distance_to(start) < 0.2, "a passenger's stick does nothing")


func test_an_empty_vehicle_rolls_to_a_stop() -> void:
	_make_world()
	var v := _vehicle("dabba", Vector3(0, 0.05, 0), false)
	v.speed = 15.0
	for i in 120:
		await get_tree().physics_frame
	assert_eq(v.speed, 0.0, "the driver left: it brakes to a stop")


func test_water_throws_everyone_out() -> void:
	_make_world()
	var v := _vehicle("pikoo", Vector3(0, 0.05, 0), false)
	var b := _body(Vector3(2.0, 0.1, 0))
	await get_tree().physics_frame
	await _apply(b, _cmd(Vector2.ZERO, 0, InputCommand.Action.VEHICLE))
	assert_eq(b.vehicle, v)
	v.global_position.y = -3.0
	await get_tree().physics_frame
	await get_tree().physics_frame
	assert_true(v.lost, "lost to the water")
	assert_true(b.vehicle == null, "out")
	assert_eq(v.free_seat(), -1, "nobody gets back in")


func test_dying_inside_leaves_the_seat() -> void:
	_make_world()
	var v := _vehicle("tez", Vector3(0, 0.05, 0), false)
	var b := _body(Vector3(1.4, 0.1, 0))
	await get_tree().physics_frame
	await _apply(b, _cmd(Vector2.ZERO, 0, InputCommand.Action.VEHICLE))
	assert_eq(b.vehicle, v, "on the bike")
	b._die(null)
	assert_true(v.occupants[0] == null, "seat freed")
	assert_true(b.vehicle == null)


func test_snapshot_carries_vehicles() -> void:
	_make_world()
	var v := _vehicle("saranga", Vector3(10, 0.05, 20))
	var b := _body(Vector3(12.3, 0.1, 20))
	await get_tree().physics_frame
	await _apply(b, _cmd(Vector2.ZERO, 0, InputCommand.Action.VEHICLE))
	v.speed = 12.5
	v.slip = -0.75
	var data := NetProtocol.encode_snapshot(5, 4, [b], 0, [], null, PackedByteArray(), [], [v])
	var snap := NetProtocol.decode_snapshot(data)
	assert_eq(snap.vehicles.size(), 1)
	var st: Array = snap.vehicles[0].state
	assert_true((st[0] as Vector3).distance_to(v.global_position) < 0.001, "position")
	assert_eq(st[2], 12.5)
	assert_eq(st[3], -0.75)
	assert_eq(snap.vehicles[0].seats[0], 0, "body 0 drives")
	assert_eq(snap.vehicles[0].seats[1], -1)
	var plain := NetProtocol.decode_snapshot(NetProtocol.encode_snapshot(5, 4, [b], 0, [], null))
	assert_eq(plain.vehicles.size(), 0, "maps without vehicles send nothing extra")


func test_rewind_and_replay_gives_the_same_path() -> void:
	# The driver's phone rewinds to the server's state and replays its commands (prediction, AC2).
	_make_world()
	var v := _vehicle("pikoo", Vector3(0, 0.05, 0))
	await _drive(v, _cmd(Vector2(0, 1)), 20)
	var saved := v.get_state()
	var cmds := []
	for i in 40:
		cmds.append(_cmd(Vector2(sin(i * 0.2), 1.0), InputCommand.Flag.JUMP if i > 30 else 0))
	for c in cmds:
		await _drive(v, c, 1)
	var first := v.get_state()
	v.set_state(saved)
	for c in cmds:
		await _drive(v, c, 1)
	assert_true((v.get_state()[0] as Vector3).distance_to(first[0]) < 0.01, "replay lands where it did")
	assert_true(absf(float(v.get_state()[1]) - float(first[1])) < 0.001, "same heading")


func test_shooting_arcs() -> void:
	_make_world()
	var car := _vehicle("saranga", Vector3(0, 0.05, 0))      # facing −z; seat 0 right (driver), 1 left, 2 rear left
	var bike := _vehicle("tez", Vector3(50, 0.05, 0))
	await get_tree().physics_frame
	var left := PI * 0.5                                     # yaw looking −x
	var right := -PI * 0.5
	assert_true(not car.can_shoot_from(0, right), "the driver never shoots")
	assert_true(car.can_shoot_from(1, left), "left passenger out of the left window")
	assert_true(not car.can_shoot_from(1, right), "not across the car")
	assert_true(not car.can_shoot_from(1, 0.0), "not through the windscreen")
	assert_true(car.can_shoot_from(2, left), "rear left too")
	assert_true(bike.can_shoot_from(1, PI), "pillion: backwards")
	assert_true(bike.can_shoot_from(1, right), "pillion: sideways")
	assert_true(not bike.can_shoot_from(1, 0.0), "not through the rider")


func test_only_passengers_in_their_arc_fire() -> void:
	_make_world()
	var v := _vehicle("saranga", Vector3(0, 0.05, 0), false)
	var driver := _body(Vector3(2.3, 0.1, 0))
	var rider := _body(Vector3(-2.3, 0.1, 0))
	for b: PlayerBody in [driver, rider]:
		b.give_weapon(load("res://game/data/weapons/vesper9.tres"))
	await get_tree().physics_frame
	await _apply(driver, _cmd(Vector2.ZERO, 0, InputCommand.Action.VEHICLE))
	await _apply(rider, _cmd(Vector2.ZERO, 0, InputCommand.Action.VEHICLE))
	var fire := _cmd(Vector2.ZERO, InputCommand.Flag.FIRE)
	fire.yaw = PI * 0.5
	var full := driver.current_weapon().ammo
	await _apply(driver, fire, 15)
	assert_eq(driver.current_weapon().ammo, full, "the driver's hands are on the wheel")
	var forward := _cmd(Vector2.ZERO, InputCommand.Flag.FIRE)
	await _apply(rider, forward, 15)
	assert_eq(rider.current_weapon().ammo, full, "no shooting through the windscreen")
	await _apply(rider, fire, 15)
	assert_true(rider.current_weapon().ammo < full, "out of the window")
	assert_true(absf(rider.rotation.y - PI * 0.5) < 0.01, "turned to aim")


func test_glass_does_not_stop_bullets() -> void:
	_make_world()
	var v := _vehicle("saranga", Vector3(0, 0.05, 0))
	await get_tree().physics_frame
	var shape := v.get_child(0) as CollisionShape3D
	var top := shape.position.y + (shape.shape as BoxShape3D).size.y * 0.5
	assert_true(absf(top - v.belt()) < 0.001, "the solid part ends at the window line")
	assert_true(v.seat_transform(1).origin.y + PlayerBody.VEHICLE_EYE > top, "a passenger's head is above it")


func test_touch_buttons_drive() -> void:
	_make_world()
	var v := _vehicle("saranga", Vector3(0, 0.05, 0), false)
	var b := _body(Vector3(2.3, 0.1, 0))
	var touch := TouchControls.new()
	_world.add_child(touch)
	var input := LocalInput.new()
	input.body = b
	input.touch = touch
	input.drive = false
	_world.add_child(input)
	await get_tree().physics_frame
	await _apply(b, _cmd(Vector2.ZERO, 0, InputCommand.Action.VEHICLE))
	await get_tree().physics_frame
	assert_true(touch.hidden_buttons.has("fire"), "the driver's fire button goes")
	assert_true(touch.hidden_buttons.has("crouch"))
	assert_eq(touch.layout["jump"][2], UiKit.t("HANDBRAKE"))
	assert_eq(input.vehicle_context(), "out")
	await _apply(b, _cmd(Vector2.ZERO, 0, InputCommand.Action.VEHICLE))
	await get_tree().physics_frame
	assert_true(not touch.hidden_buttons.has("fire"), "back on foot")
	assert_eq(touch.layout["jump"][2], "JUMP")


func test_bullets_wear_a_vehicle_down() -> void:
	_make_world()
	var v := _vehicle("tez", Vector3(0, 0.05, 0))
	var shooter := _body(Vector3(0, 0.1, 12))
	await get_tree().physics_frame
	var gun: WeaponData = load("res://game/data/weapons/kestrel_ar.tres")
	var shots := 0
	while v.health > 0.0 and shots < 200:
		shooter.resolve_bullet({"hit": true, "position": v.global_position, "distance": 12.0, "collider": v, "zone": ""}, gun)
		shots += 1
	assert_true(shots > 5 and shots < 200, "a bike takes %d rounds" % shots)
	v.speed = 0.0
	await _drive(v, _cmd(Vector2(0, 1)), 20)
	assert_eq(v.speed, 0.0, "a shot-up bike won't start")
	var puppet := _body(Vector3(5, 0.1, 12))
	puppet.authority = false
	var v2 := _vehicle("pikoo", Vector3(30, 0.05, 0))
	await get_tree().physics_frame
	puppet.resolve_bullet({"hit": true, "position": v2.global_position, "distance": 12.0, "collider": v2, "zone": ""}, gun)
	assert_eq(v2.health, v2.data.health, "only the server's bodies do damage")
