extends Node
## A headless phone at an online fight night (DR-019 part 3, D-1116). Its fighter is played by a FightBrain that only
## makes commands; the phone predicts them and the server decides every hit.
## godot --headless --path . res://tests/integration/fight_club_net_sim.tscn -- --port 7801 --token t --cert-b64 <c> --name A --seconds 120
## Prints "FIGHT NET CLIENT <name> PASS/FAIL": joined the venue, snapshots, fight views and called bouts arrived,
## other fighters' moves showed (fight poses from the snapshot), and the night's results came with my line in them.
## Being walked to the cage or the ropes is a placement, not a correction (FightClubClientMatch.PLACE_JUMP_M).

const Cmdline := preload("res://game/core/cmdline.gd")
const SceneScript := preload("res://game/modes/fight_club/fight_club_scene.gd")

var _client: FightClubClientMatch
var _brain: FightBrain
var _seconds := 120.0
var _name := "Bot"
var _views := 0
var _bouts := 0
var _poses := {}
var _results := {}
var _done := false


func _ready() -> void:
	var args := Cmdline.current()
	_seconds = float(args.get("seconds", 120))
	_name = str(args.get("name", "Bot"))
	NetService.player_name = _name
	_client = FightClubClientMatch.new()
	_client.with_environment = false
	add_child(_client)
	_client.joined.connect(_on_joined)
	_client.view_changed.connect(func(v: Dictionary) -> void:
		_views += 1
		if _brain:
			var opp := SceneScript.opponent_of(v, _client.seat)
			_brain.opponent = _client.bodies[opp] if opp >= 0 else null
			var cage := SceneScript.in_bout(v, _client.seat)
			_brain.ring_center = FightClubConfig.CAGE_CENTER if cage else _client.me.global_position
			_brain.ring_radius = FightClubConfig.CAGE_RADIUS if cage else 0.0)
	_client.bout_called.connect(func(_a: int, _b: int) -> void: _bouts += 1)
	_client.results.connect(func(r: Dictionary) -> void:
		_results = r
		get_tree().create_timer(2.0).timeout.connect(_finish))
	NetService.connect_to_server(str(args.get("host", "127.0.0.1")), int(args.get("port", 7801)), str(args.get("token", "")),
		NetService.cert_from_args(args))
	get_tree().create_timer(_seconds).timeout.connect(_finish)


func _on_joined() -> void:
	_brain = FightBrain.new()
	add_child(_brain)
	_brain.setup(_client.me, 41 + _client.seat, 0.6)
	_brain.drive = false
	_brain.set_physics_process(false)
	_client.input_source = func() -> InputCommand: return _brain.think(1.0 / 30.0)
	print("FIGHT NET CLIENT %s joined: seat %d of %d, bracket of %d" % [_name, _client.seat, _client.bodies.size(), _client.size])


func _physics_process(_dt: float) -> void:
	if _client == null or not _client.joined_ok:
		return
	for b in _client.bodies:
		if b != _client.me and b.melee:
			_poses[b.melee_pose()] = true


func _finish() -> void:
	if _done:
		return
	_done = true
	var row := SceneScript.my_row(_results, _client.seat) if _client.joined_ok else {}
	print("FIGHT NET CLIENT %s: %d snapshots, %d corrections (avg %.2f m), %d views, %d bouts called, poses %s, champion %s, me %s" % [
		_name, _client.snapshots_received, _client.corrections, _client.average_correction(), _views, _bouts, _poses.keys(),
		_results.get("champion", "-"), row])
	var ok: bool = _client.joined_ok and _client.mode == "fight_club" and _client.snapshots_received > 300 and _views > 20 \
		and _client.average_correction() < 1.0 \
		and _bouts >= 3 and _poses.has("guard") and (_poses.has("jab") or _poses.has("jab_hit")) and str(_results.get("champion", "")) != "" \
		and not row.is_empty() and int(row.get("fought", 0)) >= 1
	print("FIGHT NET CLIENT %s %s" % [_name, "PASS" if ok else "FAIL"])
	_brain = null
	NetService.disconnect_from_server()
	get_tree().quit(0 if ok else 1)
