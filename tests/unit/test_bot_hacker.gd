extends "res://tests/test_case.gd"
## The bot hacker (DR-057 test plan, D-1104): solves every kind at a human pace from what a player sees, mostly
## within the layer's time (AC1: 10–40 s at base security), and its code deduction is real.


func _play(kind: String, level: int, seed: int) -> Dictionary:
	var s := HackSession.new()
	var panel := {"signal": "camera", "circuit": "alarm", "code": "vault", "frequency": "keycard"}[kind] as String
	s.setup(panel, level, seed)
	s.kinds = [kind] as Array[String]   # one layer of this kind
	s.layer = 0
	s.attempt = 0
	s._start_layer()
	var bot := BotHacker.new(seed, 0.7)
	var t := 0.0
	while not s.is_over() and t < 120.0:
		var m := bot.step(s, 1.0 / 30.0)
		if not m.is_empty():
			s.move(m)
		s.tick(1.0 / 30.0)
		t += 1.0 / 30.0
	return {"done": s.is_done(), "t": t, "restarts": s.attempt, "alarm": s.alarm}


func test_the_bot_solves_every_kind_in_human_time() -> void:
	for kind in HackPuzzle.KINDS:
		var times := []
		var fails := 0
		for seed in 25:
			var r := _play(kind, 0, seed + 1)
			if r.done and r.restarts == 0:
				times.append(r.t)
			else:
				fails += 1
		var avg: float = times.reduce(func(a, b): return a + b, 0.0) / maxf(times.size(), 1)
		print("  bot hacker %s level 0: %.1f s average, %d/25 over time or failed" % [kind, avg, fails])
		assert_true(fails <= 2, "%s: %d of 25 not solved in time" % [kind, fails])
		assert_between(avg, 3.0, 40.0, kind + " average time")


func test_code_deduction_is_real() -> void:
	assert_eq(BotHacker.all_codes(4).size(), 5040)
	assert_eq(BotHacker.feedback("1234", "1243"), Vector2i(2, 2))
	assert_eq(BotHacker.feedback("5678", "1234"), Vector2i(0, 0))
	var tries := []
	for seed in 30:
		var k := HackPuzzle.make("code", seed + 1, 0) as CodeCrackPuzzle
		var bot := BotHacker.new(seed)
		var s := HackSession.new()
		s.setup("vault", 0, 1)
		s.puzzle = k
		while not k.solved() and not k.failed:
			var m := bot.step(s, 10.0)
			if not m.is_empty():
				k.move(m)
		assert_true(k.solved(), "seed %d failed after %d tries" % [seed, k.history.size()])
		tries.append(k.history.size())
	print("  code crack: %.1f tries on average" % (tries.reduce(func(a, b): return a + b, 0) / float(tries.size())))


func test_the_bot_waits_while_paused() -> void:
	var s := HackSession.new()
	s.setup("camera", 0, 3)
	var bot := BotHacker.new(3)
	s.on_damaged()
	assert_eq(bot.step(s, 5.0), {})
