extends "res://tests/test_case.gd"
## SAF-016 AC2 (L-8): the game server flags impossible movement, fire rate and aim snaps, allowing for ping.
## Fair play gives no flags (the LAST CALL sims also watch every bot and fail on any flag).

const PlayerScene := preload("res://game/actors/player.tscn")


func _body() -> PlayerBody:
	var floor_body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(400, 1, 400)
	shape.shape = box
	floor_body.add_child(shape)
	floor_body.position.y = -0.5
	add_child(floor_body)
	var b: PlayerBody = PlayerScene.instantiate()
	add_child(b)
	b.global_position = Vector3(0, 0.1, 0)
	return b


func _cmd(move := Vector2.ZERO, yaw := 0.0, pitch := 0.0) -> InputCommand:
	var c := InputCommand.new()
	c.move = move
	c.yaw = yaw
	c.pitch = pitch
	return c


func _kinds(w: CheatWatch, b: Object) -> Array:
	return (w.flags.get(b, []) as Array).map(func(f: Dictionary) -> String: return f.kind)


## Feeds `seconds` of ticks; `each` (tick) -> InputCommand.
func _play(w: CheatWatch, b: PlayerBody, seconds: float, each: Callable, apply := true) -> void:
	for i in int(seconds * 30):
		var c: InputCommand = each.call(i)
		w.on_command_received(b, c, i / 30.0)
		if apply:
			b.apply_command(c, 1.0 / 30.0)
		w.on_tick(b, c, i, i / 30.0, 1.0 / 30.0)


func test_fair_sprinting_and_turning_gives_no_flags() -> void:
	var w := CheatWatch.new()
	var b := _body()
	_play(w, b, 4.0, func(i: int) -> InputCommand:
		var c := _cmd(Vector2(0, 1), i * 0.1)        # sprint forward while turning 170°/s
		c.buttons = InputCommand.Flag.SPRINT
		return c)
	assert_eq(w.count(), 0, "fair play: no flags")
	b.queue_free()


func test_teleporting_is_a_movement_flag() -> void:
	var w := CheatWatch.new()
	var b := _body()
	_play(w, b, 2.0, func(i: int) -> InputCommand:
		b.global_position.x += 1.0                 # 30 m/s, no legal move does that
		return _cmd(), false)
	assert_true(_kinds(w, b).has("movement"))
	var f: Dictionary = w.flags[b][0]
	assert_true(float(f.value) > float(f.limit), "value and the limit it broke")
	b.queue_free()


func test_command_flood_is_flagged_but_lag_bursts_are_not() -> void:
	var w := CheatWatch.new()
	var b := _body()
	for i in 100:                                  # 3+ s, phone sends 2 commands per tick ("speed hack")
		w.on_command_received(b, _cmd(), i / 30.0)
		w.on_command_received(b, _cmd(), i / 30.0)
		w.on_tick(b, _cmd(), i, i / 30.0, 1.0 / 30.0)
	assert_true(_kinds(w, b).has("movement"), "double rate flagged")
	var fair := CheatWatch.new()
	for i in 100:                                  # 1 s frozen, then the 30 late commands arrive at once
		if i == 45:
			for k in 30:
				fair.on_command_received(b, _cmd(), i / 30.0)
		elif i < 15 or i > 45:
			fair.on_command_received(b, _cmd(), i / 30.0)
		fair.on_tick(b, _cmd(), i, i / 30.0, 1.0 / 30.0)
	assert_eq(fair.count(), 0, "a lag spike's burst averages out")
	b.queue_free()


func test_impossible_stick_is_flagged_once() -> void:
	var w := CheatWatch.new()
	var b := _body()
	for i in 5:
		w.on_command_received(b, _cmd(Vector2(3, 0)), 0.0)
	assert_eq(_kinds(w, b), ["movement"], "once per match")
	w.on_command_received(b, _cmd(Vector2(1, 1)), 0.0)
	var w2 := CheatWatch.new()
	w2.on_command_received(b, _cmd(Vector2(1, 1)), 0.0)
	assert_eq(w2.count(), 0, "a raw keyboard diagonal is fine")
	b.queue_free()


func test_fire_rate_over_the_weapon_rpm_is_flagged() -> void:
	var w := CheatWatch.new()
	var b := _body()
	b.give_weapon(load("res://game/data/weapons/vesper9.tres"))
	var ws: WeaponState = b.weapons[0]
	var per_s := ws.data.rpm / 60.0
	for i in 60:                                   # 2 s at 3× the weapon's rpm
		if i % 10 == 0:
			ws.shots_fired += int(ceil(per_s * 3.0 / 3.0))
		w.on_tick(b, _cmd(), i, i / 30.0, 1.0 / 30.0)
	assert_true(_kinds(w, b).has("fire_rate"))
	var fair := CheatWatch.new()
	var acc := 0.0
	for i in 60:                                   # exactly the rpm
		acc += per_s / 30.0
		while acc >= 1.0:
			ws.shots_fired += 1
			acc -= 1.0
		fair.on_tick(b, _cmd(), i, i / 30.0, 1.0 / 30.0)
	assert_eq(fair.count(), 0, "full-auto at the weapon's rpm is fair")
	b.queue_free()


func test_repeated_aim_snaps_onto_players_are_flagged() -> void:
	var w := CheatWatch.new()
	var b := _body()
	var yaw := 0.0
	var t := 0
	for n in 3:                                    # three 150° one-tick snaps, each followed by a hit
		w.on_tick(b, _cmd(Vector2.ZERO, yaw), t, t / 30.0, 1.0 / 30.0)
		t += 1
		yaw = wrapf(yaw + deg_to_rad(150.0), -PI, PI)
		w.on_tick(b, _cmd(Vector2.ZERO, yaw), t, t / 30.0, 1.0 / 30.0)
		w.on_hit_player(b, t + 1, t / 30.0)
		if n < 2:
			assert_eq(w.count(), 0, "one or two fast flicks can be human")
		t += 30
	assert_eq(_kinds(w, b), ["aim_snap"])
	var fair := CheatWatch.new()
	for i in 60:                                   # a fast but human 600°/s turn, hitting all along
		fair.on_tick(b, _cmd(Vector2.ZERO, i * deg_to_rad(20.0)), i, i / 30.0, 1.0 / 30.0)
		fair.on_hit_player(b, i, i / 30.0)
	assert_eq(fair.count(), 0)
	var late := CheatWatch.new()
	for n in 4:                                    # snaps without a hit soon after: not flagged
		late.on_tick(b, _cmd(Vector2.ZERO, 0.0), n * 40, 0.0, 1.0 / 30.0)
		late.on_tick(b, _cmd(Vector2.ZERO, PI * 0.9), n * 40 + 1, 0.0, 1.0 / 30.0)
		late.on_hit_player(b, n * 40 + 20, 0.0)
	assert_eq(late.count(), 0)
	b.queue_free()


func test_ping_is_estimated_and_kept_with_each_flag() -> void:
	var w := CheatWatch.new()
	var b := _body()
	for i in 60:
		w.note_view(b, 100 + i, 100 + i - 6)       # the phone sees snapshots 6 ticks old = 200 ms round trip
	w.on_command_received(b, _cmd(Vector2(5, 0)), 12.0)
	var f: Dictionary = w.flags[b][0]
	assert_true(absi(int(f.ping_ms) - 200) <= 5, "ping kept for moderators")
	assert_eq(int(f.at_s), 12)
	b.queue_free()


func test_requests_only_for_ticket_holders_in_chunks_of_20() -> void:
	var w := CheatWatch.new()
	var human := Node.new()
	var bot := Node.new()
	for i in 25:
		w._flag(human, ["movement", "fire_rate", "aim_snap"][i % 3], 2.0, 1.0, i)
	w._flag(bot, "movement", 2.0, 1.0, 0)
	assert_eq(w.count(), 26)
	var out := w.payloads("lc-1-abc", "tok", {human: "ticket-1"})
	assert_eq(out.size(), 2, "25 flags = 2 requests (the RPC takes 20)")
	assert_eq((out[0].flags as Array).size(), 20)
	assert_eq(str(out[0].ticket), "ticket-1")
	assert_eq(str(out[0].match_id), "lc-1-abc")
	assert_false(JSON.stringify(out).contains("pos"), "no positions or names")
	human.free()
	bot.free()


func test_at_most_ten_flags_per_kind() -> void:
	var w := CheatWatch.new()
	var n := Node.new()
	for i in 30:
		w._flag(n, "movement", 2.0, 1.0, i)
	assert_eq(w.count(), CheatWatch.MAX_FLAGS_PER_KIND)
	n.free()


func test_server_counts_only_hits_on_enemies() -> void:
	var a := _body()
	var c := _body()
	a.team = 0
	c.team = 1
	var hb := Hitbox.new()
	hb.target = c
	assert_true(ServerMatch.hits_enemy(a, {"hit": true, "collider": hb}))
	c.team = 0
	assert_false(ServerMatch.hits_enemy(a, {"hit": true, "collider": hb}), "teammate")
	assert_false(ServerMatch.hits_enemy(a, {"hit": false, "collider": null}))
	hb.free()
	a.queue_free()
	c.queue_free()
