extends Node
## Integration test: connects to a running game server and checks the handshake + ping (OPS-004).
## Usage: godot --headless --path . res://tests/integration/net_smoke.tscn -- \
##          --host 127.0.0.1 --port 7777 --token <token> --expect ok|reject
## Exit 0 = behaved as expected, 1 = not.

const Cmdline := preload("res://game/core/cmdline.gd")
const TIMEOUT_S := 12.0

var _expect := "ok"
var _done := false


func _ready() -> void:
	var args := Cmdline.current()
	_expect = str(args.get("expect", "ok"))
	EventBus.net_latency_changed.connect(_on_latency)
	EventBus.net_status_changed.connect(_on_status)
	get_tree().create_timer(TIMEOUT_S).timeout.connect(_on_timeout)
	NetService.connect_to_server(str(args.get("host", "127.0.0.1")), int(args.get("port", 7777)), str(args.get("token", "")), NetService.cert_from_args(args))


func _on_latency(ms: int) -> void:
	if _expect == "ok":
		_finish(true, "connected to match %s, ping %d ms" % [NetService.match_id, ms])


func _on_status(status: int, message: String) -> void:
	if status == NetService.Status.FAILED:
		_finish(_expect == "reject", "connection failed: " + message)


func _on_timeout() -> void:
	_finish(false, "timed out after %.0f s (status %s: %s)" % [TIMEOUT_S, NetService.status_name(), NetService.status_message])


func _finish(passed: bool, detail: String) -> void:
	if _done:
		return
	_done = true
	print("NET SMOKE %s (expect=%s): %s" % ["PASS" if passed else "FAIL", _expect, detail])
	NetService.disconnect_from_server()
	get_tree().quit(0 if passed else 1)
