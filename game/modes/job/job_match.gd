class_name JobMatch
extends Node3D
## A "Job" match without UI (DR-016, D-1050): the Glass Towers map, the stage rules, the crew (humans or bots, AC11),
## guards and AI police (Stage A) and a rival crew at the escape. Used by the offline scene and by the sim, like
## LastCallMatch. The crew's roles come from tonight's plan slots (DR-015); a "hacker" is whoever takes the panel.

const PlayerScene := preload("res://game/actors/player.tscn")
const CREW_NAMES := ["Rafi", "Nia", "Kabir", "Tara"]
const CREW_ROLES := ["scout", "carrier", "cover", "medic"]
const COLORS := {"crew": Color("3de0ff"), "guard": Color("8a92ab"), "police": Color("3d6bff"), "rival": Color("ff3d4f")}

var match_seed := 1
var approach := "quiet"
var rivals_queued := 1
var human_seats := {0: "You"}               ## crew seat → name; other seats are bots (only if the plan allows, AC11)
var bots_allowed := true
var with_environment := true
## Online (JobServerMatch): every body that can ever appear is made at the start and parked out of play, so the
## snapshot's body list never changes; guards, police and rivals are woken from the pool. Index = net seat.
var pooled := false
const POOL := {"guard": 6, "police": JobConfig.POLICE_MAX, "rival": JobConfig.RIVALS}
var _parked := {}                            ## kind → Array[PlayerBody] still parked

var map: GlassTowersMap
var rules: JobRules
var crew: Array[PlayerBody] = []
var bodies: Array[PlayerBody] = []           ## everyone, for the HUD
var brains: Array[BotBrain] = []
var brain_of := {}
var throwables := Throwables.new()
var bullets := BulletSim.new()               ## long shots fly (CBT-007)
var _rng := RandomNumberGenerator.new()
var _n := 0


func setup(seed_value: int) -> void:
	match_seed = seed_value
	_rng.seed = seed_value
	map = GlassTowersMap.new()
	add_child(map)
	map.build()
	if with_environment:
		map.palette.night_environment()
	add_child(throwables)
	add_child(bullets)
	for seat in JobConfig.CREW_SIZE:
		var human := human_seats.has(seat)
		if not human and not bots_allowed:
			continue
		var name_s: String = human_seats[seat] if human else "%s (bot)" % CREW_NAMES[seat]
		var b := _body(name_s, JobConfig.CREW_TEAM, map.zones.start + Vector3(seat * 2.0 - 3.0, 0, 0), "crew")
		b.give_weapon(load("res://game/data/weapons/kestrel_ar.tres"))
		b.inventory.add_ammo("rifle", 150)
		b.inventory.add_med("bandage", 6)
		b.inventory.vest_level = 3          # a planned job: the crew comes ready
		crew.append(b)
		if not human:
			_brain(b, _rng.randf_range(0.7, 0.8))
	if pooled:
		for kind in POOL:
			_parked[kind] = []
			for i in int(POOL[kind]):
				var p := _make_bot(kind, Vector3(0, 0, -200 - bodies.size() * 2))
				p.extract()                    # parked: hidden, untouchable, not in play
				(brain_of[p] as BotBrain).set_physics_process(false)
				_parked[kind].append(p)
	rules = JobRules.new()
	rules.rivals_queued = rivals_queued
	rules.spawn_bot = _spawn_bot
	for i in crew.size():
		rules.roles[crew[i]] = CREW_ROLES[i % CREW_ROLES.size()]
	add_child(rules)
	rules.start(crew, map, approach)


func _body(body_name: String, team: int, at: Vector3, look: String) -> PlayerBody:
	var b: PlayerBody = PlayerScene.instantiate()
	b.display_name = body_name
	b.team = team
	_n += 1
	b.shooter_id = _n
	add_child(b)
	b.global_position = at
	b.reset_physics_interpolation()
	b.set_visor_color(COLORS[look])
	b.inventory.vest_level = 2
	var thrower := b
	b.threw.connect(func(kind: String, pos: Vector3, vel: Vector3) -> void: throwables.throw(kind, pos, vel, thrower))
	bodies.append(b)
	return b


## A dropped player's seat taken over by a bot (ServerMatch._hand_to_bot).
func _add_brain(b: PlayerBody, difficulty: float) -> BotBrain:
	return _brain(b, difficulty)


func _brain(b: PlayerBody, difficulty: float) -> BotBrain:
	b.inventory.infinite_ammo = true
	var brain := BotBrain.new()
	brain.difficulty = difficulty
	brain.use_navigation = true
	brain.objective_provider = bot_objective
	brain.view_range = 45.0
	brain.fov_deg = 110.0
	brain.reaction_bonus = 0.2
	add_child(brain)
	brain.setup(b, b.shooter_id * 7919 + match_seed)
	brains.append(brain)
	brain_of[b] = brain
	return brain


## Guards, police and rivals (rules.spawn_bot). Pooled: wake the next parked one (none left → nobody comes).
func _spawn_bot(kind: String, pos: Vector3) -> PlayerBody:
	if not pooled:
		return _make_bot(kind, pos)
	var left: Array = _parked.get(kind, [])
	if left.is_empty():
		return null
	var b: PlayerBody = left.pop_front()
	b.respawn(pos)
	(brain_of[b] as BotBrain).set_physics_process(true)
	return b


## Every seat's team, for the join event (clients colour and tell friend from foe by it).
func teams() -> Array:
	return bodies.map(func(b: PlayerBody) -> int: return b.team)


func _make_bot(kind: String, pos: Vector3) -> PlayerBody:
	var team := JobConfig.RIVAL_TEAM if kind == "rival" else JobConfig.HOSTILE_TEAM
	var label: String = {"guard": "Guard", "police": "Officer", "rival": "Rival"}[kind]
	var b := _body("%s %d" % [label, _n + 1], team, pos, kind)
	b.give_weapon(load("res://game/data/weapons/vesper9.tres" if kind == "guard" else "res://game/data/weapons/kestrel_ar.tres"))
	b.set_meta("job_kind", kind)
	b.inventory.vest_level = 1 if kind == "guard" else 2
	var brain := _brain(b, 0.25 if kind == "guard" else (0.35 if kind == "police" else 0.6))
	if kind == "guard":
		brain.waypoints.assign(map.guard_posts)
	return b


# ---------------------------------------------------------------- bots: what each side wants this stage

func bot_objective(b: PlayerBody) -> Dictionary:
	if rules == null or not rules.running:
		return {}
	var kind := str(b.get_meta("job_kind", "crew"))
	match kind:
		"crew": return _crew_objective(b)
		"rival": return _rival_objective(b)
		"police": return _police_objective(b)
		_: return _guard_objective(b)


func _crew_objective(b: PlayerBody) -> Dictionary:
	var z: Dictionary = map.zones
	var i := crew.find(b)
	var spread := Vector3((i % 2) * 4.0 - 2.0, 0, (i / 2) * 3.0)
	match rules.stage_id():
		"approach":
			return {"pos": z.entry + spread}
		"breach":
			if i == _lead_index():
				return {"pos": z.door if rules.approach == "loud" else z.panel, "interact": true}
			return {"pos": z.entry + spread + Vector3(0, 0, 3)}
		"vault":
			if i == _lead_index() and not rules.drill.running:
				return {"pos": z.drill, "interact": true}
			return {"pos": z.drill + Vector3(spread.x, 0, 2.0 + spread.z * 0.5)}
		"escape":
			var mine := int(rules.carried.get(b, 0))
			for d in rules.dropped:
				if mine < JobConfig.MAX_CARRY and _flat(d.pos, b.global_position) < 30.0:
					return {"pos": d.pos, "interact": true}
			if mine < JobConfig.MAX_CARRY and rules.bags_in_vault > 0:
				return {"pos": z.bags, "interact": true}
			if mine > 0:
				var boat: float = _flat(b.global_position, z.escape_boat)
				var roof: float = _flat(b.global_position, z.escape_roof)
				return {"pos": z.escape_boat if boat <= roof else z.escape_roof}
			var carrier := _carrier(crew)
			return {"pos": carrier.global_position} if carrier else {"pos": z.escape_boat}
	return {}


## The first crew member still standing does the panel / charge / drill.
func _lead_index() -> int:
	for i in crew.size():
		if crew[i].is_alive():
			return i
	return 0


func _guard_objective(b: PlayerBody) -> Dictionary:
	if rules.stage_id() == "vault" and rules.drill.running:
		return {"pos": map.zones.drill}
	return {}


func _police_objective(b: PlayerBody) -> Dictionary:
	match rules.stage_id():
		"vault": return {"pos": map.zones.drill}
		"escape":
			var carrier := _carrier(crew)
			return {"pos": carrier.global_position} if carrier else {"pos": map.zones.fire_exit}
	return {"pos": map.zones.entry}


const RIVAL_CLOSE_M := 14.0


## They come for the loot, not for a gunfight (D-1585): "push" keeps them moving toward the carrier, to a dropped bag
## and home with it, while they shoot, instead of stopping in the open at first sight.
func _rival_objective(b: PlayerBody) -> Dictionary:
	if int(rules.carried.get(b, 0)) > 0:
		return {"pos": map.zones.rivals, "push": true}
	var best := {}
	var best_d := INF
	for d in rules.dropped:
		var dd := _flat(d.pos, b.global_position)
		if dd < best_d:
			best_d = dd
			best = {"pos": d.pos, "interact": true, "push": true}
	if not best.is_empty():
		return best
	var carrier := _carrier(crew)
	if carrier == null:
		return {"pos": map.zones.fire_exit}
	# Close in on whoever carries the loot, then stand and fight near them.
	return {"pos": carrier.global_position, "push": _flat(carrier.global_position, b.global_position) > RIVAL_CLOSE_M}


func _carrier(list: Array[PlayerBody]) -> PlayerBody:
	for c in list:
		if int(rules.carried.get(c, 0)) > 0 and c.is_alive():
			return c
	return null


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()
