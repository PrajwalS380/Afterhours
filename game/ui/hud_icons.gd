class_name HudIcons
extends RefCounted
## Pictograms for the on-screen buttons (D-1313), drawn as vector shapes so they stay sharp at any size and need no
## image files: a bullet to fire, a reticle to aim, chevrons to jump, a crouching and a lying figure, a circular
## arrow to reload, crossed arrows to swap, a plaster, a first-aid case, an injector, a frag, a smoke and a flash
## canister, an eye for the view, a gear, a map pin, a speech bubble, a menu and a backpack. Each is drawn in a
## −1…1 box around the centre, scaled by `s` (pixels per unit).

const IDS := ["fire", "fire_left", "ads", "jump", "crouch", "prone", "reload", "swap", "bandage", "medkit",
	"adrenaline", "frag", "smoke", "flash", "view", "settings", "ping", "chat", "menu", "bag",
	"phone", "shirt", "window", "box", "door", "calendar", "map", "search", "gun", "tools", "trophy",
	"mask", "shield", "camera", "back", "go",
	"run", "car", "eye", "hide", "boat", "paper", "help", "clock", "dark", "enemy", "ok"]


static func has(id: String) -> bool:
	return id in IDS


## Draws icon `id` on `ci` (call from its _draw) centred at `c`, `s` pixels per unit, lines `w` wide.
static func draw(ci: CanvasItem, id: String, c: Vector2, s: float, col: Color, w: float) -> void:
	var P := func(x: float, y: float) -> Vector2: return c + Vector2(x, y) * s
	match id:
		# What to do now (UX-009, D-1615)
		"run":
			ci.draw_circle(P.call(0.26, -0.74), 0.17 * s, col)
			ci.draw_polyline(PackedVector2Array([P.call(0.14, -0.48), P.call(-0.1, 0.12), P.call(0.3, 0.4), P.call(0.18, 0.88)]), col, w * 1.4, true)
			ci.draw_polyline(PackedVector2Array([P.call(-0.1, 0.12), P.call(-0.3, 0.52), P.call(-0.74, 0.56)]), col, w * 1.4, true)
			ci.draw_polyline(PackedVector2Array([P.call(-0.5, -0.02), P.call(-0.32, -0.38), P.call(0.1, -0.4), P.call(0.36, -0.08), P.call(0.68, -0.2)]), col, w * 1.2, true)
		"car":
			ci.draw_polyline(PackedVector2Array([P.call(-0.62, -0.08), P.call(-0.44, -0.52), P.call(0.44, -0.52), P.call(0.62, -0.08)]), col, w, true)
			_frame(ci, P.call(0, 0.18), Vector2(0.78, 0.28) * s, 0.12 * s, col, w)
			for x: float in [-0.5, 0.5]:
				ci.draw_circle(P.call(x, 0.16), 0.12 * s, col)
				ci.draw_line(P.call(x, 0.48), P.call(x, 0.68), col, w * 1.6, true)
		"eye", "hide":
			var lid := PackedVector2Array()
			for i in 25:
				var x := lerpf(-0.9, 0.9, i / 24.0)
				lid.append(P.call(x, -0.5 * (1.0 - x * x / 0.81)))
			for i in 25:
				var x := lerpf(0.9, -0.9, i / 24.0)
				lid.append(P.call(x, 0.5 * (1.0 - x * x / 0.81)))
			ci.draw_polyline(lid, col, w, true)
			ci.draw_circle(c, 0.24 * s, col)
			if id == "hide":
				ci.draw_line(P.call(-0.7, 0.72), P.call(0.7, -0.72), Color(0.04, 0.04, 0.06, col.a), w * 3.0, true)
				ci.draw_line(P.call(-0.7, 0.72), P.call(0.7, -0.72), col, w * 1.3, true)
		"boat":
			ci.draw_polyline(PackedVector2Array([P.call(-0.86, 0.16), P.call(0.86, 0.16), P.call(0.52, 0.6), P.call(-0.52, 0.6), P.call(-0.86, 0.16)]), col, w, true)
			ci.draw_polyline(PackedVector2Array([P.call(-0.4, 0.16), P.call(-0.4, -0.3), P.call(0.22, -0.3), P.call(0.36, 0.16)]), col, w, true)
			ci.draw_line(P.call(-0.1, -0.3), P.call(-0.1, -0.76), col, w, true)
			ci.draw_polyline(PackedVector2Array([P.call(-0.8, 0.84), P.call(-0.4, 0.74), P.call(0, 0.84), P.call(0.4, 0.74), P.call(0.8, 0.84)]), col, w, true)
		"paper":
			ci.draw_polyline(PackedVector2Array([P.call(-0.56, -0.8), P.call(0.24, -0.8), P.call(0.56, -0.46), P.call(0.56, 0.8), P.call(-0.56, 0.8), P.call(-0.56, -0.8)]), col, w, true)
			for y: float in [-0.24, 0.1, 0.44]:
				ci.draw_line(P.call(-0.3, y), P.call(0.3, y), col, w, true)
		"help":                                  # a hand reaching down to one reaching up
			ci.draw_circle(P.call(-0.42, 0.34), 0.17 * s, col)
			ci.draw_polyline(PackedVector2Array([P.call(-0.86, 0.78), P.call(-0.3, 0.62), P.call(-0.02, 0.24), P.call(0.12, -0.02)]), col, w * 1.4, true)
			ci.draw_circle(P.call(0.52, -0.72), 0.17 * s, col)
			ci.draw_polyline(PackedVector2Array([P.call(0.12, -0.02), P.call(0.24, -0.4), P.call(0.54, -0.42), P.call(0.6, 0.2), P.call(0.46, 0.82)]), col, w * 1.4, true)
			ci.draw_polyline(PackedVector2Array([P.call(0.6, 0.2), P.call(0.82, 0.48), P.call(0.8, 0.82)]), col, w * 1.4, true)
		"clock":
			ci.draw_arc(c, 0.8 * s, 0, TAU, 40, col, w, true)
			ci.draw_polyline(PackedVector2Array([P.call(0, -0.5), c, P.call(0.34, 0.2)]), col, w, true)
		"dark":                                  # a bulb that is out
			ci.draw_arc(P.call(0, -0.22), 0.5 * s, PI * 0.72, PI * 2.28, 32, col, w, true)
			ci.draw_line(P.call(-0.28, 0.2), P.call(-0.2, 0.46), col, w, true)
			ci.draw_line(P.call(0.28, 0.2), P.call(0.2, 0.46), col, w, true)
			for y: float in [0.5, 0.7]:
				ci.draw_line(P.call(-0.2, y), P.call(0.2, y), col, w, true)
			ci.draw_line(P.call(-0.74, 0.66), P.call(0.74, -0.82), col, w * 1.3, true)
		"enemy":
			ci.draw_circle(P.call(0, -0.24), 0.2 * s, col)
			ci.draw_arc(P.call(0, 0.5), 0.42 * s, PI, TAU, 20, col, w * 1.3, true)
			for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				var k := q * 0.86
				ci.draw_polyline(PackedVector2Array([P.call(k.x, k.y * 0.55), P.call(k.x, k.y), P.call(k.x * 0.55, k.y)]), col, w, true)
		"ok":
			ci.draw_polyline(PackedVector2Array([P.call(-0.64, 0.06), P.call(-0.2, 0.5), P.call(0.68, -0.46)]), col, w * 1.6, true)
		# Things in rooms and people to follow (UX-009, D-1613)
		"phone":
			_frame(ci, c, Vector2(0.48, 0.88) * s, 0.16 * s, col, w)
			ci.draw_line(P.call(-0.14, 0.64), P.call(0.14, 0.64), col, w, true)
		"shirt":
			ci.draw_polyline(PackedVector2Array([P.call(-0.25, -0.7), P.call(-0.9, -0.35), P.call(-0.7, 0.1), P.call(-0.45, -0.02), P.call(-0.45, 0.8),
				P.call(0.45, 0.8), P.call(0.45, -0.02), P.call(0.7, 0.1), P.call(0.9, -0.35), P.call(0.25, -0.7)]), col, w, true)
			ci.draw_arc(P.call(0, -0.72), 0.25 * s, 0, PI, 14, col, w, true)
		"window":   # a moon over a sill
			var moon := PackedVector2Array()
			for i in 15:
				moon.append(P.call(-0.05, -0.12) + Vector2.from_angle(PI * 0.3 + PI * 1.4 * i / 14.0) * 0.62 * s)
			for i in 13:
				moon.append(P.call(0.22, -0.12) + Vector2.from_angle(PI * 1.62 - PI * 1.24 * i / 12.0) * 0.5 * s)
			ci.draw_colored_polygon(moon, col)
			ci.draw_line(P.call(-0.8, 0.85), P.call(0.8, 0.85), col, w, true)
		"box":
			_frame(ci, P.call(0, 0.15), Vector2(0.85, 0.6) * s, 0.08 * s, col, w)
			ci.draw_line(P.call(-0.85, -0.05), P.call(0.85, -0.05), col, w, true)
			ci.draw_circle(P.call(0, 0.12), 0.13 * s, col)
			ci.draw_arc(P.call(0, -0.45), 0.24 * s, PI, TAU, 12, col, w, true)
		"door":   # an open doorway and the way out
			ci.draw_polyline(PackedVector2Array([P.call(0.1, 0.85), P.call(-0.75, 0.85), P.call(-0.75, -0.85), P.call(0.1, -0.85)]), col, w, true)
			ci.draw_line(P.call(-0.3, 0), P.call(0.6, 0), col, w * 1.2, true)
			ci.draw_colored_polygon(PackedVector2Array([P.call(0.95, 0), P.call(0.5, -0.35), P.call(0.5, 0.35)]), col)
		"calendar":
			_frame(ci, P.call(0, 0.1), Vector2(0.75, 0.72) * s, 0.1 * s, col, w)
			ci.draw_line(P.call(-0.75, -0.22), P.call(0.75, -0.22), col, w, true)
			for x: float in [-0.35, 0.35]:
				ci.draw_line(P.call(x, -0.85), P.call(x, -0.45), col, w, true)
			ci.draw_circle(P.call(0.3, 0.38), 0.16 * s, col)
		"map":
			ci.draw_polyline(PackedVector2Array([P.call(-0.9, -0.5), P.call(-0.3, -0.75), P.call(0.3, -0.5), P.call(0.9, -0.75), P.call(0.9, 0.5),
				P.call(0.3, 0.75), P.call(-0.3, 0.5), P.call(-0.9, 0.75), P.call(-0.9, -0.5)]), col, w, true)
			for x: float in [-0.3, 0.3]:
				ci.draw_line(P.call(x, -0.75 if x < 0 else -0.5), P.call(x, 0.5 if x < 0 else 0.75), Color(col, col.a * 0.6), w * 0.8, true)
		"search":
			ci.draw_arc(P.call(-0.2, -0.2), 0.52 * s, 0, TAU, 32, col, w, true)
			ci.draw_line(P.call(0.2, 0.2), P.call(0.8, 0.8), col, w * 1.7, true)
		"gun":
			draw_gun(ci, "rifle", Rect2(P.call(-1.0, -0.4), Vector2(2.0, 0.84) * s), col)
		"tools":   # a spanner on the slant
			ci.draw_line(P.call(-0.6, 0.6), P.call(0.3, -0.3), col, w * 1.9, true)
			ci.draw_arc(P.call(0.5, -0.5), 0.32 * s, -PI * 0.05, PI * 1.55, 20, col, w * 1.6, true)
		"trophy":
			ci.draw_colored_polygon(PackedVector2Array([P.call(-0.5, -0.8), P.call(0.5, -0.8), P.call(0.4, 0.0), P.call(0.12, 0.25), P.call(-0.12, 0.25), P.call(-0.4, 0.0)]), col)
			for x: float in [-1.0, 1.0]:
				ci.draw_arc(P.call(0.5 * x, -0.45), 0.28 * s, -PI * 0.5 if x > 0 else PI * 0.5, PI * 0.5 if x > 0 else PI * 1.5, 12, col, w, true)
			ci.draw_line(P.call(0, 0.2), P.call(0, 0.65), col, w * 1.3, true)
			ci.draw_line(P.call(-0.4, 0.78), P.call(0.4, 0.78), col, w * 1.6, true)
		"mask":   # a crew's balaclava: the head and the eye slot
			var head := PackedVector2Array()
			for i in 25:
				var a := TAU * i / 24.0
				head.append(P.call(cos(a) * 0.62, sin(a) * 0.85))
			ci.draw_colored_polygon(head.slice(0, 24), col)
			ci.draw_line(P.call(-0.34, -0.2), P.call(0.34, -0.2), Color(0.05, 0.05, 0.07, col.a), 0.3 * s, true)
			for x: float in [-0.2, 0.2]:
				ci.draw_circle(P.call(x, -0.2), 0.08 * s, col)
		"shield":   # a plain shield with a star: nobody's real badge
			ci.draw_polyline(PackedVector2Array([P.call(0, -0.9), P.call(0.72, -0.62), P.call(0.66, 0.2), P.call(0, 0.9), P.call(-0.66, 0.2), P.call(-0.72, -0.62), P.call(0, -0.9)]), col, w, true)
			var star := PackedVector2Array()
			for i in 10:
				star.append(P.call(0, -0.08) + Vector2.from_angle(-PI * 0.5 + PI * i / 5.0) * (0.38 if i % 2 == 0 else 0.16) * s)
			ci.draw_colored_polygon(star, col)
		"camera":
			_frame(ci, P.call(0, 0.1), Vector2(0.88, 0.58) * s, 0.12 * s, col, w)
			ci.draw_polyline(PackedVector2Array([P.call(-0.35, -0.48), P.call(-0.22, -0.75), P.call(0.22, -0.75), P.call(0.35, -0.48)]), col, w, true)
			ci.draw_arc(P.call(0, 0.12), 0.33 * s, 0, TAU, 26, col, w, true)
			ci.draw_circle(P.call(0, 0.12), 0.12 * s, col)
		"back":
			ci.draw_polyline(PackedVector2Array([P.call(0.3, -0.7), P.call(-0.45, 0), P.call(0.3, 0.7)]), col, w * 1.5, true)
		"go":
			ci.draw_colored_polygon(PackedVector2Array([P.call(-0.45, -0.75), P.call(0.8, 0), P.call(-0.45, 0.75)]), col)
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


## What kind of gun `data` is, for its slot silhouette: pistol, smg, shotgun, marksman, rifle or taser.
static func gun_kind(data: WeaponData) -> String:
	if data == null:
		return "rifle"
	if data.stun_s > 0.0:
		return "taser"
	if data.pellets > 1:
		return "shotgun"
	if data.slot == "sidearm":
		return "pistol"
	if data.ammo_type == "marksman":
		return "marksman"
	if data.ammo_type == "9mm":
		return "smg"
	return "rifle"


## Side-on silhouettes in a 1 × 0.4 box (x along the gun, muzzle right; y down). Each part is a filled polygon.
const GUN_PARTS := {
	"rifle": [
		[[0.0, 0.13], [0.2, 0.11], [0.2, 0.24], [0.03, 0.31], [0.0, 0.31]],           # stock
		[[0.2, 0.08], [0.6, 0.08], [0.6, 0.22], [0.2, 0.22]],                         # receiver
		[[0.6, 0.1], [0.84, 0.1], [0.84, 0.19], [0.6, 0.19]],                        # handguard
		[[0.84, 0.13], [0.98, 0.13], [0.98, 0.16], [0.84, 0.16]],                    # barrel
		[[0.98, 0.115], [1.0, 0.115], [1.0, 0.175], [0.98, 0.175]],                  # muzzle device
		[[0.45, 0.22], [0.54, 0.22], [0.58, 0.38], [0.5, 0.4]],                      # curved magazine
		[[0.28, 0.22], [0.35, 0.22], [0.33, 0.36], [0.26, 0.35]],                    # grip
		[[0.28, 0.045], [0.5, 0.045], [0.5, 0.08], [0.28, 0.08]],                    # rail sight
	],
	"smg": [
		[[0.02, 0.12], [0.26, 0.12], [0.26, 0.15], [0.05, 0.15], [0.05, 0.27], [0.02, 0.27]],   # wire stock
		[[0.02, 0.24], [0.26, 0.2], [0.26, 0.23], [0.02, 0.27]],
		[[0.26, 0.08], [0.72, 0.08], [0.72, 0.21], [0.26, 0.21]],
		[[0.72, 0.12], [0.86, 0.12], [0.86, 0.16], [0.72, 0.16]],
		[[0.5, 0.21], [0.57, 0.21], [0.57, 0.4], [0.5, 0.4]],                         # straight magazine
		[[0.33, 0.21], [0.4, 0.21], [0.38, 0.35], [0.31, 0.34]],
		[[0.34, 0.05], [0.4, 0.05], [0.4, 0.08], [0.34, 0.08]],
	],
	"shotgun": [
		[[0.0, 0.12], [0.24, 0.12], [0.24, 0.22], [0.04, 0.3], [0.0, 0.3]],
		[[0.24, 0.1], [0.46, 0.1], [0.46, 0.22], [0.24, 0.22]],
		[[0.46, 0.11], [1.0, 0.11], [1.0, 0.15], [0.46, 0.15]],                      # barrel
		[[0.46, 0.165], [0.9, 0.165], [0.9, 0.19], [0.46, 0.19]],                    # magazine tube
		[[0.56, 0.155], [0.74, 0.155], [0.74, 0.23], [0.56, 0.23]],                  # pump
		[[0.3, 0.22], [0.37, 0.22], [0.33, 0.33], [0.27, 0.31]],
	],
	"marksman": [
		[[0.0, 0.14], [0.22, 0.13], [0.22, 0.24], [0.06, 0.24], [0.04, 0.31], [0.0, 0.31]],
		[[0.22, 0.12], [0.56, 0.12], [0.56, 0.23], [0.22, 0.23]],
		[[0.56, 0.14], [0.78, 0.14], [0.78, 0.21], [0.56, 0.21]],
		[[0.78, 0.16], [1.0, 0.16], [1.0, 0.185], [0.78, 0.185]],                    # long barrel
		[[0.24, 0.02], [0.56, 0.02], [0.56, 0.08], [0.24, 0.08]],                    # scope tube
		[[0.2, 0.0], [0.27, 0.0], [0.27, 0.1], [0.2, 0.1]],                          # eyepiece
		[[0.53, -0.01], [0.6, -0.01], [0.6, 0.11], [0.53, 0.11]],                     # objective bell
		[[0.33, 0.08], [0.36, 0.08], [0.36, 0.12], [0.33, 0.12]],                    # rings
		[[0.46, 0.08], [0.49, 0.08], [0.49, 0.12], [0.46, 0.12]],
		[[0.43, 0.23], [0.5, 0.23], [0.5, 0.33], [0.43, 0.33]],                       # box magazine
		[[0.27, 0.23], [0.34, 0.23], [0.31, 0.36], [0.24, 0.35]],
	],
	"pistol": [
		[[0.18, 0.06], [0.86, 0.06], [0.86, 0.17], [0.18, 0.17]],                    # slide
		[[0.2, 0.17], [0.8, 0.17], [0.8, 0.21], [0.2, 0.21]],                        # frame
		[[0.2, 0.17], [0.38, 0.17], [0.3, 0.42], [0.12, 0.4]],                       # grip
		[[0.82, 0.04], [0.85, 0.04], [0.85, 0.06], [0.82, 0.06]],                    # front sight
	],
	"taser": [
		[[0.18, 0.06], [0.78, 0.06], [0.82, 0.2], [0.18, 0.2]],
		[[0.78, 0.04], [0.92, 0.04], [0.92, 0.22], [0.78, 0.22]],                    # cartridge
		[[0.2, 0.2], [0.38, 0.2], [0.3, 0.42], [0.12, 0.4]],
	],
}


const GUN_SCALE := {"pistol": 0.6, "taser": 0.6, "smg": 0.82, "shotgun": 1.0, "marksman": 1.0, "rifle": 1.0}


## Draws a side-on silhouette of gun `kind` filling `rect` (keeps its shape, centred).
static func draw_gun(ci: CanvasItem, kind: String, rect: Rect2, col: Color) -> void:
	var parts: Array = GUN_PARTS.get(kind, GUN_PARTS.rifle)
	var k := minf(rect.size.x, rect.size.y / 0.42) * float(GUN_SCALE.get(kind, 1.0))   # a pistol looks small next to a rifle
	var o := rect.position + (rect.size - Vector2(k, k * 0.42)) * 0.5 + Vector2(0, k * 0.01)
	for part: Array in parts:
		var pts := PackedVector2Array()
		for p: Array in part:
			pts.append(o + Vector2(p[0], p[1]) * k)
		ci.draw_colored_polygon(pts, col)


## A helmet (dome with a brim) or a vest (plate carrier with shoulder straps), for the armour readout.
static func draw_armour(ci: CanvasItem, what: String, c: Vector2, s: float, col: Color) -> void:
	if what == "helmet":
		var pts := PackedVector2Array()
		for i in 17:
			var a := PI + PI * i / 16.0
			pts.append(c + Vector2(cos(a) * 0.8, sin(a) * 0.75 + 0.25) * s)
		ci.draw_colored_polygon(pts, col)
		ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-0.95, 0.25) * s, c + Vector2(0.95, 0.25) * s,
			c + Vector2(0.9, 0.45) * s, c + Vector2(-0.9, 0.45) * s]), col)
	else:
		ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-0.75, -0.55) * s, c + Vector2(-0.4, -0.8) * s,
			c + Vector2(-0.25, -0.45) * s, c + Vector2(0.25, -0.45) * s, c + Vector2(0.4, -0.8) * s, c + Vector2(0.75, -0.55) * s,
			c + Vector2(0.7, 0.8) * s, c + Vector2(-0.7, 0.8) * s]), col)


## A rounded rectangle's outline, `half` its half size.
static func _frame(ci: CanvasItem, c: Vector2, half: Vector2, r: float, col: Color, w: float) -> void:
	var pts := PackedVector2Array()
	for q in 4:
		var corner := Vector2(1 if q in [0, 3] else -1, 1 if q < 2 else -1)
		for i in 5:
			pts.append(c + (half - Vector2(r, r)) * corner + Vector2.from_angle(PI * 0.5 * (q + i / 4.0)) * r)
	pts.append(pts[0])
	ci.draw_polyline(pts, col, w, true)
