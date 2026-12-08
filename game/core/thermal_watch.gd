class_name ThermalWatch
extends Node
## Phone heat → one quality step down per warning (GFX-004 AC3, GFX-001 AC7). Android 10+ reports a thermal status
## (PowerManager.getCurrentThermalStatus: 0 none, 1 light, 2 moderate, 3 severe, 4 critical, 5 emergency, 6 shutdown).
## We read it every POLL_S through Godot's built-in Android runtime (no plugin) and call Graphics.thermal_warning()
## each time it climbs to MODERATE or higher. Anywhere it can't be read (desktop, older Android, a failure), this
## does nothing and the frame-time fallback stays the safety net (GFX-004 edge case "No thermal API").

const POLL_S := 10.0
const MODERATE := 2

var last_status := 0
var available := false
var _power: Object                   ## JavaObject for android.os.PowerManager
var _t := 0.0

signal warned(status: int)


func _ready() -> void:
	_power = _power_manager()
	available = _power != null
	process_mode = Node.PROCESS_MODE_ALWAYS


## A warning when the status rises to MODERATE or above (each further rise is one more warning; cooling resets).
static func is_warning(previous: int, now: int) -> bool:
	return now >= MODERATE and now > previous


## Feeds one reading; returns true if it was a warning. Public so tests can drive it without a phone.
func feed(status: int) -> bool:
	var warn := is_warning(last_status, status)
	last_status = status
	if warn:
		warned.emit(status)
	return warn


func _process(delta: float) -> void:
	if not available:
		return
	_t += delta
	if _t < POLL_S:
		return
	_t = 0.0
	var status := _read()
	if status >= 0 and feed(status):
		Graphics.thermal_warning()


func _read() -> int:
	if _power == null or not _power.has_method("getCurrentThermalStatus"):
		return -1
	return int(_power.call("getCurrentThermalStatus"))


static func _power_manager() -> Object:
	if OS.get_name() != "Android" or not Engine.has_singleton("AndroidRuntime"):
		return null
	var activity: Object = Engine.get_singleton("AndroidRuntime").call("getActivity")
	if activity == null:
		return null
	var pm: Object = activity.call("getSystemService", "power")
	return pm if pm != null and pm.has_method("getCurrentThermalStatus") else null
