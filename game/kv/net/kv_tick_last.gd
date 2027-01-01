extends Node
## The end of a tick, for KvTickClock.

var clock: KvTickClock


func _physics_process(_dt: float) -> void:
	clock.over()
