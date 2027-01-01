class_name KvTickClock
extends Node
## What one tick of a game server costs (LB-4): from the first node that works in it to the last, and how much of it was
## the packets. A tick has 33 ms; what it takes beyond that, every player feels.

const FIRST := -1000
const BUDGET_US := 33333

var ticks: PackedInt32Array = []
var _from := 0
var _in := -1                            ## the tick it began in
var _last := Node.new()


func _init() -> void:
	name = "Clock"
	process_physics_priority = FIRST
	_last.name = "Last"
	_last.process_physics_priority = -FIRST
	_last.set_script(preload("res://game/kv/net/kv_tick_last.gd"))
	_last.clock = self
	add_child(_last)


func _physics_process(_dt: float) -> void:
	_from = Time.get_ticks_usec()
	_in = Engine.get_physics_frames()


func over() -> void:
	if _in == Engine.get_physics_frames():   # a night that rested isn't a long tick
		ticks.append(Time.get_ticks_usec() - _from)


## "3.10 ms mean, 5.20 ms 99%, 8.00 ms worst, 0 late", and begins again.
func told() -> String:
	if ticks.is_empty():
		return "-"
	var sum := 0
	var late := 0
	for us in ticks:
		sum += us
		late += 1 if us > BUDGET_US else 0
	ticks.sort()
	var s := "%.2f ms mean, %.2f ms 99%%, %.2f ms worst, %d late" % [sum / 1000.0 / ticks.size(), ticks[int((ticks.size() - 1) * 0.99)] / 1000.0, ticks[-1] / 1000.0, late]
	ticks.clear()
	return s
