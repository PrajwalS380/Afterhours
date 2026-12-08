class_name HeistMatch
extends Node3D
## One heist on a target built from the city's layout (DR-055, D-1089), without UI: the building, the crew (you and
## bots, or all bots in the sim), the guards on their patrols, police after the alarm, and the props the rules talk
## about (keycards, the staff locker, the safe, cameras, the getaway car). Used by the heist scene and the bot sim.

const PlayerScene := preload("res://game/actors/player.tscn")
const CREW_NAMES := ["Rafi", "Nia", "Kabir"]
const COLORS := {"crew": Color("3de0ff"), "guard": Color("8a92ab"), "police": Color("3d6bff")}

var match_seed := 1
var plan := "quiet"                   ## what the crew bots try: quiet | smart | loud (a failed sneak turns loud)
var crew_is_bots := false             ## the sim: every crew seat is a bot
var humans := 1                       ## crew seats 0..humans-1 are people (the game server: the crew that joined)
## Online (the game server, D-1091): the police are made at the start and parked out of play, so the snapshot's body
## list never changes; the alarm wakes them. Index = net seat.
var pooled := false
## A scouting run (D-1092): you alone, the guards on their rounds and never fighting; no police, no crew bots.
var scouting := false
var _parked: Array[PlayerBody] = []
var with_environment := true
var police_after := HeistConfig.POLICE_PEAK_S
var layout: HeistLayout
var building: HeistBuilding
var rules: HeistRules
var crew: Array[PlayerBody] = []
var guards: Array[PlayerBody] = []
var police: Array[PlayerBody] = []
var bodies: Array[PlayerBody] = []
var brains: Array[BotBrain] = []
var brain_of := {}
var bullets := BulletSim.new()
var throwables := Throwables.new()
var route: Array[int] = []            ## the crew bots' room-per-step route (quiet/smart) or room list (loud)
var props := {}                       ## "keycard_staff" | "keycard_vault" | "locker" | "safe" | "cam_<i>" → Node3D
var _n := 0
## DR-057 (D-1104): crew bots hack locked doors (quietly, at a human pace) instead of forcing them. Off by default so
## the plans the city's checker found play as before; the hacking sim and practice with a bot crew turn it on.
var hack_bots := false
var _bot_hackers := {}                ## body → BotHacker


func setup(h: HeistLayout, seed_value: int) -> bool:
	layout = h
	match_seed = seed_value
	building = HeistBuilding.new()
	building.with_lights = with_environment
	add_child(building)
	if not building.build(h, true, with_environment):
		return false
	if with_environment:
		building.palette.night_environment()
	add_child(bullets)
	add_child(throwables)
	route = _plan_route(plan)
	if route.is_empty() and plan != "loud":
		plan = "loud"
		route = _plan_route("loud")
	var start := _start_spot()
	var seats := 1 if scouting else (2 if h.mode == "duo" else HeistConfig.CREW_SIZE)
	for i in seats:
		var human := i < humans and not crew_is_bots
		var b := _body("You" if human else "%s (bot)" % CREW_NAMES[i], HeistConfig.CREW_TEAM, start + Vector3(i * 1.5 - 1.5, 0, 0), "crew")
		if not scouting:   # a scout comes unarmed: a shot would only end the night
			b.give_weapon(load("res://game/data/weapons/kestrel_ar.tres"))
		b.inventory.add_ammo("rifle", 180)
		b.inventory.add_med("bandage", 5)
		b.inventory.vest_level = 2
		crew.append(b)
		if not human:
			_brain(b, 0.75)
	for g in h.guards.size():
		var gb := _bot("Guard %d" % (g + 1), "guard", building.room_center(h.guard_at(g, 0)) + Vector3(0.5 * g, 0, 0.5))
		(brain_of[gb] as BotBrain).calm = true
		guards.append(gb)
	if pooled:
		for i in int(HeistConfig.POLICE_WAVE.get(h.mode, 4)):
			var p := _bot("Officer %d" % (i + 1), "police", Vector3(0, 0, -200 - i * 2.0))
			p.extract()                    # parked: hidden, untouchable, not in play
			(brain_of[p] as BotBrain).set_physics_process(false)
			_parked.append(p)
	rules = HeistRules.new()
	rules.scouting = scouting
	rules.police_after = police_after
	rules.spawn_police = _spawn_police
	add_child(rules)
	rules.alarm_raised.connect(_on_alarm)
	rules.door_opened.connect(func(_id: String) -> void: pass)
	rules.start(h, building, crew, guards)
	for b in crew:
		if brain_of.has(b):
			(brain_of[b] as BotBrain).calm = plan != "loud"   # sneaking bots don't open fire; the alarm frees them
	props = make_props(self, building, h)
	return true


## Just outside the street door the plan goes in by (else the first open one); the getaway car waits there too.
func _start_spot() -> Vector3:
	building.getaway_entry = -1
	if not route.is_empty() and layout.entries.has(route[0]):
		building.getaway_entry = route[0]
	else:
		for e in layout.entries:
			if not layout.sealed.has(e):
				building.getaway_entry = e
				break
	return building.entry_outside(building.getaway_entry) + Vector3(0, 0.1, 0) if building.getaway_entry >= 0 else Vector3.ZERO


func _plan_route(p: String) -> Array[int]:
	match p:
		"quiet": return layout.sneak_path(false)
		"smart": return layout.sneak_path(true)
	return layout.loud_path()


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
	b.set_meta("heist_kind", look)
	var thrower := b
	b.threw.connect(func(kind: String, pos: Vector3, vel: Vector3) -> void: throwables.throw(kind, pos, vel, thrower))
	bodies.append(b)
	return b


func _bot(label: String, look: String, at: Vector3) -> PlayerBody:
	var b := _body(label, HeistConfig.HOSTILE_TEAM, at, look)
	b.give_weapon(load("res://game/data/weapons/vesper9.tres" if look == "guard" else "res://game/data/weapons/kestrel_ar.tres"))
	b.inventory.vest_level = 1 if look == "guard" else 2
	var brain := _brain(b, 0.3 if look == "guard" else 0.4)
	brain.view_range = 30.0
	return b


func _brain(b: PlayerBody, difficulty: float) -> BotBrain:
	b.inventory.infinite_ammo = true
	var brain := BotBrain.new()
	brain.difficulty = difficulty
	brain.use_navigation = true
	brain.careful = true
	brain.objective_provider = bot_objective
	brain.view_range = 40.0
	brain.fov_deg = 110.0
	add_child(brain)
	brain.setup(b, b.shooter_id * 7919 + match_seed)
	brains.append(brain)
	brain_of[b] = brain
	return brain


## A dropped player's crew seat taken over by a bot (ServerMatch._hand_to_bot).
func _add_brain(b: PlayerBody, difficulty: float) -> BotBrain:
	var brain := _brain(b, difficulty)
	brain.calm = not rules.alarm and plan != "loud"
	return brain


func _on_alarm(_why: String) -> void:
	if scouting:
		return   # a scout is caught, not shot: the scene ends the run
	for b in brain_of:
		(brain_of[b] as BotBrain).calm = false
	if plan != "loud":
		plan = "loud"
		route = _plan_route("loud")
	_show_alarm()


func _spawn_police(count: int) -> void:
	var b := building.bounds()
	var far := Vector3((b.position.x + b.size.x) * HeistBuilding.CELL + 12.0, 0.1, (b.position.y + b.size.y) * HeistBuilding.CELL + 12.0)
	var near := building.getaway_pos()
	for i in count:
		var at := (near if i % 2 == 0 else far) + Vector3(i * 1.5, 0.1, 3.0)
		if not pooled:
			police.append(_bot("Officer %d" % (i + 1), "police", at))
		elif not _parked.is_empty():
			var p: PlayerBody = _parked.pop_front()
			p.respawn(at)
			(brain_of[p] as BotBrain).set_physics_process(true)
			police.append(p)


func teams() -> Array:
	return bodies.map(func(b: PlayerBody) -> int: return b.team)


func kinds() -> Array:
	return bodies.map(func(b: PlayerBody) -> String: return str(b.get_meta("heist_kind", "crew")))


# ---------------------------------------------------------------- what each bot wants

func bot_objective(b: PlayerBody) -> Dictionary:
	if rules == null or not rules.running:
		return {}
	match str(b.get_meta("heist_kind", "crew")):
		"crew": return crew_goal(b)
		"guard":
			if rules.alarm:
				return _hunt(b)
			var g := guards.find(b)
			var spread := Vector3(0.6 * (g % 3) - 0.6, 0, 0)
			return {"pos": building.room_center(layout.guard_at(g, rules.step())) + spread, "walk": true}
		"police": return _hunt(b)
	return {}


func _hunt(b: PlayerBody) -> Dictionary:
	var best: PlayerBody = null
	for c in crew:
		if c.is_alive() and (best == null or c.global_position.distance_to(b.global_position) < best.global_position.distance_to(b.global_position)):
			best = c
	return {"pos": best.global_position} if best else {}


## A crew bot follows the plan: on a sneak, one route room per layout step (so it moves with the guards' clock);
## loud, room by room to the vault, forcing doors; then a bag, then out to the car.
func crew_goal(b: PlayerBody) -> Dictionary:
	var room := building.room_at(b.global_position)
	if rules.carrying.has(b) or rules.bags_left == 0 or rules.secured > 0:
		return _way_out(b, room)          # once a bag is in the car, everyone heads out
	if route.is_empty():
		return {"pos": building.getaway_pos()}
	if plan == "loud":
		var i := route.find(room)
		if i < 0:
			return {"pos": building.room_center(route[0])}
		if i == route.size() - 1:
			return {"pos": building.safe_pos(), "interact": true}
		return _cross(room, route[i + 1], b)
	var k := rules.step()
	if k >= route.size() - 1 and room < 0:
		return {"pos": building.getaway_pos()}
	var want: int = route[mini(k, route.size() - 1)]
	if room == want or room < 0 and want == route[0]:
		if want == layout.disguise and plan == "smart" and not rules.disguised.has(b):
			return {"pos": building.locker_pos(), "interact": true}
		if want == layout.vault_room and not rules.carrying.has(b) and rules.bags_left > 0:
			return {"pos": building.safe_pos(), "interact": true}
		if k >= route.size() - 1:
			return {"pos": building.getaway_pos()}
		return {"pos": building.room_center(want) + _spread(b)}
	if room < 0:
		return {"pos": building.room_center(want)}
	return _cross(room, want, b)


## Into the next room, working a locked door on the way when there is one.
func _cross(from: int, to: int, b: PlayerBody = null) -> Dictionary:
	var key := HeistLayout.door_key(from, to)
	for id in ["vault", "staff"]:
		var door_key := layout.vault_door if id == "vault" else layout.staff_door
		if door_key == key and not building.is_open(id):
			if hack_bots and b != null and _may_hack(b, id):
				return {"pos": building.lock_pos(id), "hack": true}   # no USE held: the deck does the work
			return {"pos": building.lock_pos(id), "interact": true}
	return {"pos": building.room_center(to)}


## Back the way the route came in, then out of the street door to the car.
func _way_out(_b: PlayerBody, room: int) -> Dictionary:
	if room < 0:
		return {"pos": building.getaway_pos()}
	var path := _path_to_exit(room)
	if path.size() <= 1:
		return {"pos": building.getaway_pos()}
	return _cross(room, path[1], _b)


## The shortest way from `room` to the getaway car's street door (breadth-first over the room graph).
func _path_to_exit(room: int) -> Array[int]:
	var prev := {room: -1}
	var q: Array[int] = [room]
	var qi := 0
	while qi < q.size():
		var r := q[qi]
		qi += 1
		if r == building.getaway_entry or (building.getaway_entry < 0 and layout.entries.has(r) and not layout.sealed.has(r)):
			var out: Array[int] = []
			var x := r
			while x >= 0:
				out.push_front(x)
				x = prev[x]
			return out
		for nb in layout.neighbours(r):
			if not prev.has(nb):
				prev[nb] = r
				q.append(nb)
	return [room]


func _spread(b: PlayerBody) -> Vector3:
	var i := crew.find(b)
	return Vector3((i % 3) * 1.2 - 1.2, 0, 0.8 * (i / 3))


# ---------------------------------------------------------------- props

## The props the rules talk about, built from the layout (the phone's mirror builds the same ones).
static func make_props(parent: Node3D, bld: HeistBuilding, lay: HeistLayout) -> Dictionary:
	var out := {}
	var gold := NightKit.glow_mat(HeistConfig.LOOT_GLOW, 1.6)
	var steel := NightKit.paint(Color("3a3f45"), 0.35, 0.8)
	# The safe: a steel cabinet with glowing loot shelves.
	var safe := Node3D.new()
	safe.name = "Safe"
	parent.add_child(safe)
	safe.position = bld.safe_pos()
	var body_mesh := BoxMesh.new()
	body_mesh.size = Vector3(2.4, 2.0, 0.9)
	NightKit.mesh(safe, body_mesh, steel, Vector3(0, 1.0, -0.6))
	var shelf := BoxMesh.new()
	shelf.size = Vector3(2.0, 0.12, 0.5)
	for y in [0.6, 1.2]:
		NightKit.mesh(safe, shelf, gold, Vector3(0, y, -0.2))
	out["safe"] = safe
	for id in ["staff", "vault"]:
		var r := lay.keycard_staff if id == "staff" else lay.keycard_vault
		if r < 0 or (id == "staff" and lay.staff_door == ""):
			continue
		var card := Node3D.new()
		card.name = "Keycard" + id.capitalize()
		parent.add_child(card)
		card.position = bld.room_center(r) + Vector3(2.0, 0, 2.0)
		var desk := BoxMesh.new()
		desk.size = Vector3(1.4, 0.9, 0.7)
		NightKit.mesh(card, desk, NightKit.paint(Color("5b4a3a"), 0.6), Vector3(0, 0.45, 0))
		var cm := BoxMesh.new()
		cm.size = Vector3(0.09, 0.01, 0.055)
		NightKit.mesh(card, cm, NightKit.glow_mat(Color("6fd3ff") if id == "staff" else Color("ffcf4a"), 2.0), Vector3(0, 0.91, 0))
		out["keycard_" + id] = card
	if lay.disguise >= 0:
		var locker := Node3D.new()
		locker.name = "Locker"
		parent.add_child(locker)
		locker.position = bld.locker_pos()
		var lm := BoxMesh.new()
		lm.size = Vector3(0.9, 2.0, 0.6)
		NightKit.mesh(locker, lm, NightKit.paint(Color("51606b"), 0.4, 0.6), Vector3(0, 1.0, 0))
		out["locker"] = locker
	for c in lay.cameras.size():
		var cam := Node3D.new()
		cam.name = "Camera%d" % c
		parent.add_child(cam)
		cam.position = bld.room_center(lay.cameras[c].room) + Vector3(0, HeistBuilding.WALL_H - 0.4, 0)
		var cb := BoxMesh.new()
		cb.size = Vector3(0.25, 0.2, 0.45)
		NightKit.mesh(cam, cb, NightKit.paint(Color("dcdcdc"), 0.5), Vector3.ZERO)
		var led := SphereMesh.new()
		led.radius = 0.04
		led.height = 0.08
		var lm2 := NightKit.mesh(cam, led, NightKit.glow_mat(Color("ff2b2b"), 3.0), Vector3(0, 0, 0.24))
		lm2.name = "Led"
		out["cam_%d" % c] = cam
	# The getaway car: a dark saloon with its lights on, nose to the street.
	var car := Node3D.new()
	car.name = "GetawayCar"
	parent.add_child(car)
	car.position = bld.getaway_pos() + Vector3(0, 0, 3.0)
	var hull := BoxMesh.new()
	hull.size = Vector3(1.9, 0.8, 4.6)
	NightKit.mesh(car, hull, NightKit.paint(Color("1d2228"), 0.25, 0.6), Vector3(0, 0.6, 0))
	var cabin := BoxMesh.new()
	cabin.size = Vector3(1.7, 0.6, 2.4)
	NightKit.mesh(car, cabin, NightKit.paint(Color("0c0f12"), 0.1, 0.2), Vector3(0, 1.3, -0.2))
	var lamp := BoxMesh.new()
	lamp.size = Vector3(0.35, 0.12, 0.05)
	for x in [-0.65, 0.65]:
		NightKit.mesh(car, lamp, NightKit.glow_mat(Color("fff2d0"), 3.0), Vector3(x, 0.75, 2.31))
		NightKit.mesh(car, lamp, NightKit.glow_mat(Color("ff2020"), 2.0), Vector3(x, 0.75, -2.31))
	out["car"] = car
	return out


## Taken keycards vanish from their desks; a camera's red light is on while it is watching.
static func show_props(found: Dictionary, keys: Dictionary, lit: Array) -> void:
	for id in ["staff", "vault"]:
		if found.has("keycard_" + id) and keys.get(id, false):
			(found["keycard_" + id] as Node3D).get_child(1).visible = false
	for c in lit.size():
		if found.has("cam_%d" % c):
			(found["cam_%d" % c] as Node3D).get_node("Led").visible = lit[c] == true


## Which cameras are watching right now (not looped, and on in their cycle).
func cams_lit() -> Array:
	var out := []
	for c in layout.cameras.size():
		out.append(not rules.cams_off and layout.camera_on(c, rules.step()))
	return out


func _physics_process(dt: float) -> void:
	if rules == null:
		return
	show_props(props, rules.keys, cams_lit())
	if hack_bots and rules.running:
		_bots_hack(dt)


## Whether bot b should hack door `id` rather than force it: no card for it, nobody else on the panel (a mate waits).
func _may_hack(b: PlayerBody, id: String) -> bool:
	if (id == "vault" and rules.keys.vault) or (id == "staff" and rules.keys.staff):
		return false
	var other: PlayerBody = rules.hacker_at.get(id)
	return other == null or other == b or not other.is_alive() or other.is_downed()


## Bot crew at a panel plug in and play it with a BotHacker (one move at a time, through the rules like a phone).
func _bots_hack(dt: float) -> void:
	for b in crew:
		if not brain_of.has(b) or not b.is_alive():
			continue
		if rules.hacking(b) == "":
			var t := rules.hack_target(b)
			if t.is_empty() or t.has("need_rank") or not _may_hack(b, t.id) or rules.start_hack(b) == "":
				continue
		var id := rules.hacking(b)
		if id == "" or not rules.hacks.has(id):
			continue
		if not _bot_hackers.has(b):
			_bot_hackers[b] = BotHacker.new(match_seed + crew.find(b), 0.7)
		var m: Dictionary = (_bot_hackers[b] as BotHacker).step(rules.hacks[id], dt)
		if not m.is_empty():
			rules.hack_move(b, m)


func _show_alarm() -> void:
	if not with_environment:
		return
	for r in layout.rooms.size():
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.1, 0.08)
		l.light_energy = 1.2
		l.omni_range = 9.0
		add_child(l)
		l.position = building.room_center(r) + Vector3(0, HeistBuilding.WALL_H - 0.6, 0)
