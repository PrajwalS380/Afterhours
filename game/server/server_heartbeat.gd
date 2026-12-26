class_name ServerHeartbeat
extends Node
## Checks this game server in with Nakama's match allocator every second (OPS-008) and receives the match
## assignment (token, seed, players to wait for). Configured from the environment:
##   NAKAMA_URL (e.g. http://nakama:7350), NAKAMA_HTTP_KEY, SERVER_ID, GAME_SERVER_PUBLIC_HOST, port.
## Without NAKAMA_URL the server keeps the fixed GAME_SERVER_TOKEN (dev/tests).

const INTERVAL := 1.0
const MAX_LIFETIME := 25.0 * 60.0     ## OPS-008: a server process never outlives 25 minutes
const FIGHT_LOBBY_S := 60.0          ## a fight night waits this long after the first fighter for the rest
const SIEGE_LIFETIME := 65.0 * 60.0   ## the weekly siege (D-1110): its 50-minute slot plus the lobby and the report

signal kv_match(reply: Dictionary)

var host_match: ServerMatch
var url := ""
var http_key := ""
var server_id := ""
var public_host := ""
var region := ""                         ## MM-006: where this server runs (GAME_REGION; empty = the allocator's default)
var port := 7777
var token := ""
var _timer := 0.0
var _busy := false
var _lifetime := 0.0


static func from_environment(match_host: ServerMatch, game_port: int) -> ServerHeartbeat:
	var hb := ServerHeartbeat.new()
	hb.host_match = match_host
	hb.url = OS.get_environment("NAKAMA_URL").trim_suffix("/")
	hb.http_key = OS.get_environment("NAKAMA_HTTP_KEY")
	hb.server_id = OS.get_environment("SERVER_ID")
	hb.public_host = OS.get_environment("GAME_SERVER_PUBLIC_HOST")
	hb.region = OS.get_environment("GAME_REGION")
	hb.port = game_port
	return hb


func active() -> bool:
	return url != "" and http_key != "" and server_id != ""


func state() -> String:
	if host_match.mode == "hub" and host_match.hub:
		return "ended" if host_match.hub.closing else "hub"   # closing: the allocator sends nobody new
	if host_match.started:
		return "ended" if host_match._ended else "in_match"
	return "lobby" if not host_match._lobby.is_empty() else "idle"


func _process(delta: float) -> void:
	_lifetime += delta
	if _lifetime > (SIEGE_LIFETIME if host_match.mode == "siege" else MAX_LIFETIME):
		print("SERVER watchdog: lifetime reached, exiting")
		get_tree().quit(0)
	if not active():
		return
	_timer -= delta
	if _timer > 0.0 or _busy:
		return
	_timer = INTERVAL
	_beat()


func _beat() -> void:
	_busy = true
	var players := host_match._seat_of.size() if host_match.started else host_match._lobby.size()
	if host_match.hub:
		players = host_match.hub.people.size()
	var payload := JSON.stringify({"id": server_id, "host": public_host, "port": port, "state": state(), "players": players,
		"cert": NetService.server_cert_pem, "region": region})
	var http := HTTPRequest.new()
	http.timeout = 5.0
	add_child(http)
	var err := http.request("%s/v2/rpc/server_heartbeat?http_key=%s&unwrap" % [url, http_key.uri_encode()],
		PackedStringArray(["Content-Type: application/json"]), HTTPClient.METHOD_POST, payload)
	if err != OK:
		http.queue_free()
		_busy = false
		return
	var result: Array = await http.request_completed
	http.queue_free()
	_busy = false
	if result[1] != 200:
		return
	var reply: Variant = JSON.parse_string((result[3] as PackedByteArray).get_string_from_utf8())
	if typeof(reply) == TYPE_DICTIONARY and reply.has("bot_skill") and not host_match.started:
		host_match.bot_skill = clean_bot_skill(reply.bot_skill)   # LC-012: changes as players join the lobby
	if typeof(reply) == TYPE_DICTIONARY:
		host_match.team_chat = reply.get("team_chat") == true   # PHN-003: the owner's switch, read every beat
		host_match.squad_voice = reply.get("squad_voice") == true   # FUT-009: the owner's switch for squad voice
	if typeof(reply) == TYPE_DICTIONARY and reply.has("token") and str(reply.token) != token:
		token = str(reply.token)
		NetService.set_match_token(token)
		if not host_match.started:
			host_match.match_seed = int(reply.get("seed", host_match.match_seed))
			host_match.humans_expected = int(reply.get("humans", host_match.humans_expected))
			var m := str(reply.get("mode", ""))
			if m.begins_with("kv_"):             # a room of KAALVANSH: another kind of host takes over (S-31)
				set_process(false)
				kv_match.emit(reply)
				return
			host_match.mode = m if m in ["clue_hunt", "job", "hub", "night_shift", "contract", "last_run", "heist", "police", "siege", "fight_club", "territory", "last_train"] else "last_call"
			host_match.case_id = str(reply.get("case_id", ""))
			host_match.weather = str(reply.get("weather", ""))   # SYS-C4: the region's weather now, when the allocator knows it
			host_match.fill_bots = reply.get("bots", true) != false   # MM-007: a room can switch bot teams off
			host_match.clue_drops = []
			if host_match.mode == "clue_hunt" and host_match.case_id != "":
				_fetch_clue_drops(host_match.case_id)
			host_match.lastrun_info = {}
			if host_match.mode == "last_run":
				_fetch_last_run(token)
			host_match.heist_info = {}
			if host_match.mode == "heist":
				_fetch_heist(token)
			if host_match.mode == "fight_club":   # DR-019 (D-1116): the city says who each ticket is, with their rating
				host_match.fight_who = fight_who
				host_match.lobby_wait = FIGHT_LOBBY_S
			host_match.siege_info = {}
			if host_match.mode == "siege":
				host_match.siege_who = siege_who
				host_match.siege_result_sink = func(p: Dictionary) -> void: server_rpc("siege_result", p)
				host_match.siege_checkpoint_sink = func(p: Dictionary) -> void: server_rpc("siege_checkpoint", p)
				_fetch_siege(token)
		print("SERVER assigned a match by the allocator (seed %d, %d players)" % [host_match.match_seed, host_match.humans_expected])


## LC-012: the allocator's bot skill, kept inside 0.15–0.75 whatever arrives.
static func clean_bot_skill(v: Variant) -> float:
	if typeof(v) != TYPE_FLOAT and typeof(v) != TYPE_INT:
		return 0.4
	return clampf(float(v), 0.15, 0.75)


## Clue Hunt (SYS-M3): where the case's clues are and what they look like — never their text.
## If Nakama can't answer before the match starts, the match uses stand-in clues and reports no case (safe).
func _fetch_clue_drops(case_id: String) -> void:
	var http := HTTPRequest.new()
	http.timeout = 5.0
	add_child(http)
	var err := http.request("%s/v2/rpc/mystery_clue_drops?http_key=%s&unwrap" % [url, http_key.uri_encode()],
		PackedStringArray(["Content-Type: application/json"]), HTTPClient.METHOD_POST, JSON.stringify({"case_id": case_id}))
	if err != OK:
		http.queue_free()
		return
	var result: Array = await http.request_completed
	http.queue_free()
	var reply: Variant = JSON.parse_string((result[3] as PackedByteArray).get_string_from_utf8()) if result[1] == 200 else null
	var drops: Array = ClueHuntRules.clean_drops(reply.get("drops", []) if typeof(reply) == TYPE_DICTIONARY else [])
	if host_match.started or host_match.case_id != case_id:
		return
	if drops.is_empty():
		host_match.case_id = ""   # no real clues → nothing to report for this case
		print("SERVER clue drops unavailable; Clue Hunt uses stand-in clues")
		return
	host_match.clue_drops = drops
	print("SERVER Clue Hunt case ready (%d clues)" % drops.size())


## The Last Run (DR-051, D-1086): tonight's caches still closed, whether the booked player has tonight's key, and
## the real time to the siren. Without an answer the run starts as practice (seeded caches, no pay).
func _fetch_last_run(for_token: String) -> void:
	var reply: Variant = await server_rpc("night_lastrun_server", {"token": for_token})
	if host_match.started or token != for_token or typeof(reply) != TYPE_DICTIONARY:
		return
	host_match.lastrun_info = reply
	host_match.lastrun_claim = cache_claim
	print("SERVER Last Run ready (%d caches, key %s)" % [(reply.get("caches", []) as Array).size(), reply.get("key", false)])


## A heist (DR-055, D-1091): the target's layout for this crew. Without an answer the heist is played as practice
## on a practice layout of the same target (the report then pays nothing: the city checks the booking).
func _fetch_heist(for_token: String) -> void:
	var reply: Variant = await server_rpc("heist_server", {"token": for_token})
	if host_match.started or token != for_token or typeof(reply) != TYPE_DICTIONARY:
		return
	host_match.heist_info = reply
	host_match.case_id = str(reply.get("target", host_match.case_id))
	print("SERVER heist ready (%s, %s)" % [reply.get("target", "?"), reply.get("mode", "crew")])


## The weekly siege (DR-021, D-1110): this week's line-up, orders, bots and any saved state. Without an answer the
## siege is played as practice (nothing is reported: the sinks only send with a line-up).
func _fetch_siege(for_token: String) -> void:
	var reply: Variant = await server_rpc("siege_server", {"token": for_token})
	if host_match.started or token != for_token or typeof(reply) != TYPE_DICTIONARY or not reply.get("attack") is Array:
		return
	host_match.siege_info = reply
	print("SERVER siege line-up ready (%d attacking crews, %s)" % [(reply.attack as Array).size(), reply.get("state", "?")])


## Each ticket's user id, checked by the city ("" for a forged or foreign ticket): seats go by user (T-35).
func siege_who(tickets: Array) -> Array:
	var reply: Variant = await server_rpc("siege_who", {"token": token, "tickets": tickets})
	return reply.get("users", []) if typeof(reply) == TYPE_DICTIONARY and reply.get("users") is Array else []


## Fight nights (D-1116): each ticket's user and fight rating ({} for a ticket that isn't for this night).
func fight_who(tickets: Array) -> Array:
	var reply: Variant = await server_rpc("fight_night_who", {"token": token, "tickets": tickets})
	return reply.get("fighters", []) if typeof(reply) == TYPE_DICTIONARY and reply.get("fighters") is Array else []


## Opens a cache for the booked player: {ok, paid} or {ok: false, text} with the city server's reason.
func cache_claim(cache_id: String) -> Dictionary:
	var http := HTTPRequest.new()
	http.timeout = 5.0
	add_child(http)
	var err := http.request("%s/v2/rpc/night_cache_claim?http_key=%s&unwrap" % [url, http_key.uri_encode()],
		PackedStringArray(["Content-Type: application/json"]), HTTPClient.METHOD_POST, JSON.stringify({"token": token, "cache_id": cache_id}))
	if err != OK:
		http.queue_free()
		return {"ok": false, "text": ""}
	var result: Array = await http.request_completed
	http.queue_free()
	var reply: Variant = JSON.parse_string((result[3] as PackedByteArray).get_string_from_utf8())
	if result[1] == 200 and typeof(reply) == TYPE_DICTIONARY:
		return {"ok": reply.get("ok", false) == true, "paid": int(reply.get("paid", 0))}
	# Nakama's error replies carry the RPC's own message ("Someone got there first.", "Your crew has opened 2 …").
	var text := str(reply.get("message", reply.get("error", ""))) if typeof(reply) == TYPE_DICTIONARY else ""
	return {"ok": false, "text": text.left(120)}


## Calls a game-server-only Nakama RPC; the parsed reply, or null.
func server_rpc(rpc_name: String, payload: Dictionary) -> Variant:
	var http := HTTPRequest.new()
	http.timeout = 5.0
	add_child(http)
	var err := http.request("%s/v2/rpc/%s?http_key=%s&unwrap" % [url, rpc_name, http_key.uri_encode()],
		PackedStringArray(["Content-Type: application/json"]), HTTPClient.METHOD_POST, JSON.stringify(payload))
	if err != OK:
		http.queue_free()
		return null
	var result: Array = await http.request_completed
	http.queue_free()
	return JSON.parse_string((result[3] as PackedByteArray).get_string_from_utf8()) if result[1] == 200 else null


## HUB-003: who may not see whom in the hub, and each ticket's verified user id (Nakama's hub_blocks).
func hub_blocks(tickets: Array) -> Variant:
	return await server_rpc("hub_blocks", {"token": token, "tickets": tickets})


## HUB-003 telemetry: seconds someone spent in the hub (no ids).
func hub_report(seconds: int) -> void:
	await server_rpc("hub_report", {"seconds": seconds})
## Sends one cheat_flag request (SAF-016, D-167) to Nakama; moderators review it, nothing is automatic. A couple of
## retries: a repeat only adds the same flags again, which is capped at 50 per player per match on the server.
func send_cheat_flags(payload: Dictionary) -> void:
	var body := JSON.stringify(payload)
	for attempt in 2:
		var http := HTTPRequest.new()
		http.timeout = 8.0
		add_child(http)
		var err := http.request("%s/v2/rpc/cheat_flag?http_key=%s&unwrap" % [url, http_key.uri_encode()],
			PackedStringArray(["Content-Type: application/json"]), HTTPClient.METHOD_POST, body)
		var code := 0
		if err == OK:
			var result: Array = await http.request_completed
			code = int(result[1])
		http.queue_free()
		if code == 200:
			return
		print("SERVER cheat flags attempt %d failed (HTTP %d)" % [attempt + 1, code])
		await get_tree().create_timer(2.0).timeout


## Sends the end-of-match report to Nakama (Agent B's match_roster RPC, T-35). Retries a few times: Nakama
## counts the same match_id only once, so repeating is safe.
## PHN-003: one free team-chat message through Nakama's D-111 rule → {allowed, text}. Any failure → not allowed
## (a message that can't be checked is never sent).
func check_team_text(text: String) -> Dictionary:
	var http := HTTPRequest.new()
	http.timeout = 4.0
	add_child(http)
	var err := http.request("%s/v2/rpc/team_chat_check?http_key=%s&unwrap" % [url, http_key.uri_encode()],
		PackedStringArray(["Content-Type: application/json"]), HTTPClient.METHOD_POST, JSON.stringify({"text": text}))
	if err != OK:
		http.queue_free()
		return {"allowed": false, "text": ""}
	var result: Array = await http.request_completed
	http.queue_free()
	var reply: Variant = JSON.parse_string((result[3] as PackedByteArray).get_string_from_utf8()) if result[1] == 200 else null
	if typeof(reply) != TYPE_DICTIONARY or reply.get("allowed") != true or typeof(reply.get("text")) != TYPE_STRING:
		return {"allowed": false, "text": ""}
	return {"allowed": true, "text": str(reply.text).left(ServerMatch.TEAM_TEXT_MAX)}


## D-111: one in-match chat report (tickets + the partner's last lines). Fire and forget, a couple of retries.
func report_team_chat(payload: Dictionary) -> void:
	var body := JSON.stringify(payload)
	for attempt in 3:
		var http := HTTPRequest.new()
		http.timeout = 6.0
		add_child(http)
		var err := http.request("%s/v2/rpc/team_chat_report?http_key=%s&unwrap" % [url, http_key.uri_encode()],
			PackedStringArray(["Content-Type: application/json"]), HTTPClient.METHOD_POST, body)
		var code := 0
		if err == OK:
			var result: Array = await http.request_completed
			code = int(result[1])
		http.queue_free()
		if code == 200 or (code >= 400 and code < 500):
			return   # done, or refused for good (fake ticket, daily limit): retrying won't help
		await get_tree().create_timer(2.0 * (attempt + 1)).timeout
	print("SERVER chat report not delivered")


func send_report(payload: Dictionary) -> void:
	var body := JSON.stringify(payload)
	for attempt in 4:
		var http := HTTPRequest.new()
		http.timeout = 8.0
		add_child(http)
		var err := http.request("%s/v2/rpc/match_roster?http_key=%s&unwrap" % [url, http_key.uri_encode()],
			PackedStringArray(["Content-Type: application/json"]), HTTPClient.METHOD_POST, body)
		var code := 0
		if err == OK:
			var result: Array = await http.request_completed
			code = int(result[1])
		http.queue_free()
		if code == 200:
			print("SERVER match report sent (%d players, %d events)" % [payload.players.size(), payload.events.size()])
			return
		print("SERVER match report attempt %d failed (HTTP %d)" % [attempt + 1, code])
		await get_tree().create_timer(2.0 * (attempt + 1)).timeout
