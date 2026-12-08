extends Node
## A headless phone in an online heist (DR-055, D-1091). Its body is played by a bot that tags along with the crew's
## bot, which works the plan (loud in CI: it forces the doors, so the alarm and the police come quickly).
## godot --headless --path . res://tests/integration/heist_net_sim.tscn -- --port 7797 --token t --cert-b64 <c> --name A --seconds 90
## Prints "HEIST NET CLIENT <name> PASS/FAIL": joined on the same building, snapshots, the heist's state arrived, a
## door opened, the alarm went and the pooled police came into play.

const Cmdline := preload("res://game/core/cmdline.gd")

var _client: HeistClientMatch
var _brain: BotBrain
var _seconds := 90.0
var _name := "Bot"
var _events := 0
var _door := false
var _alarm := false
var _police_awake := false
var _results := {}
var _done := false
var _t0 := 0


func _ready() -> void:
	var args := Cmdline.current()
	_seconds = float(args.get("seconds", 90))
	_t0 = Time.get_ticks_msec()
	_name = str(args.get("name", "Bot"))
	NetService.player_name = _name
	_client = HeistClientMatch.new()
	_client.with_environment = false
	_client.with_nav = true
	add_child(_client)
	_client.joined.connect(_on_joined)
	_client.heist_changed.connect(func() -> void:
		_events += 1
		_alarm = _alarm or _client.heist.alarm
		for id in _client.building.doors:
			if _client.building.is_open(id):
				_door = true)
	_client.results.connect(func(r: Dictionary) -> void:
		_results = r
		get_tree().create_timer(2.0).timeout.connect(_finish))   # the server closes soon after the end
	NetService.connect_to_server(str(args.get("host", "127.0.0.1")), int(args.get("port", 7797)), str(args.get("token", "")),
		NetService.cert_from_args(args))
	get_tree().create_timer(_seconds).timeout.connect(_finish)


func _on_joined() -> void:
	_brain = BotBrain.new()
	_brain.difficulty = 0.6
	_brain.use_navigation = true
	add_child(_brain)
	_brain.setup(_client.me, 91 + _client.seat)
	_brain.set_physics_process(false)   # HeistClientMatch asks it for commands instead
	for i in _client.bodies.size():
		var b := _client.bodies[i]
		if b != _client.me and i < _client.kinds.size() and _client.kinds[i] == "crew" and b.display_name.ends_with("(bot)"):
			_brain.leader = b             # tag along with the crew bot
			break
	_client.input_source = func() -> InputCommand: return _brain.think(1.0 / 30.0)
	print("HEIST NET CLIENT %s joined seat %d of %d bodies, target %s, %d rooms" % [_name, _client.seat, _client.bodies.size(),
		_client.heist.layout.template, _client.heist.layout.rooms.size()])


func _physics_process(_dt: float) -> void:
	if _client.joined_ok and not _police_awake:
		for i in _client.bodies.size():
			if i < _client.kinds.size() and _client.kinds[i] == "police" and not _client.bodies[i].extracted:
				_police_awake = true


func _finish() -> void:
	if _done:
		return
	_done = true
	var played := (Time.get_ticks_msec() - _t0) / 1000.0
	var expected := (played - 12.0) * 30.0 * 0.6
	var leaks: Array = []
	if _client.joined_ok:
		# The phone must never learn the guards' rounds, the camera cycles or tonight's twists before they happen.
		if not _client.heist.layout.guards.is_empty():
			leaks.append("guards")
		if _client.heist.layout.twists.size() > 0:
			leaks.append("twists")
	print("HEIST NET CLIENT %s: seat %d, %d snapshots, %d corrections (avg %.2f m), %d heist events, door %s, alarm %s, police %s, leaks %s, results %s" % [
		_name, _client.seat, _client.snapshots_received, _client.corrections, _client.average_correction(), _events, _door,
		_alarm, _police_awake, leaks, "%s/%s" % [_results.get("reason", ""), _results.get("path", "")] if not _results.is_empty() else "none yet"])
	var ok: bool = _client.joined_ok and _client.mode == "heist" and _client.snapshots_received > expected \
		and _client.average_correction() < 1.0 and _events > 20 and _door and _alarm and _police_awake and leaks.is_empty()
	print("HEIST NET CLIENT %s %s" % [_name, "PASS" if ok else "FAIL"])
	_brain = null
	NetService.disconnect_from_server()
	get_tree().quit(0 if ok else 1)
