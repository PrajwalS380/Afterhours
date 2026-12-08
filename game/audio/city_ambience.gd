class_name CityAmbience
extends Node
## City ambience (UX-002): rain is CombatAudio's; this adds distant traffic, muffled music and neon hum, mixed per
## district. Pure atmosphere: nothing in the game listens to it (no music-based gameplay). Indoors it gets quieter.

## district → layer → volume in dB (missing layer = silent). Louder near the market, quieter at the range.
const DISTRICTS := {
	"harbour": {"traffic": -20.0, "music": -30.0, "hum": -34.0},
	"rooftop": {"traffic": -16.0, "music": -24.0, "hum": -30.0},   # lobby: above the city, the club below
	"market": {"traffic": -17.0, "music": -22.0, "hum": -27.0},
	"range": {"traffic": -27.0, "hum": -32.0},
}
const INDOOR_DUCK_DB := -8.0

var district := "harbour"
var audio: CombatAudio                ## optional: ducks the layers while its listener is indoors
var players := {}                     ## layer → AudioStreamPlayer (tests read it)


func _ready() -> void:
	set_district(district)


## Switches the mix (e.g. when the player crosses into another district). Unknown → harbour.
func set_district(id: String) -> void:
	district = id if DISTRICTS.has(id) else "harbour"
	var mix: Dictionary = DISTRICTS[district]
	for layer in ["traffic", "music", "hum"]:
		if not mix.has(layer):
			if players.has(layer):
				players[layer].queue_free()
				players.erase(layer)
			continue
		if not players.has(layer):
			var p := AudioStreamPlayer.new()
			p.stream = _stream(layer)
			p.bus = AudioServer.get_bus_name(Settings.ambience_bus())   # UX-002 AC3: its own volume
			add_child(p)
			players[layer] = p
			if p.stream:
				p.play()
		players[layer].volume_db = float(mix[layer])


func volume_of(layer: String) -> float:
	var base: float = float(DISTRICTS[district].get(layer, -80.0))
	return base + (INDOOR_DUCK_DB if audio and audio.indoor else 0.0)


func _process(_dt: float) -> void:
	for layer in players:
		(players[layer] as AudioStreamPlayer).volume_db = volume_of(layer)


static func _stream(layer: String) -> AudioStream:
	match layer:
		"traffic": return SoundBank.traffic_loop
		"music": return SoundBank.music_loop
		"hum": return SoundBank.hum_loop
	return null
