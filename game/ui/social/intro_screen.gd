class_name IntroScreen
extends Control
## First launch only (ACC-007 step 1): what AFTERHOURS is, before sign-in and the age check. Emits `done`.

signal done


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var p := UiKit.page("Welcome to AFTERHOURS")
	add_child(p.root)
	(p.back as Button).visible = false
	var body: VBoxContainer = p.body
	body.add_child(UiKit.label("A night city for adults (18+).", 26, UiKit.NEON))
	body.add_child(UiKit.label("Team up in LAST CALL: grab Cash, survive the blackouts and get out before 4:00 AM.", 21, UiKit.TEXT))
	body.add_child(UiKit.label("Meet people you actually played with. You choose who can find you, and you can block or report anyone.", 21, UiKit.TEXT))
	body.add_child(UiKit.label("Nothing that gives an advantage is ever sold.", 21, UiKit.TEXT))
	body.add_child(UiKit.button("Continue", 24, finish))
	# ACC-002: a player on a new phone signs back in to their account (only when Google sign-in is switched on).
	if GoogleSignIn.available():
		var g := UiKit.button("I already play: sign in with Google", 20, func() -> void: await google())
		g.name = "Google"
		body.add_child(g)
		_message = UiKit.label("", 18, UiKit.MUTED)
		body.add_child(_message)


var _message: Label


func google() -> void:
	var r: Dictionary = await GoogleSignIn.sign_in()
	if not is_inside_tree():
		return
	if r.ok:
		finish()
	else:
		UiKit.set_message(_message, str(r.error), UiKit.BAD)


func finish() -> void:
	Settings.set_value("profile", "intro_seen", true)
	done.emit()
