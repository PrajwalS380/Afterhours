extends Node
## End-to-end test of the Stage 0 exit path (OPS-005):
## app signs in to Nakama → health check → asks for the game server → connects over UDP → gets a ping.
## Usage: godot --headless --path . res://tests/integration/backend_smoke.tscn -- --backend http://127.0.0.1:80
## Exit 0 = pass.

const Cmdline := preload("res://game/core/cmdline.gd")
const DevConnect := preload("res://game/core/dev_connect.gd")
const TIMEOUT_S := 30.0

var _done := false


func _ready() -> void:
	var args := Cmdline.current()
	get_tree().create_timer(TIMEOUT_S).timeout.connect(func() -> void: _finish(false, "timed out (backend: %s / net: %s)" % [BackendService.status_message, NetService.status_message]))
	# Must be encrypted: find_match hands over the server's certificate (DTLS, T-32).
	EventBus.net_latency_changed.connect(func(ms: int) -> void: _finish(NetService.encrypted,
		"signed in as %s, game server ping %d ms, encrypted=%s" % [BackendService.user_id, ms, NetService.encrypted]))
	BackendService.configure(str(args.get("backend", "http://127.0.0.1:80")))
	# Matchmaking needs a confirmed adult who accepted the terms (ACC-004/005); check it's enforced first.
	if not await BackendService.sign_in_dev():
		return _finish(false, "sign-in: " + BackendService.status_message)
	var early: Dictionary = await BackendService.call_rpc_ex("find_match")
	if early.ok:
		return _finish(false, "find_match must refuse players who haven't passed the age/consent gate")
	var gate: String = await load("res://tests/integration/gate_helper.gd").pass_gate(SocialApi.new())
	if gate != "":
		return _finish(false, gate)
	var problem: String = await DevConnect.run()
	if not problem.is_empty():
		_finish(false, problem)


func _finish(passed: bool, detail: String) -> void:
	if _done:
		return
	_done = true
	print("BACKEND SMOKE %s: %s" % ["PASS" if passed else "FAIL", detail])
	NetService.disconnect_from_server()
	get_tree().quit(0 if passed else 1)
