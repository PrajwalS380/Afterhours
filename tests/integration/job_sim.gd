extends Node
## A whole "Job" match played by bots (DR-016 test plan): crew, guards, AI police and a rival crew at the escape.
## godot --headless --fixed-fps 30 --path . res://tests/integration/job_sim.tscn -- --seed 11 [--approach loud]
## Prints "JOB SIM RESULT success=… secured=… hijacked=…" and "JOB SIM PASS" when the match ran through its stages
## to an end without the watchdog. CI runs loud seeds and needs at least one success across them.
## --rivals (D-1585): the theft on its own. Two bags lie in the alley behind the bank with the crew far away; the
## rival crew must arrive by itself, walk to them, pick them up and carry both home. Whole matches only reach that
## moment about one time in six, so it is staged here instead of waited for.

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
	if args.has("rivals"):
		_rivals_only(m)
		return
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


func _rivals_only(m: JobMatch) -> void:
	var r := m.rules
	for b in m.crew:                      # the crew is out of it, at the far side of the bank
		(m.brain_of[b] as BotBrain).set_physics_process(false)
	r._open("front")
	r._open("vault")
	r.bags_in_vault = 0
	r.dropped.append({"pos": m.map.zones.fire_exit + Vector3(6, 0, -12), "count": 2})
	r._enter_stage(JobConfig.STAGES.size() - 1)
	for i in int(75.0 * 30.0):
		await get_tree().physics_frame
		if r.hijacked >= 2 or _ended:
			break
	print("JOB SIM RIVALS came=%s takes=%d hijacked=%d time=%.0f" % [not r.rivals.is_empty(), _rival_takes, r.hijacked, r.time])
	var ok := _rival_takes >= 2 and r.hijacked == 2
	print("JOB SIM RIVALS PASS" if ok else "JOB SIM FAIL: the rival crew did not carry the bags home")
	get_tree().quit(0 if ok else 1)


func _report(res: Dictionary) -> void:
	_ended = true
	if Cmdline.current().has("rivals"):
		return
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
