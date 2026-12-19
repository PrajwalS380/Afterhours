class_name AppTheme
extends RefCounted
## D-1318: one look for every control in the app, built in code (no editor needed) and set on the root window, so
## every button, field, slider, scroll bar and panel is dark glass with a thin edge instead of Godot's grey default.
## Hover lights the edge cyan, a press turns it neon pink, disabled controls fade. Screens can still override.

const GLASS := Color(0.085, 0.1, 0.145, 0.9)
const GLASS_HI := Color(0.13, 0.15, 0.21, 0.94)
const GLASS_LO := Color(0.05, 0.06, 0.09, 0.95)
const EDGE := Color(1, 1, 1, 0.11)


static func _box(bg: Color, edge: Color, width := 1, radius := 4, mx := 14.0, my := 6.0) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = bg
	b.border_color = edge
	b.set_border_width_all(width)
	b.set_corner_radius_all(radius)
	b.content_margin_left = mx
	b.content_margin_right = mx
	b.content_margin_top = my
	b.content_margin_bottom = my
	b.anti_aliasing = true
	return b


static func build() -> Theme:
	var th := Theme.new()
	for type in ["Button", "OptionButton", "MenuButton"]:
		var normal := _box(GLASS, EDGE)
		normal.border_width_bottom = 2
		normal.shadow_color = Color(0, 0, 0, 0.35)
		normal.shadow_size = 3
		normal.shadow_offset = Vector2(0, 2)
		th.set_stylebox("normal", type, normal)
		var hover := _box(GLASS_HI, Color(UiKit.CYAN, 0.55))
		hover.border_width_bottom = 2
		th.set_stylebox("hover", type, hover)
		th.set_stylebox("pressed", type, _box(GLASS_LO, Color(UiKit.NEON, 0.85), 2))
		th.set_stylebox("hover_pressed", type, _box(Color(UiKit.NEON, 0.16), UiKit.NEON, 2))
		th.set_stylebox("disabled", type, _box(Color(GLASS, 0.5), Color(1, 1, 1, 0.05)))
		var focus := _box(Color(0, 0, 0, 0), Color(UiKit.CYAN, 0.9), 2)
		focus.draw_center = false
		th.set_stylebox("focus", type, focus)
		th.set_color("font_color", type, UiKit.TEXT)
		th.set_color("font_hover_color", type, Color.WHITE)
		th.set_color("font_focus_color", type, Color.WHITE)
		th.set_color("font_pressed_color", type, UiKit.NEON)
		th.set_color("font_hover_pressed_color", type, UiKit.NEON)
		th.set_color("font_disabled_color", type, Color(UiKit.MUTED, 0.6))
		th.set_color("font_outline_color", type, Color(0, 0, 0, 0.6))
	for type in ["CheckButton", "CheckBox"]:
		var flat := _box(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0)
		for st in ["normal", "pressed", "hover_pressed", "disabled"]:
			th.set_stylebox(st, type, flat)
		th.set_stylebox("hover", type, _box(Color(1, 1, 1, 0.04), Color(0, 0, 0, 0), 0))
		th.set_color("font_color", type, UiKit.TEXT)
		th.set_color("font_hover_color", type, Color.WHITE)
		th.set_color("font_pressed_color", type, Color.WHITE)
		th.set_color("font_disabled_color", type, Color(UiKit.MUTED, 0.6))
	for type in ["LineEdit", "TextEdit", "SpinBox"]:
		th.set_stylebox("normal", type, _box(GLASS_LO, Color(1, 1, 1, 0.16), 1, 4, 12.0, 8.0))
		th.set_stylebox("focus", type, _box(Color(0, 0, 0, 0), Color(UiKit.CYAN, 0.9), 2, 4, 12.0, 8.0))
		th.set_stylebox("read_only", type, _box(Color(GLASS_LO, 0.6), Color(1, 1, 1, 0.06), 1, 4, 12.0, 8.0))
		th.set_color("font_color", type, UiKit.TEXT)
		th.set_color("font_placeholder_color", type, Color(UiKit.MUTED, 0.75))
		th.set_color("caret_color", type, UiKit.CYAN)
		th.set_color("selection_color", type, Color(UiKit.CYAN, 0.3))
	for type in ["Panel", "PanelContainer"]:
		th.set_stylebox("panel", type, _box(UiKit.PANEL, Color(1, 1, 1, 0.07), 1, 10, 14.0, 12.0))
	th.set_stylebox("panel", "PopupMenu", _box(GLASS_LO, Color(1, 1, 1, 0.14), 1, 6, 8.0, 8.0))
	th.set_stylebox("hover", "PopupMenu", _box(Color(UiKit.CYAN, 0.16), Color(0, 0, 0, 0), 0))
	th.set_color("font_color", "PopupMenu", UiKit.TEXT)
	th.set_color("font_hover_color", "PopupMenu", Color.WHITE)
	th.set_stylebox("panel", "TooltipPanel", _box(GLASS_LO, Color(UiKit.CYAN, 0.4), 1, 4, 10.0, 6.0))
	th.set_color("font_color", "Label", UiKit.TEXT)
	# Sliders: a thin dark track, the filled part neon.
	var track := _box(Color(1, 1, 1, 0.1), Color(0, 0, 0, 0), 0, 3, 0.0, 3.0)
	var fill := _box(Color(UiKit.NEON, 0.85), Color(0, 0, 0, 0), 0, 3, 0.0, 3.0)
	for type in ["HSlider", "VSlider"]:
		th.set_stylebox("slider", type, track)
		th.set_stylebox("grabber_area", type, fill)
		th.set_stylebox("grabber_area_highlight", type, fill)
	# Scroll bars: no track, a slim rounded thumb.
	for type in ["VScrollBar", "HScrollBar"]:
		th.set_stylebox("scroll", type, _box(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0, 3, 3.0, 3.0))
		th.set_stylebox("grabber", type, _box(Color(1, 1, 1, 0.18), Color(0, 0, 0, 0), 0, 3, 3.0, 3.0))
		th.set_stylebox("grabber_highlight", type, _box(Color(UiKit.CYAN, 0.45), Color(0, 0, 0, 0), 0, 3, 3.0, 3.0))
		th.set_stylebox("grabber_pressed", type, _box(Color(UiKit.CYAN, 0.7), Color(0, 0, 0, 0), 0, 3, 3.0, 3.0))
	th.set_stylebox("panel", "TabContainer", _box(Color(GLASS, 0.6), Color(1, 1, 1, 0.07), 1, 6))
	th.set_stylebox("tab_selected", "TabContainer", _box(GLASS_HI, Color(UiKit.NEON, 0.8), 0, 4, 16.0, 8.0))
	th.set_stylebox("tab_unselected", "TabContainer", _box(Color(GLASS, 0.6), Color(0, 0, 0, 0), 0, 4, 16.0, 8.0))
	th.set_stylebox("tab_hovered", "TabContainer", _box(GLASS_HI, Color(0, 0, 0, 0), 0, 4, 16.0, 8.0))
	th.set_stylebox("fill", "ProgressBar", fill)
	th.set_stylebox("background", "ProgressBar", track)
	th.set_stylebox("separator", "HSeparator", _box(Color(1, 1, 1, 0.08), Color(0, 0, 0, 0), 0, 0, 0.0, 0.0))
	return th


static var installed := false


## Merges the look into the engine's default theme once, so it reaches every control, even under a CanvasLayer
## (a theme set on a window stops at non-Control nodes). The Graphics autoload calls this; the server skips it.
static func install() -> void:
	if installed:
		return
	installed = true
	ThemeDB.get_default_theme().merge_with(build())
