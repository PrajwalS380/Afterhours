class_name HomeRuler
extends Node
## Opens the home pages on phones of six sizes and measures what is drawn there (AD-2): words that are cut or lie on each
## other, anything under the notch, buttons too small for a finger. Used by tests/unit/test_kv_home_sizes.gd.

const FINGER := 48.0                     ## dp
const SMALLEST := 8.0                    ## dp, a capital-to-foot letter size under which nobody reads
## name → screen in pixels, dots per inch, and what the notch and the round corners take at the left, top, right, bottom
const PHONES := {
	"small old": [Vector2i(1280, 720), 320, [0, 0, 0, 0]],
	"narrow": [Vector2i(1920, 1080), 420, [0, 0, 0, 0]],
	"common": [Vector2i(1600, 720), 320, [72, 0, 0, 0]],
	"new": [Vector2i(2400, 1080), 420, [110, 0, 40, 0]],
	"wide new": [Vector2i(2520, 1080), 420, [128, 0, 128, 0]],
	"folding": [Vector2i(2176, 1812), 390, [0, 90, 0, 0]],
}


## The face of the home page that notes every word it writes.
class Ink extends KvHomeFace:
	var words: Array = []                ## [text, where it stands, px, room it had (or -1)]

	func _say(at: Vector2, s: String, tall: float, c: Color, how := HORIZONTAL_ALIGNMENT_LEFT, wide := -1.0, font: Font = null) -> float:
		if s != "" and c.a > 0.02:
			var f := font if font else _text
			var px := maxi(int(tall * size.y * (1.10 if f == _text else 1.24)), 8)
			var full := px
			if wide > 0.0:
				while px > 8 and f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > wide:
					px -= 1
			var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
			var x := at.x + (0.0 if wide <= 0.0 or how == HORIZONTAL_ALIGNMENT_LEFT else wide - w if how == HORIZONTAL_ALIGNMENT_RIGHT else (wide - w) * 0.5)
			var high := 0.62                     # Hindi has signs above and below its line
			var low := 0.02
			for i in s.length():
				if s.unicode_at(i) >= 0x900 and s.unicode_at(i) < 0x980:
					high = 0.80
					low = 0.16
			words.append([s, Rect2(x, at.y - px * high, w, px * (high + low)), px, wide, full])
		return super(at, s, tall, c, how, wide, font)

	func _draw() -> void:
		words = []
		super()


var home: KvFireside
var face: Ink
var phone := ""
var dp := 1.0                            ## canvas units of one dp
var safe := Rect2()
var found := {}                          ## what is wrong → where it was seen


func open() -> void:
	home = KvFireside.new()
	home.face.title.free()                   # it only gets its place in _ready, which this face never sees
	home.face.free()
	face = Ink.new()
	home.face = face
	add_child(home)
	face.set_anchors_preset(Control.PRESET_TOP_LEFT)


func as_phone(name_: String) -> void:
	phone = name_
	var p: Array = PHONES[name_]
	var px := Vector2(p[0])
	var k := maxf(1280.0 / px.x, 720.0 / px.y)      # the project's stretch: 1280 × 720 and more where there is more
	var top: float = p[2][1] * k             # the page starts below a camera at the top, as KvHomeFace.fit does
	face.position = Vector2(0, top)
	face.size = px * k - Vector2(0, top + p[2][3] * k)
	dp = p[1] / 160.0 * k
	SafeArea.override = {"left": p[2][0] * k, "top": p[2][1] * k, "right": p[2][2] * k, "bottom": p[2][3] * k}
	KvHomeFace.finger_dp = dp
	safe = Rect2(p[2][0] * k, 0, face.size.x - (p[2][0] + p[2][2]) * k, face.size.y)


func close() -> void:
	SafeArea.override = {}
	KvHomeFace.finger_dp = 0.0
	home.free()


func note(what: String, where: String) -> void:
	if not found.has(what):
		found[what] = []
	found[what].append("%s/%s/%s" % [phone, TranslationServer.get_locale().left(2), where])


func look() -> void:
	face._in = 1.0
	face.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame


func measure(where: String) -> void:
	await look()
	for w: Array in face.words:
		var r: Rect2 = w[1]
		var f: Font = face._text
		if w[3] > 0.0 and w[2] <= 8 and r.size.x > w[3] + 1.0:
			note("%s: cut off «%s»" % [where, w[0]], "")
		if w[2] / dp < SMALLEST:
			note("%s: too small to read «%s» (%.1f dp)" % [where, w[0], w[2] / dp], "")
		if not safe.grow(1.0).encloses(r):
			note("%s: out of the screen or under the notch «%s»" % [where, w[0]], "")
	for i in face.words.size():
		for j in range(i + 1, face.words.size()):
			var a: Rect2 = face.words[i][1]
			var b: Rect2 = face.words[j][1]
			var both := a.intersection(b)
			if both.size.x > dp and both.size.y > dp:
				note("%s: «%s» lies on «%s»" % [where, face.words[i][0], face.words[j][0]], "")
	for q: Array in face._hits:
		var s := reach(q)
		if s.x < FINGER - 0.5 or s.y < FINGER - 0.5:
			note("%s: small button %s (%.0f × %.0f dp)" % [where, q[1], s.x, s.y], "")
		if not safe.grow(1.0).encloses((q[0] as Rect2).intersection(safe)) or (q[0] as Rect2).intersection(safe).get_area() < (q[0] as Rect2).get_area() * 0.5:
			note("%s: button under the notch %s" % [where, q[1]], "")


## How wide and how high the place is where a finger gets this button, in dp.
func reach(q: Array) -> Vector2:
	var c: Vector2 = ((q[0] as Rect2).intersection(safe) if (q[0] as Rect2).intersects(safe) else q[0] as Rect2).get_center()
	var out := Vector2.ZERO
	for axis in 2:
		var d := Vector2.RIGHT if axis == 0 else Vector2.DOWN
		for way: float in [-1.0, 1.0]:
			var k := 0.0
			while k < 60.0 * dp:
				var p := c + d * way * k
				if not safe.has_point(p) or face._at(p) != q[1]:
					break
				k += dp * 0.5
			out[axis] += k / dp
	return out
