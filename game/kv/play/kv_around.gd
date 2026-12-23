class_name KvAround
extends RefCounted
## What is around a body for warmth: a roof above, walls on the sides, the nearest fire, a person beside you.
## Phone and server ask the same, so both find the same warmth.

const BESIDE := 1.2                      ## m


static func of(body: PhysicsBody3D, fires: Array, people: Array) -> Dictionary:
	var space := body.get_world_3d().direct_space_state
	var at := body.global_position
	var from := at + Vector3.UP * 1.3
	var not_me: Array[RID] = [body.get_rid()]
	var hits := func(way: Vector3) -> float:
		return 0.0 if space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + way, 1, not_me)).is_empty() else 1.0
	var walls := 0.0
	for i in 8:
		walls += hits.call(Vector3(sin(TAU * i / 8.0), 0, cos(TAU * i / 8.0)) * 7.0) / 8.0
	var fire := 0.0
	for f: Vector3 in fires:
		fire = maxf(fire, 1.0 - smoothstep(1.2, 3.5, f.distance_to(at)))
	return {"roof": hits.call(Vector3.UP * 25.0), "walls": walls, "fire": fire, "person": 1.0 if people.any(func(p: Vector3) -> bool: return p.distance_to(at) < BESIDE) else 0.0}
