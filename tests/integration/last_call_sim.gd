extends Node
## Full LAST CALL match with all 12 seats played by bots (OPS-011 simulation test).
## godot --headless --fixed-fps 30 --path . res://tests/integration/last_call_sim.tscn -- --seed 7
## Exit 0 if the match ran to its end with fights, power cuts and at least one extraction.
## --allow-wipe: a match where every team is eliminated also passes (a real outcome). CI runs two seeds
## this way and requires an extraction across them, so one unlucky seed can't hide or fake a problem.

const Cmdline := preload("res://game/core/cmdline.gd")

var _counts := {"downed": 0, "died": 0, "revived": 0, "picked": 0, "shots": 0, "hits": 0}
var _causes := {}
var _physics_ms_total := 0.0
var _physics_samples := 0
const PHYSICS_BUDGET_MS := 16.0   ## GFX-003: 12 bots + rules must fit well inside a 60 fps frame on CI
var _ended := false
## "last_call" or "clue_hunt" (clue_hunt_sim.gd sets it; `--mode clue_hunt` works too).
var mode := "last_call"
var _clues := {"picked": 0, "stolen": 0, "secured": 0}
## case_file_sim.gd: the case to play (shape of case_file_start's reply).
var sim_case := {}
## SAF-016: the server's cheat flags watch every bot. Bots play fair, so any flag is a false positive and fails.
var _cheats := CheatWatch.new()
var _brains: Array = []
var _tick := 0


func _ready() -> void:
	var args := Cmdline.current()
	var lc: Node = load("res://game/modes/last_call/last_call.tscn").instantiate()
	lc.match_seed = int(args.get("seed", 7))
	mode = str(args.get("mode", mode))
	lc.mode = mode
	if mode == "case_file":
		lc.get_script().case_next = sim_case
	if args.has("tuning"):   # LC-014 AC4: try a tuning file before putting it on the servers
		var errors := LastCallTuning.load_file(str(args.tuning))
		if not errors.is_empty():
			print("LC SIM tuning rejected: %s" % "; ".join(errors))
			get_tree().quit(1)
			return
		lc.keep_tuning = true
	print("LC SIM TUNING %s" % LastCallTuning.tuning_id())
	add_child(lc)
	# The human seat is played by a bot too.
	lc.controller.body = null
	var brain := BotBrain.new()
	brain.difficulty = 0.5
	brain.use_navigation = true
	brain.loot_hunting = true
	brain.objective_provider = lc._bot_objective
	brain.view_range = LastCallConfig.BOT_VIEW_RANGE
	brain.fov_deg = LastCallConfig.BOT_FOV_DEG
	brain.reaction_bonus = LastCallConfig.BOT_REACTION_BONUS
	brain.waypoints = lc.brains[0].waypoints
	lc.add_child(brain)
	brain.setup(lc.player, 4242)
	_brains = lc.brains.filter(func(x: BotBrain) -> bool: return x.body != null) + [brain]
	_cheats.tick_rate = Engine.physics_ticks_per_second
	for b in lc.bodies:
		var p: PlayerBody = b
		p.downed.connect(func(_by: Node) -> void: _counts.downed += 1)
		p.died.connect(func(by: Node) -> void:
			_counts.died += 1
			var cause := "gunfire" if by is PlayerBody else ("darkness" if lc.rules.is_dark(p.global_position) else "bleed-out/team wipe")
			_causes[cause] = int(_causes.get(cause, 0)) + 1
			print("  death %s at %.0f s in %s (%s)" % [p.display_name, lc.rules.time, HarbourMap.sector_at(p.global_position), cause]))
		p.revived.connect(func(_by: Node) -> void: _counts.revived += 1)
		p.picked_up.connect(func(_id: String, _n: int) -> void: _counts.picked += 1)
		p.shot_fired.connect(func(r: Dictionary) -> void:
			if ServerMatch.hits_enemy(p, r):
				_cheats.on_hit_player(p, _tick, _tick / 30.0)
			_counts.shots += 1
			if r.damage > 0.0:
				_counts.hits += 1)
	if lc.rules is ClueHuntRules:
		var ch: ClueHuntRules = lc.rules
		ch.clue_picked.connect(func(b: PlayerBody, c: Dictionary, stolen: bool) -> void:
			_clues.picked += 1
			if stolen:
				_clues.stolen += 1
			print("  clue %s picked by %s at %.0f s%s" % [c.id, b.display_name, ch.time, " (STOLEN)" if stolen else ""]))
		ch.clue_secured.connect(func(b: PlayerBody, c: Dictionary) -> void:
			_clues.secured += 1
			print("  clue %s SECURED by %s at %.0f s" % [c.id, b.display_name, ch.time]))
	lc.rules.vault_opened.connect(func(v: Dictionary, team: int) -> void:   # LC-005 AC4
		print("  vault %s opened by team %d at %.0f s" % [v.id, team, lc.rules.time]))
	lc.rules.match_ended.connect(func(results: Dictionary) -> void: _report(lc, results))
	var limit := int((lc.rules.duration + 10.0) * 30.0)
	for i in limit:
		await get_tree().physics_frame
		_physics_ms_total += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0   # the worst step of the last second, so this average is on the high side (D-1599)
		_physics_samples += 1
		_watch_cheats()
		if _ended:
			return
	print("LC SIM FAIL: match never ended")
	get_tree().quit(1)


func _watch_cheats() -> void:
	_tick += 1
	for x in _brains:
		var brain: BotBrain = x
		if brain.body == null or brain.last_command == null or brain.body.is_out():
			continue
		_cheats.on_command_received(brain.body, brain.last_command, _tick / 30.0)
		_cheats.on_tick(brain.body, brain.last_command, _tick, _tick / 30.0, 1.0 / 30.0)


func _report(lc: Node, results: Dictionary) -> void:
	_ended = true
	var extracted := 0
	for row in results.teams:
		for m in row.members:
			if m.extracted:
				extracted += 1
	print("LC SIM ended at %s (%.0f s): %d extracted, %d eliminated, %d downed, %d revived, %d pickups, %d shots / %d hits, cut: %s" % [
		LastCallConfig.clock_text(results.time), results.time, extracted, _counts.died, _counts.downed, _counts.revived,
		_counts.picked, _counts.shots, _counts.hits, ", ".join(lc.rules.cut_sectors.keys())])
	print("  causes: %s" % _causes)
	for row in results.teams:
		print("  #%d  $%d  %s" % [row.place, row.cash, " | ".join(row.members.map(func(m: Dictionary) -> String: return "%s: %s" % [m.name, m.status]))])
	var avg_ms := _physics_ms_total / maxf(_physics_samples, 1.0)
	print("LC SIM performance: %.2f ms per physics tick on average (budget %.0f ms)" % [avg_ms, PHYSICS_BUDGET_MS])
	print("LC SIM EXTRACTED %d" % extracted)
	if mode in ["clue_hunt", "case_file"]:
		# Counted with ClueHuntRules' own numbers too, so the signal wiring and the results agree.
		print("CH SIM clues: %d picked, %d stolen, %d secured (results: %d secured, %d steals)" % [_clues.picked, _clues.stolen,
			_clues.secured, int(results.get("clues_secured", -1)), int(results.get("clue_steals", -1))])
		print("CH SIM SECURED %d" % _clues.secured)
		print("CH SIM STOLEN %d" % _clues.stolen)
		for row in results.teams:
			print("  team %d: %d clue(s) secured" % [row.team, int(row.get("clues", 0))])
	var kinds := {}
	for b in _cheats.flags:
		for f in _cheats.flags[b]:
			kinds[f.kind] = int(kinds.get(f.kind, 0)) + 1
			print("  cheat flag (false positive) on %s: %s" % [(b as PlayerBody).display_name, f])
	print("LC SIM cheat flags on fair bots: %d %s" % [_cheats.count(), kinds])
	var allow_wipe := Cmdline.current().has("allow-wipe")
	var ok: bool = (not mode in ["clue_hunt", "case_file"] or (_clues.picked > 0 and int(results.get("clues_secured", -1)) == _clues.secured)) and (extracted > 0 or allow_wipe) and _counts.hits > 0 and lc.rules.cut_sectors.size() > 0 and avg_ms < PHYSICS_BUDGET_MS and _cheats.count() == 0
	print("LC SIM %s" % ("PASS" if ok else "FAIL"))
	get_tree().quit(0 if ok else 1)
