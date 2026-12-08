class_name ContractMatch
extends Node3D
## One night contract on the Glass Towers streets (DR-051, D-1084): the map, the player, and the bots a kind needs —
## rivals or guards on the route, police waves for the escort, the hacker to protect, the courier to tail. Used by the
## contract scene (offline / the game server later) and by the bot sim, where a bot plays the contractor.

const PlayerScene := preload("res://game/actors/player.tscn")
const COLORS := {"me": Color(0.35, 0.85, 1.0), "rival": Color(1.0, 0.35, 0.3), "guard": Color(1.0, 0.75, 0.3),
	"police": Color(0.35, 0.5, 1.0), "hacker": Color(0.5, 1.0, 0.6), "courier": Color(0.85, 0.85, 0.85)}

## Online (the game server): every body the contract can need exists from the start, parked until it comes into
## play, so phones get a fixed body list in the join message (like JobMatch.pooled).
const POOL := {
	"delivery": {"rival": 2}, "recover": {"rival": 3}, "recon": {"guard": 2},
	"escort": {"hacker": 1, "police": 3}, "stakeout": {"courier": 1},
}

var kind := "delivery"
var match_seed := 1
var pooled := false
var _parked := {}                       ## kind → Array[PlayerBody] still parked
var player_is_bot := false              ## the sim: a bot does the contract
var with_environment := true
var map: GlassTowersMap
var rules: ContractRules
var player: PlayerBody
var bodies: Array[PlayerBody] = []
var brains: Array[BotBrain] = []
var brain_of := {}
var bullets := BulletSim.new()          ## long shots fly (CBT-007), as in every match
var _n := 0
var _rng := RandomNumberGenerator.new()


func setup(kind_id: String, seed_value: int) -> void:
	kind = kind_id
	match_seed = seed_value
	_rng.seed = seed_value
	map = GlassTowersMap.new()
	add_child(map)
	map.build()
	if with_environment:
		map.palette.night_environment()
	add_child(bullets)
	player = _body("You", ContractConfig.PLAYER_TEAM, ContractConfig.POINTS.start, "me")
	player.give_weapon(load("res://game/data/weapons/kestrel_ar.tres"))
	player.inventory.add_ammo("rifle", 150)
	player.inventory.add_med("bandage", 4)
	if player_is_bot:
		player.display_name = "Contractor (bot)"
		_brain(player, 0.8)
	if pooled:
		for k in POOL.get(kind, {}):
			_parked[k] = []
			for i in int(POOL[kind][k]):
				var p := _make_bot(k, Vector3(0, 0, -200 - bodies.size() * 2))
				p.extract()                    # parked: hidden, untouchable, not in play
				(brain_of[p] as BotBrain).set_physics_process(false)
				_parked[k].append(p)
	rules = ContractRules.new()
	rules.spawn_bot = _spawn_bot
	add_child(rules)
	rules.start(kind, player)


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
	bodies.append(b)
	return b


func _brain(b: PlayerBody, difficulty: float) -> BotBrain:
	b.inventory.infinite_ammo = true
	var brain := BotBrain.new()
	brain.difficulty = difficulty
	brain.use_navigation = true
	brain.objective_provider = bot_objective
	brain.view_range = 40.0
	brain.fov_deg = 110.0
	add_child(brain)
	brain.setup(b, b.shooter_id * 7919 + match_seed)
	brains.append(brain)
	brain_of[b] = brain
	return brain


## rules.spawn_bot: "rival" | "guard" | "police" (hostile), "hacker" (with you), "courier" (doesn't fight).
## Pooled: wakes the next parked one (none left → nobody comes).
func _spawn_bot(k: String, pos: Vector3) -> PlayerBody:
	if not pooled:
		return _make_bot(k, pos)
	var left: Array = _parked.get(k, [])
	if left.is_empty():
		return null
	var b: PlayerBody = left.pop_front()
	b.respawn(pos)
	(brain_of[b] as BotBrain).set_physics_process(true)
	return b


## Every seat's team and role, for the join event.
func teams() -> Array:
	return bodies.map(func(b: PlayerBody) -> int: return b.team)


func kinds() -> Array:
	return bodies.map(func(b: PlayerBody) -> String: return str(b.get_meta("contract_kind", "me")))


func _make_bot(k: String, pos: Vector3) -> PlayerBody:
	var friendly := k in ["hacker", "courier"]
	var label: String = {"rival": "Rival", "guard": "Guard", "police": "Officer", "hacker": "Hacker", "courier": "Courier"}[k]
	var b := _body(label if friendly else "%s %d" % [label, _n + 1], ContractConfig.PLAYER_TEAM if friendly else ContractConfig.HOSTILE_TEAM, pos, k)
	b.set_meta("contract_kind", k)
	if k != "courier":
		# Solo-friendly (DR-051): everyone on a contract carries a pistol; rifles are for crew jobs and sieges.
		b.give_weapon(load("res://game/data/weapons/vesper9.tres"))
		b.inventory.vest_level = 1
	var brain := _brain(b, {"rival": 0.3, "guard": 0.3, "police": 0.3, "hacker": 0.5, "courier": 0.0}[k])
	if k == "rival":
		brain.view_range = 25.0   # they hold their corner instead of the whole street
	if k == "guard":
		brain.view_range = 14.0   # recon: they only notice you up close
		brain.waypoints.assign(ContractConfig.RIVAL_POSTS.recon)
	if k == "hacker":
		brain.leader = player
	return b


# ---------------------------------------------------------------- what each bot wants

func bot_objective(b: PlayerBody) -> Dictionary:
	if rules == null or not rules.running:
		return {}
	if b == player:
		return _contractor_objective()
	match str(b.get_meta("contract_kind", "")):
		"courier": return rules.courier_goal()
		"hacker":
			var s := rules.stage()
			if str(s.get("objective", "")) in ["escort", "defend"]:
				return {"pos": rules.points[s.at]}
			return {}
		"police": return {"pos": rules.hacker.global_position if rules.hacker else player.global_position}
	return {}


## The sim's contractor: go where the stage needs (only the bot-friendly kinds: delivery, recover, escort).
func _contractor_objective() -> Dictionary:
	return contractor_goal(rules, player)


## Also used by the online sim's phone bot, on its ContractRules mirror.
static func contractor_goal(r: ContractRules, me: PlayerBody) -> Dictionary:
	var s := r.stage()
	var at: Vector3 = r.points.get(str(s.get("at", "start")), me.global_position)
	match str(s.get("objective", "")):
		"take":
			return {"pos": r.dropped_at if r.dropped_at != Vector3.INF else at, "interact": true}
		"deliver":
			if r.carrying == null and r.dropped_at != Vector3.INF:
				return {"pos": r.dropped_at, "interact": true}
			return {"pos": at}
		"escort", "defend":
			if r.hacker:
				return {"pos": r.hacker.global_position + Vector3(2, 0, 2)}
			return {"pos": at}
		_:
			return {"pos": at}
