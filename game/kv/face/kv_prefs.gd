class_name KvPrefs
extends RefCounted
## Every setting of the game in one table (chapter 65, D-1880): tab → rows. Whoever needs one asks v("id"). Nothing stands
## here that doesn't really change something. Labels are the words players know from other shooters.

const SECTION := "kv"
## id → how it comes. The kind of the value says what may be loaded from the disk.
const DEFAULTS := {
	# controls
	"stick": "follow", "stick_size": 1.0, "dead": 0.12, "sprint_pull": 1.35, "crouch": "toggle", "prone": "toggle", "tap_area": 1.25,
	"buzz_fire": true, "buzz_hit": true,
	# combat
	"fire_left": "always", "fire_drag": true, "ads": "tap", "fire_ads": false, "bolt_fire": "tap", "pump_fire": "tap", "auto_load": true,
	"assist": true, "assist_much": 0.5, "sprint_drop": true,
	# hud
	"hud_shine": 1.0, "hud_calm": false, "fps": false, "ammo": "dots", "words": false, "map_turns": true, "map_far": 32.0, "map_heard": false, "fell_names": true,
	# camera
	"far": 1.0, "high": 0.0, "fov_tpp": 58.0, "fov_fpp": 68.0, "side": "right", "aside": 1.0, "smooth": 1.0, "shake": 1.0, "breath": true,
	"rush": true, "free_back": true,
	# sensitivity: everywhere, then without firing, then while firing
	"sens": 1.0, "cam_free": 1.0, "cam_tpp": 1.0, "cam_fpp": 1.0, "cam_iron": 1.0, "cam_scope": 1.0,
	"ads_tpp": 1.0, "ads_fpp": 1.0, "ads_iron": 1.0, "ads_scope": 1.0, "sens_up": 1.0, "accel": 0.0, "flip_y": false,
	# gyroscope
	"gyro": "off", "gyro_tpp": 1.0, "gyro_fpp": 1.0, "gyro_iron": 1.0, "gyro_scope": 1.0, "gyro_fire": 1.0, "gyro_up": 1.0, "gyro_flip_x": false, "gyro_flip_y": false,
	# crosshair
	"cross": "cross", "cross_ink": "white", "cross_size": 1.0, "cross_thick": 1.0, "cross_gap": 1.0, "cross_shine": 0.8, "cross_edge": true, "cross_dot": true, "cross_moves": true,
	"mark": true, "mark_ink": "red", "mark_size": 1.0,
	# pickup
	"pick_gun": "off", "pick_coat": false, "pick_wrap": false,
	# graphics
	"bright": 1.0, "contrast": 1.0, "colour": 1.0, "style": "real",
	# audio
	"db_guns": 1.0, "db_steps": 1.0, "db_rain": 1.0, "db_world": 1.0, "db_voice": 1.0, "hear": "near", "through": "phones",
}
## What lived somewhere else before these pages did.
const ELSEWHERE := {
	"master": ["audio", "master_volume"], "left": ["hud", "kv_left"], "buzz": ["controls", "haptics"], "buzz_much": ["controls", "haptic_strength"],
	"calm": ["accessibility", "reduced_motion"], "words": ["accessibility", "kv_words"], "quality": ["graphics", "quality_tier"], "cap": ["graphics", "fps_cap"],
	"saver": ["graphics", "battery_saver"], "render": ["graphics", "render_scale"], "shadows": ["graphics", "shadows"], "aa": ["graphics", "aa"],
	"texture": ["graphics", "texture"], "language": ["profile", "language"]}
const INKS := {"white": Color(0.98, 0.97, 0.93), "yellow": Color(1.0, 0.86, 0.20), "green": Color(0.35, 1.0, 0.45), "cyan": Color(0.30, 0.95, 1.0),
	"pink": Color(1.0, 0.42, 0.80), "red": Color(1.0, 0.26, 0.20), "orange": Color(1.0, 0.60, 0.15), "blue": Color(0.45, 0.62, 1.0)}
## colour, contrast, brightness on top of what the player chose
const STYLES := {"real": [1.0, 1.0, 1.0], "vivid": [1.28, 1.06, 1.02], "film": [0.82, 1.12, 0.98], "soft": [0.92, 0.92, 1.06], "mono": [0.12, 1.10, 1.02]}
const TABS := ["controls", "combat", "hud", "camera", "sens", "gyro", "cross", "pick", "gfx", "sound", "access"]

static var _kept := {}


static func v(id: String) -> Variant:
	if ELSEWHERE.has(id):
		return Settings.get_value(ELSEWHERE[id][0], ELSEWHERE[id][1])
	if not _kept.has(id):
		var d: Variant = DEFAULTS.get(id)
		var x: Variant = Settings.get_value(SECTION, id)
		if typeof(x) == TYPE_INT and d is float:
			x = float(x)
		_kept[id] = x if typeof(x) == typeof(d) and not (x is float and not is_finite(x)) else d
	return _kept[id]


static func standard(id: String) -> Variant:
	return Settings.DEFAULTS[ELSEWHERE[id][0]][ELSEWHERE[id][1]] if ELSEWHERE.has(id) else DEFAULTS.get(id)


## `keep` false while a finger still slides: seen at once, written down when it goes up.
static func put(id: String, x: Variant, keep := true) -> void:
	if ELSEWHERE.has(id):
		var e: Array = ELSEWHERE[id]
		Settings.set_value(e[0], e[1], x)
		if id == "language":
			Settings.apply_language()
		elif e[0] == "graphics":
			Graphics.refresh()
	else:
		_kept[id] = x
		if keep:
			Settings.set_value(SECTION, id, x)
	if id == "master" or id.begins_with("db_") or id == "through":
		sound()


static func forget() -> void:
	_kept = {}


## Back to how it came, one page of it.
static func fresh(tab: String) -> void:
	for r: Dictionary in rows(tab):
		if r.has("id") and r.k in ["slide", "pick", "switch"] and r.id != "view":
			put(r.id, standard(r.id))


# ------------------------------------------------------------------------------------------------ what they do

## The buses of the world: guns, steps, rain. Each louder or softer by itself; 3:17 still silences them together.
static func sound() -> void:
	Settings.apply_audio()
	var small := str(v("through")) == "phone"      # a phone's own speaker loses feet under rain
	for q: Array in [[KvSound.GUNS, "db_guns", 0.0], [KvStepSound.BUS, "db_steps", 4.0 if small else 0.0], [KvSound.RAIN, "db_rain", -4.0 if small else 0.0], [KvSound.REST, "db_world", 0.0]]:
		var x := float(v(q[1]))
		AudioServer.set_bus_volume_db(KvSound.bus(q[0]), -80.0 if x <= 0.005 else linear_to_db(x) + float(q[2]))


static func paint(e: Environment) -> void:
	var s: Array = STYLES.get(str(v("style")), STYLES.real)
	e.adjustment_saturation = float(v("colour")) * float(s[0])
	e.adjustment_contrast = float(v("contrast")) * float(s[1])
	e.adjustment_brightness = float(v("bright")) * float(s[2])
	e.adjustment_enabled = absf(e.adjustment_saturation - 1.0) + absf(e.adjustment_contrast - 1.0) + absf(e.adjustment_brightness - 1.0) > 0.01


## × how fast the finger turns the picture. `aim` 0…1 over the sights, `glass` a scope, `own` from your own eyes.
static func turn(aim: float, glass: bool, own: bool, fires: bool) -> float:
	var set_ := "ads_" if fires else "cam_"
	return float(v("sens")) * lerpf(float(v(set_ + ("fpp" if own else "tpp"))), float(v(set_ + ("scope" if glass else "iron"))), aim)


## What the phone's own turning does to the picture: rad left, rad up. `gyro`: rad/s round the screen's right and up.
static func tilt(gyro: Vector3, dt: float, aim: float, glass: bool, own: bool, fires: bool) -> Vector2:
	var how := str(v("gyro"))
	if how == "off" or how == "ads" and aim < 0.3:
		return Vector2.ZERO
	var k := lerpf(float(v("gyro_fpp" if own else "gyro_tpp")), float(v("gyro_scope" if glass else "gyro_iron")), aim) * (float(v("gyro_fire")) if fires else 1.0) * dt
	return Vector2(gyro.y * k * (-1.0 if v("gyro_flip_x") else 1.0), gyro.x * k * float(v("gyro_up")) * (-1.0 if v("gyro_flip_y") else 1.0))


static func buzz(id: String, ms: int, much: float) -> void:
	if v(id):
		Haptics.buzz(ms, much)


# ------------------------------------------------------------------------------------------------ the pages

static func tr_s(s: String) -> String:
	return TranslationServer.translate(s)


static func title(tab: String) -> String:
	match tab:
		"controls": return tr_s("Controls")
		"combat": return tr_s("Combat")
		"hud": return tr_s("HUD Layout")
		"camera": return tr_s("Camera")
		"sens": return tr_s("Sensitivity")
		"gyro": return tr_s("Gyroscope")
		"cross": return tr_s("Crosshair")
		"pick": return tr_s("Pickup")
		"gfx": return tr_s("Graphics")
		"sound": return tr_s("Audio")
		"access": return tr_s("Accessibility")
	return ""


static func _head(what: String) -> Dictionary:
	return {"k": "head", "label": what}


static func _slide(id: String, what: String, from: float, to: float, step := 0.05, as_ := "%") -> Dictionary:
	return {"k": "slide", "id": id, "label": what, "from": from, "to": to, "step": step, "as": as_}


static func _switch(id: String, what: String) -> Dictionary:
	return {"k": "switch", "id": id, "label": what}


static func _pick(id: String, what: String, of: Array) -> Dictionary:
	return {"k": "pick", "id": id, "label": what, "of": of}


static func _do(id: String, what: String, word: String) -> Dictionary:
	return {"k": "do", "id": id, "label": what, "word": word}


static func rows(tab: String) -> Array:
	match tab:
		"controls": return [_head(tr_s("Joystick")),
			_pick("stick", tr_s("Joystick mode"), [["fixed", tr_s("Fixed")], ["free", tr_s("Dynamic")], ["follow", tr_s("Follow")]]),
			_slide("stick_size", tr_s("Joystick size"), 0.6, 1.5), _slide("dead", tr_s("Dead zone"), 0.04, 0.30, 0.01),
			_slide("sprint_pull", tr_s("Sprint trigger distance"), 1.0, 1.9),
			_head(tr_s("Stance")),
			_pick("crouch", tr_s("Crouch mode"), [["toggle", tr_s("Toggle")], ["hold", tr_s("Hold")]]),
			_pick("prone", tr_s("Prone mode"), [["toggle", tr_s("Toggle")], ["hold", tr_s("Hold")]]),
			_head(tr_s("Touch")),
			_switch("left", tr_s("Left-handed mode")), _slide("tap_area", tr_s("Button touch area"), 1.0, 1.6),
			_head(tr_s("Vibration")),
			_switch("buzz", tr_s("Vibration")), _slide("buzz_much", tr_s("Vibration strength"), 0.1, 1.0),
			_switch("buzz_fire", tr_s("Vibrate on firing")), _switch("buzz_hit", tr_s("Vibrate on hit"))]
		"combat": return [_head(tr_s("Fire button")),
			_pick("fire_left", tr_s("Left fire button"), [["always", tr_s("Always")], ["ads", tr_s("ADS only")], ["off", tr_s("Off")]]),
			_switch("fire_drag", tr_s("Drag fire button to aim")), _switch("fire_ads", tr_s("Fire opens ADS")),
			_pick("bolt_fire", tr_s("Bolt-action firing"), [["tap", tr_s("Tap")], ["release", tr_s("Release")]]),
			_pick("pump_fire", tr_s("Shotgun firing"), [["tap", tr_s("Tap")], ["release", tr_s("Release")]]),
			_head(tr_s("Scope")),
			_pick("ads", tr_s("ADS mode"), [["tap", tr_s("Tap")], ["hold", tr_s("Hold")], ["mix", tr_s("Mixed")]]),
			_switch("sprint_drop", tr_s("Close ADS when sprinting")),
			_head(tr_s("Aim assist")),
			_switch("assist", tr_s("Aim assist")), _slide("assist_much", tr_s("Assist strength"), 0.1, 1.0),
			_head(tr_s("Reload")), _switch("auto_load", tr_s("Auto reload"))]
		"hud": return [_do("arrange", tr_s("Customize HUD"), tr_s("Open")),
			_pick("set", tr_s("Layout"), [[0, "1"], [1, "2"], [2, "3"], [3, "4"]]),
			_do("set_fresh", tr_s("Reset this layout"), tr_s("Reset")),
			_head(tr_s("Display")),
			_slide("hud_shine", tr_s("HUD opacity"), 0.2, 1.0), _switch("hud_calm", tr_s("Minimal HUD")), _switch("words", tr_s("Button labels")),
			_pick("ammo", tr_s("Ammo display"), [["dots", tr_s("Dots")], ["count", tr_s("Number")], ["both", tr_s("Both")]]),
			_switch("fps", tr_s("FPS counter")),
			_switch("fell_names", tr_s("Names in kill feed")),
			_head(tr_s("Mini map")),
			_switch("map_turns", tr_s("Rotate with view")), _slide("map_far", tr_s("Range"), 16.0, 70.0, 2.0, "m"), _switch("map_heard", tr_s("Show sounds"))]
		"camera": return [
			_pick("view", tr_s("Perspective"), [[false, "TPP"], [true, "FPP"]]),
			_head(tr_s("Third person (TPP)")),
			_slide("far", tr_s("Camera distance"), 0.75, 1.5), _slide("high", tr_s("Camera height"), -0.3, 0.6, 0.05, "m"),
			_slide("fov_tpp", tr_s("Field of view"), 50.0, 75.0, 1.0, "°"),
			_pick("side", tr_s("Shoulder"), [["left", tr_s("Left")], ["right", tr_s("Right")]]), _slide("aside", tr_s("Shoulder offset"), 0.0, 1.6),
			_head(tr_s("First person (FPP)")), _slide("fov_fpp", tr_s("Field of view"), 60.0, 90.0, 1.0, "°"),
			_head(tr_s("Movement")),
			_slide("smooth", tr_s("Camera smoothing"), 0.0, 2.5), _slide("shake", tr_s("Camera shake"), 0.0, 1.0),
			_switch("breath", tr_s("Breathing sway")), _switch("rush", tr_s("Sprint camera")), _switch("free_back", tr_s("Free look auto-return"))]
		"sens": return [
			_pick("preset", tr_s("Preset"), [[0.6, tr_s("Low")], [1.0, tr_s("Medium")], [1.5, tr_s("High")]]), _slide("sens", tr_s("Overall"), 0.2, 3.0),
			_head(tr_s("Camera sensitivity")),
			_slide("cam_free", tr_s("Free look (Eye)"), 0.1, 3.0), _slide("cam_tpp", tr_s("TPP no scope"), 0.1, 3.0), _slide("cam_fpp", tr_s("FPP no scope"), 0.1, 3.0),
			_slide("cam_iron", tr_s("Iron sights"), 0.1, 3.0), _slide("cam_scope", tr_s("Scope"), 0.1, 3.0),
			_head(tr_s("Firing sensitivity")),
			_slide("ads_tpp", tr_s("TPP no scope"), 0.1, 3.0), _slide("ads_fpp", tr_s("FPP no scope"), 0.1, 3.0), _slide("ads_iron", tr_s("Iron sights"), 0.1, 3.0), _slide("ads_scope", tr_s("Scope"), 0.1, 3.0),
			_head(tr_s("Advanced")),
			_slide("sens_up", tr_s("Vertical sensitivity"), 0.3, 2.0), _slide("accel", tr_s("Swipe acceleration"), 0.0, 1.0), _switch("flip_y", tr_s("Invert vertical"))]
		"gyro": return [
			_pick("gyro", tr_s("Gyroscope"), [["off", tr_s("Off")], ["ads", tr_s("ADS only")], ["always", tr_s("Always")]]),
			_head(tr_s("Gyroscope sensitivity")),
			_slide("gyro_tpp", tr_s("TPP no scope"), 0.1, 4.0), _slide("gyro_fpp", tr_s("FPP no scope"), 0.1, 4.0), _slide("gyro_iron", tr_s("Iron sights"), 0.1, 4.0), _slide("gyro_scope", tr_s("Scope"), 0.1, 4.0),
			_slide("gyro_fire", tr_s("While firing"), 0.1, 3.0), _slide("gyro_up", tr_s("Vertical sensitivity"), 0.3, 2.0),
			_head(tr_s("Direction")), _switch("gyro_flip_x", tr_s("Invert horizontal")), _switch("gyro_flip_y", tr_s("Invert vertical"))]
		"cross": return [{"k": "show"},
			_pick("cross", tr_s("Style"), [["cross", tr_s("Cross")], ["tee", tr_s("T-shape")], ["ring", tr_s("Circle")], ["bow", tr_s("Arc")], ["dot", tr_s("Dot")]]),
			{"k": "ink", "id": "cross_ink", "label": tr_s("Colour")},
			_slide("cross_size", tr_s("Length"), 0.4, 2.5), _slide("cross_thick", tr_s("Thickness"), 0.5, 3.0), _slide("cross_gap", tr_s("Centre gap"), 0.3, 2.0),
			_slide("cross_shine", tr_s("Opacity"), 0.2, 1.0), _switch("cross_edge", tr_s("Outline")), _switch("cross_dot", tr_s("Centre dot")), _switch("cross_moves", tr_s("Dynamic spread")),
			_head(tr_s("Hit marker")),
			_switch("mark", tr_s("Hit marker")), {"k": "ink", "id": "mark_ink", "label": tr_s("Colour")}, _slide("mark_size", tr_s("Size"), 0.6, 2.0)]
		"pick": return [
			_pick("pick_gun", tr_s("Auto pickup weapons"), [["off", tr_s("Off")], ["empty", tr_s("Empty hands")], ["better", tr_s("Better only")]]),
			_switch("pick_coat", tr_s("Auto wear warmer clothes")), _switch("pick_wrap", tr_s("Auto use bandages"))]
		"gfx": return [
			_pick("quality", tr_s("Graphics quality"), [["auto", tr_s("Auto")], ["low", tr_s("Smooth")], ["medium", tr_s("HD")], ["high", tr_s("Ultra")]]),
			_pick("cap", tr_s("Frame rate"), [[0, tr_s("Auto")], [30, "30"], [40, "40"], [60, "60"], [90, "90"], [120, "120"]]),
			_slide("render", tr_s("Resolution"), 0.5, 1.0),
			_pick("shadows", tr_s("Shadows"), [["auto", tr_s("Auto")], ["off", tr_s("Off")], ["on", tr_s("On")]]),
			_pick("aa", tr_s("Anti-aliasing"), [["auto", tr_s("Auto")], ["off", tr_s("Off")], ["2x", "2x"], ["4x", "4x"]]),
			_pick("texture", tr_s("Texture detail"), [["auto", tr_s("Auto")], ["low", tr_s("Low")], ["high", tr_s("High")]]),
			_head(tr_s("Colour")),
			_pick("style", tr_s("Colour style"), [["real", tr_s("Realistic")], ["vivid", tr_s("Vivid")], ["film", tr_s("Film")], ["soft", tr_s("Soft")], ["mono", tr_s("Mono")]]),
			_slide("bright", tr_s("Brightness"), 0.7, 1.5), _slide("contrast", tr_s("Contrast"), 0.8, 1.3), _slide("colour", tr_s("Saturation"), 0.0, 1.5),
			_head(tr_s("Battery")), _switch("saver", tr_s("Battery saver"))]
		"sound": return [_slide("master", tr_s("Master volume"), 0.0, 1.0),
			_slide("db_guns", tr_s("Gunshots"), 0.0, 1.5), _slide("db_steps", tr_s("Footsteps"), 0.0, 1.5), _slide("db_rain", tr_s("Rain and wind"), 0.0, 1.5), _slide("db_world", tr_s("Ambience"), 0.0, 1.5),
			_head(tr_s("Voice chat")), _pick("hear", tr_s("Hear"), [["near", tr_s("Everybody near")], ["team", tr_s("Team")], ["off", tr_s("Off")]]), _slide("db_voice", tr_s("Voice volume"), 0.0, 1.5),
			_head(tr_s("Output")), _pick("through", tr_s("Play through"), [["phones", tr_s("Headphones")], ["phone", tr_s("Speaker")]])]
		"access": return [
			_pick("language", tr_s("Language"), [["en", "English"], ["hi", "हिन्दी"]]), _switch("calm", tr_s("Reduce motion and flashes"))]
	return []


## How a value is written at the end of its row.
static func said(r: Dictionary, x: float) -> String:
	match r["as"]:
		"m": return "%+.2f m" % x
		"°": return "%d°" % roundi(x)
	return "%d%%" % roundi(x * 100.0)
