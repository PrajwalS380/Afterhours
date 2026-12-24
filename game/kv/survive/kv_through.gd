class_name KvThrough
extends RefCounted
## A bullet behind thin cover (D-1840). Cloth doesn't stop it, a door takes half of a revolver's force and a quarter of a
## rifle's, a wall takes all. Only the plain blocks count, which server and phone share, never what is only drawn.

const DEEP := 0.45                       ## m: thicker than this nothing gets through
const LEAST := 0.15                      ## of its force: less is no bullet any more
const MOST := 3                          ## things one bullet goes through


## [{…as KvGuns.trace, "left": 0…1}, …]: where it ends each time, with the force it still had there. The first is the whole bullet.
static func trace(space: PhysicsDirectSpaceState3D, from: Vector3, way: Vector3, people: Array, but: String, far: float, weight: float, solid: KvSkins) -> Array:
	var out := []
	var left := 1.0
	var gone := 0.0
	var at := from
	for i in MOST + 1:
		var h := KvGuns.trace(space, at, way, people, but, far - gone)
		h.far += gone
		h.left = left
		out.append(h)
		if not h.wall or space == null or i == MOST:
			break
		var on := space.intersect_ray(PhysicsRayQueryParameters3D.create(h.at - way * 0.02, h.at + way * 0.02, 1))
		if on.is_empty():
			break
		var thick := _thick(space, h.at, way, on.rid)
		if thick < 0.0:
			break
		left *= KvCover.stops(solid.of_body(on.collider, on.shape).kind, thick, weight * left)
		if left < LEAST:
			break
		at = h.at + way * (thick + 0.01)
		gone = from.distance_to(at)
	return out


## How far it is to the other side, seen from there. -1: too far, or another thing is right behind it.
static func _thick(space: PhysicsDirectSpaceState3D, at: Vector3, way: Vector3, body: RID) -> float:
	var q := PhysicsRayQueryParameters3D.create(at + way * DEEP, at - way * 0.01, 1)
	q.hit_from_inside = true
	var last := -1.0
	for i in 4:                              # the last skin on the way back that belongs to it
		var h := space.intersect_ray(q)
		if h.is_empty():
			return last
		if h.normal == Vector3.ZERO:         # begins inside something: too thick
			return -1.0
		if h.rid == body:
			return maxf(at.distance_to(h.position), 0.001)
		last = -1.0
		q.exclude = q.exclude + [h.rid]
	return last
