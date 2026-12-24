extends Node
## A walk through the lane among the strangers (K-26), through your own eyes. From minute 8, or into 3:17:
##   xvfb-run -a godot --path . --resolution 1280x576 --fixed-fps 30 --write-movie film.avi res://tests/tools/kv_passers_film.tscn -- [--minute 8] [--from 12] [--seconds 60] [--night 1] [--tier 1]

var night := KvNight.new()
var _t := 0.0
var _long := 60.0
var _yaw := -PI / 2


func _ready() -> void:
	var a: Dictionary = preload("res://game/core/cmdline.gd").current()
	Graphics.force_tier(int(a.get("tier", 1)))
	KvSurfaces.unpack = true
	add_child(night)
	Graphics.set_process(false)
	_long = float(a.get("seconds", 60))
	var x := float(a.get("from", 12))
	night.minute = float(a.get("minute", 8))
	night.lane.passers.new_night(int(a.get("night", 1)))
	night.walker.place(Vector3(x, night.lane.plan.street(x) + 0.05, 0.2), _yaw)
	night.walker.eye.first_person = a.has("eyes")


func _physics_process(dt: float) -> void:
	_t += dt
	if _t > _long:
		get_tree().quit()
		return
	var w := night.walker
	var at := w.body.global_position
	var here := Vector2(at.x, at.z)
	var side := 0.15                                         # somebody comes towards you: a step to the other side
	for o: KvPassers.One in night.lane.passers.here():
		var d := KvPassers.spot_of(o) - here
		if d.x > 0.0 and d.x < 4.5 and absf(d.y) < 0.9:
			side = clampf(KvPassers.spot_of(o).y + (0.95 if KvPassers.spot_of(o).y < 0.1 else -0.95), -0.75, 0.75)
			break
	var way := -PI / 2 - clampf((side - at.z) * 0.35, -0.35, 0.35)
	_yaw = lerp_angle(_yaw, way, 1.0 - exp(-2.2 * dt))
	w.eye.yaw = _yaw
	w.eye.pitch = -0.02 + 0.02 * sin(_t * 0.4)
	w.screen.move = Vector2(0, 0.0 if fposmod(_t, 24.0) > 19.0 or _t < 0.7 else 0.55)
