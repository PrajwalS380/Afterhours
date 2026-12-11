extends "res://tests/test_case.gd"
## Boats (SYS-D3, D-1170): one deterministic wave function (AC1), the water drive model through the same vehicle
## path (T-19), out only onto something solid, sinking at 0 health with everyone put ashore (AC4).

const PlayerScene := preload("res://game/actors/player.tscn")
const DT := 1.0 / 30.0
var _world: Node3D


func _fresh() -> void:
	if _world:
		_world.free()
	_world = Node3D.new()
	add_child(_world)


func _box(pos: Vector3, size: Vector3) -> void:
	var sb := StaticBody3D.new()
	sb.position = pos
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = size
	cs.shape = b
	sb.add_child(cs)
	_world.add_child(sb)


func _boat(id: String, at: Vector3) -> Vehicle:
	var v := Vehicle.create(load("res://game/data/vehicles/%s.tres" % id), false)
	v.position = Vector3(at.x, Waves.SEA_Y - v.data.draft, at.z)
	_world.add_child(v)
	v.set_physics_process(false)
	return v


func _cmd(move: Vector2) -> InputCommand:
	var c := InputCommand.new()
	c.move = move
	return c


func test_waves_are_the_same_everywhere() -> void:
	var a := Waves.height(12.5, 280.0, 101.25)
	assert_eq(a, Waves.height(12.5, 280.0, 101.25), "same place, same moment, same height (AC1)")
	assert_true(absf(a) <= Waves.max_height() + 0.0001)
	var moved := false
	for i in 10:
		if absf(Waves.height(12.5, 280.0, 101.25 + i * 0.4) - a) > 0.01:
			moved = true
	assert_true(moved, "the sea moves")


func test_boats_load() -> void:
	for id in ["doonga", "bijli"]:
		var d: VehicleData = load("res://game/data/vehicles/%s.tres" % id)
		assert_eq(d.kind, "boat", id)
		assert_true(d.draft > 0.0 and d.seats.size() >= 3, id)


func test_boat_runs_on_the_water() -> void:
	_fresh()
	var v := _boat("bijli", Vector3(0, 0, 0))
	await get_tree().physics_frame
	for i in 30 * 20:
		v.drive(_cmd(Vector2(0, 1)), DT)
	assert_true(v.speed > v.data.max_speed * 0.7, "near top speed: %.1f" % v.speed)
	assert_true(v.speed < v.data.max_speed)
	assert_true(is_equal_approx(v.global_position.y, Waves.SEA_Y - v.data.draft), "rides the surface")
	assert_false(v.lost, "a boat is never 'in the water' (DROWN_Y)")
	v._physics_process(DT)
	assert_false(v.lost)
	for i in 30 * 8:
		v.drive(_cmd(Vector2.ZERO), DT)
	assert_true(v.speed < 3.0, "water drag slows it off the throttle")


func test_rudder_needs_speed() -> void:
	_fresh()
	var v := _boat("doonga", Vector3(30, 0, 0))
	await get_tree().physics_frame
	var y0 := v.rotation.y
	for i in 30:
		v.drive(_cmd(Vector2(1, 0)), DT)
	var still_turn := absf(v.rotation.y - y0)
	for i in 30 * 6:
		v.drive(_cmd(Vector2(0, 1)), DT)
	var y1 := v.rotation.y
	for i in 30:
		v.drive(_cmd(Vector2(1, 1)), DT)
	assert_true(absf(v.rotation.y - y1) > still_turn * 5.0 + 0.2, "turns far more under way")
	assert_true(absf(v.slip) > 0.0, "the hull slides in the turn")


func test_hitting_the_quay_hurts() -> void:
	_fresh()
	_box(Vector3(60, -1.0, -30), Vector3(10, 3, 1))
	var v := _boat("bijli", Vector3(60, 0, 0))
	await get_tree().physics_frame
	v.speed = 18.0
	for i in 60:
		v.drive(_cmd(Vector2(0, 1)), DT)
	assert_true(v.speed < 2.0, "stopped by the wall")
	assert_true(v.health < v.data.health, "a hard hit damages it")


func test_out_only_onto_something_solid() -> void:
	_fresh()
	var old := Vehicle.shore
	Vehicle.shore = func(_p: Vector3) -> Vector3: return Vector3(-200, 0.05, -200)
	_box(Vector3(100, -0.15, 0), Vector3(1, 0.3, 12))                 # nothing near this one
	var v := _boat("doonga", Vector3(90, 0, 0))
	var b: PlayerBody = PlayerScene.instantiate()
	b.position = Vector3(90, 3, 0)
	_world.add_child(b)
	await get_tree().physics_frame
	b.enter_vehicle(v, 0)
	assert_eq(b.vehicle, v)
	assert_false(b.leave_vehicle(), "open water: stays aboard")
	assert_eq(b.vehicle, v)
	_box(Vector3(90 + v.data.width * 0.5 + 2.2, -0.15, 0), Vector3(3, 0.3, 8))   # a jetty alongside
	await get_tree().physics_frame
	assert_true(b.leave_vehicle())
	assert_true(absf(b.global_position.y - 0.05) < 0.1, "on the jetty: %s" % b.global_position)
	assert_true(b.global_position.x > 90 + v.data.width * 0.5)
	b.queue_free()
	Vehicle.shore = old


func test_sinks_at_zero_health_and_everyone_goes_ashore() -> void:
	_fresh()
	var old := Vehicle.shore
	Vehicle.shore = func(_p: Vector3) -> Vector3: return Vector3(-150, 0.05, -150)
	var v := _boat("bijli", Vector3(140, 0, 0))
	var a: PlayerBody = PlayerScene.instantiate()
	a.position = Vector3(140, 3, 5)
	_world.add_child(a)
	await get_tree().physics_frame
	a.enter_vehicle(v, 2)
	assert_true(v.can_shoot_from(2, PI * 0.5) or v.can_shoot_from(2, -PI * 0.5), "a passenger can shoot")
	assert_false(v.can_shoot_from(0, PI * 0.5), "the driver can't")
	for i in 100:
		v.take_bullet(30.0)
	assert_true(v.lost, "sunk")
	assert_eq(a.vehicle, null)
	assert_true(a.global_position.distance_to(Vector3(-150, 0.05, -150)) < 0.01, "put ashore")
	assert_eq(v.collision_layer, 0, "nothing hits a sunk boat")
	assert_eq(v.free_seat(), -1)
	a.queue_free()
	Vehicle.shore = old


func test_harbour_moors_two_boats_at_the_pier() -> void:
	var boats := HarbourMap.VEHICLE_SPOTS.filter(func(s: Array) -> bool: return (load("res://game/data/vehicles/%s.tres" % s[0]) as VehicleData).kind == "boat")
	assert_eq(boats.size(), 2)
	for s: Array in boats:
		var p: Vector3 = s[1]
		assert_true(p.z > HarbourMap.WATER_Z + 3.0, "in the water")
		assert_true(absf(p.x - HarbourMap.PIER.get_center().x) < 8.0, "alongside the pier")
	var on := HarbourMap.shore_point(Vector3(224.5, -1.6, 284.0))
	assert_true(HarbourMap.PIER.has_point(Vector2(on.x, on.z)) or is_equal_approx(on.x, HarbourMap.PIER.position.x), "a sunk boat's people go onto the pier")


# ---------------------------------------------------------------- swimming (D-1171)

func _swim_cmd(move: Vector2, yaw := 0.0, buttons := 0, action := 0) -> InputCommand:
	var c := InputCommand.new()
	c.move = move
	c.yaw = yaw
	c.buttons = buttons
	c.action = action
	return c


func test_swimmers_float_and_swim_slowly() -> void:
	_fresh()
	var old := Waves.areas
	Waves.areas = [Rect2(-500, -500, 1000, 1000)]
	var b: PlayerBody = PlayerScene.instantiate()
	b.position = Vector3(300, 2.0, 300)                 # jumped in from a pier
	_world.add_child(b)
	await get_tree().physics_frame
	for i in 90:
		b.apply_command(_swim_cmd(Vector2.ZERO), DT)
	assert_true(b.swimming)
	assert_true(absf(b.global_position.y - (Waves.SEA_Y - PlayerBody.SWIM_FEET)) < 0.1, "at the surface: %.2f" % b.global_position.y)
	var start := b.global_position
	for i in 60:
		b.apply_command(_swim_cmd(Vector2(0, 1), 0.0, InputCommand.Flag.SPRINT | InputCommand.Flag.FIRE), DT)
	var moved := Vector2(b.global_position.x - start.x, b.global_position.z - start.z).length()
	assert_true(moved > 1.0 and moved < PlayerBody.SWIM_SPRINT * 2.0 + 0.1, "slow: %.2f m in 2 s" % moved)
	assert_eq(b.stance, PlayerBody.Stance.STAND)
	assert_false(b.is_ads)
	b.queue_free()
	Waves.areas = old


func test_out_by_a_ladder() -> void:
	_fresh()
	var old := Waves.areas
	Waves.areas = [Rect2(-500, 380, 1000, 200)]
	_box(Vector3(400, -0.5, 375), Vector3(20, 1, 10))   # a quay: top at 0, its face at z 380
	_box(Vector3(400, -2.5, 380.3), Vector3(20, 4, 0.6))   # and the face under the water
	var l := Ladder.new()
	l.height = 1.2 - (Waves.SEA_Y - 1.5) - 1.2
	_world.add_child(l)
	l.position = Vector3(400, Waves.SEA_Y - 1.5, 380.6)
	l.basis = Basis.looking_at(Vector3(0, 0, -1), Vector3.UP)
	var b: PlayerBody = PlayerScene.instantiate()
	b.position = Vector3(400, Waves.SEA_Y - PlayerBody.SWIM_FEET, 383.0)
	_world.add_child(b)
	await get_tree().physics_frame
	for i in 30 * 8:
		b.apply_command(_swim_cmd(Vector2(0, 1), 0.0), DT)   # yaw 0 faces −z: toward the quay
		await get_tree().physics_frame
		if b.global_position.z < 378.5 and b.is_on_floor():
			break
	assert_false(b.swimming, "climbed out")
	assert_true(b.global_position.y > -0.1 and b.global_position.z < 380.0, "on the quay: %s" % b.global_position)
	b.queue_free()
	Waves.areas = old


func test_over_the_side_and_back_aboard() -> void:
	_fresh()
	var old := Waves.areas
	Waves.areas = [Rect2(-500, -500, 1000, 1000)]
	var v := _boat("doonga", Vector3(-300, 0, 0))
	var b: PlayerBody = PlayerScene.instantiate()
	b.position = Vector3(-300, 3, 6)
	_world.add_child(b)
	await get_tree().physics_frame
	b.enter_vehicle(v, 1)
	assert_true(b.leave_vehicle(), "open water: over the side")
	b.apply_command(_swim_cmd(Vector2.ZERO), DT)
	assert_true(b.swimming)
	assert_true(v.in_reach(b.global_position), "the boat is right there")
	b.apply_command(_swim_cmd(Vector2.ZERO, 0.0, 0, InputCommand.Action.VEHICLE), DT)
	assert_eq(b.vehicle, v, "climbed back aboard from the water")
	for i in 100:
		v.take_bullet(30.0)
	assert_true(v.lost)
	assert_eq(b.vehicle, null)
	b.apply_command(_swim_cmd(Vector2.ZERO), DT)
	assert_true(b.swimming, "a sunk boat leaves you swimming, not dead")
	assert_true(b.vitals.life == Vitals.Life.ALIVE)
	b.queue_free()
	Waves.areas = old
