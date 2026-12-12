class_name GoogleSignIn
extends RefCounted
## Google sign-in on the phone (ACC-002, D-1179). Ready but switched off: the buttons show only when BOTH the Web
## client ID is set (game/core/google_config.gd, written by CI) AND the Android plugin is in the build.
## The plugin's contract (docs/ops/google-signin.md, "Android plugin"): singleton PLUGIN with
##   signIn(web_client_id: String) → emits sign_in_done(id_token: String, error_code: String) once.
## The plugin is AfterhoursGoogleSignIn inside the AfterhoursPhone AAR (tools/android/plugins/afterhours_phone).
## The ID token goes to Nakama (sign in) or to account_link_google (keep a tester's progress). Nothing from the Google
## account is stored by the app.

const GoogleConfig := preload("res://game/core/google_config.gd")
const PLUGIN := "AfterhoursGoogleSignIn"

## Tests set these: a fake plugin object, and the client ID.
static var plugin_override: Object
static var client_id_override := ""


static func client_id() -> String:
	return client_id_override if client_id_override != "" else GoogleConfig.WEB_CLIENT_ID


static func _plugin() -> Object:
	if plugin_override:
		return plugin_override
	return Engine.get_singleton(PLUGIN) if Engine.has_singleton(PLUGIN) else null


## The Google buttons show only when this is true.
static func available() -> bool:
	return client_id() != "" and _plugin() != null


## Asks Google for an ID token: {ok, token} or {ok: false, error}. Cancelling is an error with a friendly message.
static func id_token() -> Dictionary:
	var p := _plugin()
	if p == null or client_id() == "":
		return {"ok": false, "error": UiKit.t("Google sign-in isn't switched on yet.")}
	p.call("signIn", client_id())
	var result: Array = await Signal(p, "sign_in_done")
	var token := str(result[0]) if result.size() > 0 else ""
	var err := str(result[1]) if result.size() > 1 else ""
	if token == "":
		return {"ok": false, "error": error_text(err)}
	return {"ok": true, "token": token}


## The plugin answers with a short code (empty = the player cancelled); players see translated text.
static func error_text(code: String) -> String:
	match code:
		"":
			return UiKit.t("Google sign-in was cancelled.")
		"no_account":
			return UiKit.t("No Google account on this phone. Add one in Android Settings, then try again.")
		"busy":
			return UiKit.t("Google sign-in is already open.")
		"unavailable":
			return UiKit.t("Google sign-in isn't available on this phone.")
		_:
			return UiKit.t("Google sign-in didn't work. Try again.")


## Signs in with Google (a new phone, or a player who never had a device account).
static func sign_in() -> Dictionary:
	var t := await id_token()
	if not t.ok:
		return t
	var ok: bool = await BackendService.sign_in_google(str(t.token))
	return {"ok": ok, "error": BackendService.status_message}


## Adds Google to the account signed in now, so progress follows the player to a new phone.
static func link() -> Dictionary:
	var t := await id_token()
	if not t.ok:
		return t
	return await BackendService.call_rpc_ex("account_link_google", {"token": str(t.token)})
