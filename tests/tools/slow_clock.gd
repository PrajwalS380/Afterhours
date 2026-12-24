class_name SlowClock
extends Node
## Several games on one slow computer in step with each other: each takes its pictures at the same slower pace, so a shared
## night can be filmed here from two phones at once. Start each with --fixed-fps 30 and -- --slow 12 (twelve times slower).

var by := 1.0
var _next := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _process(_dt: float) -> void:
	var now := Time.get_ticks_usec()
	_next = now if _next == 0 or now - _next > 3000000 else _next
	if _next > now:
		OS.delay_usec(_next - now)
	_next += int(1000000.0 / 30.0 * by)
