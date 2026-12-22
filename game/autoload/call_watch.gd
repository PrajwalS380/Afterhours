extends CanvasLayer
## Rings the phone for an incoming voice call (PHN-004, D-1199) wherever the player is in the app. Asks the server
## every 5 seconds while signed in (every 5 minutes while calls are switched off). During a match an incoming call is
## declined automatically (the caller just sees "No answer"). Off on servers.

const EVERY_S := 5.0
const OFF_EVERY_S := 300.0

var api = SocialApi.new()
var screen: CallScreen
var enabled := true
var _wait := 2.0


func _ready() -> void:
	layer = 95
	if NetService.is_server_mode():
		set_process(false)


func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = EVERY_S if enabled else OFF_EVERY_S
	if BackendService.session_token.is_empty() or is_instance_valid(screen):
		return
	await check()


## One look at the server (also called by tests).
func check() -> void:
	var r: Dictionary = await api.voice_current()
	if not r.ok:
		return
	enabled = bool(r.data.get("enabled", false))
	var c: Dictionary = r.data.get("call", {}) if r.data.get("call") is Dictionary else {}
	if c.is_empty() or str(c.get("state", "")) != "ringing" or bool(c.get("from_me", true)) or is_instance_valid(screen):
		return
	if NetService.match_id != "":
		await api.call_decline(str(c.call_id))   # in a match: no ringing over the fight
		return
	show_call(CallScreen.incoming(str(c.call_id), str(c.get("other", "")), str(c.get("other_name", "")), api))


func show_call(s: CallScreen) -> void:
	screen = s
	add_child(s)
	s.closed.connect(func() -> void:
		s.queue_free()
		screen = null)
