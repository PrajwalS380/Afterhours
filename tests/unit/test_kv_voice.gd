extends "res://tests/test_case.gd"
## Voices of a night (S-27): off means off, team and near, walls of silence, and what the server lets through.

func _voice() -> KvVoice:
	var v := KvVoice.new()
	v.ask_phone = false
	add_child(v)
	return v


func _talk(v: KvVoice, seconds := 0.4) -> void:
	var s := PackedFloat32Array()
	s.resize(int(VoiceCodec.RATE * seconds))
	for i in s.size():
		s[i] = sin(i * 0.2) * 0.4
	v._call.push_mic(s)


func _packet(how: int, num: int) -> PackedByteArray:
	var s := PackedFloat32Array()
	s.resize(VoiceCodec.FRAME)
	for i in s.size():
		s[i] = sin(i * 0.2) * 0.4
	var b := PackedByteArray([KvVoice.KIND, how, num])
	b.append_array(VoiceCodec.new().encode(s, 1))
	return b


func test_off_means_off() -> void:
	var v := _voice()
	var went: Array = []
	v.send = func(b: PackedByteArray) -> void: went.append(b)
	_talk(v)
	assert_eq(went.size(), 0, "the microphone is off until somebody touches it")
	v.next_mic()
	assert_eq(v.mic, KvVoice.TEAM)
	_talk(v)
	assert_true(went.size() >= 9, "40 ms pieces go out")
	assert_eq([went[0][0], went[0][1]], [KvVoice.KIND, KvVoice.TEAM])
	assert_true(went[0].size() <= KvVoice.MOST + 2, "and each fits")
	v.next_mic()
	assert_eq(v.mic, KvVoice.NEAR)
	v.next_mic()
	assert_eq(v.mic, KvVoice.OFF)
	var n := went.size()
	_talk(v)
	assert_eq(went.size(), n, "off again: nothing goes")
	v.set_mic(KvVoice.NEAR)
	v.notification(NOTIFICATION_APPLICATION_PAUSED)
	assert_eq(v.mic, KvVoice.OFF, "the game put away: nobody listens in")
	v.queue_free()


func test_alone_and_where_strangers_may_not_talk() -> void:
	var v := _voice()
	v.mates = false
	v.next_mic()
	assert_eq(v.mic, KvVoice.NEAR, "no team: off and near")
	v.next_mic()
	assert_eq(v.mic, KvVoice.OFF)
	v.open = false
	v.next_mic()
	assert_eq(v.mic, KvVoice.OFF, "nobody could hear it: it doesn't pretend")
	v.mates = true
	v.next_mic()
	assert_eq(v.mic, KvVoice.TEAM)
	v.next_mic()
	assert_eq(v.mic, KvVoice.OFF)
	v.queue_free()


func test_what_you_hear() -> void:
	var v := _voice()
	v.ear = KvVoice.NEAR
	v.hear(_packet(KvVoice.NEAR, 4))
	assert_eq(v.speaking(), [4])
	v.hush(4, true)
	assert_eq(v.speaking(), [], "silent")
	v.hear(_packet(KvVoice.TEAM, 4))
	assert_eq(v._mouths[4].frames.size(), 0, "in the team too")
	v.hush(4, false)
	v.ear = KvVoice.TEAM
	v.hear(_packet(KvVoice.NEAR, 5))
	assert_false(v._mouths.has(5), "only the team")
	v.hear(_packet(KvVoice.TEAM, 5))
	assert_true(v._mouths.has(5))
	v.ear = KvVoice.OFF
	v.hear(_packet(KvVoice.TEAM, 6))
	assert_false(v._mouths.has(6), "off is off")
	v.ear = KvVoice.NEAR
	for bad: PackedByteArray in [PackedByteArray(), PackedByteArray([KvVoice.KIND]), PackedByteArray([KvVoice.KIND, 2, 7, 1, 2]), _packet(9, 7)]:
		v.hear(bad)
	assert_false(v._mouths.has(7), "rubbish makes no mouth")
	for i in 40:
		v.hear(_packet(KvVoice.TEAM, 8))
	assert_true(v._mouths[8].frames.size() <= KvVoice.Mouth.LATE, "a line that stood still is not played late")
	v.queue_free()


func test_who_gets_it() -> void:
	assert_eq(KvVoice.passes(KvVoice.TEAM, true, 500.0, KvVoice.TEAM, true), KvVoice.TEAM, "the team, however far")
	assert_eq(KvVoice.passes(KvVoice.TEAM, false, 2.0, KvVoice.NEAR, true), KvVoice.OFF, "never the enemy beside you")
	assert_eq(KvVoice.passes(KvVoice.NEAR, false, 10.0, KvVoice.NEAR, true), KvVoice.NEAR, "near: enemies too")
	assert_eq(KvVoice.passes(KvVoice.NEAR, false, 40.0, KvVoice.NEAR, true), KvVoice.OFF)
	assert_eq(KvVoice.passes(KvVoice.NEAR, false, 10.0, KvVoice.TEAM, true), KvVoice.OFF, "who wants only the team")
	assert_eq(KvVoice.passes(KvVoice.NEAR, false, 10.0, KvVoice.NEAR, false), KvVoice.OFF, "the fallen don't tell where somebody hides")
	assert_eq(KvVoice.passes(KvVoice.NEAR, true, 90.0, KvVoice.NEAR, false), KvVoice.TEAM)
	assert_eq(KvVoice.passes(KvVoice.TEAM, true, 1.0, KvVoice.OFF, true), KvVoice.OFF)


func test_the_server_passes_it_on() -> void:
	KvSurviveNight.level = 1
	var h := KvSurviveHost.new()
	h.seed_ = 5
	add_child(h)
	var got: Array = []
	h.deliver = func(peer: int, b: PackedByteArray) -> void: got.append([peer, b])
	var who: Array = []
	for i in 3:
		var g := h.join(70 + i, "t%d" % i)
		who.append(g)
		g._heard = true                      # its night is built
		h.rules.people[g.id].team = "red" if i < 2 else "blue"
	who[2].body.global_position = who[0].body.global_position + Vector3(2, 0, 0)
	var said := _packet(KvVoice.NEAR, 0)
	said.remove_at(2)                        # a phone doesn't say who it is: the server knows
	h.pass_voice(who[0], said)
	assert_eq(got.map(func(x: Array) -> int: return x[0]), [71], "strangers' voices are shut here: only the team")
	assert_eq([got[0][1][1], got[0][1][2]], [KvVoice.TEAM, who[0].num])
	got.clear()
	h.near_voice = true
	h.pass_voice(who[0], said)
	assert_eq(got.size(), 2, "open: the one beside them as well")
	got.clear()
	h.wants(who[2], {"do": "ears", "v": 0})
	h.wants(who[1], {"do": "ears", "v": "x"})
	h.pass_voice(who[0], said)
	assert_eq(got.size(), 0, "ears shut, and rubbish shuts them")
	h.wants(who[1], {"do": "ears", "v": 1})
	who[1].peer = 0                          # the line has just fallen, and 0 would be "to everybody"
	h.pass_voice(who[0], said)
	assert_eq(got.size(), 0, "nobody hears what wasn't for them")
	who[1].peer = 71
	who[1]._heard = false
	h.pass_voice(who[0], said)
	assert_eq(got.size(), 0, "a phone that still builds the night hears nothing, so nobody can say it did")
	who[1]._heard = true
	for i in 60:
		h.pass_voice(who[0], said)
	assert_true(got.size() <= KvVoice.A_SECOND, "no phone may flood another")
	got.clear()
	var huge := said.duplicate()
	huge.resize(900)
	h.pass_voice(who[1], huge)
	h.pass_voice(who[1], PackedByteArray([KvVoice.KIND]))
	h.pass_voice(who[1], PackedByteArray([KvVoice.KIND, 7, 1, 1, 1]))
	assert_eq(got.size(), 0)
	for g: KvGuest in who:
		g.peer = 0
	KvSurvivor.far_m = 40.0
	h.queue_free()
	await get_tree().process_frame


func test_signs_on_the_screen() -> void:
	var s := KvScreen.new()
	add_child(s)
	s.set_anchors_preset(Control.PRESET_TOP_LEFT)
	s.size = Vector2(1600, 720)
	var v := _voice()
	s.voice = v
	s.mic_pressed.connect(v.next_mic)
	s.ear_pressed.connect(v.next_ear)
	s.finger_down(1, s.spot("mic"))
	s.finger_up(1, s.spot("mic"))
	assert_eq(v.mic, KvVoice.TEAM, "one touch and you speak")
	s.finger_down(1, s.spot("ear"))
	s.finger_up(1, s.spot("ear"))
	assert_eq(v.ear, KvVoice.TEAM, "near, team, off")
	v.next_ear()
	v.next_ear()
	v.hear(_packet(KvVoice.NEAR, 3))
	s.finger_down(1, s.spot("ear"))
	s._ear_at -= KvScreen.HOLD_MS + 50
	s._process(0.03)
	s.finger_up(1, s.spot("ear"))
	assert_true(s.voices_open, "held: who spoke")
	for set_ in KvButtons.SETS:
		s.places.set_ = set_
		for id: String in KvButtons.OF:
			for i in 5:
				var row := s.voice_row(i)
				var near := s.spot(id).clamp(row.position, row.end)
				if id not in ["feed", "map"] and set_ != 2:
					assert_true(near.distance_to(s.spot(id)) > s.rad(id) * 0.9, "layout %d: name %d lies on %s" % [set_, i, id])
				assert_true(Rect2(Vector2.ZERO, s.size).encloses(row), "on the screen")
	s.places.set_ = 0
	assert_eq(v.ear, KvVoice.NEAR, "and it doesn't switch")
	s.finger_down(2, s.voice_row(0).get_center())
	s.finger_up(2, s.voice_row(0).get_center())
	assert_true(v.silent.has(3), "two touches: silent")
	var told: Array = []
	v.tell = func(e: Dictionary) -> void: told.append(e.do)
	v.hush(3, false)
	s.finger_down(2, KvWhoSpoke.flag_of(s.voice_row(0)).get_center())
	s.finger_up(2, KvWhoSpoke.flag_of(s.voice_row(0)).get_center())
	assert_eq(told, ["hush", "report_voice"], "two touches: reported")
	assert_true(v.silent.has(3) and s.voices_open)
	s.finger_down(2, Vector2(400, 500))
	s.finger_up(2, Vector2(400, 500))
	assert_false(s.voices_open)
	v.queue_free()
	s.queue_free()


## LB-6: what is said out of step on a bad line is put in its place, twice is once, too late is left out.
func test_a_bad_line() -> void:
	var m := KvVoice.Mouth.new()
	var f := func(n: int) -> PackedFloat32Array: return PackedFloat32Array([n])
	for n: int in [65534, 0, 65535, 0, 2, 1]:
		m.take(f.call(n), n)
	assert_eq(m._seqs, [65534, 65535, 0, 1, 2], "in step again, over the end of the count too")
	assert_eq(m.frames.map(func(x: PackedFloat32Array) -> int: return int(x[0])), [65534, 65535, 0, 1, 2])
	assert_eq(m.late, 1, "the one that came twice")
	for i in 3:
		m._next()
	m.take(f.call(65535), 65535)
	assert_eq([m.frames.size(), m.late], [2, 2], "its time is over")
	m.quiet()
	m.take(f.call(40000), 40000)
	assert_eq(m.frames.size(), 1, "somebody who begins to count anew is heard")
	m.free()


func test_silent_for_good_and_a_cut_line() -> void:
	var v := _voice()
	var told: Array = []
	v.tell = func(e: Dictionary) -> void: told.append(e)
	v.hear(PackedByteArray([KvVoice.KIND, KvVoice.SILENT, 4, 9]))
	assert_eq(v.silent.keys(), [4, 9], "from another night")
	assert_eq(v.spoke(), [4, 9], "they stand in the list, so it can be taken back")
	v.hush(4, false)
	v.hear(PackedByteArray([KvVoice.KIND, KvVoice.SILENT, 4, 9]))
	assert_eq(v.silent.keys(), [9], "an older word from the server doesn't undo it")
	v.hear(_packet(KvVoice.TEAM, 4))
	assert_eq(v.speaking(), [4])
	v.report(4)
	v.report(4)
	assert_eq(told, [{"do": "hush", "n": 4, "on": false}, {"do": "report_voice", "n": 4}], "once, and the server makes them silent itself")
	assert_true(v.silent.has(4) and v.reported.has(4))
	assert_false(v.cut(), "nobody is there to hear you: nothing is cut")
	var l := KvSurviveLink.new()
	v.send = l.voice
	assert_true(v.cut())
	l.on = true
	assert_false(v.cut())
	l.free()
	v.queue_free()


func test_the_last_minute() -> void:
	var b := KvVoiceBook.new()
	b.passed("a", PackedByteArray([1, 2]), {"b": true}, 1000)
	assert_eq(b._kept, {}, "where nothing can be reported nothing is kept")
	var asked: Array = []
	var lost := [true]
	b.ask = func(what: String, p: Dictionary) -> Dictionary:
		asked.append([what, p])
		return {"lost": true} if lost[0] else {"ok": true}
	b.passed("a", PackedByteArray([1, 2]), {"b": true}, 1000)
	b.passed("a", PackedByteArray([3]), {"c": true}, 31000)
	b.passed("a", PackedByteArray([4]), {"b": true, "c": true}, 62000)
	b.passed("a", PackedByteArray([5]), {}, 62000)
	assert_eq(b.heard("b", "a", 61000).size(), 15, "two pieces, and not the one they didn't hear")
	assert_eq(b.heard("b", "a", 62001).size(), 7, "older than 60 s is gone")
	assert_eq(b.heard("c", "a", 62001).decode_u32(7), 31000, "with the pause between them")
	assert_false(b.report("d", "a", "t", 62001), "who heard nothing has nothing to report")
	assert_true(b.report("b", "a", "t", 62001))
	assert_false(b.hears("b", "a"))
	assert_true(b.hears("c", "a") and b.hears("a", "b"))
	b.step(1.0)
	assert_eq([asked.size(), b.waiting()], [1, 1], "no line to the brain: it waits")
	lost[0] = false
	b.step(1.0)
	assert_eq(b.waiting(), 1, "not at once again")
	b.step(6.0)
	assert_eq([asked.size(), b.waiting(), asked[1][1].by, asked[1][1].of, asked[1][1].parts], [2, 0, "b", "a", 1])
	b._forget(200000)
	assert_eq(b._kept, {}, "it runs out by itself")
	for i in 1500:
		var codec := PackedByteArray()
		codec.resize(246)
		b.passed("a", codec, {"c": true}, 300000 + i * 40)
	b.report("c", "a", "t", 360000)
	assert_eq(b.waiting(), 5, "a whole minute goes in parts")
	assert_true(b._waits.all(func(w: Array) -> bool: return str(w[1].data).length() <= 125000))


func test_lists_from_other_nights() -> void:
	var b := KvVoiceBook.new()
	b.ask = func(_w: String, p: Dictionary) -> Dictionary: return {"mine": [0.0, 9.0], "theirs": [1.0]} if p.others == ["b", "c"] else {"lost": true}
	await b.came("a", ["b", "a", "", "c"], "t")
	assert_eq([b.hears("a", "b"), b.hears("b", "a"), b.hears("a", "c"), b.hears("c", "a")], [false, true, true, false])
	b.left("a")
	assert_eq([b.hears("a", "b"), b.hears("c", "a")], [true, false], "their own list is read anew, the others' stays")
	await b.came("x", ["b"], "t")
	assert_true(b.hears("x", "b"), "the brain is away: they play")


func test_the_server_hushes_and_reports() -> void:
	KvSurviveNight.level = 1
	var h := KvSurviveHost.new()
	h.seed_ = 5
	h.tongues = KvVoiceBook.new()
	var asked: Array = []
	h.tongues.ask = func(what: String, p: Dictionary) -> Dictionary: asked.append([what, p]); return {"ok": true}
	add_child(h)
	var got: Array = []
	h.deliver = func(peer: int, b: PackedByteArray) -> void: got.append([peer, b])
	var who: Array = []
	for i in 3:
		var g := h.join(70 + i, "t%d" % i)
		who.append(g)
		g._heard = true                      # its night is built
		h.rules.people[g.id].team = "red"
	var said := _packet(KvVoice.TEAM, 0)
	said.remove_at(2)
	h.pass_voice(who[0], said)
	assert_eq(got.size(), 2)
	got.clear()
	h.wants(who[1], {"do": "hush", "n": who[0].num, "on": true})
	assert_eq(got, [[71, PackedByteArray([KvVoice.KIND, KvVoice.SILENT, who[0].num])]], "the phone is told who is silent")
	got.clear()
	h.pass_voice(who[0], said)
	assert_eq(got.map(func(x: Array) -> int: return x[0]), [72], "not sent at all to who doesn't want it")
	h.wants(who[1], {"do": "hush", "n": who[0].num, "on": false})
	h.rules.people[who[2].id].state = "out"
	h.wants(who[2], {"do": "report_voice", "n": who[0].num})
	h.wants(who[2], {"do": "report_voice", "n": who[0].num})
	for bad: Variant in ["x", null, INF, 999, who[2].num]:
		h.wants(who[2], {"do": "report_voice", "n": bad})
	while h.tongues.waiting() > 0:
		h.tongues.step(1.0)
	assert_eq(asked.map(func(a: Array) -> String: return a[0]), ["kv_voice_hush", "kv_voice_hush", "kv_voice_report"], "who is out may report, and once is enough")
	got.clear()
	h.pass_voice(who[0], said)
	assert_eq(got.map(func(x: Array) -> int: return x[0]), [71])
	for g: KvGuest in who:
		g.peer = 0
	KvSurvivor.far_m = 40.0
	h.queue_free()
	await get_tree().process_frame
