class_name BotBrain
extends Node
## Drives one PlayerBody by producing an InputCommand every physics tick — exactly what a human's
## thumbs would produce — so bots follow the same movement, weapon and damage rules (T-19, LC-012).
##
## Behaviour (Step 1.3): patrol → spot an enemy (real line of sight, field of view, hearing range)
## → react after a human-like delay → aim with an error that shrinks but never reaches zero →
## fire in bursts, strafe, aim down sights at range → retreat when badly hurt → search the last
## seen position → revive a downed teammate when it is safe → (partner bots) stay near their leader.
## LAST CALL (Step 1.5): follows the navigation mesh for long trips, loots items it wants, and heads for
## objectives the match gives it (an open extraction it can reach, or out of a sector about to go dark).
## Bots never take part in social features (MM-003): PlayerBody.is_bot = true.

enum Mode { PATROL, ENGAGE, SEARCH, RETREAT, REVIVE, FOLLOW, OBJECTIVE, LOOT }

const VIEW_RANGE := 75.0
const FOV_DEG := 130.0
const HEARING_RANGE := 12.0       ## m: notices enemies this close even behind it
const SENSE_INTERVAL := 0.2       ## s between line-of-sight checks (saves CPU)
const SEARCH_TIME := 5.0
const RETREAT_HEALTH := 35.0

@export_range(0.0, 1.0) var difficulty := 0.5
## Map/mode tuning: how far and wide bots notice enemies, and extra reaction time (night maps).
var view_range := VIEW_RANGE
var fov_deg := FOV_DEG
var reaction_bonus := 0.0
## Teams this bot leaves alone for now (a siege's crews hold a truce until the wall falls, D-1107).
var truce: Array = []
var calm := false                   ## a guard on a quiet patrol: sees nobody, fights nobody (heist, DR-055)
## Heist bots (D-1089): walk to a path corner instead of stopping short of it, cut a corner only when the next one is in
## view (door jambs), and don't sprint while a med is being applied (sprinting cancels it). Off elsewhere until the
## other modes' sims are re-tuned for bots that heal properly (L-55 follow-up).
var careful := false
var hold_fire_left := 0.0           ## s: holding fire and backing off (first-night tutorial, DR-007 AC6)

var body: PlayerBody
var leader: PlayerBody             ## partner bots stay close to this player
var use_navigation := false        ## follow the navigation mesh (maps with buildings)
var loot_hunting := false          ## walk to wanted loot when nothing better to do
## Optional: returns {"pos": Vector3} when the match wants this bot somewhere (extraction, safety), else {}.
## Extra keys: "interact" (hold the use button there), "walk" (no sprinting), "pace" (0.2–1, slower steps),
## "push" (keep moving there while fighting: a siege's assault, D-1107).
var objective_provider: Callable
var waypoints: Array[Vector3] = []
var mode: Mode = Mode.PATROL
var target: PlayerBody
var rng := RandomNumberGenerator.new()

var _yaw := 0.0
var _pitch := 0.0
var _tick := 0
var _sense_timer := 0.0
var stagger := false                 ## spread sensing and path finding over the ticks (big matches, D-1112)
var _visible := false
var _seen_for := 0.0
var _last_seen := Vector3.ZERO
var _throw_cooldown := 0.0           ## seconds until this bot may throw another grenade
var _lost_for := 999.0
var _aim_error := Vector2.ZERO     ## rad (yaw, pitch) offset from a perfect aim
var _aim_error_goal := Vector2.ZERO
var _jitter_timer := 0.0
var _burst_left := 0
var _burst_pause := 0.0
var _strafe := 1.0
var _strafe_timer := 0.0
var _waypoint := Vector3.ZERO
var _has_waypoint := false
var _stuck_timer := 0.0
var _blocked_ticks := 0              ## trying to walk but not moving: a low wall or crate in the way
var _stuck_from := Vector3.ZERO
var _crouch_wanted := false
var _objective := {}
var _order_pos := Vector3.INF      ## where a human teammate asked us to go (ping / quick chat)
var _order_ticks := 0
var _objective_timer := 0.0
var _loot_target: LootItem
var _loot_timer := 0.0
var _path := PackedVector3Array()
var _path_goal := Vector3.INF
var _path_index := 0
var _path_timer := 0.0


func setup(new_body: PlayerBody, seed_value: int) -> void:
	body = new_body
	body.is_bot = true
	rng.seed = seed_value
	# Bots get varied looks (own generator, so their decisions stay exactly the same as before).
	var look := RandomNumberGenerator.new()
	look.seed = seed_value * 7919 + 17
	body.set_avatar(AvatarRecipe.random(look).to_code())
	_yaw = body.rotation.y
	body.damaged.connect(_on_damaged)
	if stagger:   # big matches: spread the costly checks over the ticks instead of every bot on the same one
		_sense_timer = look.randf_range(0.0, SENSE_INTERVAL)
		_path_timer = look.randf_range(0.0, 2.0)
		_objective_timer = look.randf_range(0.0, 0.5)


# ---------------------------------------------------------------- difficulty → numbers

func reaction_time() -> float:
	var at_range := 0.0
	if target:
		at_range = body.global_position.distance_to(target.global_position) / 100.0   # +0.1 s per 10 m
	return lerpf(0.75, 0.25, difficulty) + reaction_bonus + at_range

func base_error_deg() -> float:
	return lerpf(2.4, 0.7, difficulty)     ## aim wobbles inside this cone; never 0 — bots are never perfect (LC-012)

func error_decay() -> float:
	return lerpf(0.8, 2.5, difficulty)

func turn_rate_deg() -> float:
	return lerpf(200.0, 460.0, difficulty)

func recoil_control() -> float:
	return lerpf(0.35, 0.8, difficulty)


# ---------------------------------------------------------------- tick

func _physics_process(dt: float) -> void:
	if body == null or body.is_out():
		return
	last_command = think(dt)
	body.apply_command(last_command, dt)


## The command applied last tick (sims check honest play against the cheat flags, SAF-016).
var last_command: InputCommand

## Decides this tick's command. Public so tests can drive bots step by step.
func think(dt: float) -> InputCommand:
	_tick += 1
	var cmd := InputCommand.new()
	cmd.tick = _tick
	_sense(dt)
	_update_objective(dt)

	if body.is_downed():
		_think_downed(cmd)
	else:
		_choose_mode()
		if hold_fire_left > 0.0 and target:
			mode = Mode.RETREAT
		match mode:
			Mode.ENGAGE, Mode.RETREAT:
				_think_fight(cmd, dt)
				if mode == Mode.ENGAGE and _objective.get("push", false) and body.global_position.distance_to(_objective.pos) > 1.5:
					_move_towards(cmd, _objective.pos, 1.0, false)   # fire on the move, don't stop to trade shots
			Mode.REVIVE: _think_revive(cmd)
			Mode.SEARCH: _move_towards(cmd, _last_seen, 1.5, false)
			Mode.FOLLOW: _think_follow(cmd)
			Mode.OBJECTIVE: _think_objective(cmd)
			Mode.LOOT: _think_loot(cmd)
			_: _think_patrol(cmd, dt)
	_throw_cooldown -= dt
	if mode == Mode.SEARCH:
		_maybe_throw(cmd)
	_maybe_heal(cmd)
	_apply_crouch(cmd)
	if not body.is_downed() and _objective.get("surrender", false) != body.surrendered and (_objective.has("surrender") or body.surrendered):
		cmd.action = InputCommand.Action.SURRENDER   # DR-058: hands up when the objective says so (and down after)
	if hold_fire_left > 0.0:
		hold_fire_left -= dt
		cmd.buttons &= ~InputCommand.Flag.FIRE
	cmd.yaw = _yaw
	cmd.pitch = _pitch
	cmd.quantize()
	return cmd


## Go to the objective; a "hold" objective (a vault terminal, LC-005) keeps Interact held once there.
## Also: "walk" (no sprint) and "pace" (a calm walk, a courier who doesn't want to be noticed, DR-051), and
## "interact" (a held button near the spot: a job's door panel, drill, loot bags, DR-016).
func _think_objective(cmd: InputCommand) -> void:
	var stop := 0.6 if _objective.get("hold", false) else 1.0
	_move_towards(cmd, _objective.pos, stop, not _objective.get("walk", false))
	if _objective.has("pace"):
		cmd.move *= clampf(float(_objective.pace), 0.2, 1.0)
	if _objective.get("interact", false) and body.global_position.distance_to(_objective.pos) < 1.6:
		cmd.buttons |= InputCommand.Flag.INTERACT
	if _objective.get("hold", false) and body.global_position.distance_to(_objective.pos) <= LastCallConfig.VAULT_TERMINAL_RANGE * 0.8:
		cmd.move = Vector2.ZERO
		cmd.buttons |= InputCommand.Flag.INTERACT


func _choose_mode() -> void:
	var downed_mate := _downed_teammate()
	var low := body.vitals.health < RETREAT_HEALTH
	if _visible and target:
		mode = Mode.RETREAT if (low and body.global_position.distance_to(target.global_position) < 25.0) else Mode.ENGAGE
	elif downed_mate:
		mode = Mode.REVIVE
	elif not _objective.is_empty():
		mode = Mode.OBJECTIVE
	elif _lost_for < SEARCH_TIME and target:
		mode = Mode.SEARCH
	elif leader and not leader.is_out() and body.global_position.distance_to(leader.global_position) > 14.0:
		mode = Mode.FOLLOW
	elif loot_hunting and _want_loot():
		mode = Mode.LOOT
	elif leader and not leader.is_out():
		mode = Mode.FOLLOW
	else:
		mode = Mode.PATROL


# ---------------------------------------------------------------- senses

func _sense(dt: float) -> void:
	_sense_timer -= dt
	if _visible:
		_seen_for += dt
	else:
		_lost_for += dt
	if _sense_timer > 0.0:
		return
	_sense_timer = SENSE_INTERVAL
	if calm:
		_visible = false
		target = null
		return
	# Prefer standing enemies: a downed player is only finished off when nobody else is a threat.
	var best: PlayerBody = null
	var best_d := INF
	var best_standing := false
	for n in body.get_tree().get_nodes_in_group("players"):
		var p := n as PlayerBody
		if p == null or p.team == body.team or truce.has(p.team) or p.is_out() or p.is_restrained():
			continue   # hands up, stunned or cuffed: not a threat (DR-058: shooting them is a violation)
		var d := body.global_position.distance_to(p.global_position)
		var standing := p.is_alive()
		if d > view_range or (best_standing and not standing) or (standing == best_standing and d >= best_d):
			continue
		if not (d <= HEARING_RANGE or p == target or _in_fov(p)):
			continue
		if _can_see(p):
			best = p
			best_d = d
			best_standing = standing
	if best:
		if best != target or not _visible:
			_seen_for = 0.0
			_reset_aim_error()
		target = best
		_visible = true
		_lost_for = 0.0
		_last_seen = best.global_position
	else:
		if _visible:
			_lost_for = 0.0
		_visible = false


func _in_fov(p: PlayerBody) -> bool:
	var to := p.global_position - body.global_position
	to.y = 0.0
	var fwd := -Basis(Vector3.UP, _yaw).z
	return rad_to_deg(fwd.angle_to(to)) <= fov_deg * 0.5


func _can_see(p: PlayerBody) -> bool:
	if body.blind_left > 0.0:
		return false   # flashbanged
	var from := body.eye_position()
	var to := p.global_position + Vector3(0, p.eye_height() * 0.8, 0)
	var q := PhysicsRayQueryParameters3D.create(from, to, ShotResolver.WORLD_MASK)
	return body.get_world_3d().direct_space_state.intersect_ray(q).is_empty() and not Throwables.blocks_sight(body.get_tree(), from, to)


func _on_damaged(_amount: float, from: Node) -> void:
	# Getting shot reveals the shooter's direction, even from behind.
	if from is PlayerBody and (from as PlayerBody).team != body.team and not truce.has((from as PlayerBody).team):
		if target != from:
			_reset_aim_error()
		target = from
		_last_seen = (from as PlayerBody).global_position
		_lost_for = 0.0
		_sense_timer = 0.0


# ---------------------------------------------------------------- fighting

func _think_fight(cmd: InputCommand, dt: float) -> void:
	var w := body.current_weapon()
	var to_target := target.global_position - body.global_position
	var dist := to_target.length()

	# Aim: perfect direction + an error that shrinks over time (but never to zero) + recoil control.
	var aim_point := target.global_position + Vector3(0, target.eye_height() * 0.72, 0)
	# Long shots fly (CBT-007): lead a moving target by part of its travel during the bullet's flight; better bots
	# lead closer to right. Close up the flight is under a tick, so this changes nothing there.
	if w and w.data.muzzle_velocity > 0.0:
		var flight := body.eye_position().distance_to(aim_point) / w.data.muzzle_velocity
		var v := target.velocity
		aim_point += Vector3(v.x, 0.0, v.z) * flight * lerpf(0.4, 0.95, difficulty)
	var d := (aim_point - body.eye_position()).normalized()
	var want_yaw := atan2(-d.x, -d.z)
	var want_pitch := asin(clampf(d.y, -1.0, 1.0))
	# The error drifts towards a random point inside the "wobble" cone, re-picked every few tenths of a
	# second: some bullets land, some don't — like a person tracking a moving target.
	var floor_err := deg_to_rad(base_error_deg())
	_jitter_timer -= dt
	if _jitter_timer <= 0.0:
		_jitter_timer = rng.randf_range(0.2, 0.45)
		_aim_error_goal = Vector2(floor_err * sqrt(rng.randf()), 0).rotated(rng.randf() * TAU)
	_aim_error = _aim_error.move_toward(_aim_error_goal, error_decay() * floor_err * 2.0 * dt)
	var kick := w.recoil if w else Vector2.ZERO
	var comp := recoil_control()
	_turn_towards(want_yaw + _aim_error.x + deg_to_rad(kick.y) * comp,
		want_pitch + _aim_error.y - deg_to_rad(kick.x) * comp, dt)

	# Shoot in bursts once the reaction time has passed and the aim is roughly on target.
	var on_target := absf(angle_difference(_yaw, want_yaw)) < deg_to_rad(8.0)
	if w and _seen_for >= reaction_time() and on_target:
		if w.ammo == 0:
			cmd.buttons |= InputCommand.Flag.RELOAD
		elif _burst_pause > 0.0:
			_burst_pause -= dt
		else:
			cmd.buttons |= InputCommand.Flag.FIRE
			if w.data.fire_mode == WeaponData.FireMode.SEMI and _tick % 4 != 0:
				cmd.buttons &= ~InputCommand.Flag.FIRE   # tap, don't hold
			_burst_left -= 1
			if _burst_left <= 0:
				# Short controlled bursts at range, longer sprays up close.
				_burst_left = rng.randi_range(3, 6) if dist > 25.0 else rng.randi_range(6, 12)
				_burst_pause = rng.randf_range(0.25, 0.6)
	if dist > 18.0 and mode == Mode.ENGAGE:
		cmd.buttons |= InputCommand.Flag.ADS

	# Move: keep a fighting distance, strafe side to side; retreat backs away.
	_strafe_timer -= dt
	if _strafe_timer <= 0.0:
		_strafe_timer = rng.randf_range(0.6, 1.4)
		_strafe = -_strafe if rng.randf() < 0.7 else _strafe
		_crouch_wanted = dist > 30.0 and rng.randf() < 0.35
	var forward := 0.0
	if mode == Mode.RETREAT:
		forward = -1.0
		_crouch_wanted = false
	elif dist > 35.0:
		forward = 0.6
	elif dist < 8.0:
		forward = -0.6
	cmd.move = Vector2(_strafe * 0.8, forward)


func _reset_aim_error() -> void:
	# First sight of a target: aim starts well off and settles in (no instant snap-aim).
	var start := deg_to_rad(base_error_deg() * 4.0)
	_aim_error = Vector2(start, 0).rotated(rng.randf() * TAU)
	_aim_error_goal = Vector2.ZERO
	_jitter_timer = reaction_time()


# ---------------------------------------------------------------- other modes

func _think_patrol(cmd: InputCommand, dt: float) -> void:
	if not _has_waypoint or body.global_position.distance_to(_waypoint) < 1.5:
		_pick_waypoint()
	_move_towards(cmd, _waypoint, 1.0, false)
	_stuck_timer += dt
	if _stuck_timer > 1.5:
		if body.global_position.distance_to(_stuck_from) < 0.6:
			_pick_waypoint()
		_stuck_timer = 0.0
		_stuck_from = body.global_position


func _think_follow(cmd: InputCommand) -> void:
	var d := body.global_position.distance_to(leader.global_position)
	if d > 6.0:
		_move_towards(cmd, leader.global_position, 3.0, d > 15.0)


func _think_revive(cmd: InputCommand) -> void:
	var mate := _downed_teammate()
	if mate == null:
		return
	if body.global_position.distance_to(mate.global_position) > PlayerBody.REVIVE_RANGE * 0.8:
		_move_towards(cmd, mate.global_position, 0.5, true)
	else:
		cmd.buttons |= InputCommand.Flag.INTERACT
		_crouch_wanted = false


func _think_downed(cmd: InputCommand) -> void:
	# Crawl away from the last threat, towards a teammate if one is up.
	var mates := body.teammates().filter(func(p: PlayerBody) -> bool: return p.is_alive())
	if not mates.is_empty():
		_move_towards(cmd, mates[0].global_position, 1.5, false)
	elif target:
		_move_towards(cmd, body.global_position * 2.0 - target.global_position, 0.5, false)


## Patch up when no enemy is in sight (CBT-013): medkit when badly hurt, otherwise bandages.
## An enemy just ducked out of sight nearby: lob a frag where they were (CBT-009). Picks the throw angle whose
## predicted landing is closest to that spot; only throws if it lands within LOB_ACCURACY m. Rare by design.
const LOB_MIN := 6.0
const LOB_MAX := 26.0
const LOB_ACCURACY := 3.0
const LOB_COOLDOWN := 12.0


func _maybe_throw(cmd: InputCommand) -> void:
	if _throw_cooldown > 0.0 or body.inventory.throwable_count("frag") <= 0 or _lost_for < 0.8 or _lost_for > 5.0:
		return
	var dist := body.global_position.distance_to(_last_seen)
	if dist < LOB_MIN or dist > LOB_MAX:
		return
	_throw_cooldown = LOB_COOLDOWN * rng.randf_range(0.8, 1.4)
	if rng.randf() > 0.6:
		return   # not every bot lobs every time
	var aim := lob_angles(body.get_world_3d().direct_space_state, body.eye_position(), _last_seen)
	if aim == Vector2.INF:
		return
	_yaw = aim.x
	_pitch = aim.y
	cmd.action = InputCommand.Action.THROW_FRAG


## Yaw and pitch that land a frag closest to `goal` (within LOB_ACCURACY), or Vector2.INF if no angle does.
static func lob_angles(space: PhysicsDirectSpaceState3D, eye: Vector3, goal: Vector3) -> Vector2:
	var flat := goal - eye
	var yaw := atan2(-flat.x, -flat.z)
	var fuse := float(ItemTable.THROWABLES.frag.fuse)
	var best := Vector2.INF
	var best_miss := LOB_ACCURACY
	for i in 13:
		var pitch := lerpf(-0.3, 0.9, i / 12.0)
		var l := Throwables.launch(eye, yaw, pitch)
		var path := Throwables.predict(space, l.pos, l.vel, fuse)
		var miss := path[path.size() - 1].distance_to(goal)
		if miss < best_miss:
			best_miss = miss
			best = Vector2(yaw, pitch)
	return best


func _maybe_heal(cmd: InputCommand) -> void:
	if careful and body.using_med != "":
		cmd.buttons &= ~InputCommand.Flag.SPRINT   # sprinting cancels a med: walk while patching up
		return
	if _visible or body.using_med != "" or not body.is_alive():
		return
	var hp := body.vitals.health
	if hp < 45.0 and body.can_use_med("medkit"):
		cmd.action = InputCommand.Action.USE_MEDKIT
	elif hp < 70.0 and body.can_use_med("bandage"):
		cmd.action = InputCommand.Action.USE_BANDAGE
	elif hp < 70.0 and body.can_use_med("adrenaline"):
		cmd.action = InputCommand.Action.USE_ADRENALINE
	if cmd.action != InputCommand.Action.NONE:
		cmd.move = Vector2.ZERO
		cmd.buttons &= ~InputCommand.Flag.SPRINT


# ---------------------------------------------------------------- LAST CALL: objectives & loot

## A teammate pinged a spot or asked us to go somewhere (LC-013). Followed for `seconds` when not fighting.
func order_move(pos: Vector3, seconds := 20.0) -> void:
	_order_pos = pos
	_order_ticks = int(seconds * 30.0)
	_objective_timer = 0.0


func _update_objective(dt: float) -> void:
	_order_ticks -= 1
	_objective_timer -= dt
	if _objective_timer > 0.0:
		return
	_objective_timer = 0.5
	_objective = objective_provider.call(body) if objective_provider.is_valid() else {}
	if _order_ticks > 0 and _objective.is_empty() and body.global_position.distance_to(_order_pos) > 3.0:
		_objective = {"pos": _order_pos}


func _want_loot() -> bool:
	_loot_timer -= 1.0 / 30.0
	if _loot_target and is_instance_valid(_loot_target) and _loot_target.is_in_group("loot"):
		return true
	if _loot_timer > 0.0:
		return false
	_loot_timer = 1.0
	_loot_target = null
	var best_d := 35.0
	for n in body.get_tree().get_nodes_in_group("loot"):
		var l := n as LootItem
		if l == null or absf(l.global_position.y - body.global_position.y) > 2.5:
			continue   # other floors: skip for now
		var d := l.global_position.distance_to(body.global_position)
		if d < best_d and _wants(l.info()):
			best_d = d
			_loot_target = l
	return _loot_target != null


## What a bot cares about: Cash, armor upgrades, meds it has room for, a primary if it lacks one.
func _wants(info: Dictionary) -> bool:
	var inv := body.inventory
	match str(info.get("kind", "")):
		"cash": return true
		"clue": return body.carried_clues.size() < PlayerBody.MAX_CLUES   # Clue Hunt: evidence first (SYS-M4)
		"vest": return int(info.level) > inv.vest_level
		"helmet": return int(info.level) > inv.helmet_level
		"med": return inv.med_count(info.med) < int(ItemTable.MEDS[info.med].limit)
		"attachment": return body.weapons.any(func(w: WeaponState) -> bool: return w.can_attach(info.attachment))
		"throwable": return inv.throwable_count(info.throwable) < int(ItemTable.THROWABLES[info.throwable].limit)
		"weapon": return body.weapons.filter(func(w: WeaponState) -> bool: return w.data.slot == "primary").size() < 2
		"ammo": return not inv.infinite_ammo and body.weapons.any(func(w: WeaponState) -> bool: return w.data.ammo_type == info.ammo)
	return false


func _think_loot(cmd: InputCommand) -> void:
	if _loot_target == null or not is_instance_valid(_loot_target):
		return
	var d := _loot_target.global_position.distance_to(body.global_position)
	if d > 0.9:
		_move_towards(cmd, _loot_target.global_position, 0.6, d > 12.0)
	if d < LootItem.PICKUP_RANGE and str(_loot_target.info().get("kind", "")) == "weapon" and _tick % 10 == 0:
		cmd.buttons |= InputCommand.Flag.INTERACT
		_loot_target = null


func _downed_teammate() -> PlayerBody:
	if _visible and target and body.global_position.distance_to(target.global_position) < 30.0:
		return null   # not safe to revive right now
	for p in body.teammates():
		if p.is_downed():
			return p
	return null


func _pick_waypoint() -> void:
	_has_waypoint = true
	if waypoints.is_empty():
		_waypoint = body.global_position + Vector3(rng.randf_range(-10, 10), 0, rng.randf_range(-10, 10))
	else:
		_waypoint = waypoints[rng.randi() % waypoints.size()]


# ---------------------------------------------------------------- steering helpers

## Faces and walks towards `point`. Movement is relative to where the bot is looking.
func _move_towards(cmd: InputCommand, point: Vector3, stop_at: float, sprint: bool) -> void:
	if body.global_position.distance_to(point) <= stop_at:
		return
	var final := point
	if use_navigation:
		point = _next_path_point(point)
	var to := point - body.global_position
	to.y = 0.0
	if to.length() <= (stop_at if point == final or not careful else 0.05):   # careful: a corner is walked to, not stopped short of
		return
	var dir := to.normalized()
	var want_yaw := atan2(-dir.x, -dir.z)
	if mode != Mode.ENGAGE and mode != Mode.RETREAT:
		_turn_towards(want_yaw, 0.0, 1.0 / 30.0)
	var local := Basis(Vector3.UP, -_yaw) * dir
	cmd.move = Vector2(local.x, -local.z)
	if sprint and cmd.move.y > 0.7:
		cmd.buttons |= InputCommand.Flag.SPRINT
	_unblock(cmd)


## Walking into something for 0.4 s: press JUMP once. PlayerBody vaults or climbs it if it's low enough
## (Step 1.8), otherwise it's a normal jump. Tries again every second while still blocked.
func _unblock(cmd: InputCommand) -> void:
	# Only while travelling, standing: in a fight a bot backed against a wall should stay put, and JUMP
	# would stand a crouched bot up.
	var travelling := mode != Mode.ENGAGE and mode != Mode.RETREAT and body.stance == PlayerBody.Stance.STAND
	if travelling and cmd.move.length() > 0.5 and body.horizontal_speed() < 0.4 and body.is_on_floor() and not body.is_mantling():
		_blocked_ticks += 1
		if _blocked_ticks % 30 == 12:
			cmd.buttons |= InputCommand.Flag.JUMP
	else:
		_blocked_ticks = 0


## Most navigation polygons one search may visit. Godot's default (4096) cut long routes short once the shop-house
## rows made the Harbour's mesh bigger (D-1280); a search over the whole map stays well under a millisecond.
const PATH_MAX_POLYGONS := 16384
static var _query: NavigationPathQueryParameters3D
static var _result: NavigationPathQueryResult3D


## A path across the navigation map from `from` to `to`, corners included; it starts and ends on the mesh at the
## places nearest to them.
static func find_path(nav: RID, from: Vector3, to: Vector3) -> PackedVector3Array:
	if _query == null:
		_query = NavigationPathQueryParameters3D.new()
		_query.path_search_max_polygons = PATH_MAX_POLYGONS
		_result = NavigationPathQueryResult3D.new()
	_query.map = nav
	_query.start_position = from
	_query.target_position = to
	NavigationServer3D.query_path(_query, _result)
	return _result.path


## Follows the navigation mesh towards `goal`; returns the next corner to walk to.
func _next_path_point(goal: Vector3) -> Vector3:
	_path_timer -= 1.0 / 30.0
	var nav := body.get_world_3d().navigation_map
	if NavigationServer3D.map_get_iteration_id(nav) < 1:
		return goal   # no map yet: walk straight. An empty one gives an empty path below, with the same end
	if (_path_goal.distance_to(goal) > 3.0 or _path_timer <= (1.7 if _path.is_empty() else 0.0)) and _my_turn_to_search():
		_path_goal = goal
		_path_timer = 2.0
		_path = find_path(nav, body.global_position, goal)
		if _path.size() > 1 and _path[0].distance_to(_path[-1]) <= 0.5:
			_path = PackedVector3Array()
		_path_index = 1
	while _path_index < _path.size():
		var corner := _path[_path_index]
		var flat := Vector2(corner.x - body.global_position.x, corner.z - body.global_position.z)
		if flat.length() > 1.2:
			return corner
		# Near a corner: cut it only if the next one is in plain view (else a door jamb or wall end catches us).
		if careful and flat.length() > 0.35 and _path_index + 1 < _path.size() and not _clear_to(_path[_path_index + 1]):
			return corner
		_path_index += 1
	return goal


## One search a tick for all bots together (D-1574). A search takes 1–3 ms on the Harbour, so a few on the same tick
## were a hitch; the others keep walking their old path and search a tick or two later.
## Nobody waits longer than SEARCH_WAIT ticks: bots that join a match last (a rival crew) also run last each tick, and
## without that they never got a turn.
const SEARCH_WAIT := 4
static var _searched_tick := -1
static var longest_wait := 0        ## for tests and the sims
var _waited := 0


func _my_turn_to_search() -> bool:
	var tick := Engine.get_physics_frames()
	if tick == _searched_tick and _waited < SEARCH_WAIT:
		_waited += 1
		longest_wait = maxi(longest_wait, _waited)
		return false
	_waited = 0
	_searched_tick = tick
	return true


func _clear_to(p: Vector3) -> bool:
	var from := body.global_position + Vector3(0, 0.6, 0)
	var q := PhysicsRayQueryParameters3D.create(from, p + Vector3(0, 0.6, 0), ShotResolver.WORLD_MASK)
	return body.get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func _turn_towards(want_yaw: float, want_pitch: float, dt: float) -> void:
	var max_step := deg_to_rad(turn_rate_deg()) * dt
	_yaw += clampf(angle_difference(_yaw, want_yaw), -max_step, max_step)
	_pitch += clampf(want_pitch - _pitch, -max_step, max_step)
	_pitch = clampf(_pitch, -1.3, 1.3)


func _apply_crouch(cmd: InputCommand) -> void:
	# Crouch is a toggle in the rules, so press it only when the wanted state differs.
	var crouched := body.stance == PlayerBody.Stance.CROUCH
	if _crouch_wanted != crouched and not body.is_downed() and _tick % 6 == 0:
		cmd.buttons |= InputCommand.Flag.CROUCH
