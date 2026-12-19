class_name HudIcons
extends RefCounted
## Pictograms for the on-screen buttons (D-1313), drawn as vector shapes so they stay sharp at any size and need no
## image files: a bullet to fire, a reticle to aim, chevrons to jump, a crouching and a lying figure, a circular
## arrow to reload, crossed arrows to swap, a plaster, a first-aid case, an injector, a frag, a smoke and a flash
## canister, an eye for the view, a gear, a map pin, a speech bubble, a menu and a backpack. Each is drawn in a
## −1…1 box around the centre, scaled by `s` (pixels per unit).

const IDS := ["fire", "fire_left", "ads", "jump", "crouch", "prone", "reload", "swap", "bandage", "medkit",
	"adrenaline", "frag", "smoke", "flash", "view", "settings", "ping", "chat", "menu", "bag"]


static func has(id: String) -> bool:
	return id in IDS


## Draws icon `id` on `ci` (call from its _draw) centred at `c`, `s` pixels per unit, lines `w` wide.
static func draw(ci: CanvasItem, id: String, c: Vector2, s: float, col: Color, w: float) -> void:
	var P := func(x: float, y: float) -> Vector2: return c + Vector2(x, y) * s
	match id:
		"fire", "fire_left":   # a round, point up and leaning right: copper bullet on a brass case with its rim
			var rot := Transform2D(0.5, c)
			var pts := PackedVector2Array()
			for v: Vector2 in [Vector2(-0.26, 0.85), Vector2(-0.26, -0.15), Vector2(-0.2, -0.5), Vector2(0.0, -0.92),
					Vector2(0.2, -0.5), Vector2(0.26, -0.15), Vector2(0.26, 0.85)]:
				pts.append(rot * (v * s))
			ci.draw_colored_polygon(pts, col)
			var dim := Color(0, 0, 0, col.a * 0.45)
			ci.draw_line(rot * (Vector2(-0.26, -0.15) * s), rot * (Vector2(0.26, -0.15) * s), dim, w * 0.6, true)
			ci.draw_line(rot * (Vector2(-0.26, 0.68) * s), rot * (Vector2(0.26, 0.68) * s), dim, w * 0.5, true)
		"ads":   # reticle: a ring, four ticks that stop short of the centre, a dot
			ci.draw_arc(c, 0.72 * s, 0, TAU, 40, col, w, true)
			for d: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
				ci.draw_line(c + d * 0.25 * s, c + d * 0.95 * s, col, w, true)
			ci.draw_circle(c, 0.09 * s, col)
		"jump":   # two chevrons, up
			for y0: float in [-0.05, 0.5]:
				ci.draw_polyline(PackedVector2Array([P.call(-0.6, y0 + 0.25), P.call(0.0, y0 - 0.35), P.call(0.6, y0 + 0.25)]), col, w * 1.2, true)
		"crouch":   # a figure on its heels: head, rounded back, thigh forward, shin down, arms forward
			ci.draw_circle(P.call(0.18, -0.68), 0.19 * s, col)
			ci.draw_polyline(PackedVector2Array([P.call(0.08, -0.45), P.call(-0.12, -0.1), P.call(-0.25, 0.2)]), col, w * 1.3, true)
			ci.draw_polyline(PackedVector2Array([P.call(-0.25, 0.2), P.call(0.35, 0.22), P.call(0.25, 0.82)]), col, w * 1.3, true)
			ci.draw_line(P.call(0.0, -0.3), P.call(0.55, -0.12), col, w, true)
		"prone":   # a figure lying flat on a ground line, head up a little
			ci.draw_circle(P.call(-0.68, 0.05), 0.17 * s, col)
			ci.draw_line(P.call(-0.48, 0.2), P.call(0.8, 0.3), col, w * 1.3, true)
			ci.draw_line(P.call(-0.4, 0.12), P.call(-0.05, -0.05), col, w, true)
			ci.draw_line(P.call(-0.95, 0.55), P.call(0.95, 0.55), Color(col, col.a * 0.6), w * 0.7, true)
		"reload":   # an arrow chasing itself round a circle
			ci.draw_arc(c, 0.62 * s, -PI * 0.35, PI * 1.45, 32, col, w * 1.1, true)
			var tip := c + Vector2(cos(-PI * 0.35), sin(-PI * 0.35)) * 0.62 * s
			ci.draw_colored_polygon(PackedVector2Array([tip + Vector2(-0.28, -0.2) * s, tip + Vector2(0.3, -0.1) * s,
				tip + Vector2(-0.05, 0.32) * s]), col)
		"swap":   # two arrows passing each other
			ci.draw_line(P.call(-0.75, -0.3), P.call(0.55, -0.3), col, w, true)
			ci.draw_colored_polygon(PackedVector2Array([P.call(0.8, -0.3), P.call(0.45, -0.55), P.call(0.45, -0.05)]), col)
			ci.draw_line(P.call(0.75, 0.3), P.call(-0.55, 0.3), col, w, true)
			ci.draw_colored_polygon(PackedVector2Array([P.call(-0.8, 0.3), P.call(-0.45, 0.05), P.call(-0.45, 0.55)]), col)
		"bandage":   # a plaster on the slant: the strip, the pad, its breathing holes
			var rot := Transform2D(-0.7, c)
			ci.draw_set_transform_matrix(rot)
			ci.draw_rect(Rect2(Vector2(-0.95, -0.32) * s, Vector2(1.9, 0.64) * s), col, false, w)
			ci.draw_rect(Rect2(Vector2(-0.32, -0.32) * s, Vector2(0.64, 0.64) * s), col)
			for x: float in [-0.65, 0.65]:
				ci.draw_circle(Vector2(x, 0) * s, 0.06 * s, col)
			ci.draw_set_transform_matrix(Transform2D.IDENTITY)
		"medkit":   # the case with its handle and a cross
			ci.draw_rect(Rect2(P.call(-0.8, -0.45), Vector2(1.6, 1.25) * s), col, false, w)
			ci.draw_arc(P.call(0, -0.45), 0.25 * s, PI, TAU, 12, col, w, true)
			ci.draw_rect(Rect2(P.call(-0.13, -0.2), Vector2(0.26, 0.75) * s), col)
			ci.draw_rect(Rect2(P.call(-0.38, 0.05), Vector2(0.76, 0.26) * s), col)
		"adrenaline":   # an injector pen on the slant: cap, body, window, needle end
			var rot := Transform2D(-0.8, c)
			ci.draw_set_transform_matrix(rot)
			ci.draw_rect(Rect2(Vector2(-0.6, -0.2) * s, Vector2(1.2, 0.4) * s), col, false, w)
			ci.draw_rect(Rect2(Vector2(-0.95, -0.14) * s, Vector2(0.35, 0.28) * s), col)
			ci.draw_rect(Rect2(Vector2(-0.1, -0.08) * s, Vector2(0.4, 0.16) * s), col)
			ci.draw_line(Vector2(0.6, 0) * s, Vector2(0.95, 0) * s, col, w * 0.6, true)
			ci.draw_set_transform_matrix(Transform2D.IDENTITY)
		"frag":   # egg body, fuze, the lever down its side, the pin's ring
			ci.draw_circle(P.call(0, 0.25), 0.55 * s, col)
			ci.draw_rect(Rect2(P.call(-0.18, -0.55), Vector2(0.36, 0.3) * s), col)
			ci.draw_line(P.call(0.18, -0.48), P.call(0.6, -0.1), col, w, true)
			ci.draw_arc(P.call(-0.42, -0.62), 0.2 * s, 0, TAU, 16, col, w * 0.8, true)
		"smoke":   # canister with three puffs over it
			ci.draw_rect(Rect2(P.call(-0.28, 0.0), Vector2(0.56, 0.85) * s), col)
			for p: Vector2 in [Vector2(-0.3, -0.3), Vector2(0.1, -0.5), Vector2(0.4, -0.2)]:
				ci.draw_arc(c + p * s, 0.22 * s, 0, TAU, 16, col, w * 0.8, true)
		"flash":   # canister with rays round its top
			ci.draw_rect(Rect2(P.call(-0.25, -0.05), Vector2(0.5, 0.9) * s), col)
			for i in 5:
				var a := PI + PI * (i + 0.5) / 5.0
				var d := Vector2(cos(a), sin(a))
				ci.draw_line(P.call(0, -0.1) + d * 0.42 * s, P.call(0, -0.1) + d * 0.82 * s, col, w * 0.8, true)
		"view":   # an eye: the almond, the iris, the pupil
			var top := PackedVector2Array()
			var bottom := PackedVector2Array()
			for i in 13:
				var x := lerpf(-0.9, 0.9, i / 12.0)
				var y := 0.5 * (1.0 - pow(x / 0.9, 2.0))
				top.append(P.call(x, -y))
				bottom.append(P.call(x, y))
			ci.draw_polyline(top, col, w, true)
			ci.draw_polyline(bottom, col, w, true)
			ci.draw_arc(c, 0.3 * s, 0, TAU, 20, col, w, true)
			ci.draw_circle(c, 0.12 * s, col)
		"settings":   # a gear: eight teeth round a ring
			var pts := PackedVector2Array()
			for i in 32:
				var a := TAU * i / 32.0
				var tooth := (i % 4) < 2
				pts.append(c + Vector2(cos(a), sin(a)) * (0.82 if tooth else 0.6) * s)
			pts.append(pts[0])
			ci.draw_polyline(pts, col, w, true)
			ci.draw_arc(c, 0.25 * s, 0, TAU, 20, col, w, true)
		"ping":   # a map pin
			ci.draw_arc(P.call(0, -0.3), 0.45 * s, 0, TAU, 24, col, w, true)
			ci.draw_polyline(PackedVector2Array([P.call(-0.4, -0.1), P.call(0, 0.85), P.call(0.4, -0.1)]), col, w, true)
			ci.draw_circle(P.call(0, -0.3), 0.14 * s, col)
		"chat":   # a speech bubble with its tail
			ci.draw_rect(Rect2(P.call(-0.85, -0.65), Vector2(1.7, 1.05) * s), col, false, w)
			ci.draw_colored_polygon(PackedVector2Array([P.call(-0.45, 0.38), P.call(-0.1, 0.38), P.call(-0.55, 0.85)]), col)
			for x: float in [-0.4, 0.0, 0.4]:
				ci.draw_circle(P.call(x, -0.12), 0.08 * s, col)
		"menu":   # three bars
			for y: float in [-0.5, 0.0, 0.5]:
				ci.draw_line(P.call(-0.75, y), P.call(0.75, y), col, w * 1.2, true)
		"bag":   # a backpack: the body, its carry handle, a front pocket with the zip
			ci.draw_rect(Rect2(P.call(-0.6, -0.5), Vector2(1.2, 1.35) * s), col, false, w)
			ci.draw_arc(P.call(0, -0.5), 0.25 * s, PI, TAU, 12, col, w, true)
			ci.draw_rect(Rect2(P.call(-0.4, 0.2), Vector2(0.8, 0.5) * s), col, false, w * 0.8)
			ci.draw_line(P.call(-0.4, 0.35), P.call(0.4, 0.35), col, w * 0.6, true)
