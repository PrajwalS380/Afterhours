extends Node
## A headless phone answering a police call online (DR-058, D-1099). Its officer is played by a bot that waits on the
## beat, chases the suspect once the call is out, tases and cuffs them and walks them to the van.
## godot --headless --path . res://tests/integration/police_net_sim.tscn -- --port 7798 --token t --cert-b64 <c> --name A --seconds 90
## Prints "POLICE NET CLIENT <name> PASS/FAIL": joined, snapshots, the call's state arrived, the call went out, the
## suspect showed up restrained in the snapshots and the server booked them with no violations.

const Cmdline := preload("res://game/core/cmdline.gd")

var _client: PoliceClientMatch
var _brain: BotBrain
var _seconds := 90.0
var _name := "Bot"
var _events := 0
var _heard_call := false
var _saw_restrained := false
var _results := {}
var _done := false
var _t0 := 0


func _ready() -> void:
	var args := Cmdline.current()
	_seconds = float(args.get("seconds", 90))
	_t0 = Time.get_ticks_msec()
	_name = str(args.get("name", "Bot"))
	NetService.player_name = _name
	_client = PoliceClientMatch.new()
	_client.with_environment = false
	_client.with_nav = true
	add_child(_client)
	_client.joined.connect(_on_joined)
	_client.police_changed.connect(func() -> void:
		_events += 1
		_heard_call = _heard_call or not _client.call.is_empty())
	_client.results.connect(func(r: Dictionary) -> void:
		_results = r
		get_tree().create_timer(2.0).timeout.connect(_finish))   # the server closes soon after the end
	NetService.connect_to_server(str(args.get("host", "127.0.0.1")), int(args.get("port", 7798)), str(args.get("token", "")),
		NetService.cert_from_args(args))
	get_tree().create_timer(_seconds).timeout.connect(_finish)


func _on_joined() -> void:
	_brain = BotBrain.new()
	_brain.difficulty = 0.65
	_brain.use_navigation = true
	_brain.careful = true
	_brain.fov_deg = 120.0
	add_child(_brain)
	_brain.setup(_client.me, 77 + _client.seat)
	_brain.view_range = 11.0
	_brain.set_physics_process(false)   # PoliceClientMatch asks it for commands instead
	_brain.objective_provider = _objective
	_client.input_source = func() -> InputCommand: return _brain.think(1.0 / 30.0)
	print("POLICE NET CLIENT %s joined seat %d of %d bodies" % [_name, _client.seat, _client.bodies.size()])


## The same plan the server's bot partner follows (PoliceCallMatch.bot_objective), from what the phone can see.
func _objective(b: PlayerBody) -> Dictionary:
	var s := _client.suspect
	if _client.call.is_empty() or s == null:
		return {"pos": PoliceCallMatch.BEAT[_client.seat % PoliceCallMatch.BEAT.size()], "walk": true}
	if s.cuffed:
		return {"pos": PoliceCallMatch.STATION, "walk": true} if s.escort == b else {"pos": PoliceCallMatch.STATION + Vector3(2, 0, 0)}
	if s.can_be_cuffed():
		return {"pos": s.global_position, "interact": true}
	return {"pos": s.global_position}


var _trace := 0.0


func _physics_process(dt: float) -> void:
	_trace += dt
	if _trace >= 5.0 and _client.joined_ok and _client.suspect:
		_trace = 0.0
		var s := _client.suspect
		print("POLICE NET TRACE %s %.0f s %s: me %s %s, suspect %s hands_up %s stunned %.1f cuffed %s led_by_me %s, %d corrections" % [_name, _client.time, _client.stage,
			_client.me.global_position.snappedf(0.1), "seat %d" % _client.seat, s.global_position.snappedf(0.1), s.surrendered, s.stun_left, s.cuffed, s.escort == _client.me, _client.corrections])
	if _client.joined_ok and _client.suspect and _client.suspect.is_restrained():
		_saw_restrained = true


func _finish() -> void:
	if _done:
		return
	_done = true
	var played := (Time.get_ticks_msec() - _t0) / 1000.0
	var expected := minf(played - 12.0, float(_results.get("seconds", played))) * 30.0 * 0.5
	print("POLICE NET CLIENT %s: seat %d, %d snapshots, %d corrections (avg %.2f m), %d police events, call %s, restrained %s, results %s" % [
		_name, _client.seat, _client.snapshots_received, _client.corrections, _client.average_correction(), _events, _heard_call,
		_saw_restrained, "%s/%d" % [_results.get("reason", ""), int(_results.get("violations", -1))] if not _results.is_empty() else "none yet"])
	var ok: bool = _client.joined_ok and _client.mode == "police" and _client.snapshots_received > expected \
		and _client.average_correction() < 1.0 and _events > 20 and _heard_call and _saw_restrained \
		and str(_results.get("reason", "")) == "booked" and int(_results.get("violations", 1)) == 0
	print("POLICE NET CLIENT %s %s" % [_name, "PASS" if ok else "FAIL"])
	_brain = null
	NetService.disconnect_from_server()
	get_tree().quit(0 if ok else 1)
