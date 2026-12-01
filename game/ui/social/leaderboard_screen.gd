class_name LeaderboardScreen
extends Control
## Season leaderboard (Agent B's B-31): the top 100 by rank points and your own position. Rank points come only
## from matches. You can hide yourself in My profile → Privacy. Emits `closed`.

signal closed

var api = SocialApi.new()
var data := {}
var _body: VBoxContainer
var _message: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var p := UiKit.page("Leaderboard")
	add_child(p.root)
	(p.back as Button).pressed.connect(func() -> void: closed.emit())
	_message = UiKit.label("Loading…", 19, UiKit.MUTED)
	p.body.add_child(_message)
	_body = VBoxContainer.new()
	_body.add_theme_constant_override("separation", 6)
	p.body.add_child(_body)
	await reload()


func reload() -> void:
	var r: Dictionary = await api.leaderboard_get()
	if not is_inside_tree():
		return
	if not r.ok:
		UiKit.set_message(_message, r.error, UiKit.BAD)
		return
	data = r.data
	UiKit.set_message(_message, "Season: %s" % season_name(str(data.get("season", ""))), UiKit.MUTED)
	_render()


static func season_name(id: String) -> String:
	return "before the first season" if id == "preseason" else id.replace("_", " ").capitalize()


## "#3  nova  ·  Gold  ·  812 RP"
static func row_text(r: Dictionary) -> String:
	return "#%d   %s   ·   %s   ·   %d RP" % [int(r.get("position", 0)), str(r.get("username", "?")), str(r.get("tier", "")), int(r.get("rp", 0))]


func _render() -> void:
	for c in _body.get_children():
		c.queue_free()
	var me: Variant = data.get("me")
	if typeof(me) == TYPE_DICTIONARY:
		_body.add_child(UiKit.label("You: #%d · %s · %d RP" % [int(me.get("position", 0)), str(me.get("tier", "")), int(me.get("rp", 0))], 22, UiKit.NEON))
	else:
		_body.add_child(UiKit.label("You're not on the board yet (play a match, or check Privacy).", 18, UiKit.MUTED))
	var top: Array = data.get("top", [])
	if top.is_empty():
		_body.add_child(UiKit.label("Nobody has played this season yet.", 18, UiKit.MUTED))
	for r in top:
		_body.add_child(UiKit.label(row_text(r), 19, UiKit.TEXT))
