class_name SafetyCenter
extends Control
## Safety center (SAF-015): how to block, mute and report; a checklist for meeting someone in real life; common scams
## with examples; and helplines (from the server's help_info, or the built-in list when offline). Emits `closed`.

signal closed

static func how_tos() -> Array:
	return [
		[UiKit.t("Block"), UiKit.t("Open their player card (tap their name) and tap Block. They can't see you, message you or be matched with you, and they're never told.")],
		[UiKit.t("Mute"), UiKit.t("Tap Mute on their card, in the Afterparty or in your party. You stop seeing their chat; they're not told.")],
		[UiKit.t("Report"), UiKit.t("Tap Report on their card, in chat or after a match, pick what happened and send. Our safety team reviews every report.")],
		[UiKit.t("I feel unsafe"), UiKit.t("In a chat or on a player card. Two taps end any date or call with them, block them and send an urgent report at once.")],
	]


static func meeting_checklist() -> Array:
	return [
		UiKit.t("Take your time. Meet only when you both want to, and never because someone pushes you."),
		UiKit.t("Meet in a busy public place, in the daytime if you can."),
		UiKit.t("Tell a friend where you're going, who you're meeting and when you'll be back."),
		UiKit.t("Use \"Check on me\" in Dates: we'll ask if you're okay at the time you pick. It stays on your phone."),
		UiKit.t("Get there and home on your own. Don't share your home address."),
		UiKit.t("Keep your phone charged and stay in control of your drinks."),
		UiKit.t("Leave whenever you feel uncomfortable. You don't owe anyone an explanation."),
	]


static func scams() -> Array:
	return [
		[UiKit.t("Money stories"), UiKit.t("\"My wallet was stolen, can you send ₹2,000 by UPI?\" — anyone asking for money, gifts, recharges or loans.")],
		[UiKit.t("Investment tips"), UiKit.t("\"I'll teach you crypto trading, start with a small deposit.\" — promises of easy profit.")],
		[UiKit.t("Selling coins or accounts"), UiKit.t("\"Pay me and I'll give you coins or a ranked account.\" — coins can't be traded, and this gets accounts banned.")],
		[UiKit.t("Moving off the app fast"), UiKit.t("\"Let's talk on WhatsApp instead.\" — early pressure to switch apps, share numbers or photos.")],
		[UiKit.t("Fake staff"), UiKit.t("\"I'm from AFTERHOURS support, tell me your code.\" — we never ask for codes, passwords or payment in chat.")],
	]


var api = SocialApi.new()
var help: Array = UnsafePanel.HELP_FALLBACK
var opened_links: Array = []
var _help_box: VBoxContainer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var p := UiKit.page("Safety center")
	add_child(p.root)
	(p.back as Button).pressed.connect(func() -> void: closed.emit())
	var body: VBoxContainer = p.body
	body.add_child(UiKit.section("Help, any time"))
	_help_box = VBoxContainer.new()
	_help_box.add_theme_constant_override("separation", 8)
	body.add_child(_help_box)
	_render_help()
	body.add_child(UiKit.section("Block, mute and report"))
	for h in how_tos():
		body.add_child(_card(h[0], h[1]))
	body.add_child(UiKit.section("Meeting someone in real life"))
	for line in meeting_checklist():
		body.add_child(_wrap("✓ " + line, 18, UiKit.TEXT))
	body.add_child(UiKit.section("Scams to watch for"))
	body.add_child(_wrap("Never send money to people you met in the game. If someone asks, report them.", 18, UiKit.WARN))
	for s in scams():
		body.add_child(_card(s[0], s[1]))
	await load_help()


func load_help() -> void:
	if not api.has_method("help_info"):
		return
	var r: Dictionary = await api.help_info()
	if not is_inside_tree():
		return
	if r.ok and typeof(r.data) == TYPE_DICTIONARY and not (r.data.get("help", []) as Array).is_empty():
		help = r.data.help
		_render_help()


func _render_help() -> void:
	for c in _help_box.get_children():
		c.queue_free()
	for h in help:
		if typeof(h) != TYPE_DICTIONARY:
			continue
		var number := str(h.get("number", ""))
		_help_box.add_child(UiKit.button(UiKit.t("Call %s · %s") % [number, str(h.get("name", ""))], 20, func() -> void: _open("tel:" + number)))
		var web := str(h.get("web", ""))
		if web.begins_with("https://"):
			_help_box.add_child(UiKit.button(UiKit.t("Open %s") % web.trim_prefix("https://"), 18, func() -> void: _open(web)))


func _card(title: String, text: String) -> Control:
	var card := UiKit.card()
	var col := VBoxContainer.new()
	card.add_child(col)
	col.add_child(UiKit.label(title, 21, UiKit.TEXT))
	col.add_child(_wrap(text, 17, UiKit.MUTED))
	return card


func _wrap(text: String, size: int, color: Color) -> Label:
	var l := UiKit.label(text, size, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


func _open(link: String) -> void:
	opened_links.append(link)
	if not OS.has_feature("editor") and DisplayServer.get_name() != "headless":
		OS.shell_open(link)
