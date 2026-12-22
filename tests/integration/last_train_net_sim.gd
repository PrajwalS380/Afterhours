extends Node
## A headless phone on an online LAST TRAIN (FUT-006 part 2, D-1207). Its body is played by a bot with the offline
## bots' own goals (board, take the strongbox, get off at a station), read from the phone's mirror.
## godot --headless --path . res://tests/integration/last_train_net_sim.tscn -- --port 7803 --token t --cert-b64 <c> --name A --duo a1a1 --seconds 90
## Prints "TRAIN NET CLIENT <name> PASS/FAIL": joined the train, snapshots and the match state arrived, the phone's
## clock kept up with the server's, my body followed the server (aboard: the train never moves) and the results came.

const Cmdline := preload("res://game/core/cmdline.gd")

var _client: LastTrainClientMatch
var _brain: BotBrain
var _seconds := 90.0
var _name := "Bot"
var _results := {}
var _done := false
var _t0 := 0
var _t_join := 0
var _t_results := 0
var _cases := {}
var _drift := 0.0


func _ready() -> void:
	var args := Cmdline.current()
	_seconds = float(args.get("seconds", 90))
	_t0 = Time.get_ticks_msec()
	_name = str(args.get("name", "Bot"))
	NetService.player_name = _name
	NetService.match_duo = str(args.get("duo", ""))   # a private room's team key
	_client = LastTrainClientMatch.new()
	_client.with_environment = false
	add_child(_client)
	_client.joined.connect(_on_joined)
	NetService.event_received.connect(func(_p: int, ev: Dictionary) -> void:
		if str(ev.get("type", "")) == "last_train" and _client.joined_ok:
			_drift = maxf(_drift, absf(float(ev.get("time", 0.0)) - _client.train.time)))
	_client.train_changed.connect(func() -> void: _cases[_client.train.case_state] = true)
	_client.results.connect(func(r: Dictionary) -> void:
		_results = r
		_t_results = Time.get_ticks_msec()
		get_tree().create_timer(2.0).timeout.connect(_finish))
	NetService.connect_to_server(str(args.get("host", "127.0.0.1")), int(args.get("port", 7803)), str(args.get("token", "")),
		NetService.cert_from_args(args))
	get_tree().create_timer(_seconds).timeout.connect(_finish)


func _on_joined() -> void:
	_t_join = Time.get_ticks_msec()
	_brain = BotBrain.new()
	_brain.difficulty = 0.6
	_brain.use_navigation = false
	add_child(_brain)
	_brain.setup(_client.me, 77 + _client.seat)
	_brain.set_physics_process(false)   # LastTrainClientMatch asks it for commands instead
	_brain.objective_provider = func(b: PlayerBody) -> Dictionary: return LastTrainMatch.bot_goal(_client.train, b)
	_client.me.collision_mask |= 1 << (LastTrainMap.BOT_RAIL - 1)   # like the server's bots: never strafe out of a door
	_client.input_source = func() -> InputCommand: return _brain.think(1.0 / 30.0)
	print("TRAIN NET CLIENT %s joined: seat %d of %d bodies, team %d" % [_name, _client.seat, _client.bodies.size(), _client.me.team])


func _finish() -> void:
	if _done:
		return
	_done = true
	var t_end := _t_results if _t_results > 0 else Time.get_ticks_msec()
	var in_match := (t_end - _t_join) / 1000.0 if _t_join > 0 else 0.0
	var expected := maxf(in_match - 4.0, 5.0) * 30.0 * 0.6
	print("TRAIN NET CLIENT %s: seat %d, team %d, %.1f s in the match, %d snapshots, %d corrections (avg %.2f m), %d states, clock drift %.2f s, strongbox %s, results %s" % [
		_name, _client.seat, _client.me.team if _client.me else -1, in_match, _client.snapshots_received, _client.corrections,
		_client.average_correction(), _client.states_received, _drift, _cases.keys(), _results.get("reason", "none yet")])
	var ok: bool = _client.joined_ok and _client.mode == "last_train" and _client.snapshots_received > expected \
		and _client.average_correction() < 1.0 and _client.states_received > 20 and _drift < 1.0 \
		and str(_results.get("reason", "")) != ""
	print("TRAIN NET CLIENT %s %s" % [_name, "PASS" if ok else "FAIL"])
	_brain = null
	NetService.disconnect_from_server()
	get_tree().quit(0 if ok else 1)
