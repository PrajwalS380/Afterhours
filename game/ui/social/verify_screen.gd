class_name VerifyScreen
extends Control
## "Verify to use Dates" (SAF-008, PRO-004, D-1197). Dates, photo reveal and the meet checklist need a real adult.
## The server decides how (server/src/verify.ts): a provider later, or a moderator's manual check of a selfie with a
## random gesture. Both are switched off until the owner says yes, so today this screen just says "opens later".
## The selfie is deleted once it is checked, and always within 24 hours. Emits `closed`.

signal closed

const MAX_SIDE := 720                ## the longest side of the photo we send (enough to see a face and a hand)
const MAX_B64 := 400000              ## the server's limit
const REASONS := {
	"face_not_clear": "We couldn't see your face clearly.",
	"gesture_missing": "We couldn't see the gesture we asked for.",
	"looks_under_18": "We couldn't confirm you're 18 or older.",
	"not_a_live_photo": "It looked like a photo of a photo or a screen.",
	"someone_else": "It didn't look like the person on this account.",
	"provider_under_18": "We couldn't confirm you're 18 or older.",
	"provider_unknown": "The check couldn't decide.",
}

var api = SocialApi.new()
var status: Dictionary = {}
var gesture := ""
var _body: VBoxContainer
var _message: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var p := UiKit.page("Verify to use Dates")
	add_child(p.root)
	(p.back as Button).pressed.connect(func() -> void: closed.emit())
	_message = UiKit.label("Loading…", 19, UiKit.MUTED)
	p.body.add_child(_message)
	_body = VBoxContainer.new()
	_body.add_theme_constant_override("separation", 12)
	p.body.add_child(_body)
	await reload()


func reload() -> void:
	var r: Dictionary = await api.verify_status()
	if not is_inside_tree():
		return
	if not r.ok:
		UiKit.set_message(_message, r.error, UiKit.BAD)
		return
	status = r.data
	gesture = str(status.get("gesture", ""))
	UiKit.set_message(_message, "")
	_render()


static func reason_text(code: String) -> String:
	return str(REASONS.get(code, "The check didn't pass."))


## The main line for each state.
static func headline(st: Dictionary) -> String:
	if str(st.get("state", "")) == "passed":
		return "You're verified. Dates are open to you."
	if not bool(st.get("available", false)):
		return "Selfie checks open later. Until then, Dates stay closed for everyone."
	match str(st.get("state", "none")):
		"pending": return "Your selfie is waiting for a check."
		"failed": return "That check didn't pass."
		"expired": return "Nobody checked it in time, so we deleted it. Please try again."
	return "A quick selfie shows you're a real adult."


func _render() -> void:
	for c in _body.get_children():
		c.queue_free()
	var state := str(status.get("state", "none"))
	var head := UiKit.label(headline(status), 22, UiKit.OK if state == "passed" else UiKit.TEXT)
	head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.add_child(head)
	if state == "passed":
		return
	_body.add_child(_privacy_card())
	if not bool(status.get("available", false)):
		return
	if state == "pending":
		_body.add_child(UiKit.label("A moderator looks at it, usually within a day. You'll get a notice.", 17, UiKit.MUTED))
		_body.add_child(UiKit.button("Withdraw and delete my photo", 19, func() -> void: await withdraw()))
		return
	if state == "failed":
		var why := UiKit.label(reason_text(str(status.get("reason", ""))), 18, UiKit.WARN)
		why.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_body.add_child(why)
	_body.add_child(UiKit.section("Tips"))
	for tip in status.get("retry_tips", []):
		var l := UiKit.label("• " + UiKit.t(str(tip)), 17, UiKit.MUTED)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_body.add_child(l)
	if str(status.get("method", "")) != "manual":
		return   # a provider's flow opens from its own app screen once one is chosen
	var tries := int(status.get("tries_left", 0))
	if tries <= 0:
		_body.add_child(UiKit.label("You've tried 3 times today. Try again tomorrow.", 18, UiKit.WARN))
		return
	if gesture == "":
		_body.add_child(UiKit.button("Start", 22, func() -> void: await start()))
		return
	_body.add_child(_gesture_card())
	_body.add_child(UiKit.button("Take the selfie", 22, func() -> void: pick_photo()))


func _privacy_card() -> Control:
	var card := UiKit.card()
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	card.add_child(col)
	for line in ["Only a moderator sees your selfie. It's never shown to other players.",
			"It's deleted as soon as it's checked, and always within 24 hours.",
			"We keep only the result: verified or not."]:
		var l := UiKit.label(line, 16, UiKit.MUTED)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		col.add_child(l)
	return card


func _gesture_card() -> Control:
	var card := UiKit.card()
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	card.add_child(col)
	col.add_child(UiKit.label("In your selfie:", 18, UiKit.MUTED))
	var g := UiKit.label(gesture, 28, UiKit.CYAN)
	g.name = "Gesture"
	g.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(g)
	col.add_child(UiKit.label("Take it within 10 minutes. Your whole face and the gesture must show.", 16, UiKit.MUTED))
	return card


## A JPEG small enough for the server, as base64. Empty if the image is unusable.
static func encode_selfie(img: Image) -> String:
	if img == null or img.is_empty():
		return ""
	var im := img.duplicate() as Image
	if im.is_compressed():
		im.decompress()
	im.convert(Image.FORMAT_RGB8)
	var side := maxi(im.get_width(), im.get_height())
	if side > MAX_SIDE:
		var k := float(MAX_SIDE) / side
		im.resize(maxi(1, roundi(im.get_width() * k)), maxi(1, roundi(im.get_height() * k)), Image.INTERPOLATE_LANCZOS)
	for q: float in [0.82, 0.7, 0.55, 0.4]:
		var out := Marshalls.raw_to_base64(im.save_jpg_to_buffer(q))
		if out.length() <= MAX_B64:
			return out
	return ""


# ---------------------------------------------------------------- actions (also called by tests)

func start() -> void:
	var r: Dictionary = await api.verify_start()
	if not r.ok:
		UiKit.set_message(_message, r.error, UiKit.BAD)
		return
	gesture = str(r.data.get("gesture", ""))
	_render()


## Opens the phone's photo picker (the camera is one of its choices on Android).
func pick_photo() -> void:
	if not open_picker(UiKit.t("Your selfie"), func(img: Image) -> void: await use_photo(img)):
		UiKit.set_message(_message, "This device can't open the camera from here.", UiKit.BAD)


## The phone's own photo picker; `on_image` gets the chosen Image. False when the device has none.
static func open_picker(title: String, on_image: Callable) -> bool:
	if not DisplayServer.has_feature(DisplayServer.FEATURE_NATIVE_DIALOG_FILE):
		return false
	DisplayServer.file_dialog_show(title, "", "", false, DisplayServer.FILE_DIALOG_MODE_OPEN_FILE,
		PackedStringArray(["*.jpg, *.jpeg, *.png;Photos"]),
		func(ok: bool, paths: PackedStringArray, _filter: int) -> void:
			if ok and not paths.is_empty():
				on_image.call(Image.load_from_file(paths[0])))
	return true


func use_photo(img: Image) -> void:
	var b64 := encode_selfie(img)
	if b64 == "":
		UiKit.set_message(_message, "That photo didn't work. Take it again.", UiKit.BAD)
		return
	var r: Dictionary = await api.verify_submit(b64)
	if not r.ok:
		UiKit.set_message(_message, r.error, UiKit.BAD)
		return
	UiKit.set_message(_message, "Sent. We'll tell you when it's checked.", UiKit.OK)
	await reload()


func withdraw() -> void:
	var r: Dictionary = await api.verify_withdraw()
	if not r.ok:
		UiKit.set_message(_message, r.error, UiKit.BAD)
		return
	UiKit.set_message(_message, "Withdrawn. Your photo is deleted.", UiKit.OK)
	await reload()
