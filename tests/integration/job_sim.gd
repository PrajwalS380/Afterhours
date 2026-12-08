extends Node
## A whole "Job" match played by bots (DR-016 test plan): crew, guards, AI police and a rival crew at the escape.
## godot --headless --fixed-fps 30 --path . res://tests/integration/job_sim.tscn -- --seed 11 [--approach loud]
## Prints "JOB SIM RESULT success=… secured=… hijacked=…" and "JOB SIM PASS" when the match ran through its stages
## to an end without the watchdog. CI runs two seeds (one quiet, one loud) and needs, across them, at least one
## success and at least one bag that changed hands (a hijack, or a bag a rival picked up).

const Cmdline := preload("res://game/core/cmdline.gd")

var _ended := false
var _stages: Array = []
var _rival_takes := 0


func _ready() -> void:
	var args := Cmdline.current()
	var m := JobMatch.new()
	m.human_seats = {}                    # every crew seat is a bot
	m.approach = str(args.get("approach", "quiet"))
	m.with_environment = false
	add_child(m)
	m.setup(int(args.get("seed", 11)))
	var r := m.rules
	r.stage_changed.connect(func(id: String) -> void:
		_stages.append(id)
		print("  %5.1f s  stage %s" % [r.time, id]))
	r.announced.connect(func(text: String, kind: String) -> void: print("  %5.1f s  [%s] %s" % [r.time, kind, text]))
	r.bag_taken.connect(func(b: PlayerBody, _from_vault: bool) -> void:
		if r.rivals.has(b):
			_rival_takes += 1)
	r.match_ended.connect(func(res: Dictionary) -> void: _report(res))
	for i in int((JobConfig.MAX_TIME + 30.0) * 30.0):
		await get_tree().physics_frame
		if OS.get_cmdline_user_args().has("--debug") and i % 150 == 0:
			for b in m.crew:
				var br: BotBrain = m.brain_of.get(b)
				print("    dbg %s %s mode=%s obj=%s interact=%s alive=%s" % [b.display_name, b.global_position.snapped(Vector3.ONE * 0.1),
					br.mode if br else -1, br._objective if br else {}, b.interact_held, b.is_alive()])
		if _ended:
			return
	print("JOB SIM FAIL: the job never ended")
	get_tree().quit(1)


func _report(res: Dictionary) -> void:
	_ended = true
	print("JOB SIM RESULT success=%s secured=%d hijacked=%d rival_takes=%d approach=%s time=%.0f stage=%s alarm=%s jams=%d" % [
		res.success, res.bags_secured, res.bags_hijacked, _rival_takes, res.approach, res.time_s, res.stage_reached, res.alarm,
		res.drill_jams])
	for p in res.players:
		print("  %-14s %-8s bags %d  revives %d  puzzle %.0f s  getaway %.0f s  vault defence %d  downs %d  share %d" % [
			p.name, p.role, p.bags, p.revives, p.puzzle_s, p.getaway_s, p.vault_defence, p.downs, p.share])
	var problems := []
	if not res.watchdog.is_empty():
		problems.append("watchdog: %s" % [res.watchdog])
	if not _stages.has("breach") or not _stages.has("vault"):
		problems.append("never got past the approach and breach (%s)" % [_stages])
	if problems.is_empty():
		print("JOB SIM PASS")
		get_tree().quit(0)
	else:
		print("JOB SIM FAIL: ", "; ".join(problems))
		get_tree().quit(1)
