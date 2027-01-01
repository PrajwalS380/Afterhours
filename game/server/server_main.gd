extends Node
## Entry point of the dedicated game server (OPS-004).
## Usage: afterhours_server --headless -- --port 7777 --match-id dev --token <secret>
## The token can also come from the GAME_SERVER_TOKEN environment variable (preferred in Docker,
## because command-line arguments are visible to other processes on the machine).

const Cmdline := preload("res://game/core/cmdline.gd")


func _ready() -> void:
	var args := Cmdline.current()
	var port := int(args.get("port", NetService.DEFAULT_PORT))
	var match_id := str(args.get("match-id", "dev"))
	var token := str(args.get("token", OS.get_environment("GAME_SERVER_TOKEN")))
	var allocated := OS.get_environment("NAKAMA_URL") != ""
	if (token.is_empty() or token == "true") and not allocated:
		printerr("SERVER FAILED: no token. Pass --token, set GAME_SERVER_TOKEN, or configure the allocator (NAKAMA_URL).")
		get_tree().quit(2)
		return
	if token == "true":
		token = ""
	var dtls := not args.has("no-dtls")   # --no-dtls: unencrypted, for local experiments only
	# A survival night takes 50, and so does a room, which comes to a server without a mode: lines for them, and for those
	# whose old one isn't given up yet (LB-4, LB-5).
	var most := KvSurviveIsland.LINES if str(args.get("mode", "")) in ["survive", ""] or str(args.mode).begins_with("kv_") else NetService.MAX_CLIENTS
	var err := NetService.start_server(port, match_id, token, dtls, most)
	if err != OK:
		printerr("SERVER FAILED: ", NetService.status_message)
		get_tree().quit(1)
		return
	# The certificate is public (it's what phones check the server against); tests read it from this line.
	if dtls:
		print("SERVER CERT ", Marshalls.utf8_to_base64(NetService.server_cert_pem))
	print("SERVER READY port=%d match=%s encrypted=%s" % [port, match_id, dtls])
	if str(args.get("mode", "")) == "survive":    # Kaalvansh: a shared survival night (S-13)
		var place := KvSurviveIsland.new()
		place.level = int(args.get("level", 1))
		place.seed_ = int(args.get("seed", 0))
		place.speed = float(args.get("night-speed", 1.0))      # tests only
		var line := KvBrain.from_environment()
		add_child(line)
		if line.active():
			place.brain = line.ask
			line.port = port
			line.state = "survive"
			line.island = place
		add_child(place)
		return
	if str(args.get("mode", "")).begins_with("kv_"):      # tests: a room's match without an allocator
		var seats := range(int(args.get("humans", 2))).map(func(i: int) -> Dictionary: return {"id": "u%d" % i, "name": "Friend %d" % (i + 1), "team": i % int(args.get("teams", 1))})
		_room({"mode": args.mode, "level": int(args.get("level", 1)), "team_size": int(args.get("team-size", 0)), "rules": JSON.parse_string(str(args.get("rules", "{}"))), "seats": seats},
			port, int(args.get("seed", 0)), float(args.get("night-speed", 1.0)))
		return
	if str(args.get("mode", "")) == "night":      # Kaalvansh: a shared night, no match and no allocator yet
		var island := KvIsland.new()
		island.bots = int(args.get("bots", 0))
		island.in_street = args.has("in-street")
		island.minute = float(args.get("minute", 0.0))
		var brain := KvBrain.from_environment()
		add_child(brain)
		if brain.active():
			island.brain = brain.ask
			brain.port = port
			brain.island = island
			print("SERVER cases come from the brain")
		add_child(island)
		return
	# Host an online LAST CALL match (Step 1.7). --humans: players to wait for; --lobby-wait: seconds.
	var host := ServerMatch.new()
	host.humans_expected = int(args.get("humans", 2))
	host.lobby_wait = float(args.get("lobby-wait", 20.0))
	# Test stacks only: short matches so CI can play one to the end (never set in real deployments).
	host.match_seconds = float(args.get("match-seconds", OS.get_environment("MATCH_SECONDS")))
	host.match_seed = int(args.get("seed", 0))
	var mode_arg := str(args.get("mode", ""))
	host.mode = mode_arg if mode_arg in ["clue_hunt", "job", "hub", "night_shift", "contract", "last_run", "heist", "police", "siege", "fight_club", "territory", "last_train"] else "last_call"   # tests; the allocator sets it too
	host.approach = str(args.get("approach", ""))
	host.weather = str(args.get("weather", ""))   # SYS-C4 tests: clear, fog, snow, …; the allocator sends it too
	host.drive_boat = args.has("drive-boat")   # SYS-D3 tests: start by the speedboat at the Docks pier
	host.drive_test = args.has("drive-test")   # SYS-W12 test stacks only: a car parked beside the first player
	if str(args.get("lineup", "")) != "":   # siege tests (D-1110): a line-up file in place of the city's siege_server
		var lineup: Variant = JSON.parse_string(FileAccess.get_file_as_string(str(args.lineup)))
		host.siege_info = lineup if lineup is Dictionary else {}
	host.case_id = str(args.get("kind", ""))   # contract tests (DR-051): the contract kind; the allocator sends it as case_id
	host.tuning_path = str(args.get("tuning", OS.get_environment("AH_TUNING_FILE")))   # LC-014: re-read every match   # job tests; otherwise the party leader's hello decides
	add_child(host)
	var heartbeat := ServerHeartbeat.from_environment(host, port)
	add_child(heartbeat)
	heartbeat.kv_match.connect(func(reply: Dictionary) -> void:
		host.queue_free()
		heartbeat.queue_free()
		var kv: Dictionary = reply.kv if reply.get("kv") is Dictionary else {}
		kv.mode = reply.mode
		_room(kv, port, int(reply.get("seed", 0)), float(args.get("night-speed", 1.0))))
	if heartbeat.active():
		host.report_sink = heartbeat.send_report
		host.team_text_check = heartbeat.check_team_text   # PHN-003
		host.team_chat_report = heartbeat.report_team_chat   # D-111
		host.hub_blocks_source = heartbeat.hub_blocks   # HUB-003
		host.hub_report_sink = heartbeat.hub_report
		host.cheat_sink = heartbeat.send_cheat_flags
		print("SERVER using the match allocator as %s" % heartbeat.server_id)


## A room's match; after it this process ends, and a fresh one takes its place.
func _room(match_: Dictionary, port: int, seed_: int, quick: float) -> void:
	match_.seats = match_.seats.filter(func(s: Variant) -> bool: return s is Dictionary) if match_.get("seats") is Array else []
	match_.rules = match_.rules if match_.get("rules") is Dictionary else {}
	var place := KvRoomIsland.new()
	place.match_ = match_
	place.seed_ = seed_
	place.speed = quick
	var line := KvBrain.from_environment()
	add_child(line)
	if line.active():
		place.brain = line.ask
		line.port = port
		line.state = "in_match"
		line.island = place
	place.done.connect(func() -> void:
		line.state = "ended"
		get_tree().create_timer(4.0).timeout.connect(func() -> void: get_tree().quit(0)))
	add_child(place)
