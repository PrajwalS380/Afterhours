class_name ContractRules
extends Node
## Runs one night contract (DR-051, D-1084): the stages of ContractConfig.KINDS[kind], authoritative like JobRules —
## only bodies with `authority` pick things up or count for objectives (AC4); damage is the bodies' own (ShotResolver).
## Objectives: take (hold use at a spot → carry it), deliver (carry it to a spot), reach, escort (the hacker must get
## there alive), defend (keep the hacker alive and working for N s while waves come), photo (aim down sights at the
## deal within range for N s), leave (get far from a spot), tail (stay in a distance band behind a courier; too close
## and they run — catch them by holding use beside them). A carrier who goes down drops what they carry.

signal announced(text: String, kind: String)       ## "stage", "info", "fail"
signal stage_changed(stage_id: String)
signal match_ended(results: Dictionary)

var kind := "delivery"
var stages: Array = []
var player: PlayerBody
var hacker: PlayerBody                             ## escort: the person to protect (a friendly bot)
var courier: PlayerBody                            ## stakeout: the person to tail (doesn't fight)
var hostiles: Array[PlayerBody] = []
## spawn_bot.call(kind: "rival" | "police" | "guard", pos: Vector3) → PlayerBody (set by the match).
var spawn_bot: Callable
var points := ContractConfig.POINTS

var time := 0.0
var running := false
var stage_index := 0
var stage_time := 0.0
var progress := 0.0                                ## take / defend / photo / tail: seconds done
var carrying: PlayerBody                           ## who has the parcel / crate
var dropped_at := Vector3.INF                      ## where it fell (INF = not on the ground)
var spotted := false                               ## tail: the courier noticed you and runs
var courier_leg := 0
var results := {}
var _close_for := 0.0
var _waves_sent := 0


func start(kind_id: String, p: PlayerBody) -> void:
	kind = kind_id if ContractConfig.KINDS.has(kind_id) else "delivery"
	stages = ContractConfig.KINDS[kind].stages
	player = p
	for pos in ContractConfig.RIVAL_POSTS.get(kind, []):
		_spawn("guard" if kind == "recon" else "rival", pos)
	running = true
	_enter(0)


func stage() -> Dictionary:
	return stages[stage_index] if stage_index < stages.size() else {}


func stage_id() -> String:
	return str(stage().get("id", ""))


func _physics_process(dt: float) -> void:
	step(dt)


func step(dt: float) -> void:
	if not running:
		return
	time += dt
	stage_time += dt
	var s := stage()
	match str(s.get("objective", "")):
		"take": _take(s, dt)
		"deliver": _deliver(s)
		"reach": _reach(s)
		"escort": _escort(s)
		"defend": _defend(s, dt)
		"photo": _photo(s, dt)
		"leave": _leave(s)
		"tail": _tail(s, dt)
	if not running:
		return
	if player.is_out() or (player.is_downed() and _all_down()):
		_end(false, "down")
	elif hacker and not hacker.is_alive() and not hacker.is_downed():
		_end(false, "hacker_lost")
	elif time >= ContractConfig.max_seconds(kind):
		_end(false, "time")


# ---------------------------------------------------------------- objectives

func _take(s: Dictionary, dt: float) -> void:
	var at: Vector3 = dropped_at if dropped_at != Vector3.INF else points[s.at]
	if _flat(player.global_position, at) <= ContractConfig.USE_RANGE and player.interact_held and player.is_alive() and _auth(player):
		progress += dt
		if progress >= ContractConfig.TAKE_S:
			_pick_up(player)
			_next()
	else:
		progress = maxf(progress - dt, 0.0)


func _deliver(s: Dictionary) -> void:
	if carrying == null:
		if dropped_at != Vector3.INF and player.is_alive() and _auth(player) and player.interact_held \
				and _flat(player.global_position, dropped_at) <= ContractConfig.USE_RANGE:
			_pick_up(player)
		return
	if carrying.is_downed() or not carrying.is_alive():
		_drop()
		return
	if _flat(carrying.global_position, points[s.at]) <= ContractConfig.REACH_RADIUS:
		carrying.carry_slow = 0.0
		carrying = null
		_next()


func _reach(s: Dictionary) -> void:
	if player.is_alive() and _flat(player.global_position, points[s.at]) <= ContractConfig.REACH_RADIUS:
		_next()


func _escort(s: Dictionary) -> void:
	if hacker == null:
		hacker = spawn_bot.call("hacker", player.global_position + Vector3(2, 0, 0)) if spawn_bot.is_valid() else null
	if hacker and hacker.is_alive() and not hacker.is_downed() and _flat(hacker.global_position, points[s.at]) <= ContractConfig.REACH_RADIUS:
		_next()


func _defend(s: Dictionary, dt: float) -> void:
	var waves := int(s.get("waves", 2))
	var every := float(s.seconds) / float(waves + 1)
	if _waves_sent < waves and stage_time >= every * (_waves_sent + 0.5):
		_waves_sent += 1
		announced.emit(UiKit.t("Police incoming!"), "info")
		for i in int(s.get("per_wave", 1)):
			_spawn("police", ContractConfig.POINTS.roof + Vector3(i * 3.0, 0, -10.0) if _waves_sent % 2 == 0 \
				else ContractConfig.POINTS.terminal + Vector3(-20.0 + i * 3.0, 0, -25.0))
	# The hacker works while standing at the terminal and not down.
	if hacker and hacker.is_alive() and not hacker.is_downed() and _flat(hacker.global_position, points[s.at]) <= ContractConfig.REACH_RADIUS:
		progress += dt
	if progress >= float(s.seconds):
		_next()


func _photo(s: Dictionary, dt: float) -> void:
	var target: Vector3 = points[s.at]
	var eye := player.global_position + Vector3(0, 1.6, 0)
	var to := target - eye
	var aimed := player.is_alive() and player.is_ads and to.length() <= float(s.range) \
		and player.aim_direction().angle_to(to.normalized()) <= deg_to_rad(8.0)
	if aimed:
		progress += dt
		if progress >= float(s.seconds):
			announced.emit(UiKit.t("Got the shot."), "info")
			_next()


func _leave(s: Dictionary) -> void:
	if player.is_alive() and _flat(player.global_position, points[s.at]) >= float(s.range):
		_next()


func _tail(s: Dictionary, dt: float) -> void:
	if courier == null:
		courier = spawn_bot.call("courier", ContractConfig.COURIER_ROUTE[0]) if spawn_bot.is_valid() else null
		return
	var d := _flat(player.global_position, courier.global_position)
	if not spotted:
		if d >= float(s.near) and d <= float(s.far):
			progress += dt
		_close_for = _close_for + dt if d < float(s.too_close) else 0.0
		if _close_for >= 1.5:
			spotted = true
			announced.emit(UiKit.t("The courier saw you. Catch them!"), "info")
		if progress >= float(s.seconds):
			_next()
			return
	elif d <= ContractConfig.USE_RANGE and player.interact_held and _auth(player):
		announced.emit(UiKit.t("Caught the courier."), "info")
		_next()
		return
	# The courier walks the route (runs once spotted); reaching the end without being tailed or caught = lost them.
	var goal: Vector3 = ContractConfig.COURIER_ROUTE[mini(courier_leg, ContractConfig.COURIER_ROUTE.size() - 1)]
	if _flat(courier.global_position, goal) <= 2.5:
		courier_leg += 1
		if courier_leg >= ContractConfig.COURIER_ROUTE.size():
			_end(false, "courier_lost")


## What the courier bot should do (the match's objective provider asks).
func courier_goal() -> Dictionary:
	var goal: Vector3 = ContractConfig.COURIER_ROUTE[mini(courier_leg, ContractConfig.COURIER_ROUTE.size() - 1)]
	return {"pos": goal, "walk": not spotted, "pace": 1.0 if spotted else 0.45}


# ---------------------------------------------------------------- flow

func _enter(i: int) -> void:
	stage_index = i
	stage_time = 0.0
	progress = 0.0
	_waves_sent = 0
	if i >= stages.size():
		_end(true, "done")
		return
	announced.emit(ContractConfig.title(stages[i]), "stage")
	stage_changed.emit(str(stages[i].id))


func _next() -> void:
	_enter(stage_index + 1)


## The player left and didn't come back (online): the contract fails; nobody else finishes it.
func abandon() -> void:
	_end(false, "left")


func _end(ok: bool, why: String) -> void:
	if not running:
		return
	running = false
	if carrying:
		carrying.carry_slow = 0.0
	results = {"kind": kind, "ok": ok, "reason": why, "seconds": time, "stage": stage_id()}
	if not ok:
		announced.emit(_fail_text(why), "fail")
	match_ended.emit(results)


static func _fail_text(why: String) -> String:
	match why:
		"time": return UiKit.t("Out of time.")
		"hacker_lost": return UiKit.t("The hacker didn't make it.")
		"courier_lost": return UiKit.t("You lost the courier.")
	return UiKit.t("You went down.")


func _pick_up(b: PlayerBody) -> void:
	carrying = b
	dropped_at = Vector3.INF
	b.carry_slow = ContractConfig.ITEM_SLOW


func _drop() -> void:
	dropped_at = carrying.global_position
	carrying.carry_slow = 0.0
	carrying = null
	announced.emit(UiKit.t("You dropped it. Pick it back up."), "info")


func _spawn(k: String, pos: Vector3) -> void:
	if not spawn_bot.is_valid():
		return
	var b: PlayerBody = spawn_bot.call(k, pos)
	if b:
		hostiles.append(b)


func _all_down() -> bool:
	return not (hacker and hacker.is_alive() and not hacker.is_downed())


## Only authority bodies (the server's, or offline ones) complete pick-ups (AC4).
static func _auth(b: PlayerBody) -> bool:
	return b.authority


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()
