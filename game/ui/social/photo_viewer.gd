class_name PhotoViewer
extends Control
## Their real photo at Reveal Level 3 (TRU-007, D-1198). The server checks the level on every view (both
## selfie-verified, connected, not blocked, photo approved by a moderator). Screenshots are blocked while it's open
## (AC3); without the screenshot block the photo isn't shown. Nothing is saved on the phone. Emits `closed`.

signal closed

var api = SocialApi.new()
var other_id := ""
var other_name := ""
var secured := false
var _pic: TextureRect
var _message: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var p := UiKit.page(UiKit.t("%s's photo") % other_name)
	add_child(p.root)
	(p.back as Button).pressed.connect(func() -> void: closed.emit())
	_message = UiKit.label("Loading…", 19, UiKit.MUTED)
	_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	p.body.add_child(_message)
	_pic = TextureRect.new()
	_pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_pic.custom_minimum_size = Vector2(0, 560)
	p.body.add_child(_pic)
	var note := UiKit.label("Shared only with you, because you both chose Level 3. Either of you can step back any time.", 16, UiKit.MUTED)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	p.body.add_child(note)
	await load_photo()


func load_photo() -> void:
	secured = await SecureScreen.set_secure(true)
	if not is_inside_tree():
		if secured:
			SecureScreen.set_secure(false)
		return
	if not secured:
		UiKit.set_message(_message, "Photos open with an app update that blocks screenshots.", UiKit.WARN)
		return
	var r: Dictionary = await api.photo_view(other_id)
	if not is_inside_tree():
		return
	if not r.ok:
		UiKit.set_message(_message, r.error, UiKit.BAD)
		return
	_pic.texture = ModToolsScreen.selfie_texture(str(r.data.get("image", "")))
	UiKit.set_message(_message, "")


func _exit_tree() -> void:
	if secured:
		SecureScreen.set_secure(false)
		secured = false
