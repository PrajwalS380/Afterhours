class_name LastTrainMatch
extends Node3D
## One LAST TRAIN (FUT-006, D-1204): the train map, three duos and the rules. Used by the scene (offline: you and a
## bot partner against two bot duos) and by tests and the bot sim. Close-quarters loadouts, no loot to search.

const PlayerScene := preload("res://game/actors/player.tscn")
const VISORS := [Color(0.35, 0.85, 1.0), Color(1.0, 0.45, 0.25), Color(0.6, 1.0, 0.45)]
const WEAPONS := ["res://game/data/weapons/mamba.tres", "res://game/data/weapons/breaker.tres"]

var match_seed := 1
var player_is_bot := false
var people: Array[int] = [0]             ## seats played by people (offline: you in seat 0); seat = team * 2 + k
var names := {}                          ## seat → a person's name (online)
var with_environment := true
var map: LastTrainMap
var rules: LastTrainRules
var player: PlayerBody
var bodies: Array[PlayerBody] = []
var brain_of := {}
var bullets := BulletSim.new()
var _n := 0


func setup(seed_value: int) -> void:
	match_seed = seed_value
	map = LastTrainMap.new()
	map.with_environment = with_environment
	add_child(map)
	map.build()
	add_child(bullets)
	rules = LastTrainRules.new()
	add_child(rules)
	map.time_source = func() -> float: return rules.time
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	for team in LastTrainConfig.TEAMS:
		var spots := LastTrainConfig.spawns(team)
		for k in 2:
			var seat := team * 2 + k
			var label := "You" if seat == 0 else ("%s %d" % [LastTrainConfig.TEAM_NAMES[team], k + 1] if team > 0 else "Partner")
			if names.has(seat):
				label = str(names[seat])
			var b := _body(label, team, spots[k])
			b.give_weapon(load(weapon_for(seat, rng)))
			b.give_weapon(load("res://game/data/weapons/vesper9.tres"))
			b.inventory.add_ammo("9mm", 150)
			b.inventory.add_ammo("shell", 40)
			b.inventory.add_med("bandage", 3)
	player = bodies[0]
	for seat in bodies.size():
		var b := bodies[seat]
		if player_is_bot or not people.has(seat):
			var brain := _brain(b, 0.5 if seat == 0 else 0.35 + rng.randf() * 0.3)
			var mate := bodies[seat ^ 1]
			if people.has(seat ^ 1) and not player_is_bot:
				brain.leader = mate   # a partner bot sticks with its person
	rules.start(bodies)


## Each seat's main gun: seat 0 the Mamba; the rest from the match seed. Phones pick the same (they know the seed).
static func weapon_for(seat: int, rng: RandomNumberGenerator) -> String:
	var roll := rng.randi()
	return WEAPONS[0] if seat == 0 else WEAPONS[roll % WEAPONS.size()]


## Every seat's main gun for a seed, in seat order (the phone's copy of setup()'s choice).
static func weapons_for(seed_value: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var out := []
	for seat in LastTrainConfig.TEAMS * 2:
		out.append(weapon_for(seat, rng))
	return out


## A seat whose player left for good: a bot carries on.
func add_brain(b: PlayerBody) -> BotBrain:
	return brain_of[b] if brain_of.has(b) else _brain(b, 0.5)


func teams() -> Array:
	return bodies.map(func(b: PlayerBody) -> int: return b.team)


## The match's state for the phones (never node references), 4 times a second and in the join.
static func state_event(r: LastTrainRules) -> Dictionary:
	var hold := {}
	for b in r.case_hold:
		hold[r.bodies.find(b)] = snappedf(float(r.case_hold[b]), 0.01)
	return {"type": "last_train", "time": r.time, "case": r.case_state, "carrier": r.bodies.find(r.case_carrier),
		"case_pos": r.case_pos, "hold": hold, "falls": r.fell.size()}


func _body(body_name: String, team: int, at: Vector3) -> PlayerBody:
	var b: PlayerBody = PlayerScene.instantiate()
	b.display_name = body_name
	b.team = team
	_n += 1
	b.shooter_id = _n
	add_child(b)
	b.global_position = at
	b.rotation.y = -PI * 0.5               # facing the front of the train (+x)
	b.reset_physics_interpolation()
	b.set_visor_color(VISORS[team])
	b.inventory.vest_level = 1
	bodies.append(b)
	return b


func _brain(b: PlayerBody, difficulty: float) -> BotBrain:
	b.inventory.infinite_ammo = true
	var brain := BotBrain.new()
	brain.difficulty = difficulty
	brain.use_navigation = false
	brain.objective_provider = bot_objective
	brain.view_range = 30.0
	brain.fov_deg = 110.0
	add_child(brain)
	brain.setup(b, b.shooter_id * 7919 + match_seed)
	brain_of[b] = brain
	b.collision_mask |= 1 << (LastTrainMap.BOT_RAIL - 1)   # bots never strafe out of a doorway
	return brain


func bot_objective(b: PlayerBody) -> Dictionary:
	return bot_goal(rules, b)


## Where a bot heads: take the strongbox, carry it off at a station, chase whoever has it. Bots stay inside the
## coaches (walking along the middle, through the gangways) and step out only onto a platform.
static func bot_goal(r: LastTrainRules, b: PlayerBody) -> Dictionary:
	if r == null or not r.running or b.is_out():
		return {}
	var st := r.state()
	var mine := r.case_state == "carried" and r.case_carrier != null and r.case_carrier.team == b.team
	var getting_off: bool = mine and st.kind == "station" and int(st.index) > 0
	if not getting_off and absf(b.global_position.z) > LastTrainConfig.WIDTH * 0.5 and b.global_position.y > LastTrainConfig.FLOOR_Y - 0.5:
		return _board(b)   # on a platform (boarding, or called back from a payphone): get on
	if mine and r.case_carrier == b or mine and st.kind == "station":
		var side := int(st.side) if st.kind == "station" else int(_next_side(st))
		if st.kind == "station" or float(st.get("next", {}).get("in_s", 99.0)) < 10.0:
			return _to_platform(b, side)
		return {"pos": Vector3(b.global_position.x, LastTrainConfig.FLOOR_Y, 0.0), "walk": true}
	if mine:
		return {"pos": route(b, r.case_carrier.global_position), "walk": true}
	if st.kind == "station" and int(st.index) > 0 and r._fallen_mate(b) != null and float(st.left) > LastTrainConfig.RESCUE_HOLD_S + 6.0:
		var phone := LastTrainRules.payphone_pos(int(st.side))
		if absf(b.global_position.z) < LastTrainConfig.WIDTH * 0.5:
			return _to_platform(b, int(st.side))
		return {"pos": phone, "hold": true}
	if r.case_state == "cage" or r.case_state == "dropped":
		var goal := route(b, _inside(r.case_pos))
		return {"pos": goal, "interact": goal.distance_to(_inside(r.case_pos)) < 0.01}
	if r.case_state == "carried" and r.case_carrier:
		return {"pos": route(b, _inside(r.case_carrier.global_position)), "push": true}
	return {"pos": route(b, Vector3(LastTrainConfig.coach_x(LastTrainConfig.COACHES - 1), LastTrainConfig.FLOOR_Y, 0.0))}


static func coach_of(x: float) -> int:
	return clampi(int(floor((x + LastTrainConfig.train_half()) / (LastTrainConfig.COACH_L + LastTrainConfig.GAP))), 0, LastTrainConfig.COACHES - 1)


## The next spot on the way to `goal` inside the train: straight there in the same coach, else line up with the
## gangway (the middle) and go through it.
static func route(b: PlayerBody, goal: Vector3) -> Vector3:
	var p := b.global_position
	var mine := coach_of(p.x)
	var theirs := coach_of(goal.x)
	if mine == theirs or p.y > LastTrainConfig.ROOF_Y - 0.5:
		return goal
	var dir := 1.0 if theirs > mine else -1.0
	var gx := LastTrainConfig.coach_x(mine) + dir * (LastTrainConfig.COACH_L + LastTrainConfig.GAP) * 0.5
	if absf(p.z) > 0.35 and absf(p.x - gx) < 2.5:
		return Vector3(gx - dir * 4.0, LastTrainConfig.FLOOR_Y, 0.0)   # off to the side by the end wall: back off to the middle
	return Vector3(gx + dir * 2.0, LastTrainConfig.FLOOR_Y, 0.0)       # through the gangway


static func _next_side(st: Dictionary) -> int:
	for j in range(int(st.index), LastTrainConfig.SCHEDULE.size()):
		var seg: Array = LastTrainConfig.SCHEDULE[j]
		if str(seg[0]) == "station":
			return int(seg[3])
	return 1


## From the platform through the nearest doorway into the middle of the coach.
static func _board(b: PlayerBody) -> Dictionary:
	var door_x := _nearest_door(b.global_position.x)
	var side := signf(b.global_position.z)
	if absf(b.global_position.x - door_x) > 0.4:   # line up with the doorway first (bots stop within 1 m of a goal)
		return {"pos": Vector3(door_x, LastTrainConfig.FLOOR_Y, side * (LastTrainConfig.WIDTH * 0.5 + 0.2)), "walk": true}
	return {"pos": Vector3(door_x, LastTrainConfig.FLOOR_Y, -side * 0.6)}


static func _nearest_door(x: float) -> float:
	var best := INF
	for i in LastTrainConfig.COACHES:
		for dx in LastTrainConfig.DOORS_X:
			var d: float = LastTrainConfig.coach_x(i) + dx
			if absf(d - x) < absf(best - x):
				best = d
	return best


## Through the nearest doorway onto the platform side.
static func _to_platform(b: PlayerBody, side: int) -> Dictionary:
	var best := INF
	var door_x := 0.0
	for i in LastTrainConfig.COACHES:
		for dx in LastTrainConfig.DOORS_X:
			var x: float = LastTrainConfig.coach_x(i) + dx
			if absf(x - b.global_position.x) < absf(best - b.global_position.x):
				best = x
				door_x = x
	if absf(b.global_position.x - door_x) > 0.9 and absf(b.global_position.z) < LastTrainConfig.WIDTH * 0.5:
		return {"pos": Vector3(door_x, LastTrainConfig.FLOOR_Y, 0.0)}
	return {"pos": Vector3(door_x, LastTrainConfig.FLOOR_Y, side * (LastTrainConfig.WIDTH * 0.5 + 3.0))}


## A goal on the roof is chased from inside, below it.
static func _inside(p: Vector3) -> Vector3:
	return Vector3(p.x, LastTrainConfig.FLOOR_Y, clampf(p.z, -0.4, 0.4))
