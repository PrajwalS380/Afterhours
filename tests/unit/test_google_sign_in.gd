extends "res://tests/test_case.gd"
## ACC-002 (D-1179): Google sign-in on the phone, switched off until the client ID and the plugin exist.


class FakePlugin:
	signal sign_in_done(id_token: String, error: String)
	var asked: Array = []
	var reply := ["tok-123", ""]

	func signIn(client_id: String) -> void:
		asked.append(client_id)
		sign_in_done.emit.call_deferred(reply[0], reply[1])


func _reset() -> void:
	GoogleSignIn.plugin_override = null
	GoogleSignIn.client_id_override = ""


func test_hidden_until_both_client_id_and_plugin() -> void:
	_reset()
	assert_false(GoogleSignIn.available(), "this build: no client ID, no plugin")
	GoogleSignIn.client_id_override = "123-abc.apps.googleusercontent.com"
	assert_false(GoogleSignIn.available(), "no plugin yet")
	GoogleSignIn.plugin_override = FakePlugin.new()
	assert_true(GoogleSignIn.available())
	var intro := IntroScreen.new()
	add_child(intro)
	assert_true(intro.find_child("Google", true, false) != null, "the first screen offers it")
	intro.free()
	_reset()
	var intro2 := IntroScreen.new()
	add_child(intro2)
	assert_true(intro2.find_child("Google", true, false) == null, "hidden when off")
	intro2.free()


func test_token_and_cancel() -> void:
	_reset()
	var p := FakePlugin.new()
	GoogleSignIn.plugin_override = p
	GoogleSignIn.client_id_override = "123-abc.apps.googleusercontent.com"
	var r: Dictionary = await GoogleSignIn.id_token()
	assert_eq(r, {"ok": true, "token": "tok-123"})
	assert_eq(p.asked, ["123-abc.apps.googleusercontent.com"])
	p.reply = ["", ""]
	r = await GoogleSignIn.id_token()
	assert_false(r.ok)
	assert_eq(r.error, "Google sign-in was cancelled.")
	p.reply = ["", "no_account"]
	r = await GoogleSignIn.id_token()
	assert_eq(r.error, "No Google account on this phone. Add one in Android Settings, then try again.")
	p.reply = ["", "something-new"]
	r = await GoogleSignIn.id_token()
	assert_eq(r.error, "Google sign-in didn't work. Try again.", "unknown codes get the general message")
	_reset()
	r = await GoogleSignIn.id_token()
	assert_eq(r.error, "Google sign-in isn't switched on yet.")
