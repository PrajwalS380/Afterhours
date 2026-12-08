extends Node
## Live ops on the phone (Agent B's B-10: LIVE-001, LIVE-004, LIVE-007).
##   • Remote config: after sign-in, `fetch_config()` fetches `config_get` — tuning values and feature flags the owner can
##     change on the server without an app update. Read them with `value(name, default)` and `flag(name)`.
##   • Analytics: `track(name, props)` queues an event; batches of ≤50 go to `track` once a minute, when the queue is
##     full, or when the app goes to the background. ONLY if the player said yes to usage statistics (consent
##     screen / profile). No names, ids or free text — the server keeps fixed-choice counters only (D-117).
## Server-only (dedicated game server) and offline: does nothing.

const BATCH := 50                    ## the server takes at most 50 per call
const FLUSH_EVERY := 60.0            ## the server allows 60 calls an hour
const QUEUE_MAX := 200               ## offline for long: keep the newest, drop the oldest

var analytics_allowed := false       ## from account_status / the consent toggles
var config := {}                     ## {version, values, flags}
var queue: Array = []
var sent := 0
var _timer: Timer


func _ready() -> void:
	_timer = Timer.new()
	_timer.wait_time = FLUSH_EVERY
	_timer.autostart = true
	_timer.timeout.connect(flush)
	add_child(_timer)
	# DR-049 AC9: count today's play time on the phone (never sent; one gentle line in the night report). The timer
	# doesn't run while the app is in the background, so only time with the game open counts.
	if not NetService.is_server_mode() and DisplayServer.get_name() != "headless":
		var play := Timer.new()
		play.wait_time = 300.0
		play.autostart = true
		play.timeout.connect(func() -> void: PlayToday.add(300))
		add_child(play)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
		flush()


## After sign-in: remember whether usage statistics are allowed (account_status reply).
func apply_status(status: Dictionary) -> void:
	set_analytics_allowed(bool((status.get("optional", {}) as Dictionary).get("analytics", false)))


## Fetch remote config: tuning values and feature flags (already decided for this player by the server).
func fetch_config() -> void:
	var r: Dictionary = await BackendService.call_rpc_ex("config_get")
	if r.ok and typeof(r.data) == TYPE_DICTIONARY:
		config = r.data


func value(name: String, default: Variant = null) -> Variant:
	return (config.get("values", {}) as Dictionary).get(name, default)


func flag(name: String, default := false) -> bool:
	return bool((config.get("flags", {}) as Dictionary).get(name, default))


func set_analytics_allowed(allowed: bool) -> void:
	analytics_allowed = allowed
	if not allowed:
		queue.clear()


## Queue one event. Values are turned into plain strings/whole numbers; the server drops anything not on its list.
func track(name: String, props := {}) -> void:
	if not analytics_allowed or NetService.is_server_mode():
		return
	var clean := {}
	for k in props:
		var v: Variant = props[k]
		clean[str(k)] = v if typeof(v) == TYPE_INT else str(v).to_lower()
	queue.append({"name": name, "props": clean})
	if queue.size() > QUEUE_MAX:
		queue = queue.slice(queue.size() - QUEUE_MAX)
	if queue.size() >= BATCH:
		flush()


func flush() -> void:
	if queue.is_empty() or not analytics_allowed or BackendService.session_token.is_empty():
		return
	var batch := queue.slice(0, BATCH)
	queue = queue.slice(BATCH)
	var r: Dictionary = await BackendService.call_rpc_ex("track", {"events": batch})
	if r.ok:
		sent += batch.size()
	elif int(r.get("code", 0)) == 0:
		queue = batch + queue   # offline: try again next time
