class_name PushClient
extends RefCounted
## Push notifications on this phone (HUB-005, PHN-009, D-1180). Ready but switched off: the switch shows only when
## the Android push plugin is in the build AND the server says pushes are available (Firebase set up, flag on, B-37).
## Opt-in: nothing is registered until the player turns it on. Pushes never carry message text (the server sends
## "New message from {name}"). The plugin's contract (docs/ops/push.md, "Android plugin"): singleton PLUGIN with
##   requestPermission() → emits permission_result(granted: bool)      (Android 13+ asks the player)
##   getToken()          → emits token_ready(token: String, error: String)

const PLUGIN := "AfterhoursPush"

static var plugin_override: Object       ## tests


static func _plugin() -> Object:
	if plugin_override:
		return plugin_override
	return Engine.get_singleton(PLUGIN) if Engine.has_singleton(PLUGIN) else null


static func has_plugin() -> bool:
	return _plugin() != null


## Turns pushes on for this phone: permission → token → register → opt in. {ok} or {ok: false, error}.
static func enable(api) -> Dictionary:
	var p := _plugin()
	if p == null:
		return {"ok": false, "error": UiKit.t("Notifications aren't available in this version of the app.")}
	p.call("requestPermission")
	var granted = await Signal(p, "permission_result")   # one argument: the value itself
	if not bool(granted[0] if granted is Array else granted):
		return {"ok": false, "error": UiKit.t("Allow notifications for AFTERHOURS in your phone's settings, then try again.")}
	p.call("getToken")
	var t: Array = await Signal(p, "token_ready")
	var token := str(t[0]) if t.size() > 0 else ""
	if token == "":
		return {"ok": false, "error": str(t[1]) if t.size() > 1 and str(t[1]) != "" else UiKit.t("Couldn't set up notifications. Try again.")}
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
