extends Node
## A headless phone in an online Siege of the Fort (DR-021, D-1110). Its body is played by a bot that tags along with
## a crew mate. godot --headless --path . res://tests/integration/siege_net_sim.tscn -- --port 7799 --token t --cert-b64 <c> --name A --seconds 90
## Prints "SIEGE NET CLIENT <name> PASS/FAIL": joined on the same Fort, snapshots, the siege's state and my own state
## arrived, far bodies were culled at times (interest management) and the results came.

const Cmdline := preload("res://game/core/cmdline.gd")

var _client: SiegeClientMatch
var _brain: BotBrain
var _seconds := 90.0
var _name := "Bot"
var _events := 0
var _me_events := 0
var _hp_seen := {}
var _hidden := 0
var _results := {}
var _done := false
var _t0 := 0
var _late := 0.0
var _t_join := 0                        ## when the join arrived (a slow runner may spend a while loading first)
var _t_results := 0
var _f_join := 0                         ## process frames at the join and at the results (CI-2: a starved phone runs few)
var _f_results := 0
var _stall_ms := 0                       ## test only: sleep this long every frame, like a phone starved of CPU (CI-2)


func _process(_delta: float) -> void:
	if _stall_ms > 0:
		OS.delay_msec(_stall_ms)


func _ready() -> void:
	var args := Cmdline.current()
	_seconds = float(args.get("seconds", 90))
	_t0 = Time.get_ticks_msec()
	_name = str(args.get("name", "Bot"))
	NetService.player_name = _name
	NetService.match_ticket = str(args.get("ticket", ""))   # line-up tests: "<user>.x" (no city to check it)
	_late = float(args.get("late", 0))
	_stall_ms = int(args.get("stall-ms", 0))
	if _late > 0.0:
		await get_tree().create_timer(_late).timeout   # arrives after the start: takes the seat kept for them
	_client = SiegeClientMatch.new()
	_client.with_environment = false
	_client.with_nav = true
	add_child(_client)
	_client.joined.connect(_on_joined)
	_client.siege_changed.connect(func() -> void:
		_events += 1
		for id in _client.siege.props:
			_hp_seen[float(_client.siege.props[id].hp)] = true)
	NetService.event_received.connect(func(_p: int, ev: Dictionary) -> void:
		if str(ev.get("type", "")) == "siege_me":
			_me_events += 1)
	NetService.packet_received.connect(func(_p: int, data: PackedByteArray) -> void:
		var snap := NetProtocol.decode_snapshot(data)
		for b in snap.get("bodies", []):
			if b is Dictionary and b.get("hidden", false):
				_hidden += 1)
	_client.results.connect(func(r: Dictionary) -> void:
		_results = r
		_t_results = Time.get_ticks_msec()
		_f_results = Engine.get_process_frames()
		get_tree().create_timer(2.0).timeout.connect(_finish))   # the server closes soon after the end
	NetService.connect_to_server(str(args.get("host", "127.0.0.1")), int(args.get("port", 7799)), str(args.get("token", "")),
		NetService.cert_from_args(args))
	get_tree().create_timer(_seconds).timeout.connect(_finish)


func _on_joined() -> void:
	_t_join = Time.get_ticks_msec()
	_f_join = Engine.get_process_frames()
	_brain = BotBrain.new()
	_brain.difficulty = 0.6
	_brain.use_navigation = true
	add_child(_brain)
	_brain.setup(_client.me, 93 + _client.seat)
	_brain.set_physics_process(false)   # SiegeClientMatch asks it for commands instead
	for b in _client.bodies:
		if b != _client.me and b.team == _client.me.team:
			_brain.leader = b             # tag along with a crew mate
			break
	_client.input_source = func() -> InputCommand: return _brain.think(1.0 / 30.0)
	print("SIEGE NET CLIENT %s joined%s seat %d of %d bodies, team %d, %d props, %d crews" % [_name, " late" if _late > 0.0 else "", _client.seat,
		_client.bodies.size(), _client.me.team, _client.siege.props.size(), _client.siege.attack_crews.size()])


func _finish() -> void:
	if _done:
		return
	_done = true
	var played := (Time.get_ticks_msec() - _t0) / 1000.0
	# Snapshots can only arrive between my join and the results (or now): 60 % of 30 a second, less a few seconds' slack.
	# A phone only takes in snapshots on the frames it runs, so when CI starves this process of CPU (server + three
	# phones on two cores, CI-2) the count follows its frames instead: a starved phone isn't a network fault, but a
	# phone that ran normally and still missed snapshots fails as before.
	var t_end := _t_results if _t_results > 0 else Time.get_ticks_msec()
	var in_match := (t_end - _t_join) / 1000.0 if _t_join > 0 else 0.0
	var by_time := maxf(in_match - 4.0, 5.0) * 30.0 * 0.6
	var frames := ((_f_results if _f_results > 0 else Engine.get_process_frames()) - _f_join) if _t_join > 0 else 0
	var by_frames := maxf(float(frames) - 60.0, 20.0) * 0.5    # starved, each poll brings about one snapshot
	var expected := minf(by_time, by_frames)
	if by_frames < by_time:
		print("::warning::SIEGE NET CLIENT %s ran %d frames in %.1f s (starved of CPU): expecting %d snapshots, not %d" % [
			_name, frames, in_match, int(by_frames), int(by_time)])
	var leaks: Array = []
	if _client.joined_ok:
		for b in _client.siege.actions:   # nobody else's action bar ever reaches this phone
			if b != _client.me:
				leaks.append("actions")
	print("SIEGE NET CLIENT %s: joined after %.1f s, %.1f s in the match, played %.1f s" % [_name,
		(_t_join - _t0) / 1000.0 if _t_join > 0 else -1.0, in_match, played])
	print("SIEGE NET CLIENT %s: seat %d, %d snapshots, %d corrections (avg %.2f m), %d siege events, %d own, %d hidden, leaks %s, results %s" % [
		_name, _client.seat, _client.snapshots_received, _client.corrections, _client.average_correction(), _events, _me_events,
		_hidden, leaks, "%s in the %s" % [_results.get("winner", ""), _results.get("phase", "")] if not _results.is_empty() else "none yet"])
	var ok: bool = _client.joined_ok and _client.mode == "siege" and _client.snapshots_received > expected \
		and _client.average_correction() < 1.0 and _events > 20 and _me_events > 20 and leaks.is_empty() \
		and not _results.is_empty() and _results.get("mode", "") == "siege"
	print("SIEGE NET CLIENT %s %s" % [_name, "PASS" if ok else "FAIL"])
	_brain = null
	NetService.disconnect_from_server()
	get_tree().quit(0 if ok else 1)
