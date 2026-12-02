class_name ReportDialog
extends Control
## Report a player (SAF-003) and/or block them (SAF-001). Shown over any social screen.
## The reported/blocked player is never told. Emits `done(blocked: bool)` or `closed`.

signal done(blocked: bool)
signal closed

const LABELS := {"harassment": "Harassment", "sexual_content": "Sexual content", "hate": "Hate",
	"scam": "Scam / money", "underage": "Under 18", "cheating": "Cheating", "impersonation": "Pretending to be someone",
	"other": "Something else"}

var api = SocialApi.new()
var target_id := ""
var target_name := ""
var match_id := ""
var block_only := false              ## just the block confirmation, no report form
var category := ""
var _note: LineEdit
var _also_block: CheckButton
var _message: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var card := UiKit.card()
	card.custom_minimum_size = Vector2(820, 0)
	center.add_child(card)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	card.add_child(col)
	if block_only:
		col.add_child(UiKit.label(UiKit.t("Block %s?") % target_name, 28, UiKit.TEXT))
		col.add_child(UiKit.label("They won't be able to find you, message you, call you or send requests. They are not told.", 19, UiKit.MUTED))
	else:
		col.add_child(UiKit.label(UiKit.t("Report %s") % target_name, 28, UiKit.TEXT))
		col.add_child(UiKit.label("What happened? Our team reviews every report. They are not told who reported them.", 18, UiKit.MUTED))
		var grid := GridContainer.new()
		grid.columns = 4
		grid.add_theme_constant_override("h_separation", 8)
		grid.add_theme_constant_override("v_separation", 8)
		var group := ButtonGroup.new()
		for key in SocialApi.REPORT_CATEGORIES:
			var b := UiKit.button(LABELS[key], 17)
			b.toggle_mode = true
			b.button_group = group
			b.custom_minimum_size = Vector2(190, 56)
			var k: String = key
			b.button_pressed = key == category   # e.g. "scam" when opened from a chat warning
			b.pressed.connect(func() -> void: category = k)
			grid.add_child(b)
		col.add_child(grid)
		_note = LineEdit.new()
		_note.placeholder_text = UiKit.t("Anything else we should know? (optional)")
		_note.max_length = 300
		_note.custom_minimum_size = Vector2(0, 56)
		_note.add_theme_font_size_override("font_size", 19)
		col.add_child(_note)
		_also_block = CheckButton.new()
		_also_block.text = UiKit.t("Also block them")
		_also_block.button_pressed = true
		_also_block.add_theme_font_size_override("font_size", 20)
		col.add_child(_also_block)
	_message = UiKit.label("", 18, UiKit.MUTED)
	col.add_child(_message)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	col.add_child(row)
	var cancel := UiKit.button("Cancel", 22, func() -> void: closed.emit())
	cancel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(cancel)
	var go := UiKit.button("Block" if block_only else "Send report", 22, submit)
	go.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	go.add_theme_color_override("font_color", UiKit.BAD)
	row.add_child(go)


func submit() -> void:
	if block_only:
		var b: Dictionary = await api.block(target_id)
		if b.ok:
			done.emit(true)
		else:
			UiKit.set_message(_message, b.error, UiKit.BAD)
		return
	if category == "":
		UiKit.set_message(_message, "Pick what happened.", UiKit.WARN)
		return
	var r: Dictionary = await api.report(target_id, category, _note.text.strip_edges(), match_id)
	if not r.ok:
		UiKit.set_message(_message, r.error, UiKit.BAD)
		return
	var blocked := false
	if _also_block.button_pressed:
		blocked = (await api.block(target_id)).ok
	done.emit(blocked)


## Tests.
func set_note(text: String) -> void:
	_note.text = text


func set_also_block(on: bool) -> void:
	_also_block.button_pressed = on
