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

var stance: Stance = Stance.STAND
var is_sprinting := false
var pitch := 0.0
var _prev_buttons := 0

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

	rotation.y = cmd.yaw
	pitch = clampf(cmd.pitch, -Tuning.MAX_PITCH, Tuning.MAX_PITCH)

	if pressed & InputCommand.Flag.CROUCH:
		_toggle_crouch()

	var wish := Vector3(cmd.move.x, 0.0, -cmd.move.y)
	if wish.length_squared() > 1.0:
		wish = wish.normalized()
	wish = Basis(Vector3.UP, cmd.yaw) * wish

	is_sprinting = cmd.is_held(InputCommand.Flag.SPRINT) and stance == Stance.STAND \
		and cmd.move.y >= Tuning.SPRINT_MIN_FORWARD
	var speed := Tuning.WALK_SPEED
	if is_sprinting:
		speed = Tuning.SPRINT_SPEED
	elif stance == Stance.CROUCH:
		speed = Tuning.CROUCH_SPEED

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
