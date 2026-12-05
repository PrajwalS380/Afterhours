class_name FightClubScreen
extends Control
## The phone's Fight club page (DR-019 part 2, D-1115): the venue (the basement under the fish market), the bracket
## size (8 or 16: everyone there fights, seeded by rating), the house rules in plain words, and the stairs down.
## Offline this is a practice night against bots. Emits `closed`.

signal closed

const FightClubScene := preload("res://game/modes/fight_club/fight_club_scene.gd")

var bracket_size := 8
var _body: VBoxContainer
## Opens the fight club scene; tests replace it.
var start_scene := func() -> void:
	(Engine.get_main_loop() as SceneTree).change_scene_to_file.call_deferred("res://game/modes/fight_club/fight_club.tscn")


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var p := UiKit.page(UiKit.t("Fight club"))
	add_child(p.root)
	(p.back as Button).pressed.connect(func() -> void: closed.emit())
	_body = p.body
	var card := UiKit.card()
	card.name = "Venue"
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	card.add_child(col)
	col.add_child(UiKit.label(UiKit.t("The basement under the fish market"), 22, UiKit.TEXT))
	col.add_child(UiKit.label(UiKit.t("A cage under work lamps, warm-up ropes, wet concrete. Down the stairs behind the ice sellers."), 17, UiKit.MUTED))
	_body.add_child(card)
	_body.add_child(UiKit.section(UiKit.t("Bracket")))
	var pick := UiKit.choice(["8", "16"], [UiKit.t("8 fighters"), UiKit.t("16 fighters")], str(bracket_size), func(v: String) -> void: bracket_size = int(v))
	pick.name = "Size"
	_body.add_child(pick)
	_body.add_child(UiKit.section(UiKit.t("House rules")))
	for line in rules_lines():
		_body.add_child(UiKit.label("· " + line, 17, UiKit.TEXT))
	var go := UiKit.button(UiKit.t("Go down the stairs"), 24, start)
	go.name = "Start"
	go.custom_minimum_size = Vector2(0, 72)
	_body.add_child(go)


static func rules_lines() -> Array[String]:
	return [
		UiKit.t("Everyone in the venue is in the bracket, seeded by rating. There are no seats: between bouts you spar in the warm-up ropes."),
		UiKit.t("A bout is up to 2 rounds of 60 seconds. A knockout ends it; otherwise the judges count clean hits and throws."),
		UiKit.t("Only fights in the cage and with your sparring partner count. Hit anyone else and you're thrown out."),
		UiKit.t("No betting of any kind. The purse comes from the organiser."),
		UiKit.t("Fight clubs are illegal: every bout raises your Heat."),
		UiKit.t("Knockouts, never injuries: nobody dies in a fight club."),
	]


func start() -> void:
	FightClubScene.size_next = bracket_size
	start_scene.call()
