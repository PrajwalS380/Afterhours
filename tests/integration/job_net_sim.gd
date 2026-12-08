extends Node
## A headless phone in an online Glass Towers job (DR-016, D-1052). Its body is played by a bot that follows the
## crew's lead bot, so the job moves on by itself.
## godot --headless --path . res://tests/integration/job_net_sim.tscn -- --port 7793 --token t --cert-b64 <c> --name A --seconds 90
## Prints "JOB NET CLIENT <name> PASS/FAIL": joined, snapshots, the job's stages and the pooled guards arrived.

const Cmdline := preload("res://game/core/cmdline.gd")

var _client: JobClientMatch
var _brain: BotBrain
var _seconds := 90.0
var _name := "Bot"
var _job_events := 0
var _best_stage := 0
var _seen_awake := false
var _results := {}

var _t_start := 0                       ## when this phone started
var _t_join := 0                        ## when its join arrived (a slow runner may spend a while loading first)


func _ready() -> void:
	_t_start = Time.get_ticks_msec()
	var args := Cmdline.current()
	_seconds = float(args.get("seconds", 90))
	_name = str(args.get("name", "Bot"))
	NetService.player_name = _name
	NetService.match_approach = str(args.get("approach", "loud"))
	_client = JobClientMatch.new()
	_client.with_environment = false
	add_child(_client)
	_client.joined.connect(_on_joined)
	_client.job_changed.connect(func() -> void:
		_job_events += 1
		_best_stage = maxi(_best_stage, _client.job.stage_index))
	_client.results.connect(func(r: Dictionary) -> void: _results = r)
	NetService.connect_to_server(str(args.get("host", "127.0.0.1")), int(args.get("port", 7793)), str(args.get("token", "")),
		NetService.cert_from_args(args))
	get_tree().create_timer(_seconds).timeout.connect(_finish)


func _on_joined() -> void:
	_t_join = Time.get_ticks_msec()
	_brain = BotBrain.new()
	_brain.difficulty = 0.6
	add_child(_brain)
	_brain.setup(_client.me, 77 + _client.seat)
	_brain.set_physics_process(false)   # JobClientMatch asks it for commands instead
	for b in _client.crew_bodies:
		if b != _client.me and not b.display_name.begins_with("Alpha") and not b.display_name.begins_with("Bravo"):
			_brain.leader = b             # tag along with a crew bot
			break
	_client.input_source = func() -> InputCommand: return _brain.think(1.0 / 30.0)
	print("JOB NET CLIENT %s joined seat %d of %d bodies, approach %s" % [_name, _client.seat, _client.bodies.size(), _client.job.approach])


func _physics_process(_dt: float) -> void:
	if _client.joined_ok and not _seen_awake:
		for i in _client.bodies.size():
			if i < _client.kinds.size() and _client.kinds[i] != "crew" and not _client.bodies[i].extracted:
				_seen_awake = true


func _finish() -> void:
	# Snapshots can only arrive after my join: 60 % of 30 a second, less a few seconds' slack (as in siege_net_sim).
	var in_match := (Time.get_ticks_msec() - _t_join) / 1000.0 if _t_join > 0 else 0.0
	var expected := maxf(in_match - 4.0, 5.0) * 30.0 * 0.6
	print("JOB NET CLIENT %s: joined after %.1f s, %.1f s in the match" % [_name, (_t_join - _t_start) / 1000.0 if _t_join > 0 else -1.0, in_match])
	var parked := 0
	for i in _client.bodies.size():
		if _client.bodies[i].extracted:
			parked += 1
	print("JOB NET CLIENT %s: seat %d, %d snapshots, %d corrections (avg %.2f m), %d job events, best stage %d, guards awake %s, %d parked, results %s" % [
		_name, _client.seat, _client.snapshots_received, _client.corrections, _client.average_correction(), _job_events,
		_best_stage, _seen_awake, parked, "success=%s bags=%d" % [_results.success, int(_results.bags_secured)] if not _results.is_empty() else "none yet"])
	var ok: bool = _client.joined_ok and _client.mode == "job" and _client.snapshots_received > expected \
		and _client.average_correction() < 1.0 and _job_events > 20 and _seen_awake and _best_stage >= 1
	print("JOB NET CLIENT %s %s" % [_name, "PASS" if ok else "FAIL"])
	get_tree().quit(0 if ok else 1)
