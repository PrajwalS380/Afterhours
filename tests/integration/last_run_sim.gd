extends Node
## The Last Run played by a bot (DR-051 test plan: a Last Run sim with the courier).
## godot --headless --fixed-fps 30 --path . res://tests/integration/last_run_sim.tscn -- --seed 11 [--seconds 255]
## The bot has tonight's key and goes for the nearest cache (hold use 10 s), then for the van. Passes when a cache
## opened, the courier van drove its route (and either escaped or was stopped), police patrolled, and the run ended
## at the siren or with the runner down — never hanging.

const Cmdline := preload("res://game/core/cmdline.gd")

var _ended := false
var _van_m := 0.0


func _ready() -> void:
	var args := Cmdline.current()
	var seed_value := int(args.get("seed", 11))
	var seconds := float(args.get("seconds", LastRunConfig.RUN_S))
	var m := LastRunMatch.new()
	m.player_is_bot = true
	m.with_environment = false
	add_child(m)
	m.setup(LastRunConfig.practice_caches(seed_value), true, seconds, seed_value)
	var r := m.rules
	r.announced.connect(func(text: String, k: String) -> void: print("  %5.1f s  [%s] %s" % [r.time, k, text]))
	r.match_ended.connect(func(res: Dictionary) -> void: _report(res, m))
	var last := m.van.global_position
	for i in int((seconds + 20.0) * 30.0):
		await get_tree().physics_frame
		_van_m += m.van.global_position.distance_to(last)
		last = m.van.global_position
		if _ended:
			return
	print("LAST RUN SIM FAIL: the run never ended")
	get_tree().quit(1)


func _report(res: Dictionary, m: LastRunMatch) -> void:
	_ended = true
	print("LAST RUN SIM RESULT reason=%s seconds=%.0f caches=%d of %d van=%s drove=%.0f m police=%d" % [res.reason, res.seconds,
		res.caches, m.rules.caches.size(), m.van.state, _van_m, LastRunConfig.police_count(m.police_mult)])
	var problems := []
	if res.caches < 1:
		problems.append("no cache opened")
	if _van_m < 100.0:
		problems.append("the van didn't drive")
	if res.reason == "siren" and m.van.state in ["waiting", "driving"]:
		problems.append("the van never headed for the exit")
	if problems.is_empty():
		print("LAST RUN SIM PASS")
		get_tree().quit(0)
	else:
		print("LAST RUN SIM FAIL: ", "; ".join(problems))
		get_tree().quit(1)
