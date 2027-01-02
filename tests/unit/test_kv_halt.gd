extends "res://tests/test_case.gd"
## A phone that hangs for a moment made no step meanwhile. Its body on the server ends where the phone's ends, to the centimetre.

const DT := 1.0 / 30.0
const AT := Vector3(0, 700, 0)


func _floor() -> StaticBody3D:
	var s := StaticBody3D.new()
	var c := CollisionShape3D.new()
	c.shape = BoxShape3D.new()
	c.shape.size = Vector3(300, 1, 300)
	s.add_child(c)
	s.position = AT - Vector3(0, 0.5, 0)
	add_child(s)
	return s


func _step(tick: int) -> InputCommand:
	var c := InputCommand.new()
	c.tick = tick
	c.move = Vector2(0, 1)
	c.buttons = InputCommand.Flag.SPRINT
	return c


## How far somebody runs in 70 steps when nothing is heard for `gap` ticks after the 40th.
func _runs(body: PlayerBody, hears: Callable, tick: Callable, gap: int) -> Vector3:
	body.global_position = AT + Vector3(0, 0.02, 0)
	body.velocity = Vector3.ZERO
	await get_tree().physics_frame
	var from := body.global_position
	for i in range(1, 71):
		if i == 41:
			for k in gap:
				tick.call()
				await get_tree().physics_frame
		hears.call(_step(i))
		tick.call()
		await get_tree().physics_frame
	return body.global_position - from


func test_in_a_survival_night() -> void:
	var s := _floor()
	KvSurviveNight.level = 1
	var h := KvSurviveHost.new()
	h.seed_ = 5
	add_child(h)
	h.set_physics_process(false)
	var far := []
	for gap: int in [0, 25, 70]:
		var g: KvGuest = h.join(77 + gap, "t%d" % gap)
		g.peer = 0
		g.set_physics_process(false)
		var hears := func(c: InputCommand) -> void: g.packet(NetProtocol.encode_commands([c] as Array[InputCommand]))
		far.append(await _runs(g.body, hears, g._commands.bind(DT), gap))
		assert_eq(g.ack, 70)
	assert_true(far[0].length() > 8.0, "they ran: %s" % far[0])
	assert_true(far[1].distance_to(far[0]) < 0.03, "0.8 s: %.2f m apart" % far[1].distance_to(far[0]))
	assert_true(far[2].distance_to(far[0]) < 0.03, "2.3 s: %.2f m apart" % far[2].distance_to(far[0]))
	KvSurvivor.far_m = 40.0
	h.queue_free()
	s.queue_free()
	await get_tree().process_frame


func test_in_a_shared_night() -> void:
	var s := _floor()
	var i := KvIsland.new()
	i.in_street = true
	get_tree().root.add_child(i)
	i.set_physics_process(false)
	var far := []
	for gap: int in [0, 25]:
		var g := i._seat(0, "")
		g.peer = 5 + gap                     # not a bot. Nothing is sent: this test drives _apply itself
		i._by_peer[g.peer] = g
		var hears := func(c: InputCommand) -> void: i._packet(g.peer, NetProtocol.encode_commands([c] as Array[InputCommand]))
		far.append(await _runs(g.body, hears, i._apply.bind(g, DT), gap))
		assert_eq(g.ack, 70, "no step is thrown away as an old one")
		g.peer = 0
	assert_true(far[1].distance_to(far[0]) < 0.03, "%.2f m apart" % far[1].distance_to(far[0]))
	i.queue_free()
	s.queue_free()
	await get_tree().process_frame


## Caught in the middle of a leap: it goes on, and ends where the phone's ends.
func test_a_leap_goes_on() -> void:
	var s := _floor()
	var far := []
	for gap: int in [0, 30]:
		var w := KvWalker.new()              # a fresh one: out of breath one runs slower
		add_child(w)
		w.set_physics_process(false)
		var b := w.body
		var h := KvHalt.new()
		b.global_position = AT + Vector3(0, 0.02, 0)
		b.velocity = Vector3.ZERO
		await get_tree().physics_frame
		for i in range(1, 91):
			if i == 46:
				assert_true(b.global_position.y > AT.y + 0.2, "in the air: %.2f" % (b.global_position.y - AT.y))
				for k in gap:
					h.stand(b, 0.0, DT)
					await get_tree().physics_frame
				h.over(b)
			var c := _step(i)
			if i in [40, 41]:
				c.buttons |= InputCommand.Flag.JUMP
			b.apply_command(c, DT)
			await get_tree().physics_frame
		far.append(b.global_position)
		w.queue_free()
	assert_true(far[1].distance_to(far[0]) < 0.05, "%s and %s" % far)
	s.queue_free()
	await get_tree().process_frame


func test_nobody_hangs_in_the_air_for_a_lost_line() -> void:
	var s := _floor()
	var w := KvWalker.new()
	add_child(w)
	w.set_physics_process(false)
	var b := w.body
	b.global_position = AT + Vector3(0, 2.5, 0)
	await get_tree().physics_frame
	var h := KvHalt.new()
	for i in KvHalt.HANGS + 40:
		if i == KvHalt.HANGS - 2:
			assert_true(b.global_position.y > AT.y + 2.0, "they wait a moment")
		h.stand(b, 0.0, DT)
		await get_tree().physics_frame
	assert_true(b.global_position.y < AT.y + 0.1, "on the ground: %.2f" % (b.global_position.y - AT.y))
	var at := b.global_position
	h.over(b)
	assert_eq(b.global_position, at)
	w.queue_free()
	s.queue_free()
	await get_tree().process_frame
