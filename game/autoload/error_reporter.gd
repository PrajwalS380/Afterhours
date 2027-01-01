extends Node
## Error reporting (OPS-010), autoload "ErrorReporter". Catches script and engine errors through Godot's
## Logger and sends them to Sentry — only when a DSN is configured (docs/ops/sentry-setup.md).
## Privacy (safety-and-compliance.md): reports carry the build, platform, quality tier and the error
## location only. Never player names, chat, device ids, positions or anything typed by a player.
## Limits: at most MAX_PER_SESSION reports, duplicates (same place + message) sent once.
## Native engine crashes need Sentry's native SDK (a binary plugin) — later.

const ErrorConfig := preload("res://game/core/error_config.gd")
const BuildInfo := preload("res://game/core/build_info.gd")
const MAX_PER_SESSION := 20

var dsn := ""
var endpoint := ""
var public_key := ""
var sent := 0
var captured: Array[Dictionary] = []      ## also kept locally for the performance/debug overlay and tests

var _logger: _Capture
var _seen := {}
var _mutex := Mutex.new()
var _pending: Array[Dictionary] = []


class _Capture extends Logger:
	var owner: Node

	func _log_error(function: String, file: String, line: int, code: String, rationale: String,
			_editor_notify: bool, error_type: int, script_backtraces: Array[ScriptBacktrace]) -> void:
		if not is_instance_valid(owner):   # the game is closing and the reporter has gone (D-1596)
			return
		var frames := []
		for bt in script_backtraces:
			for i in bt.get_frame_count():
				frames.append({"function": bt.get_frame_function(i), "filename": bt.get_frame_file(i), "lineno": bt.get_frame_line(i)})
		owner.call_deferred("_queue", {"function": function, "file": file, "line": line,
			"message": rationale if rationale != "" else code, "type": error_type, "frames": frames})

	func _log_message(_message: String, _error: bool) -> void:
		pass


func _ready() -> void:
	dsn = OS.get_environment("SENTRY_DSN") if ErrorConfig.SENTRY_DSN == "" else ErrorConfig.SENTRY_DSN
	_parse_dsn(dsn)
	_logger = _Capture.new()
	_logger.owner = self
	OS.add_logger(_logger)


## Stop listening before we are freed: the engine can still log while it shuts down.
func _exit_tree() -> void:
	LooseJobs.take_all()
	if _logger != null:
		OS.remove_logger(_logger)
		_logger = null


## https://<key>@<host>/<project> → envelope endpoint + key. Invalid/empty → reporting off.
func _parse_dsn(value: String) -> void:
	endpoint = ""
	public_key = ""
	var rx := RegEx.create_from_string("^https://([0-9a-f]+)@([^/]+)/(\\d+)$")
	var m := rx.search(value.strip_edges())
	if m:
		public_key = m.get_string(1)
		endpoint = "https://%s/api/%s/envelope/" % [m.get_string(2), m.get_string(3)]


func enabled() -> bool:
	return endpoint != ""


func _queue(err: Dictionary) -> void:
	var key := "%s:%d:%s" % [err.file, err.line, err.message]
	if _seen.has(key) or captured.size() >= MAX_PER_SESSION:
		return
	_seen[key] = true
	var event := build_event(err)
	captured.append(event)
	if enabled():
		_send(event)


## The Sentry event for one error. Public for tests.
func build_event(err: Dictionary) -> Dictionary:
	var frames := []
	for f in err.get("frames", []):
		frames.push_front({"function": str(f.function), "filename": str(f.filename), "lineno": int(f.lineno), "in_app": true})
	return {
		"event_id": _uuid(),
		"timestamp": Time.get_unix_time_from_system(),
		"platform": "other",
		"level": "error",
		"logger": "godot",
		"release": "afterhours@%s" % BuildInfo.VERSION,
		"environment": "server" if NetService.is_server_mode() else "dev",
		"message": {"formatted": str(err.message).left(500)},
		"tags": {"build": str(BuildInfo.BUILD_NUMBER), "os": OS.get_name(), "tier": Graphics.tier_name(),
			"where": "%s:%d" % [str(err.file).get_file(), int(err.line)]},
		"exception": {"values": [{"type": "GodotError", "value": str(err.message).left(500),
			"stacktrace": {"frames": frames}}]},
	}


func _send(event: Dictionary) -> void:
	if sent >= MAX_PER_SESSION:
		return
	sent += 1
	var header := JSON.stringify({"event_id": event.event_id, "sent_at": Time.get_datetime_string_from_system(true) + "Z"})
	var body := "%s\n%s\n%s\n" % [header, JSON.stringify({"type": "event"}), JSON.stringify(event)]
	var http := HTTPRequest.new()
	http.timeout = 10.0
	add_child(http)
	http.request_completed.connect(func(_r: int, _c: int, _h: PackedStringArray, _b: PackedByteArray) -> void: http.queue_free())
	var auth := "X-Sentry-Auth: Sentry sentry_version=7, sentry_key=%s, sentry_client=afterhours/%s" % [public_key, BuildInfo.VERSION]
	http.request(endpoint, PackedStringArray(["Content-Type: application/x-sentry-envelope", auth]), HTTPClient.METHOD_POST, body)


static func _uuid() -> String:
	return Crypto.new().generate_random_bytes(16).hex_encode()
