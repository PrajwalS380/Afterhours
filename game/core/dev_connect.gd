extends RefCounted
## "Connect to the dev server" flow (OPS-005/008), shared by the boot screen and CI tests:
## 1. sign in to Nakama with the dev device ID  2. ask the match allocator for a game server (find_match)
## 3. connect over UDP. find_match is a queue (T-38): we poll it until it hands us a server.
## The allocator gives every match a fresh token; the game server learns it on its next
## check-in (≤1 s), so the first attempt may be refused — we retry for ~12 s.

const ATTEMPTS := 8
const RETRY_WAIT := 1.5               ## 8 × 1.5 s covers a slow first check-in on busy CI machines

const POLL_WAIT := 2.0                ## matchmaking queue (T-38): ask again every 2 s…
const QUEUE_MAX_S := 120.0            ## …for up to 2 minutes
const RANKED_MAX_S := 600.0           ## ranked has no bots (MM-011): waits can be longer, so up to 10 minutes

## Returns "" on success (game server connection started), otherwise a short reason.
## `on_status` (optional) gets queue messages like "Finding players… 6 s" to show while waiting.
## `mode`: "last_call" (default) or "clue_hunt" (L-2): each mode has its own queue.
static func run(on_status := Callable(), mode := "last_call") -> String:
	if not await BackendService.sign_in_dev():
		return BackendService.status_message
	var info := {}
	var started := Time.get_ticks_msec()
	if RegionPing.measured_ms == 0:
		await RegionPing.refresh()   # MM-006: once per app run, so the matchmaker knows the closest region
	while true:
		var body := {"mode": mode, "pings": RegionPing.pings}
		var world = Settings.get_value("profile", "world_id")   # SYS-C4: my World's weather comes to the match
		if world != null and str(world) != "":
			body["world_id"] = str(world)
		var r: Dictionary = await BackendService.call_rpc_ex("find_match", body)
		if not r.ok:
			return str(r.error)
		info = r.data if typeof(r.data) == TYPE_DICTIONARY else {}
		if info.has("host"):
			break
		var max_s := RANKED_MAX_S if mode == "ranked" else QUEUE_MAX_S
		if not info.get("queued", false) or Time.get_ticks_msec() - started > max_s * 1000.0:
			await BackendService.call_rpc_ex("mm_cancel")
			return "No match found right now — try again in a moment."
		if on_status.is_valid():
			on_status.call("%s %d s" % [str(info.get("message", "Finding players…")), int(info.get("waited_s", 0))])
		await Engine.get_main_loop().create_timer(POLL_WAIT).timeout
	return await join(info)


## Connects to a match the server already handed out (find_match, or a private room's start, MM-007):
## {host, port, token, cert, ticket, duo, mode, case_id?, group_id?}. Returns "" or a short reason.
static func join(info: Dictionary) -> String:
	NetService.match_ticket = str(info.get("ticket", ""))
	NetService.match_duo = str(info.get("duo", ""))
	NetService.match_mode = str(info.get("mode", "last_call"))
	NetService.match_case_id = str(info.get("case_id", ""))       # Clue Hunt: no answer, only the case id
	if NetService.match_case_id != "":
		Settings.set_value("profile", "last_case", NetService.match_case_id)   # the profile's "Evidence board" opens it
	NetService.match_group_id = str(info.get("group_id", ""))     # SYS-M6: party id / pair_ / solo_
	for attempt in ATTEMPTS:
		var err := NetService.connect_to_server(str(info["host"]), int(info.get("port", 7777)), str(info.get("token", "")),
			str(info.get("cert", "")))
		if err != OK:
			return NetService.status_message
		while NetService.status == NetService.Status.CONNECTING:
			await Engine.get_main_loop().process_frame
		if NetService.status == NetService.Status.CONNECTED:
			return ""
		await Engine.get_main_loop().create_timer(RETRY_WAIT).timeout
	return NetService.status_message
