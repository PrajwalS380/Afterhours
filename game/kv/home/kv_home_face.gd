class_name KvHomeFace
extends Control
## What lies over the shore (D-1851, D-1853): your face in a brass frame, the things from your luggage that open the pages,
## the night that waits as a picture, and the watch with STEP OUT under the right thumb. Brass, enamel and the things are
## rendered (tools/kv/cove/ui.py). Slide from left to right for My Story, and back again.

const INK := KvScreen.INK
const GLOW := KvScreen.GLOW
const COAL := Color(0.030, 0.036, 0.044)
const COLD := Color(0.56, 0.74, 0.90)
const AROUND := ["trunk", "bench", "tide", "sky", "bazaar", "story"]
const LOOKS := "res://game/ui/home/looks/"
const THINGS := "res://game/ui/home/things/"
const PICTURE := {"story": "pocket"}
const SIGN := {"nights": "moon", "trunk": "coat", "bench": "gun", "bazaar": "cash", "tide": "clocks", "trail": "light", "sky": "window", "story": "watch", "set": "wheel", "frames": "watch", "room": "door"}
const KINDS := {"rain": "drink", "fog": "wet", "dark": "light", "gale": "whistle", "flood": "ferry", "frost": "cold"}
const SPEED := "res://game/kv/lab/speed.tscn"
const FINGER := 48.0                     ## dp, the least a button has
const SLIDE := 0.16                      ## × screen height, a finger has to go for the next page
const TELLS_S := 7.5                     ## the night that just ended

var home: KvFireside
var page := ""
var mode := "climb"                      ## what Step Out begins
var title := KvTitle.new()
var set_page: KvSettings
var wakes: KvWakePage
var bazaar: KvChestPage
var wreck: KvWreckPage                   ## the wreck of the month (chapter 69)
var _look_from := 0                      ## first look on the strip of the bench
var room: KvRoomPage                     ## the page of rooms (chapter 66)
var arranges: KvScreen                   ## the signs of a night, being moved
var _was := ""
var _in := 1.0                           ## 0…1, how much of this page is there
var _t := 0.0
var _tells := -1.0
var _news := {}
var _hits: Array = []                    ## [Rect2, id]
var _down := ""
var _from := Vector2.INF
var _slid := false
var _gone := -1.0
var _bold := FontVariation.new()
var _wide := FontVariation.new()
var _text: Font = load("res://game/ui/type/Khand-Medium.ttf")
var _pics := {}
var _dot := KvCove.dot()
var _slot := "who"                       ## the part of you the Trunk shows
var _kind := "face"                      ## the frames shown now
var _pen: LineEdit                       ## your name, while you write it
var _l := 0.0
var _r := 0.0
var _roll := 0.0                         ## how far the list of the bench is rolled, in rows
var _roll_most := 0                      ## rows that don't fit
var _row_h := 1.0
var _rolls := false


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_bold.base_font = load("res://game/ui/type/Teko.ttf")
	var heavy := TextServerManager.get_primary_interface().name_to_tag("weight")
	_bold.variation_opentype = {heavy: 500}
	_wide.base_font = _bold.base_font
	_wide.variation_opentype = {heavy: 680}
	_wide.spacing_glyph = 1
	add_child(title)
	EventBus.back_requested.connect(back)
	_news = KvStory.news
	KvStory.news = {}
	home.fresh = _news.get("fresh", []).duplicate()
	if not _news.is_empty():
		_tells = 0.0
	elif not _shown_once:
		title.play()
	_shown_once = true
	if opens != "":
		show_page.call_deferred(opens)
		opens = ""


static var _shown_once := false
static var finger_dp := 0.0              ## tests: points of one dp
static var opens := ""                   ## the page that is open when you come from somewhere


static func tr_s(s: String) -> String:
	return TranslationServer.translate(s)


static func sky_word(s: String) -> String:
	match s:
		"storm": return tr_s("Storm light")
		"snow": return tr_s("Snowfall")
		"clear": return tr_s("Clear night")
		"first_light": return tr_s("First light")
	return ""


static func page_word(p: String) -> String:
	match p:
		"nights": return tr_s("Nights")
		"trunk": return tr_s("Trunk")
		"bench": return tr_s("Bench")
		"bazaar": return tr_s("Bazaar")
		"tide": return tr_s("Tide")
		"trail": return tr_s("Lantern Trail")
		"sky": return tr_s("Sky")
		"story": return tr_s("My Story")
		"frames": return tr_s("Frames")
		"set": return tr_s("Settings")
		"room": return tr_s("Room")
	return ""


static func kind_word(k: String) -> String:
	match k:
		"rain": return tr_s("Rain")
		"fog": return tr_s("Fog")
		"dark": return tr_s("Dark")
		"gale": return tr_s("Gale")
		"flood": return tr_s("Flood")
		"frost": return tr_s("Frost")
	return ""


static func arm_word(k: String) -> String:
	match k:
		"umbrella": return tr_s("Umbrella")
		"bat": return tr_s("Washing bat")
		"knife": return tr_s("Knife")
		"revolver": return tr_s("Revolver")
		"shotgun": return tr_s("Shotgun")
		"rifle": return tr_s("Rifle")
		"longeye": return tr_s("Long Eye")
		"bagula": return tr_s("Bagula")
		"vesper": return tr_s("Vesper 9")
		"khatmal": return tr_s("Khatmal")
		"kestrel": return tr_s("Kestrel")
		"shikra": return tr_s("Shikra")
		"longshot": return tr_s("Longshot")
		"breaker": return tr_s("Breaker")
		"winch": return tr_s("Winch")
		"bamboo": return tr_s("Bamboo stick")
		"fists": return tr_s("Bare hands")
	return ""


static func piece_word(k: String) -> String:
	match k:
		"oilskin": return tr_s("Oilskin")
		"cotton": return tr_s("Town coat")
		"wool": return tr_s("Greatcoat")
		"ferry": return tr_s("Ferry jacket")
		"padded": return tr_s("Padded jacket")
		"vest": return tr_s("Quilted vest")
		"porter": return tr_s("Porter's shirt")
		"apron": return tr_s("Mill apron")
		"poncho": return tr_s("Plastic poncho")
		"cape": return tr_s("Rubber cape")
		"tarp": return tr_s("Tarpaulin wrap")
		"shawl": return tr_s("Wool shawl")
		"cap": return tr_s("Flat cap")
		"woolcap": return tr_s("Wool cap")
		"headcloth": return tr_s("Head cloth")
		"hardhat": return tr_s("Hard hat")
		"strawhat": return tr_s("Straw hat")
		"scarf": return tr_s("Scarf")
		"gloves": return tr_s("Rubber gloves")
		"lungi": return tr_s("Lungi")
		"waders": return tr_s("Waders")
		"boots": return tr_s("Rubber boots")
		"rucksack": return tr_s("Rucksack")
		"bundle": return tr_s("Cloth bundle")
		"copper_helmet": return tr_s("Diver's helmet")
		"tiffin_rack": return tr_s("Lunch carrier's rack")
		"tyre_boots": return tr_s("Tyre boots")
		"band_coat": return tr_s("Bandmaster's coat")
		"net_cape": return tr_s("Net-mender's cape")
	return ""


static func slot_word(s: String) -> String:
	match s:
		"who": return tr_s("Person")
		"body": return tr_s("Coat")
		"head": return tr_s("Head")
		"face": return tr_s("Neck")
		"hands": return tr_s("Hands")
		"legs": return tr_s("Legs")
		"feet": return tr_s("Feet")
		"back": return tr_s("Back")
		"set": return tr_s("Outfit")
	return ""


static func hour_word(hour: int) -> String:
	return "3:17" if hour >= 13 else tr_s("Dusk") if hour == 0 else tr_s("Hour %d") % hour


# ---------------------------------------------------------------- fingers

func show_page(p: String) -> void:
	if p == "set":
		_settings()
		return
	if p == page:
		return
	_stop_pen()
	_was = page
	page = p
	if room:
		room.gone()
		room = null
	if p == "room":
		room = KvRoomPage.of(self)
	bazaar = KvChestPage.of(self) if p == "bazaar" else null
	if bazaar:
		bazaar.gift()
	if wakes:
		wakes.stop()
	wakes = KvWakePage.of(self) if p == "wakes" else null
	if wreck:
		wreck.gone()
	wreck = KvWreckPage.of(self) if p == "wreck" else null
	if p in ["trunk", "trail", "frames"]:      # seen
		home.fresh = home.fresh.filter(func(k: String) -> bool: return k.begins_with("frame_") != (p == "frames"))
	_in = 0.0
	_roll_most = 0
	if p == "bench":                         # what you carry is in sight
		_roll = float(maxi(arms().find(home.story.carry), 0) / 2)
	_tells = -1.0
	home.turn = PI * 0.92 if p == "trunk" and _slot == "back" else 0.0
	home.look({"": "home", "story": "story", "frames": "near", "trunk": "near", "bench": "near", "wakes": "near", "wreck": "near", "sky": "home"}.get(p, "home"))
	Haptics.buzz(12, 0.3)


## The settings lie over whatever page is open. "Customize HUD" shows the signs of a night here at home too.
func _settings() -> void:
	if set_page:
		return
	_stop_pen()
	var c := ConfigFile.new()
	c.load(KvStory.FILE)
	set_page = KvSettings.new()
	set_page.own_eyes = bool(c.get_value("eye", "own", false))
	add_child(set_page)
	set_page.closed.connect(_end_settings)
	set_page.view_wanted.connect(func() -> void:
		c.load(KvStory.FILE)
		c.set_value("eye", "own", set_page.own_eyes)
		c.save(KvStory.FILE))
	set_page.arrange.connect(func() -> void:
		_end_settings()
		var s := KvScreen.new()
		var over := CanvasLayer.new()
		over.layer = 20
		add_child(over)
		over.add_child(s)
		s.arranging = true
		arranges = s
		s.arranged.connect(_end_arranging)
		s.leaves.connect(_end_arranging))


func _end_settings() -> void:
	if set_page:
		set_page.queue_free()
		set_page = null


func _end_arranging() -> void:
	if arranges:
		arranges.arranging = false
		arranges.get_parent().queue_free()
		arranges = null


func back() -> void:
	if arranges:
		_end_arranging()
		return
	if set_page:
		_end_settings()
		return
	if home.chest:                           # what lay in it is yours already
		bazaar._close()
		return
	if page == "wakes":
		show_page("bench")
		return
	if page != "":
		show_page("story" if page == "frames" else "")
	else:
		KvShaders.leave(get_tree())


## A button is what one sees of it, and round small ones as much as a finger needs (48 dp). Between two the nearer one has it.
func _at(p: Vector2) -> String:
	var best := ""
	for h: Array in _hits:
		if (h[0] as Rect2).has_point(p):
			best = h[1]
	if best != "":
		return best
	var near := INF
	for h: Array in _hits:
		var r: Rect2 = h[0]
		var more := (Vector2.ONE * FINGER * dp(size) - r.size).max(Vector2.ZERO) * 0.5
		if r.grow_individual(more.x, more.y, more.x, more.y).has_point(p):
			var far := p.distance_to(p.clamp(r.position, r.end))
			if far < near:
				near = far
				best = h[1]
	return best


## How many points of this canvas one dp is, Android's measure for fingers. Without a phone: as on one that is 360 dp high.
static func dp(canvas: Vector2) -> float:
	if finger_dp > 0.0:
		return finger_dp
	var px := DisplayServer.window_get_size()
	if not OS.has_feature("mobile") or px.y <= 0:
		return canvas.y / 360.0
	return DisplayServer.screen_get_dpi() / 160.0 * canvas.y / px.y


func _gui_input(e: InputEvent) -> void:
	if _gone >= 0.0 or arranges:
		return
	if home.filming():
		if e is InputEventMouseButton and e.pressed:
			home.film_skip()
		return
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			_from = e.position
			_slid = false
			_rolls = false
			_down = _at(e.position)
			if home.chest and _down == "":
				bazaar.press(true)
		elif _from.is_finite():
			var id := _down
			_from = Vector2.INF
			_down = ""
			_rolls = false
			if home.chest:
				bazaar.press(false)
			if not _slid and id != "" and _at(e.position) == id:
				choose(id)
	elif e is InputEventMouseMotion and _from.is_finite():
		var far: Vector2 = e.position - _from
		if page in ["trunk", "bench"] and _from.x < size.x * 0.46:
			home.turn = wrapf(home.turn + e.relative.x / size.y * 3.4, -PI, PI)      # you turn yourself round with a finger
			_slid = _slid or absf(far.x) > size.y * 0.03
		elif _rolls or not _slid and _roll_most > 0 and absf(far.y) > size.y * 0.025 and absf(far.y) > absf(far.x):
			_rolls = true
			_slid = true
			_down = ""
			_roll = clampf(_roll - e.relative.y / _row_h, 0.0, _roll_most)
		elif not _slid and absf(far.x) > size.y * SLIDE and absf(far.x) > absf(far.y) * 1.6:
			_slid = true
			_down = ""
			if far.x > 0.0 and page == "":
				show_page("story")
			elif far.x < 0.0 and page == "story":
				show_page("")


## A finger chose something: a page, or "page:what".
func choose(id: String) -> void:
	var s := home.story
	var p := id.split(":")
	match p[0]:
		"room":
			if room:
				room.choose(p)
		"chest":
			if bazaar:
				bazaar.choose(p)
		"wakes":
			if wakes:
				wakes.choose(p)
		"wreck":
			if wreck:
				wreck.choose(p)
		"look":
			if KvWakings.is_living(p[1] + "/" + p[2]) and str(home.purse.on.get(p[1], "")) == p[2]:
				show_page("wakes")
				return
			if home.purse.wear(p[1], p[2]):
				home.purse.save()
				home.hold()
				Haptics.buzz(24, 0.5)
		"looks":
			_look_from = maxi(_look_from + int(p[1]), 0)
		"go":
			_gone = 0.0
			Haptics.buzz(40, 0.8)
		"back": back()
		"speed": get_tree().change_scene_to_file.call_deferred(SPEED)
		"page": show_page(p[1])
		"mode":
			mode = p[1]
			Haptics.buzz(12, 0.3)
		"slot":
			_slot = p[1]
			home.turn = PI * 0.92 if _slot == "back" else 0.0
			Haptics.buzz(12, 0.3)
		"put":
			put(p[1], p[2])
		"name":
			_write()
		"kind":
			_kind = p[1]
			Haptics.buzz(12, 0.3)
		"frame":
			if KvFrames.has(s, p[1], p[2]):
				s.frame[p[1]] = p[2]
				s.save()
				Haptics.buzz(24, 0.5)
		"carry":
			s.carry = "" if s.carry == p[1] else p[1]
			home.hold()
			_look_from = 0
			s.save()
			Haptics.buzz(20, 0.4)
		"sky":
			if s.has(p[1]):
				s.sky = p[1]
				home.under(p[1])
				s.save()
				Haptics.buzz(20, 0.4)


## Puts a thing on this part of you, or takes it off again. What isn't yours yet stays in the trunk.
func put(slot: String, what: String) -> void:
	var s := home.story
	if slot == "set":
		if home.purse.wear("set", "" if str(home.purse.on.get("set", "")) == what else what):
			for part: String in KvWardrobe.SLOTS:      # a whole outfit is seen whole; single pieces go over it afterwards
				home.purse.wear(part, "")
			home.purse.save()
			home.dress()
			Haptics.buzz(24, 0.5)
		return
	if slot == "who":
		if what not in KvBody.PLAYERS:
			return
		s.who = what
	elif what != "" and not s.has(what):
		return
	elif KvSet.is_single(what):              # sculpted: it is seen out there too, over what you find
		if home.purse.wear(slot, "" if in_slot(slot) == what else what):
			home.purse.save()
	else:
		if home.purse.on.has(slot):
			home.purse.wear(slot, "")
			home.purse.save()
			s.wear[slot] = ""
		s.wear[slot] = "" if s.wear[slot] == what else what
	home.dress()
	s.save()
	Haptics.buzz(16, 0.3)


func _write() -> void:
	_stop_pen()
	_pen = LineEdit.new()
	_pen.max_length = KvStory.NAME_LONG
	_pen.text = home.story.called
	_pen.placeholder_text = home.story.shown()
	_pen.add_theme_font_override("font", _bold)
	_pen.add_theme_font_size_override("font_size", int(size.y * 0.044))
	_pen.position = Vector2(_l + size.y * 0.234, size.y * 0.052)
	_pen.size = Vector2(size.y * 0.30, size.y * 0.075)
	add_child(_pen)
	_pen.grab_focus()
	_pen.text_submitted.connect(func(_s: String) -> void: _stop_pen())
	_pen.focus_exited.connect(_stop_pen)


func _stop_pen() -> void:
	if _pen == null:
		return
	var p := _pen
	_pen = null
	home.story.name_yourself(p.text)
	home.story.save()
	p.queue_free()


## What is on that part of you, as the Trunk shows it.
func in_slot(slot: String) -> String:
	return str(home.purse.on.get(slot, home.story.wear[slot]))


func choices(slot: String) -> Array:
	return [""] + (KvWardrobe.in_slot(slot) + KvSet.singles(slot)).filter(func(k: String) -> bool: return home.story.has(k))


## Out of a room into its match.
func go_room() -> void:
	mode = "climb"
	_gone = 0.0


## The server has given this room a game server: everybody goes there.
func go_online(m: Dictionary) -> void:
	if _gone >= 0.0:
		return
	var problem: String = await (load("res://game/core/dev_connect.gd") as GDScript).join(m)
	if problem != "":
		if room:
			room.say(problem, false)
		return
	KvSurviveNight.online = true
	KvMatch.together = true
	_gone = 0.0


## A room sees its ferry leave before it gets dark.
func _stays() -> float:
	if room == null or not is_instance_valid(room.deck) or room.deck.shine < 1.0:
		return 0.0
	room.deck.cast_off()
	return KvDeckWait.LEAVES_S


func start() -> void:
	KvSurviveNight.opening_wanted = mode == "climb" and home.story.n.nights == 0
	KvSurviveNight.level = 0
	KvWake.wanted = false
	KvNight.water = 3.2 if mode == "water" else 0.0
	get_tree().change_scene_to_file.call_deferred(KvFireside.NIGHT if mode == "climb" else "res://game/kv/play/kv_night.tscn")


## Below a camera at the top edge (folding phones): the page starts there, only its shadows reach on to the edge.
func fit() -> void:
	if anchor_bottom < 1.0:
		return
	var k := SafeArea.current(get_viewport_rect().size)
	if offset_top != k.top or offset_bottom != -k.bottom:
		offset_top = k.top
		offset_bottom = -k.bottom


func _process(dt: float) -> void:
	_t += dt
	fit()
	_in = minf(_in + dt / 0.38, 1.0)
	if not _rolls:                           # a list comes to rest on a whole row
		_roll = lerpf(_roll, clampf(roundf(_roll), 0.0, _roll_most), 1.0 - exp(-14.0 * dt)) if page == "bench" else 0.0
	if room:
		room.step(dt)
	if bazaar:
		bazaar.step(dt)
	if wakes:
		wakes.step(dt)
	if wreck:
		wreck.step(dt)
	if _tells >= 0.0:
		_tells += dt
		if _tells > TELLS_S:
			_tells = -1.0
			if page == "" and not home.purse.gifts.is_empty() and _gone < 0.0:
				show_page("bazaar")          # the tide has brought you something
	if _gone >= 0.0:
		_gone += dt
		if _gone > 0.9 + _stays():
			set_process(false)
			start()
	queue_redraw()


# ---------------------------------------------------------------- drawing

func _draw() -> void:
	var h := size.y
	if h < 60.0:
		return
	var k := SafeArea.current(size)
	_l = k.left + h * 0.055
	_r = size.x - k.right - h * 0.055
	_hits = []
	_shade()
	var a := smoothstep(0.0, 1.0, _in) * home.film_page()
	if a <= 0.0:
		return
	match page:
		"": _home(a)
		"story": _story(a)
		"bazaar":
			if home.chest:
				bazaar.draw_open(a)
			else:
				_side(a)
		"room": room.draw(a)
		_: _side(a)
	if _gone >= 0.0:
		draw_rect(Rect2(Vector2.ZERO, size).grow_individual(0, position.y, 0, size.y), Color(0, 0, 0, smoothstep(0.1, 0.85, _gone - _stays())))


## The picture darkens where words lie, and at its corners as a lens does.
func _shade() -> void:
	var h := size.y
	var w := size.x
	var none := Color(0, 0, 0, 0)
	var some := Color(0.004, 0.007, 0.012, 0.62)
	var up := position.y                     # what lies above and below the page
	var more := get_viewport_rect().size.y - up - h if anchor_bottom >= 1.0 else 0.0
	_fade(Rect2(0, h * 0.72, w, h * 0.28 + more), none, none, Color(some, 0.45), Color(some, 0.45))
	_fade(Rect2(0, -up, w, h * 0.22 + up), Color(some, 0.55), Color(some, 0.55), none, none)
	if page == "":
		_fade(Rect2(0, 0, _l + h * 0.56, h), Color(some, 0.80), none, none, Color(some, 0.80))
		_fade(Rect2(w - h * 0.85, h * 0.35, h * 0.85, h * 0.65), none, none, Color(some, 0.75), none)


func _fade(r: Rect2, a: Color, b: Color, c: Color, d: Color) -> void:
	draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]), PackedColorArray([a, b, c, d]))


func _say(at: Vector2, s: String, tall: float, c: Color, how := HORIZONTAL_ALIGNMENT_LEFT, wide := -1.0, font: Font = null) -> float:
	var f := font if font else _text
	var px := maxi(int(tall * size.y * (1.10 if f == _text else 1.24)), 8)
	if wide > 0.0:                           # longer words of other languages get smaller, never cut off
		while px > 8 and f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > wide:
			px -= 1
	draw_string(f, at + Vector2(0, size.y * 0.002), s, how, wide, px, Color(0, 0, 0, 0.55 * c.a))
	draw_string(f, at, s, how, wide, px, c)
	return f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x


func _hit(r: Rect2, id: String) -> void:
	if _in > 0.5:
		_hits.append([r, id])


func _pic(file: String) -> Texture2D:
	if not _pics.has(file):
		_pics[file] = load(file) if ResourceLoader.exists(file) else null
	return _pics[file]


## A rendered picture, `wide` × screen height, at its middle.
func _thing(file: String, c: Vector2, wide: float, tint := Color.WHITE) -> void:
	var t := _pic(file)
	if t:
		var s := Vector2(wide, wide * t.get_height() / t.get_width()) * size.y
		draw_texture_rect(t, Rect2(c - s * 0.5, s), false, tint)


## A frame of brass whose corners keep their shape.
func _framed(file: String, r: Rect2, corner: float, a: float, tint := Color.WHITE) -> void:
	var t := _pic(LOOKS + file + ".webp")
	if t:
		_nine(t, r, corner, Color(tint, tint.a * a))


func _nine(t: Texture2D, r: Rect2, corner: float, tint: Color) -> void:
	var q := t.get_size() * 0.27
	var c := Vector2.ONE * minf(corner * size.y, minf(r.size.x, r.size.y) * 0.5)
	var sx := [0.0, q.x, t.get_width() - q.x, float(t.get_width())]
	var sy := [0.0, q.y, t.get_height() - q.y, float(t.get_height())]
	var dx := [r.position.x, r.position.x + c.x, r.end.x - c.x, r.end.x]
	var dy := [r.position.y, r.position.y + c.y, r.end.y - c.y, r.end.y]
	for i in 3:
		for j in 3:
			var to := Rect2(dx[i], dy[j], dx[i + 1] - dx[i], dy[j + 1] - dy[j])
			if to.has_area():
				draw_texture_rect_region(t, to, Rect2(sx[i], sy[j], sx[i + 1] - sx[i], sy[j + 1] - sy[j]), tint)


## Eight corners: every plate here is cut that way.
func _cut(r: Rect2, part: float) -> PackedVector2Array:
	var c := minf(part * size.y, minf(r.size.x, r.size.y) * 0.49)      # two corners never fall on one point
	var p := r.position
	var e := r.end
	return PackedVector2Array([Vector2(p.x + c, p.y), Vector2(e.x - c, p.y), Vector2(e.x, p.y + c), Vector2(e.x, e.y - c), Vector2(e.x - c, e.y), Vector2(p.x + c, e.y), Vector2(p.x, e.y - c), Vector2(p.x, p.y + c)])


## Dark glass, lighter at its upper edge.
func _glass(r: Rect2, c: float, a: float, on := false) -> void:
	var p := _cut(r, c)
	var up := Color(0.16, 0.19, 0.24, 0.66 * a) if not on else Color(0.42, 0.27, 0.09, 0.80 * a)
	var low := Color(0.022, 0.028, 0.038, 0.82 * a) if not on else Color(0.13, 0.075, 0.025, 0.90 * a)
	var cs := PackedColorArray()
	for v in p:
		cs.append(up.lerp(low, clampf((v.y - r.position.y) / r.size.y, 0.0, 1.0)))
	draw_polygon(p, cs)


## A picture cut to a plate: `at` 0…1 is what stays in its middle.
func _painting(t: Texture2D, r: Rect2, c: float, tint: Color, at := Vector2(0.5, 0.5)) -> void:
	if t == null:
		return
	var s := t.get_size()
	var k := maxf(r.size.x / s.x, r.size.y / s.y)
	var part := r.size / k / s
	var from := Vector2(clampf(at.x - part.x * 0.5, 0.0, 1.0 - part.x), clampf(at.y - part.y * 0.5, 0.0, 1.0 - part.y))
	var p := _cut(r, c)
	var uv := PackedVector2Array()
	for v in p:
		uv.append(from + (v - r.position) / r.size * part)
	draw_colored_polygon(p, tint, uv, t)


func _glow(c: Vector2, r: float, tint: Color) -> void:
	var s := Vector2.ONE * r * size.y
	draw_texture_rect(_dot, Rect2(c - s, s * 2.0), false, tint)


func _bar(r: Rect2, full: float, a: float) -> void:
	var e := r.size.y * 0.5
	draw_colored_polygon(_cut(r, e / size.y), Color(0, 0, 0, 0.62 * a))
	var f := Rect2(r.position + Vector2.ONE * e * 0.35, Vector2((r.size.x - e * 0.7) * clampf(full, 0.0, 1.0), r.size.y - e * 0.7))
	if f.size.x > e:
		var p := _cut(f, e * 0.6 / size.y)
		var cs := PackedColorArray()
		for v in p:
			cs.append(Color(0.86, 0.34, 0.06, a).lerp(Color(1.0, 0.80, 0.36, a), (v.x - f.position.x) / f.size.x))
		draw_polygon(p, cs)
		_glow(Vector2(f.end.x, f.get_center().y), 0.026, Color(1.0, 0.70, 0.30, (0.55 + 0.15 * sin(_t * 4.0)) * a))
	draw_polyline(_shut(_cut(r, e / size.y)), Color(0.85, 0.66, 0.38, 0.55 * a), maxf(size.y * 0.0018, 1.0), true)


func _shut(p: PackedVector2Array) -> PackedVector2Array:
	p.append(p[0])
	return p


func _medal(c: Vector2, wide: float, s: String, a: float) -> void:
	_thing(LOOKS + "medal.webp", c, wide, Color(1, 1, 1, a))
	_say(c + Vector2(-wide * 0.5, wide * 0.172) * size.y, s, wide * (0.42 if s.length() < 3 else 0.32), Color(1.0, 0.88, 0.62, a), HORIZONTAL_ALIGNMENT_CENTER, wide * size.y, _wide)


## The picture of a set's frame, laid so that its own edge is `r` (the pictures have air round them for spikes and leaves).
func _face(r: Rect2, set_: String, a: float) -> void:
	var inner := r.grow(-r.size.x * 0.085)
	_painting(_pic(KvCove.DIR + KvFireside.SKIES[home.sky].file + "_card.webp"), inner, 0.012, Color(0.85, 0.85, 0.90, a), Vector2(0.30, 0.45))
	_painting(home.portrait(), inner, 0.012, Color(1.15, 1.13, 1.10, a))
	draw_texture_rect(_pic(KvFrames.file("face", set_)), Rect2(r.get_center() - r.size * 0.5 / 0.86, r.size / 0.86), false, Color(1, 1, 1, a))


func _plate(r: Rect2, set_: String, a: float) -> void:
	var s := Vector2(r.size.x * 3.80 / 3.56, r.size.y / 0.80)
	draw_texture_rect(_pic(KvFrames.file("name", set_)), Rect2(r.get_center() - s * 0.5, s), false, Color(1, 1, 1, a))


func _edge(r: Rect2, set_: String, corner: float, a: float) -> void:
	var t := _pic(KvFrames.file("card", set_))
	if t:
		_nine(t, r.grow(corner * size.y * 0.185), corner, Color(1, 1, 1, a))


## Your card as everybody will see it: picture, face, name, hour and Embers. All of it follows the height of `r`.
func _player(r: Rect2, level: int, ring: int, needs: int, a: float) -> void:
	var h := size.y
	var u := r.size.y / 0.212
	var k := u / h
	var s := home.story
	_painting(_pic(KvCove.DIR + KvFireside.SKIES[home.sky].file + "_card.webp"), r.grow(-0.004 * u), 0.016 * k, Color(0.50, 0.50, 0.56, a), Vector2(0.55, 0.40))
	_fade(r.grow(-0.012 * u), Color(0.01, 0.015, 0.025, 0.40 * a), Color(0.01, 0.015, 0.025, 0.10 * a), Color(0.01, 0.015, 0.025, 0.55 * a), Color(0.01, 0.015, 0.025, 0.80 * a))
	_edge(r, s.frame.card, 0.066 * k, a)
	var f := Rect2(r.position + Vector2(0.024, 0.026) * u, Vector2.ONE * 0.158 * u)
	var x := f.end.x + 0.028 * u
	_face(f, s.frame.face, a)
	_medal(Vector2(f.end.x - 0.008 * u, f.end.y - 0.008 * u), 0.080 * k, str(level), a)
	var plate_ := Rect2(Vector2(x, r.position.y + 0.024 * u), Vector2(0.246, 0.058) * u)
	_plate(plate_, s.frame.name, a)
	_say(Vector2(plate_.position.x + 0.017 * u, plate_.position.y + 0.0425 * u), s.shown(), 0.034 * k, Color(1, 1, 1, a if _pen == null else 0.0), HORIZONTAL_ALIGNMENT_LEFT, 0.212 * u, _bold)
	var y := r.position.y
	_dial(Vector2(x + 0.022 * u, y + 0.114 * u), 0.0125 * u, s._hour(), a)
	_say(Vector2(x + 0.043 * u, y + 0.1235 * u), hour_word(s._hour()), 0.027 * k, Color(0.80, 0.90, 1.0, a), HORIZONTAL_ALIGNMENT_LEFT, 0.10 * u, _bold)
	_say(Vector2(x + 0.140 * u, y + 0.1235 * u), "%d / %d" % [ring, needs], 0.026 * k, Color(INK, a), HORIZONTAL_ALIGNMENT_RIGHT, 0.106 * u, _bold)
	_bar(Rect2(Vector2(x + 0.030 * u, y + 0.150 * u), Vector2(0.216, 0.0215) * u), float(ring) / needs, a)
	_flame(Vector2(x + 0.010 * u, y + 0.158 * u), 0.0165 * u, a)


func _disc(c: Vector2, r: float, a: float, on := false) -> void:
	draw_circle(c, r * 1.05, Color(0, 0, 0, 0.30 * a), true, -1.0, true)
	draw_circle(c, r, Color(COAL, 0.74 * a), true, -1.0, true)
	draw_arc(c, r, 0, TAU, 64, Color(GLOW if on else INK, (0.95 if on else 0.34) * a), size.y * (0.0042 if on else 0.0022), true)


## The ring of this level: full = 1.
func _ring(c: Vector2, r: float, full: float, a: float) -> void:
	draw_circle(c, r, Color(COAL, 0.80 * a), true, -1.0, true)
	draw_arc(c, r, 0, TAU, 96, Color(INK, 0.16 * a), size.y * 0.011, true)
	if full > 0.0:
		var end := -PI / 2 + TAU * minf(full, 1.0)
		draw_arc(c, r, -PI / 2, end, 96, Color(GLOW, 0.22 * a), size.y * 0.026, true)
		draw_arc(c, r, -PI / 2, end, 96, Color(GLOW, a), size.y * 0.011, true)
		var tip := c + Vector2.from_angle(end) * r
		draw_circle(tip, size.y * 0.010, Color(1.0, 0.90, 0.66, a), true, -1.0, true)
		draw_circle(tip, size.y * (0.020 + 0.003 * sin(_t * 5.0)), Color(GLOW, 0.25 * a), true, -1.0, true)


## A small flame: the sign of Embers.
func _flame(at: Vector2, r: float, a: float) -> void:
	var p := PackedVector2Array()
	for i in 25:
		var k := i / 24.0 * TAU
		var y := -cos(k)
		var x := sin(k) * (0.62 if y > 0.0 else 0.62 * pow(1.0 + y, 0.8)) + 0.10 * sin(y * 3.0 + _t * 3.0) * maxf(-y, 0.0)
		p.append(at + Vector2(x, y) * r)
	draw_colored_polygon(p, Color(1.0, 0.48, 0.12, a))
	draw_circle(at + Vector2(0, r * 0.38), r * 0.34, Color(1.0, 0.84, 0.45, a), true, -1.0, true)


# ---------------------------------------------------------------- home

func shelf(i: int) -> Rect2:
	var h := size.y
	var s := Vector2(0.229, 0.158) * h
	return Rect2(Vector2(_l + (i % 2) * (s.x + h * 0.012), h * 0.488 + (i / 2) * (s.y + h * 0.004)), s)


func night_card() -> Rect2:
	var h := size.y
	return Rect2(_r - h * 0.600, h * 0.505, h * 0.600, h * 0.232)


func go_at() -> Rect2:
	var h := size.y
	return Rect2(_r - h * 0.600, h * 0.768, h * 0.600, h * 0.170)


func _home(a: float) -> void:
	_corner(a)
	_top(a)
	if _tells >= 0.0:
		_tell(a)
	else:
		_gift(a)
		_shelf(a)
	_night(a)
	_ship(a)
	_door(a)
	_go(a)


func _corner(a: float) -> void:
	var h := size.y
	var s := home.story
	var level := s.level
	var ring := s.ring
	var needs := KvEmbers.needs(s.level)
	if _tells >= 0.0:                        # it fills before your eyes, and only then the next level
		var k := smoothstep(1.2, 3.6, _tells)
		if _tells < 4.0 or not _news.rose:
			level = _news.level
			needs = _news.needs
			ring = roundi(lerpf(_news.from, _news.needs if _news.rose else _news.ring, k))
	var r := Rect2(_l - h * 0.06 * (1.0 - a), h * 0.034, h * 0.470, h * 0.212)
	_player(r, level, ring, needs, a)
	if s.full() and not s.in_once and _tells < 0.0:
		_say(Vector2(r.position.x + h * 0.240, r.end.y - h * 0.016), tr_s("Survive one night"), 0.024, Color(GLOW, a), HORIZONTAL_ALIGNMENT_LEFT, h * 0.21)
	_hit(Rect2(0, 0, r.end.x, r.end.y), "page:story")


## At the top right: the season, its Embers, the settings.
func _top(a: float) -> void:
	var h := size.y
	var s := home.story
	var g := Vector2(_r - h * 0.032, h * 0.080)
	_glass(Rect2(g - Vector2.ONE * h * 0.034, Vector2.ONE * h * 0.068), 0.014, a, _down == "page:set")
	_framed("slot", Rect2(g - Vector2.ONE * h * 0.036, Vector2.ONE * h * 0.072), 0.020, a)
	KvSigns.draw(self, "wheel", g, h * 0.019, Color(INK, 0.95 * a))
	var lost: bool = home.purse.line != null and home.purse.line.lost      # then the broken line stands beside the coins
	var one := g.x - h * 0.052 - h * (0.971 if lost else 0.811) > _l + h * 0.480      # all in one row, where the phone is wide enough
	var foot := h * (0.160 if one else 0.118)      # a finger gets them from the edge of the screen down to here
	_hit(Rect2(g.x - h * 0.050, 0, h * 0.137, foot), "page:set")
	var x := g.x - h * 0.052
	var end := x
	for q: Array in [["flame", str(s.tide_embers), "", 0.165], ["tide", tr_s("Season %d") % s.tide, tr_s("%d days") % KvEmbers.tide_left_days(Time.get_unix_time_from_system()), 0.300]]:
		var r := Rect2(x - h * q[3], h * 0.052, h * q[3], h * 0.056)
		_glass(r, 0.013, a, _down == "page:tide")
		draw_line(Vector2(r.position.x + h * 0.013, r.end.y), Vector2(r.end.x - h * 0.013, r.end.y), Color(GLOW, 0.75 * a), h * 0.0025, true)
		if q[0] == "flame":
			_glow(r.position + Vector2(h * 0.026, h * 0.028), 0.040, Color(1.0, 0.5, 0.15, 0.5 * a))
			_flame(r.position + Vector2(h * 0.028, h * 0.029), h * 0.0185, a)
			_say(r.position + Vector2(h * 0.054, h * 0.041), q[1], 0.034, Color(1, 1, 1, a), HORIZONTAL_ALIGNMENT_RIGHT, r.size.x - h * 0.070, _bold)
		else:
			_thing(LOOKS + "tide.webp", r.position + Vector2(h * 0.030, h * 0.024), 0.078, Color(1, 1, 1, a))
			_say(r.position + Vector2(h * 0.068, h * 0.041), q[1], 0.034, Color(1, 1, 1, a), HORIZONTAL_ALIGNMENT_LEFT, h * 0.115, _bold)
			_say(r.position + Vector2(h * 0.185, h * 0.039), q[2], 0.025, Color(COLD, a), HORIZONTAL_ALIGNMENT_RIGHT, r.size.x - h * 0.198)
		x -= h * (q[3] + 0.012)
	_hit(Rect2(x + h * 0.012, 0, end - x - h * 0.012, foot), "page:tide")
	var c := Vector2(x + h * 0.012, h * 0.052) if one else Vector2(_r, h * 0.128)      # what you have earned
	end = c.x
	for q: Array in [["moti", home.purse.moti, 0.130], ["kauri", home.purse.kauri, 0.180]]:
		if c.x < end or one:
			c.x -= h * 0.012
		c.x -= h * q[2]
		var r := Rect2(c, Vector2(h * q[2], h * 0.056))
		_glass(r, 0.013, a, _down == "page:bazaar")
		KvChestPage.coin(self, q[0], r.position + Vector2(h * 0.028, h * 0.028), 0.052 if q[0] == "kauri" else 0.040, a)
		_say(r.position + Vector2(h * 0.054, h * 0.041), str(q[1]), 0.034, Color(1, 1, 1, a), HORIZONTAL_ALIGNMENT_RIGHT, r.size.x - h * 0.068, _bold)
	KvChestPage.waits(self, home.purse, Vector2(c.x - h * 0.030, c.y + h * 0.028), a)
	_hit(Rect2(c.x, 0 if one else foot, end - c.x, foot if one else ship_at().position.y - foot), "page:bazaar")


## The next gift of the Lantern Trail, as large as a poster.
func _gift(a: float) -> void:
	var h := size.y
	var s := home.story
	var r := Rect2(_l, h * 0.268, h * 0.470, h * 0.198)
	var down := _down == "page:trail"
	if down:
		r = r.grow(-h * 0.004)
	var next := KvTrail.next(s.tide_embers)
	var what: String = next[1] if not next.is_empty() else ""
	var sky := KvFireside.SKIES.has(what)
	if sky:
		_painting(_pic(KvCove.DIR + KvFireside.SKIES[what].file + "_card.webp"), r, 0.022, Color(1, 1, 1, a), Vector2(0.65, 0.4))
	else:
		_painting(_pic(LOOKS + "m_climb.webp"), r, 0.022, Color(0.78, 0.62, 0.52, a), Vector2(0.5, 0.5))
	var c := r.position + Vector2(h * 0.360, h * 0.090)
	for i in 9:                              # light behind it
		var w := i / 9.0 * TAU + _t * 0.10
		var d := Vector2.from_angle(w)
		var n := d.orthogonal() * h * 0.018
		var far := h * 0.088
		draw_polygon(PackedVector2Array([c, c + d * far + n, c + d * far - n]), PackedColorArray([Color(1.0, 0.78, 0.40, 0.30 * a), Color(1.0, 0.6, 0.2, 0), Color(1.0, 0.6, 0.2, 0)]))
	_glow(c, 0.110, Color(1.0, 0.66, 0.30, 0.55 * a))
	_fade(Rect2(r.position + Vector2(h * 0.003, h * 0.022), Vector2(h * 0.27, r.size.y - h * 0.044)), Color(0.01, 0.012, 0.018, 0.88 * a), Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0.01, 0.012, 0.018, 0.88 * a))
	if what != "" and not sky:
		_thing(THINGS + what + ".webp", c + Vector2(0, h * 0.004 * sin(_t * 1.4)), 0.170, Color(1.15, 1.10, 1.05, a))
	else:
		_thing(LOOKS + "trail.webp", c, 0.150, Color(1, 1, 1, a))
	_framed("card", r.grow(h * 0.003), 0.060, a, Color(1.25, 1.2, 1.1) if down else Color.WHITE)
	_say(r.position + Vector2(h * 0.026, h * 0.056), page_word("trail"), 0.040, Color(1, 1, 1, a), HORIZONTAL_ALIGNMENT_LEFT, h * 0.24, _wide)
	if what != "":
		_say(r.position + Vector2(h * 0.026, h * 0.093), KvTrail.word(what), 0.030, Color(GLOW, a), HORIZONTAL_ALIGNMENT_LEFT, h * 0.20)
	var lit := KvTrail.lit(s.tide_embers)
	var tag := Rect2(r.position + Vector2(h * 0.024, h * 0.112), Vector2(h * 0.110, h * 0.036))
	draw_colored_polygon(_cut(tag, 0.008), Color(0.95, 0.60, 0.16, a))
	_say(tag.position + Vector2(0, h * 0.0275), "%d / %d" % [lit, KvTrail.LAMPS], 0.027, Color(0.10, 0.06, 0.02, a), HORIZONTAL_ALIGNMENT_CENTER, tag.size.x, _bold)
	_bar(Rect2(r.position + Vector2(h * 0.024, h * 0.160), Vector2(h * 0.422, h * 0.016)), fmod(s.tide_embers, KvTrail.EACH) / KvTrail.EACH if lit < KvTrail.LAMPS else 1.0, a)
	if _has_new(false):
		_new(Vector2(r.end.x - h * 0.012, r.position.y + h * 0.010), a)
	_hit(r, "page:trail")


func _has_new(frames: bool) -> bool:
	return home.fresh.any(func(k: String) -> bool: return k.begins_with("frame_") == frames)


## A little flame-coloured mark: something of yours is new here.
func _new(c: Vector2, a: float) -> void:
	_glow(c, 0.030, Color(1.0, 0.45, 0.10, (0.6 + 0.3 * sin(_t * 4.0)) * a))
	draw_circle(c, size.y * 0.0105, Color(1.0, 0.42, 0.10, a), true, -1.0, true)
	draw_circle(c + Vector2(-0.002, -0.003) * size.y, size.y * 0.004, Color(1.0, 0.86, 0.6, a), true, -1.0, true)


## The things from your luggage: each opens its page.
func _shelf(a: float) -> void:
	var h := size.y
	for i in AROUND.size():
		var id: String = AROUND[i]
		var r := shelf(i)
		var come := smoothstep(i * 0.06, i * 0.06 + 0.6, _in) * a
		r.position.x -= h * 0.05 * (1.0 - come)
		var on := _down == "page:" + id
		var c := r.position + Vector2(r.size.x * 0.5, h * 0.052)
		var foot := Rect2(r.position + Vector2(0, h * 0.084), Vector2(r.size.x, r.size.y - h * 0.090))
		_glass(foot, 0.014, come, on)
		_fade(Rect2(foot.position + Vector2(h * 0.014, 0), Vector2(foot.size.x - h * 0.028, h * 0.0022)), Color(GLOW, 0.10 * come), Color(GLOW, 0.8 * come), Color(GLOW, 0.8 * come), Color(GLOW, 0.10 * come))
		_glow(c + Vector2(0, h * 0.046), 0.070, Color(0, 0, 0, 0.75 * come))
		if on:
			_glow(c, 0.095, Color(1.0, 0.62, 0.25, 0.6))
		_thing(LOOKS + str(PICTURE.get(id, id)) + ".webp", c + Vector2(0, -h * 0.006 if on else 0.0), 0.122 if id != "bench" else 0.168, Color(1.12, 1.12, 1.12, come))
		_say(Vector2(r.position.x, r.end.y - h * 0.0215), page_word(id), 0.036, Color(1.0, 0.88, 0.62, come) if on else Color(1, 1, 1, 0.96 * come), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, _bold)
		if id == "trunk" and _has_new(false) or id == "story" and _has_new(true):
			_new(r.position + Vector2(r.size.x - h * 0.030, h * 0.030), come)
		_hit(r, "page:" + id)


static func mode_words(m: String) -> Array:
	match m:
		"walk": return [tr_s("Free walk"), tr_s("The lane without enemies, to learn")]
		"water": return [tr_s("High water"), tr_s("The lane under water")]
	return [tr_s("The Climb"), tr_s("Survive the night, reach the last shelter")]


## The night that waits outside, as a picture. A touch shows the others.
func _night(a: float) -> void:
	var h := size.y
	var r := night_card()
	r.position.x += h * 0.08 * (1.0 - a)
	var down := _down == "page:nights"
	_painting(_pic(LOOKS + "m_%s.webp" % mode), r, 0.024, Color(1.15, 1.15, 1.15, a) if down else Color(1, 1, 1, a), Vector2(0.5 + 0.03 * sin(_t * 0.21), 0.42))
	_fade(Rect2(r.position + Vector2(h * 0.003, h * 0.085), Vector2(r.size.x - h * 0.006, r.size.y - h * 0.109)), Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0.01, 0.012, 0.018, 0.92 * a), Color(0.01, 0.012, 0.018, 0.92 * a))
	draw_rect(Rect2(r.position.x + h * 0.024, r.end.y - h * 0.0245, r.size.x - h * 0.048, h * 0.0230), Color(0.01, 0.012, 0.018, 0.92 * a))
	_framed("card", r.grow(h * 0.003), 0.066, a)
	var of := KvSurvive.of_level(home.story.level)
	var tag := Rect2(r.position + Vector2(h * 0.024, h * 0.021), Vector2(h * 0.150, h * 0.042))
	draw_colored_polygon(_cut(tag, 0.009), Color(0.95, 0.60, 0.16, a))
	_say(tag.position + Vector2(0, h * 0.0325), tr_s("Level %d") % home.story.level if mode == "climb" else tr_s("Learn"), 0.031, Color(0.10, 0.06, 0.02, a), HORIZONTAL_ALIGNMENT_CENTER, tag.size.x, _bold)
	_say(Vector2(r.position.x + h * 0.026, r.end.y - h * 0.069), mode_words(mode)[0], 0.062, Color(1, 1, 1, a), HORIZONTAL_ALIGNMENT_LEFT, h * 0.46, _wide)
	var y := r.end.y - h * 0.030
	var x := r.position.x + h * 0.026
	if mode == "climb":
		for k: String in KvNightKind.of(home.story.level):
			KvSigns.draw(self, KINDS[k], Vector2(x + h * 0.013, y - h * 0.010), h * 0.014, Color(0.72, 0.88, 1.0, a))
			x += h * 0.034 + _say(Vector2(x + h * 0.034, y), kind_word(k), 0.028, Color(0.80, 0.91, 1.0, a)) + h * 0.022
		for q: Array in [["people", str(int(of.people))], ["door", str(int(of.places))]]:
			KvSigns.draw(self, q[0], Vector2(x + h * 0.013, y - h * 0.010), h * 0.014, Color(GLOW, a))
			x += h * 0.034 + _say(Vector2(x + h * 0.034, y), q[1], 0.030, Color(1, 1, 1, a), HORIZONTAL_ALIGNMENT_LEFT, -1, _bold) + h * 0.022
	else:
		_say(Vector2(x, y), mode_words(mode)[1], 0.026, Color(INK, 0.9 * a), HORIZONTAL_ALIGNMENT_LEFT, r.size.x - h * 0.05)
	var c := Vector2(r.end.x - h * 0.046, r.position.y + h * 0.044)
	_glass(Rect2(c - Vector2.ONE * h * 0.023, Vector2.ONE * h * 0.046), 0.010, a)
	for i in 3:                              # there is more to choose from
		draw_line(c + Vector2(-h * 0.011, h * 0.008 * (i - 1)), c + Vector2(h * 0.011, h * 0.008 * (i - 1)), Color(INK, a), h * 0.0030, true)
	_hit(r, "page:nights")


func room_at() -> Rect2:
	var h := size.y
	return Rect2(_r - h * 0.290, h * 0.398, h * 0.290, h * 0.088)


func ship_at() -> Rect2:
	var h := size.y
	return Rect2(_r - h * 0.600, h * 0.212, h * 0.600, h * 0.162)


## The ship of the month: her picture, her name, how long she stays.
func _ship(a: float) -> void:
	if KvWreck.mode() == "off":
		return
	var h := size.y
	var r := ship_at()
	r.position.x += h * 0.08 * (1.0 - a)
	var down := _down == "page:wreck"
	var now := Time.get_unix_time_from_system()
	var w := KvWreck.tonight(now)
	_painting(_pic(KvWreckPage.DIR + "ship.webp"), r, 0.020, Color(1.15, 1.15, 1.15, a) if down else Color(1, 1, 1, a), Vector2(0.5 + 0.03 * sin(_t * 0.17), 0.5))
	_fade(Rect2(r.position + Vector2(h * 0.003, h * 0.020), Vector2(h * 0.34, r.size.y - h * 0.040)), Color(0.01, 0.012, 0.018, 0.90 * a), Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0.01, 0.012, 0.018, 0.90 * a))
	var c := r.position + Vector2(h * 0.455, r.size.y * 0.5)
	_glow(c, 0.13, Color(KvChestPage.TINT[3], (0.50 + 0.08 * sin(_t * 1.6)) * a))
	_thing(KvWreckPage.DIR + str(w.top).replace("/", "_") + ".webp", c + Vector2(0, h * 0.003 * sin(_t * 1.3)), 0.250, Color(1.15, 1.15, 1.15, a))
	_framed("card", r.grow(h * 0.003), 0.050, a, Color(1.25, 1.2, 1.1) if down else Color.WHITE)
	_say(r.position + Vector2(h * 0.026, h * 0.060), KvWreck.word(w.id), 0.044, Color(1, 1, 1, a), HORIZONTAL_ALIGNMENT_LEFT, h * 0.300, _wide)
	_say(r.position + Vector2(h * 0.026, h * 0.096), KvChestPage.look_word(str(w.top).get_slice("/", 1)), 0.030, Color(KvChestPage.TINT[3].lerp(Color.WHITE, 0.35), a), HORIZONTAL_ALIGNMENT_LEFT, h * 0.26)
	_say(r.position + Vector2(h * 0.026, h * 0.134), KvWreck.left_word(now), 0.027, Color(COLD, a), HORIZONTAL_ALIGNMENT_LEFT, h * 0.2, _bold)
	_hit(r, "page:wreck")


## The way to a room of your own, and a light on it when somebody has invited you.
func _door(a: float) -> void:
	var h := size.y
	var r := room_at()
	r.position.x += h * 0.08 * (1.0 - a)
	_card(r, "page:room", false, a)
	draw_line(Vector2(r.position.x + h * 0.014, r.end.y), Vector2(r.end.x - h * 0.014, r.end.y), Color(GLOW, 0.8 * a), h * 0.0025, true)
	KvSigns.draw(self, "key", r.position + Vector2(h * 0.052, h * 0.044), h * 0.025, Color(GLOW, a))
	_say(r.position + Vector2(h * 0.094, h * 0.060), page_word("room"), 0.048, Color(1, 1, 1, a), HORIZONTAL_ALIGNMENT_LEFT, h * 0.18, _bold)
	if not KvLobby.kept().invites.is_empty():
		_new(Vector2(r.end.x - h * 0.012, r.position.y + h * 0.010), a)


func _go(a: float) -> void:
	var h := size.y
	var r := go_at()
	r.position.x += h * 0.12 * (1.0 - a)
	_enamel(r, tr_s("STEP OUT"), "go", a)
	_hit(Rect2(r.position - Vector2(h * 0.03, h * 0.012), r.size + Vector2(h * 0.03, h * 0.05)), "go")


## The large yellow plate with the watch: STEP OUT, or START in a room.
func _enamel(r: Rect2, word: String, id: String, a: float) -> void:
	var h := size.y
	var k := r.size.y / (h * 0.170)
	var down := _down == id
	var c := r.get_center()
	_glow(c, 0.36 * k, Color(1.0, 0.52, 0.12, (0.20 + 0.08 * sin(_t * 2.2)) * a))
	if down:
		r = Rect2(c - r.size * 0.485, r.size * 0.97)
	draw_texture_rect(_pic(LOOKS + "go.webp"), r, false, Color(1.12, 1.08, 1.0, a) if not down else Color(0.86, 0.80, 0.74, a))
	var q := fmod(_t, 4.2) / 1.1             # light goes over the enamel
	if q < 1.0 and not Settings.reduced_motion():
		var top := r.position.y + r.size.y * 0.17
		var low := r.position.y + r.size.y * 0.83
		var x := lerpf(r.position.x + h * 0.05, r.end.x - h * 0.13, q)
		var white := Color(1.0, 0.95, 0.80, 0.42 * sin(q * PI) * a)
		for way in 2:
			var x1 := x + h * 0.030
			var x2 := x if way == 0 else x + h * 0.060
			draw_polygon(PackedVector2Array([Vector2(x1 + h * 0.03, top), Vector2(x2 + h * 0.03, top), Vector2(x2, low), Vector2(x1, low)]), PackedColorArray([white, Color(white, 0), Color(white, 0), white]))
	var font := _wide
	var from := h * 0.196 * k
	var wide := r.size.x - from - h * 0.039 * k
	var at := Vector2(r.position.x + from, r.position.y + r.size.y * 0.675)
	var px := int(h * 0.112 * k)
	while px > 12 and font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > wide:
		px -= 1
	at.y -= (h * 0.112 * k - px) * 0.34      # a smaller word stays in the middle
	draw_string(font, at + Vector2(0, h * 0.0025), word, HORIZONTAL_ALIGNMENT_CENTER, wide, px, Color(1.0, 0.84, 0.52, 0.75 * a))
	draw_string(font, at, word, HORIZONTAL_ALIGNMENT_CENTER, wide, px, Color(0.085, 0.045, 0.015, a))
	_watch(Vector2(r.position.x + h * 0.090 * k, r.get_center().y - h * 0.014 * k), 0.262 * k, a)
	if id != "go":
		_hit(r, id)


## The watch itself: it goes, and stands at 3:17 the moment you step out.
func _watch(c: Vector2, wide: float, a: float) -> void:
	var h := size.y
	var r := wide * h * 0.142
	var mid := c + Vector2(0, wide * h * 0.112)
	_glow(mid + Vector2(h * 0.006, h * 0.012), wide * 0.56, Color(0, 0, 0, 0.75 * a))
	_thing(LOOKS + "watch.webp", c, wide, Color(1.08, 1.05, 1.0, a))
	draw_circle(mid, r, Color(0.020, 0.024, 0.032, a), true, -1.0, true)
	draw_arc(mid, r, 0, TAU, 48, Color(0.80, 0.60, 0.32, a), h * 0.0022, true)
	var now := Time.get_time_dict_from_system()
	var full: float = now.hour * 3600.0 + now.minute * 60.0 + now.second if _gone < 0.0 else 3.0 * 3600.0 + 17.0 * 60.0
	for q: Array in [[full / 43200.0, 0.52, 0.0052, INK], [full / 3600.0, 0.82, 0.0036, INK], [full / 60.0, 0.88, 0.0018, GLOW]]:
		var d := Vector2.from_angle(TAU * float(q[0]) - PI / 2)
		draw_line(mid - d * r * 0.12, mid + d * r * q[1], Color(q[3], a), h * q[2], true)
	draw_circle(mid, h * 0.004, Color(GLOW, a), true, -1.0, true)
	draw_arc(mid, r * 0.86, PI * 1.08, PI * 1.55, 20, Color(1, 1, 1, 0.22 * a), h * 0.004, true)


func _dial(c: Vector2, r: float, hour: int, a: float) -> void:
	draw_arc(c, r, 0, TAU, 32, Color(COLD, 0.9 * a), size.y * 0.0026, true)
	var w: float = TAU * ((hour % 12) if hour < 13 else 3.28) / 12.0 - PI / 2
	draw_line(c, c + Vector2.from_angle(w) * r * 0.75, Color(COLD, a), size.y * 0.0030, true)


## The night that just ended: what it was worth, one after the other, into the ring.
func _tell(a: float) -> void:
	var h := size.y
	var n := _news
	var y := h * 0.330
	var out := a * (1.0 - smoothstep(TELLS_S - 0.8, TELLS_S, _tells))
	_glass(Rect2(_l - h * 0.012, h * 0.262, h * 0.43, h * 0.36), 0.020, out)
	_framed("card", Rect2(_l - h * 0.015, h * 0.259, h * 0.436, h * 0.366), 0.060, out)
	var big := tr_s("Survived") if n.up else tr_s("Place %d of %d") % [n.place, n.people]
	_say(Vector2(_l + h * 0.012, y), big, 0.056, Color(GLOW if n.up else INK, out * smoothstep(0.1, 0.6, _tells)), HORIZONTAL_ALIGNMENT_LEFT, -1, _bold)
	var i := 0
	for q: Array in [["lasted", tr_s("Time")], ["outlasted", tr_s("Outlasted")], ["shelter", tr_s("Last shelter")], ["won", tr_s("Last one in")], ["beaten", tr_s("Beaten")], ["cost", tr_s("Out early")]]:
		var v: int = n.parts[q[0]]
		if v == 0:
			continue
		var on := smoothstep(0.7 + i * 0.28, 1.1 + i * 0.28, _tells) * out
		var at := Vector2(_l + h * 0.014 + h * 0.02 * (1.0 - on), y + h * (0.052 + 0.040 * i))
		_say(at, q[1], 0.029, Color(INK, 0.85 * on))
		_say(at + Vector2(h * 0.28, 0), "%+d" % v, 0.030, Color(GLOW if v > 0 else COLD, on), HORIZONTAL_ALIGNMENT_RIGHT, h * 0.09, _bold)
		i += 1
	if int(n.get("kauri", 0)) > 0 or int(n.get("moti", 0)) > 0:
		var on := smoothstep(2.3, 2.8, _tells) * out
		var x := _l + h * 0.030
		for q: Array in [["kauri", int(n.get("kauri", 0))], ["moti", int(n.get("moti", 0))]]:
			if q[1] > 0:
				KvChestPage.coin(self, q[0], Vector2(x + h * 0.010, h * 0.592), 0.052 if q[0] == "kauri" else 0.042, on)
				_say(Vector2(x + h * 0.046, h * 0.605), "+%d" % q[1], 0.040, Color(1.0, 0.90, 0.66, on), HORIZONTAL_ALIGNMENT_LEFT, h * 0.12, _bold)
				x += h * 0.190
	if n.rose and _tells > 4.0:
		var k := smoothstep(4.0, 4.5, _tells) * (1.0 - smoothstep(TELLS_S - 0.9, TELLS_S, _tells))
		_say(Vector2(size.x * 0.2, h * 0.40), tr_s("LEVEL %d") % (int(n.level) + 1), 0.135 + 0.03 * (1.0 - k), Color(1.0, 0.86, 0.58, k), HORIZONTAL_ALIGNMENT_CENTER, size.x * 0.6, _wide)


# ---------------------------------------------------------------- the pages beside you

## Everything but My Story lies on the right half: you stay in the picture.
func _side(a: float) -> void:
	var h := size.y
	var x := maxf(size.x * 0.47, size.x - h * 1.18) + h * 0.10 * (1.0 - a)
	var up := position.y
	var all := maxf(h, get_viewport_rect().size.y if anchor_bottom >= 1.0 else h)
	_fade(Rect2(x - h * 0.16, -up, h * 0.16, all), Color(COAL, 0), Color(COAL, 0.88 * a), Color(COAL, 0.88 * a), Color(COAL, 0))
	_fade(Rect2(x, -up, size.x - x, all), Color(0.050, 0.060, 0.076, 0.90 * a), Color(0.050, 0.060, 0.076, 0.90 * a), Color(0.012, 0.015, 0.021, 0.95 * a), Color(0.012, 0.015, 0.021, 0.95 * a))
	_back(a)
	var id := page
	_glow(Vector2(x + h * 0.075, h * 0.085), 0.11, Color(1.0, 0.60, 0.22, 0.30 * a))
	_thing(KvFrames.file("face", home.story.frame.face) if page == "frames" else LOOKS + ("bench" if id == "wakes" else id) + ".webp", Vector2(x + h * 0.072, h * 0.082), 0.140 if id not in ["bench", "wakes"] else 0.170, Color(1.1, 1.1, 1.1, a))
	_say(Vector2(x + h * 0.165, h * 0.112), KvChestPage.look_word(str(home.purse.on.get(home.story.carry, ""))) if page == "wakes" else KvWreck.word(wreck.id) if page == "wreck" else page_word(page), 0.078, Color(1, 1, 1, a), HORIZONTAL_ALIGNMENT_LEFT, _r - x - h * (0.505 if page in ["bazaar", "wakes"] else 0.345 if page == "wreck" else 0.170), _wide)
	draw_line(Vector2(x, h * 0.160), Vector2(_r, h * 0.160), Color(GLOW, 0.25 * a), h * 0.0022, true)
	draw_line(Vector2(x, h * 0.160), Vector2(x + h * 0.36, h * 0.160), Color(GLOW, a), h * 0.0045, true)
	call("_page_" + page, Rect2(x, h * 0.19, _r - x, h * 0.77), a)


func _back(a: float) -> void:
	var h := size.y
	var c := Vector2(_l + h * 0.042, h * 0.095)
	_glass(Rect2(c - Vector2.ONE * h * 0.042, Vector2.ONE * h * 0.084), 0.018, a, _down == "back")
	_framed("slot_on" if _down == "back" else "slot", Rect2(c - Vector2.ONE * h * 0.045, Vector2.ONE * h * 0.090), 0.025, a)
	draw_polyline(PackedVector2Array([c + Vector2(h * 0.010, -h * 0.019), c + Vector2(-h * 0.011, 0), c + Vector2(h * 0.010, h * 0.019)]), Color(INK, a), h * 0.0055, true)
	_hit(Rect2(0, 0, c.x + h * 0.09, h * 0.20), "back")


func _card(r: Rect2, id: String, on: bool, a: float) -> void:
	_glass(r, 0.014, a, on or _down == id and id != "")
	if on:
		_framed("slot_on", r.grow(size.y * 0.003), 0.030, a)
	else:
		draw_polyline(_shut(_cut(r, 0.014)), Color(0.75, 0.80, 0.88, 0.16 * a), maxf(size.y * 0.0016, 1.0), true)
	if id != "":
		_hit(r, id)


## A small brass tag with the lamp that gives it.
func _lamp_tag(c: Vector2, lamp: int, a: float) -> void:
	var h := size.y
	var r := Rect2(c - Vector2(h * 0.044, h * 0.019), Vector2(h * 0.088, h * 0.038))
	draw_colored_polygon(_cut(r, 0.008), Color(0.03, 0.035, 0.045, 0.92 * a))
	draw_polyline(_shut(_cut(r, 0.008)), Color(GLOW, 0.7 * a), h * 0.0018, true)
	_flame(r.position + Vector2(h * 0.020, h * 0.020), h * 0.0115, a)
	_say(r.position + Vector2(h * 0.034, h * 0.0285), str(lamp), 0.028, Color(1.0, 0.86, 0.58, a), HORIZONTAL_ALIGNMENT_CENTER, h * 0.046, _bold)


## …and only the Gold Chest brings this one.
func _chest_tag(c: Vector2, a: float) -> void:
	var h := size.y
	var r := Rect2(c - Vector2(h * 0.030, h * 0.021), Vector2(h * 0.060, h * 0.042))
	var gold: Color = KvChestPage.METAL.gold
	draw_colored_polygon(_cut(r, 0.008), Color(0.03, 0.035, 0.045, 0.92 * a))
	draw_polyline(_shut(_cut(r, 0.008)), Color(gold, 0.8 * a), h * 0.0018, true)
	KvSigns.draw(self, "crate", c, h * 0.014, Color(gold, a))


## In the order of the lamps that give them; what lies in the Gold Chest comes last, and first once it's yours.
func _comes(k: String, i: int) -> int:
	return i + 100 * (KvTrail.lamp_of(k) if not KvSet.is_single(k) else -1 if home.story.has(k) else 99)


func _page_nights(r: Rect2, a: float) -> void:
	var h := size.y
	var s := home.story
	var i := 0
	for m: String in ["climb", "walk", "water"]:
		var big := m == "climb"
		var c := Rect2(r.position, Vector2(r.size.x, h * 0.300)) if big else Rect2(r.position + Vector2((i - 1) * (r.size.x + h * 0.016) * 0.5, h * 0.316), Vector2((r.size.x - h * 0.016) * 0.5, h * 0.200))
		_painting(_pic(LOOKS + "m_%s.webp" % m), c, 0.022, Color(1, 1, 1, a) if mode == m else Color(0.62, 0.64, 0.70, a), Vector2(0.5, 0.40))
		_fade(Rect2(c.position + Vector2(h * 0.004, c.size.y * 0.35), Vector2(c.size.x - h * 0.008, c.size.y * 0.65 - h * 0.022)), Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0, 0, 0, 0.85 * a), Color(0, 0, 0, 0.85 * a))
		_framed("slot_on" if mode == m else "slot", c.grow(h * 0.003), 0.032, a)
		_say(Vector2(c.position.x + h * 0.030, c.end.y - h * 0.068), mode_words(m)[0], 0.062 if big else 0.044, Color(1, 1, 1, a), HORIZONTAL_ALIGNMENT_LEFT, c.size.x - h * 0.06, _wide)
		_say(Vector2(c.position.x + h * 0.030, c.end.y - h * 0.032), mode_words(m)[1], 0.027 if big else 0.023, Color(INK, 0.92 * a), HORIZONTAL_ALIGNMENT_LEFT, c.size.x - h * 0.06)
		_hit(c, "mode:" + m)
		i += 1
	var y := r.position.y + h * 0.620       # the next levels and their weather
	draw_line(Vector2(r.position.x + h * 0.05, y), Vector2(r.end.x - h * 0.05, y), Color(GLOW, 0.35 * a), h * 0.0035, true)
	for j in 5:
		var level := maxi(s.level - 1, 1) + j
		var c := Vector2(lerpf(r.position.x + h * 0.070, r.end.x - h * 0.070, j / 4.0), y)
		var mine := level == s.level
		if mine:
			_glow(c, 0.095, Color(1.0, 0.58, 0.18, 0.7 * a))
		_medal(c, 0.118 if mine else 0.086, str(level), a if level <= s.level else 0.60 * a)
		var kinds := KvNightKind.of(level)
		for k in kinds.size():
			KvSigns.draw(self, KINDS[kinds[k]], c + Vector2((k - (kinds.size() - 1) * 0.5) * h * 0.040, h * 0.092), h * 0.016, Color(COLD, a))


func _page_trunk(r: Rect2, a: float) -> void:
	var h := size.y
	var s := home.story
	var sets := KvSet.SETS.keys().filter(func(k: String) -> bool: return home.purse.owned.has("set/" + k))
	if sets.is_empty() and _slot == "set":
		_slot = "who"
	var rows := ["who"] + (["set"] if sets else []) + KvWardrobe.SLOTS
	var finger := FINGER * dp(size)
	var in_row := rows.size() if r.size.x / rows.size() >= finger else ceili(rows.size() / 2.0)      # two rows on most phones
	var tab := Vector2(r.size.x / in_row, maxf(h * 0.118, finger - h * 0.008))
	for i in rows.size():                    # what you have on, one after the other
		var slot: String = rows[i]
		var c := Rect2(r.position + Vector2((i % in_row) * tab.x, (i / in_row) * (tab.y + h * 0.008)), Vector2(tab.x - h * 0.008, tab.y))
		_card(c, "slot:" + slot, _slot == slot, a)
		var on: String = "who_" + s.who if slot == "who" else str(home.purse.on.get("set", "")) if slot == "set" else in_slot(slot)
		if slot == "set":
			var up: String = on if on != "" else str(sets[0])
			_thing(KvWreckPage.DIR + "set_" + up + ".webp", c.get_center() + Vector2(0, -h * 0.012), minf(0.034, c.size.x / h * 0.9), Color(1.1, 1.1, 1.1, a) if on != "" else Color(0.10, 0.12, 0.16, 0.75 * a))
		elif on != "":
			_thing(THINGS + on + ".webp", c.get_center() + Vector2(0, -h * 0.012), minf(0.080, c.size.x / h * 0.9), Color(1.1, 1.1, 1.1, a))
		else:                                # the shadow of what could be there
			_thing(THINGS + str(KvWardrobe.in_slot(slot)[0]) + ".webp", c.get_center() + Vector2(0, -h * 0.012), minf(0.070, c.size.x / h * 0.8), Color(0.10, 0.12, 0.16, 0.75 * a))
		_say(Vector2(c.position.x, c.end.y - h * 0.012), slot_word(slot), 0.022, Color(1, 1, 1, (1.0 if _slot == slot else 0.66) * a), HORIZONTAL_ALIGNMENT_CENTER, c.size.x)
	if in_row < rows.size():
		tab.y = tab.y * 2.0 + h * 0.008
	if _slot == "set":
		_sets(Rect2(r.position + Vector2(0, tab.y + h * 0.020), r.size - Vector2(0, tab.y + h * 0.020)), sets, a)
		return
	var all: Array = KvBody.PLAYERS if _slot == "who" else KvWardrobe.in_slot(_slot) + KvSet.singles(_slot)
	all = all.duplicate()
	if _slot != "who":
		var at := all.duplicate()
		all.sort_custom(func(x: String, y: String) -> bool: return _comes(x, at.find(x)) < _comes(y, at.find(y)))
	var many := 3 if all.size() <= 6 else 4 if all.size() <= 12 else 5
	var lines := ceili(all.size() / float(many))
	var gap := h * 0.012
	var box := Vector2((r.size.x - gap * (many - 1)) / many, minf((r.size.y - tab.y - h * 0.02 - gap * (lines - 1)) / maxi(lines, 1), h * 0.300))
	for i in all.size():
		var k: String = all[i]
		var c := Rect2(r.position + Vector2((i % many) * (box.x + gap), tab.y + h * 0.020 + (i / many) * (box.y + gap)), box)
		var mine: bool = _slot == "who" or s.has(k)
		var on: bool = k == s.who if _slot == "who" else in_slot(_slot) == k
		_card(c, "put:%s:%s" % [_slot, k], on, a)
		var mid := c.get_center() + Vector2(0, -h * 0.014 if _slot != "who" else 0.0)
		_glow(mid, minf(box.x, box.y) / h * 0.52, Color(1.0, 0.66, 0.34, 0.26 * a) if mine else Color(0.4, 0.5, 0.7, 0.14 * a))
		var wide := minf(box.x / h * 0.92, box.y / h * (0.80 if _slot != "who" else 0.98))
		_thing(THINGS + ("who_" if _slot == "who" else "") + k + ".webp", mid, wide, Color(1.15, 1.13, 1.10, a) if mine else Color(0.42, 0.46, 0.54, a))
		if _slot != "who":
			_say(Vector2(c.position.x + h * 0.006, c.end.y - h * 0.014), piece_word(k), 0.026, Color(1, 1, 1, (1.0 if mine else 0.66) * a), HORIZONTAL_ALIGNMENT_CENTER, c.size.x - h * 0.012)
		if not mine and KvSet.is_single(k):
			_chest_tag(mid, a)
		elif not mine:
			_lamp_tag(mid, KvTrail.lamp_of(k), a)
		if on:
			_tick(Vector2(c.end.x - h * 0.028, c.position.y + h * 0.028), a)


## The whole outfits that are yours. The same touch takes one off again.
func _sets(r: Rect2, sets: Array, a: float) -> void:
	var h := size.y
	var many := maxi(sets.size(), 2)
	var gap := h * 0.012
	var box := Vector2(minf((r.size.x - gap * (many - 1)) / many, h * 0.420), r.size.y)
	for i in sets.size():
		var k: String = sets[i]
		var c := Rect2(r.position + Vector2(i * (box.x + gap), 0), box)
		var on := str(home.purse.on.get("set", "")) == k
		_card(c, "put:set:" + k, on, a)
		_glow(c.get_center(), box.x / h * 0.6, Color(KvChestPage.TINT[3], 0.34 * a))
		_thing(KvWreckPage.DIR + "set_" + k + ".webp", c.get_center() - Vector2(0, h * 0.020), minf(box.x / h * 0.9, box.y / h * 0.33), Color(1.15, 1.15, 1.15, a))
		_say(Vector2(c.position.x + h * 0.006, c.end.y - h * 0.018), KvChestPage.look_word(k), 0.036, Color(1, 1, 1, a), HORIZONTAL_ALIGNMENT_CENTER, c.size.x - h * 0.012, _bold)
		if on:
			_tick(Vector2(c.end.x - h * 0.028, c.position.y + h * 0.028), a)


## Everything that can stand round you: three kinds, twelve sets, and what each still needs.
func _page_frames(r: Rect2, a: float) -> void:
	var h := size.y
	var s := home.story
	_player(Rect2(r.position + Vector2((r.size.x - h * 0.415) * 0.5, 0), Vector2(h * 0.415, h * 0.187)), s.level, s.ring, KvEmbers.needs(s.level), a)
	var tab := (r.size.x - h * 0.020) / 3.0
	for i in 3:
		var k: String = KvFrames.KINDS[i]
		var c := Rect2(r.position + Vector2(i * (tab + h * 0.010), h * 0.200), Vector2(tab, h * 0.126))
		_card(c, "kind:" + k, _kind == k, a)
		_say(Vector2(c.position.x, c.position.y + h * 0.080), KvFrames.kind_word(k), 0.040, Color(1, 1, 1, (1.0 if _kind == k else 0.7) * a), HORIZONTAL_ALIGNMENT_CENTER, tab, _bold)
	var across := 4
	var lines := ceili(KvFrames.SETS.size() / float(across))
	var gap := h * 0.010
	var top := h * 0.336
	var box := Vector2((r.size.x - gap * (across - 1)) / across, (r.size.y - top - gap * (lines - 1)) / lines)
	var i := 0
	for set_: String in KvFrames.SETS:
		var c := Rect2(r.position + Vector2((i % across) * (box.x + gap), top + (i / across) * (box.y + gap)), box)
		var mine := KvFrames.has(s, _kind, set_)
		var on: bool = s.frame[_kind] == set_
		var tint := Color(1, 1, 1, a) if mine else Color(0.66, 0.70, 0.78, a)
		_card(c, "frame:%s:%s" % [_kind, set_], on, a)
		var tall := box.y - h * 0.044
		var mid := Vector2(c.get_center().x, c.position.y + h * 0.006 + tall * 0.5)
		var t := _pic(KvFrames.file(_kind, set_))
		if _kind == "card":
			_nine(t, Rect2(mid - Vector2(tall * 0.72, tall * 0.46), Vector2(tall * 1.44, tall * 0.92)), 0.034, tint)
		else:
			var w := minf(tall * t.get_width() / t.get_height(), box.x - h * 0.012)
			var p := Vector2(w, w * t.get_height() / t.get_width())
			draw_texture_rect(t, Rect2(mid - p * 0.5, p), false, tint)
		if mine:
			_say(Vector2(c.position.x + h * 0.006, c.end.y - h * 0.013), KvFrames.word(set_), 0.025, Color(1, 1, 1, a), HORIZONTAL_ALIGNMENT_CENTER, c.size.x - h * 0.012)
		else:
			var p := KvFrames.progress(s, _kind, set_)
			_say(Vector2(c.position.x + h * 0.006, c.end.y - h * 0.021), KvFrames.goal(_kind, set_), 0.022, Color(1.0, 0.86, 0.60, a), HORIZONTAL_ALIGNMENT_CENTER, c.size.x - h * 0.012)
			_bar(Rect2(c.position.x + h * 0.016, c.end.y - h * 0.0155, c.size.x - h * 0.032, h * 0.009), float(p[0]) / p[1], a)
		if on:
			_tick(Vector2(c.end.x - h * 0.022, c.position.y + h * 0.022), a)
		i += 1


func _tick(c: Vector2, a: float) -> void:
	var h := size.y
	draw_circle(c, h * 0.016, Color(0.95, 0.60, 0.16, a), true, -1.0, true)
	draw_polyline(PackedVector2Array([c + Vector2(-0.007, 0.0) * h, c + Vector2(-0.002, 0.006) * h, c + Vector2(0.008, -0.006) * h]), Color(0.08, 0.05, 0.02, a), h * 0.0038, true)


## Everything one can carry: guns first.
static func arms() -> Array:
	var all: Array = KvArms.KINDS.keys()
	return all.filter(func(k: String) -> bool: return KvGuns.is_gun(k)) + all.filter(func(k: String) -> bool: return not KvGuns.is_gun(k))


func _page_bench(r: Rect2, a: float) -> void:
	var h := size.y
	var s := home.story
	var all := arms()
	var gap := h * 0.012
	var lines := ceili(all.size() / 2.0)
	var strip := h * 0.128 if KvGuns.is_gun(s.carry) else 0.0
	if strip > 0.0:
		_looks(Rect2(r.position.x, r.end.y - strip + h * 0.012, r.size.x, strip - h * 0.012), s.carry, a)
	var seen := clampi(floori((r.size.y - strip) / maxf(FINGER * dp(size), h * 0.085)), 1, lines)      # rows a finger can hit; the rest is rolled in
	_roll_most = lines - seen
	_row_h = (r.size.y - strip) / seen
	if _roll_most > 0:
		r.size.x -= h * 0.018
		var all_h := _row_h * seen - gap
		draw_rect(Rect2(r.end.x + h * 0.012, r.position.y, h * 0.005, all_h), Color(INK, 0.12 * a))
		draw_rect(Rect2(r.end.x + h * 0.012, r.position.y + all_h * minf(_roll, _roll_most) / lines, h * 0.005, all_h * seen / lines), Color(GLOW, 0.85 * a))
	var whole := a
	var box := Vector2((r.size.x - gap) * 0.5, _row_h - gap)
	for i in all.size():
		var k: String = all[i]
		var line := i / 2 - minf(_roll, _roll_most)
		a = whole * (1.0 - clampf(maxf(-line, line - seen + 1) * 2.5, 0.0, 1.0))      # fades where the list ends
		if a <= 0.0:
			continue
		var c := Rect2(r.position + Vector2((i % 2) * (box.x + gap), line * _row_h), box)
		var on := s.carry == k
		_card(c, "carry:" + k, on, a)
		var mid := Vector2(c.position.x + c.size.x * 0.66, c.get_center().y - h * 0.012)
		_glow(mid, 0.13, Color(1.0, 0.66, 0.34, 0.24 * a))
		var pic := _pic(THINGS + "arm_" + k + ".webp")
		var slim := pic.get_width() / float(pic.get_height()) if pic else 1.0      # a pistol is as high as it is wide
		_thing(THINGS + "arm_" + k + ".webp", mid, minf(box.x / h * 0.52, box.y / h * minf(1.75, slim * 0.98)), Color(1.35, 1.32, 1.28, a))
		_say(Vector2(c.position.x + h * 0.020, c.end.y - h * 0.020), arm_word(k), 0.034, Color(1, 1, 1, a), HORIZONTAL_ALIGNMENT_LEFT, c.size.x * 0.66, _bold)
		var n := int(s.arms.get(k, 0))
		KvSigns.draw(self, "fight", Vector2(c.end.x - h * 0.070, c.end.y - h * 0.032), h * 0.013, Color(GLOW, (0.95 if n > 0 else 0.35) * a))
		_say(Vector2(c.end.x - h * 0.052, c.end.y - h * 0.020), str(n), 0.030, Color(INK, (1.0 if n > 0 else 0.45) * a), HORIZONTAL_ALIGNMENT_LEFT, h * 0.045, _bold)
		if on:
			_tick(Vector2(c.end.x - h * 0.028, c.position.y + h * 0.028), a)


## What this gun can wear: as it was made, and every look you own for it. You hold it, so you see it at once.
func _looks(r: Rect2, gun: String, a: float) -> void:
	var h := size.y
	var mine: Array = home.purse.owned.keys().filter(func(id: String) -> bool: return id.begins_with(gun + "/")).map(func(id: String) -> String: return id.get_slice("/", 1))
	mine.sort_custom(func(x: String, y: String) -> bool: return KvSeaChests.grade(gun + "/" + x) > KvSeaChests.grade(gun + "/" + y))
	mine.push_front("")
	var many := 3
	_look_from = clampi(_look_from, 0, maxi(mine.size() - many, 0))
	var side := maxf(h * 0.050, FINGER * dp(size)) if mine.size() > many else 0.0
	var w := (r.size.x - side * 2.0) / many
	for i in mini(many, mine.size() - _look_from):
		var look: String = mine[_look_from + i]
		var c := Rect2(r.position.x + side + i * w + h * 0.005, r.position.y, w - h * 0.010, r.size.y)
		var on: bool = str(home.purse.on.get(gun, "")) == look
		var g := KvSeaChests.grade(gun + "/" + look)
		_card(c, "look:%s:%s" % [gun, look], on, a)
		var t := KvGunLook.table(look)
		if g == 3:
			var d: Dictionary = KvLiving.KINDS[look].designs[KvWakings.shape_of(home.purse, gun + "/" + look)]
			t = {"a": d.metal_c, "b": d.enamel_c, "c": d.light_c}
		var q := Rect2(c.position + Vector2(h * 0.012, h * 0.012), Vector2(c.size.x - h * 0.024, c.size.y * 0.42))
		for j in 3:                          # its three colours, brushed on beside each other
			var tint := Color(str(t.get(["a", "b", "c"][j], ["5a5d64", "33261c", "20242a"][j])))
			var x := q.position.x + q.size.x * j / 3.0
			var lean := h * 0.012
			draw_colored_polygon(PackedVector2Array([Vector2(x + lean * float(j > 0), q.position.y), Vector2(x + q.size.x / 3.0 + lean * float(j < 2), q.position.y), Vector2(x + q.size.x / 3.0 - lean * float(j < 2), q.end.y), Vector2(x - lean * float(j > 0), q.end.y)]), Color(tint.lightened(0.10), a))
		_say(Vector2(c.position.x + h * 0.008, c.end.y - h * 0.018), KvChestPage.look_word(look), 0.028, Color(Color.WHITE if g < 0 else KvChestPage.TINT[g].lerp(Color.WHITE, 0.5), a), HORIZONTAL_ALIGNMENT_CENTER, c.size.x - h * 0.016, _bold)
		if on and g == 3:                    # touch it again: its powers
			_flame(Vector2(c.end.x - h * 0.020, c.end.y - h * 0.026), h * 0.012, a)
		if home.purse.fresh.has(gun + "/" + look) or KvWakings.due(home.purse, gun + "/" + look) > 0:
			_new(Vector2(c.end.x - h * 0.012, c.position.y + h * 0.012), a)
	if side > 0.0:
		for way: int in [-1, 1]:
			var c := Vector2(r.position.x + side * 0.5 if way < 0 else r.end.x - side * 0.5, r.get_center().y)
			var can := _look_from > 0 if way < 0 else _look_from < mine.size() - many
			draw_polyline(PackedVector2Array([c + Vector2(-h * 0.008 * way, -h * 0.018), c + Vector2(h * 0.008 * way, 0), c + Vector2(-h * 0.008 * way, h * 0.018)]), Color(GLOW, a if can else 0.25 * a), h * 0.0045, true)
			_hit(Rect2(r.position.x if way < 0 else r.end.x - side, r.position.y, side, r.size.y), "looks:%d" % way)


func _page_wakes(r: Rect2, a: float) -> void:
	wakes.draw(r, a)


func _page_wreck(r: Rect2, a: float) -> void:
	wreck.draw(r, a)


func _page_bazaar(r: Rect2, a: float) -> void:
	bazaar.draw(r, a)


func _page_tide(r: Rect2, a: float) -> void:
	var h := size.y
	var s := home.story
	var c := Vector2(r.position.x + minf(h * 0.300, r.size.x * 0.5), r.position.y + h * 0.330)
	var clock := KvEmbers.clock(s.tide_embers)
	_ring(c, h * 0.262, 1.0 if clock.top else (float(clock.hour) + clock.next) / 13.0, a)
	for i in range(1, 13):
		var d := Vector2.from_angle(TAU * i / 13.0 - PI / 2)
		var on: bool = i <= clock.hour
		_say(c + d * h * 0.212 + Vector2(-h * 0.03, h * 0.013), str(i), 0.036, Color(GLOW if on else INK, (1.0 if on else 0.34) * a), HORIZONTAL_ALIGNMENT_CENTER, h * 0.06, _bold)
	_say(c + Vector2(-h * 0.04, -h * 0.200), "3:17", 0.030, Color(GLOW if clock.top else INK, (1.0 if clock.top else 0.34) * a), HORIZONTAL_ALIGNMENT_CENTER, h * 0.08, _bold)
	_say(c + Vector2(-h * 0.16, h * 0.005), hour_word(13 if clock.top else clock.hour), 0.066, Color(INK, a), HORIZONTAL_ALIGNMENT_CENTER, h * 0.32, _bold)
	_flame(c + Vector2(-h * 0.055, h * 0.048), h * 0.015, a)
	_say(c + Vector2(-h * 0.030, h * 0.058), str(s.tide_embers), 0.032, Color(INK, 0.85 * a))
	var beside := r.size.x > h * 0.80        # on a folding phone they stand below the clock
	var x := r.position.x + h * (0.640 if beside else 0.020)
	var w := r.end.x - x if beside else r.size.x / 3.0 - h * 0.010
	var y := r.position.y + h * (0.10 if beside else 0.640)
	for q: Array in [[tr_s("Season"), str(s.tide)], [tr_s("Days left"), str(KvEmbers.tide_left_days(Time.get_unix_time_from_system()))], [tr_s("Best"), hour_word(s.tide_best)]]:
		_card(Rect2(x - h * 0.020, y - h * 0.040, w + h * (0.020 if beside else 0.0), h * 0.128), "", false, a)
		_say(Vector2(x, y), q[0], 0.026, Color(GLOW, 0.9 * a), HORIZONTAL_ALIGNMENT_LEFT, w - h * 0.02)
		_say(Vector2(x, y + h * 0.062), q[1], 0.058, Color(1, 1, 1, a), HORIZONTAL_ALIGNMENT_LEFT, w - h * 0.02, _wide)
		if beside:
			y += h * 0.142
		else:
			x += w + h * 0.010
	_say(Vector2(r.position.x, r.end.y - h * (0.060 if beside else 0.004)), tr_s("Every night's Embers move the hand"), 0.027, Color(INK, 0.66 * a), HORIZONTAL_ALIGNMENT_LEFT, r.size.x)


func _page_trail(r: Rect2, a: float) -> void:
	var h := size.y
	var s := home.story
	var lit := KvTrail.lit(s.tide_embers)
	var across := 12
	var step := Vector2(r.size.x / across, h * 0.122)
	var last := Vector2.INF
	for i in KvTrail.LAMPS:
		var row := i / across
		var col := i % across if row % 2 == 0 else across - 1 - i % across      # the street winds
		var p := r.position + Vector2((col + 0.5) * step.x, h * 0.035 + row * step.y + sin(col * 1.3 + row) * h * 0.010)
		if last.is_finite():
			draw_line(last, p, Color(GLOW if i < lit else INK, (0.50 if i < lit else 0.14) * a), h * 0.0030, true)
		last = p
	for i in KvTrail.LAMPS:
		var row := i / across
		var col := i % across if row % 2 == 0 else across - 1 - i % across
		var p := r.position + Vector2((col + 0.5) * step.x, h * 0.035 + row * step.y + sin(col * 1.3 + row) * h * 0.010)
		var on := i < lit
		var gift: String = KvTrail.GIVES.get(i + 1, "")
		if gift != "":
			var b := Rect2(p - Vector2.ONE * h * 0.038, Vector2.ONE * h * 0.076)
			_glass(b, 0.012, a, on)
			if KvFireside.SKIES.has(gift):
				_painting(_pic(KvCove.DIR + KvFireside.SKIES[gift].file + "_card.webp"), b.grow(-h * 0.003), 0.012, Color(1, 1, 1, a) if on else Color(0.6, 0.62, 0.68, a), Vector2(0.65, 0.4))
			else:
				_thing(THINGS + gift + ".webp", p, 0.066, Color(1.15, 1.12, 1.08, a) if on else Color(0.62, 0.66, 0.74, a))
			_framed("slot_on" if on else "slot", b.grow(h * 0.002), 0.021, a)
		else:
			if on:
				draw_circle(p, h * (0.017 + 0.002 * sin(_t * 3.0 + i)), Color(GLOW, 0.24 * a), true, -1.0, true)
			draw_circle(p, h * 0.0085, Color(1.0, 0.84, 0.50, a) if on else Color(INK, 0.26 * a), true, -1.0, true)
	var y := r.position.y + h * 0.690
	_say(Vector2(r.position.x, y), tr_s("%d of %d lamps") % [lit, KvTrail.LAMPS], 0.036, Color(INK, a), HORIZONTAL_ALIGNMENT_LEFT, r.size.x, _bold)
	var next := KvTrail.next(s.tide_embers)
	if not next.is_empty():
		_say(Vector2(r.position.x, y + h * 0.046), tr_s("Next: %s at lamp %d") % [KvTrail.word(next[1]), next[0]], 0.028, Color(GLOW, 0.95 * a), HORIZONTAL_ALIGNMENT_LEFT, r.size.x)


func _page_sky(r: Rect2, a: float) -> void:
	var h := size.y
	var s := home.story
	var i := 0
	for k: String in KvFireside.SKIES:
		var v: Dictionary = KvFireside.SKIES[k]
		var c := Rect2(r.position + Vector2((i % 2) * (r.size.x + h * 0.02) * 0.5, (i / 2) * h * 0.350), Vector2(r.size.x * 0.5 - h * 0.012, h * 0.325))
		var mine := s.has(k)
		var dim := 1.0 if mine else 0.45
		var pic := _pic(KvCove.DIR + v.file + "_card.webp")
		_painting(pic, c, 0.022, Color(dim, dim, dim, a), Vector2(0.55, 0.45))
		_fade(Rect2(c.position.x + h * 0.004, c.end.y - h * 0.112, c.size.x - h * 0.008, h * 0.09), Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0, 0, 0, 0.7 * a), Color(0, 0, 0, 0.7 * a))
		_framed("slot_on" if s.sky == k else "slot", c.grow(h * 0.003), 0.032, a)
		_say(Vector2(c.position.x + h * 0.026, c.end.y - h * 0.034), sky_word(k), 0.040, Color(INK, a), HORIZONTAL_ALIGNMENT_LEFT, c.size.x - h * 0.04, _bold)
		if not mine:
			_lamp_tag(c.get_center(), KvTrail.lamp_of(k), a)
		_hit(c, "sky:" + k)
		i += 1


# ---------------------------------------------------------------- My Story

func _story(a: float) -> void:
	var h := size.y
	var s := home.story
	var wide := minf(size.x * 0.60, h * 1.30)
	var slide := -h * 0.25 * (1.0 - a)
	var above := position.y
	var high := maxf(h, get_viewport_rect().size.y if anchor_bottom >= 1.0 else h)
	_fade(Rect2(slide, -above, wide, high), Color(0.050, 0.060, 0.076, 0.88 * a), Color(0.050, 0.060, 0.076, 0.86 * a), Color(0.012, 0.015, 0.021, 0.86 * a), Color(0.012, 0.015, 0.021, 0.94 * a))
	_fade(Rect2(slide + wide, -above, h * 0.24, high), Color(COAL, 0.86 * a), Color(COAL, 0), Color(COAL, 0), Color(COAL, 0.86 * a))
	var x := _l + slide
	var end := slide + wide
	var card := Rect2(x, h * 0.034, end - x - h * 0.014, h * 0.232)
	_player(card, s.level, s.ring, KvEmbers.needs(s.level), a)
	var u := card.size.y / 0.212
	var pen := card.position + Vector2(0.480, 0.052) * u
	KvSigns.draw(self, "write", pen, h * 0.017, Color(GLOW, a if _pen == null else 0.0))
	_hit(Rect2(card.position.x + 0.21 * u, card.position.y, 0.30 * u, 0.09 * u), "name")
	_hit(Rect2(card.position, Vector2(0.20 * u, card.size.y)), "page:frames")
	var more := Rect2(card.end.x - h * 0.238, card.position.y + h * 0.062, h * 0.212, h * 0.146)
	_card(more, "page:frames", false, a)
	draw_texture_rect(_pic(KvFrames.file("face", "gold")), Rect2(more.position + Vector2(h * 0.010, h * 0.012), Vector2.ONE * h * 0.086), false, Color(1, 1, 1, a))
	_say(more.position + Vector2(h * 0.104, h * 0.066), "%d/%d" % [KvFrames.many(s), KvFrames.SETS.size() * 3], 0.036, Color(1, 1, 1, a), HORIZONTAL_ALIGNMENT_LEFT, h * 0.10, _bold)
	_say(more.position + Vector2(0, h * 0.130), page_word("frames"), 0.030, Color(GLOW, a), HORIZONTAL_ALIGNMENT_CENTER, more.size.x, _bold)
	if _has_new(true):
		_new(more.position + Vector2(more.size.x - h * 0.008, h * 0.008), a)
	var each := s.beaten_each()
	var all := [[str(s.n.nights), tr_s("Nights")], [str(s.n.survived), tr_s("Survived")], [str(s.n.won), tr_s("Last one in")], ["%.2f" % each, tr_s("Beaten per loss")],
		[str(s.n.beaten), tr_s("Beaten")], [str(s.n.best_beaten), tr_s("Most in a night")], ["%d%%" % roundi(s.aim_share() * 100.0), tr_s("Shots that hit")], [str(s.n.heads), tr_s("Head hits")],
		["%d%%" % roundi(100.0 * s.n.survived / maxf(s.n.nights, 1.0)), tr_s("Survival")], [str(s.n.best_place) if s.n.best_place > 0 else "-", tr_s("Best place")], [_long(s.n.seconds), tr_s("Time outside")], [arm_word(s.best_arm()) if s.best_arm() != "" else "-", tr_s("Best with")]]
	var w := (end - x) / 4.0
	for i in all.size():
		var p := Vector2(x + (i % 4) * w, h * 0.285 + (i / 4) * h * 0.150)
		var show_ := smoothstep(0.03 * i, 0.03 * i + 0.6, _in)
		_card(Rect2(p, Vector2(w - h * 0.014, h * 0.136)), "", false, a * show_)
		_say(p + Vector2(h * 0.018, h * 0.070), all[i][0], 0.050, Color(GLOW if i in [1, 3] else INK, a * show_), HORIZONTAL_ALIGNMENT_LEFT, w - h * 0.04, _bold)
		_say(p + Vector2(h * 0.018, h * 0.112), all[i][1], 0.024, Color(INK, 0.66 * a * show_), HORIZONTAL_ALIGNMENT_LEFT, w - h * 0.04)
	_say(Vector2(x, h * 0.795), tr_s("Last nights"), 0.026, Color(INK, 0.66 * a))
	for i in 14:                             # a lamp for each: it burns if you came through
		var p := Vector2(x + h * 0.028 + i * (end - x - h * 0.05) / 13.6, h * 0.862)
		if i >= s.today.size():
			draw_arc(p, h * 0.020, 0, TAU, 32, Color(INK, 0.12 * a), h * 0.002, true)
			continue
		var up: bool = s.today[i][1]
		if up:
			draw_circle(p, h * 0.034, Color(GLOW, 0.20 * a), true, -1.0, true)
		draw_circle(p, h * 0.021, Color(GLOW, a) if up else Color(0.16, 0.18, 0.20, a), true, -1.0, true)
		_say(p + Vector2(-h * 0.03, h * 0.066), str(s.today[i][0]), 0.023, Color(INK, 0.7 * a), HORIZONTAL_ALIGNMENT_CENTER, h * 0.06)
	var n := Vector2(end + h * 0.055, h * 0.50)
	var go := 0.5 + 0.5 * sin(_t * 1.8)
	_disc(n, h * 0.046, a, _down == "back")
	draw_polyline(PackedVector2Array([n + Vector2(h * 0.008 - h * 0.004 * go, -h * 0.019), n + Vector2(-h * 0.013 - h * 0.004 * go, 0), n + Vector2(h * 0.008 - h * 0.004 * go, h * 0.019)]), Color(INK, a), h * 0.0050, true)
	_hit(Rect2(n - Vector2.ONE * h * 0.085, Vector2.ONE * h * 0.17), "back")


static func _long(s: int) -> String:
	return "%d:%02d" % [s / 3600, (s / 60) % 60]
