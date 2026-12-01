extends Node
## Opens the real LAST CALL scene in online mode against a local server (Step 1.7): checks that the
## lobby → join → HUD flow works and snapshots keep arriving. Prints "ONLINE SCENE PASS/FAIL".

const Cmdline := preload("res://game/core/cmdline.gd")
const LastCallScene := preload("res://game/modes/last_call/last_call.tscn")
const LastCallScript := preload("res://game/modes/last_call/last_call.gd")

var _lc: Node


func _ready() -> void:
	var args := Cmdline.current()
	var seconds := float(args.get("seconds", 30))
	NetService.player_name = str(args.get("name", "Charlie"))
	NetService.connect_to_server("127.0.0.1", int(args.get("port", 7792)), str(args.get("token", "")), NetService.cert_from_args(args))
	LastCallScript.online_next = true
	_lc = LastCallScene.instantiate()
	add_child(_lc)
	get_tree().create_timer(seconds).timeout.connect(_finish)


func _finish() -> void:
	var c: ClientMatch = _lc.client
	var ok: bool = c != null and c.joined_ok and _lc.hud != null and _lc.minimap != null and c.snapshots_received > 200
	print("ONLINE SCENE: joined %s, seat %d, %d snapshots, HUD %s, clock %s" % [c.joined_ok, c.seat, c.snapshots_received,
		_lc.hud != null, LastCallConfig.clock_text(c.rules.time) if c.rules else "-"])
	print("ONLINE SCENE %s" % ("PASS" if ok else "FAIL"))
	get_tree().quit(0 if ok else 1)
