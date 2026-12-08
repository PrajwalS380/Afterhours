class_name SiegeMatch
extends Node3D
## One Siege of the Fort without UI (DR-021 part 3, D-1107): the Fort, the rules, the defenders and up to 10 attacking
## crews, any of them bots. Used by the siege scene (you plus bots) and the 60-player bot sim.
## What the bots want (bot_objective) follows the phase:
## - attackers: walls → blow the weakest gate or wall section (hold USE there while the crew has charges, then stand
##   clear of the fuse); once a wall is open, go in through that opening; courtyard → spread over it; tower → the top.
## - defenders: walls → the walkway above each gate and weak section, one of them repairing a damaged one from inside;
##   courtyard → the courtyard; tower → the top. Everyone fights whoever they see (crews fight each other too, AC6).
## Bots score nothing for kills (the rules' "bot" rule), so bot farming earns no war points (DR-052 AC8).

const PlayerScene := preload("res://game/actors/player.tscn")
const COLORS := [Color("ff8a3d"), Color("3de0ff"), Color("b06bff"), Color("6bff8a"), Color("ff4fa0"), Color("ffe14a"),
	Color("4a7dff"), Color("ff5b4a"), Color("9affea"), Color("d0d0d0")]
const DEFENDER_COLOR := Color("e8c26a")
const CREW_NAMES := ["Ash Crew", "Night Owls", "Rust Line", "Low Tide", "Glass Hands", "Red Lantern", "Iron Moths",
	"Back Alley", "Salt Road", "Grey Wolves"]

var match_seed := 1
var with_environment := true
var people: Array[int] = []               ## body indices played by people (defenders come first, then each crew)
var map: FortMap
var rules: SiegeRules
var defenders: Array[PlayerBody] = []
var crews: Array = []                     ## [Array[PlayerBody]]
var bodies: Array[PlayerBody] = []
var brains: Array[BotBrain] = []
var brain_of := {}
var bullets := BulletSim.new()
var throwables := Throwables.new()
var _n := 0


## n_def defenders and one entry per attacking crew in crew_sizes; items as SiegeRules.start takes them.
func setup(seed_value: int, n_def: int, crew_sizes: Array, items := {}, names: Array[String] = []) -> void:
	match_seed = seed_value
	add_child(bullets)
	add_child(throwables)
	for i in n_def:
		defenders.append(_body("Defender %d" % (i + 1), SiegeConfig.DEFENDER_TEAM, DEFENDER_COLOR))
	var crew_names: Array[String] = []
	for c in crew_sizes.size():
		var crew: Array[PlayerBody] = []
		var cname: String = names[c] if c < names.size() else CREW_NAMES[c % CREW_NAMES.size()]
		crew_names.append(cname)
		for k in int(crew_sizes[c]):
			crew.append(_body("%s %d" % [cname.get_slice(" ", 0), k + 1], SiegeConfig.ATTACKER_TEAM_BASE + c, COLORS[c % COLORS.size()]))
		crews.append(crew)
	rules = SiegeRules.new()
	add_child(rules)
	rules.start(defenders, crews, crew_names, items)
	map = FortMap.new()
	add_child(map)
	map.build(rules.props, true, with_environment)
	if with_environment:
		map.palette.night_environment()
	rules.prop_changed.connect(func(id: String) -> void: map.show_prop(id, rules.props[id]))
	for i in bodies.size():
		if not people.has(i):
			_brain(bodies[i], 0.55 if rules.is_defender(bodies[i]) else 0.5)
	rules.stage_changed.connect(func(_id: String) -> void: _set_truce())
	_set_truce()
	var bought: Array = items.get("attack", [])
	for c in mini(crews.size(), bought.size()):   # the crew's smoke, one each down the line
		var n := int((bought[c] as Dictionary).get("smoke", 0)) if bought[c] is Dictionary else 0
		for k in n:
			(crews[c][k % crews[c].size()] as PlayerBody).inventory.add_throwable("smoke", 1)


## A team's colour on the HUD and visors (AC6).
static func team_color(team: int) -> Color:
	if team == SiegeConfig.DEFENDER_TEAM:
		return DEFENDER_COLOR
	return COLORS[(team - SiegeConfig.ATTACKER_TEAM_BASE) % COLORS.size()]


## Until the tower, attacking bots leave the other crews alone and go for the Fort together; on the tower every crew
## is fair game (AC6). People are never held to it (they fight whoever they like).
func _set_truce() -> void:
	var others := []
	if rules.stage_id() != "tower":
		for i in crews.size():
			others.append(SiegeConfig.ATTACKER_TEAM_BASE + i)
	for b in brain_of:
		(brain_of[b] as BotBrain).truce = [] if rules.is_defender(b) else others.filter(func(t: int) -> bool: return t != b.team)


func _body(body_name: String, team: int, color: Color) -> PlayerBody:
	var b: PlayerBody = PlayerScene.instantiate()
	b.display_name = body_name
	b.team = team
	_n += 1
	b.shooter_id = _n
	add_child(b)
	b.global_position = Vector3(0, -50 - _n * 2.0, 0)   # out of the way until the rules spawn it
	b.reset_physics_interpolation()
	b.set_visor_color(color)
	b.give_weapon(load("res://game/data/weapons/kestrel_ar.tres"))
	b.inventory.add_ammo("rifle", 240)
	b.inventory.add_med("bandage", 4)
	b.inventory.vest_level = 2
	var thrower := b
	b.threw.connect(func(kind: String, pos: Vector3, vel: Vector3) -> void: throwables.throw(kind, pos, vel, thrower))
	bodies.append(b)
	return b


func _brain(b: PlayerBody, difficulty: float) -> BotBrain:
	b.inventory.infinite_ammo = true
	var brain := BotBrain.new()
	brain.difficulty = difficulty
	brain.use_navigation = true
	brain.careful = true
	brain.objective_provider = bot_objective
	brain.view_range = 45.0
	brain.fov_deg = 110.0
	brain.stagger = true
	add_child(brain)
	brain.setup(b, b.shooter_id * 7919 + match_seed)
	brains.append(brain)
	brain_of[b] = brain
	return brain


## A dropped player's seat taken over by a bot (the online siege, part 6).
func add_brain(b: PlayerBody) -> BotBrain:
	return brain_of[b] if brain_of.has(b) else _brain(b, 0.5)


## Its player arrived: the bot lets go of the seat.
func remove_brain(b: PlayerBody) -> void:
	var brain: BotBrain = brain_of.get(b)
	if brain == null:
		return
	brain_of.erase(b)
	brains.erase(brain)
	brain.queue_free()


func teams() -> Array:
	return bodies.map(func(b: PlayerBody) -> int: return b.team)


# ---------------------------------------------------------------- where things are

## Out of the Fort, away from the wall a prop stands in.
static func outward(p: Vector3) -> Vector3:
	return Vector3(signf(p.x), 0, 0) if absf(p.x) > absf(p.z) else Vector3(0, 0, signf(p.z))


## The walls and gates still standing, weakest first (ties by name so every bot agrees).
func standing_walls() -> Array:
	var out := []
	for id in rules.props:
		if str(rules.props[id].kind) in ["gate", "wall"] and rules.is_up(id):
			out.append(id)
	out.sort_custom(func(a: String, b: String) -> bool:
		var ha := float(rules.props[a].hp)
		var hb := float(rules.props[b].hp)
		return ha < hb if ha != hb else a < b)
	return out


## The openings blown so far.
func openings() -> Array:
	var out := []
	for id in rules.props:
		if str(rules.props[id].kind) in ["gate", "wall"] and not rules.is_up(id):
			out.append(id)
	out.sort()
	return out


# ---------------------------------------------------------------- what each bot wants

func bot_objective(b: PlayerBody) -> Dictionary:
	if rules == null or not rules.running or not b.is_alive():
		return {}
	return _defend_goal(b) if rules.is_defender(b) else _attack_goal(b)


func _spread(b: PlayerBody, r: float) -> Vector3:
	var k := bodies.find(b)
	var a := float(k) * 2.39996   # golden angle: an even spread
	return Vector3(cos(a), 0, sin(a)) * r * sqrt(float(k % 7 + 1) / 7.0)


func _attack_goal(b: PlayerBody) -> Dictionary:
	var ops := openings()
	if ops.is_empty():
		var walls := standing_walls()
		if walls.is_empty():
			return {}
		var id: String = walls[0]
		var at: Vector3 = rules.props[id].pos
		var out := outward(at)
		for c in rules.live_charges:   # a charge is burning there: stand well clear
			if Vector2(c.pos.x - at.x, c.pos.z - at.z).length() < 6.0:
				return _around(b, at + out * 12.0 + _spread(b, 4.0), out)
		if int(rules.charges_left.get(b.team, 0)) > 0:
			return _around(b, at + out * 1.0, out, true)
		return _around(b, at + out * 14.0 + _spread(b, 5.0), out)   # no charges left: cover the crews that have some
	var goal := _phase_goal(b)
	if FortLayout.inside_walls(b.global_position) or b.global_position.y > FortLayout.WALK_Y - 1.0:
		return goal
	# Outside: in through the nearest opening (the navigation mesh knows every opening, also the ones still shut).
	var best: String = ops[0]
	for id in ops:
		if b.global_position.distance_to(rules.props[id].pos) < b.global_position.distance_to(rules.props[best].pos):
			best = id
	var at: Vector3 = rules.props[best].pos
	var out := outward(at)
	var front := at + out * 2.0
	if Vector2(b.global_position.x - at.x, b.global_position.z - at.z).length() > 4.5:
		return _around(b, front, out, false, true)
	return {"pos": at - out * 5.0, "push": true}


## Outside the walls, to a spot outside the `out` face: round the corner first when the bot is by another face (the
## navigation mesh would lead it through the shut gate on its own side).
func _around(b: PlayerBody, goal: Vector3, out: Vector3, interact := false, push := false) -> Dictionary:
	var p := b.global_position
	var side := outward(p)
	if side != out and p.dot(out) < FortLayout.HALF + 4.0 and not FortLayout.inside_walls(p):
		var perp := Vector3(absf(out.z), 0, absf(out.x))   # along the target face
		var s := signf(p.dot(perp))
		if side == -out:
			return {"pos": side * 40.0 + perp * (s if s != 0.0 else 1.0) * 40.0, "push": push}
		return {"pos": out * 40.0 + side * 40.0, "push": push}
	var o := {"pos": goal, "push": push}
	if interact:
		o["interact"] = true
	return o


func _phase_goal(b: PlayerBody) -> Dictionary:
	match rules.stage_id():
		"tower":
			return {"pos": FortLayout.TOWER + Vector3(0, FortLayout.TOWER_TOP_Y, 0) + _spread(b, 3.0), "push": true}
	return {"pos": FortLayout.COURTYARD + _spread(b, FortLayout.COURTYARD_R * 0.7), "push": true}


func _defend_goal(b: PlayerBody) -> Dictionary:
	var k := defenders.find(b)
	if rules.stage_id() == "walls":
		var ids := ["north_gate", "east_gate", "west_wall", "south_wall"]
		var id: String = ids[k % ids.size()]
		var p: Dictionary = rules.props[id]
		var at: Vector3 = p.pos
		var out := outward(at)
		if k < ids.size() and rules.is_up(id) and float(p.hp) < float(p.max_hp):
			return {"pos": at - out * 2.0, "interact": true}   # the first defender at each repairs it from inside
		var along := Vector3(out.z, 0, out.x)
		var slot := float(k / ids.size() % 4) - 1.5
		return {"pos": at - out * 1.0 + along * slot * 2.5 + Vector3(0, FortLayout.WALK_Y, 0)}
	if rules.stage_id() == "courtyard":
		return {"pos": FortLayout.COURTYARD + _spread(b, FortLayout.COURTYARD_R * 0.6)}
	return _phase_goal(b)


# ---------------------------------------------------------------- online: what each phone needs (D-1110)

const NEAR_M := 40.0                      ## bodies this close come in every snapshot (about a wall's length)
const FAR_M := 260.0                      ## beyond this, never (the hill is 200 m across: only parked bodies)
const FAR_EVERY := 3                      ## bodies further than NEAR_M: one snapshot in 3 (10 a second)


## Which bodies go into seat `seat`'s snapshot this tick (1 = send). Your own team always; others close by always,
## further ones at a lower rate, staggered by seat so the far updates spread over the ticks.
static func relevance(all: Array, seat: int, tick: int) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(all.size())
	var me: PlayerBody = all[seat]
	for i in all.size():
		var b: PlayerBody = all[i]
		if i == seat or b.team == me.team:
			out[i] = 1
			continue
		var d := b.global_position.distance_to(me.global_position)
		out[i] = 1 if d <= NEAR_M or (d <= FAR_M and (tick + i) % FAR_EVERY == 0) else 0
	return out


## The siege's shared state for the phones, 4 times a second (and in the join): never anyone's private state.
static func state_event(r: SiegeRules) -> Dictionary:
	var hp := {}
	for id in r.props:
		hp[id] = roundf(float(r.props[id].hp))
	var sc := {}
	for t in r.score:
		sc[t] = int(round(float(r.score[t])))
	var hold := {}
	for t in r.tower_hold:
		hold[t] = snappedf(float(r.tower_hold[t]), 0.1)
	return {"type": "siege", "time": snappedf(r.time, 0.1), "running": r.running, "stage": r.stage_index,
		"stage_time": snappedf(r.stage_time, 0.1), "hp": hp, "score": sc, "holder": r.tower_holder, "hold": hold,
		"foothold": snappedf(r.foothold_s, 0.1), "courtyard": snappedf(r.courtyard_s, 0.1), "charges": r.charges_left.duplicate(),
		"fuses": r.live_charges.map(func(c: Dictionary) -> Array: return [c.pos, snappedf(float(c.fuse), 0.1)])}


## One player's own siege state: the action in hand, the respawn clock, spawn protection.
static func me_event(r: SiegeRules, b: PlayerBody) -> Dictionary:
	var a: Dictionary = r.actions.get(b, {})
	return {"type": "siege_me", "action": [str(a.kind), snappedf(float(a.s), 0.1), snappedf(float(a.need), 0.1)] if not a.is_empty() else [],
		"dead": snappedf(float(r.dead_for.get(b, -1.0)), 0.1), "shield": snappedf(b.shield_left, 0.1)}

