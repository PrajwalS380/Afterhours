extends "res://tests/test_case.gd"
## Hacking puzzles (DR-057 AC1–AC5; D-1100): every generated puzzle can be solved at every level (many seeds), wrong
## and odd moves are refused, no secret is in what the phone sees, damage pauses, a knockdown costs one layer, gear
## gives time or a hint and never solves.


## Solves any puzzle the way a careful player would (the headless bot hacker uses the same).
static func solve(p: HackPuzzle) -> int:
	var steps := 0
	match p.kind:
		"signal":
			var s := p as SignalMatchPuzzle
			for i in s.dials.size():
				while s.dials[i] != s.targets[i] and steps < 200:
					s.move({"dial": i, "dir": 1})
					steps += 1
		"circuit":
			for m in (p as CircuitPuzzle).solution_moves():
				p.move(m)
				steps += 1
		"code":
			var c := p as CodeCrackPuzzle
			c.move({"guess": c.secret_for_tests()})
			steps = 1
		"frequency":
			var f := p as FrequencyPuzzle
			f.move({"pos": f.frequency_for_tests()})
			while not f.solved() and steps < 400:
				f.move({"pos": f.frequency_for_tests()})
				f.tick(1.0 / 30.0)
				steps += 1
	return steps


func test_every_puzzle_is_solvable_at_every_level() -> void:
	var bad := []
	for kind in HackPuzzle.KINDS:
		for level in 4:
			for seed in 150:
				var p := HackPuzzle.make(kind, seed + 1, level)
				if p.solved():
					bad.append("%s/%d/%d starts solved" % [kind, level, seed])
					continue
				solve(p)
				if not p.solved():
					bad.append("%s/%d/%d" % [kind, level, seed])
	assert_eq(bad.slice(0, 5), [], "%d unsolvable" % bad.size())


func test_same_seed_same_puzzle_and_levels_get_harder() -> void:
	var a := HackPuzzle.make("circuit", 42, 1).public_view()
	assert_eq(a, HackPuzzle.make("circuit", 42, 1).public_view())
	assert_eq((HackPuzzle.make("circuit", 42, 0) as CircuitPuzzle).size, 5)
	assert_eq((HackPuzzle.make("circuit", 42, 3) as CircuitPuzzle).size, 7)
	assert_eq((HackPuzzle.make("signal", 1, 0) as SignalMatchPuzzle).dials.size(), 3)
	assert_eq((HackPuzzle.make("signal", 1, 3) as SignalMatchPuzzle).dials.size(), 5)
	assert_eq((HackPuzzle.make("code", 1, 2) as CodeCrackPuzzle).length, 5)
	assert_true(HackPuzzle.make("frequency", 1, 3).time_limit() < HackPuzzle.make("frequency", 1, 0).time_limit())
	assert_true((HackPuzzle.make("frequency", 1, 3) as FrequencyPuzzle).window() < (HackPuzzle.make("frequency", 1, 0) as FrequencyPuzzle).window())
	assert_eq(HackPuzzle.make("nope", 1, 0), null)


func test_bad_moves_are_refused() -> void:
	var s := HackPuzzle.make("signal", 3, 0)
	assert_false(s.move({"dial": 9, "dir": 1}))
	assert_false(s.move({"dial": 0, "dir": 3}))
	assert_false(s.move({"dial": "0", "dir": 1}))
	var c := HackPuzzle.make("circuit", 3, 0) as CircuitPuzzle
	assert_false(c.move({"cell": -1}))
	assert_false(c.move({"cell": 999}))
	var blocked := c.tiles.find(CircuitPuzzle.BLOCK)
	if blocked >= 0:
		assert_false(c.move({"cell": blocked}), "a burnt-out node can't turn")
	var k := HackPuzzle.make("code", 3, 0) as CodeCrackPuzzle
	for g in ["123", "12345", "abcd", "1123", "-123"]:
		assert_false(k.move({"guess": g}), g)
	assert_eq(k.history.size(), 0, "refused guesses cost no tries")
	var f := HackPuzzle.make("frequency", 3, 0)
	assert_false(f.move({"pos": "x"}))
	assert_true(f.move({"pos": 7.0}))
	assert_eq((f as FrequencyPuzzle).tuner, 1.0, "clamped")


func test_code_feedback_and_running_out_of_tries() -> void:
	var k := HackPuzzle.make("code", 9, 0) as CodeCrackPuzzle
	var code := k.secret_for_tests()
	var swapped := code[1] + code[0] + code.substr(2)
	k.move({"guess": swapped})
	assert_eq(k.history[0].exact, 2)
	assert_eq(k.history[0].near, 2)
	var wrong := ""
	for d in "0123456789":
		if not code.contains(d) and wrong.length() < 4:
			wrong += d
	while not k.failed:
		k.move({"guess": wrong})
	assert_eq(k.history.size(), k.tries)
	assert_false(k.move({"guess": code}), "no more guesses after failing")
	assert_false(k.solved())


func test_the_phone_never_sees_a_secret() -> void:
	var k := HackPuzzle.make("code", 5, 1) as CodeCrackPuzzle
	var v := JSON.stringify(k.public_view())
	assert_false(v.contains("_code") or v.contains(k.secret_for_tests()), v)
	var f := HackPuzzle.make("frequency", 5, 1) as FrequencyPuzzle
	assert_false(f.public_view().has("freq") or f.public_view().has("_freq"))
	assert_false(JSON.stringify(HackPuzzle.make("circuit", 5, 1).public_view()).contains("solution"))


func test_hints_narrow_but_never_solve() -> void:
	for kind in HackPuzzle.KINDS:
		var p := HackPuzzle.make(kind, 11, 1)
		var h := p.hint()
		assert_false(h.is_empty(), kind)
		assert_false(p.solved(), kind + ": a hint changes nothing")
	var k := HackPuzzle.make("code", 11, 1) as CodeCrackPuzzle
	var h := k.hint()
	assert_eq(str(h.digit), k.secret_for_tests()[int(h.place)])


func test_session_layers_pause_knockdown_and_gear() -> void:
	assert_eq(HackSession.kinds_for("vault", 0, 1).size(), 1)
	assert_eq(HackSession.kinds_for("vault", 3, 1).size(), 3)
	assert_eq(HackSession.kinds_for("vault", 3, 1)[0], "code", "a vault timer starts with a code")
	var s := HackSession.new()
	s.setup("camera", 3, 7)
	var base := s.time_left
	var done := []
	s.done.connect(func() -> void: done.append(1))
	solve(s.puzzle)
	s.move({})          # any move re-checks; a solved layer moves on at once
	s.tick(0.0)
	assert_eq(s.layer, 1, "layer 1 broken")
	s.on_damaged()
	assert_true(s.public_view().paused)
	var before := s.time_left
	assert_false(s.move({"pos": 0.5, "dial": 0, "dir": 1, "cell": 0, "guess": "1234"}), "no moves while paused")
	s.tick(1.0)
	assert_eq(s.time_left, before, "the clock waits while the hacker is hit")
	s.tick(1.0)
	s.on_knocked_down()
	assert_eq(s.layer, 1, "a knockdown costs the current layer only")
	assert_eq(s.attempt, 1)
	while not s.is_done():
		solve(s.puzzle)
		s.tick(0.0)
	assert_eq(done, [1])
	assert_true(s.public_view().done and not s.public_view().has("puzzle"))
	var geared := HackSession.new()
	geared.setup("camera", 3, 7, {"deck": true, "decoder": true})
	assert_near(geared.time_left, base * HackSession.DECK_TIME, 0.01, "a deck gives more time")
	assert_false(geared.use_hint().is_empty())
	assert_eq(geared.use_hint(), {}, "one hint per layer")
	assert_false(geared.puzzle.solved())


func test_running_out_of_time_restarts_the_layer_and_a_failed_code_raises_the_alarm() -> void:
	var s := HackSession.new()
	s.setup("keycard", 0, 3)
	var first := s.puzzle.public_view()
	s.tick(s.time_left + 0.1)
	assert_eq(s.layer, 0)
	assert_eq(s.attempt, 1, "a fresh puzzle for the same layer")
	var v := HackSession.new()
	v.setup("vault", 0, 3)
	var alarms := []
	v.alarm_raised.connect(func() -> void: alarms.append(1))
	var k := v.puzzle as CodeCrackPuzzle
	var wrong := ""
	for d in "0123456789":
		if not k.secret_for_tests().contains(d) and wrong.length() < 4:
			wrong += d
	while not v.is_over():
		v.move({"guess": wrong})
	assert_true(v.alarm)
	assert_eq(alarms, [1])
