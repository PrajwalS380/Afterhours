class_name PerfOverlay
extends Label
## Performance readout (GFX-003): FPS, frame time, draw calls, objects, quality tier and render scale.
## Turned on in SET → "Show performance".

var _timer := 0.0


func _ready() -> void:
	# D-1332: centred under the compass strip (its marks end near y 58), clear of MENU / SET and the minimap.
	position = Vector2(0, 66)
	add_theme_font_size_override("font_size", 17)
	add_theme_color_override("font_color", Color("7dff9a"))
	add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	add_theme_constant_override("outline_size", 5)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	visible = bool(Settings.get_value("graphics", "show_performance"))
	position.x = (get_viewport_rect().size.x - size.x) * 0.5
	_timer -= delta
	if not visible or _timer > 0.0:
		return
	_timer = 0.5
	var draws := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	var objects := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME)
	text = "%d FPS · %.1f ms · %d draws · %d objects · %s ×%.2f · physics %.1f ms" % [
		Engine.get_frames_per_second(), 1000.0 / maxf(Engine.get_frames_per_second(), 1.0), draws, objects,
		Graphics.tier_name(), get_viewport().scaling_3d_scale, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0]
