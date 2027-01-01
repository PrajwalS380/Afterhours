class_name KvLean
extends RefCounted
## Round the corner without a button (D-1826): whoever aims into a wall whose edge is right beside them leans out past it.
## Worked out from where somebody stands and looks, so phone and server come to the same answer and nothing is sent.

const FAR := 0.42                        ## m the head goes to the side
const WALL := 1.15                       ## m: a wall nearer than this is cover
const OPEN := 3.5                        ## m that must be free past the edge
const FAST := 2.2                        ## m/s: nobody leans while running
const TAKES_S := 0.22
const UP := 0.44                         ## m a low head comes up to see over a wall


## −1 left, 0 straight, 1 right. `eye`: the head standing straight; `was`: the side now, kept while it's of use.
static func side(space: PhysicsDirectSpaceState3D, eye: Vector3, yaw: float, was := 0.0) -> int:
	var turn := Basis(Vector3.UP, yaw)
	var ahead := -turn.z
	if _free(space, eye, ahead * (WALL + (0.15 if was != 0.0 else 0.0))):
		return 0
	for s: int in ([-1, 1] if was < 0.0 else [1, -1]):
		var out := turn.x * float(s)
		if _free(space, eye, out * (FAR + 0.14)) and _free(space, eye + out * FAR, ahead * OPEN) and _free(space, eye + out * (FAR - 0.10), ahead * WALL):
			return s
	return 0


## Is there room for the head on that side? Whoever leans because they want to needs no wall before them (D-1993).
static func room(space: PhysicsDirectSpaceState3D, eye: Vector3, yaw: float, to: int) -> bool:
	return _free(space, eye, Basis(Vector3.UP, yaw).x * float(to) * (FAR + 0.14))


## Low behind a wall: does the head find air above it, to look and shoot over?
static func over(space: PhysicsDirectSpaceState3D, eye: Vector3, yaw: float, was := 0.0) -> bool:
	var ahead := -Basis(Vector3.UP, yaw).z
	if _free(space, eye, ahead * (WALL + (0.15 if was > 0.0 else 0.0))):
		return false
	var top := eye + Vector3.UP * UP
	return _free(space, eye, Vector3.UP * (UP + 0.16)) and _free(space, top, ahead * OPEN) and _free(space, top + Vector3.DOWN * 0.12, ahead * WALL)


static func _free(space: PhysicsDirectSpaceState3D, from: Vector3, way: Vector3) -> bool:
	return space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + way, 1)).is_empty()
