class_name PassScreen
extends Control
## Night Pass (Agent B's B-32): a free season track of looks, earned with match XP and challenges. No paid track,
## no random rewards. Emits `closed`.

signal closed

var api = SocialApi.new()
var data := {}
var _body: VBoxContainer
var _message: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var p := UiKit.page("Night Pass")
	add_child(p.root)
	(p.back as Button).pressed.connect(func() -> void: closed.emit())
	_message = UiKit.label("Loading…", 19, UiKit.MUTED)
	p.body.add_child(_message)
	_body = VBoxContainer.new()
	_body.add_theme_constant_override("separation", 8)
	p.body.add_child(_body)
	await reload()


func reload() -> void:
	var r: Dictionary = await api.pass_get()
	if not is_inside_tree():
		return
	if not r.ok:
		UiKit.set_message(_message, r.error, UiKit.BAD)
		return
	data = r.data
	UiKit.set_message(_message, "%d pass points this season. Earn them by playing and finishing challenges. Free for everyone." % int(data.get("points", 0)), UiKit.MUTED)
	_render()


## "Level 3 · 1,500 points · hair braid silver"
static func level_text(l: Dictionary) -> String:
	return "Level %d · %d points · %s" % [int(l.get("level", 0)), int(l.get("at", 0)), str(l.get("item", "")).replace("_", " ")]


func _render() -> void:
	for c in _body.get_children():
		c.queue_free()
	for l in data.get("levels", []):
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		var lab := UiKit.label(level_text(l), 19, UiKit.OK if l.get("claimed", false) else UiKit.TEXT if l.get("unlocked", false) else UiKit.MUTED)
		lab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(lab)
		var lv := int(l.get("level", 0))
		if l.get("claimed", false):
			row.add_child(UiKit.label("Claimed", 18, UiKit.OK))
		elif l.get("unlocked", false):
			row.add_child(UiKit.button("Claim", 19, func() -> void: await claim(lv)))
		_body.add_child(row)


func claim(level: int) -> void:
	var r: Dictionary = await api.pass_claim(level)
	if not r.ok:
		UiKit.set_message(_message, r.error, UiKit.BAD)
		return
	await reload()
	UiKit.set_message(_message, "Yours now: " + str(r.data.get("item", "")).replace("_", " "), UiKit.OK)
