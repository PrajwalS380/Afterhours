class_name KvRoomSound
extends RefCounted
## A room sounds like its size (AD-3): a few looks all round say how far the walls are and how much is open, and the echo on
## the steps, doors and lids follows. In the open there is none: there it was a thin wire that twanged (D-1869).

const FAR := 18.0                        ## m: a wall farther away doesn't make a room
const OPEN := 0.34                       ## part of all looks that find nothing: from here on it isn't a room
const UP := 5                            ## looks at what is overhead
const ROUND := 9
const EVERY := 0.4                       ## s

var size := 0.0                          ## m from here to the walls, on the whole
var open := 1.0
var sky := 1.0
var wet := 0.0
var _in := 0.0


## {"open": 0…1, "sky": 0…1 of what is overhead, "size": m}. `not_these`: bodies that are no walls.
static func measure(space: PhysicsDirectSpaceState3D, at: Vector3, not_these: Array[RID] = []) -> Dictionary:
	var free := 0
	var sky := 0
	var sum := 0.0
	for i in UP + ROUND:
		var a := TAU * i / (UP if i < UP else ROUND)
		var h := space.intersect_ray(PhysicsRayQueryParameters3D.create(at, at + Vector3(sin(a) * 0.3, 1.0, cos(a) * 0.3).normalized() * FAR if i < UP else at + Vector3(sin(a), 0.08, cos(a)) * FAR, 1, not_these))
		if h.is_empty():
			free += 1
			if i < UP:
				sky += 1
		else:
			sum += at.distance_to(h.position)
	return {"open": float(free) / (UP + ROUND), "sky": float(sky) / UP, "size": sum / maxi(UP + ROUND - free, 1)}


## How strong the echo is. A lane between high walls is no room: what has no roof has no echo.
static func echo(m: Dictionary) -> float:
	return (1.0 - smoothstep(0.10, OPEN, m.open)) * (1.0 - smoothstep(0.1, 0.5, m.sky)) * lerpf(0.07, 0.20, smoothstep(1.5, 9.0, m.size))


func step(dt: float, space: PhysicsDirectSpaceState3D, at: Vector3, not_these: Array[RID]) -> void:
	_in -= dt
	if _in <= 0.0:
		_in = EVERY
		var m := measure(space, at, not_these)
		size = m.size
		open = m.open
		sky = m.sky
	wet = lerpf(wet, echo({"open": open, "sky": sky, "size": size}), 1.0 - exp(-4.0 * dt))


## Puts it on a bus. A small room is short and dull, a hall long and a bit brighter.
func on(bus: String) -> void:
	var b := KvSound.bus(bus)
	var i := 0
	while i < AudioServer.get_bus_effect_count(b) and not AudioServer.get_bus_effect(b, i) is AudioEffectReverb:
		i += 1
	if i == AudioServer.get_bus_effect_count(b):
		var made := AudioEffectReverb.new()
		made.dry = 1.0
		made.predelay_feedback = 0.0
		made.hipass = 0.18
		made.spread = 0.6
		AudioServer.add_bus_effect(b, made, i)
	var r: AudioEffectReverb = AudioServer.get_bus_effect(b, i)
	var big := smoothstep(1.5, 9.0, size)
	r.wet = wet
	r.room_size = lerpf(0.26, 0.74, big)
	r.damping = lerpf(0.95, 0.72, big)
	r.predelay_msec = clampf(size * 2.0 / 343.0 * 1000.0, 20.0, 60.0)
	AudioServer.set_bus_effect_enabled(b, i, wet > 0.004)
