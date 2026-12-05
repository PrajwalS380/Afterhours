class_name PrisonScreen
extends Control
## The phone's Prison page (DR-061 part 1, D-1117): Kalapur Central. With a sentence from the city (DR-062) it shows
## the time left (it runs while you're offline, AC2), what paying the fine instead costs, and the way in; the stay's
## clock is the city's. Without one it offers a practice stay (12 minutes, nothing saved) so every place can be tried.
## Emits `closed`.

signal closed

const PrisonScene := preload("res://game/modes/prison/prison_scene.gd")

var api = SocialApi.new()
var world_id := ""
var sentence := {}                       ## sentence_get's answer ({} until loaded or offline)
## Opens the prison scene; tests replace it.
var start_scene := func() -> void:
	(Engine.get_main_loop() as SceneTree).change_scene_to_file.call_deferred("res://game/modes/prison/prison.tscn")
var _body: VBoxContainer
var _status: Label
var _message: Label
var _actions: VBoxContainer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var p := UiKit.page(UiKit.t("Prison"))
	add_child(p.root)
	(p.back as Button).pressed.connect(func() -> void: closed.emit())
	_body = p.body
	var card := UiKit.card()
	card.name = "Venue"
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	card.add_child(col)
	col.add_child(UiKit.label(UiKit.t("Kalapur Central"), 22, UiKit.TEXT))
	col.add_child(UiKit.label(UiKit.t("Concrete, bars and buzzing tubes; a yard in the rain behind the wire. Short sentences, never a waiting room."), 17, UiKit.MUTED))
	_body.add_child(card)
	_body.add_child(UiKit.section(UiKit.t("Inside")))
	for line in places_lines():
		_body.add_child(UiKit.label("· " + line, 17, UiKit.TEXT))
	_body.add_child(UiKit.section(UiKit.t("Your sentence")))
	_status = UiKit.label(UiKit.t("No sentence.") if world_id == "" else UiKit.t("Checking with the court…"), 19, UiKit.TEXT)
	_status.name = "Status"
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.add_child(_status)
	_actions = VBoxContainer.new()
	_actions.add_theme_constant_override("separation", 8)
	_body.add_child(_actions)
	_message = UiKit.label("", 17, UiKit.MUTED)
	_message.name = "Message"
	_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.add_child(_message)
	if world_id == "":
		var w = Settings.get_value("profile", "world_id")
		world_id = str(w) if w != null else ""
	if world_id == "":
		_status.text = UiKit.t("No sentence.")
		_show_actions()
	else:
		_load()


static func places_lines() -> Array[String]:
	return [
		UiKit.t("The workshop: build radios, fans and padlocks. Each job cuts your time, up to 30 % of the sentence."),
		UiKit.t("The library: short lessons that teach skills you keep."),
		UiKit.t("The mess hall: Bhola trades in prison tokens. Contraband is searched for."),
		UiKit.t("The yard: fists only, in the painted ring. Respect opens contacts with work for you outside."),
		UiKit.t("Feeling targeted? Ask for a safe cell from your bunk."),
	]


## The sentence in one line (also used by tests).
static func sentence_line(s: Dictionary) -> String:
	if not s.get("in_jail", false):
		return UiKit.t("No sentence. You're free.")
	var left := int(s.get("remaining_s", 0))
	return UiKit.t("%d-minute sentence: %d:%02d left. It counts down even while you're away.") % [int(s.get("minutes", 0)), left / 60, left % 60]


func _load() -> void:
	var r: Dictionary = await api.sentence_get(world_id)
	if not is_instance_valid(_status):
		return
	if r.ok and r.data is Dictionary:
		sentence = r.data
		_status.text = sentence_line(sentence)
	else:
		sentence = {}
		_status.text = UiKit.t("The court can't be reached. You can still try a practice stay.")
	_show_actions()


func _show_actions() -> void:
	for c in _actions.get_children():
		c.queue_free()
	if sentence.get("in_jail", false):
		var go := UiKit.button(UiKit.t("Serve your time"), 24, serve)
		go.name = "Serve"
		go.custom_minimum_size = Vector2(0, 72)
		_actions.add_child(go)
		var fine := UiKit.button(UiKit.t("Pay %d instead of the time") % int(sentence.get("fine_to_skip", 0)), 19, pay_fine)
		fine.name = "Fine"
		_actions.add_child(fine)
		return
	var practice := UiKit.button(UiKit.t("Practice stay (12 minutes)"), 22, practice_stay)
	practice.name = "Practice"
	practice.custom_minimum_size = Vector2(0, 64)
	_actions.add_child(practice)


func serve() -> void:
	PrisonScene.minutes_next = int(sentence.get("minutes", 0))
	PrisonScene.left_next = float(sentence.get("remaining_s", 0))
	PrisonScene.world_next = world_id
	LiveOps.track("prison_serve", {"minutes": PrisonScene.minutes_next})
	start_scene.call()


func practice_stay() -> void:
	PrisonScene.minutes_next = 0
	PrisonScene.left_next = -1.0
	PrisonScene.world_next = ""
	start_scene.call()


func pay_fine() -> void:
	var r: Dictionary = await api.fine_pay(world_id)
	if not is_instance_valid(_message):
		return
	if r.ok:
		LiveOps.track("prison_fine", {"paid": int(r.data.get("paid", 0)) if r.data is Dictionary else 0})
		UiKit.set_message(_message, UiKit.t("Fine paid. You're free."), UiKit.OK)
		sentence = {"in_jail": false}
		_status.text = sentence_line(sentence)
		_show_actions()
	else:
		UiKit.set_message(_message, str(r.get("error", UiKit.t("The court can't be reached."))), UiKit.BAD)
