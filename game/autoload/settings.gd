extends Node
## Player settings stored on the device (autoload "Settings").
## Saved to user://settings.cfg. Nothing personal is stored here.

const SETTINGS_PATH := "user://settings.cfg"
const UI_SCALES := [1.0, 1.15, 1.3]   ## UX-005
const UI_SCALE_LABELS := ["Normal", "Large", "Extra large"]

## Every setting must have a default here, so a missing or broken file never crashes the game.
const DEFAULTS := {
	"graphics": {"quality_tier": "auto", "fps_cap": 0, "show_performance": false, "battery_saver": false, "brightness": 50,
		"render_scale": 1.0, "shadows": "auto", "aa": "auto", "texture": "auto"},
	"ui": {"scale": 1.0},   ## UX-005: 1.0 / 1.15 / 1.3 (never smaller, so touch targets stay ≥ 48 dp)
	"audio": {"master_volume": 1.0, "ambience_volume": 1.0, "sound_indicators": false,
		"squad_voice": true, "voice_strangers": false, "voice_ptt": true},   ## FUT-009: strangers off by default (AC3)   ## UX-002 AC3: ambience has its own volume
	"accessibility": {"reduced_motion": false, "classic_menu": false, "reduced_blood": false, "words_under_icons": false, "kv_words": false, "colour_mode": "normal"},   ## CBT-017: Normal is the default   ## L-10: no camera swings or shake, softer flashes · DR-010 AC2: flat menu instead of the hideout room   ## UX-003: arcs showing where sounds come from
	"profile": {"kv_learned": "", "avatar": "", "hero": "male", "mode": "bots", "tutorial_done": false, "pending_name": "", "language": "en", "last_case": "",
		"life": "", "life_set_at": 0, "first_open": 0, "tips_seen": [], "tip_session": 0, "hideout_visited": [], "app_sessions": 0, "first_job_done": false, "stories_seen": {}, "police_academy": false,
		"play_day": "", "play_today_s": 0, "night_report_seen": {}, "night_now_seen": {}, "night_brief_heard": {},
		"tutorial_step": 0, "intro_seen": false, "bot_match_done": false, "online_played": false, "online_prompt_off": false, "news_hidden": []},   ## ACC-007 · own look (AvatarRecipe code), also saved to the server profile when online
	"social": {"hub_hidden": false},
	"network": {"low_data": false},   ## UX-008: low-data mode   ## HUB-003 AC3: hide from approaches in the Night Market
	"hud": {"active_layout": 0, "layout_0": {}, "layout_1": {}, "layout_2": {}, "night_clock_min": false, "kv_places": {}, "kv_places_1": {}, "kv_places_2": {}, "kv_places_3": {}, "kv_set": 0,
		"kv_left": false},   ## CBT-010, see HudLayouts
	"controls": {
		"look_sensitivity": 1.0, "ads_look_sensitivity": 0.7, "camera_view": "tpp",
		"gyro_mode": "off", "gyro_sensitivity": 1.0, "gyro_ads_sensitivity": 1.0, "gyro_invert_y": false, "gyro_invert_x": false,
		"ads_look_reddot": 0.7, "ads_look_2x": 0.5, "ads_look_4x": 0.32,   ## CBT-011 AC2: touch look per scope
		"gyro_reddot": 1.0, "gyro_2x": 0.75, "gyro_4x": 0.45,               ## CBT-011 AC2: gyro per scope
		"haptics": true, "haptic_strength": 1.0,   ## UX-006
	},
}

var _config := ConfigFile.new()
var _path := SETTINGS_PATH


func _ready() -> void:
	load_from_disk()
	apply_language()
	ColourMode.apply()
	apply_ui_scale()
	apply_audio()


## UX-005: bigger text and buttons everywhere. Unknown values fall back to Normal.
static func ui_scale_of(v: Variant) -> float:
	var f := float(v) if (typeof(v) == TYPE_FLOAT or typeof(v) == TYPE_INT) else 1.0
	for s in UI_SCALES:
		if is_equal_approx(f, s):
			return s
	return 1.0


func apply_ui_scale() -> void:
	if is_inside_tree():
		get_tree().root.content_scale_factor = ui_scale_of(get_value("ui", "scale"))


## Language (UX-007, B-30): "en", "hi" or "hinglish". The app text uses Hindi for "hi" and English otherwise
## (untranslated text stays English); the server's messages follow the same choice (sync_language_to_server).
## Master and ambience volume (0–1) onto the audio buses. The "Ambience" bus is made here if missing; city ambience
## (UX-002) plays on it and it sends to "World", so it still gets the street reverb.
func apply_audio() -> void:
	AudioServer.set_bus_volume_db(0, _db(get_value("audio", "master_volume")))
	AudioServer.set_bus_volume_db(ambience_bus(), _db(get_value("audio", "ambience_volume")))


static func ambience_bus() -> int:
	var idx := AudioServer.get_bus_index("Ambience")
	if idx < 0:
		var world := CombatAudio._world_bus()
		AudioServer.add_bus()
		idx = AudioServer.bus_count - 1
		AudioServer.set_bus_name(idx, "Ambience")
		AudioServer.set_bus_send(idx, AudioServer.get_bus_name(world))
	return idx


static func _db(v: Variant) -> float:
	var f := clampf(float(v) if (typeof(v) == TYPE_FLOAT or typeof(v) == TYPE_INT) else 1.0, 0.0, 1.0)
	return -80.0 if f <= 0.001 else linear_to_db(f)


func apply_language() -> void:
	TranslationServer.set_locale("hi" if str(get_value("profile", "language")) == "hi" else "en")


## Tells the server which language to answer in (Agent B's language_set). Fire and forget; needs sign-in.
func sync_language_to_server() -> void:
	if BackendService.session_token != "":
		BackendService.call_rpc_ex("language_set", {"lang": str(get_value("profile", "language"))})


## Loads settings from `path`. A missing file is normal on first launch.
func load_from_disk(path: String = SETTINGS_PATH) -> void:
	_path = path
	_config = ConfigFile.new()
	if not FileAccess.file_exists(_path):
		return
	var err := _config.load(_path)
	if err != OK:
		push_warning("Settings: could not read %s (error %d). Using defaults." % [_path, err])
		_config = ConfigFile.new()


func get_value(section: String, key: String) -> Variant:
	var fallback: Variant = null
	if DEFAULTS.has(section) and DEFAULTS[section].has(key):
		fallback = DEFAULTS[section][key]
	if not _config.has_section_key(section, key):
		return fallback
	return _config.get_value(section, key, fallback)


func set_value(section: String, key: String, value: Variant) -> void:
	_config.set_value(section, key, value)
	var err := _config.save(_path)
	if err != OK:
		push_warning("Settings: could not save %s (error %d)." % [_path, err])
	EventBus.settings_changed.emit("%s/%s" % [section, key], value)


## Reduced motion and flashes (accessibility): cuts instead of camera swings, no camera turning by itself,
## no flicker, and lightning that brightens gently instead of flashing.
func reduced_motion() -> bool:
	return bool(get_value("accessibility", "reduced_motion"))
