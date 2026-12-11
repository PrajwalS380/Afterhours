extends Node
## A headless phone in an online TERRITORY ZERO (FUT-007 part 2, D-1206). Its body is played by a bot that goes for
## the points its team doesn't hold (from the phone's mirror of the match state).
## godot --headless --path . res://tests/integration/territory_net_sim.tscn -- --port 7802 --token t --cert-b64 <c> --name A --duo a1a1 --seconds 90
## Prints "TERRITORY NET CLIENT <name> PASS/FAIL": joined Pier Zero, snapshots and the match state arrived, my body
## followed the server and the results came with a score.

const Cmdline := preload("res://game/core/cmdline.gd")

var _client: TerritoryClientMatch
var _brain: BotBrain
var _seconds := 90.0
var _name := "Bot"
var _results := {}
var _done := false
var _t0 := 0
var _t_join := 0
var _t_results := 0
var _owners := {}


func _ready() -> void:
	var args := Cmdline.current()
	_seconds = float(args.get("seconds", 90))
	_t0 = Time.get_ticks_msec()
	_name = str(args.get("name", "Bot"))
	NetService.player_name = _name
	NetService.match_duo = str(args.get("duo", ""))   # a private room's team key
	_client = TerritoryClientMatch.new()
	_client.with_environment = false
	_client.with_nav = true
	add_child(_client)
	_client.joined.connect(_on_joined)
	_client.points_changed.connect(func(ids: Array) -> void:
		for id in ids:
			_owners["%s%d" % [id, int(_client.territory.points[id].owner)]] = true)
	_client.results.connect(func(r: Dictionary) -> void:
		_results = r
		_t_results = Time.get_ticks_msec()
		get_tree().create_timer(2.0).timeout.connect(_finish))
	NetService.connect_to_server(str(args.get("host", "127.0.0.1")), int(args.get("port", 7802)), str(args.get("token", "")),
		NetService.cert_from_args(args))
	get_tree().create_timer(_seconds).timeout.connect(_finish)


func _on_joined() -> void:
	_t_join = Time.get_ticks_msec()
	_brain = BotBrain.new()
	_brain.difficulty = 0.6
	_brain.use_navigation = true
	add_child(_brain)
	_brain.setup(_client.me, 77 + _client.seat)
	_brain.set_physics_process(false)   # TerritoryClientMatch asks it for commands instead
	_brain.objective_provider = func(b: PlayerBody) -> Dictionary:
		if not b.is_alive():
			return {}
		var id := TerritoryMatch.target_for(_client.territory, b.team, _client.seat % TerritoryConfig.TEAM_SIZE)
		return {"pos": TerritoryConfig.POINTS[id], "push": true}
	_client.input_source = func() -> InputCommand: return _brain.think(1.0 / 30.0)
	print("TERRITORY NET CLIENT %s joined: seat %d of %d bodies, team %d" % [_name, _client.seat, _client.bodies.size(), _client.me.team])


func _finish() -> void:
	if _done:
		return
	_done = true
	var t_end := _t_results if _t_results > 0 else Time.get_ticks_msec()
	var in_match := (t_end - _t_join) / 1000.0 if _t_join > 0 else 0.0
	var expected := maxf(in_match - 4.0, 5.0) * 30.0 * 0.6
	print("TERRITORY NET CLIENT %s: seat %d, team %d, %.1f s in the match, %d snapshots, %d corrections (avg %.2f m), %d states, owners seen %s, results %s" % [
		_name, _client.seat, _client.me.team if _client.me else -1, in_match, _client.snapshots_received, _client.corrections,
		_client.average_correction(), _client.states_received, _owners.keys(), _results.get("score", "none yet")])
	var ok: bool = _client.joined_ok and _client.mode == "territory" and _client.snapshots_received > expected \
		and _client.average_correction() < 1.0 and _client.states_received > 20 and not _owners.is_empty() \
		and _results.get("score") is Array and (_results.get("kills") as Array).size() == 12
	print("TERRITORY NET CLIENT %s %s" % [_name, "PASS" if ok else "FAIL"])
	_brain = null
	NetService.disconnect_from_server()
	get_tree().quit(0 if ok else 1)
