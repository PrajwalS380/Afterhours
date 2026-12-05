class_name PrisonMatch
extends Node3D
## A stay in Kalapur Central without UI (DR-061 part 1, D-1117): the building, me in a jumpsuit, other inmates going
## about their day, guards on their rounds, Bhola behind the mess counter, and a yard challenger waiting in the
## painted ring. PrisonDay keeps the rules; this node moves the people and turns places into actions.
##   - Fists only (AC4): nobody carries a weapon; a knockout gets up after a few seconds.
##   - Only fights in the yard ring count. Swinging at anyone anywhere else (an inmate, a guard) gets you put in
##     solitary by the guards and adds minutes, like contraband does.
##   - Guards search someone near them now and then; contraband they find is taken (AC6).
## NPCs move only through PlayerBody.apply_command (T-19): they're given InputCommands like any player.

signal announced(text: String, kind: String)
signal walked_out()                           ## time served: out through the gate (AC9)
signal bout_started(opponent: PlayerBody)
signal bout_ended(won: bool)

const PlayerScene := preload("res://game/actors/player.tscn")
const C := preload("res://game/modes/prison/prison_config.gd")
const JUMPSUIT := {"jacket": Color("b8622c"), "trousers": Color("a8592a")}   # Kalapur Central orange, faded
const UNIFORM := {"jacket": Color("2b3a52"), "trousers": Color("1b2029")}
const INMATES := ["Sunny Dhar", "Pappu", "Kalia", "Old Mehta", "Bablu", "Rocky Fernandes", "Chhotu", "Iqbal", "Neelu", "Tiger Rao"]
const CHALLENGERS := ["Kalia", "Rocky Fernandes", "Tiger Rao", "Bablu"]

var with_environment := true
var venue: PrisonVenue
var day := PrisonDay.new()
var player: PlayerBody
var bodies: Array[PlayerBody] = []
var guards: Array[PlayerBody] = []
var inmates: Array[PlayerBody] = []
var fixer: PlayerBody
var challenger: PlayerBody
var challenger_brain: FightBrain
var bout := false
var _challenger_i := 0
var _challenger_rest := 0.0                   ## s before the next challenger steps into the ring
var _ko_t := -1.0                             ## s since a knockout ended the bout
var _won := false
var _routes := {}                             ## body → {"path": [Vector3], "i": int, "wait": float}
var _search_in := 0.0
var _tick := 0
var _out := false
var rng := RandomNumberGenerator.new()


func setup(seed_value: int, minutes := C.PRACTICE_MINUTES, left_s := -1.0, practice := true, avatar := "") -> void:
	rng.seed = seed_value
	venue = PrisonVenue.new()
	add_child(venue)
	venue.build(with_environment)
	day.setup(seed_value, minutes, left_s, practice)
	day.said.connect(func(text: String, kind: String) -> void: announced.emit(text, kind))
	player = _body(UiKit.t("You"), JUMPSUIT, PrisonVenue.station("bunk") + Vector3(0, 0.05, 0.4), avatar)
	player.melee.landed.connect(_on_player_landed)
	# Guards on three rounds: the cell block and mess, the corridor and front rooms, the yard.
	var rounds := [   # through the doors (x ±1.5 at z ≈ ±3.4)
		[Vector3(-0.6, 0, -6.5), Vector3(0, 0, -3.4), Vector3(-3.0, 0, -3.4), Vector3(-10.5, 0, -4.0), Vector3(-3.0, 0, -3.4),
			Vector3(0, 0, -3.4), Vector3(3.0, 0, -3.4), Vector3(10.0, 0, -2.6), Vector3(3.0, 0, -3.4), Vector3(0, 0, -3.4)],
		[Vector3(0.6, 0, -2.0), Vector3(0.6, 0, 3.4), Vector3(-3.0, 0, 3.4), Vector3(-4.0, 0, 4.5), Vector3(-10.5, 0, 4.5),
			Vector3(-4.0, 0, 4.5), Vector3(-3.0, 0, 3.4), Vector3(0.6, 0, 3.4), Vector3(3.0, 0, 3.4), Vector3(9.0, 0, 2.0),
			Vector3(3.0, 0, 3.4), Vector3(0.6, 0, 3.4)],
		[Vector3(-10.5, 0, 10.0), Vector3(-10.5, 0, 23.0), Vector3(6.0, 0, 23.0), Vector3(10.0, 0, 14.0), Vector3(2.0, 0, 10.0)],
	]
	for i in rounds.size():
		var g := _body(UiKit.t("Guard"), UNIFORM, rounds[i][0], "", 2)
		guards.append(g)
		_routes[g] = {"path": rounds[i], "i": 1, "wait": 0.0}
	fixer = _body("Bhola", JUMPSUIT, Vector3(6.5, 0.05, -7.6))
	_face(fixer, Vector3(6.5, 0, -5.0))
	# Inmates at their places: pull-ups, a lap of the yard, the benches, the shelves, the cells.
	var spots := [
		[Vector3(-8.6, 0, 12.6)], [Vector3(-7.0, 0, 12.8)],
		[Vector3(-4.0, 0, 11.0), Vector3(-4.0, 0, 22.0), Vector3(4.0, 0, 22.0), Vector3(4.0, 0, 11.0)],
		[Vector3(4.0, 0, 21.0), Vector3(-4.5, 0, 21.0), Vector3(-4.5, 0, 12.0), Vector3(4.0, 0, 12.0)],
		[Vector3(-9.5, 0, 3.9)], [Vector3(-9.5, 0, 5.1)], [Vector3(10.5, 0, 5.5)], [Vector3(2.0, 0, -2.9)],
		[Vector3(-4.6, 0, -6.6)], [Vector3(-3.0, 0, -4.4)],
	]
	for i in spots.size():
		var name_i := (i + seed_value) % INMATES.size()
		var b := _body(INMATES[name_i], JUMPSUIT, spots[i][0], "", 1)
		inmates.append(b)
		if spots[i].size() > 1:
			_routes[b] = {"path": spots[i], "i": 1, "wait": rng.randf_range(0.0, 3.0)}
		else:
			_face(b, Vector3.ZERO if spots[i][0].z < 8.0 else C.STATIONS.yard)
	_new_challenger()
	_search_in = rng.randf_range(C.SEARCH_EVERY_S.x, C.SEARCH_EVERY_S.y)


func _body(fname: String, look: Dictionary, at: Vector3, avatar := "", team := 0) -> PlayerBody:
	var b: PlayerBody = PlayerScene.instantiate()
	b.display_name = fname
	b.team = 200 + bodies.size() if team == 1 or team == 0 else 300   # every inmate on their own side (fists can land); guards together
	b.shooter_id = bodies.size() + 1
	b.outfit = look
	if avatar == "" and fname != UiKit.t("You"):
		avatar = AvatarRecipe.random(rng).to_code()
	add_child(b)
	if avatar != "":
		b.set_avatar(avatar)
	b.melee = MeleeState.new(b)
	b.fists_up = false
	if look.get("jacket") is Color:
		b.set_visor_color((look.jacket as Color).darkened(0.35))
	b.melee.knocked_out.connect(func(_by: PlayerBody) -> void: _on_ko(b))
	b.global_position = at + Vector3(0, 0.05, 0)
	b.reset_physics_interpolation()
	if b != player and fname != UiKit.t("You"):
		b.is_bot = true
	bodies.append(b)
	return b


func _face(b: PlayerBody, p: Vector3) -> void:
	var to := p - b.global_position
	b.rotation.y = atan2(-to.x, -to.z)


func _new_challenger() -> void:
	var fname: String = CHALLENGERS[_challenger_i % CHALLENGERS.size()]
	_challenger_i += 1
	var skill := clampf(0.3 + 0.12 * (_challenger_i - 1), 0.3, 0.85)   # each one a little sharper
	if challenger == null:
		challenger = _body(fname, JUMPSUIT, C.STATIONS.yard + Vector3(0, 0, 2.2), "", 1)
		challenger_brain = FightBrain.new()
		add_child(challenger_brain)
		challenger_brain.setup(challenger, 4049 + rng.randi() % 1000, skill)
	else:
		challenger.display_name = fname
		challenger_brain.skill = skill
		challenger.global_position = C.STATIONS.yard + Vector3(0, 0.05, 2.2)
		challenger.reset_physics_interpolation()
	challenger.vitals.health = Vitals.MAX_HEALTH
	challenger.melee.reset()
	challenger_brain.drive = false
	challenger_brain.opponent = null
	challenger_brain.ring_center = C.STATIONS.yard
	challenger_brain.ring_radius = C.YARD_RING_R - 0.4


func _physics_process(dt: float) -> void:
	if day == null or player == null:
		return
	_tick += 1
	day.tick(dt)
	for b in _routes:
		_walk(b, dt)
	for b in bodies:
		if b != player and not _routes.has(b) and b != challenger:
			b.apply_command(_idle_cmd(b), dt)
	_yard(dt)
	_searches(dt)
	if day.in_solitary() and not _in_solitary_room():
		_put(player, PrisonVenue.SOLITARY)
	elif not day.in_solitary() and _in_solitary_room():
		_put(player, Vector3(0, 0.05, -2.0))


func _idle_cmd(b: PlayerBody) -> InputCommand:
	var cmd := InputCommand.new()
	cmd.tick = _tick
	cmd.yaw = b.rotation.y
	return cmd


## A guard or inmate walking its round: straight lines between the points, a pause at each.
func _walk(b: PlayerBody, dt: float) -> void:
	var r: Dictionary = _routes[b]
	var cmd := _idle_cmd(b)
	if r.wait > 0.0 or (b in guards and _searching == b):
		r.wait -= dt
		b.apply_command(cmd, dt)
		return
	var target: Vector3 = r.path[r.i]
	var to := target - b.global_position
	to.y = 0.0
	if to.length() < 0.45:
		r.i = (r.i + 1) % r.path.size()
		r.wait = rng.randf_range(1.0, 4.0) if b in guards else rng.randf_range(0.5, 2.0)
		b.apply_command(cmd, dt)
		return
	cmd.yaw = rotate_toward(b.rotation.y, atan2(-to.x, -to.z), 4.0 * dt)
	cmd.move = Vector2(0, 0.55 if b in guards else 0.45)
	b.apply_command(cmd, dt)


# ---------------------------------------------------------------- the yard (AC4)

func _yard(dt: float) -> void:
	player.fists_up = bout
	challenger.fists_up = bout
	if bout:
		challenger_brain.drive = true
		if _ko_t >= 0.0:
			_ko_t += dt
			if _ko_t >= C.YARD_KO_RESET_S:
				_end_bout()
		elif not PrisonVenue.in_ring(player.global_position):
			announced.emit(UiKit.t("You walk out of the ring. The fight's off."), "info")
			_end_bout(true)
		return
	challenger.apply_command(_idle_cmd(challenger), dt)
	if _challenger_rest > 0.0:
		_challenger_rest -= dt
		if _challenger_rest <= 0.0:
			_new_challenger()
			announced.emit(UiKit.t("%s steps into the ring and waits for someone.") % challenger.display_name, "info")
		return
	_face(challenger, player.global_position)
	if PrisonVenue.in_ring(player.global_position) and not day.in_solitary() and not player.melee.is_ko():
		bout = true
		_ko_t = -1.0
		player.vitals.health = Vitals.MAX_HEALTH
		player.melee.reset()
		challenger_brain.opponent = player
		bout_started.emit(challenger)
		announced.emit(UiKit.t("%s raises their fists. Fists only; it ends at a knockout.") % challenger.display_name, "bout")


func _on_ko(victim: PlayerBody) -> void:
	if not bout or _ko_t >= 0.0:
		return
	_won = victim == challenger
	_ko_t = 0.0
	challenger_brain.opponent = null
	day.yard_result(_won)
	bout_ended.emit(_won)
	if _won:
		announced.emit(UiKit.t("%s goes down. The yard saw that.") % challenger.display_name, "good")
	else:
		announced.emit(UiKit.t("You're on the tarmac. You'll get up in a moment."), "bad")


func _end_bout(walked := false) -> void:
	bout = false
	_ko_t = -1.0
	challenger_brain.drive = false
	challenger_brain.opponent = null
	for b in [player, challenger]:
		b.melee.reset()
		b.vitals.health = maxf(b.vitals.health, Vitals.MAX_HEALTH * 0.6)
	_challenger_rest = 2.0 if walked else 8.0


## My fists landing: in the yard bout that's the fight; anywhere else the guards drag me to solitary.
func _on_player_landed(target: PlayerBody, _kind: String, _blocked: bool, _dmg: float) -> void:
	if bout and target == challenger:
		return
	day.job = {}
	day.lesson = {}
	day.solitary_left = C.SOLITARY_S
	day.left_s += C.SOLITARY_MINUTES * 60.0
	announced.emit(UiKit.t("Fighting outside the yard: the guards take you to solitary. %d minutes on your time.") % C.SOLITARY_MINUTES, "guard")


# ---------------------------------------------------------------- guards (AC6)

var _searching: PlayerBody = null


func _searches(dt: float) -> void:
	if bout or day.in_solitary():
		return
	_search_in -= dt
	if _search_in > 0.0:
		return
	var near := nearest_guard()
	if near == null or near.global_position.distance_to(player.global_position) > C.SEARCH_RADIUS:
		_search_in = 8.0     # nobody close: a guard will try again soon
		return
	_search_in = rng.randf_range(C.SEARCH_EVERY_S.x, C.SEARCH_EVERY_S.y)
	_searching = near
	_face(near, player.global_position)
	var found := day.search()
	_routes[near].wait = 2.5
	_searching = null
	if not found.is_empty():
		_put(player, PrisonVenue.SOLITARY)


func nearest_guard() -> PlayerBody:
	var best: PlayerBody = null
	var best_d := INF
	for g in guards:
		var d := g.global_position.distance_to(player.global_position)
		if d < best_d:
			best = g
			best_d = d
	return best


func _in_solitary_room() -> bool:
	return player.global_position.distance_to(PrisonVenue.SOLITARY) < 2.0


func _put(b: PlayerBody, at: Vector3) -> void:
	b.global_position = at
	b.velocity = Vector3.ZERO
	b.reset_physics_interpolation()


# ---------------------------------------------------------------- places

## The place I'm standing at: "bunk", "workshop", "library", "mess", "yard", "gate" or "".
func station() -> String:
	if day.in_solitary():
		return ""
	return PrisonVenue.station_at(player.global_position)


## Out through the gate: only when the time is served (AC9).
func walk_out() -> bool:
	if _out or not day.can_leave() or station() != "gate":
		return false
	_out = true
	announced.emit(UiKit.t("The gate buzzes open. The street smells of rain."), "good")
	walked_out.emit()
	return true
