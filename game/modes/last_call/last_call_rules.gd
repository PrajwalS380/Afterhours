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
signal vault_opened(vault: Dictionary, team: int)
signal rescued(body: PlayerBody, by: PlayerBody)

var duration := LastCallConfig.DURATION   ## seconds; test servers may shorten it (MATCH_SECONDS)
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
var vault_progress := {}         ## vault id → seconds both keys held
var vault_open := {}             ## vault id → true once opened
var payphone_used := {}          ## team → true (one rescue per team per match)
var payphone_progress := {}      ## body → seconds held at a payphone
var alerts: Array = []           ## {pos, until, kind: "vault"|"bounty", text} — shown on everyone's map
var loot_parent: Node            ## where dropped tags, vault loot and couriers go (defaults to the map's parent)
var _next_bounty := LastCallConfig.BOUNTY_FROM
var _couriers_sent := 0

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
				stats[by].kills += 1
			_drop_tag(b))
		b.revived.connect(func(by: Node) -> void:
			if stats.has(by):
				stats[by].revives += 1)
	if loot_parent == null and map:
		loot_parent = map.get_parent()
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
	_vaults(dt)
	_bounty()
	_payphones(dt)
	_couriers()
	alerts = alerts.filter(func(a: Dictionary) -> bool: return a.until > time)
	if time >= duration or bodies.all(func(b: PlayerBody) -> bool: return b.is_out()):
		_end()


## Night Shift (FUT-001, D-1078): a round starts the clock late, so it plays the last minutes of the night. Power cuts,
## couriers and bounties due before `t` are applied silently (no burst of announcements at the start).
func skip_to(t: float) -> void:
	time = t
	for i in cut_order.size():
		if float(LastCallConfig.POWER_CUT_TIMES[i]) <= t:
			_warned[i] = true
			apply_cut(cut_order[i])
	while _couriers_sent < LastCallConfig.COURIER_TIMES.size() and float(LastCallConfig.COURIER_TIMES[_couriers_sent]) < t:
		_couriers_sent += 1
	while _next_bounty < t:
		_next_bounty += LastCallConfig.BOUNTY_EVERY


# ---------------------------------------------------------------- power cuts (LC-006)

func _power_cuts() -> void:
	for i in cut_order.size():
		var at: float = LastCallConfig.POWER_CUT_TIMES[i]
		var sector := cut_order[i]
		if time >= at - LastCallConfig.POWER_CUT_WARNING and not _warned.has(i):
			_warned[i] = true
			announced.emit("Power cut in %s in %d s" % [HarbourMap.SECTOR_NAMES[sector], LastCallConfig.POWER_CUT_WARNING], "warning")
		if time >= at and not cut_sectors.has(sector):
			apply_cut(sector)
			sector_cut.emit(sector)
			announced.emit("%s has gone dark" % HarbourMap.SECTOR_NAMES[sector], "cut")


## Marks a sector dark and switches its lights and neon off (also used by phones mirroring the server).
func apply_cut(sector: String) -> void:
	cut_sectors[sector] = true
	if map:
		for l in map.sector_lights.get(sector, []):
			(l as Light3D).visible = false
		for lamp in map.street_lamps:
			if lamp.sector == sector:
				NightKit.lamp_on(lamp, false)
		var neon: StandardMaterial3D = map.sector_neon.get(sector)
		if neon:
			neon.emission_enabled = false
			neon.albedo_color = Color("222222")
		for glow: StandardMaterial3D in map.sector_glows.get(sector, []):
			glow.emission_enabled = false
			glow.albedo_color = Color("2a2a2a")
		if map.tube_glows.has(sector):                   # the shop fronts' tube lights (L-518)
			(map.tube_glows[sector] as ShaderMaterial).set_shader_parameter("power", 0.0)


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
			b.take_hit(LastCallConfig.BLACKOUT_DRAIN * dt, "torso", null, "blackout")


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


# ---------------------------------------------------------------- Two-Key Vaults (LC-005)

func _vaults(dt: float) -> void:
	if map == null:
		return
	for v in map.vaults:
		if vault_open.has(v.id):
			continue
		var team := _team_holding_both(v.terminals)
		if team < 0:
			vault_progress[v.id] = 0.0
			continue
		vault_progress[v.id] = float(vault_progress.get(v.id, 0.0)) + dt
		if vault_progress[v.id] >= LastCallConfig.VAULT_HOLD:
			vault_open[v.id] = true
			var door: Node3D = v.door
			door.visible = false
			(door as StaticBody3D).collision_layer = 0
			if loot_parent:
				var i := 0
				for amount in LastCallConfig.VAULT_CASH:
					LootItem.spawn(loot_parent, "cash_bundle", v.front + Vector3(-1.5 + i, 0, 0), amount)
					i += 1
				for id in LastCallConfig.VAULT_LOOT:
					LootItem.spawn(loot_parent, id, v.front + Vector3(-1.5 + i, 0, -0.8), -1)
					i += 1
			alerts.append({"pos": v.front, "until": time + LastCallConfig.VAULT_ALARM_TIME, "kind": "vault", "text": "VAULT"})
			vault_opened.emit(v, team)
			announced.emit("ALARM — the %s vault is open!" % v.name, "warning")


## The team that has one standing member holding Interact at EACH terminal, or -1.
func _team_holding_both(terminals: Array) -> int:
	var at := [{}, {}]
	for b in bodies:
		if not b.is_alive() or not b.interact_held:
			continue
		for i in 2:
			if b.global_position.distance_to(terminals[i]) <= LastCallConfig.VAULT_TERMINAL_RANGE:
				at[i][b.team] = b
	for team in at[0]:
		if at[1].has(team) and at[0][team] != at[1][team]:
			return team
	return -1


## For the HUD: the vault terminal this body stands at, with progress — or {}.
func terminal_at(b: PlayerBody) -> Dictionary:
	if map == null:
		return {}
	for v in map.vaults:
		if vault_open.has(v.id):
			continue
		for t in v.terminals:
			if b.global_position.distance_to(t) <= LastCallConfig.VAULT_TERMINAL_RANGE:
				return {"vault": v, "progress": float(vault_progress.get(v.id, 0.0))}
	return {}


# ---------------------------------------------------------------- bounty (LC-007)

func _bounty() -> void:
	if time < _next_bounty:
		return
	_next_bounty += LastCallConfig.BOUNTY_EVERY
	var cash_by_team := {}
	for b in bodies:
		if not b.is_out():
			cash_by_team[b.team] = int(cash_by_team.get(b.team, 0)) + b.inventory.cash
	var richest := -1
	var most := 0
	for team in cash_by_team:
		if cash_by_team[team] > most:
			most = cash_by_team[team]
			richest = team
	if richest < 0:
		return
	var names := []
	for b in bodies:
		if b.team == richest and not b.is_out():
			names.append(b.display_name)
			alerts.append({"pos": b.global_position, "until": time + LastCallConfig.BOUNTY_SHOW, "kind": "bounty", "text": "$"})
	announced.emit("BOUNTY — %s carry $%d" % [" & ".join(names), most], "warning")


# ---------------------------------------------------------------- Payphone Rescue (LC-009)

func _drop_tag(b: PlayerBody) -> void:
	if loot_parent == null or payphone_used.has(b.team) or b.extracted:
		return
	var mates := b.teammates().filter(func(p: PlayerBody) -> bool: return p.is_alive())
	if mates.is_empty():
		return
	var tag := LootItem.spawn(loot_parent, "tag", b.global_position)
	tag.owner_body = b


func _payphones(dt: float) -> void:
	if map == null:
		return
	for b in bodies:
		if not b.is_alive() or b.carried_tags.is_empty() or payphone_used.has(b.team) or not b.interact_held:
			payphone_progress.erase(b)
			continue
		var phone := _payphone_near(b.global_position)
		if phone == Vector3.INF:
			payphone_progress.erase(b)
			continue
		payphone_progress[b] = float(payphone_progress.get(b, 0.0)) + dt
		if payphone_progress[b] >= LastCallConfig.PAYPHONE_HOLD:
			payphone_progress.erase(b)
			var who: PlayerBody = b.carried_tags.pop_front()
			if who == null or not who.is_dead():
				continue
			payphone_used[b.team] = true
			_bring_back(who, phone + Vector3(1.5, 0, 0))
			rescued.emit(who, b)
			announced.emit("PAYPHONE RESCUE — %s is back!" % who.display_name, "info")


func _payphone_near(pos: Vector3) -> Vector3:
	for p in map.payphones:
		if pos.distance_to(p) <= LastCallConfig.PAYPHONE_RANGE:
			return p
	return Vector3.INF


## Back in the match with only a sidearm and a few rounds (LC-009).
func _bring_back(who: PlayerBody, at: Vector3) -> void:
	who.respawn(at)
	who.inventory = Inventory.new()
	who.inventory.infinite_ammo = who.is_bot
	var sidearm: WeaponData = load(LastCallConfig.START_WEAPON)
	who.weapons.clear()
	who.current_slot = 0
	who.give_weapon(sidearm)
	for t in LastCallConfig.RESCUE_AMMO:
		who.inventory.add_ammo(t, LastCallConfig.RESCUE_AMMO[t])


# ---------------------------------------------------------------- couriers (LC-004)

func _couriers() -> void:
	if _couriers_sent >= LastCallConfig.COURIER_TIMES.size() or loot_parent == null or map == null:
		return
	if time < LastCallConfig.COURIER_TIMES[_couriers_sent]:
		return
	var c := Courier.new()
	c.route = map.courier_route.duplicate()
	var start := _couriers_sent % c.route.size() * 2 % c.route.size()
	c.route = c.route.slice(start) + c.route.slice(0, start)
	c.speed = LastCallConfig.COURIER_SPEED
	loot_parent.add_child(c)
	c.global_position = c.route[0]
	c.dropped_cash.connect(func(at: Vector3) -> void:
		LootItem.spawn(loot_parent, "cash_bundle", at, LastCallConfig.COURIER_CASH)
		announced.emit("A cash courier is down — $%d on the road" % LastCallConfig.COURIER_CASH, "info"))
	_couriers_sent += 1
	announced.emit("A cash courier is on the move", "info")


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
	_extra_results(results)
	match_ended.emit(results)


## Modes built on these rules (Clue Hunt) add their own rows to the results here.
func _extra_results(_r: Dictionary) -> void:
	pass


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


## Who to watch once I'm out (CBT-016): my partner while they're in, then whoever eliminated me, else whoever
## I'm already watching.
static func spectate_target(me: PlayerBody, mate: PlayerBody, killer: PlayerBody, current: PlayerBody) -> PlayerBody:
	if mate and not mate.is_out():
		return mate
	if killer and is_instance_valid(killer) and killer != me and not killer.is_out():
		return killer
	return current
