class_name LoadingScreen
extends CanvasLayer
## D-1319: the screen between the menu and a match. The scene loads on a background thread while this shows the
## night city, the mode's name and place, a tip and a progress bar; then the scene switches and this fades out.
## Before, the menu froze on its last frame for several seconds on a phone while the map loaded.
##   LoadingScreen.go(get_tree(), "res://game/modes/last_call/last_call.tscn", "LAST CALL", "Harbour · 1:00–4:00 AM")

const TIPS := [
	"Crouch or lie down to tighten your spread: the crosshair shows it.",
	"Rain hides footsteps. So do generators. Listen anyway.",
	"Heal behind cover: a medkit takes a few seconds and you can't shoot.",
	"Pings show on your partner's compass. Use them instead of shouting.",
	"Extraction seats are limited. Get there before the power cuts close the road.",
	"A knocked partner can crawl. Pull them behind a wall before you revive.",
	"Swap to your sidearm when the mag runs dry: it's faster than reloading.",
	"Cars are loud. Park a street away and walk in.",
	"Doors you open stay open. That tells people where you went.",
]

var path := ""
var title := ""
var subtitle := ""
var tip := ""
var _progress := 0.0
var _shown := 0.0
var _switched := false
var _fade := 0.0
var _root: Control
var _bar: Control
var _pct: Label


static func go(tree: SceneTree, scene_path: String, mode_title := "", place := "") -> LoadingScreen:
	var l := LoadingScreen.new()
	l.path = scene_path
	l.title = mode_title
	l.subtitle = place
	l.tip = TIPS[randi() % TIPS.size()]
	tree.root.add_child.call_deferred(l)   # safe even while the caller is still being set up
	return l


func _ready() -> void:
	layer = 120
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP   # nothing behind can be tapped while loading
	add_child(_root)
	var bg := ColorRect.new()
	bg.color = UiKit.BG
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.add_child(bg)
	var city := PageBackdrop.new()
	city.shade_left = 0.8
	city.seed_value = hash(path) & 0xffff
	bg.add_child(city)
	var outer := MarginContainer.new()
	outer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	UiKit.apply_page_margins(outer)
	_root.add_child(outer)
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_END
	col.add_theme_constant_override("separation", 6)
	outer.add_child(col)
	if subtitle != "":
		col.add_child(UiKit.label(subtitle.to_upper(), 17, UiKit.NEON))
	col.add_child(UiKit.glow_label(title if title != "" else "AFTERHOURS", 64))
	var tip_row := HBoxContainer.new()
	tip_row.add_theme_constant_override("separation", 10)
	var tag := UiKit.label("TIP", 16, UiKit.CYAN)
	tag.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	tag.autowrap_mode = TextServer.AUTOWRAP_OFF
	tip_row.add_child(tag)
	tip_row.add_child(UiKit.label(tip, 19, UiKit.TEXT))
	col.add_child(tip_row)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 14)
	col.add_child(gap)
	var bar_row := HBoxContainer.new()
	bar_row.add_theme_constant_override("separation", 12)
	col.add_child(bar_row)
	_bar = Control.new()
	_bar.custom_minimum_size = Vector2(0, 6)
	_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_bar.draw.connect(_draw_bar)
	bar_row.add_child(_bar)
	_pct = UiKit.label("0%", 16, UiKit.MUTED)
	_pct.size_flags_horizontal = Control.SIZE_SHRINK_END
	_pct.custom_minimum_size = Vector2(56, 0)
	_pct.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	bar_row.add_child(_pct)
	if ResourceLoader.load_threaded_request(path) != OK:
		_switch(null)


func _draw_bar() -> void:
	var r := Rect2(Vector2.ZERO, _bar.size)
	_bar.draw_rect(r, Color(1, 1, 1, 0.1))
	_bar.draw_rect(Rect2(r.position, Vector2(r.size.x * _shown, r.size.y)), UiKit.NEON)
	_bar.draw_rect(Rect2(Vector2(r.size.x * _shown - 2.0, -2.0), Vector2(4, r.size.y + 4.0)), Color.WHITE)


func _process(delta: float) -> void:
	if _switched:
		_fade += delta / 0.35
		_root.modulate.a = 1.0 - clampf(_fade, 0.0, 1.0)
		if _fade >= 1.0:
			queue_free()
		return
	var p := []
	var status := ResourceLoader.load_threaded_get_status(path, p)
	if not p.is_empty():
		_progress = maxf(_progress, float(p[0]))
	_shown = move_toward(_shown, _progress, delta * 1.5)   # the bar glides instead of jumping
	_pct.text = "%d%%" % roundi(_shown * 100.0)
	_bar.queue_redraw()
	if status == ResourceLoader.THREAD_LOAD_LOADED and _shown >= 0.999:
		_switch(ResourceLoader.load_threaded_get(path) as PackedScene)
	elif status == ResourceLoader.THREAD_LOAD_FAILED or status == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
		_switch(null)


func _switch(scene: PackedScene) -> void:
	_switched = true
	if scene:
		get_tree().change_scene_to_packed.call_deferred(scene)
	else:   # the thread could not load it: fall back to the plain way
		get_tree().change_scene_to_file.call_deferred(path)
