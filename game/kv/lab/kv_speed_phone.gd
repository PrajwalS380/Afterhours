class_name KvSpeedPhone
extends RefCounted
## What the phone says about itself: heat step (0 none … 6 off), headroom (1.0 = it will slow down) and battery in °C.
## -1 where a phone doesn't tell. Uses Godot's built-in Android runtime, no plugin.

const STEPS := ["cool", "a little warm", "warm", "hot", "too hot", "emergency", "off"]

var _power: Object
var _activity: Object


func _init() -> void:
	if OS.get_name() == "Android" and Engine.has_singleton("AndroidRuntime"):
		_activity = Engine.get_singleton("AndroidRuntime").call("getActivity")
		_power = ThermalWatch._power_manager()


func heat() -> Dictionary:
	var out := {"status": -1, "headroom": -1.0, "battery": -1.0}
	if _power:
		out.status = int(_power.call("getCurrentThermalStatus"))
		if _power.has_method("getThermalHeadroom"):
			var h: Variant = _power.call("getThermalHeadroom", 10)
			if h is float and is_finite(h):
				out.headroom = h
	out.battery = _battery()
	return out


func _battery() -> float:
	var tenths := _told("temperature")
	return tenths / 10.0 if tenths > 0 else -1.0


## How full, in percent. −1: not told.
func charge() -> int:
	return _told("level")


func plugged() -> bool:
	return _told("plugged") > 0


## A number from the system's last word about the battery.
func _told(what: String) -> int:
	if _activity == null:
		return -1
	var filter_class: Object = JavaClassWrapper.wrap("android.content.IntentFilter")
	if filter_class == null:
		return -1
	var filter: Object = filter_class.call("IntentFilter", "android.intent.action.BATTERY_CHANGED")
	if filter == null:
		return -1
	var intent: Variant = _activity.call("registerReceiver", null, filter)
	if not intent is Object or intent == null:
		return -1
	var n: Variant = intent.call("getIntExtra", what, -1)
	return n if n is int else -1


static func memory() -> Dictionary:
	var m := OS.get_memory_info()
	return {"ram_gb": float(m.get("physical", 0)) / 1073741824.0, "free_mb": float(m.get("available", 0)) / 1048576.0,
		"picture_mb": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0,
		"own_mb": _own_mb()}


## The memory this app really holds, from the system's own list (Linux and Android).
static func _own_mb() -> float:
	var f := FileAccess.open("/proc/self/status", FileAccess.READ)
	if f == null:
		return -1.0
	for i in 60:
		var line := f.get_line()
		if line.begins_with("VmRSS:"):
			return float(line.trim_prefix("VmRSS:").strip_edges().split(" ")[0]) / 1024.0
	return -1.0
