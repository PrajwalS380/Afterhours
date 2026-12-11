class_name RegionPing
extends RefCounted
## Ping to each server region (MM-006, D-1176). Asks the server for its regions (`mm_regions`), times a small HTTPS
## request to each (the region's ping URL, or our own backend's health check), keeps the best of 3 tries, and the
## lobby shows it. find_match gets {pings} so the matchmaker picks the closest region that has a game server.
## Only the numbers are sent, never anything else about the network.

const TRIES := 3
const TIMEOUT_S := 3.0

static var pings := {}                   ## region id → ms (missing = couldn't reach it)
static var names := {}                   ## region id → name ("Mumbai")
static var measured_ms := 0              ## when (ticks) the last measurement finished; 0 = never


## The best region and its ping: {id, name, ms}, or {} before a measurement.
static func best() -> Dictionary:
	var out := {}
	for id in pings:
		if out.is_empty() or int(pings[id]) < int(out.ms):
			out = {"id": id, "name": str(names.get(id, id)), "ms": int(pings[id])}
	return out


## "Ping 42 ms · Mumbai" for the lobby ("" before the first measurement).
static func label() -> String:
	var b := best()
	if b.is_empty():
		return ""
	return UiKit.t("Ping %d ms · %s") % [int(b.ms), b.name]


## Measures every region. Tests replace `requester(url) -> int ms or -1` and `regions() -> {ok, data}`.
static func refresh(requester := Callable(), regions := Callable()) -> void:
	var r: Dictionary
	if regions.is_valid():
		r = await regions.call()
	else:
		r = await BackendService.call_rpc_ex("mm_regions")
	if not r.ok or not (r.data is Dictionary):
		return
	var fresh := {}
	for reg in r.data.get("regions", []):
		var id := str(reg.get("id", ""))
		if id == "":
			continue
		names[id] = str(reg.get("name", id))
		var url := str(reg.get("ping_url", ""))
		if url == "":
			url = BackendService.base_url.trim_suffix("/") + "/healthcheck"
		var ms := -1
		for i in TRIES:
			var t: int
			if requester.is_valid():
				t = await requester.call(url)
			else:
				t = await _time_get(url)
			if t >= 0 and (ms < 0 or t < ms):
				ms = t
		if ms >= 0:
			fresh[id] = maxi(1, ms)
	pings = fresh
	measured_ms = maxi(1, Time.get_ticks_msec())


## One timed GET: milliseconds, or -1 if it failed.
static func _time_get(url: String) -> int:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return -1
	var http := HTTPRequest.new()
	http.timeout = TIMEOUT_S
	tree.root.add_child(http)
	var t0 := Time.get_ticks_msec()
	if http.request(url) != OK:
		http.queue_free()
		return -1
	var result: Array = await http.request_completed
	http.queue_free()
	if int(result[0]) != HTTPRequest.RESULT_SUCCESS:
		return -1
	return Time.get_ticks_msec() - t0
