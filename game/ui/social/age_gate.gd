class_name AgeGate
extends Control
## 18+ gate (ACC-004). Date of birth with three pickers (day, month, year), confirmed by the server.
## The date can't be changed afterwards; under 18 → blocked with a clear message (and a waiting time on the
## server, so another date can't be tried straight away). Emits `passed`, or `blocked(until_ms)`.

signal passed
signal blocked(until_ms: int)

const MONTHS := ["January", "February", "March", "April", "May", "June", "July", "August", "September",
	"October", "November", "December"]

var api = SocialApi.new()
var _day: OptionButton
var _month: OptionButton
var _year: OptionButton
var _message: Label
var _go: Button


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var p := UiKit.page("Your age")
	add_child(p.root)
	(p.back as Button).visible = false
	var body: VBoxContainer = p.body
	body.add_child(UiKit.label("AFTERHOURS is for adults (18+). Enter your date of birth.", 22, UiKit.TEXT))
	body.add_child(UiKit.label("It can't be changed later and other players never see it.", 18, UiKit.MUTED))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	body.add_child(row)
	_day = _picker(row, range(1, 32).map(func(d: int) -> String: return str(d)), "Day")
	_month = _picker(row, MONTHS, "Month")
	var this_year := int(Time.get_date_dict_from_system().year)
	_year = _picker(row, range(this_year - 13, this_year - 101, -1).map(func(y: int) -> String: return str(y)), "Year")
	_message = UiKit.label("", 19, UiKit.MUTED)
	body.add_child(_message)
	_go = UiKit.button("Continue", 24, submit)
	body.add_child(_go)


func _picker(row: HBoxContainer, items: Array, title: String) -> OptionButton:
	var o := OptionButton.new()
	o.add_item(title)
	o.set_item_disabled(0, true)
	for it in items:
		o.add_item(str(it))
	o.selected = 0
	o.custom_minimum_size = Vector2(0, 72)
	o.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	o.add_theme_font_size_override("font_size", 24)
	row.add_child(o)
	return o


## "YYYY-MM-DD" from the pickers, or "" if something isn't picked yet.
func chosen_date() -> String:
	if _day.selected <= 0 or _month.selected <= 0 or _year.selected <= 0:
		return ""
	return "%s-%02d-%02d" % [_year.get_item_text(_year.selected), _month.selected, _day.selected]


func submit() -> void:
	var dob := chosen_date()
	if dob == "":
		UiKit.set_message(_message, "Pick your day, month and year of birth.", UiKit.WARN)
		return
	_go.disabled = true
	var r: Dictionary = await api.age_confirm(dob)
	_go.disabled = false
	if not r.ok:
		UiKit.set_message(_message, r.error, UiKit.BAD)
	elif r.data.get("adult", false):
		passed.emit()
	else:
		blocked.emit(int(r.data.get("blocked_until", 0)))


## Tests: pick a date by index (day 1–31, month 1–12, year as text).
func pick(day: int, month: int, year: String) -> void:
	_day.selected = day
	_month.selected = month
	for i in _year.item_count:
		if _year.get_item_text(i) == year:
			_year.selected = i
