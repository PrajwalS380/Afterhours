class_name LagCompensation
extends RefCounted
## Server-side rewind (CBT-003): remembers where everyone stood on recent ticks, and resolves a shot with
## everyone else put back where the shooter saw them (at most MAX_TICKS = 200 ms ago).

const MAX_TICKS := 6
const KEEP_TICKS := 12

var _history: Array = []   ## [{tick, pos: Array[Vector3]}]


func record(tick: int, bodies: Array) -> void:
	var positions := []
	for b in bodies:
		positions.append((b as Node3D).global_position)
	_history.append({"tick": tick, "pos": positions})
	if _history.size() > KEEP_TICKS:
		_history.pop_front()


## Runs `action` with every body except `shooter` moved to where it was on `view_tick`.
## If that tick is too old (or unknown), the shot is resolved against the present.
func with_rewind(now_tick: int, view_tick: int, bodies: Array, shooter: Node3D, action: Callable) -> void:
	var frame := {}
	if now_tick - view_tick <= MAX_TICKS:
		for h in _history:
			if h.tick == view_tick:
				frame = h
	if frame.is_empty():
		action.call()
		return
	var saved := []
	for i in bodies.size():
		var b: Node3D = bodies[i]
		saved.append(b.global_position)
		var out: bool = b is PlayerBody and (b as PlayerBody).is_out()
		if b != shooter and not out and i < frame.pos.size():
			b.global_position = frame.pos[i]
			_sync(b)
	action.call()
	for i in bodies.size():
		var b: Node3D = bodies[i]
		if b != shooter:
			b.global_position = saved[i]
			_sync(b)


static func _sync(b: Node3D) -> void:
	if b is PlayerBody:
		(b as PlayerBody).sync_hitboxes()
