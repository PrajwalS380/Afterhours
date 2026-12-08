extends Node
## A night contract played by a bot (DR-051 test plan: bot sims for 3 contract types).
## godot --headless --fixed-fps 30 --path . res://tests/integration/contract_sim.tscn -- --kind delivery --seed 11
## Prints "CONTRACT SIM RESULT kind=… ok=… seconds=…" and "CONTRACT SIM PASS" when the contract ended inside its
## time (the stated minutes ±30 %, AC2) having gone through every stage, or failed honestly (down / time) after reaching
## at least its second stage. `--need-ok` makes a failure fail the sim.

const Cmdline := preload("res://game/core/cmdline.gd")

var _ended := false
var _stages: Array = []


func _ready() -> void:
	var args := Cmdline.current()
	var kind := str(args.get("kind", "delivery"))
	var m := ContractMatch.new()
	m.player_is_bot = true
	m.with_environment = false
	add_child(m)
	m.setup(kind, int(args.get("seed", 11)))
	var r := m.rules
	_stages.append(r.stage_id())
	r.stage_changed.connect(func(id: String) -> void:
		_stages.append(id)
		print("  %5.1f s  stage %s" % [r.time, id]))
	r.announced.connect(func(text: String, k: String) -> void: print("  %5.1f s  [%s] %s" % [r.time, k, text]))
	r.match_ended.connect(func(res: Dictionary) -> void: _report(res, kind, args.has("need-ok")))
	for i in int((ContractConfig.max_seconds(kind) + 30.0) * 30.0):
		await get_tree().physics_frame
		if OS.get_cmdline_user_args().has("--debug") and i % 150 == 0:
			var br: BotBrain = m.brain_of.get(m.player)
			print("    dbg %s mode=%s obj=%s carrying=%s" % [m.player.global_position.snapped(Vector3.ONE * 0.1), br.mode, br._objective, r.carrying != null])
		if _ended:
			return
	print("CONTRACT SIM FAIL: the contract never ended")
	get_tree().quit(1)


func _report(res: Dictionary, kind: String, need_ok: bool) -> void:
	_ended = true
	print("CONTRACT SIM RESULT kind=%s ok=%s reason=%s seconds=%.0f stages=%s" % [kind, res.ok, res.reason, res.seconds, _stages])
	var problems := []
	if res.ok and _stages.size() < ContractConfig.KINDS[kind].stages.size():
		problems.append("skipped stages")
	if not res.ok and (need_ok or _stages.size() < 2):
		problems.append("failed (%s) at %s" % [res.reason, res.stage])
	if res.seconds > ContractConfig.max_seconds(kind):
		problems.append("over time")
	if problems.is_empty():
		print("CONTRACT SIM PASS")
		get_tree().quit(0)
	else:
		print("CONTRACT SIM FAIL: ", "; ".join(problems))
		get_tree().quit(1)
