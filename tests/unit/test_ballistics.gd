extends "res://tests/test_case.gd"
## CBT-007 (D-1054): drop at range, bullets that take time to fly, leading a moving target, lag compensation
## kept for the whole flight, and close shots that still land at once.

const PlayerScene := preload("res://game/actors/player.tscn")
const KESTREL := preload("res://game/data/weapons/kestrel_ar.tres")

var _root: Node3D
var _sim: BulletSim


func _setup() -> void:
	_root = Node3D.new()
	add_child(_root)
	var floor_body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(400, 1, 400)
	shape.shape = box
	floor_body.add_child(shape)
	floor_body.position = Vector3(0, -0.5, 0)
	_root.add_child(floor_body)
	_sim = BulletSim.new()
	_root.add_child(_sim)
	_sim.set_physics_process(false)   # the test steps it


func _person(at: Vector3, team: int) -> PlayerBody:
	var b: PlayerBody = PlayerScene.instantiate()
	b.team = team
	_root.add_child(b)
	b.global_position = at
	b.sync_hitboxes()
	return b


func _aim_at(shooter: PlayerBody, target: PlayerBody, lead := Vector3.ZERO) -> Vector3:
	var chest := target.global_position + Vector3(0, target.eye_height() * 0.72, 0) + lead
	return (chest - shooter.eye_position()).normalized()


func _fire(shooter: PlayerBody, dir: Vector3) -> void:
	var exclude: Array[RID] = [shooter.get_rid()]
	shooter.give_weapon(KESTREL) if shooter.weapons.is_empty() else null
	shooter._fire_bullet(shooter.get_world_3d().direct_space_state, dir, shooter.current_weapon(), exclude)


func _cleanup() -> void:
	remove_child(_root)
	_root.free()


func test_a_150_m_shot_drops_by_what_its_speed_predicts() -> void:
	_setup()
	var wall := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(50, 50, 1)
	shape.shape = box
	wall.add_child(shape)
	wall.position = Vector3(0, 10, -150.5)
	_root.add_child(wall)
	await get_tree().physics_frame
	var origin := Vector3(0, 10, 0)
	var r := ShotResolver.trace(get_viewport().world_3d.direct_space_state, origin, Vector3.FORWARD, KESTREL, [] as Array[RID])
	assert_true(r.hit, "hits the wall")
	var t := 150.0 / KESTREL.muzzle_velocity
	assert_near(origin.y - r.position.y, 0.5 * ShotResolver.GRAVITY * t * t, 0.02, "drop = ½·g·t² (AC1)")
	_cleanup()


func test_long_shots_take_flight_time_close_ones_land_at_once() -> void:
	_setup()
	var shooter := _person(Vector3(0, 0, 0), 0)
	var near := _person(Vector3(0, 0, -10), 1)
	var far := _person(Vector3(4, 0, -150), 1)
	await get_tree().physics_frame
	var landed: Array = []
	shooter.shot_fired.connect(func(r: Dictionary) -> void: landed.append(r))
	_fire(shooter, _aim_at(shooter, near))
	assert_eq(landed.size(), 1, "10 m: lands in the same tick")
	assert_eq(_sim.in_flight(), 0)
	var near_hp := near.vitals.health
	assert_true(near_hp < Vitals.MAX_HEALTH, "and hurts")
	landed.clear()
	_fire(shooter, _aim_at(shooter, far))
	assert_eq(landed.size(), 0, "150 m: still in the air after the first tick (AC2)")
	assert_eq(_sim.in_flight(), 1)
	var ticks := 0
	while landed.is_empty() and ticks < 30:
		_sim.step()
		ticks += 1
	var expected_ticks := ceili(150.0 / KESTREL.muzzle_velocity * 30.0) - 1
	assert_between(ticks, expected_ticks - 1, expected_ticks + 1, "about %d more ticks of flight" % expected_ticks)
	assert_true(landed[0].damage > 0.0, "the server body deals the damage when it lands (AC3)")
	assert_near(float(landed[0].flight_s), 150.0 / KESTREL.muzzle_velocity, 0.04)
	_cleanup()


func test_a_moving_target_needs_leading() -> void:
	_setup()
	var shooter := _person(Vector3(0, 0, 0), 0)
	var runner := _person(Vector3(0, 0, -200), 1)
	await get_tree().physics_frame
	var speed := 5.0                                  # a running person, sideways
	var flight := 200.0 / KESTREL.muzzle_velocity
	for lead in [Vector3.ZERO, Vector3(speed * flight, 0, 0)]:
		runner.global_position = Vector3(0, 0, -200)
		runner.sync_hitboxes()
		await get_tree().physics_frame
		var hp := runner.vitals.health
		_fire(shooter, _aim_at(shooter, runner, lead + Vector3(0, 0.5 * ShotResolver.GRAVITY * flight * flight, 0)))
		while _sim.in_flight() > 0:
			runner.global_position += Vector3(speed / 30.0, 0, 0)
			runner.sync_hitboxes()
			await get_tree().physics_frame
			_sim.step()
		if lead == Vector3.ZERO:
			assert_eq(runner.vitals.health, hp, "aimed where they were: the bullet passes behind them")
		else:
			assert_true(runner.vitals.health < hp, "aimed where they will be: hit")
	_cleanup()


func test_flight_keeps_the_shooters_lag_offset() -> void:
	_setup()
	var shooter := _person(Vector3(0, 0, 0), 0)
	var far := _person(Vector3(0, 0, -150), 1)
	await get_tree().physics_frame
	var lags: Array = []
	_sim.rewind = func(lag: int, action: Callable) -> void:
		lags.append(lag)
		action.call()
	shooter.view_lag_ticks = 4
	_fire(shooter, _aim_at(shooter, far))
	while _sim.in_flight() > 0:
		_sim.step()
	assert_true(lags.size() >= 3, "every tick of flight is rewound")
	assert_true(lags.all(func(l: int) -> bool: return l == 4), "by the same 4 ticks the shooter was behind (AC4)")
	_cleanup()


func test_without_a_bullet_sim_shots_resolve_at_once() -> void:
	var holder := Node3D.new()
	add_child(holder)
	var shooter: PlayerBody = PlayerScene.instantiate()
	holder.add_child(shooter)
	var far: PlayerBody = PlayerScene.instantiate()
	far.team = 1
	holder.add_child(far)
	far.global_position = Vector3(0, 0, -150)
	far.sync_hitboxes()
	await get_tree().physics_frame
	var landed: Array = []
	shooter.shot_fired.connect(func(r: Dictionary) -> void: landed.append(r))
	_fire(shooter, _aim_at(shooter, far))
	assert_eq(landed.size(), 1, "training tools and tests keep instant shots")
	holder.queue_free()
