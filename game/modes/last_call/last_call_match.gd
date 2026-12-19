class_name LastCallMatch
extends Node3D
## A LAST CALL match without any UI (Step 1.7): the Harbour map, the authoritative rules, 12 bodies,
## bots for every seat that isn't a human, and the loot. Used by the offline scene (with HUD) and by the
## dedicated server (with networking) — so offline and online matches are the same game (T-19).

const PlayerScene := preload("res://game/actors/player.tscn")
const BOT_NAMES := ["Raven", "Kite", "Nova", "Echo", "Vandal", "Moth", "Juno", "Rook", "Sable", "Ash", "Wren", "Lark"]
const TEAM_COLORS := [Color("3de0ff"), Color("ff3d4f"), Color("ff9f1c"), Color("b16cff"), Color("7dff9a"), Color("ffe14d")]
const LOOT_FILL := 0.75             ## share of floor loot spots that get an item

var match_seed := 1
var bot_difficulty_min := 0.3
var bot_difficulty_max := 0.5
var with_environment := true        ## night sky + moon (clients); a headless server doesn't need it
## seat index (team * 2 + seat) → display name, for seats played by humans. Every other seat is a bot.
var human_seats := {0: "You"}
## "last_call", "clue_hunt" (SYS-M4) or "case_file" (SYS-M7: Clue Hunt rules against bot crews, 12 minutes).
## Clue Hunt is LAST CALL plus evidence: same map, cuts and extractions.
var mode := "last_call"
## Keep the live tuning already loaded (game server, sim --tuning); otherwise a match starts on built-in values (D-1057).
var keep_tuning := false
## false (a private room with bots off, MM-007): only the teams with a human are spawned. A human without a human
## partner still gets a partner bot. Humans take the first seats, so seat numbers don't change.
var fill_bots := true
## Clue Hunt: the case's clue drops from Nakama ([{clueId, kind, spawnTag}]); empty = offline stand-ins.
var clue_drops: Array = []

var map: HarbourMap
var rules: LastCallRules
var bodies: Array[PlayerBody] = []       ## index = seat
var brains: Array[BotBrain] = []
var brain_of := {}                        ## body → BotBrain
var throwables := Throwables.new()       ## grenades in flight and smoke clouds (CBT-009)
var bullets := BulletSim.new()           ## long shots fly and need leading (CBT-007, D-1054)
var _rng := RandomNumberGenerator.new()


func setup(seed_value: int) -> void:
	match_seed = seed_value
	_rng.seed = match_seed
	if not keep_tuning:
		LastCallTuning.reset()
	map = HarbourMap.new()
	add_child(map)
	map.build(2026)   # the district layout is fixed; the match seed varies loot, insertions and cuts
	if with_environment:
		map.palette.night_environment()
	add_child(throwables)
	add_child(bullets)
	_spawn_teams()
	for b in bodies:
		var thrower := b
		b.threw.connect(func(kind: String, pos: Vector3, vel: Vector3) -> void: throwables.throw(kind, pos, vel, thrower))
	_spawn_loot()
	if mode == "clue_hunt" or mode == "case_file":
		var ch := ClueHuntRules.new()
		ch.drops = ClueHuntRules.clean_drops(clue_drops) if not clue_drops.is_empty() else []
		ch.mode_name = mode
		if mode == "case_file":
			ch.duration = ClueHuntConfig.CASE_FILE_DURATION
		rules = ch
	else:
		rules = LastCallRules.new()
	add_child(rules)
	rules.start(match_seed, bodies, map)


func seat_body(seat: int) -> PlayerBody:
	return bodies[seat] if seat < bodies.size() else null


# ---------------------------------------------------------------- setup (LC-003, LC-004)

func _spawn_teams() -> void:
	var insertions := HarbourMap.INSERTIONS.duplicate()
	for i in range(insertions.size() - 1, 0, -1):
		var j := _rng.randi_range(0, i)
		var tmp: Vector3 = insertions[i]
		insertions[i] = insertions[j]
		insertions[j] = tmp
	var n := 0
	for team in team_count():
		for seat in LastCallConfig.TEAM_SIZE:
			var index := team * LastCallConfig.TEAM_SIZE + seat
			var human := human_seats.has(index)
			var mate_index := team * LastCallConfig.TEAM_SIZE + (1 - seat)
			var body_name: String = human_seats[index] if human else "%s (%sbot)" % [BOT_NAMES[n % BOT_NAMES.size()],
				"partner " if human_seats.has(mate_index) else ""]
			if not human and human_seats.size() == 1 and human_seats.has(mate_index):
				body_name = "Meera (partner bot)"   # DR-010: offline, your partner is the Meera you met on the first night
			if not human:
				n += 1
			_spawn_body(body_name, team, insertions[team] + Vector3(seat * 2.0 - 1.0, 0, 0))
	# Bots: partner bots follow their human; bot duos stick together.
	for index in bodies.size():
		if human_seats.has(index):
			continue
		var b := bodies[index]
		var mate := bodies[index ^ 1]
		var partner_of_human := human_seats.has(index ^ 1)
		var brain := _add_brain(b, 0.55 if partner_of_human else _rng.randf_range(bot_difficulty_min, bot_difficulty_max))
		if partner_of_human or index % 2 == 1:
			brain.leader = mate


## Teams in this match: all of them, or (bots off) up to the last team with a human in it.
func team_count() -> int:
	if fill_bots:
		return LastCallConfig.TEAMS
	var last := 0
	for seat in human_seats:
		last = maxi(last, int(seat) / LastCallConfig.TEAM_SIZE)
	return mini(last + 1, LastCallConfig.TEAMS)


func _spawn_body(body_name: String, team: int, at: Vector3) -> PlayerBody:
	var b: PlayerBody = PlayerScene.instantiate()
	b.display_name = body_name
	b.team = team
	b.shooter_id = bodies.size() + 1
	add_child(b)
	b.global_position = at
	b.rotation.y = atan2(at.x, at.z)   # face roughly towards the centre
	b.reset_physics_interpolation()
	b.set_visor_color(ColourMode.team(team))
	b.give_weapon(load(LastCallConfig.START_WEAPON))
	b.inventory.vest_level = LastCallConfig.START_VEST
	for t in LastCallConfig.START_AMMO:
		b.inventory.add_ammo(t, LastCallConfig.START_AMMO[t])
	for m in LastCallConfig.START_MEDS:
		b.inventory.add_med(m, LastCallConfig.START_MEDS[m])
	bodies.append(b)
	return b


func _add_brain(b: PlayerBody, difficulty: float) -> BotBrain:
	b.inventory.infinite_ammo = true   # bots can't plan ammo yet (noted in D-38)
	var brain := BotBrain.new()
	brain.difficulty = difficulty
	brain.use_navigation = true
	brain.loot_hunting = true
	brain.waypoints.assign(map.loot_points.map(func(p: Dictionary) -> Vector3: return p.pos).filter(func(v: Vector3) -> bool: return v.y < 1.0))
	brain.objective_provider = bot_objective
	brain.view_range = WeatherRules.bot_sight(LastCallConfig.BOT_VIEW_RANGE)   # fog and storms shorten it (SYS-C4)
	brain.fov_deg = LastCallConfig.BOT_FOV_DEG
	brain.reaction_bonus = LastCallConfig.BOT_REACTION_BONUS
	add_child(brain)
	brain.setup(b, b.shooter_id * 7919 + match_seed)
	brains.append(brain)
	brain_of[b] = brain
	return brain


func _spawn_loot() -> void:
	for spot in map.loot_points:
		match str(spot.kind):
			"register":
				LootItem.spawn(self, LastCallConfig.REGISTER_CASH, spot.pos, _rng.randi_range(300, 700))
			"safe":
				LootItem.spawn(self, LastCallConfig.SAFE_CASH, spot.pos, LastCallConfig.SAFE_CASH_AMOUNT)
			_:
				if _rng.randf() < LOOT_FILL:
					LootItem.spawn(self, _weighted(LastCallConfig.LOOT_TABLES[spot.tier]), spot.pos)


func _weighted(table: Dictionary) -> String:
	var total := 0
	for k in table:
		total += int(table[k])
	var roll := _rng.randi_range(1, total)
	for k in table:
		roll -= int(table[k])
		if roll <= 0:
			return k
	return table.keys()[0]


const CARRIER_WAIT_M := 18.0   ## how far from a closed exit a bot carrying clues waits for it to open (L-247)


## Where the match wants a bot to go: an open extraction it can still reach, or out of the dark.
func bot_objective(b: PlayerBody) -> Dictionary:
	if rules == null:
		return {}
	var clue := _clue_objective(b)
	if not clue.is_empty():
		return clue
	var best := {}
	var best_d := INF
	for e in rules.extraction_status():
		if e.seats <= 0:
			continue
		var d: float = b.global_position.distance_to(e.pos)
		var travel := d / 5.0
		var usable: bool = (e.open and travel + LastCallConfig.EXTRACT_HOLD < e.closes_in) or (not e.open and e.opens_in < 45.0 and travel < e.opens_in + 60.0)
		var carrying := not b.carried_clues.is_empty()   # Clue Hunt: evidence is only safe once out
		if usable and d < best_d and (rules.time > 420.0 or d < 120.0 or carrying):
			best_d = d
			best = {"pos": e.pos}
	if not best.is_empty():
		return best
	var sector := HarbourMap.sector_at(b.global_position)
	var warn := rules.next_cut()
	var doomed := func(id: String) -> bool:
		return rules.cut_sectors.has(id) or (not warn.is_empty() and warn.sector == id and warn.seconds < LastCallConfig.POWER_CUT_WARNING)
	if doomed.call(sector):
		# Run for the nearest sector that still has power and isn't next.
		var safest := Vector3.ZERO
		var nearest := INF
		for id in HarbourMap.RISK:
			if doomed.call(id):
				continue
			var centre := HarbourMap.sector_center(id)
			var d := b.global_position.distance_to(centre)
			if d < nearest:
				nearest = d
				safest = centre
		return {"pos": safest}
	if not b.carried_clues.is_empty():
		# Clue Hunt / Case Files (L-247): evidence is only safe once out. With no exit usable yet, a carrier waits
		# near the one that opens soonest instead of joining a vault raid with the clues on it.
		var soonest := {}
		var wait := INF
		for e in rules.extraction_status():
			if e.seats <= 0:
				continue
			var t: float = (0.0 if e.open else float(e.opens_in)) + b.global_position.distance_to(e.pos) / 5.0
			if t < wait:
				wait = t
				soonest = e
		if not soonest.is_empty():
			var to_me: Vector3 = b.global_position - soonest.pos
			to_me.y = 0.0
			var hold_at: Vector3 = soonest.pos + (to_me.normalized() * CARRIER_WAIT_M if to_me.length() > CARRIER_WAIT_M else to_me)
			return {"pos": hold_at}
	return vault_objective(b)


## LC-005 AC4: a bot whose partner is up heads for one terminal of the nearest closed vault and holds Interact
## there (the partner takes the other terminal). A bot with a human partner only joins in once the human is
## already standing at a terminal — it never drags a player into a vault run.
func vault_objective(b: PlayerBody) -> Dictionary:
	if map == null or rules == null or rules.time < LastCallConfig.BOT_VAULT_FROM or rules.time > LastCallConfig.BOT_VAULT_UNTIL:
		return {}
	var seat := bodies.find(b)
	var mate: PlayerBody = bodies[seat ^ 1] if seat >= 0 and (seat ^ 1) < bodies.size() else null
	if mate == null or not mate.is_alive() or mate.is_downed() or not b.is_alive():
		return {}
	var mate_is_human := human_seats.has(seat ^ 1)
	var best := {}
	var best_d := INF
	for v in map.vaults:
		if rules.vault_open.has(v.id):
			continue
		var terminals: Array = v.terminals
		var mine: int = seat % 2
		if mate_is_human:
			# Only the terminal the human is NOT standing at, and only while they stand at the other.
			var at := -1
			for i in 2:
				if mate.global_position.distance_to(terminals[i]) <= LastCallConfig.VAULT_TERMINAL_RANGE:
					at = i
			if at < 0:
				continue
			mine = 1 - at
		var d := b.global_position.distance_to(terminals[mine])
		if d < best_d and (mate_is_human or d <= LastCallConfig.BOT_VAULT_RANGE):
			best_d = d
			best = {"pos": terminals[mine], "hold": true, "vault": v.id}
	return best


## Clue Hunt (SYS-M4 AC4): bots that carry nothing go for clues — the nearest one they "know" from the
## search circles (a bot walks to the circle; its loot search picks up the item once it's in sight).
## Bots never get exact positions phones don't have.
func _clue_objective(b: PlayerBody) -> Dictionary:
	var ch := rules as ClueHuntRules
	if ch == null or not b.carried_clues.is_empty() or ch.time >= ClueHuntConfig.BOT_HUNT_UNTIL:
		return {}
	var best := {}
	var best_d := INF
	for a in ch.open_search_areas():
		if ch.is_dark(a.pos):
			continue
		var d: float = b.global_position.distance_to(a.pos)
		if d < ClueHuntConfig.BOT_SEARCH_NEAR:
			return {}                   # inside a circle: stop and look around (the loot search finds it)
		if d < best_d:
			best_d = d
			best = {"pos": a.pos}
	# Dropped clues (after a down) are seen by whoever is close — the bot's own loot search handles those.
	return best
