class_name SafeArea
extends RefCounted
## Notches and rounded corners (UX-005 AC3): how far menus and touch buttons stay in from each screen edge.
## Android reports the safe area in window pixels; menus work in canvas units (UI scale changes them), so we convert.
## On desktops and in tests there is no notch: all zeros (unless `override` is set).

static var override := {}            ## tests: {"left", "top", "right", "bottom"} in canvas units


## Insets in canvas units from a safe rect inside a screen of `screen_px` pixels, drawn on a canvas `canvas` big.
static func insets_of(safe_px: Rect2i, screen_px: Vector2i, canvas: Vector2) -> Dictionary:
	if screen_px.x <= 0 or screen_px.y <= 0 or safe_px.size.x <= 0 or safe_px.size.y <= 0:
		return {"left": 0.0, "top": 0.0, "right": 0.0, "bottom": 0.0}
	var k := Vector2(canvas.x / screen_px.x, canvas.y / screen_px.y)
	return {"left": maxf(0.0, safe_px.position.x * k.x), "top": maxf(0.0, safe_px.position.y * k.y),
		"right": maxf(0.0, (screen_px.x - safe_px.end.x) * k.x), "bottom": maxf(0.0, (screen_px.y - safe_px.end.y) * k.y)}


## This phone's insets for a canvas this big.
static func current(canvas: Vector2) -> Dictionary:
	if not override.is_empty():
		return override
	if not OS.has_feature("mobile"):
		return {"left": 0.0, "top": 0.0, "right": 0.0, "bottom": 0.0}
	return insets_of(DisplayServer.get_display_safe_area(), DisplayServer.window_get_size(), canvas)


## A normalised position (0..1 on both axes) placed inside the safe area of a canvas.
static func place(n: Vector2, canvas: Vector2, insets: Dictionary) -> Vector2:
	var tl := Vector2(insets.left, insets.top)
	var room := canvas - tl - Vector2(insets.right, insets.bottom)
	return tl + n * room


## The other way: a canvas point back to a normalised position inside the safe area (the HUD editor saves these).
static func unplace(p: Vector2, canvas: Vector2, insets: Dictionary) -> Vector2:
	var tl := Vector2(insets.left, insets.top)
	var room := canvas - tl - Vector2(insets.right, insets.bottom)
	return Vector2((p.x - tl.x) / maxf(room.x, 1.0), (p.y - tl.y) / maxf(room.y, 1.0))
