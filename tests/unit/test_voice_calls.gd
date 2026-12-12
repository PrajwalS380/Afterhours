extends "res://tests/test_case.gd"
## Voice calls (PHN-004, D-1199): codec, the audio path, the call screen and the ring watcher, against fakes.


class FakeSocket:
	extends Node
	signal data(op: int, bytes: PackedByteArray, sender_id: String)
	var peer: FakeSocket
	var sent: Array = []

	func send_data(op: int, bytes: PackedByteArray) -> void:
		sent.append(op)
		if peer:
			peer.data.emit(op, bytes, "me")


class FakeApi:
	extends RefCounted
	var calls: Array = []
	var state := "ringing"
	var reason := ""
	var current := {}

	func call_start(to: String) -> Dictionary:
		calls.append(["start", to])
		return {"ok": true, "data": {"call_id": "c1", "ring_s": 30}}

	func call_get(id: String) -> Dictionary:
		return {"ok": true, "data": {"call_id": id, "state": state, "ended_reason": reason}}

	func call_answer(id: String) -> Dictionary:
		calls.append(["answer", id])
		state = "active"
		return {"ok": true, "data": {"ok": true}}

	func call_decline(id: String) -> Dictionary:
		calls.append(["decline", id])
		return {"ok": true, "data": {"ok": true}}

	func call_hangup(id: String) -> Dictionary:
		calls.append(["hangup", id])
		state = "ended"
		return {"ok": true, "data": {"ok": true}}

	func voice_current() -> Dictionary:
		return {"ok": true, "data": {"enabled": true, "call": current}}


func _sine(n: int, hz: float, amp: float, offset := 0) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		out[i] = amp * sin(TAU * hz * float(i + offset) / VoiceCodec.RATE)
	return out


func _buttons(n: Node) -> Array:
	return n.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return not b.is_queued_for_deletion()) \
		.map(func(b: Button) -> String: return b.text)


func test_codec_round_trip_is_clear() -> void:
	var enc := VoiceCodec.new()
	var sig_sum := 0.0
	var err_sum := 0.0
	for p in 5:
		var src := _sine(VoiceCodec.FRAME, 440.0, 0.5, p * VoiceCodec.FRAME)
		var pkt := enc.encode(src, p)
		assert_eq(pkt.size(), VoiceCodec.HEADER + VoiceCodec.FRAME / 2)
		assert_eq(VoiceCodec.seq_of(pkt), p)
		var back := VoiceCodec.decode(pkt)
		if p == 0:
			continue   # the very first packet starts from silence
		for i in src.size():
			sig_sum += src[i] * src[i]
			err_sum += (src[i] - back[i]) * (src[i] - back[i])
	var snr := 10.0 * log(sig_sum / maxf(err_sum, 1e-9)) / log(10.0)
	assert_true(snr > 18.0, "speech-grade quality (SNR %.1f dB)" % snr)
	assert_true(VoiceCodec.decode(PackedByteArray([1, 2, 3])).is_empty(), "a broken packet plays nothing")


func test_resample_to_12k() -> void:
	var frames := PackedVector2Array()
	frames.resize(4800)
	var st := {}
	assert_eq(VoiceCodec.to_mono_12k(frames, 48000.0, st).size(), 1200)
	frames.resize(441)
	var n := VoiceCodec.to_mono_12k(frames, 44100.0, st).size()
	assert_between(n, 119, 121)


func test_audio_goes_across_and_silence_is_not_sent() -> void:
	var sa := FakeSocket.new()
	var sb := FakeSocket.new()
	sa.peer = sb
	sb.peer = sa
	add_child(sa)
	add_child(sb)
	var a := VoiceCall.new()
	a.socket = sa
	var b := VoiceCall.new()
	b.socket = sb
	add_child(a)
	add_child(b)
	a.push_mic(_sine(VoiceCodec.FRAME * 4, 300.0, 0.4))
	assert_eq(a.sent_packets, 4)
	assert_eq(b.queue.size(), 4, "the other phone got them")
	var quiet := PackedFloat32Array()
	quiet.resize(VoiceCodec.FRAME * 20)
	a.push_mic(quiet)
	assert_eq(a.sent_packets, 4 + VoiceCall.HANG_FRAMES, "a short tail after speech, then nothing")
	a.set_muted(true)
	a.push_mic(_sine(VoiceCodec.FRAME * 4, 300.0, 0.4))
	assert_eq(a.sent_packets, 4 + VoiceCall.HANG_FRAMES, "muted: nothing leaves the phone")
	assert_true(b.other_muted, "the other side sees 'muted'")
	for i in 30:
		b.push_mic(PackedFloat32Array())
		await get_tree().process_frame
	assert_true(b.played_packets > 0, "played through the speaker")
	for n: Node in [a, b, sa, sb]:
		n.queue_free()


func test_socket_url_and_messages() -> void:
	assert_eq(NakamaSocket.socket_url("https://x.duckdns.org/", "t k"), "wss://x.duckdns.org/ws?lang=en&status=false&format=json&token=t%20k")
	assert_eq(NakamaSocket.socket_url("http://127.0.0.1:7350", "t"), "ws://127.0.0.1:7350/ws?lang=en&status=false&format=json&token=t")
	var s := NakamaSocket.new()
	var got: Array = []
	s.data.connect(func(op: int, bytes: PackedByteArray, who: String) -> void: got.append([op, bytes, who]))
	s.handle(JSON.stringify({"match_data": {"match_id": "m", "presence": {"user_id": "u2"}, "op_code": "1",
		"data": Marshalls.raw_to_base64(PackedByteArray([9, 8]))}}))
	assert_eq(got, [[1, PackedByteArray([9, 8]), "u2"]])
	s.free()


func test_outgoing_call_talk_and_hang_up() -> void:
	var api := FakeApi.new()
	var c := CallScreen.calling("u2", "nova", api)
	c.connect_audio = false
	add_child(c)
	await get_tree().process_frame
	assert_eq(c.call_id, "c1")
	assert_eq(c.phase, CallScreen.Phase.CALLING)
	api.state = "active"
	await c.poll()
	await get_tree().process_frame
	assert_eq(c.phase, CallScreen.Phase.TALKING)
	var shown := _buttons(c)
	for need in ["Mute", "Hang up", "Report", "Block"]:
		assert_true(shown.has(need), "AC2: %s on the call screen" % need)
	await c.hang_up()
	assert_eq(c.phase, CallScreen.Phase.ENDED)
	assert_true(api.calls.has(["hangup", "c1"]))
	c.queue_free()


func test_incoming_answer_and_remote_end() -> void:
	var api := FakeApi.new()
	var c := CallScreen.incoming("c9", "u3", "moth", api)
	c.connect_audio = false
	add_child(c)
	await get_tree().process_frame
	assert_true(_buttons(c).has("Answer"))
	await c.answer()
	assert_eq(c.phase, CallScreen.Phase.TALKING)
	api.state = "ended"
	api.reason = "ended"
	await c.poll()
	assert_eq(c.phase, CallScreen.Phase.ENDED)
	c.queue_free()
	var c2 := CallScreen.calling("u2", "nova", FakeApi.new())
	c2.connect_audio = false
	add_child(c2)
	await get_tree().process_frame
	c2.api.state = "ended"
	c2.api.reason = "no_answer"
	await c2.poll()
	assert_eq(c2._sub.text, "No answer.")
	c2.queue_free()


func test_watch_rings_and_declines_in_a_match() -> void:
	var w: Node = load("res://game/autoload/call_watch.gd").new()
	var api := FakeApi.new()
	w.api = api
	w.set_process(false)
	add_child(w)
	api.current = {"call_id": "c5", "state": "ringing", "from_me": false, "other": "u4", "other_name": "kite"}
	NetService.match_id = "m1"
	await w.check()
	assert_true(api.calls.has(["decline", "c5"]), "no ringing during a match")
	assert_true(w.screen == null)
	NetService.match_id = ""
	await w.check()
	assert_true(w.screen != null, "rings")
	(w.screen as CallScreen).connect_audio = false
	assert_eq(w.screen.other_name, "kite")
	w.queue_free()
