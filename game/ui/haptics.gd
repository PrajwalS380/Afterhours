class_name Haptics
extends RefCounted
## Phone vibration for combat (UX-006): on/off and strength in Settings → Controls. Silent on desktops.

static func buzz(ms: int, amplitude: float) -> void:
	if not bool(Settings.get_value("controls", "haptics")):
		return
	var strength := clampf(float(Settings.get_value("controls", "haptic_strength")), 0.0, 1.0)
	if strength <= 0.0:
		return
	Input.vibrate_handheld(ms, clampf(amplitude * strength, 0.05, 1.0))
