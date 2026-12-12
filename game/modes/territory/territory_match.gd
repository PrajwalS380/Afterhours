class_name TerritoryMatch
extends Node3D
## One TERRITORY ZERO match without UI (FUT-007, D-1205): Pier Zero, the rules and two teams of six, any of them bots
## (uneven teams are filled with bots). Used by the scene (you plus 11 bots) and the bot sim.
## What the bots want: the points their team doesn't hold, split between them by seat; when every point is theirs,
## each guards its seat's point. They fight whoever they see on the way.

const PlayerScene := preload("res://game/actors/player.tscn")
const C := preload("res://game/modes/territory/territory_config.gd")
const IDS := ["A", "B", "C"]

var match_seed := 1
var with_environment := true
var player_is_bot := false
var people: Array[int] = [0]             ## seats played by people (offline: you in seat 0); the rest are bots
var names := {}                          ## seat → a person's name (online)
var map: TerritoryMap
var rules: TerritoryRules
var player: PlayerBody
var bodies: Array[PlayerBody] = []
var brain_of := {}
var bullets := BulletSim.new()
var throwables := Throwables.new()
var _n := 0


func setup(seed_value: int) -> void:
	match_seed = seed_value
	add_child(bullets)
	add_child(throwables)
	map = TerritoryMap.new()
	add_child(map)
	map.build(true, with_environment)
	for team in 2:
		for k in C.TEAM_SIZE:
			var seat := team * C.TEAM_SIZE + k
			var nm := "%s %d" % [str(C.TEAM_NAMES[team]).get_slice(" ", 0), k + 1]
			if names.has(seat):
				nm = str(names[seat])
			elif seat == 0 and not player_is_bot and people.has(0):
				nm = UiKit.t("You")
			_body(nm, team)
	player = bodies[0]
	rules = TerritoryRules.new()
	add_child(rules)
	rules.point_changed.connect(func(id: String) -> void:
		if id != "": map.show_point(id, int(rules.points[id].owner)))
	rules.start(bodies)
	for i in bodies.size():
		if player_is_bot or not people.has(i):
			_brain(bodies[i], 0.5)


func _body(body_name: String, team: int) -> PlayerBody:
	var b: PlayerBody = PlayerScene.instantiate()
	b.display_name = body_name
	b.team = team
	_n += 1
	b.shooter_id = _n
	add_child(b)
	b.reset_physics_interpolation()
	b.set_visor_color(C.TEAM_COLORS[team])
	var gun := "res://game/data/weapons/kestrel_ar.tres" if _n % 3 != 0 else "res://game/data/weapons/mamba.tres"
	b.give_weapon(load(gun))
	b.inventory.add_ammo("rifle", 240)
	b.inventory.add_ammo("9mm", 240)
	b.inventory.add_med("bandage", 3)
	b.inventory.vest_level = 2
	var thrower := b
	b.threw.connect(func(kind: String, pos: Vector3, vel: Vector3) -> void: throwables.throw(kind, pos, vel, thrower))
	bodies.append(b)
	return b


## A seat whose player left for good: a bot carries on.
func add_brain(b: PlayerBody) -> BotBrain:
	return brain_of[b] if brain_of.has(b) else _brain(b, 0.5)


func teams() -> Array:
	return bodies.map(func(b: PlayerBody) -> int: return b.team)


## The match's state for the phones (never node references), 4 times a second and in the join.
static func state_event(r: TerritoryRules) -> Dictionary:
	var pts := {}
	for id in r.points:
		var pt: Dictionary = r.points[id]
		pts[id] = [int(pt.owner), snappedf(float(pt.prog), 0.001), pt.contested == true]
	return {"type": "territory", "time": r.time, "score": [snappedf(float(r.score[0]), 0.01), snappedf(float(r.score[1]), 0.01)],
		"next_wave": r.next_wave, "points": pts, "caps": r.caps.duplicate()}


func _brain(b: PlayerBody, difficulty: float) -> BotBrain:
	b.inventory.infinite_ammo = true
	var brain := BotBrain.new()
	brain.difficulty = difficulty
	brain.use_navigation = true
	brain.careful = true
	brain.objective_provider = bot_objective
	brain.view_range = 48.0
	brain.fov_deg = 110.0
	brain.stagger = true
	add_child(brain)
	brain.setup(b, b.shooter_id * 7919 + match_seed)
	brain_of[b] = brain
	return brain


## Where a bot goes: the points its team doesn't hold (split by seat), else its seat's point to guard it.
func bot_objective(b: PlayerBody) -> Dictionary:
	if rules == null or not rules.running or not b.is_alive():
		return {}
	var id := target_for(rules, b.team, seat_of(b))
	var at: Vector3 = C.POINTS[id]
	return {"pos": at + _spread(b, 3.5), "push": int(rules.points[id].owner) != b.team}


func seat_of(b: PlayerBody) -> int:
	var k := 0
	for o in bodies:
		if o == b:
			return k
		if o.team == b.team:
			k += 1
	return k


## The point a seat goes for (also used by tests): the not-yet-held points nearest the middle first.
static func target_for(r: TerritoryRules, team: int, seat: int) -> String:
	var want: Array = IDS.filter(func(id: String) -> bool: return int(r.points[id].owner) != team)
	if want.is_empty():
		return IDS[seat % IDS.size()]
	want.sort_custom(func(a: String, b: String) -> bool:
		return a == "B" or (b != "B" and a < b))
	# Two seats out of three go for the first target, the rest for the others: a push plus a flank.
	if want.size() == 1 or seat % 3 != 2:
		return want[0] if seat % 3 != 2 or want.size() == 1 else want[1]
	return want[1 + int(seat / 3.0) % (want.size() - 1)]


func _spread(b: PlayerBody, r: float) -> Vector3:
	var k := bodies.find(b)
	var a := float(k) * 2.39996
	return Vector3(cos(a), 0, sin(a)) * r * sqrt(float(k % 5 + 1) / 5.0)
