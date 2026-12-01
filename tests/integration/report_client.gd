extends Node
## End-to-end match report test (T-35 + Agent B's B-3): a real player signs in, passes the gate, joins through
## find_match (gets a ticket), plays a short online match on the real game server (a bot plays for it), and
## afterwards must see the other test player in "recently played" — proving ticket → report → Nakama → app.
## godot --headless --path . res://tests/integration/report_client.tscn -- --backend http://127.0.0.1:80 \
##   --device a --name alpha_1 --expect bravo_1
## Prints "REPORT CLIENT <name> PASS" or "… FAIL: <why>".

const Cmdline := preload("res://game/core/cmdline.gd")
const DevConnect := preload("res://game/core/dev_connect.gd")

var api := SocialApi.new()
var _name := ""
var _expect := ""
var _client: ClientMatch
var _brain: BotBrain
var _done := false


func _ready() -> void:
	var args := Cmdline.current()
	_name = str(args.get("name", "alpha"))
	_expect = str(args.get("expect", ""))
	BackendService.configure(str(args.get("backend", "http://127.0.0.1:80")))
	BackendService.device_id_override = "ci-report-" + str(args.get("device", "a"))
	get_tree().create_timer(float(args.get("timeout", 240))).timeout.connect(func() -> void: _finish("timed out"))
	if not await BackendService.sign_in_dev():
		return _finish("sign-in")
	var gate: String = await load("res://tests/integration/gate_helper.gd").pass_gate(api)
	if gate != "":
		return _finish(gate)
	var me: Dictionary = await api.profile_get()
	if not me.data.get("has_username", false) and not (await api.username_set(_name)).ok:
		return _finish("username_set")
	NetService.player_name = _name
	var problem: String = await DevConnect.run()
	if problem != "":
		return _finish("connect: " + problem)
	_client = ClientMatch.new()
	_client.with_environment = false
	add_child(_client)
	_client.joined.connect(_on_joined)
	_client.results.connect(func(_r: Dictionary) -> void: _after_match())
	print("REPORT CLIENT %s connected (ticket %s)" % [_name, "yes" if NetService.match_ticket != "" else "NO"])


func _on_joined() -> void:
	_brain = BotBrain.new()
	_brain.difficulty = 0.5
	add_child(_brain)
	_brain.setup(_client.me, 7)
	_brain.set_physics_process(false)
	_client.input_source = func() -> InputCommand: return _brain.think(1.0 / 30.0)
	print("REPORT CLIENT %s joined match %s" % [_name, _client.match_id()])


func _after_match() -> void:
	print("REPORT CLIENT %s: match over, checking recently played" % _name)
	var match_id := _client.match_id()
	for attempt in 10:
		await get_tree().create_timer(2.0).timeout
		var r: Dictionary = await api.recently_played()
		if r.ok:
			var here := (r.data.get("players", []) as Array).filter(func(p: Dictionary) -> bool: return p.match_id == match_id)
			if here.any(func(p: Dictionary) -> bool: return str(p.username) == _expect):
				print("REPORT CLIENT %s PASS: sees %s from match %s" % [_name, _expect, match_id])
				_done = true
				get_tree().quit(0)
				return
	_finish("%s not in recently played for %s" % [_expect, match_id])


func _finish(why: String) -> void:
	if _done:
		return
	_done = true
	print("REPORT CLIENT %s FAIL: %s" % [_name, why])
	get_tree().quit(1)
