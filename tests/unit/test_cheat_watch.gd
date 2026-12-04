extends "res://tests/test_case.gd"
## SAF-016 (D-1053): the game server's cheat flags. Flags only, for a moderator; the limits allow for ping.

const PlayerScene := preload("res://game/actors/player.tscn")


func _body(name_s := "P") -> PlayerBody:
	var b: PlayerBody = PlayerScene.instantiate()
	b.display_name = name_s
	add_child(b)
	b.give_weapon(load("res://game/data/weapons/kestrel_ar.tres"))
	return b


func _cmd(tick: int, yaw: float, view_tick: int) -> InputCommand:
	var c := InputCommand.new()
	c.tick = tick
	c.yaw = yaw
	c.view_tick = view_tick
	return c


func test_real_time_commands_are_fine_and_double_speed_is_flagged() -> void:
	var w := CheatWatch.new()
	var honest := _body("Honest")
	var fast := _body("Fast")
	for i in 30 * 12:
		w.tick(1.0 / 30.0)
		w.on_received(honest, i)
		w.on_received(fast, i * 2)
	assert_false(w.flags.has(honest), "30 commands a second is normal")
	assert_true(w.flags.has(fast), "60 a second is a speed hack")
	assert_eq(w.flags[fast][0].kind, "movement")
	assert_true(float(w.flags[fast][0].value) > 1.9)
	honest.queue_free()
	fast.queue_free()


func test_high_ping_gets_more_room() -> void:
	var w := CheatWatch.new()
	var b := _body()
	# 600 ms round trip: the limit becomes 1.25 + 0.6.
	w.on_command(b, _cmd(1, 0.0, 0), null, 21)
	for i in 30 * 11:
		w.tick(1.0 / 30.0)
		w.on_received(b, int(i * 1.5))   # a burst after a lag spike looks like 1.5× for a while
	assert_false(w.flags.has(b), "lag is not cheating")
	b.queue_free()


func test_aim_snaps_flag_only_when_repeated_and_followed_by_hits() -> void:
	var w := CheatWatch.new()
	var b := _body()
	var prev := _cmd(1, 0.0, 0)
	for n in 3:
		w.tick(1.0)
		var snap := _cmd(2 + n, PI if n % 2 == 0 else 0.0, 0)   # 180° in one tick
		w.on_command(b, snap, prev, 2 + n)
		prev = snap
		if n < 2:
			assert_false(w.flags.has(b), "one or two snaps are a lucky flick")
		w.on_bullet(b, true)
	assert_true(w.flags.has(b) and w.flags[b][0].kind == "aim_snap", "three snap-and-hits in 20 s")
	var w2 := CheatWatch.new()
	prev = _cmd(1, 0.0, 0)
	for n in 5:
		w2.tick(1.0)
		var snap := _cmd(2 + n, PI if n % 2 == 0 else 0.0, 0)
		w2.on_command(b, snap, prev, 2 + n)
		prev = snap
		w2.on_bullet(b, false)       # turning fast and missing is not an aimbot
	assert_false(w2.flags.has(b))
	var w3 := CheatWatch.new()
	prev = _cmd(1, 0.0, 0)
	for n in 5:
		w3.tick(1.0)
		var turn := _cmd(2 + n, prev.yaw + deg_to_rad(60.0), 0)   # a fast swipe, but human
		w3.on_command(b, turn, prev, 2 + n)
		prev = turn
		w3.on_bullet(b, true)
	assert_false(w3.flags.has(b))
	b.queue_free()


func test_fire_rate_above_the_weapon_is_flagged_once_per_burst() -> void:
	var w := CheatWatch.new()
	var b := _body()
	var per_s := b.current_weapon().data.rpm / 60.0
	for i in int(per_s):
		w.on_bullet(b, false)
	assert_false(w.flags.has(b), "the gun's own rate")
	for i in int(per_s):
		w.on_bullet(b, false)
	assert_true(w.flags.has(b) and w.flags[b][0].kind == "fire_rate")
	b.queue_free()


func test_flags_are_capped_and_only_ticket_holders_are_reported() -> void:
	var w := CheatWatch.new()
	var human := _body("Human")
	var bot := _body("Bot")
	for i in 20:
		w._flag(human, "movement", 2.0, 1.3)
		w._flag(bot, "movement", 2.0, 1.3)
	assert_eq((w.flags[human] as Array).size(), CheatWatch.MAX_FLAGS_PER_KIND)
	var out := w.payloads("lc-1-ab", "tok", {human: "ticket.sig"})
	assert_eq(out.size(), 1, "bots and players without a ticket are never reported")
	assert_eq(out[0].ticket, "ticket.sig")
	assert_eq(out[0].match_id, "lc-1-ab")
	var f: Dictionary = out[0].flags[0]
	assert_eq(f.keys().size(), 5)
	for k in ["kind", "value", "limit", "ping_ms", "at_s"]:
		assert_true(f.has(k), "the fields Nakama's cheat_flag keeps: " + k)
	human.queue_free()
	bot.queue_free()
