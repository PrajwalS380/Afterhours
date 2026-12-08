class_name MeleeState
extends RefCounted
## One fighter's hand-to-hand state (DR-019 AC1/AC2, D-1114). Driven only from PlayerBody.apply_command (T-19): it
## reads the tick's InputCommand and returns how this tick's movement is changed (a speed factor, or the dodge's push).
## Hits are decided only on `authority` bodies (the server, or offline play); predicted and puppet bodies only show
## the moves. The numbers live in MeleeConfig.

signal struck(kind: String)                              ## a strike or grapple started (sound, animation)
signal landed(target: PlayerBody, kind: String, blocked: bool, damage: float)
signal knocked_out(by: PlayerBody)

enum Phase { IDLE, WINDUP, ACTIVE, RECOVER, DODGE, STAGGER, DOWN, KO }

var body: PlayerBody
var stamina := MeleeConfig.STAMINA_MAX
var phase: Phase = Phase.IDLE
var move := ""                       ## "light" | "heavy" | "grapple" while a move runs
var timer := 0.0                     ## s left in this phase
var blocking := false
var dodge_dir := Vector3.ZERO
var _dodge_s := 0.0
var _regen_wait := 0.0
var stats := {"light": 0, "heavy": 0, "grapple": 0, "block": 0, "dodge": 0, "landed": 0, "blocked": 0}   ## telemetry


func _init(owner: PlayerBody = null) -> void:
	body = owner


## Can strike, block, dodge or grapple right now.
func free_to_act() -> bool:
	return phase == Phase.IDLE


func is_ko() -> bool:
	return phase == Phase.KO


## Back on your feet for a new round: full stamina, nothing running.
func reset() -> void:
	stamina = MeleeConfig.STAMINA_MAX
	phase = Phase.IDLE
	move = ""
	timer = 0.0
	blocking = false
	_dodge_s = 0.0


## One tick from apply_command. Returns {"speed": factor, "push": Vector3 (a dodge or throw, else ZERO)}.
func tick(cmd: InputCommand, pressed: int, dt: float) -> Dictionary:
	var out := {"speed": 1.0, "push": Vector3.ZERO}
	_regen(dt)
	if phase == Phase.KO:
		blocking = false
		out.speed = 0.0
		return out
	if phase != Phase.IDLE:
		timer -= dt
		_dodge_s -= dt
	match phase:
		Phase.WINDUP:
			out.speed = _move_speed()
			if timer <= 0.0:
				_go_active()
		Phase.ACTIVE:
			out.speed = _move_speed()
			if timer <= 0.0:
				phase = Phase.RECOVER
				timer = float(_move_def().get("recover", 0.2))
		Phase.RECOVER:
			out.speed = _move_speed()
			if timer <= 0.0:
				_idle()
		Phase.DODGE:
			out.speed = 0.0
			out.push = dodge_dir * float(MeleeConfig.DODGE.speed)
			if timer <= 0.0:
				phase = Phase.RECOVER
				move = "dodge"
				timer = float(MeleeConfig.DODGE.recover)
		Phase.STAGGER, Phase.DOWN:
			out.speed = 0.0 if phase == Phase.DOWN else 0.3
			if timer <= 0.0:
				_idle()
	blocking = phase == Phase.IDLE and cmd.is_held(InputCommand.Flag.ADS)
	if blocking:
		out.speed = float(MeleeConfig.BLOCK.move)
	if phase != Phase.IDLE:
		return out
	# Starting a move: one per tick, in this order of priority.
	if pressed & InputCommand.Flag.CROUCH:
		var wish := Vector3(cmd.move.x, 0.0, -cmd.move.y)
		if wish.length_squared() < 0.04:
			wish = Vector3(0, 0, 1)   # standing still: step back
		_start_dodge(Basis(Vector3.UP, cmd.yaw) * wish.normalized())
	elif pressed & InputCommand.Flag.INTERACT:
		_start("grapple", float(MeleeConfig.GRAPPLE.windup), float(MeleeConfig.GRAPPLE.stamina))
	elif pressed & InputCommand.Flag.RELOAD:
		_start("heavy", float(MeleeConfig.STRIKES.heavy.windup), float(MeleeConfig.STRIKES.heavy.stamina))
	elif pressed & InputCommand.Flag.FIRE:
		_start("light", float(MeleeConfig.STRIKES.light.windup), float(MeleeConfig.STRIKES.light.stamina))
	if phase == Phase.WINDUP:
		blocking = false
		out.speed = _move_speed()
	return out


## How the current phase changes movement, without stepping anything (a predicted phone replaying its commands).
func motion() -> Dictionary:
	match phase:
		Phase.KO, Phase.DOWN: return {"speed": 0.0, "push": Vector3.ZERO}
		Phase.DODGE: return {"speed": 0.0, "push": dodge_dir * float(MeleeConfig.DODGE.speed)}
		Phase.STAGGER: return {"speed": 0.3, "push": Vector3.ZERO}
		Phase.WINDUP, Phase.ACTIVE, Phase.RECOVER: return {"speed": _move_speed(), "push": Vector3.ZERO}
	return {"speed": float(MeleeConfig.BLOCK.move) if blocking else 1.0, "push": Vector3.ZERO}


func _move_def() -> Dictionary:
	if move == "grapple":
		return MeleeConfig.GRAPPLE
	return MeleeConfig.STRIKES.get(move, {})


func _move_speed() -> float:
	return 0.4 if move == "grapple" else float(_move_def().get("move", 0.6))


func _spend(cost: float) -> bool:
	if stamina < cost:
		return false   # too tired: nothing happens (mashing doesn't pay)
	stamina -= cost
	_regen_wait = MeleeConfig.REGEN_DELAY
	return true


func _regen(dt: float) -> void:
	_regen_wait -= dt
	if _regen_wait > 0.0 or phase == Phase.KO:
		return
	var rate := MeleeConfig.STAMINA_REGEN_BLOCKING if blocking else MeleeConfig.STAMINA_REGEN
	stamina = minf(MeleeConfig.STAMINA_MAX, stamina + rate * dt)


func _start(kind: String, windup: float, cost: float) -> void:
	if not _spend(cost):
		return
	move = kind
	phase = Phase.WINDUP
	timer = windup
	stats[kind] += 1
	struck.emit(kind)


func _start_dodge(dir: Vector3) -> void:
	if not _spend(float(MeleeConfig.DODGE.stamina)):
		return
	phase = Phase.DODGE
	move = "dodge"
	timer = float(MeleeConfig.DODGE.time)
	_dodge_s = float(MeleeConfig.DODGE.dodge_window)
	dodge_dir = dir
	stats.dodge += 1


func _idle() -> void:
	phase = Phase.IDLE
	move = ""
	timer = 0.0


## In the dodge's first moments, strikes and grabs pass by.
func evading() -> bool:
	return phase == Phase.DODGE and _dodge_s > 0.0


## Interrupted (a strike landed during a wind-up, or a guard broke).
func stagger(seconds: float) -> void:
	if phase == Phase.KO:
		return
	timer = maxf(timer, seconds) if phase == Phase.STAGGER else seconds
	phase = Phase.STAGGER
	move = ""
	blocking = false


func knock_down(seconds: float) -> void:
	if phase == Phase.KO:
		return
	phase = Phase.DOWN
	move = ""
	timer = seconds
	blocking = false


func _go_active() -> void:
	phase = Phase.ACTIVE
	timer = float(_move_def().get("active", 0.1))
	if not body.authority or body.puppet:
		return   # only the authoritative body decides hits (the server, or offline)
	var target := _target()
	if target == null:
		return
	if move == "grapple":
		_land_grapple(target)
	else:
		_land_strike(target)


## The nearest opponent in reach and in front, standing and not knocked out.
func _target() -> PlayerBody:
	var d: Dictionary = _move_def()
	var reach := float(d.get("reach", 1.5))
	var arc := deg_to_rad(float(d.get("arc_deg", 70.0))) * 0.5
	var fwd := -body.global_transform.basis.z
	fwd.y = 0.0
	var best: PlayerBody = null
	var best_d := INF
	for n in body.get_tree().get_nodes_in_group("players"):
		var p := n as PlayerBody
		if p == null or p == body or p.is_out() or not p.is_alive() or (p.melee and p.melee.is_ko()):
			continue
		if body.team >= 0 and p.team == body.team:
			continue
		var to := p.global_position - body.global_position
		if absf(to.y) > 1.2:
			continue
		to.y = 0.0
		var dist := to.length()
		if dist > reach or dist >= best_d or (dist > 0.3 and fwd.angle_to(to) > arc):
			continue
		best = p
		best_d = dist
	return best


func _faces(defender: PlayerBody, attacker: PlayerBody) -> bool:
	var fwd := -defender.global_transform.basis.z
	fwd.y = 0.0
	var to := attacker.global_position - defender.global_position
	to.y = 0.0
	return to.length() < 0.2 or fwd.angle_to(to) <= deg_to_rad(float(MeleeConfig.BLOCK.front_deg)) * 0.5


func _land_strike(target: PlayerBody) -> void:
	var tm: MeleeState = target.melee
	if tm and tm.evading():
		return
	var kind := move
	var d: Dictionary = MeleeConfig.STRIKES[kind]
	var dmg := float(d.damage)
	var blocked := false
	if tm and tm.blocking and _faces(target, body):
		var cost := float(MeleeConfig.BLOCK.stamina_per_hit) * (float(MeleeConfig.BLOCK.heavy_factor) if move == "heavy" else 1.0)
		if tm.stamina >= cost:
			tm.stamina -= cost
			tm._regen_wait = MeleeConfig.REGEN_DELAY
			dmg *= float(MeleeConfig.BLOCK.damage_factor)
			blocked = true
			tm.stats.block += 1
		else:
			tm.stamina = 0.0
			tm.stagger(float(MeleeConfig.BLOCK.guard_break))   # the guard breaks: the full hit lands
	if not blocked and tm and tm.phase == Phase.WINDUP:
		tm.stagger(float(d.stagger))   # caught winding up: interrupted
	elif not blocked and tm and move == "heavy" and tm.phase != Phase.STAGGER:
		tm.stagger(float(d.stagger) * 0.5)
	stats.landed += 1
	if blocked:
		stats.blocked += 1
		stagger(float(MeleeConfig.BLOCK.recoil) * (1.5 if kind == "heavy" else 1.0))   # bounced off the guard: open
	_hurt(target, dmg)
	landed.emit(target, kind, blocked, dmg)


func _land_grapple(target: PlayerBody) -> void:
	var tm: MeleeState = target.melee
	if tm and tm.evading():
		return
	var g := MeleeConfig.GRAPPLE
	if tm:
		tm.knock_down(float(g.knockdown))   # goes through a block
	var away := target.global_position - body.global_position
	away.y = 0.0
	target.velocity += (away.normalized() if away.length() > 0.05 else -body.global_transform.basis.z) * float(g.throw_push)
	stats.landed += 1
	_hurt(target, float(g.damage))
	landed.emit(target, "grapple", false, float(g.damage))


## Damage from a fight never kills: the last of the health knocks the fighter out instead.
func _hurt(target: PlayerBody, dmg: float) -> void:
	if dmg <= 0.0:
		return
	if dmg >= target.vitals.health - MeleeConfig.KO_FLOOR_HEALTH + 0.001:
		target.vitals.health = MeleeConfig.KO_FLOOR_HEALTH
		target.damaged.emit(dmg, body)
		if target.melee:
			target.melee.phase = Phase.KO
			target.melee.move = ""
			target.melee.blocking = false
			target.melee.knocked_out.emit(body)
		return
	target.take_hit(dmg, "melee", body)
