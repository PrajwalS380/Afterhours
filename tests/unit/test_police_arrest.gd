extends "res://tests/test_case.gd"
## Police arrests (DR-058 AC4, AC5; D-1094): hands up, the taser stuns without hurting, cuffs only on a downed,
## stunned or surrendered suspect, a cuffed suspect can't act and walks after the officer, booking at the station,
## and violations for shooting a suspect with their hands up or in cuffs.

const PlayerScene := preload("res://game/actors/player.tscn")
const TASER := preload("res://game/data/weapons/volt_taser.tres")


func _ground() -> StaticBody3D:
	var g := StaticBody3D.new()
	var c := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(200, 1, 200)
	c.shape = box
	g.add_child(c)
	add_child(g)
	g.position = Vector3(0, -0.5, 0)
	return g


func _body(team: int, at: Vector3) -> PlayerBody:
	var b: PlayerBody = PlayerScene.instantiate()
	b.team = team
	add_child(b)
	b.global_position = at
	return b


func _cmd(action := 0, buttons := 0, move := Vector2.ZERO) -> InputCommand:
	var c := InputCommand.new()
	c.action = action
	c.buttons = buttons
	c.move = move
	return c


func _steps(b: PlayerBody, n: int, cmd: InputCommand) -> void:
	for i in n:
		b.apply_command(cmd, 1.0 / 30.0)
		await get_tree().physics_frame


func test_hands_up_means_no_shooting_and_a_slow_walk() -> void:
	var g := _ground()
	var b := _body(1, Vector3(0, 0.1, 0))
	b.give_weapon(load("res://game/data/weapons/vesper9.tres"))
	await get_tree().physics_frame
	b.apply_command(_cmd(InputCommand.Action.SURRENDER), 1.0 / 30.0)
	assert_true(b.surrendered)
	assert_true(b.can_be_cuffed())
	var shots := []
	b.fired.connect(func(_o: Vector3, _d: Vector3, _w: String) -> void: shots.append(1))
	await _steps(b, 20, _cmd(0, InputCommand.Flag.FIRE | InputCommand.Flag.SPRINT, Vector2(0, 1)))
	assert_eq(shots, [], "hands up: no shooting")
	assert_false(b.is_sprinting)
	assert_true(b.horizontal_speed() < 2.5, "a slow walk with your hands up")
	b.apply_command(_cmd(InputCommand.Action.SURRENDER), 1.0 / 30.0)
	assert_false(b.surrendered, "hands down again")
	b.queue_free()
	g.queue_free()


func test_the_taser_stuns_and_never_hurts() -> void:
	var g := _ground()
	var cop := _body(9, Vector3(0, 0.1, 0))
	var s := _body(1, Vector3(0, 0.1, -5))
	cop.give_weapon(TASER)
	cop.inventory.add_ammo("taser", 6)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var c := _cmd(0, InputCommand.Flag.FIRE)
	c.yaw = 0.0
	c.pitch = -0.05
	for i in 30:
		cop.apply_command(c, 1.0 / 30.0)
		c.buttons = 0 if i % 2 == 1 else InputCommand.Flag.FIRE
		await get_tree().physics_frame
	assert_true(s.stun_left > 0.0, "tased")
	assert_eq(s.vitals.health, Vitals.MAX_HEALTH, "a taser never hurts")
	assert_true(s.can_be_cuffed())
	var before := s.global_position
	await _steps(s, 20, _cmd(0, InputCommand.Flag.FIRE, Vector2(0, 1)))
	assert_true(s.global_position.distance_to(before) < 0.2, "stunned: lies still")
	cop.queue_free()
	s.queue_free()
	g.queue_free()


func test_cuffs_only_on_a_suspect_who_cant_fight_and_then_they_follow() -> void:
	var g := _ground()
	var cop := _body(9, Vector3(0, 0.1, 0))
	var s := _body(1, Vector3(1.0, 0.1, 0))
	var r := PoliceRules.new()
	add_child(r)
	r.set_physics_process(false)
	r.setup([cop] as Array[PlayerBody], [s] as Array[PlayerBody], Vector3(0, 0, 30))
	var got := []
	r.arrested.connect(func(o: PlayerBody, x: PlayerBody) -> void: got.append([o, x]))
	await get_tree().physics_frame
	cop.interact_held = true
	for i in int(PoliceRules.CUFF_S * 30) + 5:
		r.tick(1.0 / 30.0)
	assert_eq(got, [], "a free, standing suspect can't be cuffed")
	s.set_surrender(true)
	for i in int(PoliceRules.CUFF_S * 30) + 2:
		r.tick(1.0 / 30.0)
	assert_eq(got.size(), 1)
	assert_true(s.cuffed)
	assert_false(s.surrendered)
	assert_eq(s.escort, cop)
	# Cuffed: no shooting, no items; walks after the officer.
	s.give_weapon(load("res://game/data/weapons/vesper9.tres"))
	var shots := []
	s.fired.connect(func(_o: Vector3, _d: Vector3, _w: String) -> void: shots.append(1))
	cop.global_position = Vector3(0, 0.1, 8)
	await _steps(s, 60, _cmd(0, InputCommand.Flag.FIRE, Vector2(1, 0)))
	assert_eq(shots, [])
	assert_true(s.global_position.distance_to(cop.global_position) < 4.0, "led by the officer")
	# Booked at the station.
	var booked := []
	r.booked.connect(func(o: PlayerBody, x: PlayerBody) -> void: booked.append(x))
	cop.global_position = Vector3(0, 0.1, 30)
	s.global_position = Vector3(1.5, 0.1, 30)
	r.tick(1.0 / 30.0)
	assert_eq(booked, [s])
	r.tick(1.0 / 30.0)
	assert_eq(booked.size(), 1, "booked once")
	r.queue_free()
	cop.queue_free()
	s.queue_free()
	g.queue_free()


func test_a_downed_suspect_is_patched_up_when_cuffed() -> void:
	var s := _body(1, Vector3(0, 0.1, 0))
	var cop := _body(9, Vector3(1, 0.1, 0))
	var mate := _body(1, Vector3(5, 0.1, 0))   # a standing teammate: a hit downs instead of kills
	s.take_hit(150.0, "torso", cop)
	assert_true(s.is_downed())
	assert_true(s.can_be_cuffed())
	s.cuff(cop)
	assert_true(s.is_alive() and s.cuffed)
	s.queue_free()
	cop.queue_free()
	mate.queue_free()


func test_violations_and_the_badge() -> void:
	var cop := _body(9, Vector3(0, 0.1, 0))
	var s := _body(1, Vector3(3, 0.1, 0))
	var mate := _body(1, Vector3(50, 0.1, 0))
	var r := PoliceRules.new()
	add_child(r)
	r.set_physics_process(false)
	r.setup([cop] as Array[PlayerBody], [s] as Array[PlayerBody], Vector3.ZERO)
	var taken := []
	r.badge_removed.connect(func(o: PlayerBody) -> void: taken.append(o))
	s.take_hit(5.0, "torso", cop)
	assert_eq(r.violations, [], "shooting an armed, free suspect is allowed")
	s.set_surrender(true)
	s.take_hit(5.0, "torso", cop)
	assert_eq(r.violations, [], "a shot already on its way as the hands go up is not a violation (D-1545)")
	for i in 18:
		r.tick(1.0 / 30.0)
	s.take_hit(5.0, "torso", cop)
	assert_eq(r.violations.size(), 1)
	assert_eq(r.violations[0].kind, "surrendered")
	s.stun(3.0, cop)
	assert_eq(r.violations.size(), 2, "tasing someone with their hands up counts too")
	s.stun_left = 0.0
	s.set_surrender(true)
	s.cuff(cop)
	for i in 18:
		r.tick(1.0 / 30.0)
	s.take_hit(5.0, "torso", cop)
	assert_eq(r.violations[2].kind, "cuffed")
	assert_eq(taken, [cop], "three violations: the badge is taken")
	cop.interact_held = true
	var s2 := _body(1, Vector3(0.5, 0.1, 0))
	r.suspects.append(s2)
	s2.set_surrender(true)
	for i in 80:
		r.tick(1.0 / 30.0)
	assert_false(s2.cuffed, "no badge, no arrests")
	r.queue_free()
	for b in [cop, s, mate, s2]:
		b.queue_free()


func test_bots_dont_target_restrained_people() -> void:
	var g := _ground()
	var cop := _body(9, Vector3(0, 0.1, 0))
	var s := _body(1, Vector3(0, 0.1, -6))
	var brain := BotBrain.new()
	add_child(brain)
	brain.setup(cop, 3)
	brain.set_physics_process(false)
	await get_tree().physics_frame
	brain.think(0.5)
	assert_eq(brain.target, s)
	s.set_surrender(true)
	brain.target = null
	for i in 10:
		brain.think(0.2)
	assert_true(brain.target == null, "hands up: not a target")
	brain.queue_free()
	cop.queue_free()
	s.queue_free()
	g.queue_free()


func test_restraint_travels_in_snapshots() -> void:
	var g := _ground()
	var cop := _body(9, Vector3(0, 0.1, 0))
	var s := _body(1, Vector3(1, 0.1, 0))
	var other := _body(1, Vector3(3, 0.1, 0))
	cop.give_weapon(TASER)
	await get_tree().physics_frame
	var plain := NetProtocol.encode_snapshot(1, 0, [cop, s, other], 0, [], null)
	s.set_surrender(true)
	s.cuff(cop)
	other.stun(5.0, cop)
	var data := NetProtocol.encode_snapshot(2, 0, [cop, s, other], 0, [], null)
	assert_eq(data.size(), plain.size() + 4, "2 bytes for each restrained body, nothing for the free one")
	var snap := NetProtocol.decode_snapshot(data)
	assert_eq(snap.bodies[0].weapon, "volt_t2")
	assert_false(snap.bodies[0].cuffed or snap.bodies[0].surrendered or snap.bodies[0].stunned)
	assert_true(snap.bodies[1].cuffed)
	assert_eq(snap.bodies[1].escort, 0)
	assert_true(snap.bodies[2].stunned)
	assert_eq(snap.bodies[2].escort, -1)
	assert_true(snap.self.ammo.has("taser"))
	# onto a phone's puppets
	var p1 := _body(1, Vector3(10, 0.1, 0))
	var p2 := _body(1, Vector3(12, 0.1, 0))
	var mirror := [cop, p1, p2]
	NetProtocol.apply_restraint(p1, snap.bodies[1], mirror)
	NetProtocol.apply_restraint(p2, snap.bodies[2], mirror)
	assert_true(p1.cuffed and p1.escort == cop)
	assert_true(p2.stun_left > 0.0 and p2.is_restrained())
	NetProtocol.apply_restraint(p2, NetProtocol.decode_snapshot(plain).bodies[2], mirror)
	assert_eq(p2.stun_left, 0.0, "the server says the stun is over")
	for b in [cop, s, other, p1, p2, g]:
		b.queue_free()


## Build 421: a cuffed suspect walked straight at the officer and hung on the first house corner (D-1764).
func test_a_cuffed_suspect_goes_round_the_corner_like_the_officer() -> void:
	var g := _ground()
	var house := StaticBody3D.new()
	var c := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(18, 4, 0.5)
	c.shape = box
	house.add_child(c)
	add_child(house)
	house.position = Vector3(11, 2, 6)             # a long wall from x 2 to x 20
	var o := _body(1, Vector3(16, 0.1, 12))
	var s := _body(2, Vector3(16, 0.1, 13.2))
	await get_tree().physics_frame
	s.set_surrender(true)
	s.cuff(o)
	var way := Curve3D.new()                       # west, round the end of the wall, and back east behind it, running
	for q in [Vector3(16, .1, 12), Vector3(0.5, .1, 12), Vector3(0.5, .1, 0.5), Vector3(14, .1, 0.5)]:
		way.add_point(q)
	for i in 700:
		o.global_position = way.sample_baked(minf(0.23 * i, way.get_baked_length()))
		s.apply_command(_cmd(), 1.0 / 30.0)
		await get_tree().physics_frame
	assert_true(s.global_position.distance_to(o.global_position) < PlayerBody.ESCORT_GAP + 0.4, "arrived behind the officer: %s" % s.global_position)
	s.uncuff()
	for n: Node in [o, s, house, g]:
		n.queue_free()
	await get_tree().process_frame


## Build 444: a box stood between the two when the cuffs clicked, and the suspect pushed against it for ever.
func test_a_box_between_them_doesnt_hold_a_cuffed_suspect() -> void:
	var g := _ground()
	var thing := StaticBody3D.new()
	var c := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(3.0, 1.0, 0.3)
	c.shape = box
	thing.add_child(c)
	add_child(thing)
	thing.position = Vector3(0, 0.5, 0)
	var o := _body(1, Vector3(0, 0.1, 0.7))
	var s := _body(2, Vector3(0, 0.1, -0.7))
	await get_tree().physics_frame
	s.set_surrender(true)
	s.cuff(o)
	for i in 300:
		o.global_position = Vector3(0, 0.1, minf(0.7 + 0.06 * i, 12.0))
		s.apply_command(_cmd(), 1.0 / 30.0)
		await get_tree().physics_frame
	assert_true(s.global_position.distance_to(o.global_position) < PlayerBody.ESCORT_GAP + 0.4, "arrived behind the officer: %s" % s.global_position)
	for n: Node in [o, s, thing, g]:
		n.queue_free()
	await get_tree().process_frame
