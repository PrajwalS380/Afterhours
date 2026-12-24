class_name KvEye
extends Camera3D
## The camera of Kaalvansh (chapter 25): a person holds it. Behind one shoulder, or from the eyes; it has weight, comes
## a little late, breathes, and never goes into a wall. Nothing shakes without a cause.

const BACK := 2.75
const SIDE := 0.46
const UP := 1.45
const LATE_S := 0.06
const THICK := 0.16                      ## m the camera keeps from walls
const HAND := 0.0035                     ## rad of a steady hand's movement
const FOV := 58.0
const FAR := 6500.0                      ## m: the sky of KvFar

var yaw := 0.0
var pitch := -0.16                       ## a little down: the feet are in the picture
var first_person := false
var indoors := false                     ## a small room: there it always looks from the eyes, and glides out behind you outside (D-1783)
var inside := 0.0                        ## 0…1 of the way into the eyes
var shoulder := 1.0                      ## 1 right, −1 left
var calm := false                        ## no hand movement (chapter 23: motion sickness)
var closer := 0.0                        ## 0…1: a longer lens for a wide view
var _at := Vector3.INF
var _far := BACK
var _side := SIDE
var _t := 0.0


func _init() -> void:
	far = FAR


## `feet`: where the person stands; `head`: the eyes in the world; `out` 0…1 out of breath.
func follow(feet: Vector3, head: Vector3, low: float, out: float, dt: float, not_these: Array[RID] = []) -> void:
	_t += dt
	var late := 1.0 - exp(-dt / LATE_S)
	var turn := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch)
	inside = move_toward(inside, 1.0 if indoors else 0.0, dt / 0.45)
	if first_person or inside > 0.0:         # leaning over something must not put the eyes into a wall
		var axis := Vector3(feet.x, head.y, feet.z)
		var lean := head - axis
		if lean.length() > 0.02:
			head = axis + lean.normalized() * _free(get_world_3d().direct_space_state, axis, lean.normalized(), lean.length(), not_these)
	if first_person or inside >= 1.0:
		_at = head
		global_transform = Transform3D(turn * _hand(out), head)
		fov = lerpf(fov, 68.0, 1.0 - exp(-8.0 * dt))
		return
	var want := feet + Vector3.UP * (UP - 0.55 * low)
	_at = want if not _at.is_finite() or _at.distance_to(want) > 3.0 else _at.lerp(want, late)
	var space := get_world_3d().direct_space_state
	_side = lerpf(_side, SIDE * shoulder, 1.0 - exp(-7.0 * dt))
	var side := _free(space, _at, turn.x * signf(_side), absf(_side), not_these)
	var pivot := _at + turn.x * signf(_side) * side
	var far := _free(space, pivot, turn.z, BACK, not_these)
	_far = far if far < _far else lerpf(_far, far, 1.0 - exp(-4.0 * dt))      # in at once, out slowly
	global_transform = Transform3D(turn * _hand(out), pivot + turn.z * _far)
	fov = lerpf(fov, lerpf(FOV, 40.0, closer), 1.0 - exp(-2.5 * dt))
	if inside > 0.0:
		var k := smoothstep(0.0, 1.0, inside)
		global_position = global_position.lerp(head, k)
		fov = lerpf(fov, 68.0, k)


## You see with your own eyes: no shoulder in the picture.
func own() -> bool:
	return first_person or inside >= 1.0


func _free(space: PhysicsDirectSpaceState3D, from: Vector3, way: Vector3, far: float, not_these: Array[RID]) -> float:
	var q := PhysicsShapeQueryParameters3D.new()
	var s := SphereShape3D.new()
	s.radius = THICK
	q.shape = s
	q.transform = Transform3D(Basis.IDENTITY, from)
	q.motion = way * far
	q.collision_mask = 1
	q.exclude = not_these
	var r := space.cast_motion(q)
	return far * r[0] if not r.is_empty() else far


func _hand(out: float) -> Basis:
	if calm:
		return Basis.IDENTITY
	var a := HAND * (1.0 + 3.0 * out)
	return Basis(Vector3.RIGHT, a * (sin(_t * 1.1) * 0.6 + sin(_t * 2.7 + 1.0) * 0.3 + sin(_t * lerpf(1.6, 5.0, out)) * out)) \
		* Basis(Vector3.UP, a * (sin(_t * 0.8 + 2.0) * 0.6 + sin(_t * 1.9) * 0.3))
