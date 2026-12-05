class_name FightBrain
extends Node
## A bot fighter for hand-to-hand fights (DR-019, D-1114). Like BotBrain it only produces InputCommands (T-19); the
## body's MeleeState does the rest. It reads the opponent with a human-like delay: blocks or steps away from a heavy
## wind-up, cuts a slow heavy short with a quick jab, grabs someone who turtles behind a block, and backs off to get
## its breath back when its stamina runs low. `skill` 0..1 sets how quick and how right those reads are.

var body: PlayerBody
var opponent: PlayerBody
var skill := 0.5
var rng := RandomNumberGenerator.new()
var drive := true                     ## false: someone else asks think() (a phone in a test, or the server)
var ring_center := Vector3.ZERO       ## stay inside the ring: never walk further than ring_radius from here
var ring_radius := 0.0                ## 0 = no ring
var _yaw := 0.0
var _read_delay := 0.0
var _seen_windup := false
var _combo := 0
var _cool := 0.0
var _hold_block := 0.0
var _circle := 1.0
var _circle_t := 0.0
var _tick := 0
var _guard_up := false               ## a sharp fighter keeps the hands up at range and counters off the block


func setup(new_body: PlayerBody, seed_value: int, new_skill := 0.5) -> void:
	body = new_body
	body.is_bot = true
	rng.seed = seed_value
	skill = clampf(new_skill, 0.0, 1.0)
	_yaw = body.rotation.y
	if body.melee == null:
		body.melee = MeleeState.new(body)


func _physics_process(dt: float) -> void:
	if drive and body and is_instance_valid(body):
		body.apply_command(think(dt), dt)


func reaction() -> float:
	return lerpf(0.38, 0.14, skill)


func think(dt: float) -> InputCommand:
	_tick += 1
	var cmd := InputCommand.new()
	cmd.tick = _tick
	cmd.yaw = _yaw
	if body == null or body.melee == null or body.melee.is_ko() or opponent == null or not is_instance_valid(opponent):
		return cmd
	var me := body.melee
	var them: MeleeState = opponent.melee
	var to := opponent.global_position - body.global_position
	to.y = 0.0
	var dist := to.length()
	if dist > 0.05:
		var want := atan2(-to.x, -to.z)
		_yaw = rotate_toward(_yaw, want, deg_to_rad(lerpf(360.0, 720.0, skill)) * dt)
		cmd.yaw = _yaw
	_cool -= dt
	_hold_block -= dt
	_circle_t -= dt
	if _circle_t <= 0.0:
		_circle_t = rng.randf_range(0.8, 2.0)
		_circle = -_circle if rng.randf() < 0.5 else _circle
		_guard_up = rng.randf() < skill
	if them == null or them.is_ko():
		return cmd
	# Seeing the other one wind up takes a moment; after that, answer it.
	var winding := them.phase == MeleeState.Phase.WINDUP
	if winding and not _seen_windup:
		_seen_windup = true
		_read_delay = reaction() * rng.randf_range(0.8, 1.25)
	elif not winding:
		_seen_windup = false
	_read_delay -= dt
	var in_reach := dist <= float(MeleeConfig.STRIKES.light.reach) - 0.15
	var tired := me.stamina < 16.0
	# Movement: close in, keep at striking distance, circle; back off when tired.
	var forward := 0.0
	if tired and them.free_to_act():
		forward = -0.7
	elif dist > 1.35:
		forward = 1.0
	elif dist < 0.9:
		forward = -0.5
	cmd.move = Vector2(_circle * (0.35 if in_reach else 0.0), forward)
	if ring_radius > 0.0:
		var out := body.global_position - ring_center
		out.y = 0.0
		if out.length() > ring_radius - 1.2:   # near the ropes: step back to the middle
			var back := Basis(Vector3.UP, -_yaw) * (-out.normalized())
			cmd.move = Vector2(back.x, -back.z)
	if _hold_block > 0.0 or (_guard_up and dist < 2.4 and me.stamina > 20.0):
		cmd.buttons |= InputCommand.Flag.ADS
	if not me.free_to_act():
		return cmd
	if winding and _read_delay <= 0.0 and in_reach and rng.randf() < lerpf(0.35, 0.9, skill):
		match them.move:
			"heavy":
				if them.timer > float(MeleeConfig.STRIKES.light.windup) + 0.04 and me.stamina >= 9.0 and rng.randf() < skill:
					cmd.buttons |= InputCommand.Flag.FIRE          # cut it short
				elif me.stamina >= 16.0 and rng.randf() < 0.5:
					cmd.buttons |= InputCommand.Flag.CROUCH        # step out of it
					cmd.move = Vector2(-_circle, -0.4)
				else:
					_hold_block = 0.55
					cmd.buttons |= InputCommand.Flag.ADS
			"grapple":
				if me.stamina >= 16.0:
					cmd.buttons |= InputCommand.Flag.CROUCH
					cmd.move = Vector2(0, -1)
				else:
					cmd.buttons |= InputCommand.Flag.FIRE
			_:
				_hold_block = 0.35
				cmd.buttons |= InputCommand.Flag.ADS
		_read_delay = 99.0
		return cmd
	# Punish: the other one just threw and is recovering, open. A sharp fighter answers at once.
	var real_reach := dist <= float(MeleeConfig.STRIKES.light.reach) - 0.1
	var open := (them.phase == MeleeState.Phase.RECOVER and them.move != "dodge") or them.phase == MeleeState.Phase.STAGGER
	if open and real_reach and me.stamina >= 9.0 and rng.randf() < skill * 0.5:
		cmd.buttons |= InputCommand.Flag.RELOAD if them.timer > float(MeleeConfig.STRIKES.heavy.windup) and me.stamina >= 40.0 \
			else InputCommand.Flag.FIRE
		_cool = 0.1
		return cmd
	if tired or _cool > 0.0 or not in_reach:
		if tired and dist < 2.2 and (them.phase == MeleeState.Phase.WINDUP or skill < 0.5):
			cmd.buttons |= InputCommand.Flag.ADS   # a sharp fighter only covers up when something is coming
		return cmd
	# Attack: a short combo of jabs, now and then a heavy, a grab against someone hiding behind a block.
	if them.blocking and dist <= float(MeleeConfig.GRAPPLE.reach) and me.stamina >= 26.0 and rng.randf() < lerpf(0.2, 0.7, skill):
		cmd.buttons |= InputCommand.Flag.INTERACT
		_cool = 0.4
	elif _combo > 0 or rng.randf() < 0.6:
		cmd.buttons |= InputCommand.Flag.FIRE
		_combo = (_combo + 1) % rng.randi_range(2, 4)
		_cool = 0.05 if _combo > 0 else rng.randf_range(0.25, 0.7)
	elif me.stamina >= 40.0:
		cmd.buttons |= InputCommand.Flag.RELOAD
		_cool = rng.randf_range(0.3, 0.8)
	else:
		_cool = 0.3
	return cmd
