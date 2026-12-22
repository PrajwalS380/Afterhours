class_name CameraRig
extends Node3D
## Player camera with two views, chosen by the player (D-32):
##   TPP — over the right shoulder, pulled in by walls so it never goes through them.
##   FPP — at the eyes; the player's own body is hidden.
## The rig follows the body's *interpolated* transform, so it is smooth at any frame rate
## even though the game simulates at 30 ticks per second.

enum View { TPP, FPP }

const TPP_DISTANCE := 3.0
const TPP_SHOULDER := Vector3(0.65, 0.5, 0.0)   ## right of and above the eyes: keeps the screen centre clear
const EYE_EASE := 12.0           ## how fast the camera follows crouch/stand height changes
const OWN_BODY_RENDER_LAYER := 2

var view: View = View.TPP
var yaw := 0.0
var pitch := 0.0
var target: PlayerBody:
	set(value):
		if is_instance_valid(target) and target != value:
			target.set_own_view(false)
		target = value
		if target:
			target.set_own_view(true)
		if is_node_ready() and target:
			_ensure_view_model()
			_arm.clear_excluded_objects()
			_arm.add_excluded_object(target.get_rid())
			_eye = target.eye_height()

var shake := 0.0                 ## 0…1, the ground shaking (the Drift, SYS-C1); DriftLook keeps it 0 with reduced motion
var _shake_t := 0.0
var _eye := 1.62
var _over := 0.0                 ## 0 … 1, climbing over something in first person
var _effective_view: View = View.TPP
var view_model: ViewModel                ## first-person gun and hands (D-1212)
var _hero_fill: OmniLight3D              ## D-1537: a soft light from the camera on the player's own body (TPP)
const BASE_FOV := 70.0

@onready var _pivot: Node3D = $Pivot
@onready var _arm: SpringArm3D = $Pivot/SpringArm3D
@onready var camera: Camera3D = $Pivot/SpringArm3D/Camera3D


func _ready() -> void:
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_arm.collision_mask = 1   # world only; players never push the camera
	# D-1537: a soft fill from over the camera that reaches only the player's own body (its own render layer), so the
	# player reads against a dark street at night as in any third-person shooter, not as a black cut-out. No shadow,
	# no extra draw; it is off in first person, where the body is hidden.
	_hero_fill = OmniLight3D.new()
	_hero_fill.name = "HeroFill"
	_hero_fill.light_cull_mask = 1 << (OWN_BODY_RENDER_LAYER - 1)
	_hero_fill.omni_range = 6.0
	_hero_fill.omni_attenuation = 0.0     # flat: the same at 1 m (pulled in by a wall) as at 3 m
	_hero_fill.light_energy = 0.32
	_hero_fill.light_color = Color(0.82, 0.86, 1.0)
	_hero_fill.light_specular = 0.2
	_hero_fill.shadow_enabled = false
	_hero_fill.position = Vector3(-0.5, 0.7, 0.2)
	camera.add_child(_hero_fill)
	if target:
		target = target   # run the setter now that children exist
	set_view(view)


func set_view(new_view: View) -> void:
	view = new_view
	_apply_view(view)


## Aiming down sights always looks through the sights (first person), even in TPP — like most
## mobile shooters. `view` stays the player's choice; this only changes what is shown.
func _apply_view(shown: View) -> void:
	_effective_view = shown
	if not is_node_ready():
		return
	if shown == View.TPP:
		_arm.spring_length = TPP_DISTANCE
		_arm.position = TPP_SHOULDER
		camera.cull_mask = 0xFFFFF
		camera.near = 0.05
		if _hero_fill:
			_hero_fill.visible = true
	else:
		_arm.spring_length = 0.0
		_arm.position = Vector3(0.0, 0.0, -0.08)
		# D-1606: driving, you see your own arms on the wheel and your knees (the eyes are in front of the face, and a
		# head has no inside); on foot the first-person gun and hands stand in for the body.
		var seated := target != null and target.vehicle != null
		camera.cull_mask = 0xFFFFF if seated else 0xFFFFF & ~(1 << (OWN_BODY_RENDER_LAYER - 1))
		camera.near = 0.02                   # the hands' gun sits close to the eye
		if _hero_fill:
			_hero_fill.visible = false


func toggle_view() -> void:
	set_view(View.FPP if view == View.TPP else View.TPP)


func view_name() -> String:
	return View.keys()[view]


func _process(delta: float) -> void:
	if target == null:
		return
	_eye = lerpf(_eye, target.eye_height(), clampf(EYE_EASE * delta, 0.0, 1.0))
	var feet := target.get_global_transform_interpolated().origin
	global_position = feet + Vector3(0.0, _eye, 0.0)
	if _effective_view == View.FPP and target.vehicle:
		var eye := target.seated_eye()
		if eye != Vector3.INF:
			global_position = eye
	rotation = Vector3(0.0, yaw, 0.0)
	var over := 1.0 if _effective_view == View.FPP and target.is_mantling() else 0.0      # D-1612: a glance down at the edge
	_over = move_toward(_over, over, delta * (5.0 if over > 0.0 else 3.0))
	var dip := smoothstep(0.0, 1.0, _over) if _over > 0.0 and not Settings.reduced_motion() else 0.0
	_pivot.rotation = Vector3(pitch - 0.16 * dip * clampf(1.0 + pitch, 0.0, 1.0), 0.0, 0.035 * dip)
	var ads := target.ads_amount
	var w := target.current_weapon()
	camera.fov = lerpf(BASE_FOV, w.data.ads_fov if w else BASE_FOV, ads)
	var shown := View.FPP if (view == View.FPP or ads > 0.5) else View.TPP
	if shown != _effective_view:
		_apply_view(shown)
	_drive_view(delta)
	_shake_view(delta)
	if view_model:
		view_model.update(_effective_view == View.FPP, delta)


func _ensure_view_model() -> void:
	if view_model == null:
		view_model = ViewModel.new()
		view_model.name = "ViewModel"
		camera.add_child(view_model)
	view_model.attach(target, camera)


## A slow, rolling sway (a few centimetres), not a jitter: two low frequencies on each axis.
func _shake_view(delta: float) -> void:
	if shake <= 0.0 and camera.h_offset == 0.0 and camera.v_offset == 0.0:
		return
	_shake_t += delta
	var t := _shake_t
	var a := 0.07 * shake
	camera.h_offset = a * (sin(t * 7.3) * 0.6 + sin(t * 12.1 + 1.3) * 0.4)
	camera.v_offset = a * (sin(t * 8.7 + 0.5) * 0.6 + sin(t * 14.3 + 2.1) * 0.4)


## SYS-W12: driving pulls the camera back and centres it behind the vehicle (the vehicle never blocks it).
var _riding: Vehicle


func _drive_view(delta: float) -> void:
	var v: Vehicle = target.vehicle
	if v != _riding:
		if _riding and is_instance_valid(_riding):
			_arm.remove_excluded_object(_riding.get_rid())
		_riding = v
		if v:
			_arm.add_excluded_object(v.get_rid())
		_apply_view(_effective_view)
	if v == null or _effective_view != View.TPP:
		return
	_arm.spring_length = lerpf(_arm.spring_length, v.data.length * 0.9 + 2.6, clampf(delta * 3.0, 0.0, 1.0))
	_arm.position = _arm.position.lerp(Vector3(0, 0.75, 0), clampf(delta * 4.0, 0.0, 1.0))
