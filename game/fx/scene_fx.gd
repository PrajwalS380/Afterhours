class_name SceneFx
extends RefCounted
## One call that gives a gameplay scene its atmosphere and sound: quality-tier settings (Graphics),
## rain + lightning (Weather), positional combat audio (CombatAudio) and the city around it (CityAmbience).

static func install(root: Node3D, camera_follow: Node3D, listener: PlayerBody, bodies: Array, district := "harbour") -> Dictionary:
	var env: Environment = null
	for n in root.find_children("*", "WorldEnvironment", true, false):
		env = (n as WorldEnvironment).environment
	var weather := Weather.new()
	weather.camera = camera_follow
	weather.environment = env
	root.add_child(weather)
	var audio := CombatAudio.new()
	audio.listener_body = listener
	root.add_child(audio)
	audio.watch(bodies)
	audio.watch_weather(weather)
	var city := CityAmbience.new()   # UX-002
	city.district = district
	city.audio = audio
	root.add_child(city)
	Graphics.apply(root)
	return {"weather": weather, "audio": audio, "city": city}
