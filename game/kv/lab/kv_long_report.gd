extends "res://game/kv/lab/kv_speed_report.gd"
## The one page at the end of the 40 minutes (K-24). Drawn for 1280 × 720 and scaled to the screen.

const WORDS := {"frames": ["Frames each second", "%.0f", "at least %.0f"], "heat": ["Warmest battery", "%.1f °C", "below %.0f °C"], "memory": ["Memory grows by", "%.0f MB", "less than %.0f MB"],
	"charge": ["Battery used", "%.0f %%", "at most %.0f %%"]}


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), BACK)
	var s := minf(size.x / 1280.0, size.y / 720.0)
	draw_set_transform((size - Vector2(1280, 720) * s) * 0.5, 0.0, Vector2(s, s))
	_write(Vector2(40, 48), "Long run: %d minutes" % roundi(minutes), 30)
	_write(Vector2(40, 76), "%s  ·  %s  ·  %.1f GB  ·  %s  ·  %s  ·  picture level %d%s" % [result.phone, result.chip, result.ram_gb, result.screen, result.system, result.tier, "  ·  on the charger, not valid" if result.plugged else ""], 16, SOFT)
	var y := 140.0
	for r: Array in result.table:
		var w: Array = WORDS[r[0]]
		_write(Vector2(40, y), w[0], 18, SOFT)
		if r[3] == "not told":
			_write(Vector2(40, y + 42), "The phone doesn't tell", 24)
		else:
			_write(Vector2(40, y + 46), w[1] % r[1], 38)
			_write(Vector2(230, y + 44), "%s %s" % [SIGNS[r[3]], r[3]], 20, COLOURS[r[3]].lightened(0.25))
		_write(Vector2(40, y + 72), w[2] % r[2], 15, SOFT)
		y += 122
	_write(Vector2(40, 676), "%d rounds  ·  bot stuck %d times" % [result.rounds, result.stuck.size()], 15, SOFT)
	var frames: Array[Vector2] = []
	var warm: Array[Vector2] = []
	var held: Array[Vector2] = []
	for h: Dictionary in result.log:
		if h.t < 10.0:
			continue
		frames.append(Vector2(h.t, 1000.0 / maxf(h.frame, 1.0)))
		held.append(Vector2(h.t, h.own_mb))
		if h.battery > 0:
			warm.append(Vector2(h.t, h.battery))
	_chart(Vector2(620, 130), "Frames each second", frames, result.table[0][2])
	_chart(Vector2(620, 325), "Battery, °C", warm, 41.0)
	_chart(Vector2(620, 520), "Memory of the app, MB", held, held[0].y if held else 0.0)
