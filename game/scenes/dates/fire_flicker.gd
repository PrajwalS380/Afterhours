extends OmniLight3D
## A bonfire's light (DATE-006): energy and position wobble a little, never in step, like a real fire.

var base_energy := 0.0
var _t := 0.0
var _origin := Vector3.ZERO


func _ready() -> void:
	base_energy = light_energy
	_origin = position


func _process(dt: float) -> void:
	_t += dt
	var f := sin(_t * 7.3) * 0.5 + sin(_t * 13.1 + 1.7) * 0.3 + sin(_t * 23.0 + 0.4) * 0.2
	light_energy = base_energy * (1.0 + f * 0.18)
	position = _origin + Vector3(sin(_t * 5.1) * 0.05, sin(_t * 9.7) * 0.04, cos(_t * 6.3) * 0.05)
