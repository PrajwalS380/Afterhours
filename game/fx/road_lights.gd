class_name RoadLights
extends Node
## Feeds the wet-road shader the lamps nearest the camera (LC-002, D-1055), so puddles mirror the right streetlights
## and neon wherever you are on a big map. The shader takes NightKit.MAX_ROAD_LIGHTS; a lamp that is off (a power cut)
## is skipped. Twice a second is plenty: lamps don't move.

const EVERY_S := 0.5

var roads: Array = []                   ## wet-road ShaderMaterials to feed
var _lights: Array[Light3D] = []
var _t := 0.0


func _ready() -> void:
	_rescan.call_deferred()


## Every lamp in the level (call again if lights are added later).
func _rescan() -> void:
	_lights.clear()
	var level := get_parent()
	if level:
		for n in level.find_children("*", "Light3D", true, false):
			if not n is DirectionalLight3D:
				_lights.append(n)
	_t = 0.0


func _process(dt: float) -> void:
	_t -= dt
	if _t > 0.0 or roads.is_empty():
		return
	_t = EVERY_S
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	if cam == null:
		return
	var near := nearest(_lights, cam.global_position, NightKit.MAX_ROAD_LIGHTS)
	for m in roads:
		if m is ShaderMaterial:
			NightKit.set_road_lights(m, near)


## The `count` brightest-nearby lamps that are on, as {pos, color, energy} (also used by tests).
static func nearest(lights: Array[Light3D], from: Vector3, count: int) -> Array:
	var on: Array = []
	for l in lights:
		if is_instance_valid(l) and l.is_visible_in_tree() and l.light_energy > 0.0:
			on.append(l)
	on.sort_custom(func(a: Light3D, b: Light3D) -> bool:
		return a.global_position.distance_squared_to(from) < b.global_position.distance_squared_to(from))
	var out: Array = []
	for l: Light3D in on.slice(0, count):
		out.append({"pos": l.global_position, "color": l.light_color, "energy": minf(l.light_energy, l.get_meta("shine", l.light_energy))})
	return out
