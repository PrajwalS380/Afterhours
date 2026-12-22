extends Node3D
## The Ferris wheel ride (DATE-006): the cabin stays where it is and everything outside moves the opposite way, while
## the wheel itself turns about its hub, so from inside it looks like the cabin rises over the fair, passes the top
## and comes back down. One turn in six minutes. Both phones show the same height because the turn comes from the
## clock, not from frame counts.

const TURN_S := 360.0
const GROUND := -2.9      ## the fairground, below the cabin floor at the bottom of the ride
var radius := 24.0
var wheel: Node3D
var gondolas: MultiMeshInstance3D   ## the other cabins: they hang level from their pivots as the wheel turns (D-1276)
var world_mats: Array[ShaderMaterial] = []   ## materials that paint by world position: they ride along (D-1603)
var env: Environment                         ## the haze stays on the fairground as we rise above it
var clock := func() -> float: return Time.get_unix_time_from_system()


func _process(_dt: float) -> void:
	ride_to(clock.call())


func angle_at(t: float) -> float:
	return TAU * fmod(t, TURN_S) / TURN_S


func ride_to(t: float) -> void:
	var a := angle_at(t)
	position = -Vector3(sin(a) * radius, radius - cos(a) * radius, 0.0)   # minus the cabin's spot (bottom = 0)
	for m in world_mats:
		m.set_shader_parameter("origin", position + Vector3(0, GROUND, 0))
	if env:
		env.fog_height = position.y + GROUND + 4.0
	if wheel:
		wheel.rotation.z = a
		if gondolas and gondolas.multimesh:
			for i in gondolas.multimesh.instance_count:
				gondolas.multimesh.set_instance_transform(i, FerrisParts.hang(i + 1, wheel.position, a, radius))


## How high the cabin is above the bottom of the ride, 0 … 2 × radius.
func height() -> float:
	return -position.y
