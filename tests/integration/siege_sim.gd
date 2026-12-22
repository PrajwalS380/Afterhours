extends Node
## A Siege of the Fort played by bots only (DR-021 test plan: "a full siege with 60 bots across 4 crews"; D-1107).
## godot --headless --fixed-fps 30 --path . res://tests/integration/siege_sim.tscn -- --seed 11 [--crews 4] [--size 60]
## [--short] [--need-phase tower] [--every 60]
## --short shortens each phase's clock (CI): walls 240 s, courtyard 200 s, tower 240 s. --need-phase: the attack must
## get at least that far. --every: seconds between progress lines.
## Passes when the match ended by itself with a winner, the attackers blew at least one wall open, no stage ran past
## its clock, and the bodies' bookkeeping holds (everyone still in the match, nobody stuck dead past the respawn).
## Load test (DR-052 AC6/AC7, D-1112): --load [--size 100] [--seconds 90] [--budget-ms 33]: plays that long and
## measures each server tick the way a game server would run it (the match step plus one snapshot per player, with
## interest management); passes when the 95th-percentile tick stays inside the budget (30 Hz = 33 ms).

const Cmdline := preload("res://game/core/cmdline.gd")

var _ended := false
var _code := 0
var _m: SiegeMatch


func _ready() -> void:
	var args := Cmdline.current()
	var seed_value := int(args.get("seed", 11))
	var n_crews := clampi(int(args.get("crews", 4)), 1, SiegeConfig.MAX_ATTACK_CREWS)
	var load_test := args.has("load")
	var size := clampi(int(args.get("size", 60)), n_crews + 1, SiegeConfig.LOAD_TEST_PLAYERS if load_test else SiegeConfig.MAX_PLAYERS)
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
	if load_test:
		_load(float(args.get("seconds", 90)), float(args.get("budget-ms", 33.0)), every)
		return
	for i in int((limit + 20.0) * 30.0):
		await get_tree().physics_frame
		if _ended:   # quit from here so this coroutine isn't left waiting (it would hold the script at exit)
			get_tree().quit(_code)
			return
		if i % every == every - 1:
			_progress()
	print("SIEGE SIM FAIL: the siege never ended")
	get_tree().quit(1)


## The server's tick, measured: the match's physics step (Godot's own monitor) plus encoding every player's snapshot.
func _load(seconds: float, budget_ms: float, every: int) -> void:
	var ticks := PackedFloat32Array()
	var step_total := 0.0
	var enc_total := 0.0
	var bytes := 0
	var culled := 0
	var sent := 0
	var tick := 0
	# D-1599: each tick is timed here, from the end of one tick's snapshots to the start of the next one's (bots, rules,
	# physics and the engine's own work). Godot's TIME_PHYSICS_PROCESS is the worst step of the last second repeated
	# for every tick in it: one slow moment looked like thirty slow ticks.
	Engine.max_fps = 0
	await get_tree().physics_frame
	var done := Time.get_ticks_usec()
	for i in int(seconds * 30.0):
		await get_tree().physics_frame
		if _ended:
			break
		var step_ms := (Time.get_ticks_usec() - done) / 1000.0
		tick += 1
		var t0 := Time.get_ticks_usec()
		var pre := NetProtocol.body_bytes(_m.bodies)
		for seat in _m.bodies.size():
			var rel := SiegeMatch.relevance(_m.bodies, seat, tick)
			var pkt := NetProtocol.encode_snapshot(tick, 0, _m.bodies, seat, [], null, rel, pre)
			bytes += pkt.size()
			for x in rel:
				culled += 1 - x
				sent += x
		var encode_ms := (Time.get_ticks_usec() - t0) / 1000.0
		step_total += step_ms
		enc_total += encode_ms
		ticks.append(step_ms + encode_ms)
		if i % every == every - 1:
			_progress()
		done = Time.get_ticks_usec()
	var sorted := ticks.duplicate()
	sorted.sort()
	var n := sorted.size()
	var p50 := sorted[n / 2] if n > 0 else 0.0
	var p95 := sorted[mini(n - 1, int(n * 0.95))] if n > 0 else 0.0
	var worst := sorted[n - 1] if n > 0 else 0.0
	var per_snap := float(bytes) / maxf(1.0, float(tick * _m.bodies.size()))
	print("SIEGE LOAD players=%d ticks=%d tick_ms p50=%.1f p95=%.1f max=%.1f budget=%.0f (step %.1f + snapshots %.1f avg) snapshot_bytes=%.0f culled=%.0f%% kbps_per_phone=%.0f" % [
		_m.bodies.size(), n, p50, p95, worst, budget_ms, step_total / maxf(1, n), enc_total / maxf(1, n), per_snap, 100.0 * culled / maxf(1.0, float(culled + sent)), per_snap * 30.0 * 8.0 / 1000.0])
	var ok := n > 0 and p95 <= budget_ms
	print("SIEGE LOAD %s" % ("PASS" if ok else "FAIL: the server tick is over budget"))
	get_tree().quit(0 if ok else 1)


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
