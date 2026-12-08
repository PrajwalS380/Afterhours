class_name NightReportCard
extends Control
## The dawn night report (DR-049 AC7, AC9). Built from Agent B's `night_report` reply, which already holds only the
## player's own and public events of that night: {night, items: [{type, text}], money_change}.
## Shows money, Heat, turf and clue counts, a highlight, and — after about 3 hours of play today — one gentle line.
## "Save image" draws a separate picture with numbers only (no event text, so no other player's name can be in it).

signal closed

const MAX_LINES := 6

var report: Dictionary = {}
var world_name := ""
var _panel: PanelContainer


static func summary(r: Dictionary) -> Dictionary:
	var out := {"money": int(r.get("money_change", 0)), "turf": 0, "clues": 0, "heat": 0, "events": 0}
	for it in r.get("items", []):
		if not it is Dictionary:
			continue
		out.events += 1
		var t := str(it.get("type", ""))
		if t.begins_with("turf"):
			out.turf += 1
		elif t == "clue" or t == "final_accusation":
			out.clues += 1
		elif t == "heat":
			out.heat += 1
	return out


## Worth showing? A night with nothing of yours in it isn't shown (it's just marked seen).
static func has_content(r: Dictionary) -> bool:
	return int(r.get("money_change", 0)) != 0 or (r.get("items", []) as Array).size() > 0


static func money_text(m: int) -> String:
	return ("+%d" % m) if m > 0 else str(m)


func _ready() -> void:
	name = "NightReport"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0.01, 0.02, 0.05, 0.78)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	_panel = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.07, 0.12, 0.97)
	sb.border_color = Color(0.45, 0.62, 0.95, 0.5)   # pre-dawn blue
	sb.border_width_top = 3
	sb.set_corner_radius_all(10)
	sb.set_content_margin_all(26)
	_panel.add_theme_stylebox_override("panel", sb)
	_panel.custom_minimum_size = Vector2(620, 0)
	_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(_panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	_panel.add_child(col)
	var s := summary(report)
	var title := UiKit.label(UiKit.t("Dawn · Night %d report") % int(report.get("night", 0)), 30, Color(0.62, 0.78, 1.0))
	title.name = "Title"
	col.add_child(title)
	if world_name != "":
		col.add_child(UiKit.label(world_name, 17, UiKit.MUTED))
	var money := UiKit.label(UiKit.t("Money: %s") % money_text(s.money), 26, UiKit.OK if s.money >= 0 else UiKit.BAD)
	money.name = "Money"
	col.add_child(money)
	var counts := UiKit.label(UiKit.t("Turf moves %d · Clues %d · Heat changes %d") % [s.turf, s.clues, s.heat], 19, UiKit.TEXT)
	counts.name = "Counts"
	col.add_child(counts)
	var items: Array = report.get("items", [])
	if items.size() > 0:
		col.add_child(UiKit.label(UiKit.t("Highlight"), 16, UiKit.WARN))
		var hi := UiKit.label(str((items[0] as Dictionary).get("text", "")), 20, UiKit.TEXT)
		hi.name = "Highlight"
		hi.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		col.add_child(hi)
		for i in range(1, mini(items.size(), MAX_LINES)):
			var l := UiKit.label("· " + str((items[i] as Dictionary).get("text", "")), 17, UiKit.MUTED)
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			col.add_child(l)
	var note := PlayToday.healthy_note()
	if note != "":
		var n := UiKit.label(note, 19, Color(0.62, 0.78, 1.0))
		n.name = "HealthyNote"
		col.add_child(n)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.alignment = BoxContainer.ALIGNMENT_END
	col.add_child(row)
	var save := UiKit.button("Save image", 20, func() -> void: _save_image())
	save.name = "SaveImage"
	row.add_child(save)
	var ok := UiKit.button("Good night", 20, func() -> void:
		closed.emit()
		queue_free())
	ok.name = "Close"
	row.add_child(ok)
	if not bool(Settings.get_value("accessibility", "reduced_motion")):
		_panel.modulate.a = 0.0
		var tw := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(_panel, "modulate:a", 1.0, 0.6)
	LiveOps.track("night_report", {"action": "view"})


## The picture to share (AC7): a night-to-dawn gradient with the night number and the player's own numbers only —
## no event text, so no other player's name can be in it. Drawn off-screen; null where nothing renders (headless).
static func share_image(r: Dictionary, host: Node, size := Vector2i(1080, 608)) -> Image:
	if DisplayServer.get_name() == "headless":
		return null
	var vp := SubViewport.new()
	vp.size = size
	vp.transparent_bg = false
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	var bg := TextureRect.new()
	var g := Gradient.new()
	g.set_color(0, Color(0.03, 0.04, 0.10))
	g.set_color(1, Color(0.24, 0.36, 0.60))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(0, 1)
	bg.texture = gt
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	bg.size = Vector2(size)
	vp.add_child(bg)
	var col := VBoxContainer.new()
	col.position = Vector2(70, 60)
	col.add_theme_constant_override("separation", 14)
	vp.add_child(col)
	var s := summary(r)
	col.add_child(UiKit.label("AFTERHOURS", 40, UiKit.NEON))
	col.add_child(UiKit.label(UiKit.t("Dawn · Night %d report") % int(r.get("night", 0)), 52, Color(0.75, 0.85, 1.0)))
	col.add_child(UiKit.label(UiKit.t("Money: %s") % money_text(s.money), 46, UiKit.OK if s.money >= 0 else UiKit.BAD))
	col.add_child(UiKit.label(UiKit.t("Turf moves %d · Clues %d · Heat changes %d") % [s.turf, s.clues, s.heat], 32, UiKit.TEXT))
	for l in col.get_children():
		(l as Label).autowrap_mode = TextServer.AUTOWRAP_OFF
	var foot := UiKit.label(UiKit.t("A night in the city · afterhours"), 24, UiKit.MUTED)
	foot.autowrap_mode = TextServer.AUTOWRAP_OFF
	foot.position = Vector2(70, size.y - 70)
	vp.add_child(foot)
	host.add_child(vp)
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	vp.queue_free()
	return img


func _save_image() -> void:
	DirAccess.make_dir_recursive_absolute("user://shares")
	var path := "user://shares/night_%d.png" % int(report.get("night", 0))
	var img: Image = await share_image(report, self)
	if img == null:
		return
	img.save_png(path)
	LiveOps.track("night_report", {"action": "share"})
	var saved := get_node_or_null("Saved")
	if saved == null:
		saved = UiKit.label("", 17, UiKit.OK)
		saved.name = "Saved"
		saved.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
		saved.offset_top = -60
		add_child(saved)
	(saved as Label).text = UiKit.t("Saved to the phone's game folder.")
