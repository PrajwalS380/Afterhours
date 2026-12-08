class_name PoliceCallMatch
extends Node3D
## One police call on the Glass Towers streets (DR-058, D-1094), without UI: a suspect robs a shop and runs; the call
## goes out to the officers on duty at the station; they chase, stop the suspect with tasers (or the suspect gives up
## when cornered), cuff them, lead them back and book them. Used by the bot sim and the patrol scene.

const PlayerScene := preload("res://game/actors/player.tscn")
const TASER := preload("res://game/data/weapons/volt_taser.tres")
const POLICE_TEAM := 9
const SUSPECT_TEAM := 1
const COLORS := {"police": Color("3d6bff"), "suspect": Color("ff8a3d")}
const STATION := Vector3(36, 0.1, 4)          ## the patrol van on the east side street: suspects are booked into it
const BEAT := [Vector3(34, 0.1, -8), Vector3(38, 0.1, 14), Vector3(40, 0.1, -36)]   ## the officers' rounds (D-94: active)
const SHOP := Vector3(14, 0.1, -33)           ## the robbed shop (the terminal kiosk)
const ESCAPE := Vector3(-40, 0.1, -74)        ## the rooftop stairs the suspect runs for
const ROB_S := 3.0
const LOOT_SLOW := 0.3                        ## the stolen goods are heavy (PlayerBody.carry_slow)
const MAX_TIME := 300.0

signal call_out(pos: Vector3, text: String)
signal ended(results: Dictionary)

var match_seed := 1
var officers_are_bots := true                 ## false: seat 0 is the player's officer
var human_seats := 0                          ## on a game server: officer seats 0..n-1 are people (D-1099)
var officer_count := 2
var suspect_armed := false
var with_environment := true
var map: GlassTowersMap
var van: PoliceVan
var rules: PoliceRules
var police: PoliceRules                       ## the same rules, by the name the HUD and the phone's mirror share
var officers: Array[PlayerBody] = []
var suspect: PlayerBody
var bodies: Array[PlayerBody] = []
var brain_of := {}
var bullets := BulletSim.new()
var throwables := Throwables.new()
var time := 0.0
var stage := "rob"                            ## rob → flee → caught → booked | escaped | time
var call := {}                                ## {pos, text, at} once the call is out
var _rob_s := 0.0
var _ended := false


func setup(seed_value: int) -> void:
	match_seed = seed_value
	map = GlassTowersMap.new()
	add_child(map)
	map.build(true, with_environment)
	if with_environment:
		map.palette.night_environment()
	add_child(bullets)
	add_child(throwables)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	for i in officer_count:
		var human := i < human_seats or (i == 0 and not officers_are_bots)
		var o := _body("You" if human else "Officer %s" % ["Rana", "Iyer", "Sethi", "Kapoor"][i % 4], POLICE_TEAM,
			BEAT[i % BEAT.size()] + Vector3(i * 1.6 - 0.8, 0, 0), "police")
		o.give_weapon(TASER)
		o.inventory.add_ammo("taser", 6)
		o.inventory.vest_level = 2
		officers.append(o)
		if not human:
			var br := _brain(o, 0.6 + rng.randf() * 0.1)
			br.view_range = 11.0      # a taser reaches 10 m: they close in before they fire
	suspect = _body("Suspect", SUSPECT_TEAM, SHOP + Vector3(-12, 0, -8), "suspect")   # in the back alley
	if suspect_armed:
		suspect.give_weapon(load("res://game/data/weapons/vesper9.tres"))
	_brain(suspect, 0.35)
	van = PoliceVan.new()
	van.with_lights = with_environment
	add_child(van)
	van.build(map.palette, STATION + Vector3(3.5, 0, 0))
	rules = PoliceRules.new()
	add_child(rules)
	police = rules
	rules.setup(officers, [suspect] as Array[PlayerBody], STATION)
	rules.booked.connect(func(_o: PlayerBody, _s: PlayerBody) -> void: _end("booked"))
	rules.arrested.connect(func(_o: PlayerBody, _s: PlayerBody) -> void: stage = "caught")


func _body(label: String, team: int, at: Vector3, look: String) -> PlayerBody:
	var b: PlayerBody = PlayerScene.instantiate()
	b.display_name = label
	b.team = team
	b.shooter_id = bodies.size() + 1
	add_child(b)
	b.global_position = at
	b.reset_physics_interpolation()
	b.set_visor_color(COLORS[look])
	b.set_meta("police_kind", look)
	bodies.append(b)
	return b


## Seat → team and → "police" | "suspect", for the phones.
func teams() -> Array:
	return bodies.map(func(b: PlayerBody) -> int: return b.team)


func kinds() -> Array:
	return bodies.map(func(b: PlayerBody) -> String: return str(b.get_meta("police_kind", "police")))


## A person who left: a bot partner takes over their officer.
func hand_to_bot(b: PlayerBody) -> void:
	if not brain_of.has(b):
		var br := _brain(b, 0.6)
		br.view_range = 11.0


func _brain(b: PlayerBody, difficulty: float) -> BotBrain:
	b.inventory.infinite_ammo = true
	var brain := BotBrain.new()
	brain.difficulty = difficulty
	brain.use_navigation = true
	brain.careful = true
	brain.objective_provider = bot_objective
	brain.fov_deg = 120.0
	add_child(brain)
	brain.setup(b, b.shooter_id * 7919 + match_seed)
	brain_of[b] = brain
	return brain


func _physics_process(dt: float) -> void:
	if _ended:
		return
	time += dt
	match stage:
		"rob":
			if _flat(suspect.global_position, SHOP) <= 2.0:
				_rob_s += dt
				if _rob_s >= ROB_S:
					stage = "flee"
					suspect.carry_slow = LOOT_SLOW
					call = {"pos": SHOP, "text": UiKit.t("Robbery at the terminal kiosk. Suspect on foot."), "at": time}
					call_out.emit(SHOP, str(call.text))
		"flee":
			if _flat(suspect.global_position, ESCAPE) <= 3.0 and not suspect.is_restrained():
				_end("escaped")
	if time >= MAX_TIME:
		_end("time")


# ---------------------------------------------------------------- what each bot wants

func bot_objective(b: PlayerBody) -> Dictionary:
	if _ended:
		return {}
	if b == suspect:
		return _suspect_goal()
	if call.is_empty():   # walking the beat, one point to the next
		var i := officers.find(b)
		return {"pos": BEAT[(int(time / 20.0) + i) % BEAT.size()], "walk": true}
	if suspect.cuffed:
		return {"pos": STATION, "walk": true} if suspect.escort == b else {"pos": STATION + Vector3(2, 0, 0)}
	if suspect.can_be_cuffed():
		return {"pos": suspect.global_position, "interact": true}
	return {"pos": suspect.global_position}   # dispatch keeps the suspect's position on the radio


## Rob the kiosk, run for the boat; cornered by two officers (or one, once hurt), give up.
func _suspect_goal() -> Dictionary:
	if suspect.cuffed or suspect.stun_left > 0.0:
		return {}
	var near := officers.filter(func(o: PlayerBody) -> bool: return o.is_alive() and o.global_position.distance_to(suspect.global_position) <= 9.0).size()
	if stage == "flee" and (near >= 2 or (near >= 1 and suspect.vitals.health < 60.0)):
		return {"pos": suspect.global_position, "surrender": true}
	if stage == "rob":
		return {"pos": SHOP, "interact": true, "walk": true}
	return {"pos": ESCAPE, "walk": true}   # the heavy loot: no sprinting


func _end(reason: String) -> void:
	if _ended:
		return
	_ended = true
	stage = reason
	ended.emit({"reason": reason, "ok": reason == "booked", "seconds": snappedf(time, 0.1), "violations": rules.violations.size(),
		"call_at": float(call.get("at", -1.0))})


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()
