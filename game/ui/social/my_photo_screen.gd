class_name MyPhotoScreen
extends Control
## Your real photo for Reveal Level 3 (TRU-007, D-1198). A moderator checks it before anyone sees it, and only
## people you both chose Level 3 with can see it. Delete it any time. Emits `closed`.

signal closed

const REASONS := {
	"not_you": "It didn't look like you.",
	"face_not_clear": "We couldn't see your face clearly.",
	"nudity_or_sexual": "Photos must be fully dressed and not sexual.",
	"other_people": "Only you in the photo, please.",
	"text_or_contact_details": "No text, numbers or contact details in the photo.",
}

var api = SocialApi.new()
var status: Dictionary = {}
var _body: VBoxContainer
var _message: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var p := UiKit.page("Your photo")
	add_child(p.root)
	(p.back as Button).pressed.connect(func() -> void: closed.emit())
	_message = UiKit.label("Loading…", 19, UiKit.MUTED)
	p.body.add_child(_message)
	_body = VBoxContainer.new()
	_body.add_theme_constant_override("separation", 12)
	p.body.add_child(_body)
	await reload()


func reload() -> void:
	var r: Dictionary = await api.photo_status()
	if not is_inside_tree():
		return
	if not r.ok:
		UiKit.set_message(_message, r.error, UiKit.BAD)
		return
	status = r.data
	UiKit.set_message(_message, "")
	_render()


static func headline(st: Dictionary) -> String:
	if not bool(st.get("available", false)):
		return "Photos open later. Until then, nobody can share one."
	if not bool(st.get("verified", false)):
		return "Photos need a selfie check first."
	match str(st.get("state", "none")):
		"pending": return "Your photo is waiting for a check."
		"approved": return "Your photo is ready. Only people at Level 3 with you can see it."
		"rejected": return "That photo wasn't approved."
	return "Add one photo of you, for people you both choose Level 3 with."


func _add_text(text: String, size: int, color: Color) -> void:
	var l := UiKit.label(text, size, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.add_child(l)


func _render() -> void:
	for c in _body.get_children():
		c.queue_free()
	_add_text(headline(status), 22, UiKit.TEXT)
	if not bool(status.get("available", false)) or not bool(status.get("verified", false)):
		return
	if str(status.get("state", "")) == "rejected":
		_add_text(str(REASONS.get(str(status.get("reason", "")), "Try a different photo.")), 18, UiKit.WARN)
	_add_text("Just you, face clearly visible, fully dressed. No text or numbers. A moderator checks it first.", 17, UiKit.MUTED)
	_body.add_child(UiKit.button("Choose a photo", 21, func() -> void:
		if not VerifyScreen.open_picker(UiKit.t("Your photo"), func(img: Image) -> void: await use_photo(img)):
			UiKit.set_message(_message, "This device can't open photos from here.", UiKit.BAD)))
	if bool(status.get("has_approved", false)) or str(status.get("state", "")) == "pending":
		_body.add_child(UiKit.button("Delete my photo", 19, func() -> void: await delete_photo()))


func use_photo(img: Image) -> void:
	var b64 := VerifyScreen.encode_selfie(img)
	if b64 == "":
		UiKit.set_message(_message, "That photo didn't work. Try another.", UiKit.BAD)
		return
	var r: Dictionary = await api.photo_upload(b64)
	if not r.ok:
		UiKit.set_message(_message, r.error, UiKit.BAD)
		return
	UiKit.set_message(_message, "Sent for a check.", UiKit.OK)
	await reload()


func delete_photo() -> void:
	var r: Dictionary = await api.photo_delete()
	if not r.ok:
		UiKit.set_message(_message, r.error, UiKit.BAD)
		return
	UiKit.set_message(_message, "Deleted.", UiKit.OK)
	await reload()
