class_name Cue
extends Control
## "What now" in pictures (UX-009, D-1615): up to three big icons with arrows between them, popping in near the top of the
## screen for a few seconds, instead of a sentence: car → run, hide → box. The words are still there for screen readers
## and for whoever turned on Settings → "Words under icons".

const DISC := 74.0
const GAP := 40.0
const TOP := 0.13                        ## share of the screen height
## What each mode is about, in three pictures (D-1617): shown as a match opens, the first few times, and on the loading screen.
const STORIES := {
	"last_call": ["bag", "dark", "boat"],
	"clue_hunt": ["search", "paper", "boat"],
	"case_files": ["search", "paper", "eye"],
	"job": ["door", "bag", "boat"],
	"heist": ["hide", "bag", "car"],
	"scout": ["eye", "camera", "back"],
	"last_train": ["box", "shield", "door"],
	"territory": ["map", "shield", "clock"],
	"siege": ["door", "enemy", "clock"],
	"last_run": ["car", "bag", "clock"],
	"police": ["car", "enemy", "ok"],
	"contracts": ["map", "ok", "trophy"],
	"practice": ["gun", "enemy", "ok"],
	"training": ["gun", "fire", "ok"],
}
const STORY_TIMES := 3                   ## after this many matches you know

var icons: Array = []
var word := ""
var tint := Color(1.0, 0.82, 0.42)
var left := 0.0
var top := TOP
var still := false
var show_word := false
var _age := 0.0


static func on(layer: Node) -> Cue:
	var c := Cue.new()
	c.name = "Cue"
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.still = Settings.reduced_motion()
	c.show_word = bool(Settings.get_value("accessibility", "words_under_icons"))
	layer.add_child(c)
	return c


func show_icons(list: Array, seconds: float, words := "", danger := false) -> void:
	if list != icons or left <= 0.0:
		_age = 0.0
	icons = list
	left = seconds
	word = words
	accessibility_name = words
	tint = Color(1.0, 0.5, 0.36) if danger else Color(1.0, 0.82, 0.42)
	queue_redraw()


## True while `id`'s story is still worth showing; counts this showing.
static func story_due(id: String) -> bool:
	if not STORIES.has(id):
		return false
	var seen: Dictionary = (Settings.get_value("profile", "stories_seen") as Dictionary).duplicate()
	var n := int(seen.get(id, 0))
	if n >= STORY_TIMES:
		return false
	seen[id] = n + 1
	Settings.set_value("profile", "stories_seen", seen)
	return true


func clear() -> void:
	left = 0.0
	icons = []
	queue_redraw()


func _process(dt: float) -> void:
	if left <= 0.0:
		return
	left -= dt
	_age += dt
	if left <= 0.0:
		icons = []
	queue_redraw()


## Where icon `i` of `n` sits.
static func spot(i: int, n: int, screen: Vector2, at_top := TOP) -> Vector2:
	return Vector2(screen.x * 0.5 + (i - (n - 1) * 0.5) * (DISC + GAP), screen.y * at_top + DISC * 0.5)


func _draw() -> void:
	var n := icons.size()
	var out := clampf(left / 0.35, 0.0, 1.0)
	for i in n:
		var u := 1.0 if still else clampf((_age - i * 0.22) / 0.28, 0.0, 1.0)      # one after another, like a tiny story
		if u <= 0.0:
			continue
		var pop := 1.0 if still else 1.0 + 0.22 * sin(u * PI)
		var a := u * out
		var c := spot(i, n, size, top)
		var r := DISC * 0.5 * pop
		draw_circle(c, r, Color(0.03, 0.03, 0.05, 0.72 * a))
		draw_arc(c, r, 0, TAU, 48, Color(tint, a), 3.0, true)
		HudIcons.draw(self, icons[i], c, r * 0.6, Color(1, 0.97, 0.9, a), 3.4)
		if i > 0:
			var m := c - Vector2((DISC + GAP) * 0.5, 0)
			draw_polyline(PackedVector2Array([m + Vector2(-6, -10), m + Vector2(5, 0), m + Vector2(-6, 10)]), Color(tint, a), 4.0, true)
	if show_word and n > 0 and word != "":
		var f := get_theme_default_font()
		var w := f.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x
		var at := Vector2((size.x - w) * 0.5, size.y * top + DISC + 32.0)
		draw_string_outline(f, at, word, HORIZONTAL_ALIGNMENT_LEFT, -1, 21, 7, Color(0, 0, 0, 0.9 * out))
		draw_string(f, at, word, HORIZONTAL_ALIGNMENT_LEFT, -1, 21, Color(1, 0.95, 0.85, out))
