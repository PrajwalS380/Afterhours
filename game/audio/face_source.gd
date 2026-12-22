class_name FaceSource
extends Node
## Where my avatar's face comes from in an avatar video call (PHN-005, D-1202, D-1209).
## - The mouth follows my voice, my taps choose a smile, laugh or surprise for a few seconds, and the eyes blink by
##   themselves. This works on every phone, camera or not.
## - With the AfterhoursFace Android plugin (release builds, D-1209), the front camera moves the HEAD too: the plugin
##   returns only numbers (getFace() → JSON {found, yaw, pitch}); camera pictures never leave it. Any shape keys the
##   plugin also gives (a future, richer tracker) replace the voice/tap values.
## Low light or a lost face → the head goes back to straight (edge case), never a frozen pose. The camera is asked
## for only when Avatar video is switched on (begin()); until permission is given, start() is retried every 2 s
## for a minute. stop() (Avatar video off, call over) closes the camera.

const PLUGIN := "AfterhoursFace"
const TAP_SECONDS := 3.0
const TALK_GAIN := 9.0                ## mic RMS → mouth open (speech RMS is ~0.03–0.15)
const RETRY_S := 2.0

var tracking := false                 ## true while the on-phone tracker is giving faces
var _plugin: Object
var _mic := 0.0
var _tap := ""
var _tap_left := 0.0
var _face := {}
var _retry := 0.0
var _tries := 0
var _active := false                  ## true between begin() and stop(): the camera is wanted


static var plugin_override: Object       ## tests


func _ready() -> void:
	if plugin_override:
		_plugin = plugin_override
	elif Engine.has_singleton(PLUGIN):
		_plugin = Engine.get_singleton(PLUGIN)


## The player switched on Avatar video: start the head tracker (asks for the camera the first time).
func begin() -> void:
	_active = true
	_tries = 0
	_try_start()


func _try_start() -> void:
	if _plugin and _plugin.has_method("start"):
		tracking = bool(_plugin.call("start"))
		_tries += 1


## The microphone level (from VoiceCall.level), 0 when muted.
func set_mic(rms: float) -> void:
	_mic = rms


## A tapped expression: shown for a few seconds, then back to the voice-driven face.
func tap(expression: String) -> void:
	_tap = expression if FaceFrame.SHAPES.has(expression) else ""
	_tap_left = TAP_SECONDS


func _process(delta: float) -> void:
	if _active and _plugin and not tracking and _tries < 30:   # e.g. the player just allowed the camera
		_retry -= delta
		if _retry <= 0.0:
			_retry = RETRY_S
			_try_start()
	_face = read(delta)


## The face to send now (FaceFrame keys).
func current() -> Dictionary:
	return _face


func read(delta: float) -> Dictionary:
	_tap_left = maxf(0.0, _tap_left - delta)
	var f := {"talk": clampf((_mic - VoiceCall.GATE) * TALK_GAIN, 0.0, 0.85)}
	if _tap != "" and _tap_left > 0.0:
		f[_tap] = minf(1.0, _tap_left * 2.0)   # fades out over the last half second
	if _plugin and tracking:
		var got = JSON.parse_string(str(_plugin.call("getFace")))
		if got is Dictionary and bool(got.get("found", false)):
			for k in FaceFrame.SHAPES + FaceFrame.TURNS:
				if got.has(k):
					f[k] = float(got[k])
		# no face / too dark: the head stays straight (no turn keys), the voice still moves the mouth
	return f


func stop() -> void:
	if _plugin and _plugin.has_method("stop"):
		_plugin.call("stop")
	tracking = false
	_active = false
