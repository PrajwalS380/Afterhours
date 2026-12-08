extends Node
## A headless phone that joins an online LAST CALL match and plays it with a bot (Step 1.7 test).
## godot --headless --path . res://tests/integration/net_client_sim.tscn -- --port 7792 --token t --name A --seconds 40
## Prints "NET CLIENT <name> PASS/FAIL" with snapshot, correction and hit statistics.

const Cmdline := preload("res://game/core/cmdline.gd")

var _client: ClientMatch
var _brain: BotBrain
var _hits := 0
var _seconds := 40.0
var _name := "Bot"
var _ticks := 0
var _prone_ticks := 0

var _t_start := 0                       ## when this phone started
var _t_join := 0                        ## when its join arrived (a slow runner may spend a while loading first)


func _ready() -> void:
	_t_start = Time.get_ticks_msec()
	var args := Cmdline.current()
	_seconds = float(args.get("seconds", 40))
	_name = str(args.get("name", "Bot"))
	NetService.player_name = _name
	_client = ClientMatch.new()
	_client.with_environment = false
	add_child(_client)
	_client.joined.connect(_on_joined)
	_client.hit_confirmed.connect(func(_s: Dictionary) -> void: _hits += 1)
	NetService.connect_to_server(str(args.get("host", "127.0.0.1")), int(args.get("port", 7792)), str(args.get("token", "")), NetService.cert_from_args(args))
	get_tree().create_timer(_seconds).timeout.connect(_finish)


func _on_joined() -> void:
	_t_join = Time.get_ticks_msec()
	_brain = BotBrain.new()
	_brain.difficulty = 0.5
	_brain.use_navigation = true
	add_child(_brain)
	_brain.setup(_client.me, 99)
	_brain.set_physics_process(false)   # ClientMatch asks it for commands instead
	_client.input_source = _next_command
	print("NET CLIENT %s joined seat %d (%s)" % [_name, _client.seat, ", ".join(_client.bodies.map(func(b): return b.display_name).slice(0, 4))])


## The bot's command, plus Step 1.8 moves now and then so prediction is tested with them too:
## lie down for 2 s every 9 s, and press JUMP every 4 s (vaults when a crate is ahead).
func _next_command() -> InputCommand:
	var cmd := _brain.think(1.0 / 30.0)
	_ticks += 1
	var phase := _ticks % 270
	if phase == 100 or phase == 160:
		cmd.action = InputCommand.Action.PRONE
	if _ticks % 120 == 60:
		cmd.buttons |= InputCommand.Flag.JUMP
	if _client.me.stance == PlayerBody.Stance.PRONE:
		_prone_ticks += 1
	return cmd


func _finish() -> void:
	# Snapshots can only arrive after my join: 60 % of 30 a second, less a few seconds' slack (as in siege_net_sim).
	var in_match := (Time.get_ticks_msec() - _t_join) / 1000.0 if _t_join > 0 else 0.0
	var expected := maxf(in_match - 4.0, 5.0) * 30.0 * 0.6
	print("NET CLIENT %s: joined after %.1f s, %.1f s in the match" % [_name, (_t_join - _t_start) / 1000.0 if _t_join > 0 else -1.0, in_match])
	var ok: bool = _client.joined_ok and _client.snapshots_received > expected and _client.average_correction() < 1.0
	print("NET CLIENT %s: seat %d, %d snapshots, %d corrections (avg %.2f m), %d confirmed hits, at %s" % [
		_name, _client.seat, _client.snapshots_received, _client.corrections, _client.average_correction(), _hits,
		_client.me.global_position if _client.me else Vector3.ZERO])
	print("NET CLIENT %s: %d ticks lying prone" % [_name, _prone_ticks])
	if Cmdline.current().get("mode", "") == "clue_hunt":
		# Clue Hunt online (SYS-M4 AC6): the match is Clue Hunt, the circles arrived, and clue items are mirrored
		# with their kind (some may already be picked up by now, so at least one must still be visible or carried).
		var ch := _client.rules as ClueHuntRules
		var clues := _client.get_children().filter(func(n): return n is LootItem and n.item_id == "clue")
		var kinds_ok := clues.all(func(l): return LootItem.CLUE_NAMES.has(l.clue_kind))
		print("NET CLIENT %s: Clue Hunt mode=%s, %d search circles, %d clue items on the ground" % [_name, _client.mode,
			ch.search_areas.size() if ch else -1, clues.size()])
		ok = ok and ch != null and ch.search_areas.size() == ClueHuntConfig.CLUE_COUNT and kinds_ok
	print("NET CLIENT %s %s" % [_name, "PASS" if ok else "FAIL"])
	get_tree().quit(0 if ok else 1)
