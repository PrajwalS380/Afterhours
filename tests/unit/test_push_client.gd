extends "res://tests/test_case.gd"
## HUB-005 / PHN-009 (D-1180): push on this phone, opt-in, hidden until plugin + server support it.


class FakePlugin:
	signal permission_result(granted: bool)
	signal token_ready(token: String, error: String)
	var grant := true
	var token := "fcm-token-0123456789abcdef"
	var setup_ok := true
	var setup_args: Array = []

	func setup(app_id: String, api_key: String, project_id: String, sender_id: String) -> bool:
		setup_args = [app_id, api_key, project_id, sender_id]
		return setup_ok

	func requestPermission() -> void:
		permission_result.emit.call_deferred(grant)

	func getToken() -> void:
		token_ready.emit.call_deferred(token, "")


class Api:
	var calls: Array = []
	var available := true

	func push_get() -> Dictionary:
		return {"ok": true, "data": {"enabled": false, "phones": 0, "available": available}}

	func push_register(t: String) -> Dictionary:
		calls.append(["register", t])
		return {"ok": true, "data": {"ok": true}}

	func push_unregister(t: String) -> Dictionary:
		calls.append(["unregister", t])
		return {"ok": true, "data": {"ok": true}}

	func push_settings(on: bool) -> Dictionary:
		calls.append(["settings", on])
		return {"ok": true, "data": {"ok": true, "enabled": on}}


const CFG := {"app_id": "1:1:android:ab", "api_key": "k", "project_id": "demo", "sender_id": "1"}


func _reset() -> void:
	PushClient.plugin_override = null
	PushClient.config_override = CFG
	Settings.set_value("notifications", "push_token", "")


func test_opt_in_registers_and_opt_out_forgets() -> void:
	_reset()
	var p := FakePlugin.new()
	PushClient.plugin_override = p
	var api := Api.new()
	var r: Dictionary = await PushClient.enable(api)
	assert_true(r.ok)
	assert_eq(api.calls, [["register", p.token], ["settings", true]])
	assert_eq(p.setup_args, ["1:1:android:ab", "k", "demo", "1"], "Firebase started with our app values first")
	r = await PushClient.disable(api)
	assert_eq(api.calls.slice(2), [["unregister", p.token], ["settings", false]])
	assert_eq(str(Settings.get_value("notifications", "push_token")), "")
	_reset()


func test_permission_refused_registers_nothing() -> void:
	_reset()
	var p := FakePlugin.new()
	p.grant = false
	PushClient.plugin_override = p
	var api := Api.new()
	var r: Dictionary = await PushClient.enable(api)
	assert_false(r.ok)
	assert_eq(api.calls, [])
	_reset()
	assert_false((await PushClient.enable(api)).ok, "no plugin: nothing happens")
	PushClient.config_override = {}


## D-1279: the switch needs both the plugin and CI's Firebase app values; a failed setup registers nothing.
func test_needs_firebase_values_and_a_working_setup() -> void:
	_reset()
	var p := FakePlugin.new()
	PushClient.plugin_override = p
	PushClient.config_override = {"app_id": "", "api_key": "", "project_id": "", "sender_id": ""}
	assert_false(PushClient.has_plugin(), "no Firebase app in this build: hidden")
	PushClient.config_override = CFG
	assert_true(PushClient.has_plugin())
	p.setup_ok = false
	var api := Api.new()
	var r: Dictionary = await PushClient.enable(api)
	assert_false(r.ok)
	assert_eq(r.error, "Couldn't set up notifications. Try again.")
	assert_eq(api.calls, [])
	p.setup_ok = true
	p.token = ""
	r = await PushClient.enable(api)
	assert_eq(r.error, "Couldn't set up notifications. Try again.", "plugin error codes never reach the screen")
	assert_eq(api.calls, [])
	PushClient.plugin_override = null
	PushClient.config_override = {}
