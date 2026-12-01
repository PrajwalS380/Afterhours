extends "res://tests/test_case.gd"
## Grenades (CBT-009 v1): inventory, throwing, frag damage with walls, smoke blocking sight.

const PlayerScene := preload("res://game/actors/player.tscn")

var _world: Node3D


func _setup() -> Array:
	if _world:
		_world.free()
	_world = Node3D.new()
	add_child(_world)
	var floor := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(80, 1, 80)
	shape.shape = box
	floor.add_child(shape)
	floor.collision_layer = ShotResolver.WORLD_MASK
	_world.add_child(floor)
	floor.global_position = Vector3(0, -0.5, 0)
	var t := Throwables.new()
	_world.add_child(t)
	return [t, floor]


func _body(pos: Vector3, team: int) -> PlayerBody:
	var b: PlayerBody = PlayerScene.instantiate()
	b.team = team
	_world.add_child(b)
	b.global_position = pos
	return b


func test_inventory_limits() -> void:
	var inv := Inventory.new()
	assert_eq(inv.add_throwable("frag", 5), 3, "carry limit 3")
	assert_true(inv.consume_throwable("frag"))
	assert_eq(inv.throwable_count("frag"), 2)
	assert_false(inv.consume_throwable("smoke"))


func test_frag_damage_falloff() -> void:
	assert_eq(Throwables.frag_damage(0.5, 7.0, 110.0), 110.0, "full damage close up")
	assert_near(Throwables.frag_damage(4.0, 7.0, 110.0), 55.0, 0.01)
	assert_eq(Throwables.frag_damage(7.5, 7.0, 110.0), 0.0, "nothing outside the radius")


func test_launch_goes_where_you_aim() -> void:
	var l := Throwables.launch(Vector3(0, 1.6, 0), 0.0, 0.0)
	assert_true(l.vel.z < -10.0, "forward is -z")
	assert_true(l.vel.y > 0.0, "a level throw still arcs up")


func test_throw_arcs_lands_and_hurts_near_players_only() -> void:
	var w := _setup()
	var t: Throwables = w[0]
	await get_tree().physics_frame
	var near := _body(Vector3(0, 0, -6), 1)
	var far := _body(Vector3(30, 0, 0), 1)
	var thrower := _body(Vector3(0, 0, 0), 0)
	await get_tree().physics_frame
	var l := Throwables.launch(Vector3(0, 1.6, 0), 0.0, -0.35)   # aim a little down
	t.throw("frag", l.pos, l.vel, thrower)
	var blasts := []
	t.exploded.connect(func(kind: String, pos: Vector3, by: PlayerBody) -> void: blasts.append([kind, pos, by]))
	for i in 100:
		t.step(1.0 / 30.0)
	assert_eq(blasts.size(), 1, "explodes after its fuse")
	assert_true(blasts[0][1].y > -0.2 and blasts[0][1].y < 1.0, "it bounced and stayed on the floor, not under it")
	assert_true(near.vitals.health < Vitals.MAX_HEALTH or not near.is_alive(), "a player near the blast is hurt")
	assert_eq(far.vitals.health, Vitals.MAX_HEALTH, "a player 30 m away isn't")
	assert_eq(blasts[0][2], thrower, "the thrower gets the credit")
	_world.free()
	_world = null


func test_visual_only_never_damages() -> void:
	var w := _setup()
	var t: Throwables = w[0]
	t.visual_only = true
	await get_tree().physics_frame
	var b := _body(Vector3(0, 0, 0), 1)
	await get_tree().physics_frame
	t.throw("frag", Vector3(0, 0.3, 0), Vector3.ZERO)
	for i in 100:
		t.step(1.0 / 30.0)
	assert_eq(b.vitals.health, Vitals.MAX_HEALTH, "clients only show the blast")
	_world.free()
	_world = null


func test_smoke_blocks_sight_then_clears() -> void:
	var w := _setup()
	var t: Throwables = w[0]
	await get_tree().physics_frame
	t.throw("smoke", Vector3(0, 0.3, 0), Vector3.ZERO)
	for i in 50:
		t.step(1.0 / 30.0)
	assert_true(Throwables.blocks_sight(get_tree(), Vector3(-10, 1.5, 0), Vector3(10, 1.5, 0)), "line through the cloud")
	assert_false(Throwables.blocks_sight(get_tree(), Vector3(-10, 1.5, 20), Vector3(10, 1.5, 20)), "line beside it")
	for i in 30 * 19:
		t.step(1.0 / 30.0)
	await get_tree().process_frame
	assert_false(Throwables.blocks_sight(get_tree(), Vector3(-10, 1.5, 0), Vector3(10, 1.5, 0)), "gone after 18 s")
	_world.free()
	_world = null


func test_body_throws_only_as_authority_and_spends_one() -> void:
	_setup()
	var b := _body(Vector3.ZERO, 0)
	await get_tree().physics_frame
	b.inventory.add_throwable("smoke", 2)
	var thrown := []
	b.threw.connect(func(kind: String, _p: Vector3, _v: Vector3) -> void: thrown.append(kind))
	var cmd := InputCommand.new()
	cmd.action = InputCommand.Action.THROW_SMOKE
	b.apply_command(cmd, 1.0 / 30.0)
	assert_eq(thrown, ["smoke"])
	assert_eq(b.inventory.throwable_count("smoke"), 1)
	b.authority = false
	b.apply_command(cmd, 1.0 / 30.0)
	assert_eq(thrown.size(), 1, "a predicted copy never throws")
	_world.free()
	_world = null


func test_snapshot_carries_grenade_counts() -> void:
	_setup()
	var b := _body(Vector3.ZERO, 0)
	b.give_weapon(load(LastCallConfig.START_WEAPON))
	b.inventory.add_throwable("frag", 2)
	var data := NetProtocol.encode_snapshot(1, 1, [b], 0, [], null)
	var snap := NetProtocol.decode_snapshot(data)
	assert_eq(snap.self.throwables, {"frag": 2, "smoke": 0, "flash": 0})
	_world.free()
	_world = null


func test_preview_matches_the_real_flight() -> void:
	var w := _setup()
	var t: Throwables = w[0]
	await get_tree().physics_frame
	var l := Throwables.launch(Vector3(0, 1.6, 0), 0.3, -0.2)
	var path := Throwables.predict(t.get_world_3d().direct_space_state, l.pos, l.vel, 2.0)
	t.throw("smoke", l.pos, l.vel)
	for i in 30:
		t.step(1.0 / 30.0)
	assert_true(t.grenades[0].pos.distance_to(path[30]) < 0.01, "the arc you see is the path it takes")
	_world.free()
	_world = null


func test_releasing_the_button_throws() -> void:
	_setup()
	var b := _body(Vector3.ZERO, 0)
	await get_tree().physics_frame
	b.inventory.add_throwable("frag", 1)
	var li := LocalInput.new()
	li.body = b
	li.drive = false
	_world.add_child(li)
	li.aiming_throw = "frag"   # the FRAG button was pressed; with no touch screen it counts as released
	li._update_throw_aim()
	assert_eq(li.build_command().action, InputCommand.Action.THROW_FRAG)
	assert_eq(li.aiming_throw, "")
	li.aiming_throw = "smoke"   # none carried: cancelled, nothing thrown
	li._update_throw_aim()
	assert_eq(li.build_command().action, 0)
	_world.free()
	_world = null


func test_flash_blinds_by_distance_and_facing() -> void:
	assert_eq(Throwables.flash_seconds(20.0, 1.0, 14.0, 3.0), 0.0, "out of range")
	var facing := Throwables.flash_seconds(2.0, 1.0, 14.0, 3.0)
	var away := Throwables.flash_seconds(2.0, -1.0, 14.0, 3.0)
	assert_true(facing > 2.0 and away < facing * 0.4, "looking away helps a lot")
	var w := _setup()
	var t: Throwables = w[0]
	await get_tree().physics_frame
	var b := _body(Vector3(0, 0, -3), 1)
	await get_tree().physics_frame
	t.throw("flash", Vector3(0, 0.3, 0), Vector3.ZERO)
	for i in 60:
		t.step(1.0 / 30.0)
	assert_true(b.blind_left > 0.5, "a player 3 m away is blinded")
	var cmd := InputCommand.new()
	for i in 120:
		b.apply_command(cmd, 1.0 / 30.0)
	assert_eq(b.blind_left, 0.0, "and it wears off")
	_world.free()
	_world = null


func test_bot_lob_lands_near_the_spot() -> void:
	var w := _setup()
	await get_tree().physics_frame
	var space: PhysicsDirectSpaceState3D = (w[0] as Node3D).get_world_3d().direct_space_state
	var goal := Vector3(0, 0, -15)
	var aim := BotBrain.lob_angles(space, Vector3(0, 1.6, 0), goal)
	assert_true(aim != Vector2.INF, "an angle exists for 15 m")
	var l := Throwables.launch(Vector3(0, 1.6, 0), aim.x, aim.y)
	var path := Throwables.predict(space, l.pos, l.vel, 3.0)
	assert_true(path[path.size() - 1].distance_to(goal) < BotBrain.LOB_ACCURACY)
	assert_eq(BotBrain.lob_angles(space, Vector3(0, 1.6, 0), Vector3(0, 0, -200)), Vector2.INF, "too far: no throw")
	_world.free()
	_world = null


func test_snapshot_carries_blind_time() -> void:
	_setup()
	var b := _body(Vector3.ZERO, 0)
	b.give_weapon(load(LastCallConfig.START_WEAPON))
	b.blind(2.4)
	var snap := NetProtocol.decode_snapshot(NetProtocol.encode_snapshot(1, 1, [b], 0, [], null))
	assert_near(snap.self.blind, 2.4, 0.05)
	_world.free()
	_world = null
