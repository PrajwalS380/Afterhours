class_name StreetPrint
extends RefCounted
## Everything printed or painted on the streets' walls (C-07, D-3009): ten posters, eight painted shutter names and two
## painted wall adverts on ONE sheet that is drawn in code when a map is built (no image files). All of it is made up:
## films that don't exist, coaching classes, a room for rent. No people, no phone numbers, no parties, no betting.
## The sheet is drawn at twice its size and halved, so letters have soft edges, and it carries smaller copies of
## itself (mipmaps), so a poster across the road turns into calm colour instead of glittering.

const SIZE := 1024                       ## px of the finished sheet
const POSTER := Vector2i(204, 256)       ## one poster; five to a row, two rows
const POSTERS := 10
const ADS := 2                           ## 512 × 256 px each
const NAMES := 8                         ## 512 × 64 px each, two columns
const SHADER := preload("res://game/art/shaders/street_print.gdshader")

const PAPER := Color(0.86, 0.83, 0.74)
const INK := Color(0.1, 0.09, 0.09)

static var _tex: ImageTexture
static var _mat: ShaderMaterial
static var _fonts := {}


## Where poster `i` is on the sheet (0–1).
static func poster_uv(i: int) -> Rect2:
	return Rect2(Vector2(i % 5 * POSTER.x, i / 5 * POSTER.y) / SIZE, Vector2(POSTER) / SIZE)


static func ad_uv(i: int) -> Rect2:
	return Rect2(Vector2(i * 512, 512) / SIZE, Vector2(512, 256) / SIZE)


## Painted name `i`: row by row under the adverts (shutter.gdshader works these out itself).
static func name_uv(i: int) -> Rect2:
	return Rect2(Vector2(i % 2 * 512, 768 + i / 2 * 64) / SIZE, Vector2(512, 64) / SIZE)


## How big poster `i` hangs on a wall, in metres.
static func poster_size(i: int) -> Vector2:
	var w: float = [0.58, 0.58, 0.52, 0.4, 0.4, 0.3, 0.32, 0.46, 0.4, 0.3][i % POSTERS]
	return Vector2(w, w * POSTER.y / POSTER.x)


static func material() -> ShaderMaterial:
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = SHADER
		_mat.set_shader_parameter("sheet", texture())
		_mat.set_shader_parameter("grain_tex", PartKit.grain_texture())
	return _mat


static func texture() -> ImageTexture:
	if _tex == null:
		_tex = ImageTexture.create_from_image(draw())
	return _tex


## The whole sheet.
static func draw() -> Image:
	var im := Image.create_empty(SIZE * 2, SIZE * 2, false, Image.FORMAT_RGBA8)
	for i in POSTERS:
		_poster(im, i, Rect2i(Vector2i(i % 5 * POSTER.x, i / 5 * POSTER.y) * 2, POSTER * 2))
	_ads(im)
	var names := ["SHAH BROTHERS", "MEHTA & SONS", "NO PARKING", "MONDAY CLOSED", "SINCE 1962", "WHOLESALE & RETAIL",
		"D'COSTA STORES", "KALAPUR TRADERS"]
	for i in NAMES:
		var r := Rect2i(i % 2 * 1024, 1536 + i / 2 * 128, 1024, 128)
		im.fill_rect(r, Color(1, 1, 1, 0))
		_line(im, names[i], Rect2i(r.position + Vector2i(30, 16), r.size - Vector2i(60, 32)), Color(1, 1, 1, 1))
	_fonts.clear()
	im.resize(SIZE, SIZE, Image.INTERPOLATE_BILINEAR)
	im.fix_alpha_edges()
	im.generate_mipmaps()
	return im


static func _poster(im: Image, i: int, r: Rect2i) -> void:
	var at := func(x: float, y: float, w: float, h: float) -> Rect2i:
		return Rect2i(r.position + Vector2i(int(x * r.size.x), int(y * r.size.y)), Vector2i(int(w * r.size.x), int(h * r.size.y)))
	match i:
		0:                                        # a film: a ferry under a low sun
			_fade(im, r, Color(0.1, 0.13, 0.3), Color(0.85, 0.4, 0.14))
			_disc(im, r, 0.5, 0.52, 0.24, Color(0.97, 0.78, 0.35))
			im.fill_rect(at.call(0, 0.62, 1, 0.38), Color(0.06, 0.1, 0.17))
			im.fill_rect(at.call(0.2, 0.56, 0.6, 0.06), Color(0.04, 0.05, 0.08))
			im.fill_rect(at.call(0.3, 0.5, 0.34, 0.06), Color(0.04, 0.05, 0.08))
			im.fill_rect(at.call(0.52, 0.42, 0.06, 0.08), Color(0.04, 0.05, 0.08))
			for k in 7:
				im.fill_rect(at.call(0.5 - 0.2 + 0.018 * k, 0.65 + k * 0.022, 0.4 - 0.036 * k, 0.008), Color(0.75, 0.48, 0.22))
			_line(im, "THE LAST FERRY", at.call(0.05, 0.06, 0.9, 0.14), Color(0.97, 0.9, 0.7))
			_line(im, "IN CINEMAS THIS MONSOON", at.call(0.1, 0.88, 0.8, 0.06), Color(0.85, 0.78, 0.6))
		1:                                        # a film: towers in the rain
			_fade(im, r, Color(0.02, 0.1, 0.13), Color(0.1, 0.36, 0.38))
			for k in 9:
				var h := 0.18 + 0.32 * fposmod(k * 0.618, 1.0)
				im.fill_rect(at.call(k * 0.115 - 0.01, 0.78 - h, 0.1, h), Color(0.02, 0.04, 0.06))
				for w in 6:
					if (k * 7 + w * 5) % 4 != 0:
						im.fill_rect(at.call(k * 0.115 + 0.012 + 0.036 * (w % 2), 0.8 - h + w * 0.035, 0.02, 0.016), Color(0.95, 0.75, 0.3))
			for k in 26:
				im.fill_rect(at.call(fposmod(k * 0.377, 1.0), fposmod(k * 0.231, 0.7), 0.004, 0.07), Color(0.5, 0.7, 0.72))
			im.fill_rect(at.call(0, 0.78, 1, 0.22), Color(0.9, 0.72, 0.12))
			_line(im, "NEON MONSOON", at.call(0.05, 0.8, 0.9, 0.12), INK)
			_line(im, "2ND BIG WEEK", at.call(0.2, 0.93, 0.6, 0.05), INK)
		2:                                        # a film: a lamp in a dark lane
			_fade(im, r, Color(0.2, 0.05, 0.22), Color(0.04, 0.02, 0.06))
			for k in 20:
				im.fill_rect(at.call(0.5 - 0.02 * k, 0.24 + k * 0.024, 0.04 * k, 0.026), Color(0.62, 0.42, 0.14).lerp(Color(0.12, 0.05, 0.12), k / 22.0))
			im.fill_rect(at.call(0.48, 0.2, 0.04, 0.05), Color(1, 0.9, 0.6))
			im.fill_rect(at.call(0.7, 0.2, 0.02, 0.56), Color(0.02, 0.02, 0.03))
			im.fill_rect(at.call(0.5, 0.19, 0.22, 0.012), Color(0.02, 0.02, 0.03))
			_line(im, "GALI NO. 9", at.call(0.06, 0.77, 0.88, 0.13), Color(0.95, 0.85, 0.5))
			_line(im, "WHO TURNED OFF THE LIGHT?", at.call(0.08, 0.92, 0.84, 0.045), Color(0.8, 0.75, 0.8))
		3:                                        # coaching
			im.fill_rect(r, Color(0.93, 0.8, 0.2))
			im.fill_rect(at.call(0, 0, 1, 0.24), Color(0.08, 0.16, 0.5))
			_line(im, "PRIME CLASSES", at.call(0.05, 0.05, 0.9, 0.14), Color.WHITE)
			_line(im, "10TH & 12TH", at.call(0.1, 0.29, 0.8, 0.14), Color(0.08, 0.16, 0.5))
			for k in 3:
				_line(im, ["MATHS", "SCIENCE", "ENGLISH"][k], at.call(0.12, 0.47 + k * 0.1, 0.76, 0.075), INK)
			im.fill_rect(at.call(0.06, 0.8, 0.88, 0.14), Color(0.08, 0.16, 0.5))
			_line(im, "MORNING + EVENING BATCH", at.call(0.1, 0.84, 0.8, 0.06), Color.WHITE)
		4:
			im.fill_rect(r, Color(0.82, 0.86, 0.84))
			im.fill_rect(at.call(0.05, 0.04, 0.9, 0.3), Color(0.06, 0.36, 0.26))
			_line(im, "TYPING", at.call(0.1, 0.07, 0.8, 0.12), Color.WHITE)
			_line(im, "& COMPUTER", at.call(0.1, 0.2, 0.8, 0.1), Color.WHITE)
			_disc(im, r, 0.5, 0.52, 0.14, Color(0.06, 0.36, 0.26))
			im.fill_rect(at.call(0.39, 0.475, 0.22, 0.075), Color(0.82, 0.86, 0.84))
			_line(im, "LEARN IN 45 DAYS", at.call(0.08, 0.7, 0.84, 0.08), INK)
			_line(im, "ABOVE THE BANK, 2ND FLOOR", at.call(0.08, 0.84, 0.84, 0.05), INK)
		5:                                        # typed at home, with strips to tear off
			im.fill_rect(r, PAPER.lightened(0.3))
			_line(im, "ROOM", at.call(0.1, 0.06, 0.8, 0.17), INK)
			_line(im, "FOR RENT", at.call(0.1, 0.25, 0.8, 0.15), INK)
			_line(im, "SINGLE ROOM, WATER 24 HRS", at.call(0.08, 0.47, 0.84, 0.05), INK)
			_line(im, "ASK AT THE TEA STALL", at.call(0.08, 0.56, 0.84, 0.05), INK)
			for k in 8:
				if k in [2, 5, 6]:                   # taken already
					im.fill_rect(at.call(k / 8.0, 0.72, 0.125, 0.28), Color(0, 0, 0, 0))
				else:
					im.fill_rect(at.call(k / 8.0, 0.72, 0.008, 0.28), Color(0.5, 0.48, 0.44))
					for l in 3:
						im.fill_rect(at.call(k / 8.0 + 0.03 + l * 0.025, 0.76, 0.009, 0.18), INK.lightened(0.3))
		6:
			im.fill_rect(r, Color(0.88, 0.62, 0.66))
			_line(im, "HOME TUITION", at.call(0.06, 0.08, 0.88, 0.13), Color(0.2, 0.06, 0.24))
			im.fill_rect(at.call(0.1, 0.25, 0.8, 0.012), Color(0.2, 0.06, 0.24))
			for k in 4:
				_line(im, ["CLASS 1 TO 8", "ALL SUBJECTS", "PATIENT TEACHER", "NEAR FISH MARKET"][k], at.call(0.12, 0.33 + k * 0.13, 0.76, 0.07), Color(0.2, 0.06, 0.24))
		7:                                        # a music night
			_fade(im, r, Color(0.04, 0.2, 0.34), Color(0.02, 0.06, 0.12))
			for k in 6:
				_disc(im, r, 0.5, 0.46, 0.34 - k * 0.05, Color(0.95, 0.62, 0.16) if k % 2 == 0 else Color(0.03, 0.12, 0.22))
			_line(im, "TABLA NIGHT", at.call(0.06, 0.06, 0.88, 0.12), Color(0.96, 0.9, 0.75))
			_line(im, "OLD PORT HALL", at.call(0.1, 0.79, 0.8, 0.08), Color(0.96, 0.9, 0.75))
			_line(im, "SATURDAY 9 PM, FREE ENTRY", at.call(0.1, 0.9, 0.8, 0.05), Color(0.95, 0.62, 0.16))
		8:
			im.fill_rect(r, Color(0.9, 0.9, 0.86))
			im.fill_rect(at.call(0, 0, 1, 0.2), Color(0.1, 0.46, 0.2))
			_line(im, "FREE EYE CAMP", at.call(0.05, 0.05, 0.9, 0.11), Color.WHITE)
			_disc(im, r, 0.5, 0.42, 0.2, Color(0.1, 0.46, 0.2))
			_disc(im, r, 0.5, 0.42, 0.15, Color(0.9, 0.9, 0.86))
			_disc(im, r, 0.5, 0.42, 0.075, Color(0.06, 0.12, 0.1))
			_line(im, "SUNDAY, MUNICIPAL SCHOOL", at.call(0.06, 0.7, 0.88, 0.06), INK)
			_line(im, "BRING YOUR OLD GLASSES", at.call(0.06, 0.81, 0.88, 0.055), INK)
		_:
			im.fill_rect(r, Color(0.7, 0.78, 0.86))
			_line(im, "PLUMBER", at.call(0.06, 0.08, 0.88, 0.16), Color(0.06, 0.12, 0.36))
			_line(im, "ELECTRICIAN", at.call(0.06, 0.28, 0.88, 0.11), Color(0.06, 0.12, 0.36))
			for k in 4:
				im.fill_rect(at.call(0.08, 0.5 + k * 0.085, [0.8, 0.7, 0.82, 0.5][k], 0.025), INK.lightened(0.25))
			_line(im, "DAY AND NIGHT", at.call(0.1, 0.86, 0.8, 0.07), INK)
	if i not in [5]:                              # the printer's white margin
		for e: Rect2i in [at.call(0, 0, 1, 0.012), at.call(0, 0.988, 1, 0.014), at.call(0, 0, 0.016, 1), at.call(0.984, 0, 0.018, 1)]:
			im.fill_rect(e.intersection(r), PAPER)


## Two adverts painted straight on the wall.
static func _ads(im: Image) -> void:
	var r := Rect2i(0, 1024, 1024, 512)
	im.fill_rect(r, Color(0.1, 0.24, 0.52))
	im.fill_rect(Rect2i(24, 1048, 976, 464), Color(0.84, 0.8, 0.68))
	im.fill_rect(Rect2i(40, 1064, 944, 432), Color(0.1, 0.24, 0.52))
	_line(im, "KALAPUR", Rect2i(80, 1090, 660, 150), Color(0.95, 0.83, 0.25))
	_line(im, "CEMENT", Rect2i(80, 1250, 660, 140), Color(0.92, 0.9, 0.84))
	_line(im, "THE WALL THAT STAYS", Rect2i(80, 1420, 660, 50), Color(0.95, 0.83, 0.25))
	for k in 5:                                   # a stack of sacks
		im.fill_rect(Rect2i(780 + (k % 2) * 14, 1130 + k * 66, 170, 56), Color(0.84, 0.8, 0.68))
		im.fill_rect(Rect2i(780 + (k % 2) * 14, 1152 + k * 66, 170, 12), Color(0.1, 0.24, 0.52))
	r = Rect2i(1024, 1024, 1024, 512)
	im.fill_rect(r, Color(0.86, 0.66, 0.16))
	im.fill_rect(Rect2i(1024, 1430, 1024, 106), Color(0.1, 0.3, 0.17))
	_line(im, "HARBOUR CHAI", Rect2i(1070, 1070, 690, 150), Color(0.1, 0.3, 0.17))
	_line(im, "STRONG. HOT. AGAIN.", Rect2i(1070, 1260, 690, 80), Color(0.3, 0.13, 0.05))
	_line(im, "ASK YOUR SHOPKEEPER", Rect2i(1070, 1456, 640, 54), Color(0.9, 0.86, 0.72))
	for y in 220:                                 # a cutting glass, wider at the lip
		var w := int(lerpf(150.0, 104.0, y / 220.0))
		im.fill_rect(Rect2i(1890 - w / 2, 1130 + y, w, 1), Color(0.9, 0.88, 0.8) if y < 40 or y > 208 else Color(0.5, 0.24, 0.08))
	for k in 4:
		im.fill_rect(Rect2i(1836 + k * 32, 1170, 6, 168), Color(0.66, 0.4, 0.18))


static func _fade(im: Image, r: Rect2i, top: Color, low: Color) -> void:
	for k in 32:
		var y0 := r.size.y * k / 32
		im.fill_rect(Rect2i(r.position.x, r.position.y + y0, r.size.x, r.size.y * (k + 1) / 32 - y0), top.lerp(low, k / 31.0))


## A disc, its middle and radius in poster widths and heights.
static func _disc(im: Image, r: Rect2i, x: float, y: float, rad: float, col: Color) -> void:
	var c := Vector2i(r.position.x + int(x * r.size.x), r.position.y + int(y * r.size.y))
	var n := int(rad * r.size.x)
	for dy in range(-n, n + 1):
		var w := int(sqrt(float(n * n - dy * dy)))
		im.fill_rect(Rect2i(c.x - w, c.y + dy, w * 2, 1).intersection(r), col)


## `text` in capitals, as large as fits in `box`, in its middle.
static func _line(im: Image, text: String, box: Rect2i, col: Color) -> void:
	var font := ThemeDB.fallback_font as FontFile
	if font == null:
		return
	var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 100).x
	var px := int(minf(box.size.y / 0.74, box.size.x / wide * 100.0) * 0.98)
	px = clampi(px, 8, 220)
	var size := Vector2i(px, 0)
	wide = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var x := box.position.x + (box.size.x - wide) * 0.5
	var base := box.position.y + int((box.size.y + px * 0.72) * 0.5)
	for i in text.length():
		var g := font.get_glyph_index(px, text.unicode_at(i), 0)
		font.render_glyph(0, size, g)
		var page := font.get_glyph_texture_idx(0, size, g)
		if page >= 0:
			var key := "%d|%d|%s" % [px, page, col.to_html()]
			var uv := Rect2i(font.get_glyph_uv_rect(0, size, g))
			var mask := font.get_texture_image(0, size, page)
			if not _fonts.has(key) or (_fonts[key] as Image).get_size() != mask.get_size():
				var flat := Image.create_empty(mask.get_width(), mask.get_height(), false, Image.FORMAT_RGBA8)
				flat.fill(col)
				_fonts[key] = flat
			# only what is properly inside the letter: its soft rim would come out as a fat edge
			var letter := mask.get_region(uv)
			_harden(letter)
			var ink := (_fonts[key] as Image).get_region(Rect2i(Vector2i.ZERO, uv.size))
			var off := font.get_glyph_offset(0, size, g)
			im.blit_rect_mask(ink, letter, Rect2i(Vector2i.ZERO, uv.size), Vector2i(int(x + off.x), base + int(off.y)))
		x += font.get_glyph_advance(0, px, g).x


## The letter's rim: kept where it covers more than half a pixel.
static func _harden(im: Image) -> void:
	if im.get_format() != Image.FORMAT_LA8:
		return
	var d := im.get_data()
	for i in range(1, d.size(), 2):
		if d[i] < 110:
			d[i] = 0
	im.set_data(im.get_width(), im.get_height(), false, Image.FORMAT_LA8, d)
