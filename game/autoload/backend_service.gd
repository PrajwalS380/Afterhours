extends Node
## The ONLY place the game talks to the platform backend (autoload "BackendService").
## Rule (OPS-009): no Nakama calls anywhere else, so the provider can be swapped later.
##
## Stage 0 (OPS-005, T-14): talks to Nakama's REST API directly with HTTPRequest (no SDK plugin).
## Sign-in uses a random device ID stored on the phone — dev builds only (D-27).
## Google sign-in replaces it in Stage 2 (ACC-002).

enum Status { NOT_CONFIGURED, CONNECTING, CONNECTED, FAILED }

const BackendConfig := preload("res://game/core/backend_config.gd")
const DEVICE_ID_PATH := "user://device_id.cfg"
const REQUEST_TIMEOUT_S := 10.0

var status: Status = Status.NOT_CONFIGURED
var status_message := "Not signed in." if not BackendConfig.BASE_URL.is_empty() else "Dev server not set up yet (OPS-006)."
var base_url := BackendConfig.BASE_URL
var server_key := BackendConfig.SERVER_KEY
var session_token := ""
var user_id := ""
var presence := "online"            ## PRO-007: "online", or "in_match" while playing online (sent every minute)
var _presence_timer: Timer
var device_id_override := ""         ## tests: play as a specific (fake) device
var requests_made := 0               ## SP-006 tests: offline modes must not make any


func status_name() -> String:
	return Status.keys()[status]


func is_configured() -> bool:
	return not base_url.is_empty()


## OPS-015 AC2: a production build only ever talks to the production server it was built with.
static func may_point_at(environment: String, built_url: String, new_url: String) -> bool:
	return environment != "prod" or new_url.trim_suffix("/") == built_url.trim_suffix("/")


## Points the app at a different backend (tests, CI, dev builds). Refused in production builds (OPS-015).
func configure(new_base_url: String, new_server_key: String = BackendConfig.SERVER_KEY) -> void:
	if not may_point_at(BackendConfig.ENVIRONMENT, BackendConfig.BASE_URL, new_base_url):
		push_warning("Production builds always use the production server.")
		return
	base_url = new_base_url.trim_suffix("/")
	server_key = new_server_key
	session_token = ""
	user_id = ""
	_set_status(Status.NOT_CONFIGURED, "Not signed in." if is_configured() else "Dev server not set up yet (OPS-006).")


## Signs in with this phone's dev device ID and checks the backend is healthy.
## Returns true on success. Status and message are updated either way.
func sign_in_dev() -> bool:
	if not is_configured():
		_set_status(Status.NOT_CONFIGURED, "Dev server not set up yet (OPS-006).")
		return false
	_set_status(Status.CONNECTING, "Signing in…")
	var auth := "Basic " + Marshalls.utf8_to_base64(server_key + ":")
	var res := await _request(HTTPClient.METHOD_POST, "/v2/account/authenticate/device?create=true",
		auth, JSON.stringify({"id": get_device_id()}))
	if res.code != 200 or typeof(res.json) != TYPE_DICTIONARY or not res.json.has("token"):
		_set_status(Status.FAILED, "Sign-in failed (%s)." % _describe(res))
		return false
	session_token = res.json["token"]
	user_id = _user_id_from_token(session_token)
	var health: Variant = await call_rpc("healthcheck")
	if typeof(health) != TYPE_DICTIONARY or not health.get("ok", false):
		_set_status(Status.FAILED, "Signed in, but the health check failed.")
		return false
	_set_status(Status.CONNECTED, "Signed in · server module %s" % health.get("module", "?"))
	_start_presence()
	call_rpc_ex("session_seen", {"install_id": get_install_id(), "label": device_label()})   # ACC-008 session list
	return true


## ACC-002 (D-1179): signs in with a Google ID token (from GoogleSignIn). Same checks as the device sign-in.
func sign_in_google(id_token: String) -> bool:
	if not is_configured():
		_set_status(Status.NOT_CONFIGURED, "Dev server not set up yet (OPS-006).")
		return false
	_set_status(Status.CONNECTING, "Signing in with Google…")
	var auth := "Basic " + Marshalls.utf8_to_base64(server_key + ":")
	var res := await _request(HTTPClient.METHOD_POST, "/v2/account/authenticate/google?create=true",
		auth, JSON.stringify({"token": id_token}))
	if res.code != 200 or typeof(res.json) != TYPE_DICTIONARY or not res.json.has("token"):
		_set_status(Status.FAILED, "Google sign-in failed (%s)." % _describe(res))
		return false
	session_token = res.json["token"]
	user_id = _user_id_from_token(session_token)
	_set_status(Status.CONNECTED, "Signed in with Google")
	_start_presence()
	call_rpc_ex("session_seen", {"install_id": get_install_id(), "label": device_label()})   # ACC-008 session list
	return true


## Forgets the session (after deleting the account, or to switch users in tests).
func sign_out() -> void:
	session_token = ""
	user_id = ""
	if _presence_timer:
		_presence_timer.stop()
	_set_status(Status.NOT_CONFIGURED if not is_configured() else Status.FAILED, "Signed out.")


## Tells the server we're here now and then once a minute while the app is open (online status, PRO-007).
func _start_presence() -> void:
	if _presence_timer == null:
		_presence_timer = Timer.new()
		_presence_timer.wait_time = 60.0
		add_child(_presence_timer)
		_presence_timer.timeout.connect(send_presence)
	_presence_timer.start()
	send_presence()


func send_presence() -> void:
	if status == Status.CONNECTED:
		call_rpc_ex("presence_update", {"status": presence})


## Calls a server function and keeps the reason when it fails, for screens:
## {ok: true, data: <reply>} or {ok: false, error: "<readable message>", code: <HTTP code>}.
func call_rpc_ex(rpc_id: String, payload: Dictionary = {}) -> Dictionary:
	if session_token.is_empty():
		return {"ok": false, "error": "Not connected to the AFTERHOURS server.", "code": 0}
	var body := JSON.stringify(JSON.stringify(payload))
	var res := await _request(HTTPClient.METHOD_POST, "/v2/rpc/" + rpc_id.uri_encode(), "Bearer " + session_token, body)
	if res.code == 200 and typeof(res.json) == TYPE_DICTIONARY:
		return {"ok": true, "data": JSON.parse_string(str(res.json.get("payload", "null")))}
	var message := "Couldn't reach the server. Check your internet and try again."
	if typeof(res.json) == TYPE_DICTIONARY and str(res.json.get("message", "")) != "":
		message = str(res.json.message)
	return {"ok": false, "error": message, "code": res.code}


## Calls a server function (Nakama RPC). Returns the parsed JSON reply, or null on failure.
func call_rpc(rpc_id: String, payload: Dictionary = {}) -> Variant:
	if session_token.is_empty():
		return null
	# Nakama expects the RPC payload as a JSON *string* inside the JSON body.
	var body := JSON.stringify(JSON.stringify(payload))
	var res := await _request(HTTPClient.METHOD_POST, "/v2/rpc/" + rpc_id.uri_encode(), "Bearer " + session_token, body)
	if res.code != 200 or typeof(res.json) != TYPE_DICTIONARY:
		push_warning("RPC %s failed: %s" % [rpc_id, _describe(res)])
		return null
	return JSON.parse_string(str(res.json.get("payload", "null")))


## ACC-008: a random id for this app install, shown nowhere and NOT the sign-in device id (that one is a secret).
func get_install_id() -> String:
	var cfg := ConfigFile.new()
	if FileAccess.file_exists(DEVICE_ID_PATH):
		cfg.load(DEVICE_ID_PATH)
	var existing := str(cfg.get_value("device", "install", ""))
	if existing.length() >= 16:
		return existing
	var new_id := Crypto.new().generate_random_bytes(12).hex_encode()
	cfg.set_value("device", "install", new_id)
	cfg.save(DEVICE_ID_PATH)
	return new_id


## ACC-008: what the player would recognise in their session list ("Pixel 7"), 32 safe characters at most.
static func device_label(model := OS.get_model_name(), os_name := OS.get_name()) -> String:
	var clean := ""
	for ch in model:
		if ch.unicode_at(0) < 128 and (ch.is_valid_identifier() or ch in " .-()" or ch.is_valid_int()):
			clean += ch
	clean = clean.strip_edges().substr(0, 32)
	if clean == "" or clean.to_lower() == "generic":
		return "Android phone" if os_name == "Android" else (os_name + " device").substr(0, 32)
	return clean


## Random ID created on first launch and kept on the phone. Not linked to the hardware (minimal data).
func get_device_id() -> String:
	if device_id_override != "":
		return device_id_override
	var cfg := ConfigFile.new()
	if FileAccess.file_exists(DEVICE_ID_PATH) and cfg.load(DEVICE_ID_PATH) == OK:
		var existing := str(cfg.get_value("device", "id", ""))
		if existing.length() >= 10:
			return existing
	var new_id := "dev-" + Crypto.new().generate_random_bytes(16).hex_encode()
	cfg.set_value("device", "id", new_id)
	cfg.save(DEVICE_ID_PATH)
	return new_id


# ---------------------------------------------------------------- helpers

func _request(method: HTTPClient.Method, path: String, authorization: String, body: String) -> Dictionary:
	requests_made += 1
	var http := HTTPRequest.new()
	http.timeout = REQUEST_TIMEOUT_S
	add_child(http)
	var headers := PackedStringArray(["Content-Type: application/json", "Authorization: " + authorization])
	var err := http.request(base_url + path, headers, method, body)
	if err != OK:
		http.queue_free()
		return {"code": 0, "json": null, "error": "request error %d" % err}
	var result: Array = await http.request_completed
	http.queue_free()
	DataMeter.add_http(body.length(), (result[3] as PackedByteArray).size())   # UX-008
	var text: String = (result[3] as PackedByteArray).get_string_from_utf8()
	return {"code": result[1], "json": JSON.parse_string(text) if not text.is_empty() else null,
		"error": "" if result[0] == HTTPRequest.RESULT_SUCCESS else "network error %d" % result[0]}


func _describe(res: Dictionary) -> String:
	if not str(res.get("error", "")).is_empty():
		return res.error
	if typeof(res.json) == TYPE_DICTIONARY and res.json.has("message"):
		return "HTTP %d: %s" % [res.code, res.json["message"]]
	return "HTTP %d" % res.code


## The session token is a JWT; its middle part holds the user ID ("uid").
func _user_id_from_token(token: String) -> String:
	var parts := token.split(".")
	if parts.size() < 2:
		return ""
	var b64 := parts[1].replace("-", "+").replace("_", "/")
	while b64.length() % 4 != 0:
		b64 += "="
	var claims: Variant = JSON.parse_string(Marshalls.base64_to_utf8(b64))
	return str(claims.get("uid", "")) if typeof(claims) == TYPE_DICTIONARY else ""


func _set_status(new_status: Status, message: String) -> void:
	status = new_status
	status_message = message
	EventBus.backend_status_changed.emit(status, status_message)
