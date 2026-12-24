class_name KvPicture
extends RefCounted
## Everything a case says, as a picture (D-1761): a person's photo and drawn signs, no sentences. The server still sends
## lines; this finds the piece a line was made from (pieces.json) and its picture. A line it doesn't know becomes the
## sign of its sense, so nothing is ever empty.
##
## The first clue shows four signs of the one who knelt there: bare hand, stairs, 3:16, humming. Every other clue that
## clears somebody shows that person, what was wrong with them, and small in the corner the one of the four it breaks.

const START := ["bare_hand", "stairs", "clocks", "hum"]
const REASON := {
	"hand": ["", ""], "wrapped": ["bandage", "bare_hand"], "away": ["", "clocks"], "leg": ["plaster", "stairs"], "voice": ["mute", "hum"],
}
const VARIANT := {"call": "telephone", "tram": "tram", "ferry": "ferry", "plaster": "plaster", "chair": "wheelchair", "knee": "crutches"}
const HINT := ["clocks", "hum", "moon", "board", "door", "watch"]
const MOTIVE := [["help"], ["cash"], ["key", "cash"], ["hush"], ["heart"], ["moon"], ["bluff"], ["telephone"]]
const PAPER := Color(0.90, 0.85, 0.73)
const INK := Color(0.16, 0.13, 0.11)
const RED := Color(0.70, 0.12, 0.10)
const FACES := "res://game/ui/faces/%s.webp"
const SENSE := {"seen": "search", "heard": "talk", "felt": "take", "smelled": "light"}

static var _known := {}
static var _photos := {}


## → {who: person id or "", signs: [names], breaks: one of START or "", kind}
static func of(line: String, sense := "") -> Dictionary:
	if _known.has(line):
		return _known[line]
	var out := {"who": "", "signs": [SENSE.get(sense, "search")], "breaks": "", "kind": ""}
	var p := KvTongue.piece(line)
	if not p.is_empty():
		out.kind = p.pic
		var k: PackedStringArray = str(p.pic).split("/")
		out.who = person(p.fill.get("who", ""))
		match k[0]:
			"start":
				out.signs = START
			"item":
				out.signs = ["item_" + person_of_item(p.fill.item)]
			"never_up":
				out.signs = ["no_stairs"]
			"hand":
				out.signs = ["hand_" + str(p.fill.hand)]
			"hint":
				out.signs = [HINT[int(k[1])]]
			"motive":
				out.signs = MOTIVE[int(k[1])]
			_:
				out.signs = [VARIANT.get(k[1], REASON[k[0]][0])]
				out.breaks = REASON[k[0]][1]
	if line != "":
		_known[line] = out
	return out


static func person(name_: String) -> String:
	for q: Dictionary in KvLanePeople.ALL:
		if q.name == name_:
			return q.id
	return "dev" if name_ == "Dev" else ""      # he lives nowhere in this lane


static func person_of_item(item: String) -> String:
	for q: Dictionary in KvLanePeople.ALL:
		if (q.bag as Array).any(func(b: Array) -> bool: return b[0] == item):
			return q.id
	return ""


static func photo(id: String) -> Texture2D:
	if not _photos.has(id):
		_photos[id] = load(FACES % id) if ResourceLoader.exists(FACES % id) else null
	return _photos[id]


# ---------------------------------------------------------------- drawing

## A photo with a white border, or a dark shape for somebody without one. `dim`: ruled out.
static func face(on: CanvasItem, id: String, r: Rect2, dim := false) -> void:
	var edge := r.size.x * 0.05
	on.draw_rect(r, PAPER.darkened(0.45) if dim else PAPER)
	var inside := r.grow(-edge)
	on.draw_rect(inside, Color(.33, .31, .27))
	var t := photo(id)
	if t:
		var s := t.get_size()
		var k := minf(s.x / inside.size.x, s.y / inside.size.y)
		var part := inside.size * k
		on.draw_texture_rect_region(t, inside, Rect2((s - part) * Vector2(0.5, 0.35), part), Color(.38, .38, .42) if dim else Color.WHITE)
	else:
		var c := inside.get_center()
		on.draw_circle(c - Vector2(0, inside.size.y * .12), inside.size.x * .2, Color(.12, .115, .105))
		on.draw_circle(c + Vector2(0, inside.size.y * .42), inside.size.x * .36, Color(.12, .115, .105))


## One clue on its paper: small on the wall, large when you hold it close.
static func card(on: CanvasItem, clue: Dictionary, r: Rect2, tone := PAPER) -> void:
	on.draw_rect(Rect2(r.position + Vector2.ONE * r.size.y * .035, r.size), Color(0, 0, 0, .34))
	on.draw_rect(r, tone)
	var p := of(str(clue.get("text", "")), str(clue.get("sense", "")))
	signs(on, p, r.grow(-r.size.y * .08), INK)


static func signs(on: CanvasItem, p: Dictionary, r: Rect2, ink: Color) -> void:
	var room := r
	if p.who != "":
		var tall := r.size.y
		var wide := minf(tall * .86, r.size.x * .48)
		face(on, p.who, Rect2(r.position + Vector2(0, (tall - wide / .86) * .5), Vector2(wide, wide / .86)))
		room = Rect2(r.position + Vector2(wide, 0), r.size - Vector2(wide, 0))
	var n: int = p.signs.size()
	var cols := 1 if n == 1 else 2
	var rows := ceili(float(n) / cols)
	var cell := room.size / Vector2(cols, rows)
	for i in n:
		var c := room.position + cell * (Vector2(i % cols, i / cols) + Vector2.ONE * .5)
		var big := minf(cell.x, cell.y) * (.38 if n == 1 else .33)
		if p.breaks != "":
			c.y -= cell.y * .10
			big *= .85
		KvSigns.draw(on, p.signs[i], c, big, ink)
	if p.breaks != "":                        # what this person could not do that night
		var s := room.size.y * .115
		var c := room.end - Vector2(s * 1.5, s * 1.3)
		KvSigns.draw(on, p.breaks, c, s, Color(ink, .85))
		on.draw_line(c + Vector2(-s, s) * 1.15, c + Vector2(s, -s) * 1.15, RED, maxf(s * .2, 1.5), true)
