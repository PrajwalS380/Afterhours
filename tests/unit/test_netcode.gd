extends "res://tests/test_case.gd"
## Online play building blocks (Step 1.7): protocol round trips and lag compensation.

const PlayerScene := preload("res://game/actors/player.tscn")
const KESTREL := preload("res://game/data/weapons/kestrel_ar.tres")
const DT := 1.0 / 30.0


func test_commands_round_trip_with_view_tick() -> void:
	var cmds := []
	for i in 3:
		var c := InputCommand.new()
		c.tick = 100 + i
		c.view_tick = 97 + i
		c.move = Vector2(0.5, 1.0)
		c.buttons = InputCommand.Flag.FIRE
		c.quantize()
		cmds.append(c)
	var data := NetProtocol.encode_commands(cmds)
	assert_eq(data.size(), 2 + 3 * 20, "3 commands = 62 bytes")
	var back := NetProtocol.decode_commands(data)
	assert_eq(back.size(), 3)
	assert_eq(back[2].tick, 102)
	assert_eq(back[2].view_tick, 99)
	assert_true(back[0].is_held(InputCommand.Flag.FIRE))


func test_snapshot_round_trip() -> void:
	var world := Node3D.new()
	add_child(world)
	var bodies := []
	for i in 4:
		var b: PlayerBody = PlayerScene.instantiate()
		world.add_child(b)
		b.global_position = Vector3(i * 10.5, 0.25, -i * 3.0)
		b.rotation.y = 0.5 * i
		b.pitch = -0.3
		b.give_weapon(KESTREL)
		bodies.append(b)
	bodies[1].stance = PlayerBody.Stance.CROUCH
	bodies[2].vitals.life = Vitals.Life.DOWNED
	bodies[0].inventory.cash = 4200
	bodies[0].inventory.vest_level = 2
	bodies[0].inventory.helmet_level = 3
	bodies[0].inventory.add_med("medkit", 1)
	bodies[0].vitals.health = 63.0
	var shots := [{"seat": 3, "pos": Vector3(1, 2, 3), "zone": "head", "damage": 66.0, "killed": true}]
	var data := NetProtocol.encode_snapshot(500, 498, bodies, 0, shots, null)
	assert_true(data.size() < 260, "a 4-player snapshot stays small (%d bytes)" % data.size())
	var snap := NetProtocol.decode_snapshot(data)
	assert_eq(snap.tick, 500)
	assert_eq(snap.ack, 498)
	assert_true((snap.bodies[3].pos as Vector3).is_equal_approx(Vector3(31.5, 0.25, -9.0)))
	assert_near(snap.bodies[2].yaw, 1.0, 0.001)
	assert_near(snap.bodies[1].pitch, -0.3, 0.001)
	assert_true(snap.bodies[1].crouch)
	assert_eq(snap.bodies[2].life, Vitals.Life.DOWNED)
	assert_eq(snap.bodies[0].weapon, "kestrel_ar")
	assert_eq(snap.bodies[0].vest, 2, "everyone sees the vest you wear (D-1216)")
	assert_eq(snap.bodies[0].helmet, 3, "and your helmet")
	assert_eq(snap.bodies[1].vest, 0)
	assert_eq(snap.self.cash, 4200)
	assert_eq(snap.self.vest, 2)
	assert_eq(snap.self.helmet, 3)
	assert_eq(snap.self.meds.medkit, 1)
	assert_eq(snap.self.health, 63)
	assert_eq(snap.shots[0].zone, "head")
	assert_true(snap.shots[0].killed)
	world.free()


func test_lag_compensation_hits_where_the_shooter_saw_the_target() -> void:
	var world := Node3D.new()
	add_child(world)
	var sb := StaticBody3D.new()
	sb.position = Vector3(0, -0.5, 0)
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(100, 1, 100)
	cs.shape = box
	sb.add_child(cs)
	world.add_child(sb)
	var shooter: PlayerBody = PlayerScene.instantiate()
	shooter.team = 1
	var target: PlayerBody = PlayerScene.instantiate()
	target.team = 0
	world.add_child(shooter)
	world.add_child(target)
	shooter.global_position = Vector3(0, 0, 10)
	target.global_position = Vector3(0, 0, 0)
	shooter.give_weapon(KESTREL)
	var bodies := [shooter, target]
	var lc := LagCompensation.new()
	await get_tree().physics_frame
	lc.record(10, bodies)              # what the shooter's phone was showing
	target.global_position = Vector3(3, 0, 0)   # by now the target has stepped aside on the server
	await get_tree().physics_frame
	lc.record(11, bodies)
	var d := (Vector3(0, 1.2, 0) - shooter.eye_position()).normalized()
	var aim := Vector2(atan2(-d.x, -d.z), asin(d.y))
	for i in 8:   # settle into ADS
		await get_tree().physics_frame
		var c := InputCommand.new()
		c.yaw = aim.x
		c.pitch = aim.y
		c.buttons = InputCommand.Flag.ADS
		shooter.apply_command(c, DT)
	var fire := InputCommand.new()
	fire.tick = 77
	fire.yaw = aim.x
	fire.pitch = aim.y
	fire.buttons = InputCommand.Flag.ADS | InputCommand.Flag.FIRE
	await get_tree().physics_frame
	lc.with_rewind(11, 10, bodies, shooter, func() -> void: shooter.apply_command(fire, DT))
	assert_true(target.vitals.health < Vitals.MAX_HEALTH, "rewound: the shot hits where the target was on screen")
	assert_true(target.global_position.is_equal_approx(Vector3(3, 0, 0)), "target put back afterwards")
	var hp := target.vitals.health
	lc.with_rewind(30, 10, bodies, shooter, func() -> void:
		var late := fire.duplicate_command()
		late.tick = 78
		late.buttons = InputCommand.Flag.ADS
		shooter.apply_command(late, DT)   # release trigger
		late.tick = 79
		late.buttons = InputCommand.Flag.ADS | InputCommand.Flag.FIRE
		shooter.apply_command(late, DT))
	assert_near(target.vitals.health, hp, 0.001, "older than 200 ms: no rewind, the shot misses the moved target")
	world.free()


func test_certificate_helpers_for_test_tools() -> void:
	var made := NetService.cert_from_args({"wrong-cert": true})
	assert_true(made.begins_with("-----BEGIN CERTIFICATE-----"), "a fresh (wrong) certificate for rejection tests")
	var b64 := Marshalls.utf8_to_base64(made)
	assert_eq(NetService.cert_from_args({"cert-b64": b64}), made, "the printed certificate round-trips")
	assert_eq(NetService.cert_from_args({}), "", "no certificate = unencrypted (local tests only)")


func test_team_events_only_presets_and_real_pings() -> void:
	assert_eq(ServerMatch.clean_team_event({"type": "chat", "text": "On my way"}), {"type": "chat", "text": "On my way"})
	assert_true(ServerMatch.clean_team_event({"type": "chat", "text": "call me 98xxxxxx"}).is_empty(), "no free text to strangers")
	assert_true(ServerMatch.clean_team_event({"type": "chat", "text": 5}).is_empty())
	var ping := ServerMatch.clean_team_event({"type": "ping", "pos": Vector3(10, 0, -40), "enemy": true, "spam": "x".repeat(5000)})
	assert_eq(ping, {"type": "ping", "pos": Vector3(10, 0, -40), "enemy": true}, "extra fields dropped")
	assert_true(ServerMatch.clean_team_event({"type": "ping", "pos": "here"}).is_empty(), "a position that isn't one")
	assert_true(ServerMatch.clean_team_event({"type": "ping", "pos": Vector3(9000, 0, 0)}).is_empty(), "off the map")
	assert_true(ServerMatch.clean_team_event({"type": "ping", "pos": Vector3(NAN, 0, 0)}).is_empty())
	assert_true(ServerMatch.clean_team_event({"type": "results"}).is_empty(), "players can't send server events")


func test_team_event_spam_limit() -> void:
	var sm := ServerMatch.new()
	var allowed := 0
	for i in 10:
		if sm.allow_event(0, 1000 + i * 50):
			allowed += 1
	assert_eq(allowed, ServerMatch.EVENT_BURST, "a burst is cut off")
	assert_true(sm.allow_event(0, 1000 + ServerMatch.EVENT_WINDOW_MS + 10), "allowed again after the window")
	assert_true(sm.allow_event(1, 1000), "other players unaffected")
	sm.free()


func test_player_names_are_cleaned() -> void:
	assert_eq(NetService.clean_name("  Nova  "), "Nova")
	assert_eq(NetService.clean_name("<b>Big</b>\n\nName!!"), "bBigbName")
	assert_eq(NetService.clean_name("A    B"), "A B")
	assert_eq(NetService.clean_name("x".repeat(40)).length(), 16)
	assert_eq(NetService.clean_name(""), "Player")
	assert_eq(NetService.clean_name(null), "Player")
	assert_eq(NetService.clean_name("😀😀"), "Player")


func test_everyone_sees_reloads_first_aid_and_reviving() -> void:      # D-1611
	var a := PlayerScene.instantiate() as PlayerBody
	var b := PlayerScene.instantiate() as PlayerBody
	add_child(a)
	add_child(b)
	a.give_weapon(load(NetProtocol.WEAPON_PATHS["kestrel_ar"]))
	b.give_weapon(load(NetProtocol.WEAPON_PATHS["kestrel_ar"]))
	var idle := NetProtocol.encode_snapshot(1, 1, [a], 0, [], null).size()
	var w := a.current_weapon()
	w.reload_left = w.data.reload_time * 0.4
	var data := NetProtocol.encode_snapshot(1, 1, [a], 0, [], null)
	assert_eq(data.size(), idle + 3, "three bytes, only while busy")
	NetProtocol.apply_busy(b, NetProtocol.decode_snapshot(data).bodies[0])
	assert_near(b.current_weapon().reload_left, w.reload_left, w.data.reload_time * 0.03, "the reload is as far along")
	w.reload_left = 0.0
	for med: String in NetProtocol.MEDS:
		a.using_med = med
		a.use_left = float(ItemTable.MEDS[med].time) * 0.7
		NetProtocol.apply_busy(b, NetProtocol.decode_snapshot(NetProtocol.encode_snapshot(1, 1, [a], 0, [], null)).bodies[0])
		assert_eq(b.using_med, med)
		assert_near(b.med_progress(), 0.3, 0.03, med)
		assert_false(b.current_weapon().is_reloading())
	a.using_med = ""
	a.reviving = b
	NetProtocol.apply_busy(b, NetProtocol.decode_snapshot(NetProtocol.encode_snapshot(1, 1, [a], 0, [], null)).bodies[0])
	assert_true(b.helping() and b.using_med == "", "kneeling over a teammate")
	a.reviving = null
	NetProtocol.apply_busy(b, NetProtocol.decode_snapshot(NetProtocol.encode_snapshot(1, 1, [a], 0, [], null)).bodies[0])
	assert_false(b.helping(), "and up again")
	a.queue_free()
	b.queue_free()
