extends RefCounted
## Stage 0 "connect to the dev server" flow (OPS-005), shared by the boot screen and CI tests:
## 1. sign in to Nakama with the dev device ID  2. ask Nakama where the game server is
## 3. connect to the game server over UDP and start pinging.
## Stage 1 replaces step 2 with matchmaking + the allocator (OPS-008).

## Returns "" on success (game server connection started), otherwise a short reason.
static func run() -> String:
	if not await BackendService.sign_in_dev():
		return BackendService.status_message
	var info: Variant = await BackendService.call_rpc("dev_game_server")
	if typeof(info) != TYPE_DICTIONARY or not info.has("host"):
		return "Signed in, but could not get the game server address."
	var err := NetService.connect_to_server(str(info["host"]), int(info.get("port", 7777)), str(info.get("token", "")))
	if err != OK:
		return NetService.status_message
	return ""
