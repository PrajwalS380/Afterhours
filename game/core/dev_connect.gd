extends RefCounted
## "Connect to the dev server" flow (OPS-005/008), shared by the boot screen and CI tests:
## 1. sign in to Nakama with the dev device ID  2. ask the match allocator for a game server (find_match)
## 3. connect over UDP. The allocator gives every match a fresh token; the game server learns it on its next
## check-in (≤1 s), so the first attempt may be refused — we retry for ~12 s.

const ATTEMPTS := 8
const RETRY_WAIT := 1.5               ## 8 × 1.5 s covers a slow first check-in on busy CI machines

## Returns "" on success (game server connection started), otherwise a short reason.
static func run() -> String:
	if not await BackendService.sign_in_dev():
		return BackendService.status_message
	var info: Variant = await BackendService.call_rpc("find_match")
	if typeof(info) != TYPE_DICTIONARY or not info.has("host"):
		return "No game server is free right now — try again in a moment."
	NetService.match_ticket = str(info.get("ticket", ""))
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
