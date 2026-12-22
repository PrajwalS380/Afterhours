class_name LoadingScreen
extends CanvasLayer
## D-1319: the screen between the menu and a match. The scene loads on a background thread while this shows the
## night city, the mode's name and place, a tip and a progress bar; then the scene switches and this fades out.
## Before, the menu froze on its last frame for several seconds on a phone while the map loaded.
##   LoadingScreen.go(get_tree(), "res://game/modes/last_call/last_call.tscn", "LAST CALL", "Harbour · 1:00–4:00 AM")

## [icons, a few words]: D-1616, seen in the second or two there is.
const TIPS := [
	[["crouch", "ads"], "Low = steady aim"],
	[["shield", "medkit"], "Heal behind cover"],
	[["ping", "chat"], "Ping your partner"],
	[["clock", "boat"], "Few seats. Be early"],
	[["shield", "help"], "Cover first, then revive"],
	[["reload", "swap"], "Empty? Swap gun"],
	[["car", "eye"], "Cars are loud"],
	[["door", "eye"], "Open doors tell on you"],
]
## Which of the game's own pictures (ModeStrip) stands behind the bar, by scene.
const PICTURES := {"last_call.tscn": "last_call", "territory": "territory", "last_train": "last_train", "bot_practice": "practice",
	"training_range": "training", "job": "job", "heist": "job", "case_file": "case_files", "contract": "contracts",
	"night_shift": "night_shift", "clue_hunt": "clue_hunt", "hub": "night_market"}

var path := ""
var title := ""
var subtitle := ""
var tip: Array = []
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


## The picture for a scene; the title decides when two modes share one scene (Clue Hunt runs on the LAST CALL map).
static func picture_id(scene_path: String, mode_title := "") -> String:
	if mode_title == UiKit.t("CLUE HUNT"):
		return "clue_hunt"
	for k: String in PICTURES:
		if scene_path.get_file().contains(k) or scene_path.contains("/%s/" % k):
			return PICTURES[k]
	return ""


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
	var pic := ModeStrip.picture(picture_id(path, title))
	if pic:
		city.visible = false
		var shot := TextureRect.new()
		shot.name = "Picture"
		shot.texture = pic
		shot.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		shot.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		shot.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		bg.add_child(shot)
		if not Settings.reduced_motion():          # a slow push in, like a film's first shot
			shot.resized.connect(func() -> void: shot.pivot_offset = shot.size * Vector2(0.5, 0.45))
			shot.create_tween().tween_property(shot, "scale", Vector2(1.07, 1.07), 9.0)
		var fade := TextureRect.new()
		var g := GradientTexture2D.new()
		g.gradient = Gradient.new()
		g.gradient.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
		g.gradient.colors = PackedColorArray([Color(0, 0, 0, 0.25), Color(0, 0, 0, 0.0), Color(0.02, 0.0, 0.03, 0.92)])
		g.fill_to = Vector2(0, 1)
		g.width = 4
		fade.texture = g
		fade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		bg.add_child(fade)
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
	var story: Array = Cue.STORIES.get(picture_id(path, title), [])
	if not story.is_empty():                       # what you'll do, in three pictures
		var row := Control.new()
		row.name = "Story"
		row.custom_minimum_size = Vector2(0, 70)
		row.draw.connect(func() -> void:
			for i in story.size():
				var c := Vector2(32 + i * 104, 34)
				row.draw_circle(c, 31, Color(0.03, 0.03, 0.05, 0.7))
				row.draw_arc(c, 31, 0, TAU, 48, Color(1.0, 0.82, 0.42), 2.5, true)
				HudIcons.draw(row, story[i], c, 18.0, Color(1, 0.97, 0.9), 2.8)
				if i > 0:
					var m := c - Vector2(52, 0)
					row.draw_polyline(PackedVector2Array([m + Vector2(-5, -8), m + Vector2(4, 0), m + Vector2(-5, 8)]), Color(1.0, 0.82, 0.42), 3.0, true))
		col.add_child(row)
	col.add_child(UiKit.glow_label(title if title != "" else "AFTERHOURS", 64))
	var tip_row := HBoxContainer.new()
	tip_row.add_theme_constant_override("separation", 10)
	if not tip.is_empty():
		var pair := Control.new()
		pair.custom_minimum_size = Vector2(108, 46)
		pair.draw.connect(func() -> void:
			for i in 2:
				HudIcons.draw(pair, tip[0][i], Vector2(24 + i * 58, 23), 19.0, Color(1.0, 0.86, 0.55), 2.6))
		tip_row.add_child(pair)
		var words := UiKit.label(UiKit.t(tip[1]), 21, UiKit.TEXT)
		words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		tip_row.add_child(words)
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
