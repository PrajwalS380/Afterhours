class_name FaceSource
extends Node
## Where my avatar's face comes from in an avatar video call (PHN-005, D-1202).
## 1. Face tracking ON THE PHONE (AC1): an Android plugin named "AfterhoursFace" reads the front camera and returns
##    only numbers (getFace() → JSON of the FaceFrame shapes and head turn). Camera pictures never leave the plugin.
##    The plugin is not in the app yet (it needs an Android build step, B-51 / owner); until then:
## 2. My voice moves the mouth, my taps choose a smile, laugh or surprise for a few seconds, and the eyes blink by
##    themselves. That's the "no front camera" path from the story, and it already looks alive.
## Low light or a lost face from the tracker → a neutral face (edge case), never a frozen grimace.

const PLUGIN := "AfterhoursFace"
const TAP_SECONDS := 3.0
const TALK_GAIN := 9.0                ## mic RMS → mouth open (speech RMS is ~0.03–0.15)

var tracking := false                 ## true while the on-phone tracker is giving faces
var _plugin: Object
var _mic := 0.0
var _tap := ""
var _tap_left := 0.0
var _face := {}


func _ready() -> void:
	if Engine.has_singleton(PLUGIN):
		_plugin = Engine.get_singleton(PLUGIN)
		if _plugin.has_method("start"):
			tracking = bool(_plugin.call("start"))


## The microphone level (from VoiceCall.level), 0 when muted.
func set_mic(rms: float) -> void:
	_mic = rms


## A tapped expression: shown for a few seconds, then back to the voice-driven face.
func tap(expression: String) -> void:
	_tap = expression if FaceFrame.SHAPES.has(expression) else ""
	_tap_left = TAP_SECONDS


func _process(delta: float) -> void:
	_face = read(delta)


## The face to send now (FaceFrame keys).
func current() -> Dictionary:
	return _face


func read(delta: float) -> Dictionary:
	_tap_left = maxf(0.0, _tap_left - delta)
	if _plugin and tracking:
		var got = JSON.parse_string(str(_plugin.call("getFace")))
		if got is Dictionary:
			if not bool(got.get("found", true)):
				return {}                  # no face / too dark: neutral
			var f := {}
			for k in FaceFrame.SHAPES + FaceFrame.TURNS:
				f[k] = float(got.get(k, 0.0))
			return f
	var f2 := {"talk": clampf((_mic - VoiceCall.GATE) * TALK_GAIN, 0.0, 0.85)}
	if _tap != "" and _tap_left > 0.0:
		f2[_tap] = minf(1.0, _tap_left * 2.0)   # fades out over the last half second
	return f2


func stop() -> void:
	if _plugin and _plugin.has_method("stop"):
		_plugin.call("stop")
	tracking = false
