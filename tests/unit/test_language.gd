extends "res://tests/test_case.gd"
## Language for server messages in the profile screen (B-30 client).


class FakeApi:
	extends RefCounted
	var calls: Array = []

	func language_set(lang: String) -> Dictionary:
		calls.append(lang)
		if not ["en", "hi", "hinglish"].has(lang):
			return {"ok": false, "error": "Pick English, Hindi or Hinglish."}
		return {"ok": true, "data": {"ok": true, "lang": lang}}


func test_set_language() -> void:
	var api := FakeApi.new()
	var s := ProfileScreen.new()
	s.api = api
	s._message = Label.new()
	await s.set_language("hinglish")
	assert_eq(api.calls, ["hinglish"])
	assert_eq(s._message.text, "Saved.")
	await s.set_language("fr")
	assert_eq(s._message.text, "Pick English, Hindi or Hinglish.")
	assert_eq(ProfileScreen.LANGS, ["en", "hi", "hinglish"])
	s._message.free()
	s.free()
