class_name MemoryBookScreen
extends Control
## Memory Book (PRO-006, DATE-009 basics; Agent B's B-21): what you and a connection have done together. Only the
## two of you can see it. Removing the connection or blocking deletes it. Emits `closed`.

signal closed

var api = SocialApi.new()
var other_id := ""
var other_name := ""
var book := {}
var _body: VBoxContainer
var _message: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var p := UiKit.page("Memory Book" + ("" if other_name == "" else " · " + other_name))
	add_child(p.root)
	(p.back as Button).pressed.connect(func() -> void: closed.emit())
	_message = UiKit.label("Loading…", 19, UiKit.MUTED)
	p.body.add_child(_message)
	_body = VBoxContainer.new()
	_body.add_theme_constant_override("separation", 8)
	p.body.add_child(_body)
	await reload()


func reload() -> void:
	var r: Dictionary = await api.memory_book(other_id)
	if not is_inside_tree():
		return
	if not r.ok:
		UiKit.set_message(_message, r.error, UiKit.BAD)
		return
	book = r.data
	UiKit.set_message(_message, "Only the two of you can see this.", UiKit.MUTED)
	_render()


static func _day(ms: int) -> String:
	return Time.get_date_string_from_unix_time(ms / 1000) if ms > 0 else ""


## One entry in plain words, e.g. "Chemistry reached 50%".
static func entry_text(e: Dictionary) -> String:
	var d: Dictionary = e.get("data", {}) if typeof(e.get("data")) == TYPE_DICTIONARY else {}
	match str(e.get("type", "")):
		"connected":
			var n := int(d.get("matches", 0))
			return "You connected" + ("" if n == 0 else " after %d match%s together" % [n, "" if n == 1 else "es"])
		"date":
			return ("First date" if d.get("first", false) else "Date") + " on the " + DateSpots.label(str(d.get("spot", "rooftop"))).to_lower()
		"planning_to_meet":
			return UiKit.t("You both planned to meet")
		"challenge":
			return "%s: %d points together" % [str(DateChallengePanel.KINDS.get(str(d.get("kind", "")), "A challenge")), int(d.get("score", 0))]
		"photo":
			return "A photo on the " + DateSpots.label(str(d.get("spot", "rooftop"))).to_lower()
		"chemistry":
			return "Chemistry reached %d%%" % int(d.get("percent", 0))
		"matches_together":
			return "%d matches together" % int(d.get("count", 0))
		"extractions_together":
			var c := int(d.get("count", 0))
			return "First extraction together" if c == 1 else "%d extractions together" % c
		"wins_together":   # TRU-004
			var w := int(d.get("count", 0))
			return "First win together" if w == 1 else "%d wins together" % w
	return str(e.get("type", ""))


## TRU-004 duo badge in words: "duo_wins_5" → "5 Wins", "duo_chemistry_50" → "50% Chemistry".
static func duo_badge_text(id: String) -> String:
	var parts := id.trim_prefix("duo_").split("_", false)
	if parts.size() < 2:
		return id
	var n := parts[parts.size() - 1]
	var kind := "_".join(parts.slice(0, parts.size() - 1))
	match kind:
		"chemistry": return "%s%% Chemistry" % n
		"matches": return "%s Matches" % n
		"extractions": return "First Extraction" if n == "1" else "%s Extractions" % n
		"wins": return "First Win" if n == "1" else "%s Wins" % n
	return "%s %s" % [n, kind.capitalize()]


## "#2 of 6 · you got out, they didn't · 2 revives each"
static func match_text(m: Dictionary) -> String:
	var ex: Dictionary = m.get("extracted", {}) if typeof(m.get("extracted")) == TYPE_DICTIONARY else {}
	var out := "both got out" if ex.get("me", false) and ex.get("them", false) else \
		"you got out" if ex.get("me", false) else "they got out" if ex.get("them", false) else "neither got out"
	var line := "#%d of %d · %s" % [int(m.get("placement", 0)), int(m.get("teams", 6)), out]
	var h := highlight_text(str(m.get("highlight", "")))
	return line + ("  ·  " + h if h != "" else "")


## PRO-006: the server's highlight for a shared match, in words.
static func highlight_text(h: String) -> String:
	match h:
		"won": return "★ Won it together"
		"extracted_together": return "★ Got out together"
		"revived_each_other": return "★ Picked each other up"
		"extracted": return "One of you got out"
		"fought_together": return "Fought side by side"
	return ""


func _render() -> void:
	for c in _body.get_children():
		c.queue_free()
	var chem: Dictionary = book.get("chemistry", {}) if typeof(book.get("chemistry")) == TYPE_DICTIONARY else {}
	_body.add_child(UiKit.label(UiKit.t("Chemistry %d%% · %d matches · %d extractions together") % [int(chem.get("percent", 0)),
		int(chem.get("matches", 0)), int(chem.get("extractions", 0))], 22, UiKit.NEON))
	if int(book.get("since", 0)) > 0:
		_body.add_child(UiKit.label("Connected since " + _day(int(book.since)), 17, UiKit.MUTED))
	var duo: Array = book.get("badges", []) if typeof(book.get("badges")) == TYPE_ARRAY else []
	if not duo.is_empty():   # TRU-004 AC3/AC4: cosmetic, and only the two of you see this page
		_body.add_child(UiKit.section("Duo badges"))
		var row := HFlowContainer.new()
		row.add_theme_constant_override("h_separation", 8)
		row.add_theme_constant_override("v_separation", 8)
		for b in duo:
			row.add_child(UiKit.label("★ " + duo_badge_text(str(b)), 18, UiKit.CYAN))
		_body.add_child(row)
	_body.add_child(UiKit.section("Moments"))
	var entries: Array = book.get("entries", [])
	if entries.is_empty():
		_body.add_child(UiKit.label("Your story starts here. Play together to fill it.", 18, UiKit.MUTED))
	for e in entries:
		var line := UiKit.label("%s  ·  %s" % [_day(int(e.get("at", 0))), entry_text(e)], 18, UiKit.TEXT)
		if str(e.get("type", "")) != "photo" or not e.get("data") is Dictionary:
			_body.add_child(line)
			continue
		var row := HBoxContainer.new()   # DATE-008: photos are redrawn on this phone from their recipe
		row.add_theme_constant_override("separation", 12)
		row.add_child(line)
		var data: Dictionary = e.data
		row.add_child(UiKit.button("View", 17, func() -> void: show_photo(data)))
		_body.add_child(row)
	_body.add_child(UiKit.section("Matches together"))
	var matches: Array = book.get("matches", [])
	if matches.is_empty():
		_body.add_child(UiKit.label("No recent matches as teammates.", 18, UiKit.MUTED))
	for m in matches:
		_body.add_child(UiKit.label("%s  ·  %s" % [_day(int(m.get("at", 0))), match_text(m)], 18, UiKit.TEXT))


## Opens a saved date photo (DATE-008), drawn from where you both stood. Your look and theirs as they are now.
func show_photo(data: Dictionary) -> PhotoView:
	var v := PhotoView.new()
	v.shot = data
	var with: Dictionary = book.get("with", {}) if book.get("with") is Dictionary else {}
	v.looks = {other_id: str(with.get("avatar_id", ""))}
	for p in data.get("people", []):
		if p is Dictionary and str(p.get("id", "")) != other_id:
			v.looks[str(p.id)] = str(Settings.get_value("profile", "avatar"))
	v.closed.connect(func() -> void: v.queue_free())
	add_child(v)
	return v
