extends Node
## A Siege of the Fort played by bots only (DR-021 test plan: "a full siege with 60 bots across 4 crews"; D-1107).
## godot --headless --fixed-fps 30 --path . res://tests/integration/siege_sim.tscn -- --seed 11 [--crews 4] [--size 60]
## [--short] [--need-phase tower] [--every 60]
## --short shortens each phase's clock (CI): walls 240 s, courtyard 200 s, tower 240 s. --need-phase: the attack must
## get at least that far. --every: seconds between progress lines.
## Passes when the match ended by itself with a winner, the attackers blew at least one wall open, no stage ran past
## its clock, and the bodies' bookkeeping holds (everyone still in the match, nobody stuck dead past the respawn).

const Cmdline := preload("res://game/core/cmdline.gd")

var _ended := false
var _code := 0
var _m: SiegeMatch


func _ready() -> void:
	var args := Cmdline.current()
	var seed_value := int(args.get("seed", 11))
	var n_crews := clampi(int(args.get("crews", 4)), 1, SiegeConfig.MAX_ATTACK_CREWS)
	var size := clampi(int(args.get("size", 60)), n_crews + 1, SiegeConfig.MAX_PLAYERS)
	var n_def := size / 3
	var sizes := []
	for c in n_crews:
		sizes.append((size - n_def) / n_crews + (1 if c < (size - n_def) % n_crews else 0))
	var defend := {"barricade": 6, "gate_plate": 1, "mounted_light": 4, "field_post": 1}
	var attack := []
	for c in n_crews:
		attack.append({"breach_charge": 3, "ladder": 1 if c < 2 else 0, "field_post": 1 if c < 2 else 0})
	print("SIEGE SIM seed=%d players=%d defenders=%d crews=%s orders ok=%s" % [seed_value, size, n_def, sizes,
		SiegeConfig.check_order("defend", defend, 40000).ok and SiegeConfig.check_order("attack", attack[0], 15000).ok])
	_m = SiegeMatch.new()
	_m.with_environment = false
	add_child(_m)
	_m.setup(seed_value, n_def, sizes, {"defend": defend, "attack": attack})
	var r := _m.rules
	if args.has("short"):
		var st := []
		for s in SiegeConfig.STAGES:
			var d: Dictionary = s.duplicate()
			d.max_s = {"walls": 240.0, "courtyard": 200.0, "tower": 240.0}[s.id]
			st.append(d)
		r.stages = st
	r.announced.connect(func(text: String, k: String) -> void: print("  %6.1f s  [%s] %s" % [r.time, k, text]))
	r.match_ended.connect(func(res: Dictionary) -> void: _report(res, str(args.get("need-phase", ""))))
	var limit := 0.0
	for s in r.stages:
		limit += float(s.max_s)
	var every := 30 * int(args.get("every", 60))
	for i in int((limit + 20.0) * 30.0):
		await get_tree().physics_frame
		if _ended:   # quit from here so this coroutine isn't left waiting (it would hold the script at exit)
			get_tree().quit(_code)
			return
		if i % every == every - 1:
			_progress()
	print("SIEGE SIM FAIL: the siege never ended")
	get_tree().quit(1)


func _progress() -> void:
	var r := _m.rules
	var alive := _m.bodies.filter(func(b: PlayerBody) -> bool: return b.is_alive()).size()
	var hp := {}
	for id in r.props:
		if str(r.props[id].kind) in ["gate", "wall"]:
			hp[id] = int(r.props[id].hp)
	var where := {"in": 0, "yard": 0, "top": 0, "def_yard": 0}
	for b in _m.bodies:
		if not b.is_alive():
			continue
		if r.is_defender(b):
			where.def_yard += int(FortLayout.in_courtyard(b.global_position))
			continue
		where["in"] += int(FortLayout.inside_walls(b.global_position))
		where.yard += int(FortLayout.in_courtyard(b.global_position))
		where.top += int(FortLayout.on_tower_top(b.global_position))
	print("  %6.1f s  phase=%s alive=%d/%d walls=%s charges=%s attackers=%s score=%s" % [r.time, r.stage_id(), alive,
		_m.bodies.size(), hp, r.charges_left, where, _rounded(r.score)])


func _rounded(d: Dictionary) -> Dictionary:
	var out := {}
	for k in d:
		out[k] = int(round(float(d[k])))
	return out


func _report(res: Dictionary, need_phase: String) -> void:
	_ended = true
	var r := _m.rules
	print("SIEGE SIM RESULT winner=%s defended=%s phase=%s seconds=%.0f breached=%s kills=%s camp_kills=%s tower_hold=%s score=%s" % [
		res.winner, res.defended, res.phase, res.seconds, res.breached, res.kills, res.camp_kills, _rounded(res.tower_hold), res.score])
	var problems := []
	if not res.breached:
		problems.append("no wall was blown open")
	if res.players.size() != _m.bodies.size():
		problems.append("players missing from the results")
	for b in _m.bodies:
		if not b.is_alive() and not b.is_downed() and float(r.dead_for.get(b, 0.0)) > SiegeConfig.RESPAWN_S + 0.5:
			problems.append("%s never respawned" % b.display_name)
	var order := ["walls", "courtyard", "tower"]
	if need_phase != "" and order.find(str(res.phase)) < order.find(need_phase):
		problems.append("the attack never reached the %s (ended in the %s)" % [need_phase, res.phase])
	var total := 0.0
	for s in r.stages:
		total += float(s.max_s)
	if float(res.seconds) > total + 1.0:
		problems.append("ran past its clock")
	if problems.is_empty():
		print("SIEGE SIM PASS")
	else:
		print("SIEGE SIM FAIL: ", "; ".join(problems))
		_code = 1
