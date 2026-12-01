extends "res://tests/test_case.gd"
## Health, downed, revive and bots on real bodies in a small world (CBT-004/005, LC-012).

const PlayerScene := preload("res://game/actors/player.tscn")
const KESTREL := preload("res://game/data/weapons/kestrel_ar.tres")
const DT := 1.0 / 30.0

var _world: Node3D


func _world_reset() -> void:
	if _world:
		_world.free()
		await get_tree().physics_frame
	_world = Node3D.new()
	add_child(_world)
	_box(Vector3(0, -0.5, 0), Vector3(200, 1, 200))


func _box(pos: Vector3, size: Vector3) -> void:
	var sb := StaticBody3D.new()
	sb.position = pos
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = size
	cs.shape = b
	sb.add_child(cs)
	_world.add_child(sb)


func _body(team: int, pos: Vector3, id: int) -> PlayerBody:
	var b: PlayerBody = PlayerScene.instantiate()
	b.team = team
	b.shooter_id = id
	b.display_name = "P%d" % id
	_world.add_child(b)
	b.global_position = pos
	b.give_weapon(KESTREL)
	return b


func _idle(bodies: Array, ticks: int, buttons := {}) -> void:
	for i in ticks:
		await get_tree().physics_frame
		for b in bodies:
			var c := InputCommand.new()
			c.tick = i
			c.yaw = b.rotation.y
			c.buttons = buttons.get(b, 0)
			b.apply_command(c, DT)


func test_downed_when_teammate_up_and_revive_by_holding_interact() -> void:
	await _world_reset()
	var a := _body(0, Vector3(0, 0, 0), 1)
	var mate := _body(0, Vector3(1.0, 0, 0), 2)
	await _idle([a, mate], 3)
	a.take_hit(150.0, "torso", null)
	assert_true(a.is_downed(), "teammate standing → downed, not dead")
	assert_near(a.eye_height(), PlayerBody.Tuning.DOWNED_EYE, 0.001)
	await _idle([a, mate], int(Vitals.REVIVE_TIME * 30) + 5, {mate: InputCommand.Flag.INTERACT})
	assert_true(a.is_alive(), "revived after holding Revive for 5 s")
	assert_near(a.vitals.health, Vitals.REVIVED_HEALTH, 0.001)


func test_downed_cannot_shoot() -> void:
	await _world_reset()
	var a := _body(0, Vector3(0, 0, 0), 1)
	var mate := _body(0, Vector3(5, 0, 0), 2)
	await _idle([a, mate], 3)
	a.take_hit(150.0, "torso", null)
	var shots := [0]
	a.shot_fired.connect(func(_r: Dictionary) -> void: shots[0] += 1)
	await _idle([a], 10, {a: InputCommand.Flag.FIRE})
	assert_eq(shots[0], 0)


func test_alone_means_dead_and_team_wipe_kills_downed() -> void:
	await _world_reset()
	var a := _body(0, Vector3(0, 0, 0), 1)
	var mate := _body(0, Vector3(3, 0, 0), 2)
	await _idle([a, mate], 3)
	a.take_hit(150.0, "torso", null)
	assert_true(a.is_downed())
	mate.take_hit(150.0, "torso", null)   # last one standing goes down → team is out
	assert_true(mate.is_dead(), "no standing teammate → dead")
	assert_true(a.is_dead(), "downed teammate can no longer be saved")


func test_no_friendly_fire() -> void:
	await _world_reset()
	var shooter := _body(0, Vector3(0, 0, 0), 1)
	var mate := _body(0, Vector3(0, 0, -8), 2)
	await _idle([shooter, mate], 3)
	for i in 20:
		await get_tree().physics_frame
		var c := InputCommand.new()
		c.tick = 100 + i
		c.pitch = -0.05
		c.buttons = InputCommand.Flag.FIRE | InputCommand.Flag.ADS
		shooter.apply_command(c, DT)
	assert_near(mate.vitals.health, Vitals.MAX_HEALTH, 0.001)


func test_bot_downs_a_visible_standing_target() -> void:
	await _world_reset()
	var target := _body(0, Vector3(0, 0, 0), 1)
	var target_mate := _body(0, Vector3(30, 0, 30), 2)
	var bot := _body(1, Vector3(0, 0, -20), 3)
	bot.rotation.y = PI   # facing the target
	var brain := BotBrain.new()
	brain.difficulty = 0.6
	_world.add_child(brain)
	brain.setup(bot, 1234)
	for i in 6 * 30:   # up to 6 s
		await get_tree().physics_frame
		if not target.is_alive():
			break
	brain.queue_free()
	assert_false(target.is_alive(), "a medium bot downs a standing target at 20 m within 6 s")
	assert_true(target_mate.is_alive())


func test_bot_does_not_shoot_through_walls() -> void:
	await _world_reset()
	var target := _body(0, Vector3(0, 0, 0), 1)
	_box(Vector3(0, 2, -10), Vector3(8, 4, 1))   # wall between them
	var bot := _body(1, Vector3(0, 0, -20), 3)
	bot.rotation.y = PI
	var brain := BotBrain.new()
	_world.add_child(brain)
	brain.setup(bot, 99)
	var shots := [0]
	bot.shot_fired.connect(func(_r: Dictionary) -> void: shots[0] += 1)
	for i in 4 * 30:
		await get_tree().physics_frame
	brain.queue_free()
	assert_eq(shots[0], 0, "no line of sight → no shooting")
	assert_near(target.vitals.health, Vitals.MAX_HEALTH, 0.001)


func test_partner_bot_revives_downed_player() -> void:
	await _world_reset()
	var player := _body(0, Vector3(0, 0, 0), 1)
	var partner := _body(0, Vector3(6, 0, 4), 2)
	var brain := BotBrain.new()
	_world.add_child(brain)
	brain.setup(partner, 7)
	brain.leader = player
	await get_tree().physics_frame
	player.take_hit(150.0, "torso", null)
	assert_true(player.is_downed())
	for i in 12 * 30:   # walk over + 5 s revive
		await get_tree().physics_frame
		var c := InputCommand.new()
		player.apply_command(c, DT)   # keep the downed player's clock running
		if player.is_alive():
			break
	brain.queue_free()
	assert_true(player.is_alive(), "partner bot came over and revived")


func test_bots_are_marked_as_bots() -> void:
	await _world_reset()
	var bot := _body(1, Vector3.ZERO, 5)
	var brain := BotBrain.new()
	_world.add_child(brain)
	brain.setup(bot, 1)
	assert_true(bot.is_bot, "bots never enter social features (MM-003)")
	brain.queue_free()


func test_bot_vaults_a_low_wall_in_its_way() -> void:
	await _world_reset()
	_box(Vector3(0, 0.5, -4), Vector3(30, 1.0, 0.3))   # 1 m wall across the way, no gap
	var bot := _body(1, Vector3(0, 0, 0), 31)
	var brain := BotBrain.new()
	_world.add_child(brain)
	brain.setup(bot, 5)
	brain.order_move(Vector3(0, 0, -12))
	for i in 8 * 30:
		await get_tree().physics_frame
		if bot.global_position.z < -6.0:
			break
	brain.queue_free()
	assert_true(bot.global_position.z < -6.0, "bot got past the wall (z %.2f)" % bot.global_position.z)
