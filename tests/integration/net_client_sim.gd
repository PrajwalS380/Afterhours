extends Node
## A headless phone that joins an online LAST CALL match and plays it with a bot (Step 1.7 test).
## godot --headless --path . res://tests/integration/net_client_sim.tscn -- --port 7792 --token t --name A --seconds 40
## Prints "NET CLIENT <name> PASS/FAIL" with snapshot, correction and hit statistics.

const Cmdline := preload("res://game/core/cmdline.gd")

var _client: ClientMatch
var _brain: BotBrain
var _hits := 0
var _seconds := 40.0
var _name := "Bot"


func _ready() -> void:
	var args := Cmdline.current()
	_seconds = float(args.get("seconds", 40))
	_name = str(args.get("name", "Bot"))
	NetService.player_name = _name
	_client = ClientMatch.new()
	_client.with_environment = false
	add_child(_client)
	_client.joined.connect(_on_joined)
	_client.hit_confirmed.connect(func(_s: Dictionary) -> void: _hits += 1)
	NetService.connect_to_server(str(args.get("host", "127.0.0.1")), int(args.get("port", 7792)), str(args.get("token", "")))
	get_tree().create_timer(_seconds).timeout.connect(_finish)


func _on_joined() -> void:
	_brain = BotBrain.new()
	_brain.difficulty = 0.5
	_brain.use_navigation = true
	add_child(_brain)
	_brain.setup(_client.me, 99)
	_brain.set_physics_process(false)   # ClientMatch asks it for commands instead
	_client.input_source = func() -> InputCommand: return _brain.think(1.0 / 30.0)
	print("NET CLIENT %s joined seat %d (%s)" % [_name, _client.seat, ", ".join(_client.bodies.map(func(b): return b.display_name).slice(0, 4))])


func _finish() -> void:
	var expected := (_seconds - 12.0) * 30.0 * 0.6   # minus connect + lobby time, allow loss/jitter
	var ok: bool = _client.joined_ok and _client.snapshots_received > expected and _client.average_correction() < 1.0
	print("NET CLIENT %s: seat %d, %d snapshots, %d corrections (avg %.2f m), %d confirmed hits, at %s" % [
		_name, _client.seat, _client.snapshots_received, _client.corrections, _client.average_correction(), _hits,
		_client.me.global_position if _client.me else Vector3.ZERO])
	print("NET CLIENT %s %s" % [_name, "PASS" if ok else "FAIL"])
	get_tree().quit(0 if ok else 1)
