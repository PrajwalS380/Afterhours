extends Node
## From nothing to playing (LB-7): a new phone signs in, passes the gate, asks the brain for a place, and plays in it for a
## while: the server must see it walk. Each place in turn, as an app on a real phone does it.
##   godot --headless --path . res://tests/integration/kv_way_in.tscn -- --backend https://name [--seconds 6]
## Prints "KV WAY IN PASS/FAIL …". Exit 0 = pass.

const Cmdline := preload("res://game/core/cmdline.gd")
const TIMEOUT_S := 120.0

var _began := {}
var _packets := 0


func _ready() -> void:
	var a: Dictionary = Cmdline.current()
	get_tree().create_timer(TIMEOUT_S).timeout.connect(func() -> void: _end("timed out (%s / %s)" % [BackendService.status_message, NetService.status_message], ""))
	BackendService.configure(str(a.get("backend", "http://127.0.0.1:80")))
	if not await BackendService.sign_in_dev():
		return _end("sign-in: " + BackendService.status_message, "")
	var gate: String = await load("res://tests/integration/gate_helper.gd").pass_gate(SocialApi.new())
	if gate != "":
		return _end(gate, "")
	NetService.packet_received.connect(func(_p: int, _d: PackedByteArray) -> void: _packets += 1)
	NetService.event_received.connect(func(_p: int, e: Dictionary) -> void: if not str(e.get("type", "")) in ["sv", ""]: _began[str(e.type)] = e)
	var words := ""
	for mode: String in ["survive", "night"]:
		_began = {}
		_packets = 0
		var why := await KvOnline.enter(mode)
		for again in 8:                      # just started: the islands check in after some seconds
			if why == "" or not "full" in why:
				break
			await get_tree().create_timer(3.0).timeout
			why = await KvOnline.enter(mode)
		if why != "":
			return _end("%s: %s" % [mode, why], words)
		if not NetService.encrypted:
			return _end("%s: the line isn't encrypted" % mode, words)
		NetService.send_event_to_server({"type": "here", "z": true})
		await get_tree().create_timer(float(a.get("seconds", 6.0))).timeout
		if _packets < 20:
			return _end("%s: only %d pictures of the night came, %s" % [mode, _packets, _began.keys()], words)
		words += "%s on %s: %s, %d packets; " % [mode, NetService.status_message, _began.keys(), _packets]
		NetService.disconnect_from_server()
		await get_tree().create_timer(0.5).timeout
	_end("", words)


func _end(why: String, words: String) -> void:
	print("KV WAY IN %s: %s%s" % ["PASS" if why == "" else "FAIL", words, why])
	NetService.disconnect_from_server()
	get_tree().quit(0 if why == "" else 1)
