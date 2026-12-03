class_name GuidelinesView
extends Control
## The current Community rules (SAF-014), full screen. From Settings it is just a reader; before Open to Dating
## it asks the player to confirm they've read them (`ask_confirm`). The short summary comes first so a player who
## skips reading still sees the key points. Emits `agreed` or `closed`.

signal agreed
signal closed

var ask_confirm := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var p := UiKit.page("Community rules")
	add_child(p.root)
	(p.back as Button).pressed.connect(func() -> void: closed.emit())
	var body: VBoxContainer = p.body
	if ask_confirm:
		body.add_child(UiKit.label("Before you turn on Open to dating, please read the rules again.", 20, UiKit.WARN))
	body.add_child(UiKit.label(LegalTexts.SUMMARY, 20, UiKit.TEXT))
	var rules := UiKit.label(LegalTexts.GUIDELINES, 19, UiKit.TEXT)
	rules.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(rules)
	body.add_child(UiKit.label(LegalTexts.DRAFT_NOTE, 16, UiKit.MUTED))
	if ask_confirm:
		body.add_child(UiKit.button("I've read them — continue", 22, func() -> void: agreed.emit()))
