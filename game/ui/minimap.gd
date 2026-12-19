class_name Minimap
extends Control
## LAST CALL minimap (north up): sectors (dark = power cut, amber = about to go dark), roads,
## extraction points (green = open, white = opening soon) with seats, you (arrow) and your partner (dot).

const SIZE := 170.0

var rules: LastCallRules
var player: PlayerBody
var partner: PlayerBody
var pings: Array = []          ## {pos: Vector3, until: float} — your team's pings (scene keeps them)
var map: HarbourMap            ## D-1324: when set, the minimap shows a picture of the real streets
var _picture: ImageTexture
var _pulse := 0.0


## D-1324: how many metres across the minimap shows, centred on you (the whole Harbour is 600 m). Tap-free: the
## full map is in the bag and on the extraction banner; this one is for the streets around you.
const VIEW_M := 240.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	custom_minimum_size = Vector2(SIZE, SIZE)
	size = Vector2(SIZE, SIZE)


func _process(delta: float) -> void:
	_pulse += delta
	queue_redraw()


## The world square (x, z) the minimap shows now: VIEW_M around you, kept inside the map; the whole map with no player.
func view() -> Rect2:
	var full := HarbourMap.HALF * 2.0
	if player == null or not is_instance_valid(player) or _picture == null:
		return Rect2(-HarbourMap.HALF, -HarbourMap.HALF, full, full)
	var c := Vector2(player.global_position.x, player.global_position.z)
	var lo := clampf(c.x - VIEW_M * 0.5, -HarbourMap.HALF, HarbourMap.HALF - VIEW_M)
	var top := clampf(c.y - VIEW_M * 0.5, -HarbourMap.HALF, HarbourMap.HALF - VIEW_M)
	return Rect2(lo, top, VIEW_M, VIEW_M)


func _to_map(p: Vector3) -> Vector2:
	var v := view()
	return (Vector2(p.x, p.z) - v.position) / v.size * SIZE


func _rect_to_map(world: Rect2) -> Rect2:
	var a := _to_map(Vector3(world.position.x, 0, world.position.y))
	var b := _to_map(Vector3(world.end.x, 0, world.end.y))
	return Rect2(a, b - a)


func _draw() -> void:
	if rules == null:
		return
	draw_rect(Rect2(Vector2.ZERO, Vector2(SIZE, SIZE)), Color(0.02, 0.03, 0.06, 0.75))
	if _picture == null and map != null:
		_picture = ImageTexture.create_from_image(paint(map))
	if _picture:   # the part of the picture around you
		var v := view()
		var k := PICTURE_PX / (HarbourMap.HALF * 2.0)
		var src := Rect2((v.position + Vector2.ONE * HarbourMap.HALF) * k, v.size * k)
		draw_texture_rect_region(_picture, Rect2(Vector2.ZERO, Vector2(SIZE, SIZE)), src, Color(1, 1, 1, 0.92))
	var warn: Dictionary = rules.next_cut()
	for row in 3:
		for col in 3:
			var id: String = HarbourMap.SECTOR_IDS[row][col]
			var r := _rect_to_map(Rect2(-HarbourMap.HALF + col * HarbourMap.SECTOR, -HarbourMap.HALF + row * HarbourMap.SECTOR,
				HarbourMap.SECTOR, HarbourMap.SECTOR))
			if rules.cut_sectors.has(id):
				draw_rect(r, Color(0.0, 0.0, 0.0, 0.75))
				draw_line(r.position, r.end, Color(1, 0.2, 0.3, 0.5), 1.5)
			elif not warn.is_empty() and warn.sector == id and warn.seconds <= LastCallConfig.POWER_CUT_WARNING:
				draw_rect(r, Color(1.0, 0.65, 0.1, 0.18 + 0.12 * sin(_pulse * 6.0)))
			draw_rect(r, Color(1, 1, 1, 0.12), false, 1.0)
	if _picture == null:   # no picture: the plain shoreline
		draw_rect(_rect_to_map(Rect2(-HarbourMap.HALF, HarbourMap.WATER_Z, HarbourMap.HALF * 2.0, HarbourMap.HALF - HarbourMap.WATER_Z)),
			Color(0.1, 0.2, 0.35, 0.6))
	# Extractions.
	var font := ThemeDB.fallback_font
	var drawn := {}
	var pinned: Array[Vector2] = []
	for e in rules.extraction_status():
		if drawn.has(e.at) and not e.open:
			continue
		drawn[e.at] = true
		var p := _to_map(e.pos)
		var inside := Rect2(Vector2.ZERO, Vector2(SIZE, SIZE)).grow(-8.0)
		if not inside.has_point(p):   # out of view: pinned to the edge, toward it (stacked, never on top of another)
			p = p.clamp(inside.position, inside.end)
			for q: Vector2 in pinned:
				if q.distance_to(p) < 15.0:
					p.y += 15.0 if p.y < SIZE * 0.5 else -15.0
			pinned.append(p)
		var c := ColourMode.get_color("safe") if e.open else Color(1, 1, 1, 0.75 if e.opens_in < 90.0 else 0.35)
		if e.open:
			draw_circle(p, 6.0, c)          # open: filled dot
		else:
			draw_arc(p, 5.0, 0, TAU, 16, c, 2.0)   # closed: hollow ring (shape, not only colour: UX-004 AC3)
		var tx := p + (Vector2(8, 5) if p.x < SIZE - 40.0 else Vector2(-34, 5))
		draw_string(font, tx, "%s %d" % [str(e.name).substr(0, 1), e.seats], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, c)
	# Clue Hunt (SYS-M4): rough search circles for clues nobody has touched yet — never the exact spot.
	if rules is ClueHuntRules:
		for a in (rules as ClueHuntRules).open_search_areas():
			draw_arc(_to_map(a.pos), float(a.radius) / view().size.x * SIZE, 0, TAU, 24, Color(1.0, 0.95, 0.79, 0.55), 1.5)
	# Alarms and bounties seen by everyone, and your team's pings.
	for a in rules.alerts:
		var p := _to_map(a.pos)
		var c := ColourMode.get_color("objective") if a.kind == "bounty" else (ColourMode.get_color("clue") if a.kind == "clue" else ColourMode.get_color("enemy"))
		draw_arc(p, 6.0 + 3.0 * sin(_pulse * 8.0), 0, TAU, 16, c, 2.0)
		draw_string(font, p + Vector2(-4, -9), str(a.text), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, c)
	for pg in pings:
		var p := _to_map(pg.pos)
		draw_line(p + Vector2(-4, -4), p + Vector2(4, 4), ColourMode.get_color("ally"), 2.0)
		draw_line(p + Vector2(-4, 4), p + Vector2(4, -4), ColourMode.get_color("ally"), 2.0)
	# Partner and player.
	if partner and not partner.is_out():
		draw_circle(_to_map(partner.global_position), 4.0, ColourMode.get_color("ally"))
	if player and not player.is_out():
		var p := _to_map(player.global_position)
		var fwd := Vector2(-sin(player.rotation.y), -cos(player.rotation.y))
		var side := Vector2(-fwd.y, fwd.x)
		draw_colored_polygon(PackedVector2Array([p + fwd * 8.0, p - fwd * 5.0 + side * 5.0, p - fwd * 5.0 - side * 5.0]), Color.WHITE)
	draw_rect(Rect2(Vector2.ZERO, Vector2(SIZE, SIZE)), Color(1, 1, 1, 0.35), false, 1.5)


const PICTURE_PX := 512


## D-1324: a top-down picture of the Harbour, painted once from the map's own data: ground, pavements, the four
## roads with their centre dashes, every building's footprint (taller is lighter, with a dark edge), the shop rows,
## the water and its shoreline, and the pier. A few hundred rectangles into a 512 px image: a few ms, once.
static func paint(m: HarbourMap) -> Image:
	var img := Image.create(PICTURE_PX, PICTURE_PX, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.085, 0.095, 0.1))
	var k := PICTURE_PX / (HarbourMap.HALF * 2.0)
	var to_px := func(r: Rect2) -> Rect2i:
		var a := Vector2i(floori((r.position.x + HarbourMap.HALF) * k), floori((r.position.y + HarbourMap.HALF) * k))
		var b := Vector2i(ceili((r.end.x + HarbourMap.HALF) * k), ceili((r.end.y + HarbourMap.HALF) * k))
		return Rect2i(a, (b - a).max(Vector2i.ONE))
	var full := HarbourMap.HALF * 2.0
	for x in [-100.0, 100.0]:   # pavements, then the roads on top
		img.fill_rect(to_px.call(Rect2(x - 11.0, -HarbourMap.HALF, 22.0, full)), Color(0.15, 0.155, 0.165))
	for z in [-100.0, 100.0]:
		img.fill_rect(to_px.call(Rect2(-HarbourMap.HALF, z - 11.0, full, 22.0)), Color(0.15, 0.155, 0.165))
	for x in [-100.0, 100.0]:
		img.fill_rect(to_px.call(Rect2(x - 7.0, -HarbourMap.HALF, 14.0, full)), Color(0.27, 0.27, 0.29))
	for z in [-100.0, 100.0]:
		img.fill_rect(to_px.call(Rect2(-HarbourMap.HALF, z - 7.0, full, 14.0)), Color(0.27, 0.27, 0.29))
	for i in range(-15, 15):   # centre dashes every 20 m
		var t := i * 20.0
		for x in [-100.0, 100.0]:
			img.fill_rect(to_px.call(Rect2(x - 0.4, t, 0.8, 9.0)), Color(0.55, 0.52, 0.4))
		for z in [-100.0, 100.0]:
			img.fill_rect(to_px.call(Rect2(t, z - 0.4, 9.0, 0.8)), Color(0.55, 0.52, 0.4))
	if m.shop_rows:
		for r: Rect2 in m.shop_rows.footprints():
			img.fill_rect(to_px.call(r.grow(0.6)), Color(0.05, 0.05, 0.06))
			img.fill_rect(to_px.call(r), Color(0.25, 0.22, 0.21))
	for b: Dictionary in m.buildings:
		var c: Vector3 = b.c
		var r := Rect2(c.x - float(b.w) * 0.5, c.z - float(b.d) * 0.5, float(b.w), float(b.d))
		var lift := clampf(float(b.height) / 30.0, 0.0, 1.0)
		img.fill_rect(to_px.call(r.grow(1.2)), Color(0.04, 0.04, 0.05))
		img.fill_rect(to_px.call(r), Color(0.2, 0.215, 0.24).lerp(Color(0.36, 0.37, 0.4), lift))
	var water := Rect2(-HarbourMap.HALF, HarbourMap.WATER_Z, full, HarbourMap.HALF - HarbourMap.WATER_Z)
	img.fill_rect(to_px.call(water), Color(0.07, 0.15, 0.25))
	img.fill_rect(to_px.call(Rect2(-HarbourMap.HALF, HarbourMap.WATER_Z - 1.0, full, 2.0)), Color(0.3, 0.42, 0.5))
	img.fill_rect(to_px.call(Rect2(HarbourMap.PIER.position.x, HarbourMap.PIER.position.y, HarbourMap.PIER.size.x,
		HarbourMap.PIER.size.y)), Color(0.36, 0.3, 0.23))
	return img
