class_name AchievementsScreen
extends Control
## Achievements (PRG-004, Agent B's achievements_get): every milestone by category with progress, unlocked or not.
## Only verified match numbers count (the server decides); each unlock also gives a profile badge. Emits `closed`.

signal closed

## Server category ids → headings, in this order.
const CATEGORIES := [["combat", "Combat"], ["exploration", "Exploration"], ["teamwork", "Teamwork"],
	["single_player", "Single player"]]

var api = SocialApi.new()
var achievements: Array = []
var _list: VBoxContainer
var _message: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var p := UiKit.page("Achievements")
	add_child(p.root)
	(p.back as Button).pressed.connect(func() -> void: closed.emit())
	_message = UiKit.label("Loading…", 19, UiKit.MUTED)
	p.body.add_child(_message)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 8)
	p.body.add_child(_list)
	await reload()


func reload() -> void:
	var r: Dictionary = await api.achievements_get()
	if not is_inside_tree():
		return
	if not r.ok:
		UiKit.set_message(_message, r.error, UiKit.BAD)
		return
	achievements = r.data.get("achievements", [])
	_render()


## "4 of 13 unlocked"
static func summary(list: Array) -> String:
	return UiKit.t("%d of %d unlocked") % [list.filter(func(a: Dictionary) -> bool: return a.get("unlocked", false)).size(), list.size()]


## "37 / 100" while locked, "Unlocked 3 Dec 2026" once done.
static func progress_text(a: Dictionary) -> String:
	if a.get("unlocked", false):
		var at := int(a.get("at", 0))
		return UiKit.t("Unlocked") if at <= 0 else UiKit.t("Unlocked %s") % Time.get_date_string_from_unix_time(at / 1000)
	var target := maxi(1, int(a.get("target", 1)))
	return "%d / %d" % [mini(int(a.get("progress", 0)), target), target]


func _render() -> void:
	for c in _list.get_children():
		c.queue_free()
	UiKit.set_message(_message, summary(achievements) if not achievements.is_empty() else "No achievements yet.", UiKit.MUTED)
	for cat in CATEGORIES:
		var mine := achievements.filter(func(a: Dictionary) -> bool: return str(a.get("category", "")) == cat[0])
		if mine.is_empty():
			continue
		_list.add_child(UiKit.section(cat[1]))
		for a in mine:
			_list.add_child(_row(a))


func _row(a: Dictionary) -> Control:
	var card := UiKit.card()
	var col := VBoxContainer.new()
	card.add_child(col)
	var done: bool = a.get("unlocked", false)
	col.add_child(UiKit.label(tr(str(a.get("title", "?"))), 21, UiKit.OK if done else UiKit.TEXT))
	if not done:
		var bar := ProgressBar.new()
		bar.max_value = maxi(1, int(a.get("target", 1)))
		bar.value = mini(int(a.get("progress", 0)), int(bar.max_value))
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(0, 10)
		col.add_child(bar)
	col.add_child(UiKit.label(progress_text(a), 17, UiKit.OK if done else UiKit.MUTED))
	return card
