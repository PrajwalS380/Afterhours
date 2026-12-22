class_name ShotResolver
extends RefCounted
## Works out where one bullet goes and what it hits (CBT-003, CBT-007).
## - Spread is random but *seeded* (shooter, tick, shot number), so the server can reproduce it exactly.
## - The bullet follows a ballistic path with gravity: long shots drop (realistic, rewards skill).
## - Flight time (CBT-007, D-1054): `fly` moves a bullet for a given time, so a BulletSim can carry long shots
##   over several ticks (moving targets need leading). `trace` is the whole flight at once (no BulletSim).

const GRAVITY := 9.81
const SEGMENT_TIME := 1.0 / 60.0  ## s of flight per ray segment: two per 30 Hz tick, so flight keeps real time

const WORLD_MASK := 1           ## layer 1: level geometry
const HITBOX_MASK := 1 << 2     ## layer 3: hit zones of players and targets


## Returns a direction inside a cone of `spread_deg` around `forward`, chosen by `seed`.
static func spread_direction(forward: Vector3, spread_deg: float, seed: int) -> Vector3:
	if spread_deg <= 0.0:
		return forward.normalized()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var angle := deg_to_rad(spread_deg) * sqrt(rng.randf())   # uniform over the disc
	var around := rng.randf() * TAU
	var side := forward.cross(Vector3.UP)
	if side.length_squared() < 0.0001:
		side = forward.cross(Vector3.RIGHT)
	side = side.normalized()
	var tilted := forward.rotated(side, angle)
	return tilted.rotated(forward.normalized(), around).normalized()


static func shot_seed(shooter_id: int, tick: int, shot_index: int) -> int:
	return hash([shooter_id, tick, shot_index])


## Traces a bullet. Returns {hit: bool, position, distance, collider, zone ("" if not a hitbox)}.
static func trace(space: PhysicsDirectSpaceState3D, origin: Vector3, direction: Vector3,
		weapon: WeaponData, exclude: Array[RID]) -> Dictionary:
	return fly(space, start(origin, direction, weapon), INF, weapon, exclude)


## A bullet leaving the muzzle: {pos, vel, travelled, flown}.
static func start(origin: Vector3, direction: Vector3, weapon: WeaponData) -> Dictionary:
	return {"pos": origin, "vel": direction.normalized() * weapon.muzzle_velocity, "travelled": 0.0, "flown": 0.0}


## Moves the bullet `bullet` (changed in place) for up to `seconds` of flight. Returns the trace result when it hits
## something or reaches max range; {} if it is still in the air.
static func fly(space: PhysicsDirectSpaceState3D, bullet: Dictionary, seconds: float, weapon: WeaponData,
		exclude: Array[RID]) -> Dictionary:
	var pos: Vector3 = bullet.pos
	var vel: Vector3 = bullet.vel
	var travelled: float = bullet.travelled
	var budget := seconds
	while travelled < weapon.max_range:
		if budget < SEGMENT_TIME * 0.5:
			bullet.pos = pos
			bullet.vel = vel
			bullet.travelled = travelled
			return {}
		budget -= SEGMENT_TIME
		bullet.flown = float(bullet.flown) + SEGMENT_TIME
		var next := pos + vel * SEGMENT_TIME + Vector3(0.0, -0.5 * GRAVITY * SEGMENT_TIME * SEGMENT_TIME, 0.0)
		var query := PhysicsRayQueryParameters3D.create(pos, next, WORLD_MASK | HITBOX_MASK, exclude)
		var hit := space.intersect_ray(query)
		if not hit.is_empty():
			var d: float = travelled + pos.distance_to(hit.position)
			var collider: Object = hit.collider
			var zone := ""
			if collider is Hitbox:
				zone = (collider as Hitbox).zone
			return {"hit": true, "position": hit.position, "distance": d, "collider": collider, "zone": zone,
				"shape": hit.shape, "normal": hit.normal}
		travelled += pos.distance_to(next)
		pos = next
		vel.y -= GRAVITY * SEGMENT_TIME
	return {"hit": false, "position": pos, "distance": travelled, "collider": null, "zone": ""}
