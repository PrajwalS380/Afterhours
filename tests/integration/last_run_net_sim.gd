extends Node
## A headless phone in the Last Run on the game server (DR-051, D-1086). A bot plays the phone's body.
## godot --headless --path . res://tests/integration/last_run_net_sim.tscn -- --port 7796 --token t --cert-b64 <c> --seconds 90
## Prints "LAST RUN NET CLIENT PASS/FAIL": joined with police and parked escorts, snapshots, the van glided along its
## route on the phone, a cache opened on the server and its result came back.

const Cmdline := preload("res://game/core/cmdline.gd")

var _client: LastRunClientMatch
var _brain: BotBrain
var _seconds := 90.0
var _events := 0
var _results := {}
var _van_m := 0.0
var _van_last := Vector3.INF
var _done := false


func _ready() -> void:
	var args := Cmdline.current()
	_seconds = float(args.get("seconds", 90))
	NetService.player_name = "Runner"
	_client = LastRunClientMatch.new()
	_client.with_environment = false
	_client.with_nav = true
	add_child(_client)
	_client.joined.connect(_on_joined)
	_client.run_changed.connect(func() -> void: _events += 1)
	_client.results.connect(func(r: Dictionary) -> void:
		_results = r
		print("LAST RUN NET CLIENT results ", r)
		get_tree().create_timer(1.0).timeout.connect(_finish))   # leave before the server closes
	NetService.connect_to_server(str(args.get("host", "127.0.0.1")), int(args.get("port", 7796)), str(args.get("token", "")),
		NetService.cert_from_args(args))
	get_tree().create_timer(_seconds).timeout.connect(_finish)


func _on_joined() -> void:
	_brain = BotBrain.new()
	_brain.difficulty = 0.8
	_brain.use_navigation = true
	# Police notice people within 22 m. With a bot's usual 75 m sight it kept breaking its 10 s hold on the cache to trade
	# shots with patrols 40-65 m off that never saw it, and some runs ended with no cache open (D-1555).
	_brain.view_range = 30.0
	add_child(_brain)
	_brain.setup(_client.me, 77)
	_brain.set_physics_process(false)   # LastRunClientMatch asks it for commands instead
	_brain.objective_provider = func(b: PlayerBody) -> Dictionary:
		return LastRunMatch.runner_goal(_client.run, b) if _client.run.running else {}
	_client.input_source = func() -> InputCommand: return _brain.think(1.0 / 30.0)
	print("LAST RUN NET CLIENT joined seat %d of %d bodies, kinds %s, %d caches" % [_client.seat, _client.bodies.size(),
		_client.kinds, _client.run.caches.size()])


func _physics_process(_dt: float) -> void:
	if not _client.joined_ok:
		return
	var p := _client.van.global_position
	if _van_last != Vector3.INF:
		_van_m += p.distance_to(_van_last)
	_van_last = p


func _finish() -> void:
	if _done:
		return
	_done = true
	var parked := 0
	for b in _client.bodies:
		if b.extracted:
			parked += 1
	print("LAST RUN NET CLIENT: %d snapshots, %d corrections (avg %.2f m), %d run events, van %s drove %.0f m, caches opened %d, %d parked, results %s" % [
		_client.snapshots_received, _client.corrections, _client.average_correction(), _events, _client.van.state, _van_m,
		_client.run.opened.size(), parked, _results])
	var ok: bool = _client.joined_ok and _client.mode == "last_run" and _client.snapshots_received > 300 \
		and _client.average_correction() < 1.0 and _events > 100 and _van_m > 50.0 and _client.run.opened.size() >= 1 \
		and not _results.is_empty()
	print("LAST RUN NET CLIENT %s" % ("PASS" if ok else "FAIL"))
	get_tree().quit(0 if ok else 1)
