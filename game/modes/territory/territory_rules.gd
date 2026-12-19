class_name TerritoryRules
extends Node
## TERRITORY ZERO's rules (FUT-007, D-1205): the authority. Capture by standing on a point with no enemy on it
## (more teammates, faster, up to CAPTURE_MAX); a contested point freezes. Every point held scores SCORE_PER_S.
## Out players respawn together every WAVE_S at their protected spawn; enemies in a spawn zone take damage.
## Everything comes from `time` and the bodies, so a game server can run it later unchanged.

signal announced(text: String, kind: String)       ## "stage", "info", "fail", "win"
signal point_changed(id: String)
signal match_ended(results: Dictionary)

const C := preload("res://game/modes/territory/territory_config.gd")

var bodies: Array[PlayerBody] = []
var points := {}                     ## id → {owner: -1/0/1, prog: −1..1 (+ = team 0), contested: bool}
var score := [0.0, 0.0]
var time := 0.0
var running := false
var out_for := {}                    ## body → s out of the fight
var kills := {}                      ## body → kills
var deaths := {}                     ## body → deaths
var caps := [0, 0]                   ## captures per team
var next_wave := C.WAVE_S
var duration := C.MATCH_S            ## shorter only in CI (the server's --match-seconds)
var _results := {}
var _spawned := 0
var _downed_by := {}                 ## body → who downed it (a bleed-out counts for them)


func start(list: Array[PlayerBody]) -> void:
	bodies = list
	reset_points()
	var k := [0, 0]
	for b in bodies:
		b.died.connect(_on_died.bind(b))
		b.downed.connect(func(by: Node) -> void: _downed_by[b] = by)
		b.fired.connect(func(_o: Vector3, _d: Vector3, _w: String) -> void: b.shield_left = 0.0)
		_spawn(b, k[b.team])
		k[b.team] += 1
	running = true
	announced.emit(UiKit.t("TERRITORY ZERO. Take and hold the points."), "stage")


func reset_points() -> void:
	for id in C.POINTS:
		points[id] = {"owner": -1, "prog": 0.0, "contested": false}


func _physics_process(dt: float) -> void:
	if running:
		step(dt)


func step(dt: float) -> void:
	time += dt
	for b in bodies:
		if b.shield_left > 0.0:
			b.shield_left = maxf(0.0, b.shield_left - dt)
		if b.is_dead():
			out_for[b] = float(out_for.get(b, 0.0)) + dt
		elif b.is_alive() and C.spawn_zone(1 - b.team).has_point(b.global_position):
			b.take_hit(C.SPAWN_ZONE_DPS * dt, "torso", null, "spawn")   # spawn camping hurts
	_points(dt)
	if time >= next_wave:
		next_wave += C.WAVE_S
		_wave()
	_end_check()


# ---------------------------------------------------------------- points

## Who stands on a point: [team 0 count, team 1 count]. Downed players don't count.
func on_point(id: String) -> Array:
	var n := [0, 0]
	for b in bodies:
		if b.is_alive() and C.on_point(id, b.global_position):
			n[b.team] += 1
	return n


func _points(dt: float) -> void:
	for id in points:
		var pt: Dictionary = points[id]
		var n := on_point(id)
		pt.contested = n[0] > 0 and n[1] > 0
		if (n[0] > 0) != (n[1] > 0):
			var team := 0 if n[0] > 0 else 1
			var dir := 1.0 if team == 0 else -1.0
			var speed := minf(1.0 + C.CAPTURE_BOOST * float(n[team] - 1), C.CAPTURE_MAX) / C.CAPTURE_S
			pt.prog = clampf(float(pt.prog) + dir * speed * dt, -1.0, 1.0)
			if int(pt.owner) == 1 - team and float(pt.prog) * dir >= 0.0:
				pt.owner = -1
				announced.emit(UiKit.t("%s lost %s.") % [C.TEAM_NAMES[1 - team], C.POINT_NAMES[id]], "fail" if team == 1 else "info")
				point_changed.emit(id)
			if absf(float(pt.prog)) >= 1.0 and int(pt.owner) != team:
				pt.owner = team
				caps[team] += 1
				announced.emit(UiKit.t("%s took %s.") % [C.TEAM_NAMES[team], C.POINT_NAMES[id]], "stage" if team == 0 else "fail")
				point_changed.emit(id)
		elif n[0] == 0 and n[1] == 0 and int(pt.owner) >= 0:
			pt.prog = move_toward(float(pt.prog), 1.0 if int(pt.owner) == 0 else -1.0, dt / C.CAPTURE_S)   # an owned point recovers
		if int(pt.owner) >= 0:
			score[int(pt.owner)] += C.SCORE_PER_S * dt


## The phone's mirror (online): the server's state event onto these fields. Never stepped on a phone. Odd values are
## clamped or ignored. Returns the ids of points that changed hands.
func apply_state(ev: Dictionary) -> Array:
	var changed := []
	time = clampf(float(ev.get("time", time)), 0.0, C.MATCH_S + 60.0)
	var sc: Variant = ev.get("score")
	if sc is Array and (sc as Array).size() == 2:
		score = [clampf(float(sc[0]), 0.0, C.WIN_SCORE), clampf(float(sc[1]), 0.0, C.WIN_SCORE)]
	next_wave = clampf(float(ev.get("next_wave", next_wave)), 0.0, C.MATCH_S + C.WAVE_S)
	var cp: Variant = ev.get("caps")
	if cp is Array and (cp as Array).size() == 2:
		caps = [clampi(int(cp[0]), 0, 999), clampi(int(cp[1]), 0, 999)]
	var pts: Variant = ev.get("points")
	if pts is Dictionary:
		for id in points:
			var v: Variant = (pts as Dictionary).get(id)
			if not (v is Array) or (v as Array).size() != 3:
				continue
			var o := clampi(int(v[0]), -1, 1)
			if o != int(points[id].owner):
				changed.append(id)
			points[id] = {"owner": o, "prog": clampf(float(v[1]), -1.0, 1.0), "contested": v[2] == true}
	return changed


## How far a point is towards a team (0–1), for the HUD.
func capture_of(id: String, team: int) -> float:
	var p := float(points[id].prog)
	return clampf(p if team == 0 else -p, 0.0, 1.0)


func held_by(team: int) -> int:
	return points.values().filter(func(p: Dictionary) -> bool: return int(p.owner) == team).size()


# ---------------------------------------------------------------- out, waves and spawns

func _on_died(by: Node, b: PlayerBody) -> void:
	deaths[b] = int(deaths.get(b, 0)) + 1
	out_for[b] = 0.0
	var killer := by as PlayerBody
	if killer == null:
		killer = _downed_by.get(b) as PlayerBody
	_downed_by.erase(b)
	if killer and killer.team != b.team:
		kills[killer] = int(kills.get(killer, 0)) + 1


func _wave() -> void:
	var k := [0, 0]
	var back := 0
	for b in bodies:
		if b.is_dead() and float(out_for.get(b, 0.0)) >= C.MIN_OUT_S:
			_spawn(b, k[b.team])
			k[b.team] += 1
			back += 1
	if back > 0:
		point_changed.emit("")   # the HUD refreshes the wave line


func _spawn(b: PlayerBody, k: int) -> void:
	out_for.erase(b)
	b.respawn(C.spawn_spot(b.team, k))
	b.rotation.y = 0.0 if b.team == 0 else PI   # face the yard
	b.shield_left = C.SPAWN_SHIELD_S
	_spawned += 1


## Seconds until the next wave.
func wave_in() -> float:
	return maxf(0.0, next_wave - time)


# ---------------------------------------------------------------- the end

func _end_check() -> void:
	var reason := ""
	if score[0] >= C.WIN_SCORE or score[1] >= C.WIN_SCORE:
		reason = "score"
	elif time >= duration:
		reason = "time"
	if reason != "":
		_end(reason)


func _end(reason: String) -> void:
	running = false
	var winner := -1
	if score[0] > score[1] + 0.5:
		winner = 0
	elif score[1] > score[0] + 0.5:
		winner = 1
	var best: PlayerBody = null
	for b in bodies:
		if best == null or int(kills.get(b, 0)) > int(kills.get(best, 0)):
			best = b
	_results = {"reason": reason, "winner_team": winner, "score": [int(score[0]), int(score[1])], "time": time,
		"captures": caps.duplicate(), "best": best.display_name if best else "", "best_kills": int(kills.get(best, 0)),
		"kills": bodies.map(func(b: PlayerBody) -> int: return int(kills.get(b, 0))),
		"deaths": bodies.map(func(b: PlayerBody) -> int: return int(deaths.get(b, 0)))}
	announced.emit(UiKit.t("%s win TERRITORY ZERO.") % C.TEAM_NAMES[winner] if winner >= 0 else UiKit.t("A draw."), "win")
	match_ended.emit(_results)
