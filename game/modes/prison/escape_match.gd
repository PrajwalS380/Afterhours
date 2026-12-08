class_name EscapeMatch
extends Node3D
## A breakout from Kalapur Central, without UI (DR-063 part 1, D-1119). Lights-out; you in your cell, the block
## asleep, guards on their night rounds. You follow one ROUTE (the drain tunnel, the laundry truck, the infirmary,
## the roof) step by step, while the crew outside runs one APPROACH (a fake ambulance, a blackout, a truck through the
## yard fence, a bribed guard). Seeded twists change the night (an early shift change, a lockdown drill, a dog unit).
## Guards (P7) walk real rounds and really look: a sight cone, a range (halved in a blackout), walls in the way. Out of
## your cell in a guard's sight long enough and the alarm goes: that guard runs you down, the prison LOCKS DOWN (the
## corridor doors seal, two more guards come in, everyone spots faster). Reach the street = free; a guard's hand on
## your shoulder, or the morning count after 12 minutes = caught (+10 minutes, DR-062's cap applies on the server).
## Everyone moves through PlayerBody.apply_command (T-19).

signal announced(text: String, kind: String)            ## "info", "good", "bad", "alarm"
signal ended(result: String, how: String)               ## result "free" | "caught"; how = the route / approach / reason

const PlayerScene := preload("res://game/actors/player.tscn")
const C := preload("res://game/modes/prison/prison_config.gd")
const E := preload("res://game/modes/prison/escape_config.gd")
const JUMPSUIT := {"jacket": Color("b8622c"), "trousers": Color("a8592a")}
const UNIFORM := {"jacket": Color("2b3a52"), "trousers": Color("1b2029")}
const MY_CELL := Rect2(-9.9, -8.0, 2.1, 2.6)
const ROUNDS := [   # night rounds, through the doors
	[Vector3(-0.4, 0, -6.8), Vector3(-0.4, 0, -3.4), Vector3(-3.0, 0, -4.2), Vector3(-10.8, 0, -4.4), Vector3(-3.0, 0, -4.2), Vector3(-0.4, 0, -3.4)],
	[Vector3(0.5, 0, 6.8), Vector3(0.5, 0, 3.4), Vector3(3.0, 0, 3.4), Vector3(9.5, 0, 2.0), Vector3(3.0, 0, 3.4), Vector3(0.5, 0, 3.4),
		Vector3(0.5, 0, -3.4), Vector3(3.0, 0, -3.4), Vector3(10.0, 0, -3.0), Vector3(3.0, 0, -3.4), Vector3(0.5, 0, -3.4)],
	[Vector3(0, 0, 10.0), Vector3(-10.4, 0, 12.0), Vector3(-10.4, 0, 23.5), Vector3(10.0, 0, 23.5), Vector3(10.0, 0, 12.0)],
]
const DOG_ROUND := [Vector3(0, 0, 9.5), Vector3(0, 0, 6.5), Vector3(-3.0, 0, 3.4), Vector3(-10.0, 0, 4.5), Vector3(-3.0, 0, 3.4),
	Vector3(0, 0, 0.0), Vector3(0, 0, -5.0), Vector3(0, 0, 0.0), Vector3(0, 0, 9.5), Vector3(-6.0, 0, 18.0)]

var with_environment := true
var venue: PrisonVenue
var player: PlayerBody
var guards: Array[PlayerBody] = []
var inmates: Array[PlayerBody] = []
var route := "tunnel"
var approach := "blackout"
var bribe_type := "new_hire"
var twists: Array[String] = []
var open_routes: Array[String] = []      ## AC1: the World's seed decides which routes are open (practice: all)
var t := 0.0
var step := 0                            ## index into the route's steps
var items: Array[String] = []
var hold := 0.0                          ## s USE has been held at the current step's spot
var spotted := 0.0
var lockdown := false
var drill_left := 0.0
var blackout := false
var hidden := false                      ## in a laundry cart
var sick_t := -1.0                       ## s since faking a fever (the guard comes after SICK_ESCORT_S)
var in_infirmary_t := -1.0
var result := ""
var stats := {"seen": 0, "alarms": 0, "steps": 0}
var _g := {}                             ## guard → {"path", "i", "wait", "mode", "last", "lost", "range", "bribed", "name"}
var _shift_at := -1.0
var _drill_at := -1.0
var _breached := false
var _ambulance_said := false
var _gates: Array[StaticBody3D] = []
var _tick := 0
var rng := RandomNumberGenerator.new()


func setup(seed_value: int, route_id: String, approach_id: String, bribe := "new_hire", routes_open: Array = [], avatar := "") -> void:
	rng.seed = seed_value
	route = route_id if E.ROUTES.has(route_id) else "tunnel"
	approach = approach_id if E.APPROACHES.has(approach_id) else "blackout"
	bribe_type = bribe if E.BRIBE_TYPES.has(bribe) else "new_hire"
	open_routes.assign(routes_open if not routes_open.is_empty() else E.ROUTES.keys())
	venue = PrisonVenue.new()
	venue.night = true
	venue.escape = true
	add_child(venue)
	venue.build(with_environment)
	player = _body(UiKit.t("You"), JUMPSUIT, E.SPOTS.bunk + Vector3(0, 0.05, 0.3), avatar)
	player.is_bot = false
	for i in ROUNDS.size():
		_guard(UiKit.t("Guard"), ROUNDS[i], E.SIGHT_RANGE)
	for i in [0, 2, 3, 4]:   # the block asleep: other inmates in their cells
		inmates.append(_body(PrisonMatch.INMATES[(i + seed_value) % PrisonMatch.INMATES.size()], JUMPSUIT, PrisonVenue.cell_center(i) + Vector3(0, 0, -0.8)))
	# Twists: one or two, from the seed.
	var pool := E.TWISTS.duplicate()
	for k in 1 + rng.randi() % 2:
		var tw: String = pool.pop_at(rng.randi() % pool.size())
		twists.append(tw)
	if twists.has("shift_change"):
		_shift_at = rng.randf_range(E.SHIFT_AT.x, E.SHIFT_AT.y)
	if twists.has("lockdown_drill"):
		_drill_at = rng.randf_range(E.DRILL_AT.x, E.DRILL_AT.y)
	if twists.has("dog_unit"):
		_guard(UiKit.t("Dog handler"), DOG_ROUND, E.SIGHT_RANGE_DOG)
	if approach == "bribe":
		_g[guards[1]].bribed = true
	announced.emit(UiKit.t("Lights out. %s tonight; the crew: %s.") % [UiKit.t(E.ROUTES[route].name), UiKit.t(E.APPROACHES[approach].name)], "info")


func _body(fname: String, look: Dictionary, at: Vector3, avatar := "") -> PlayerBody:
	var b: PlayerBody = PlayerScene.instantiate()
	b.display_name = fname
	b.team = 400 if look == UNIFORM else 500
	b.outfit = look
	add_child(b)
	if avatar == "" and fname != UiKit.t("You"):
		avatar = AvatarRecipe.random(rng).to_code()
	if avatar != "":
		b.set_avatar(avatar)
	b.melee = MeleeState.new(b)
	b.fists_up = false
	b.set_visor_color((look.jacket as Color).darkened(0.35))
	b.global_position = at + Vector3(0, 0.05, 0)
	b.reset_physics_interpolation()
	b.is_bot = true
	return b


func _guard(fname: String, path: Array, sight: float) -> PlayerBody:
	var g := _body(fname, UNIFORM, path[0])
	guards.append(g)
	_g[g] = {"path": path, "i": 1, "wait": rng.randf_range(0.0, 2.0), "mode": "patrol", "last": Vector3.ZERO, "lost": 0.0,
		"range": sight, "bribed": false, "name": fname}
	return g


# ---------------------------------------------------------------- the night

func _physics_process(dt: float) -> void:
	if player == null or result != "":
		return
	_tick += 1
	t += dt
	_approach(dt)
	_twists(dt)
	var seen_by: PlayerBody = null
	for g in guards:
		_guard_think(g, dt)
		if seen_by == null and sees(g):
			seen_by = g
	for b in inmates:
		b.apply_command(_cmd(b), dt)
	_spotting(seen_by, dt)
	_route_tick(dt)
	if result == "" and is_free(player.global_position):
		_free(route if not _breached or not _in_breach(player.global_position) else "breach")
	if result == "" and t >= E.MATCH_S:
		_caught(UiKit.t("The morning count finds your bunk empty. The search doesn't take long."), "morning")


func _cmd(b: PlayerBody) -> InputCommand:
	var cmd := InputCommand.new()
	cmd.tick = _tick
	cmd.yaw = b.rotation.y
	return cmd


## Can guard `g` see me right now? Cone, range (halved in a blackout), walls in the way, my cell and the cart hide me.
func sees(g: PlayerBody) -> bool:
	var s: Dictionary = _g[g]
	if hidden or in_my_cell(player.global_position) or player.global_position.y < -1.0:
		return false
	if s.bribed and _bribe_holds():
		return false
	var to := player.global_position - g.global_position
	var reach: float = s.range * (0.5 if blackout else 1.0) * (1.25 if lockdown else 1.0)
	if to.length() > reach or absf(to.y) > 2.5:
		return false
	var fwd := -g.global_transform.basis.z
	fwd.y = 0.0
	var flat := Vector3(to.x, 0, to.z)
	if flat.length() > 0.6 and rad_to_deg(fwd.angle_to(flat)) > E.SIGHT_HALF_ANGLE:
		return false
	return _clear_line(g.global_position + Vector3(0, 1.6, 0), player.global_position + Vector3(0, 1.2, 0))


func _clear_line(a: Vector3, b: Vector3) -> bool:
	var space := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(a, b)
	var ex: Array[RID] = [player.get_rid()]
	for g in guards:
		ex.append(g.get_rid())
	for i in inmates:
		ex.append(i.get_rid())
	for n in 4:   # hitboxes and other parts that belong to people never block sight
		q.exclude = ex
		var hit := space.intersect_ray(q)
		if hit.is_empty():
			return true
		var c: Node = hit.collider
		if not _on_a_person(c):
			return false
		ex.append((c as CollisionObject3D).get_rid())
	return true


func _on_a_person(n: Node) -> bool:
	while n != null and n != self:
		if n is PlayerBody:
			return true
		n = n.get_parent()
	return false


func _bribe_holds() -> bool:
	return not lockdown   # both types look away only while the prison is calm (an old hand then reports you)


static func in_my_cell(p: Vector3) -> bool:
	return MY_CELL.has_point(Vector2(p.x, p.z))


## Outside the compound at street level: free.
static func is_free(p: Vector3) -> bool:
	if p.y < -1.0 or p.y > 2.0:
		return false
	var inside_block := p.x > -12.6 and p.x < 12.6 and p.z > -8.6 and p.z < 8.4
	var inside_annex := p.x >= 12.0 and p.x < 16.3 and p.z > 2.6 and p.z < 8.4
	var inside_yard := p.x > -12.3 and p.x < 12.3 and p.z >= 8.0 and p.z < 26.4
	var solitary := p.distance_to(PrisonVenue.SOLITARY) < 2.0
	return not (inside_block or inside_annex or inside_yard or solitary)


func _in_breach(p: Vector3) -> bool:
	return p.x < -11.0 and p.z > E.BREACH_Z.x - 1.0 and p.z < E.BREACH_Z.y + 1.0


func _spotting(by: PlayerBody, dt: float) -> void:
	var need := E.SPOT_S * (E.LOCKDOWN_SPOT if lockdown else 1.0)
	if by == null:
		spotted = maxf(0.0, spotted - dt * E.SPOT_FADE)
		return
	if spotted == 0.0:
		stats.seen += 1
	spotted = minf(need, spotted + dt * (1.5 if hold > 0.0 else 1.0))
	if spotted >= need and _g[by].mode != "chase":
		_alarm(by)


func _alarm(by: PlayerBody) -> void:
	stats.alarms += 1
	_g[by].mode = "chase"
	_g[by].last = player.global_position
	_g[by].lost = 0.0
	announced.emit(UiKit.t("\"Hey! Stop right there!\" The alarm bell starts."), "alarm")
	_lockdown(UiKit.t("Lockdown: the doors seal and more guards come in."))


func _lockdown(text: String) -> void:
	if lockdown:
		return
	lockdown = true
	_seal(true)
	announced.emit(text, "alarm")
	for k in E.REINFORCEMENTS:
		var g := _guard(UiKit.t("Guard"), [Vector3(-1.0 + k * 2.0, 0, 9.0), Vector3(-1.0 + k * 2.0, 0, 0.0)], E.SIGHT_RANGE)
		_g[g].mode = "search"
		_g[g].last = player.global_position
		_g[g].lost = 0.0
	for g in guards:   # an old hand who took the money reports it now (AC7: the rule shown before paying)
		if _g[g].bribed and bribe_type == "old_hand":
			_g[g].mode = "chase"
			_g[g].last = player.global_position


## The corridor's four doors and the yard door shut (lockdown and the drill).
func _seal(on: bool) -> void:
	for gt in _gates:
		if is_instance_valid(gt):
			gt.queue_free()
	_gates.clear()
	if not on:
		return
	for p in [[Vector3(-1.5, 1.3, -3.4), Vector3(0.25, 2.6, 1.6)], [Vector3(-1.5, 1.3, 3.4), Vector3(0.25, 2.6, 1.6)],
			[Vector3(1.5, 1.3, -3.4), Vector3(0.25, 2.6, 1.6)], [Vector3(1.5, 1.3, 3.4), Vector3(0.25, 2.6, 1.6)],
			[Vector3(0, 1.3, 8.0), Vector3(3.0, 2.6, 0.25)]]:
		var body := StaticBody3D.new()
		body.name = "LockGate"
		var cs := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = p[1]
		cs.shape = box
		body.add_child(cs)
		body.position = p[0]
		if with_environment and DisplayServer.get_name() != "headless":
			var bm := BoxMesh.new()
			bm.size = p[1] * Vector3(1, 1, 1)
			NightKit.mesh(body, bm, NightKit.paint(Color("2e3238"), 0.7, 0.45), Vector3.ZERO)
		venue.add_child(body)
		_gates.append(body)


# ---------------------------------------------------------------- guards (P7)

func _guard_think(g: PlayerBody, dt: float) -> void:
	var s: Dictionary = _g[g]
	var cmd := _cmd(g)
	match str(s.mode):
		"chase":
			var to := player.global_position - g.global_position
			to.y = 0.0
			if sees(g) or to.length() < 3.0:
				s.last = player.global_position
				s.lost = 0.0
			else:
				s.lost += dt
				if s.lost >= E.LOSE_S:
					s.mode = "search"
					s.lost = 0.0
			var target: Vector3 = s.last
			_steer(g, cmd, target, dt, E.CHASE_SPEED, true)
			if to.length() <= E.CATCH_R and not hidden and player.global_position.y > -1.0:
				_caught(UiKit.t("A hand on your shoulder. \"Back to your cell.\""), "grabbed")
		"search":
			s.lost += dt
			_steer(g, cmd, s.last, dt, 0.6, false)
			if sees(g):
				s.mode = "chase"
				s.lost = 0.0
			elif s.lost >= E.SEARCH_S:
				s.mode = "patrol"
		"shift":
			s.wait -= dt
			if s.wait <= 0.0:
				s.mode = "patrol"
		_:
			if s.wait > 0.0:
				s.wait -= dt
				cmd.yaw = g.rotation.y + sin(t * 0.8 + float(g.get_instance_id() % 7)) * 0.02   # looking about
			else:
				var target: Vector3 = s.path[s.i]
				if _flat(target - g.global_position) < 0.45:
					s.i = (s.i + 1) % (s.path as Array).size()
					s.wait = rng.randf_range(2.0, 5.0)   # a real pause at each point: a doorway, a cell window
				else:
					_steer(g, cmd, target, dt, 0.42, false)
	g.apply_command(cmd, dt)


func _steer(g: PlayerBody, cmd: InputCommand, target: Vector3, dt: float, speed: float, run: bool) -> void:
	var to := target - g.global_position
	to.y = 0.0
	if to.length() < 0.3:
		return
	cmd.yaw = rotate_toward(g.rotation.y, atan2(-to.x, -to.z), (7.0 if run else 3.5) * dt)
	cmd.move = Vector2(0, speed)
	if run:
		cmd.buttons |= InputCommand.Flag.SPRINT


static func _flat(v: Vector3) -> float:
	return Vector2(v.x, v.z).length()


# ---------------------------------------------------------------- approaches and twists

func _approach(_dt: float) -> void:
	match approach:
		"blackout":
			var on := t >= E.BLACKOUT_AT and t < E.BLACKOUT_AT + E.BLACKOUT_S
			if on != blackout:
				blackout = on
				venue.set_blackout(on)
				announced.emit(UiKit.t("The power dies. The whole district goes dark.") if on else UiKit.t("The lights come back on."), "info" if not on else "good")
		"breach":
			if not _breached and t >= E.BREACH_AT:
				_breached = true
				venue.open_part("breach")
				announced.emit(UiKit.t("A truck smashes through the yard fence on the west side!"), "good")
				_lockdown(UiKit.t("Lockdown: the doors seal and more guards come in."))
		"ambulance":
			if venue.ambulance:
				venue.ambulance.visible = t >= E.AMBULANCE_AT and t < E.AMBULANCE_AT + E.AMBULANCE_WAIT
			if not _ambulance_said and t >= E.AMBULANCE_AT:
				_ambulance_said = true
				announced.emit(UiKit.t("An ambulance pulls up at the gate. It will wait two minutes."), "good")


func _twists(dt: float) -> void:
	if _shift_at > 0.0 and t >= _shift_at:
		_shift_at = -1.0
		announced.emit(UiKit.t("Early shift change: the guards swap rounds."), "info")
		var paths: Array = []
		for g in guards.slice(0, ROUNDS.size()):
			paths.append(_g[g].path)
		for k in mini(ROUNDS.size(), guards.size()):
			var g := guards[k]
			if _g[g].mode == "patrol":
				_g[g].path = paths[(k + 1) % paths.size()]
				_g[g].i = 0
				_g[g].mode = "shift"
				_g[g].wait = 6.0
	if _drill_at > 0.0 and t >= _drill_at:
		_drill_at = -1.0
		if not lockdown:
			drill_left = E.DRILL_S
			_seal(true)
			announced.emit(UiKit.t("Lockdown drill: the doors stay shut for a minute."), "info")
	if drill_left > 0.0:
		drill_left -= dt
		if drill_left <= 0.0 and not lockdown:
			_seal(false)
			announced.emit(UiKit.t("The drill is over; the doors open again."), "info")


# ---------------------------------------------------------------- the route

func steps() -> Array:
	return E.ROUTES[route].steps


func current() -> Dictionary:
	return steps()[step] if step < steps().size() else {}


## How far I am from the current step's spot ("" spot = nothing to walk to).
func at_spot() -> bool:
	var st := current()
	if st.is_empty() or str(st.spot) == "":
		return false
	return player.global_position.distance_to(E.SPOTS[st.spot]) <= E.SPOT_R


## What USE does now ("" = nothing here).
func use_label() -> String:
	var st := current()
	if st.is_empty() or not at_spot() or float(st.hold) <= 0.0:
		return ""
	if st.has("needs") and not items.has(str(st.needs)):
		return ""
	return UiKit.t("HOLD")


## Holding USE at the step's spot (call every physics tick while held).
func use_held(dt: float) -> void:
	var st := current()
	if use_label() == "":
		hold = 0.0
		return
	hold += dt
	if hold >= float(st.hold):
		hold = 0.0
		_done(str(st.id))


func use_released() -> void:
	hold = 0.0


func _done(id: String) -> void:
	stats.steps += 1
	step += 1
	match id:
		"shim", "key", "sheet":
			items.append(id)
			announced.emit(UiKit.t("Got it. Keep it out of sight."), "good")
		"grate":
			announced.emit(UiKit.t("The grate comes up. You drop into the dark and the smell."), "good")
			_put(E.TUNNEL_IN)
		"hide":
			hidden = true
			player.visible = false
			announced.emit(UiKit.t("Under the sheets. Stay still until the truck leaves."), "good")
		"sick":
			sick_t = 0.0
			announced.emit(UiKit.t("You bang on the bars and groan. Someone is coming."), "info")
		"hatch":
			venue.open_part("hatch")
			announced.emit(UiKit.t("The hatch swings up. Climb."), "good")
		"bars":
			venue.open_part("bars")
			_put(E.INFIRMARY_OUT)
		"rope":
			announced.emit(UiKit.t("Down the knotted sheet, hand over hand, into the street."), "good")
			_put(E.ROOF_DOWN)


func _route_tick(dt: float) -> void:
	var st := current()
	# The drain: reaching its end is the step.
	if str(st.get("id", "")) == "crawl" and player.global_position.distance_to(E.SPOTS.tunnel_end) <= E.SPOT_R + 0.5:
		step += 1
		_put(E.TUNNEL_OUT)
	# The laundry cart: moving gets you out of it; the truck leaves on its schedule.
	if hidden:
		if player.global_position.distance_to(E.SPOTS.laundry) > E.SPOT_R + 0.6:
			hidden = false
			player.visible = true
			step = 0
		elif _truck_leaves(dt):
			if lockdown:
				hidden = false
				player.visible = true
				_caught(UiKit.t("The guards tip out every laundry cart before the truck may go."), "searched")
			else:
				hidden = false
				player.visible = true
				step += 1
				_put(E.GATE_OUT)
	# The fever: a guard comes and walks you to the infirmary.
	if sick_t >= 0.0:
		sick_t += dt
		if lockdown:
			sick_t = -1.0
			announced.emit(UiKit.t("In a lockdown nobody comes for a fever."), "bad")
		elif sick_t >= E.SICK_ESCORT_S:
			sick_t = -1.0
			in_infirmary_t = 0.0
			announced.emit(UiKit.t("A guard walks you to the infirmary and locks the door."), "info")
			_put(E.INFIRMARY_IN)
	if in_infirmary_t >= 0.0:
		in_infirmary_t += dt
		var amb_here := approach == "ambulance" and t >= E.AMBULANCE_AT and t < E.AMBULANCE_AT + E.AMBULANCE_WAIT
		if amb_here and in_infirmary_t >= E.AMBULANCE_WHEEL_S and not lockdown:
			announced.emit(UiKit.t("\"Medics.\" Two of your crew in white coats wheel you out to the ambulance."), "good")
			in_infirmary_t = -1.0
			_put(E.GATE_OUT)


func next_truck() -> float:
	if t < E.TRUCK_FIRST:
		return E.TRUCK_FIRST
	return E.TRUCK_FIRST + ceil((t - E.TRUCK_FIRST) / E.TRUCK_EVERY) * E.TRUCK_EVERY


func _truck_leaves(dt: float) -> bool:
	var prev := t - dt
	var at := E.TRUCK_FIRST
	while at <= t:
		if prev < at:
			return true
		at += E.TRUCK_EVERY
	return false


func _put(at: Vector3) -> void:
	player.global_position = at
	player.velocity = Vector3.ZERO
	player.reset_physics_interpolation()


# ---------------------------------------------------------------- the end

func _free(how: String) -> void:
	result = "free"
	announced.emit(UiKit.t("You're out. Sirens start somewhere behind you."), "good")
	ended.emit("free", how)


func _caught(text: String, how: String) -> void:
	if result != "":
		return
	result = "caught"
	announced.emit(text, "bad")
	ended.emit("caught", how)


## The 12-minute clock (for the HUD).
func time_left() -> float:
	return maxf(0.0, E.MATCH_S - t)
