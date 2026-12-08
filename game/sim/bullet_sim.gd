class_name BulletSim
extends Node
## Bullets in flight (CBT-007 AC2–AC4, D-1054). A shot is checked for its first tick of flight at once (about 25–30 m
## for a rifle), so close fights feel exactly as before. A bullet still in the air after that is carried here, one
## tick of flight per physics tick, and hits whatever is in its path when it gets there: long shots on a moving target
## need leading. Only the shooter's own body decides damage (authority, T-26), when the bullet lands.
## Online, ServerMatch sets `rewind`, so each tick of flight is checked against the world as the shooter saw it then
## (the shot's lag offset is kept for the whole flight, AC4). Without a BulletSim in the tree, shots resolve at once.

const GROUP := "bullet_sim"
const TICK := 1.0 / 30.0
const MAX_IN_FLIGHT := 512               ## a hard cap; the oldest bullet lands as a miss beyond this

## (lag_ticks: int, action: Callable) → runs `action` with the world rewound by `lag_ticks` (server only).
var rewind: Callable
var _flying: Array = []                  ## [{shooter, data, bullet, exclude, lag}]


static func find(n: Node) -> BulletSim:
	if not n.is_inside_tree():
		return null
	for sim in n.get_tree().get_nodes_in_group(GROUP):
		if not sim.is_queued_for_deletion():
			return sim as BulletSim
	return null


func _ready() -> void:
	add_to_group(GROUP)
	process_physics_priority = 10        # after the bodies have moved this tick


func in_flight() -> int:
	return _flying.size()


func launch(shooter: PlayerBody, data: WeaponData, bullet: Dictionary, exclude: Array[RID], lag_ticks: int) -> void:
	_flying.append({"shooter": shooter, "data": data, "bullet": bullet, "exclude": exclude, "lag": lag_ticks})
	if _flying.size() > MAX_IN_FLIGHT:
		_flying.pop_front()


func _physics_process(_dt: float) -> void:
	step()


## One tick of flight for every bullet in the air.
func step() -> void:
	if _flying.is_empty():
		return
	var still: Array = []
	for f in _flying:
		var shooter: PlayerBody = f.shooter
		if not is_instance_valid(shooter) or not shooter.is_inside_tree():
			continue
		var space := shooter.get_world_3d().direct_space_state
		var out := {}                    # a lambda can't assign an outer local, but it can fill a dictionary
		var fly := func() -> void: out.merge(ShotResolver.fly(space, f.bullet, TICK, f.data, f.exclude))
		if rewind.is_valid() and int(f.lag) > 0:
			rewind.call(int(f.lag), fly)
		else:
			fly.call()
		if out.is_empty():
			still.append(f)
		else:
			shooter.resolve_bullet(out, f.data, float(f.bullet.flown))
	_flying = still
