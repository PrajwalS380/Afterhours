extends "res://tests/test_case.gd"
## End-to-end shooting in a small world: a real PlayerBody shoots a real TargetDummy (CBT-003/004/007).

const PlayerScene := preload("res://game/actors/player.tscn")
const KESTREL := preload("res://game/data/weapons/kestrel_ar.tres")
const VESPER := preload("res://game/data/weapons/vesper9.tres")
const DT := 1.0 / 30.0

var _world: Node3D
var _shots: Array = []


func _setup(target_distance: float, weapon: WeaponData) -> Array:
	if _world:
		_world.free()
	_shots.clear()
	_world = Node3D.new()
	add_child(_world)
	var floor_body := StaticBody3D.new()
	floor_body.position = Vector3(0, -0.5, 0)
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(400, 1, 400)
	cs.shape = box
	floor_body.add_child(cs)
	_world.add_child(floor_body)
	var body: PlayerBody = PlayerScene.instantiate()
	_world.add_child(body)
	body.give_weapon(weapon)
	body.shot_fired.connect(func(r: Dictionary) -> void: _shots.append(r))
	var dummy := TargetDummy.new()
	dummy.position = Vector3(0, 0, -target_distance)
	_world.add_child(dummy)
	for i in 3:
		await get_tree().physics_frame   # let physics register the new bodies
	return [body, dummy]


func _aim_at(body: PlayerBody, point: Vector3) -> Vector2:
	var d := (point - body.eye_position()).normalized()
	return Vector2(atan2(-d.x, -d.z), asin(d.y))


func _fire(body: PlayerBody, aim: Vector2, ads: bool, ticks: int, tick0: int = 100) -> void:
	for i in ticks:
		await get_tree().physics_frame
		var c := InputCommand.new()
		c.tick = tick0 + i
		c.yaw = aim.x
		c.pitch = aim.y
		c.buttons = InputCommand.Flag.FIRE | (InputCommand.Flag.ADS if ads else 0)
		body.apply_command(c, DT)


func _aim_ready(body: PlayerBody, aim: Vector2) -> void:
	for i in 10:   # get fully into ADS without shooting
		await get_tree().physics_frame
		var c := InputCommand.new()
		c.yaw = aim.x
		c.pitch = aim.y
		c.buttons = InputCommand.Flag.ADS
		body.apply_command(c, DT)


func test_torso_shot_at_10m() -> void:
	var setup: Array = await _setup(10.0, VESPER)
	var body: PlayerBody = setup[0]
	var dummy: TargetDummy = setup[1]
	var aim := _aim_at(body, dummy.global_position + Vector3(0, 1.22, 0))
	await _aim_ready(body, aim)
	await _fire(body, aim, true, 1)
	assert_eq(_shots.size(), 1)
	assert_eq(_shots[0].zone, "torso")
	assert_near(dummy.health, 100.0 - 26.0, 0.01)


func test_headshot_multiplier() -> void:
	var setup: Array = await _setup(10.0, VESPER)
	var body: PlayerBody = setup[0]
	var dummy: TargetDummy = setup[1]
	var aim := _aim_at(body, dummy.global_position + Vector3(0, 1.66, 0))
	await _aim_ready(body, aim)
	await _fire(body, aim, true, 1)
	assert_eq(_shots[0].zone, "head")
	assert_near(_shots[0].damage, 26.0 * 2.2, 0.01)


func test_kestrel_downs_target_in_about_a_third_of_a_second() -> void:
	var setup: Array = await _setup(15.0, KESTREL)
	var body: PlayerBody = setup[0]
	var dummy: TargetDummy = setup[1]
	var aim := _aim_at(body, dummy.global_position + Vector3(0, 1.15, 0))
	await _aim_ready(body, aim)
	await _fire(body, aim, true, 12)   # 0.4 s of fire
	var killed := _shots.any(func(r: Dictionary) -> bool: return r.killed)
	assert_true(killed, "downed within 0.4 s (%d shots, %d hit)" % [_shots.size(), _shots.filter(func(r): return r.damage > 0).size()])


func test_bullet_drops_at_long_range() -> void:
	var setup: Array = await _setup(250.0, KESTREL)
	var body: PlayerBody = setup[0]
	var dummy: TargetDummy = setup[1]
	# Aim exactly at the head. At 250 m an 880 m/s bullet drops ~40 cm, so it must land lower.
	var aim := _aim_at(body, dummy.global_position + Vector3(0, 1.66, 0))
	await _aim_ready(body, aim)
	await _fire(body, aim, true, 1)
	assert_true(_shots[0].hit, "hits the target")
	assert_true(_shots[0].position.y < 1.66 - 0.2, "lands lower than aimed (y = %.2f)" % _shots[0].position.y)
	assert_true(_shots[0].zone != "head", "a perfectly centred head aim at 250 m is not a headshot")


func test_shots_never_hit_the_shooter() -> void:
	var setup: Array = await _setup(10.0, KESTREL)
	var body: PlayerBody = setup[0]
	await _fire(body, Vector2(0, -1.3), false, 6)   # straight down at own feet
	for r in _shots:
		assert_true(r.collider != body, "own body is never hit")


func test_sprint_stops_while_firing() -> void:
	var setup: Array = await _setup(10.0, KESTREL)
	var body: PlayerBody = setup[0]
	for i in 5:
		await get_tree().physics_frame
		var c := InputCommand.new()
		c.move = Vector2(0, 1)
		c.buttons = InputCommand.Flag.SPRINT | InputCommand.Flag.FIRE
		body.apply_command(c, DT)
	assert_false(body.is_sprinting, "no sprinting while shooting")
	assert_true(_shots.size() > 0)
