extends Node
## A heist played by a bot crew (DR-055 test plan: bots running the loud path; a scripted quiet path on one seed).
## godot --headless --fixed-fps 30 --path . res://tests/integration/heist_sim.tscn -- --seed 3 --plan loud|quiet|smart
## [--police 180] [--expect quiet] [--hack]
## --hack (DR-057, D-1104): the bots hack locked doors instead of forcing them; at least one panel must be hacked.
## The crew follows the plan the layout's own checker finds (HeistLayout.sneak_path / loud_path). Passes when the crew
## got at least one bag to the car, the result's path is the one expected (loud plans must end loud; with --expect,
## that exact path), and the match ended by itself.

const Cmdline := preload("res://game/core/cmdline.gd")

var _ended := false


func _ready() -> void:
	var args := Cmdline.current()
	var seed_value := int(args.get("seed", 3))
	var h := HeistLayout.practice(seed_value)
	var m := HeistMatch.new()
	m.crew_is_bots = true
	m.with_environment = false
	m.plan = str(args.get("plan", "loud"))
	m.police_after = float(args.get("police", HeistConfig.POLICE_PEAK_S))
	m.hack_bots = args.has("hack")
	add_child(m)
	if not m.setup(h, seed_value):
		print("HEIST SIM FAIL: the building could not be placed")
		get_tree().quit(1)
		return
	var r := m.rules
	print("HEIST SIM target=%s mode=%s rooms=%d guards=%d cameras=%d twists=%s plan=%s route=%s" % [h.template, h.mode,
		h.rooms.size(), h.guards.size(), h.cameras.size(), h.twists, m.plan, m.route])
	h = null   # this coroutine is still waiting when the sim quits: don't let it hold the layout (leak at exit)
	r.announced.connect(func(text: String, k: String) -> void: print("  %6.1f s  [%s] %s" % [r.time, k, text]))
	r.match_ended.connect(func(res: Dictionary) -> void: _report(res, str(args.get("expect", "")), str(args.get("plan", "loud")), args.has("hack")))
	for i in int((HeistConfig.MAX_TIME + 10.0) * 30.0):
		await get_tree().physics_frame
		if _ended:
			return
	print("HEIST SIM FAIL: the job never ended")
	get_tree().quit(1)


func _report(res: Dictionary, expect: String, asked: String, hack := false) -> void:
	_ended = true
	print("HEIST SIM RESULT ok=%s reason=%s path=%s bags=%d/%d seconds=%.0f alarm=%s police=%s twists=%s" % [res.ok, res.reason,
		res.path, res.bags, res.bags_total, res.seconds, res.alarm, res.police_came, res.twists])
	if hack:
		print("HEIST SIM HACKS %d" % int(res.get("hacks", 0)))
	var problems := []
	if not res.ok:
		problems.append("no bag reached the car (%s)" % res.reason)
	if asked == "loud" and res.path != "loud":
		problems.append("a loud plan ended %s" % res.path)
	if hack and int(res.get("hacks", 0)) < 1:
		problems.append("no panel was hacked")
	if expect != "" and res.path != expect:
		problems.append("expected a %s job, got %s (%s)" % [expect, res.path, res.alarm_why])
	if problems.is_empty():
		print("HEIST SIM PASS")
		get_tree().quit(0)
	else:
		print("HEIST SIM FAIL: ", "; ".join(problems))
		get_tree().quit(1)
