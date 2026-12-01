class_name PlayerBody
extends CharacterBody3D
## A player's body in the world (CBT-001).
## apply_command() is THE movement rule (T-19): the local player, bots and — from Step 1.3 —
## the authoritative server all call it with an InputCommand. It must only depend on the
## command, dt and the world, so the same inputs always give the same result.

const Tuning := preload("res://game/sim/movement_tuning.gd")

enum Stance { STAND, CROUCH }

const WORLD_LAYER := 1
const PLAYER_LAYER := 2
const OWN_BODY_RENDER_LAYER := 2   ## hidden from the first-person camera

## Emitted for every bullet: where it went and what it hit (effects, hit markers, DPS readout).
signal shot_fired(result: Dictionary)

var stance: Stance = Stance.STAND
var is_sprinting := false
var pitch := 0.0
var shooter_id := 1                  ## seeds bullet spread; unique per player in a match
var weapons: Array[WeaponState] = []
var current_slot := 0
var ads_amount := 0.0                ## 0 = hip, 1 = fully aiming down sights
var is_ads := false
var _prev_buttons := 0
var _tick := 0

@onready var _shape: CollisionShape3D = $CollisionShape3D
@onready var _visual: Node3D = $Visual


func _ready() -> void:
	collision_layer = 1 << (PLAYER_LAYER - 1)
	collision_mask = 1 << (WORLD_LAYER - 1)
	floor_max_angle = deg_to_rad(46.0)
	_shape.shape = _shape.shape.duplicate()   # each body needs its own capsule (crouch resizes it)
	_apply_height(Tuning.STAND_HEIGHT)


func apply_command(cmd: InputCommand, dt: float) -> void:
	var pressed := cmd.buttons & ~_prev_buttons   # buttons that went down this tick
	_prev_buttons = cmd.buttons
	_tick = cmd.tick

	rotation.y = cmd.yaw
	pitch = clampf(cmd.pitch, -Tuning.MAX_PITCH, Tuning.MAX_PITCH)

	if pressed & InputCommand.Flag.CROUCH:
		_toggle_crouch()

	var wish := Vector3(cmd.move.x, 0.0, -cmd.move.y)
	if wish.length_squared() > 1.0:
		wish = wish.normalized()
	wish = Basis(Vector3.UP, cmd.yaw) * wish

	var weapon := current_weapon()
	var firing := weapon != null and cmd.is_held(InputCommand.Flag.FIRE)
	is_ads = weapon != null and cmd.is_held(InputCommand.Flag.ADS) and not (weapon and weapon.is_reloading())
	is_sprinting = cmd.is_held(InputCommand.Flag.SPRINT) and stance == Stance.STAND \
		and cmd.move.y >= Tuning.SPRINT_MIN_FORWARD and not firing and not is_ads
	var speed := Tuning.WALK_SPEED
	if is_sprinting:
		speed = Tuning.SPRINT_SPEED
	elif stance == Stance.CROUCH:
		speed = Tuning.CROUCH_SPEED
	if weapon and ads_amount > 0.0:
		speed *= lerpf(1.0, weapon.data.ads_move_factor, ads_amount)

	var on_floor := is_on_floor()
	var accel := Tuning.GROUND_ACCEL if on_floor else Tuning.AIR_ACCEL
	var horizontal := Vector3(velocity.x, 0.0, velocity.z).move_toward(wish * speed, accel * dt)
	velocity.x = horizontal.x
	velocity.z = horizontal.z

	if on_floor and (pressed & InputCommand.Flag.JUMP):
		if stance == Stance.CROUCH:
			_try_stand()   # jump while crouched = stand up first (common mobile-shooter habit)
		else:
			velocity.y = Tuning.JUMP_VELOCITY
	elif not on_floor:
		velocity.y -= Tuning.GRAVITY * dt

	move_and_slide()
	_weapon_tick(cmd, pressed, dt)


# ---------------------------------------------------------------- weapons (CBT-003/006)

func give_weapon(data: WeaponData) -> void:
	weapons.append(WeaponState.new(data))


func current_weapon() -> WeaponState:
	return weapons[current_slot] if current_slot < weapons.size() else null


## Where the bullet starts: the eyes (the crosshair is aligned to this point, see LocalInput).
func eye_position() -> Vector3:
	return global_position + Vector3(0.0, eye_height(), 0.0)


## Aim direction from body yaw + look pitch + current recoil kick.
func aim_direction() -> Vector3:
	var w := current_weapon()
	var kick := w.recoil if w else Vector2.ZERO
	var b := Basis(Vector3.UP, rotation.y + deg_to_rad(-kick.y)) * Basis(Vector3.RIGHT, pitch + deg_to_rad(kick.x))
	return -b.z


func _weapon_tick(cmd: InputCommand, pressed: int, dt: float) -> void:
	var w := current_weapon()
	if w == null:
		return
	if pressed & InputCommand.Flag.SWITCH and weapons.size() > 1:
		w.cancel_reload()
		current_slot = (current_slot + 1) % weapons.size()
		w = current_weapon()
		ads_amount = 0.0
	if pressed & InputCommand.Flag.RELOAD:
		w.start_reload()
	var ads_rate := dt / maxf(w.data.ads_time, 0.01)
	ads_amount = clampf(ads_amount + (ads_rate if is_ads else -ads_rate), 0.0, 1.0)

	var shots := w.tick(cmd.is_held(InputCommand.Flag.FIRE) and not is_sprinting, dt)
	if shots == 0:
		return
	var space := get_world_3d().direct_space_state
	var exclude: Array[RID] = [get_rid()]
	for child in find_children("*", "Hitbox", true, false):
		exclude.append((child as Hitbox).get_rid())
	var moving := horizontal_speed() > 0.5
	for i in shots:
		var spread := lerpf(w.data.hip_spread_deg + (w.data.move_spread_deg if moving else 0.0), w.data.ads_spread_deg, ads_amount)
		var seed := ShotResolver.shot_seed(shooter_id, _tick, w.shots_fired)
		var dir := ShotResolver.spread_direction(aim_direction(), spread, seed)
		var result := ShotResolver.trace(space, eye_position(), dir, w.data, exclude)
		result["origin"] = eye_position()
		result["weapon"] = w.data.id
		result["damage"] = 0.0
		result["killed"] = false
		if result.hit and result.collider is Hitbox:
			var hb := result.collider as Hitbox
			var dmg := DamageRules.damage_for(w.data, hb.zone, result.distance)
			result["damage"] = dmg
			if hb.target and hb.target.has_method("take_hit"):
				result["killed"] = hb.target.take_hit(dmg, hb.zone, self)
		w.add_shot_recoil()
		shot_fired.emit(result)


## Eye height above the feet for the current stance (cameras ease towards it).
func eye_height() -> float:
	return Tuning.CROUCH_EYE if stance == Stance.CROUCH else Tuning.STAND_EYE


func horizontal_speed() -> float:
	return Vector2(velocity.x, velocity.z).length()


func _toggle_crouch() -> void:
	if stance == Stance.STAND:
		stance = Stance.CROUCH
		_apply_height(Tuning.CROUCH_HEIGHT)
	else:
		_try_stand()


func _try_stand() -> void:
	if _has_headroom():
		stance = Stance.STAND
		_apply_height(Tuning.STAND_HEIGHT)


## True if a standing capsule would fit here (no ceiling in the way).
func _has_headroom() -> bool:
	var probe := CapsuleShape3D.new()
	probe.radius = Tuning.RADIUS - 0.02
	probe.height = Tuning.STAND_HEIGHT - 0.04
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = probe
	query.transform = Transform3D(Basis(), global_position + Vector3(0.0, Tuning.STAND_HEIGHT * 0.5 + 0.02, 0.0))
	query.collision_mask = collision_mask
	query.exclude = [get_rid()]
	return get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()


func _apply_height(height: float) -> void:
	var capsule := _shape.shape as CapsuleShape3D
	capsule.radius = Tuning.RADIUS
	capsule.height = height
	_shape.position = Vector3(0.0, height * 0.5, 0.0)   # origin stays at the feet
	if _visual:
		_visual.scale = Vector3(1.0, height / Tuning.STAND_HEIGHT, 1.0)
