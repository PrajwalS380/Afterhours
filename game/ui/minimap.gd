class_name Minimap
extends Control
## LAST CALL minimap (north up): sectors (dark = power cut, amber = about to go dark), roads,
## extraction points (green = open, white = opening soon) with seats, you (arrow) and your partner (dot).

const SIZE := 170.0

var rules: LastCallRules
var player: PlayerBody
var partner: PlayerBody
var pings: Array = []          ## {pos: Vector3, until: float} — your team's pings (scene keeps them)
var _pulse := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(SIZE, SIZE)
	size = Vector2(SIZE, SIZE)


func _process(delta: float) -> void:
	_pulse += delta
	queue_redraw()


func _to_map(p: Vector3) -> Vector2:
	return Vector2((p.x + HarbourMap.HALF) / (HarbourMap.HALF * 2.0), (p.z + HarbourMap.HALF) / (HarbourMap.HALF * 2.0)) * SIZE


func _draw() -> void:
	if rules == null:
		return
	draw_rect(Rect2(Vector2.ZERO, Vector2(SIZE, SIZE)), Color(0.02, 0.03, 0.06, 0.75))
	var cell := SIZE / 3.0
	var warn: Dictionary = rules.next_cut()
	for row in 3:
		for col in 3:
			var id: String = HarbourMap.SECTOR_IDS[row][col]
			var r := Rect2(Vector2(col, row) * cell, Vector2(cell, cell))
			if rules.cut_sectors.has(id):
				draw_rect(r, Color(0.0, 0.0, 0.0, 0.75))
				draw_line(r.position, r.end, Color(1, 0.2, 0.3, 0.5), 1.5)
			elif not warn.is_empty() and warn.sector == id and warn.seconds <= LastCallConfig.POWER_CUT_WARNING:
				draw_rect(r, Color(1.0, 0.65, 0.1, 0.18 + 0.12 * sin(_pulse * 6.0)))
			draw_rect(r, Color(1, 1, 1, 0.12), false, 1.0)
	# Shoreline.
	var shore := (LastCallConfig.DURATION * 0.0) + (HarbourMap.WATER_Z + HarbourMap.HALF) / (HarbourMap.HALF * 2.0) * SIZE
	draw_rect(Rect2(0, shore, SIZE, SIZE - shore), Color(0.1, 0.2, 0.35, 0.6))
	# Extractions.
	var font := ThemeDB.fallback_font
	var drawn := {}
	for e in rules.extraction_status():
		if drawn.has(e.at) and not e.open:
			continue
		drawn[e.at] = true
		var p := _to_map(e.pos)
		var c := ColourMode.get_color("safe") if e.open else Color(1, 1, 1, 0.75 if e.opens_in < 90.0 else 0.35)
		if e.open:
			draw_circle(p, 6.0, c)          # open: filled dot
		else:
			draw_arc(p, 5.0, 0, TAU, 16, c, 2.0)   # closed: hollow ring (shape, not only colour: UX-004 AC3)
		draw_string(font, p + Vector2(8, 5), "%s %d" % [str(e.name).substr(0, 1), e.seats], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, c)
	# Clue Hunt (SYS-M4): rough search circles for clues nobody has touched yet — never the exact spot.
	if rules is ClueHuntRules:
		for a in (rules as ClueHuntRules).open_search_areas():
			draw_arc(_to_map(a.pos), float(a.radius) / (HarbourMap.HALF * 2.0) * SIZE, 0, TAU, 24, Color(1.0, 0.95, 0.79, 0.55), 1.5)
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
