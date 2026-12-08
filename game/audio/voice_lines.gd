class_name VoiceLines
extends RefCounted
## Spoken lines (D-1029). Each line has an id; a recording is used when `game/audio/voice/<id>.ogg` (or .mp3/.wav)
## exists in the project, otherwise the scene shows only the caption. Recordings can be made on a phone and
## uploaded through GitHub (see docs/game-design/voice-script.md); no paid voice service is needed.

const DIR := "res://game/audio/voice/"
const EXTENSIONS := ["ogg", "mp3", "wav"]
const PHONE_BUS := "Phone"


static func path_for(id: String) -> String:
	for ext: String in EXTENSIONS:
		var p := DIR + id + "." + ext
		if ResourceLoader.exists(p):
			return p
	return ""


static func stream(id: String) -> AudioStream:
	var p := path_for(id)
	return load(p) as AudioStream if p != "" else null


## A bus that makes a voice sound like it comes through a phone: only the 300–3,400 Hz band, slightly crunchy.
static func phone_bus() -> String:
	if AudioServer.get_bus_index(PHONE_BUS) >= 0:
		return PHONE_BUS
	var i := AudioServer.bus_count
	AudioServer.add_bus(i)
	AudioServer.set_bus_name(i, PHONE_BUS)
	AudioServer.set_bus_send(i, "Master")
	var hp := AudioEffectHighPassFilter.new()
	hp.cutoff_hz = 300.0
	AudioServer.add_bus_effect(i, hp)
	var lp := AudioEffectLowPassFilter.new()
	lp.cutoff_hz = 3400.0
	AudioServer.add_bus_effect(i, lp)
	var crunch := AudioEffectDistortion.new()
	crunch.mode = AudioEffectDistortion.MODE_LOFI
	crunch.drive = 0.15
	crunch.post_gain = -2.0
	AudioServer.add_bus_effect(i, crunch)
	return PHONE_BUS
