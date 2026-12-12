extends CanvasLayer
## Watches the date check-in (DATE-012, D-1175) wherever the player is in the app. When it's due, a small card asks
## "Are you okay?" with "I'm fine" and "Get help"; after 10 minutes without an answer the card comes back, firmer.
## It never blocks play (it sits at the top of the screen). Off on servers.

const EVERY_S := 5.0

var card: PanelContainer
var shown := ""                          ## "", "first" or "second" (tests read it)
var _wait := 0.0
var _title: Label


func _ready() -> void:
	layer = 90
	if NetService.is_server_mode():
		set_process(false)


func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = EVERY_S
	check()


## Shows or hides the card for the current time.
func check(now := -1) -> void:
	var d := CheckIn.due(now)
	if d == shown:
		return
	shown = d
	if d == "none":
		if card:
			card.queue_free()
			card = null
		return
	if card == null:
		_build()
	_title.text = UiKit.t("Are you okay?") if d == "first" else UiKit.t("Checking again: are you okay?")
	(card.get_theme_stylebox("panel") as StyleBoxFlat).border_color = UiKit.WARN if d == "first" else UiKit.BAD


func fine() -> void:
	CheckIn.answer_fine()
	check()


func get_help() -> void:
	var p := CheckInPanel.new()
	p.help_only = true
	p.closed.connect(func() -> void: p.queue_free())
	add_child(p)


func _build() -> void:
	card = PanelContainer.new()
	card.name = "CheckInCard"
	card.anchor_left = 0.5
	card.anchor_right = 0.5
	card.offset_left = -300
	card.offset_right = 300
	card.offset_top = 70
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.07, 0.11, 0.95)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(14)
	sb.set_content_margin_all(16)
	card.add_theme_stylebox_override("panel", sb)
	add_child(card)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	card.add_child(col)
	_title = UiKit.label("", 24)
	col.add_child(_title)
	col.add_child(UiKit.label(UiKit.t("You asked us to check on you."), 17, UiKit.MUTED))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	col.add_child(row)
	var ok := UiKit.button("I'm fine", 22, fine)
	ok.name = "Fine"
	ok.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(ok)
	var help := UiKit.button("Get help", 22, get_help)
	help.name = "Help"
	help.add_theme_color_override("font_color", UiKit.BAD)
	help.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(help)
