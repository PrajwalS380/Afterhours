extends Node
## A headless phone doing a night contract on the game server (DR-051, D-1085). A bot plays the phone's body.
## godot --headless --path . res://tests/integration/contract_net_sim.tscn -- --port 7794 --token t --cert-b64 <c> --seconds 80
## Prints "CONTRACT NET CLIENT PASS/FAIL": joined with the pooled bodies, snapshots, the contract's stages arrived
## from the server and its result came back.

const Cmdline := preload("res://game/core/cmdline.gd")

var _client: ContractClientMatch
var _brain: BotBrain
var _seconds := 80.0
var _events := 0
var _best_stage := 0
var _results := {}


func _ready() -> void:
	var args := Cmdline.current()
	_seconds = float(args.get("seconds", 80))
	NetService.player_name = "Courier"
	_client = ContractClientMatch.new()
	_client.with_environment = false
	_client.with_nav = true
	add_child(_client)
	_client.joined.connect(_on_joined)
	_client.contract_changed.connect(func() -> void:
		_events += 1
		_best_stage = maxi(_best_stage, _client.contract.stage_index))
	_client.results.connect(func(r: Dictionary) -> void:
		_results = r
		print("CONTRACT NET CLIENT results ", r)
		# Leave before the server closes (it shuts down a few seconds after the result).
		get_tree().create_timer(1.0).timeout.connect(_finish))
	NetService.connect_to_server(str(args.get("host", "127.0.0.1")), int(args.get("port", 7794)), str(args.get("token", "")),
		NetService.cert_from_args(args))
	get_tree().create_timer(_seconds).timeout.connect(_finish)


func _on_joined() -> void:
	_brain = BotBrain.new()
	_brain.difficulty = 0.8
	_brain.use_navigation = true
	add_child(_brain)
	_brain.setup(_client.me, 77)
	_brain.set_physics_process(false)   # ContractClientMatch asks it for commands instead
	_brain.objective_provider = func(b: PlayerBody) -> Dictionary:
		return ContractMatch.contractor_goal(_client.contract, b) if _client.contract.running else {}
	_client.input_source = func() -> InputCommand: return _brain.think(1.0 / 30.0)
	print("CONTRACT NET CLIENT joined seat %d of %d bodies (%s), kinds %s" % [_client.seat, _client.bodies.size(),
		_client.contract.kind, _client.kinds])


var _dbg := 0
var _done := false


func _physics_process(_dt: float) -> void:
	_dbg += 1
	if _client.joined_ok and _brain and _dbg % 150 == 0 and OS.get_cmdline_user_args().has("--debug"):
		print("  dbg me=%s mode=%s obj=%s interact=%s stage=%d" % [_client.me.global_position.snapped(Vector3.ONE * 0.1), _brain.mode,
			_brain._objective, _client.me.interact_held, _client.contract.stage_index])


func _finish() -> void:
	if _done:
		return
	_done = true
	var parked := 0
	for b in _client.bodies:
		if b.extracted:
			parked += 1
	print("CONTRACT NET CLIENT: %d snapshots, %d corrections (avg %.2f m), %d contract events, best stage %d, %d parked, results %s" % [
		_client.snapshots_received, _client.corrections, _client.average_correction(), _events, _best_stage, parked, _results])
	var ok: bool = _client.joined_ok and _client.mode == "contract" and _client.snapshots_received > 300 \
		and _client.average_correction() < 1.0 and _events > 20 and _best_stage >= 1 and not _results.is_empty()
	print("CONTRACT NET CLIENT %s" % ("PASS" if ok else "FAIL"))
	get_tree().quit(0 if ok else 1)
