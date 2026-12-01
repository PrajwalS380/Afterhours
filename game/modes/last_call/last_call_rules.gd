class_name LastCallRules
extends Node
## The LAST CALL match rules (LC-003, LC-006, LC-008, LC-010). Authoritative: in online play this runs on
## the game server; offline it runs in the app. Reads every number from LastCallConfig (LC-014).
##   • Power cuts black out sectors over time (warning first); standing in the dark drains health.
##   • Extraction windows open at fixed times with limited seats; hold 5 s in the zone to take a seat.
##   • At 4:00 AM anyone still in the district loses their run. Placement = Cash carried out.

signal announced(text: String, kind: String)     ## "warning", "cut", "extract_open", "extract_close", "extracted", "info"
signal sector_cut(sector: String)
signal player_extracted(body: PlayerBody, extraction_id: String)
signal match_ended(results: Dictionary)

var map: HarbourMap
var time := 0.0
var running := false
var bodies: Array[PlayerBody] = []
var cut_order: Array[String] = []
var cut_sectors := {}            ## sector → true
var seats := {}                  ## extraction id → seats left
var open_now := {}               ## extraction id → bool
var extract_progress := {}       ## body → seconds held in a zone
var extraction_of := {}          ## body → extraction id it left through
var stats := {}                  ## body → {kills, downs, revives, damage}
var results := {}

var _warned := {}
var _rng := RandomNumberGenerator.new()


func start(seed_value: int, players: Array[PlayerBody], harbour: HarbourMap) -> void:
	map = harbour
	bodies = players
	_rng.seed = seed_value
	var candidates: Array[String] = []
	for id in HarbourMap.RISK:
		if not LastCallConfig.NEVER_CUT.has(id):
			candidates.append(id)
	# Shuffle with the match seed so every client/server agrees on the order.
	for i in range(candidates.size() - 1, 0, -1):
		var j := _rng.randi_range(0, i)
		var tmp := candidates[i]
		candidates[i] = candidates[j]
		candidates[j] = tmp
	cut_order = candidates.slice(0, LastCallConfig.POWER_CUT_TIMES.size())
	for e in LastCallConfig.EXTRACTIONS:
		seats[e.id] = int(e.seats)
		open_now[e.id] = false
	for b in bodies:
		stats[b] = {"kills": 0, "downs": 0, "revives": 0, "damage": 0.0}
		b.shot_fired.connect(func(r: Dictionary) -> void: stats[b].damage += float(r.damage))
		b.downed.connect(func(by: Node) -> void:
			if by is PlayerBody and stats.has(by):
				stats[by].downs += 1)
		b.died.connect(func(by: Node) -> void:
			if by is PlayerBody and stats.has(by) and (by as PlayerBody).team != b.team:
				stats[by].kills += 1)
		b.revived.connect(func(by: Node) -> void:
			if stats.has(by):
				stats[by].revives += 1)
	running = true


func _physics_process(dt: float) -> void:
	if running:
		step(dt)


## Advances the match by dt seconds (public so tests and the server loop can drive it).
func step(dt: float) -> void:
	time += dt
	_power_cuts()
	_extractions(dt)
	_blackout_drain(dt)
	if time >= LastCallConfig.DURATION or bodies.all(func(b: PlayerBody) -> bool: return b.is_out()):
		_end()


# ---------------------------------------------------------------- power cuts (LC-006)

func _power_cuts() -> void:
	for i in cut_order.size():
		var at: float = LastCallConfig.POWER_CUT_TIMES[i]
		var sector := cut_order[i]
		if time >= at - LastCallConfig.POWER_CUT_WARNING and not _warned.has(i):
			_warned[i] = true
			announced.emit("Power cut in %s in %d s" % [HarbourMap.SECTOR_NAMES[sector], LastCallConfig.POWER_CUT_WARNING], "warning")
		if time >= at and not cut_sectors.has(sector):
			cut_sectors[sector] = true
			if map:
				for l in map.sector_lights.get(sector, []):
					(l as Light3D).visible = false
				var neon: StandardMaterial3D = map.sector_neon.get(sector)
				if neon:
					neon.emission_enabled = false
					neon.albedo_color = Color("222222")
			sector_cut.emit(sector)
			announced.emit("%s has gone dark" % HarbourMap.SECTOR_NAMES[sector], "cut")


## The next power cut: {sector, seconds} or {} if none left.
func next_cut() -> Dictionary:
	for i in cut_order.size():
		var at: float = LastCallConfig.POWER_CUT_TIMES[i]
		if time < at:
			return {"sector": cut_order[i], "seconds": at - time}
	return {}


func is_dark(pos: Vector3) -> bool:
	return cut_sectors.has(HarbourMap.sector_at(pos))


func _blackout_drain(dt: float) -> void:
	for b in bodies:
		if b.is_alive() and is_dark(b.global_position):
			b.take_hit(LastCallConfig.BLACKOUT_DRAIN * dt, "torso", null)


# ---------------------------------------------------------------- extraction (LC-008)

func _extractions(dt: float) -> void:
	for e in LastCallConfig.EXTRACTIONS:
		var is_open: bool = time >= float(e.open) and time < float(e.close)
		if is_open != open_now[e.id]:
			open_now[e.id] = is_open
			if is_open:
				announced.emit("%s extraction OPEN — %d seats" % [e.name, seats[e.id]], "extract_open")
			else:
				announced.emit("%s has left" % e.name, "extract_close")
	if map and map.metro_train:
		map.metro_train.visible = open_now["metro"] or open_now["last_call"]
	for b in bodies:
		if not b.is_alive():
			extract_progress.erase(b)
			continue
		var e := extraction_at(b.global_position)
		if e.is_empty() or seats[e.id] <= 0:
			extract_progress.erase(b)
			continue
		extract_progress[b] = float(extract_progress.get(b, 0.0)) + dt
		if extract_progress[b] >= LastCallConfig.EXTRACT_HOLD:
			seats[e.id] -= 1
			extraction_of[b] = e.id
			extract_progress.erase(b)
			b.extract()
			player_extracted.emit(b, e.id)
			announced.emit("%s extracted by %s (%d seats left)" % [b.display_name, e.name, seats[e.id]], "extracted")


## The open extraction whose zone contains `pos`, or {}.
func extraction_at(pos: Vector3) -> Dictionary:
	if map == null:
		return {}
	for e in LastCallConfig.EXTRACTIONS:
		if not open_now[e.id]:
			continue
		var p: Vector3 = map.extraction_points.get(e.at, Vector3.INF)
		if Vector2(pos.x - p.x, pos.z - p.z).length() <= LastCallConfig.EXTRACT_RADIUS and absf(pos.y - p.y) < 2.5:
			return e
	return {}


## Extractions that are open or opening, with time left, seats and where (for HUD, minimap and bots).
func extraction_status() -> Array:
	var out := []
	for e in LastCallConfig.EXTRACTIONS:
		if time >= float(e.close):
			continue
		out.append({"id": e.id, "name": e.name, "at": e.at, "pos": map.extraction_points.get(e.at, Vector3.ZERO) if map else Vector3.ZERO,
			"open": open_now[e.id], "opens_in": maxf(float(e.open) - time, 0.0), "closes_in": float(e.close) - time, "seats": seats[e.id]})
	return out


# ---------------------------------------------------------------- results (LC-010)

func _end() -> void:
	running = false
	var teams := {}
	for b in bodies:
		if not teams.has(b.team):
			teams[b.team] = []
		teams[b.team].append(b)
	var rows := []
	for team in teams:
		var cash := 0
		var members := []
		for b in teams[team]:
			var out_safe := extraction_of.has(b)
			if out_safe:
				cash += b.inventory.cash
			var xp := _xp(b, out_safe)
			members.append({"name": b.display_name, "is_bot": b.is_bot, "extracted": out_safe,
				"status": "Extracted (%s)" % _extraction_name(extraction_of[b]) if out_safe else ("Eliminated" if b.is_dead() else "Lost at 4:00 AM"),
				"cash": b.inventory.cash if out_safe else 0, "kills": stats[b].kills, "downs": stats[b].downs,
				"revives": stats[b].revives, "damage": roundi(stats[b].damage), "xp": xp})
		rows.append({"team": team, "cash": cash, "members": members,
			"any_extracted": members.any(func(m: Dictionary) -> bool: return m.extracted)})
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if a.cash != b.cash:
			return a.cash > b.cash
		return int(a.any_extracted) > int(b.any_extracted))
	for i in rows.size():
		rows[i]["place"] = i + 1
	results = {"time": time, "teams": rows}
	match_ended.emit(results)


func _xp(b: PlayerBody, out_safe: bool) -> Dictionary:
	var x: Dictionary = LastCallConfig.XP
	var parts := {
		"extracted": int(x.extracted) if out_safe else 0,
		"cash": roundi(b.inventory.cash * float(x.per_cash)) if out_safe else 0,
		"eliminations": stats[b].kills * int(x.elimination),
		"revives": stats[b].revives * int(x.revive),
		"damage": roundi(stats[b].damage * float(x.per_damage)),
	}
	var total := 0
	for k in parts:
		total += parts[k]
	parts["total"] = total
	return parts


func _extraction_name(id: String) -> String:
	for e in LastCallConfig.EXTRACTIONS:
		if e.id == id:
			return e.name
	return id
