extends Node
## Player settings stored on the device (autoload "Settings").
## Saved to user://settings.cfg. Nothing personal is stored here.

const SETTINGS_PATH := "user://settings.cfg"
const UI_SCALES := [1.0, 1.15, 1.3]   ## UX-005
const UI_SCALE_LABELS := ["Normal", "Large", "Extra large"]

## Every setting must have a default here, so a missing or broken file never crashes the game.
const DEFAULTS := {
	"graphics": {"quality_tier": "auto", "fps_cap": 0, "show_performance": false, "battery_saver": false},
	"ui": {"scale": 1.0},   ## UX-005: 1.0 / 1.15 / 1.3 (never smaller, so touch targets stay ≥ 48 dp)
	"audio": {"master_volume": 1.0, "sound_indicators": false},   ## UX-003: arcs showing where sounds come from
	"profile": {"avatar": "", "mode": "bots", "tutorial_done": false, "language": "en", "last_case": ""},   ## own look (AvatarRecipe code), also saved to the server profile when online
	"hud": {"active_layout": 0, "layout_0": {}, "layout_1": {}, "layout_2": {}},   ## CBT-010, see HudLayouts
	"controls": {
		"look_sensitivity": 1.0, "ads_look_sensitivity": 0.7, "camera_view": "tpp",
		"gyro_mode": "off", "gyro_sensitivity": 1.0, "gyro_ads_sensitivity": 1.0, "gyro_invert_y": false,
		"haptics": true, "haptic_strength": 1.0,   ## UX-006
	},
}

var _config := ConfigFile.new()
var _path := SETTINGS_PATH


func _ready() -> void:
	load_from_disk()
	apply_language()
	apply_ui_scale()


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
