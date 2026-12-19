extends "res://tests/test_case.gd"
## Avatar video calls (PHN-005, D-1202): face frames are a few numbers (never pictures), the face follows them,
## and the call screen shows the avatars only while both people have switched it on.

const Voice := preload("res://tests/unit/test_voice_calls.gd")


class FaceApi:
	extends "res://tests/unit/test_voice_calls.gd".FakeApi
	func profile_get(_id := "") -> Dictionary:
		return {"ok": true, "data": {"avatar_id": "v1-s1-h2-c4-f0-t4-p0-b0"}}


func _buttons(n: Node) -> Array:
	return n.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return not b.is_queued_for_deletion()) \
		.map(func(b: Button) -> String: return b.text)


func test_face_frame_is_eleven_numbers() -> void:
	var f := {"talk": 0.5, "smile": 1.0, "blink": 0.0, "yaw": -0.5, "pitch": 0.25}
	var b := FaceFrame.encode(f)
	assert_eq(b.size(), FaceFrame.SIZE)
	assert_true(b.size() <= 16, "AC1: small enough that the server would drop a picture")
	var back := FaceFrame.decode(b)
	assert_true(absf(float(back.talk) - 0.5) < 0.01)
	assert_true(absf(float(back.smile) - 1.0) < 0.01)
	assert_true(absf(float(back.yaw) + 0.5) < 0.01)
	assert_true(absf(float(back.pitch) - 0.25) < 0.01)
	assert_true(FaceFrame.decode(PackedByteArray([9, 1, 2])).is_empty(), "anything else is ignored")
	assert_eq(FaceFrame.encode({"talk": 7.0})[1], 255, "clamped")


func test_only_face_numbers_leave_the_phone() -> void:
	var sock := Voice.FakeSocket.new()
	var payloads: Array = []
	var v := VoiceCall.new()
	v.socket = sock
	add_child(sock)
	add_child(v)
	var src := FaceSource.new()
	add_child(src)
	assert_false(src.tracking, "no tracker plugin here: voice-driven face")
	src.set_mic(0.12)
	src.tap("laugh")
	var f := src.read(0.1)
	assert_true(float(f.talk) > 0.5, "speaking opens the mouth")
	assert_true(float(f.laugh) > 0.9, "a tap shows a laugh")
	assert_true(src.read(3.5).get("laugh", 0.0) == 0.0, "the tapped face fades after a few seconds")
	src.set_mic(0.0)
	assert_eq(float(src.read(0.1).talk), 0.0)
	sock.sent.clear()
	v.send_face(f)
	v.set_face_on(true)
	assert_eq(sock.sent, [VoiceCall.OP_FACE, VoiceCall.OP_FACE_ON])
	assert_eq(FaceFrame.encode(f).size(), 11)
	v.queue_free()
	sock.queue_free()
	src.queue_free()


func test_the_face_follows_frames() -> void:
	var h := StandInHuman.new()
	add_child(h)
	await get_tree().process_frame
	h.live_face = {"talk": 1.0, "smile": 0.6}
	for i in 30:
		await get_tree().process_frame
	assert_true(h.face_weight("talk") > 0.9, "AC2: the mouth opens")
	assert_true(absf(h.face_weight("smile") - 0.6) < 0.05)
	h.live_face = {}
	h.expression = "sad"
	for i in 40:
		await get_tree().process_frame
	assert_true(h.face_weight("talk") < 0.05, "back to normal faces after the call")
	h.free()


func test_both_must_switch_it_on() -> void:
	var api := FaceApi.new()
	var c := CallScreen.incoming("c9", "u3", "moth", api)
	c.connect_audio = false
	add_child(c)
	await get_tree().process_frame
	await c.answer()
	assert_false(_buttons(c).has("Avatar video"), "AC3: not offered below Level 4")
	c.face_allowed = true
	var sock := Voice.FakeSocket.new()
	add_child(sock)
	c.voice.socket = sock
	c._render()
	await get_tree().process_frame
	assert_true(_buttons(c).has("Avatar video"))
	await c.toggle_face()
	assert_true(sock.sent.has(VoiceCall.OP_FACE_ON))
	assert_true(c.view == null, "only I agreed: still the ring")
	c.voice._on_data(VoiceCall.OP_FACE_ON, PackedByteArray([1]), "u3")
	for i in 3:
		await get_tree().process_frame
	assert_true(c.view != null, "both agreed: their avatar shows")
	assert_true(_buttons(c).has("Smile"))
	c.voice._on_data(VoiceCall.OP_FACE, FaceFrame.encode({"talk": 1.0}), "u3")
	assert_eq(c.view.frames_seen, 1)
	for i in 10:
		await get_tree().process_frame
	assert_true(sock.sent.count(VoiceCall.OP_FACE) >= 1, "my face numbers are sent while both are on")
	c.voice._on_data(VoiceCall.OP_FACE_ON, PackedByteArray([0]), "u3")
	await get_tree().process_frame
	assert_true(c.view == null, "they switched off: it stops at once")
	sock.sent.clear()
	for i in 10:
		await get_tree().process_frame
	assert_false(sock.sent.has(VoiceCall.OP_FACE), "nothing sent once it's off")
	await c.hang_up()
	c.queue_free()
	sock.queue_free()


class FakeTracker:
	var allowed := false
	var starts := 0
	var running := false
	var face := "{\"found\": true, \"yaw\": 0.4, \"pitch\": -0.2}"

	func start() -> bool:
		starts += 1
		running = allowed
		return allowed

	func getFace() -> String:
		return face

	func stop() -> void:
		running = false


## D-1209: the on-phone tracker moves the head; the voice still moves the mouth; the camera is asked for only when
## Avatar video is switched on, retried while the player decides, and closed again when it's switched off.
func test_head_tracker_turns_the_head_and_keeps_the_voice_mouth() -> void:
	var t := FakeTracker.new()
	FaceSource.plugin_override = t
	var src := FaceSource.new()
	add_child(src)
	assert_eq(t.starts, 0, "no camera question just for joining a voice call")
	src.begin()
	assert_eq(t.starts, 1)
	assert_false(src.tracking, "camera not allowed yet: voice face")
	t.allowed = true
	src._process(FaceSource.RETRY_S + 0.1)
	assert_true(src.tracking, "the player allowed the camera: tracking starts without another tap")
	src.set_mic(0.12)
	var f := src.read(0.1)
	assert_true(absf(float(f.yaw) - 0.4) < 0.001 and absf(float(f.pitch) + 0.2) < 0.001, "the head follows")
	assert_true(float(f.talk) > 0.5, "the mouth still follows the voice")
	t.face = "{\"found\": false, \"dark\": true}"
	f = src.read(0.1)
	assert_false(f.has("yaw"), "too dark or no face: the head goes back to straight")
	assert_true(float(f.talk) > 0.5)
	src.stop()
	assert_false(t.running, "Avatar video off: the camera closes")
	var before := t.starts
	src._process(FaceSource.RETRY_S + 0.1)
	assert_eq(t.starts, before, "no retries after stop")
	FaceSource.plugin_override = null
	src.queue_free()
