class_name PhoneKit
extends RefCounted
## The realistic phone (PHN-001 AC3, D-1139): what the player holds when they open the phone. A dark handset held
## sideways in the middle of the screen with a thin metal rim, a punch-hole camera, a status bar (the device's clock,
## signal, battery), a night-city wallpaper, glass glare and the home bar; apps are icons with pictograms, not text
## buttons. The room or street stays visible, dimmed, around the phone. Drawn entirely in code (no image files).
## `frame()` returns the same keys as UiKit.page(), so any page can move into the phone with one line.

const RIM := Color("3b404b")
const BEZEL := Color("08090c")
const WALL_TOP := Color("1a2347")
const WALL_MID := Color("3a1440")
const WALL_BOTTOM := Color("07080d")
const MAX_W := 1120.0
const MAX_H := 660.0

const WALLPAPER := """
shader_type canvas_item;
// Night-city wallpaper (PHN-001 AC3): a dusk-to-night sky, two layers of skyline with lit windows, warm haze over the
// city, and out-of-focus street lights in front (bokeh with a brighter rim, as a real lens draws them). Rounded
// screen corners. One pass, no textures.
uniform vec4 top : source_color;
uniform vec4 mid : source_color;
uniform vec4 bottom : source_color;
uniform vec2 size = vec2(1000.0, 600.0);
uniform float radius = 34.0;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
// Height of the skyline (0..1 of the screen, from the bottom) for building column `col` of a layer.
float roof(float col, float seed, float base, float spread) {
	float h = hash(vec2(col, seed));
	float tower = step(0.88, hash(vec2(col, seed + 9.0))) * 0.12;
	return base + spread * h * h + tower;
}
void fragment() {
	vec2 px = UV * size;
	vec2 q = abs(px - size * 0.5) - (size * 0.5 - vec2(radius));
	float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - radius;
	float inside = 1.0 - smoothstep(-1.0, 0.5, d);
	float up = 1.0 - UV.y;   // 0 at the bottom of the screen, 1 at the top
	vec3 c = UV.y < 0.55 ? mix(top.rgb, mid.rgb, UV.y / 0.55) : mix(mid.rgb, bottom.rgb, (UV.y - 0.55) / 0.45);
	// A few stars high up.
	vec2 sc = floor(px / 3.0);
	c += vec3(0.8, 0.85, 1.0) * step(0.9985, hash(sc)) * smoothstep(0.55, 0.9, up) * 0.6;
	// Warm city haze just above the skyline.
	c += vec3(0.55, 0.22, 0.18) * exp(-pow((up - 0.36) / 0.12, 2.0)) * 0.35;
	// Far skyline: narrow columns, flat colour, a few dim windows.
	float wf = 0.018 * size.x / size.y;
	float cf = floor(UV.x / (wf * 0.6));
	float rf = roof(cf, 2.0, 0.28, 0.16);
	if (up < rf) {
		c = mix(c, vec3(0.07, 0.06, 0.13), 0.85);
		vec2 cell = floor(vec2(px.x / 5.0, px.y / 7.0));
		c += vec3(1.0, 0.75, 0.45) * step(0.93, hash(cell + 3.1)) * step(0.5, fract(px.y / 7.0)) * 0.22;
	}
	// Near skyline: wider buildings, darker, more lit windows (warm and a few cold ones).
	float cn = floor(UV.x / wf);
	float rn = roof(cn, 5.0, 0.16, 0.2);
	if (up < rn) {
		c = vec3(0.025, 0.022, 0.045);
		vec2 wp = vec2(px.x / 9.0, px.y / 12.0);
		vec2 cell = floor(wp);
		vec2 inn = fract(wp);
		float lit = step(0.74, hash(cell + cn * 1.7)) * step(0.25, inn.x) * step(inn.x, 0.75) * step(0.3, inn.y) * step(inn.y, 0.8);
		vec3 tint = mix(vec3(1.0, 0.72, 0.38), vec3(0.6, 0.8, 1.0), step(0.85, hash(cell + 7.7)));
		c += tint * lit * (0.22 + 0.3 * hash(cell + 1.3)) * smoothstep(0.0, 0.08, up);
		// A thin lit edge on the roofline from the haze.
		c += vec3(0.4, 0.2, 0.2) * (1.0 - smoothstep(0.0, 0.006, rn - up)) * 0.5;
	}
	// The street: out-of-focus lights in front of everything, a brighter rim like real lens bokeh.
	vec3 glow = vec3(0.0);
	for (int i = 0; i < 22; i++) {
		float fi = float(i);
		vec2 o = vec2(hash(vec2(fi, 1.0)), 0.7 + 0.28 * hash(vec2(fi, 7.0)));
		float r = (0.03 + 0.06 * hash(vec2(fi, 3.0))) * size.y;
		float dist = length(px - o * size);
		float disc = 1.0 - smoothstep(r - 1.5, r, dist);
		float rim = disc * smoothstep(r * 0.55, r, dist);
		vec3 tint = mix(vec3(1.0, 0.6, 0.25), vec3(0.35, 0.72, 1.0), step(0.62, hash(vec2(fi, 5.0))));
		tint = mix(tint, vec3(1.0, 0.25, 0.3), step(0.9, hash(vec2(fi, 11.0))));
		glow += tint * (disc * 0.11 + rim * 0.06);
	}
	COLOR = vec4(c + glow, inside);
}
"""

const GLARE := """
shader_type canvas_item;
// Glass (PHN-001 AC3): a soft diagonal glare, a faint sheen along the top edge, and the screen falling a little
// darker at its edges, as a real screen looks under a room light. Very faint so text stays easy to read.
uniform vec2 size = vec2(1000.0, 600.0);
void fragment() {
	float band = 1.0 - smoothstep(0.0, 0.16, abs(UV.x * 0.7 + UV.y * 0.55 - 0.42));
	float band2 = 1.0 - smoothstep(0.0, 0.05, abs(UV.x * 0.7 + UV.y * 0.55 - 0.62));
	float sheen = (1.0 - smoothstep(0.0, 22.0, UV.y * size.y)) * smoothstep(0.1, 0.5, UV.x) * (1.0 - smoothstep(0.6, 0.95, UV.x));
	vec2 e = min(UV, 1.0 - UV) * size;
	float edge = 1.0 - smoothstep(0.0, 40.0, min(e.x, e.y));
	float white = band * 0.05 + band2 * 0.03 + sheen * 0.05;
	// Premultiplied-style mix: brighten where the glare is, darken a little at the edges.
	COLOR = vec4(mix(vec3(0.0), vec3(1.0), white / max(white + edge * 0.18, 0.0001)), white + edge * 0.18);
}
"""

static var _wall_shader: Shader
static var _glare_shader: Shader


## A page inside the phone: {root, body, back, column, scroll, phone, clock}.
## The in-game phone's name, everywhere it is shown (PHN-010, D-1189). D-18 is still Open: the recommendation is
## "Nightline". When the owner confirms a name, change ONLY the text below, run tools/i18n/extract.py, and every
## phone button, title and room label follows (and gets translated).
static func app_name() -> String:
	return UiKit.t("Phone")


static func frame(title_text: String) -> Dictionary:
	var root := Control.new()
	root.name = "PhoneFrame"
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.62)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)
	var place := MarginContainer.new()
	place.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(place)
	# The handset: a near-black body with a thin metal rim and a soft shadow under it.
	var phone := PanelContainer.new()
	phone.name = "Handset"
	var body_style := StyleBoxFlat.new()
	body_style.bg_color = BEZEL
	body_style.set_corner_radius_all(46)
	body_style.set_border_width_all(3)
	body_style.border_color = RIM
	body_style.shadow_color = Color(0, 0, 0, 0.7)
	body_style.shadow_size = 26
	body_style.shadow_offset = Vector2(0, 8)
	body_style.set_content_margin_all(13)
	phone.add_theme_stylebox_override("panel", body_style)
	place.add_child(phone)
	var fit := func() -> void: _fit(place)
	place.resized.connect(fit)
	place.ready.connect(fit)
	# The screen: wallpaper, then the content, then the glass on top.
	var screen := Control.new()
	screen.name = "Screen"
	screen.clip_contents = true
	phone.add_child(screen)
	var wall := ColorRect.new()
	wall.name = "Wallpaper"
	wall.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	wall.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var wm := ShaderMaterial.new()
	if _wall_shader == null:
		_wall_shader = Shader.new()
		_wall_shader.code = WALLPAPER
	wm.shader = _wall_shader
	wm.set_shader_parameter("top", WALL_TOP)
	wm.set_shader_parameter("mid", WALL_MID)
	wm.set_shader_parameter("bottom", WALL_BOTTOM)
	wall.material = wm
	wall.resized.connect(func() -> void: wm.set_shader_parameter("size", wall.size))
	screen.add_child(wall)
	var inner := MarginContainer.new()
	inner.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right"]:
		inner.add_theme_constant_override("margin_" + side, 26)
	inner.add_theme_constant_override("margin_top", 8)
	inner.add_theme_constant_override("margin_bottom", 10)
	screen.add_child(inner)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	inner.add_child(col)
	var status := _status_bar()
	col.add_child(status)
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 12)
	col.add_child(bar)
	var back := UiKit.button("‹ Back", 20)
	back.custom_minimum_size = Vector2(118, 52)
	_glass_button(back)
	bar.add_child(back)
	var title := UiKit.label(title_text, 28, UiKit.TEXT)
	title.autowrap_mode = TextServer.AUTOWRAP_OFF
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	bar.add_child(title)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(scroll)
	var body := VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 12)
	scroll.add_child(body)
	var home := Panel.new()   # the home bar
	home.name = "HomeBar"
	home.custom_minimum_size = Vector2(150, 5)
	home.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	home.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var hs := StyleBoxFlat.new()
	hs.bg_color = Color(1, 1, 1, 0.55)
	hs.set_corner_radius_all(3)
	home.add_theme_stylebox_override("panel", hs)
	col.add_child(home)
	var glare := ColorRect.new()
	glare.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	glare.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var gm := ShaderMaterial.new()
	if _glare_shader == null:
		_glare_shader = Shader.new()
		_glare_shader.code = GLARE
	gm.shader = _glare_shader
	glare.material = gm
	glare.resized.connect(func() -> void: gm.set_shader_parameter("size", glare.size))
	screen.add_child(glare)
	return {"root": root, "body": body, "back": back, "column": col, "scroll": scroll, "phone": phone,
		"clock": status.get_node("Clock")}


## The phone is as big as fits (keeping clear of the notch and rounded corners, UX-005), up to MAX_W × MAX_H.
static func _fit(place: MarginContainer) -> void:
	var canvas := place.size if place.size.x > 0.0 else Vector2(1280, 720)
	var safe := SafeArea.current(canvas)
	var free := canvas - Vector2(float(safe.left) + float(safe.right), float(safe.top) + float(safe.bottom)) - Vector2(24, 16)
	var w := minf(free.x, MAX_W)
	var h := minf(free.y, MAX_H)
	var mx := (canvas.x - w) * 0.5
	var my := (canvas.y - h) * 0.5
	place.add_theme_constant_override("margin_left", int(maxf(mx, float(safe.left) + 12.0)))
	place.add_theme_constant_override("margin_right", int(maxf(mx, float(safe.right) + 12.0)))
	place.add_theme_constant_override("margin_top", int(maxf(my, float(safe.top) + 8.0)))
	place.add_theme_constant_override("margin_bottom", int(maxf(my, float(safe.bottom) + 8.0)))


## Clock on the left, the punch-hole camera in the middle, signal / network / battery on the right.
static func _status_bar() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.name = "StatusBar"
	row.custom_minimum_size = Vector2(0, 26)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var clock := UiKit.label(clock_text(), 17, UiKit.TEXT)
	clock.name = "Clock"
	clock.autowrap_mode = TextServer.AUTOWRAP_OFF
	clock.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(clock)
	var timer := Timer.new()
	timer.wait_time = 15.0
	timer.autostart = true
	timer.timeout.connect(func() -> void: clock.text = clock_text())
	row.add_child(timer)
	var cam := StatusGlyphs.new()
	cam.kind = "camera"
	cam.custom_minimum_size = Vector2(16, 16)
	row.add_child(cam)
	var right := HBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.alignment = BoxContainer.ALIGNMENT_END
	right.add_theme_constant_override("separation", 8)
	row.add_child(right)
	var sig := StatusGlyphs.new()
	sig.kind = "signal"
	sig.custom_minimum_size = Vector2(22, 16)
	right.add_child(sig)
	var net := UiKit.label("5G", 14, UiKit.TEXT)
	net.autowrap_mode = TextServer.AUTOWRAP_OFF
	net.size_flags_horizontal = Control.SIZE_SHRINK_END
	net.custom_minimum_size = Vector2.ZERO
	right.add_child(net)
	var bat := StatusGlyphs.new()
	bat.kind = "battery"
	bat.custom_minimum_size = Vector2(30, 16)
	bat.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for g in [sig, cam]:
		g.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	right.add_child(bat)
	return row


## "21:47", the device's own clock.
static func clock_text() -> String:
	var t := Time.get_time_dict_from_system()
	return "%02d:%02d" % [int(t.hour), int(t.minute)]


## Back and other phone buttons: frosted glass instead of the page's panel.
static func _glass_button(b: Button) -> void:
	for state in ["normal", "hover", "pressed", "focus"]:
		var s := StyleBoxFlat.new()
		s.bg_color = Color(1, 1, 1, 0.16 if state == "pressed" else (0.1 if state == "hover" else 0.07))
		s.set_corner_radius_all(18)
		s.set_content_margin_all(8)
		if state == "focus":
			s.draw_center = false
			s.set_border_width_all(2)
			s.border_color = Color(1, 1, 1, 0.35)
		b.add_theme_stylebox_override(state, s)


## One app on the home screen: a rounded icon with its pictogram, the name under it. `text` holds the full name
## (first line shown) so tests and screen readers see it.
static func app_icon(name_text: String, glyph: String, color: Color) -> AppIcon:
	var b := AppIcon.new()
	b.text = name_text
	b.glyph = glyph
	b.tile = color
	return b


## The pictogram for a phone row's name (falls back to the first letter).
const GLYPHS := {"Alerts": "bell", "People": "people", "Party": "people", "Crew": "flag", "Memory Book": "book",
	"Memories": "book", "Notes": "note", "Evidence board": "board", "Match history": "clock", "Contracts": "doc",
	"Heists": "lock", "Police": "badge", "Hacking": "code", "Siege": "flag", "Wars": "flag", "Fight club": "star",
	"Prison": "lock", "Business": "bag", "Safehouse": "home", "Night Pass": "star", "Profile": "person",
	"Store": "bag", "Settings": "gear", "More": "dots", "Chats": "chat", "Calls": "call", "Dates": "heart",
	"Contacts": "person", "Weather": "cloud", "Drift": "wave"}
const TILES := {"chat": Color("2fbf71"), "call": Color("34c759"), "heart": Color("ff3d7f"), "book": Color("c8873a"),
	"person": Color("5b7cfa"), "people": Color("3d8bfd"), "gear": Color("6b7280"), "bell": Color("ff6b3d"),
	"flag": Color("b33a3a"), "note": Color("e0b43a"), "board": Color("8a5a3a"), "clock": Color("475569"),
	"doc": Color("0e9f8e"), "lock": Color("3f3f46"), "badge": Color("1e3a8a"), "code": Color("16a34a"),
	"star": Color("a855f7"), "bag": Color("f59e0b"), "home": Color("0ea5e9"), "dots": Color("52525b"),
	"cloud": Color("2563a8"), "wave": Color("c2410c")}


## An icon for a phone row by its English name (the label is translated).
static func icon_for(key: String) -> AppIcon:
	var g: String = GLYPHS.get(key, "")
	return app_icon(UiKit.t(key), g, TILES.get(g, Color("475569")))


## A home-screen icon. Draws itself: the tile with a soft top light, the pictogram, the name.
class AppIcon extends Button:
	var glyph := ""
	var tile := Color("475569")
	const SIDE := 64.0

	func _init() -> void:
		custom_minimum_size = Vector2(112, 104)
		clip_text = true          # the size comes from the icon, never from the (hidden) text
		flat = true
		focus_mode = Control.FOCUS_ALL
		for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_disabled_color", "font_hover_pressed_color"]:
			add_theme_color_override(c, Color(0, 0, 0, 0))
		var empty := StyleBoxEmpty.new()
		for s in ["normal", "hover", "pressed", "focus", "disabled", "hover_pressed"]:
			add_theme_stylebox_override(s, empty)
		mouse_entered.connect(queue_redraw)
		mouse_exited.connect(queue_redraw)
		button_down.connect(queue_redraw)
		button_up.connect(queue_redraw)

	func _draw() -> void:
		var a := 0.38 if disabled else 1.0
		var o := Vector2((size.x - SIDE) * 0.5, 4.0)
		var r := Rect2(o, Vector2(SIDE, SIDE))
		var sb := StyleBoxFlat.new()
		var base := tile.darkened(0.25) if is_pressed() or button_pressed else tile
		sb.bg_color = Color(base, a)
		sb.set_corner_radius_all(16)
		sb.shadow_color = Color(0, 0, 0, 0.45 * a)
		sb.shadow_size = 6
		sb.shadow_offset = Vector2(0, 3)
		draw_style_box(sb, r)
		var shine := StyleBoxFlat.new()   # a soft top light, like a glossy icon
		shine.bg_color = Color(1, 1, 1, 0.13 * a)
		shine.corner_radius_top_left = 16
		shine.corner_radius_top_right = 16
		draw_style_box(shine, Rect2(o, Vector2(SIDE, SIDE * 0.45)))
		PhoneKit.draw_glyph(self, glyph, r.get_center(), SIDE * 0.5, Color(1, 1, 1, a), text)
		if has_focus():
			var f := StyleBoxFlat.new()
			f.draw_center = false
			f.set_border_width_all(2)
			f.border_color = Color(1, 1, 1, 0.6)
			f.set_corner_radius_all(18)
			draw_style_box(f, r.grow(3))
		var font := get_theme_default_font()
		var label := text.split("\n")[0]
		var fs := 15
		var w := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var x := maxf(0.0, (size.x - minf(w, size.x)) * 0.5)
		draw_string(font, Vector2(x, o.y + SIDE + 22), label, HORIZONTAL_ALIGNMENT_LEFT, size.x, fs, Color(UiKit.TEXT, a))


## Pictograms from plain shapes, `s` about the icon's half size. Unknown names draw the first letter of `fallback`.
static func draw_glyph(ci: CanvasItem, g: String, c: Vector2, s: float, col: Color, fallback := "") -> void:
	var u := s / 16.0                                  # one "unit" of a 32-unit-wide drawing
	var w := maxf(2.0, 2.4 * u)                         # stroke width
	var p := func(x: float, y: float) -> Vector2: return c + Vector2(x, y) * u
	match g:
		"chat":
			ci.draw_rect(Rect2(p.call(-10, -8), Vector2(20, 13) * u), col)
			ci.draw_colored_polygon(PackedVector2Array([p.call(-6, 4), p.call(-1, 4), p.call(-8, 10)]), col)
		"call":   # a handset: two pads joined by an arc
			ci.draw_arc(p.call(2, -2), 9.5 * u, PI * 0.55, PI * 1.45, 12, col, w * 1.4)
			ci.draw_circle(p.call(-5, -8.5), 3.2 * u, col)
			ci.draw_circle(p.call(-5, 4.5), 3.2 * u, col)
		"heart":
			ci.draw_circle(p.call(-4.5, -3), 5.2 * u, col)
			ci.draw_circle(p.call(4.5, -3), 5.2 * u, col)
			ci.draw_colored_polygon(PackedVector2Array([p.call(-9.4, -1.2), p.call(9.4, -1.2), p.call(0, 10)]), col)
		"book":
			ci.draw_rect(Rect2(p.call(-10, -8), Vector2(9, 16) * u), col)
			ci.draw_rect(Rect2(p.call(1, -8), Vector2(9, 16) * u), col)
			ci.draw_line(p.call(0, -8), p.call(0, 8), Color(0, 0, 0, 0.35), w)
		"person":
			ci.draw_circle(p.call(0, -5), 4.6 * u, col)
			ci.draw_arc(p.call(0, 10), 9 * u, PI, TAU, 14, col, w * 2.2)
		"people":
			ci.draw_circle(p.call(-4, -4), 3.8 * u, col)
			ci.draw_arc(p.call(-4, 9), 7 * u, PI, TAU, 12, col, w * 1.8)
			ci.draw_circle(p.call(5, -5), 3.4 * u, Color(col, col.a * 0.75))
			ci.draw_arc(p.call(5, 7.5), 6 * u, PI, TAU, 12, Color(col, col.a * 0.75), w * 1.6)
		"gear":
			for i in 8:
				var a := i * TAU / 8.0
				ci.draw_line(c + Vector2(cos(a), sin(a)) * 5.0 * u, c + Vector2(cos(a), sin(a)) * 10.5 * u, col, w * 1.6)
			ci.draw_circle(c, 7.5 * u, col)
			ci.draw_circle(c, 3.0 * u, Color(0, 0, 0, 0.35))
		"bell":
			ci.draw_circle(p.call(0, -2), 7 * u, col)
			ci.draw_rect(Rect2(p.call(-7, -2), Vector2(14, 8) * u), col)
			ci.draw_rect(Rect2(p.call(-9.5, 5), Vector2(19, 2.4) * u), col)
			ci.draw_circle(p.call(0, 9.5), 2.2 * u, col)
		"flag":
			ci.draw_line(p.call(-8, -10), p.call(-8, 10), col, w)
			ci.draw_colored_polygon(PackedVector2Array([p.call(-8, -10), p.call(9, -6), p.call(-8, -1)]), col)
		"note":
			ci.draw_rect(Rect2(p.call(-8, -10), Vector2(16, 20) * u), col)
			for i in 3:
				ci.draw_line(p.call(-5, -5 + i * 5), p.call(5, -5 + i * 5), Color(0, 0, 0, 0.4), maxf(1.0, w * 0.6))
		"board":
			ci.draw_rect(Rect2(p.call(-11, -8), Vector2(22, 16) * u), col, false, w)
			for q in [Vector2(-6, -3), Vector2(4, -4), Vector2(-1, 4)]:
				ci.draw_circle(p.call(q.x, q.y), 2.2 * u, col)
			ci.draw_line(p.call(-6, -3), p.call(4, -4), col, maxf(1.0, w * 0.5))
			ci.draw_line(p.call(4, -4), p.call(-1, 4), col, maxf(1.0, w * 0.5))
		"clock":
			ci.draw_arc(c, 9.5 * u, 0, TAU, 24, col, w)
			ci.draw_line(c, p.call(0, -6), col, w)
			ci.draw_line(c, p.call(5, 2), col, w)
		"doc":
			ci.draw_rect(Rect2(p.call(-7, -10), Vector2(14, 20) * u), col, false, w)
			for i in 3:
				ci.draw_line(p.call(-4, -4 + i * 4.5), p.call(4, -4 + i * 4.5), col, maxf(1.0, w * 0.6))
		"lock":
			ci.draw_arc(p.call(0, -3), 5.5 * u, PI, TAU, 12, col, w * 1.3)
			ci.draw_rect(Rect2(p.call(-8, -3), Vector2(16, 12) * u), col)
		"badge":
			ci.draw_colored_polygon(PackedVector2Array([p.call(0, -11), p.call(9, -7), p.call(8, 3), p.call(0, 11), p.call(-8, 3), p.call(-9, -7)]), col)
		"code":
			ci.draw_polyline(PackedVector2Array([p.call(-4, -7), p.call(-10, 0), p.call(-4, 7)]), col, w)
			ci.draw_polyline(PackedVector2Array([p.call(4, -7), p.call(10, 0), p.call(4, 7)]), col, w)
		"star":
			var pts := PackedVector2Array()
			for i in 10:
				var a := -PI * 0.5 + i * PI / 5.0
				pts.append(c + Vector2(cos(a), sin(a)) * (10.5 if i % 2 == 0 else 4.5) * u)
			ci.draw_colored_polygon(pts, col)
		"bag":
			ci.draw_rect(Rect2(p.call(-9, -4), Vector2(18, 14) * u), col)
			ci.draw_arc(p.call(0, -4), 5 * u, PI, TAU, 12, col, w)
		"home":
			ci.draw_colored_polygon(PackedVector2Array([p.call(0, -10), p.call(10, -1), p.call(-10, -1)]), col)
			ci.draw_rect(Rect2(p.call(-7, -1), Vector2(14, 10) * u), col)
		"dots":
			for x in [-7.0, 0.0, 7.0]:
				ci.draw_circle(p.call(x, 0), 2.4 * u, col)
		"cloud":   # a rain cloud
			ci.draw_circle(p.call(-5, -3), 5 * u, col)
			ci.draw_circle(p.call(1, -6), 6.5 * u, col)
			ci.draw_circle(p.call(7, -2), 4.5 * u, col)
			ci.draw_rect(Rect2(p.call(-10, -2), Vector2(21, 5) * u), col)
			for x in [-6.0, 0.0, 6.0]:
				ci.draw_line(p.call(x, 6), p.call(x - 2, 11), col, maxf(1.0, w * 0.7))
		"wave":   # a breaking wave over a cracked ground line
			var pts := PackedVector2Array()
			for i in 13:
				var x := -11.0 + i * 22.0 / 12.0
				pts.append(p.call(x, -1.0 - 5.0 * sin((x + 11.0) / 22.0 * PI) + 2.0 * sin(x * 0.9)))
			ci.draw_polyline(pts, col, w)
			ci.draw_circle(p.call(6, -5), 2.6 * u, col)
			ci.draw_polyline(PackedVector2Array([p.call(-11, 7), p.call(-3, 7), p.call(0, 4), p.call(2, 9), p.call(11, 7)]), col, w)
		_:
			var font := ThemeDB.fallback_font
			var t := fallback.substr(0, 1).to_upper()
			var fs := int(s * 0.9)
			var sz := font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
			ci.draw_string(font, c + Vector2(-sz.x * 0.5, fs * 0.36), t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)


## The status bar's tiny drawings: signal bars, battery, the punch-hole camera.
class StatusGlyphs extends Control:
	var kind := "signal"

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		match kind:
			"signal":
				for i in 4:
					var h := 4.0 + i * 3.5
					draw_rect(Rect2(Vector2(i * 5.5, size.y - h - 1.0), Vector2(3.5, h)), Color(1, 1, 1, 1.0 if i < 3 else 0.35))
			"battery":   # a rounded outline, a gap, then the charge (78%), and the nub
				var h := minf(size.y, 13.0)
				var r := Rect2(Vector2(0, (size.y - h) * 0.5), Vector2(size.x - 4, h))
				var outline := StyleBoxFlat.new()
				outline.draw_center = false
				outline.set_border_width_all(1)
				outline.border_color = Color(1, 1, 1, 0.75)
				outline.set_corner_radius_all(3)
				draw_style_box(outline, r)
				var fill := StyleBoxFlat.new()
				fill.bg_color = Color(1, 1, 1, 0.95)
				fill.set_corner_radius_all(2)
				draw_style_box(fill, Rect2(r.position + Vector2(2.5, 2.5), Vector2((r.size.x - 5) * 0.78, r.size.y - 5)))
				draw_rect(Rect2(Vector2(size.x - 3.0, size.y * 0.5 - 2.5), Vector2(2.0, 5)), Color(1, 1, 1, 0.6))
			"camera":
				draw_circle(size * 0.5, 7.0, Color("020203"))
				draw_circle(size * 0.5 + Vector2(-1.5, -1.5), 2.0, Color(0.25, 0.3, 0.45, 0.8))
