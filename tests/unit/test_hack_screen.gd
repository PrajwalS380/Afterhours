extends "res://tests/test_case.gd"
## The hacker's deck (DR-057 part 2, D-1101): taps become moves, every target is thumb-sized and on screen in portrait
## and landscape, nothing secret is drawn, and the practice page can be played to the end with taps alone.

const Solver := preload("res://tests/unit/test_hacking.gd")


func _deck(sz: Vector2, kind: String, level := 1) -> Array:
	var s := HackSession.new()
	var panel := {"signal": "camera", "circuit": "alarm", "code": "vault", "frequency": "keycard"}[kind] as String
	s.setup(panel, level, 5)
	var d := HackScreen.new()
	add_child(d)
	d.set_anchors_preset(Control.PRESET_TOP_LEFT)
	d.size = sz
	d.move_requested.connect(func(m: Dictionary) -> void:
		s.move(m)
		d.show_view(s.public_view()))
	d.show_view(s.public_view())
	return [s, d]


func _centre(d: HackScreen, name: String) -> Vector2:
	d._build_rects()
	assert_true(d._rects.has(name), name)
	return (d._rects[name] as Rect2).get_center()


func test_every_target_is_thumb_sized_and_on_screen() -> void:
	for sz in [Vector2(1280, 720), Vector2(720, 1280), Vector2(960, 540), Vector2(540, 960)]:
		for kind in ["signal", "circuit", "code", "frequency"]:
			var pair := _deck(sz, kind, 3)
			var d: HackScreen = pair[1]
			d._build_rects()
			for name in d._rects:
				var r: Rect2 = d._rects[name]
				assert_true(Rect2(Vector2.ZERO, sz).encloses(r), "%s %s %s off screen" % [sz, kind, name])
				if not str(name).begins_with("cell:"):
					assert_true(r.size.x >= 55.9 and r.size.y >= 55.9, "%s %s %s too small: %s" % [sz, kind, name, r.size])
				else:
					assert_true(r.size.x >= 40.0, "%s %s cells too small: %s" % [sz, kind, r.size])
			d.queue_free()


func test_taps_become_moves() -> void:
	var pair := _deck(Vector2(720, 1280), "signal")
	var s: HackSession = pair[0]
	var d: HackScreen = pair[1]
	var p := s.puzzle as SignalMatchPuzzle
	var before := p.dials[0]
	d.tap(_centre(d, "dial:0:1"))
	assert_eq(p.dials[0], posmod(before + 1, SignalMatchPuzzle.STEPS))
	d.tap(_centre(d, "dial:0:-1"))
	assert_eq(p.dials[0], before)
	d.queue_free()
	pair = _deck(Vector2(1280, 720), "code")
	s = pair[0]
	d = pair[1]
	var k := s.puzzle as CodeCrackPuzzle
	for ch in k.secret_for_tests():
		d.tap(_centre(d, "key:" + ch))
	d.tap(_centre(d, "key:" + k.secret_for_tests()[0]))   # repeats are ignored
	assert_eq(d._entry, k.secret_for_tests())
	d.tap(_centre(d, "key:ok"))
	assert_true(s.is_done(), "a one-layer vault opens with the right code")
	d.queue_free()
	pair = _deck(Vector2(1280, 720), "frequency")
	s = pair[0]
	d = pair[1]
	d._build_rects()
	d.tap((d._rects["slider"] as Rect2).position + Vector2(28, 40))
	assert_near((s.puzzle as FrequencyPuzzle).tuner, 0.0, 0.01)
	d.queue_free()
	pair = _deck(Vector2(1280, 720), "circuit")
	s = pair[0]
	d = pair[1]
	for m in (s.puzzle as CircuitPuzzle).solution_moves():
		d.tap(_centre(d, "cell:%d" % int(m.cell)))
	assert_true(s.layer >= 1, "the circuit can be solved with taps")
	d.queue_free()


func test_paused_deck_sends_nothing_and_hint_and_close_signal() -> void:
	var pair := _deck(Vector2(1280, 720), "signal")
	var s: HackSession = pair[0]
	var d: HackScreen = pair[1]
	var sent := []
	d.move_requested.connect(func(m: Dictionary) -> void: sent.append(m))
	s.on_damaged()
	d.show_view(s.public_view())
	d.tap(_centre(d, "dial:0:1"))
	assert_eq(sent, [], "no moves while under fire")
	var asked := []
	d.hint_requested.connect(func() -> void: asked.append(1))
	d.closed.connect(func() -> void: asked.append(2))
	d.tap(_centre(d, "hint"))
	d.tap(_centre(d, "close"))
	assert_eq(asked, [1, 2])
	d.queue_free()


func test_drawing_every_kind_works_and_draws_no_secret() -> void:
	for kind in ["signal", "circuit", "code", "frequency"]:
		var pair := _deck(Vector2(1280, 720), kind, 2)
		var d: HackScreen = pair[1]
		d.show_hint((pair[0] as HackSession).puzzle.hint())
		d.queue_redraw()
		await get_tree().process_frame
		assert_false(JSON.stringify(d.view).contains("_code") or JSON.stringify(d.view).contains("_freq"), kind)
		d.queue_free()


func test_practice_page_plays_to_the_end() -> void:
	var p := HackPracticeScreen.new()
	add_child(p)
	p.panel = "vault"
	p.security = 0
	p.start_hack()
	assert_true(p.deck != null)
	var k := p.session.puzzle as CodeCrackPuzzle
	var code := k.secret_for_tests()
	for ch in code:
		p.deck.tap(_centre(p.deck, "key:" + ch))
	p.deck.tap(_centre(p.deck, "key:ok"))
	assert_true(p.last_result.get("done", false))
	p.queue_free()
