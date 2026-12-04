class_name PoliceScreen
extends Control
## The phone's Police page (DR-058, D-1095): the academy night first (AC2), then practice calls. Duty, real dispatch
## calls and pay come with the dispatch radio (a later part). Emits `closed`.

signal closed

const PoliceScene := preload("res://game/police/police_scene.gd")

var api = SocialApi.new()
## Opens the police scene in a mode; tests replace it.
var start := func(mode: String) -> void:
	PoliceScene.mode_next = mode
	(Engine.get_main_loop() as SceneTree).change_scene_to_file.call_deferred("res://game/police/police.tscn")


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var p := UiKit.page(UiKit.t("Police"))
	add_child(p.root)
	(p.back as Button).pressed.connect(func() -> void: closed.emit())
	var body: VBoxContainer = p.body
	var passed: bool = Settings.get_value("profile", "police_academy") == true
	var status := UiKit.label(status_line(passed), 19, UiKit.OK if passed else UiKit.MUTED)
	status.name = "Status"
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(status)
	var card := UiKit.card()
	var col := VBoxContainer.new()
	card.add_child(col)
	col.add_child(UiKit.label(UiKit.t("THE RULES"), 18, UiKit.WARN))
	for line in rule_lines():
		var l := UiKit.label(line, 17, UiKit.TEXT)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		col.add_child(l)
	body.add_child(card)
	var academy := UiKit.button(UiKit.t("Academy night (again)") if passed else UiKit.t("Academy night"), 22, func() -> void: start.call("academy"))
	academy.name = "Academy"
	academy.custom_minimum_size = Vector2(0, 72)
	body.add_child(academy)
	var call_btn := UiKit.button(UiKit.t("Practice call: a robbery") if passed else UiKit.t("Practice call (pass the academy first)"), 22, func() -> void: start.call("call"))
	call_btn.name = "Call"
	call_btn.disabled = not passed
	call_btn.custom_minimum_size = Vector2(0, 72)
	body.add_child(call_btn)


## (also used by tests)
static func status_line(passed: bool) -> String:
	if passed:
		return UiKit.t("Academy: passed. Practice calls are open.")
	return UiKit.t("Academy: not yet. Every officer passes it once before going on a call.")


static func rule_lines() -> Array[String]:
	return [UiKit.t("Cuff only someone who is down, stunned or has their hands up."),
		UiKit.t("Never fire at someone with their hands up or in cuffs: it is a violation."),
		UiKit.t("Three violations and your badge is taken."),
		UiKit.t("Bring cuffed suspects to the van to book them.")]
