extends "res://tests/test_case.gd"
## Verify to use Dates (SAF-008, D-1197) against a fake server.

const NOVA := "11111111-1111-1111-1111-111111111111"


class FakeApi:
	extends RefCounted
	var calls: Array = []
	var st := {"available": false, "method": "", "state": "none", "gesture": "", "tries_left": 3, "retry_tips": ["Face a window."]}

	func verify_status() -> Dictionary:
		return {"ok": true, "data": st.duplicate()}

	func verify_start() -> Dictionary:
		calls.append(["start"])
		st.gesture = "Touch your left ear"
		return {"ok": true, "data": {"gesture": st.gesture}}

	func verify_submit(b64: String) -> Dictionary:
		calls.append(["submit", b64])
		st.state = "pending"
		st.gesture = ""
		return {"ok": true, "data": {"state": "pending"}}

	func verify_withdraw() -> Dictionary:
		calls.append(["withdraw"])
		st.state = "none"
		return {"ok": true, "data": {"ok": true}}


func _labels(n: Node) -> Array:
	return n.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)


func _buttons(n: Node) -> Array:
	return n.find_children("*", "Button", true, false).map(func(b: Button) -> String: return b.text)


func _open(api: FakeApi) -> VerifyScreen:
	var s := VerifyScreen.new()
	s.api = api
	add_child(s)
	await get_tree().process_frame
	await get_tree().process_frame
	return s


func test_off_by_default_says_it_opens_later() -> void:
	var api := FakeApi.new()
	var s := await _open(api)
	assert_true(_labels(s).has(VerifyScreen.headline(api.st)))
	assert_false(_buttons(s).has("Start"), "nothing to start while it's off")
	s.queue_free()


func test_manual_flow_start_gesture_submit_withdraw() -> void:
	var api := FakeApi.new()
	api.st.available = true
	api.st.method = "manual"
	var s := await _open(api)
	assert_true(_buttons(s).has("Start"))
	await s.start()
	await get_tree().process_frame
	assert_true(_labels(s).has("Touch your left ear"), "the gesture is shown big")
	assert_true(_buttons(s).has("Take the selfie"))
	var img := Image.create(1600, 1200, false, Image.FORMAT_RGB8)
	img.fill(Color(0.6, 0.5, 0.4))
	await s.use_photo(img)
	await get_tree().process_frame
	var sent: String = api.calls.filter(func(c: Array) -> bool: return c[0] == "submit")[0][1]
	assert_true(sent.begins_with("/9j/"), "a JPEG")
	assert_true(sent.length() <= VerifyScreen.MAX_B64)
	assert_true(_labels(s).has("Your selfie is waiting for a check."))
	await s.withdraw()
	assert_true(api.calls.any(func(c: Array) -> bool: return c[0] == "withdraw"))
	s.queue_free()


func test_encode_shrinks_to_720() -> void:
	var img := Image.create(2000, 1000, false, Image.FORMAT_RGBA8)
	img.fill(Color.WHITE)
	var b64 := VerifyScreen.encode_selfie(img)
	var back := Image.new()
	assert_eq(back.load_jpg_from_buffer(Marshalls.base64_to_raw(b64)), OK)
	assert_eq(back.get_width(), 720)
	assert_eq(VerifyScreen.encode_selfie(Image.new()), "")


func test_fail_reason_and_no_tries() -> void:
	var api := FakeApi.new()
	api.st.available = true
	api.st.method = "manual"
	api.st.state = "failed"
	api.st.reason = "gesture_missing"
	api.st.tries_left = 0
	var s := await _open(api)
	assert_true(_labels(s).has(VerifyScreen.reason_text("gesture_missing")))
	assert_false(_buttons(s).has("Start"))
	s.queue_free()


func test_mod_selfie_texture_reads_jpeg() -> void:
	var img := Image.create(64, 48, false, Image.FORMAT_RGB8)
	var tex := ModToolsScreen.selfie_texture(Marshalls.raw_to_base64(img.save_jpg_to_buffer()))
	assert_true(tex != null)
	assert_eq(tex.get_width(), 64)
	assert_true(ModToolsScreen.selfie_texture("") == null)
