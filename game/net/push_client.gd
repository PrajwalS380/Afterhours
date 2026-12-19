class_name PushClient
extends RefCounted
## Push notifications on this phone (HUB-005, PHN-009, D-1180). Ready but switched off: the switch shows only when
## the Android push plugin is in the build AND the server says pushes are available (Firebase set up, flag on, B-37).
## Opt-in: nothing is registered until the player turns it on. Pushes never carry message text (the server sends
## "New message from {name}"). The plugin's contract (docs/ops/push.md, "Android plugin"): singleton PLUGIN with
##   setup(app_id, api_key, project_id, sender_id) → bool  (starts Firebase; values from FirebaseConfig, D-1279)
##   requestPermission() → emits permission_result(granted: bool)      (Android 13+ asks the player)
##   getToken()          → emits token_ready(token: String, error_code: String)
## The plugin is AfterhoursPush inside the AfterhoursPhone AAR (tools/android/plugins/afterhours_phone).

const PLUGIN := "AfterhoursPush"
const FirebaseConfig := preload("res://game/core/firebase_config.gd")

static var plugin_override: Object       ## tests
static var config_override: Dictionary   ## tests: {app_id, api_key, project_id, sender_id}


static func config() -> Dictionary:
	if not config_override.is_empty():
		return config_override
	return {"app_id": FirebaseConfig.APP_ID, "api_key": FirebaseConfig.API_KEY,
		"project_id": FirebaseConfig.PROJECT_ID, "sender_id": FirebaseConfig.SENDER_ID}


static func _plugin() -> Object:
	if plugin_override:
		return plugin_override
	return Engine.get_singleton(PLUGIN) if Engine.has_singleton(PLUGIN) else null


## True when this build can do pushes: the plugin is in it and CI filled in our Firebase app (FirebaseConfig).
static func has_plugin() -> bool:
	return _plugin() != null and str(config().get("app_id", "")) != ""


## Turns pushes on for this phone: permission → token → register → opt in. {ok} or {ok: false, error}.
static func enable(api) -> Dictionary:
	var p := _plugin()
	if not has_plugin():
		return {"ok": false, "error": UiKit.t("Notifications aren't available in this version of the app.")}
	var c := config()
	if p.has_method("setup") and not bool(p.call("setup", str(c.app_id), str(c.api_key), str(c.project_id), str(c.sender_id))):
		return {"ok": false, "error": UiKit.t("Couldn't set up notifications. Try again.")}
	p.call("requestPermission")
	var granted = await Signal(p, "permission_result")   # one argument: the value itself
	if not bool(granted[0] if granted is Array else granted):
		return {"ok": false, "error": UiKit.t("Allow notifications for AFTERHOURS in your phone's settings, then try again.")}
	p.call("getToken")
	var t: Array = await Signal(p, "token_ready")
	var token := str(t[0]) if t.size() > 0 else ""
	if token == "":
		# The plugin answers with a short code ("not_setup", "failed"); players see our own translated text.
		return {"ok": false, "error": UiKit.t("Couldn't set up notifications. Try again.")}
	var r: Dictionary = await api.push_register(token)
	if not r.ok:
		return r
	Settings.set_value("notifications", "push_token", token)
	return await api.push_settings(true)


## Turns pushes off for this phone (and forgets its token on the server).
static func disable(api) -> Dictionary:
	var token = Settings.get_value("notifications", "push_token")
	if token != null and str(token) != "":
		await api.push_unregister(str(token))
		Settings.set_value("notifications", "push_token", "")
	return await api.push_settings(false)
