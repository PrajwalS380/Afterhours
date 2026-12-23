class_name ServerMatch
extends Node3D
## Runs an online LAST CALL, Clue Hunt or Glass Towers job match (mode "job", DR-016, D-1052), or one night contract
## (mode "contract", DR-051, D-1085: case_id = the contract kind) on the dedicated game server (Step 1.7, T-26). Authoritative: the server
## owns positions, hits, loot, extraction and results; phones only send InputCommands.
##   Lobby → players join; the match starts when `humans_expected` have joined or the lobby timer runs out.
##          Humans fill duo seats in order, so strangers are paired as duos (D-11); bots fill the rest.
##   Tick  → apply each human's next command (lag-compensated shots), bots and rules run, then every phone
##          gets a snapshot (NetProtocol.SNAP) 30 times a second.
##   Reconnect (MM-010) → a dropped player's seat is held for RECONNECT_WINDOW; same name rejoins it.

const EVENT_BURST := 5               ## team pings/chat per player within EVENT_WINDOW_MS; more are dropped
const EVENT_WINDOW_MS := 3000
const MAX_QUEUE := 8                 ## commands waiting per player; more = drop the oldest (keeps latency low)
const RECONNECT_WINDOW := 90.0       ## MM-010: the character waits crouched this long
const END_LINGER := 15.0             ## seconds to keep serving results before the process exits

## Live tuning file read at the start of every LAST CALL / Clue Hunt match (LC-014 AC3, D-1057). "" = built-in.
var tuning_path := ""
const BOT_SPREAD := 0.1
var humans_expected := 2
var lobby_wait := 20.0
var match_seed := 0
var mode := "last_call"              ## "clue_hunt" from the allocator (L-2) or --mode (tests)
var case_id := ""                    ## Clue Hunt: the case (from the allocator)
var weather := ""                    ## SYS-C4: this match's weather (allocator or --weather); "" = the default
var drive_boat := false              ## tests only (--drive-boat): the first two players start on the pier by the speedboat
var drive_test := false              ## tests only (net_drive_smoke.sh): park the sedan beside seat 0 at the start
var fill_bots := true                ## false: a private room with bots off (MM-007, from the allocator)
var hub: HubServer                   ## mode "hub" (HUB-003): the Night Market hub runs here instead of a match
## Set by server_main when the allocator is used: Nakama's hub_blocks and hub_report for the hub.
var hub_blocks_source: Callable
var hub_report_sink: Callable
var lastrun_info := {}               ## Last Run (D-1086): night_lastrun_server's reply; empty = practice (tests, no Nakama)
var lastrun_claim: Callable          ## (cache_id) → {ok, paid} | {ok: false, text}: asks the city server
var heist_info := {}                 ## heist (D-1091): heist_server's reply {layout, target, mode, world}; empty = practice
var siege_info := {}                 ## siege (D-1110): siege_server's reply {world_id, week, defend, attack, bots, resume}; empty = practice
var siege_result_sink: Callable      ## (payload) → posts siege_result to the city (unset = practice, nothing sent)
var siege_checkpoint_sink: Callable  ## (payload) → posts siege_checkpoint (a crash resumes from it next week)
var _siege_crew_ids: Array = []      ## attacking crew i's city crew id ("" in practice)
var _siege_cp_timer := 0.0
var _siege_seat_of_key := {}         ## line-up key (user id, "#i" in practice) → seat
var _siege_bots_ok := true           ## empty defender seats may be bots (AC8)
var siege_who: Callable              ## (tickets) → [user id or ""], checked by the city; unset (tests) = the ticket's own id
var _siege_uid := {}                 ## peer → checked user id
var _heist_intel := {}
## Fight nights (DR-019 part 3, D-1116): who each ticket is, with their fight rating (the city's fight_night_who).
## Unset (tests, practice) = everyone is let in at rating 1000.
var fight_who: Callable              ## (tickets) → [{user, rating} or {}]
var _fight_starting := false
var clue_drops: Array = []           ## Clue Hunt: [{clueId, kind, spawnTag}] from mystery_clue_drops; empty = stand-ins
var game                            ## LastCallMatch, or JobMatch when mode == "job" (DR-016)
var approach := ""                   ## job: "quiet" | "loud"; "" = what the party leader's hello asks for
var bot_skill := 0.4                 ## LC-012: from the allocator (the lobby's hidden MMR → 0.15–0.75); bots spread ±0.1
var started := false
var tick := 0

var _lobby: Array[int] = []          ## peers waiting, in join order
var _lobby_timer := -1.0
var _seat_of := {}                   ## peer → seat
var _peer_of := {}                   ## seat → peer
var _names := {}                     ## seat → player name (reconnects)
var _orphaned := {}                  ## seat → seconds since the player dropped
var _event_times := {}               ## seat → recent event times (ms), for the spam limit
var _queues := {}                    ## seat → Array[InputCommand]
var _last := {}                      ## seat → last InputCommand applied
var _acks := {}                      ## seat → newest command tick applied
var _late := {}                      ## seat → LatePhone
var _heard := {}                     ## seat → true once its phone has sent a command (it may still be loading before)
var _lagcomp := LagCompensation.new()
var _shots: Array = []
var _loot_by_id := {}
var _next_loot_id := 1
var _state_timer := 0.0
const JOB_STATE_EVERY := 0.25        ## job: stage, progress bars and bags 4 times a second
var _ended := false
## PHN-003 (D-111): free team chat. Off unless the owner switches it on (remote config value `team_chat`, sent with
## every heartbeat); every message is checked by Nakama's rule first, and a message that can't be checked is dropped.
var team_chat := false
var team_text_check: Callable                 ## ServerHeartbeat.check_team_text (unset on dev servers → no free text)
var team_chat_report: Callable       ## (payload) → posts team_chat_report to Nakama (D-111 report button)
const REPORT_CATEGORIES := ["harassment", "sexual_content", "hate", "scam", "underage", "other"]
const REPORT_KEEP := 5                ## lines my partner sent me that go with a report as evidence
var _chat_heard := {}                ## seat → last REPORT_KEEP free-text lines its partner sent it
var _reported := {}                  ## seat → true once it reported its partner this match
const TEAM_TEXT_MAX := 120
## FUT-009 squad voice (D-1203): teammates talk through this server. Off unless the owner switches it on (remote config
## `squad_voice`, sent with every heartbeat). Each phone says whether its voice is on and whether it talks with
## strangers (off by default, AC3); partners from the same party (same duo key) count as friends. Nothing is recorded.
var squad_voice := false
const VOICE_PER_SECOND := 30          ## a phone sends 25 packets a second while someone speaks
var _voice_prefs := {}               ## seat → {on, strangers}
var _voice_count := {}               ## seat → [window start ms, packets]
var _voice_heard := {}               ## seat → {speaker seat: true}, for reports
var voice_out: Callable              ## (peer, bytes) → tests; unset = NetService.send_packet
var match_seconds := 0.0             ## > 0: end matches early (CI only, env MATCH_SECONDS)
var report := MatchReport.new()      ## end-of-match report for Nakama (T-35)
var cheats := CheatWatch.new()       ## SAF-016 flags for moderators (L-8); never an automatic ban
## Where the finished report goes (ServerHeartbeat.send_report when the allocator is used); unset = not sent.
var report_sink: Callable
## Where cheat flags go (ServerHeartbeat.send_cheat_flags); one call per cheat_flag request. Unset = not sent.
var cheat_sink: Callable


func _ready() -> void:
	NetService.peer_joined.connect(_on_peer_joined)
	NetService.peer_left.connect(_on_peer_left)
	NetService.packet_received.connect(_on_packet)
	NetService.event_received.connect(_on_event)
	if match_seed == 0:
		match_seed = randi() % 1000000 + 1
	cheats.tick_rate = Engine.physics_ticks_per_second


# ---------------------------------------------------------------- lobby

## The hub node, made the first time someone arrives at a hub server.
func hub_node() -> HubServer:
	if hub == null:
		hub = HubServer.new()
		hub.name = "Hub"
		hub.blocks_source = hub_blocks_source
		hub.report_sink = hub_report_sink
		add_child(hub)
		started = true
	return hub


## Lobby order → seat order: pairs that share a duo key first (two seats each), then everyone else in arrival
## order. A key whose partner never came counts as solo. Returns indices into `duo_keys`.
static func seat_order(duo_keys: Array) -> Array:
	var pairs := []
	var solos := []
	var first_of := {}
	for i in duo_keys.size():
		var k := str(duo_keys[i])
		if k == "":
			solos.append(i)
		elif first_of.has(k):
			pairs.append_array([first_of[k], i])
			first_of.erase(k)
		else:
			first_of[k] = i
	solos.append_array(first_of.values())
	solos.sort()
	return pairs + solos


func _on_peer_joined(peer: int) -> void:
	if mode == "hub":
		hub_node().join(peer)   # HUB-003: the Night Market hub, not a match
		return
	var player_name := str(NetService.peer_hello.get(peer, {}).get("name", "Player"))
	if mode == "siege" and siege_who.is_valid() and not _siege_uid.has(peer):
		_siege_check(peer)   # comes back here once the city has checked the ticket
		return
	if started and mode == "siege" and _siege_late(peer):
		return
	if started:
		for seat in _orphaned:
			if _names.get(seat, "") == player_name:
				_attach(peer, seat)
				_orphaned.erase(seat)
				_send_join(peer)
				print("SERVER reconnect: %s back in seat %d" % [player_name, seat])
				return
		NetService.send_event(peer, {"type": "full", "text": "Match already running."})
		return
	_lobby.append(peer)
	if _lobby_timer < 0.0:
		_lobby_timer = lobby_wait
	_broadcast_lobby()
	if _lobby.size() >= humans_expected:
		_start()


func _broadcast_lobby() -> void:
	for p in _lobby:
		NetService.send_event(p, {"type": "lobby", "players": _lobby.size(), "needed": humans_expected,
			"starts_in": maxf(_lobby_timer, 0.0)})


func _start() -> void:
	WeatherRules.apply(weather)   # before the map and bots exist: grip and bot sight follow it (SYS-C4)
	if mode == "police":
		_start_police()
		return
	if mode == "territory":
		_start_territory()
		return
	if mode == "last_train":
		_start_last_train()
		return
	if mode == "heist":
		_start_heist()
		return
	if mode == "siege":
		_start_siege()
		return
	if mode == "fight_club":
		if not _fight_starting:
			_start_fight()
		return
	if mode == "job":
		_start_job()
		return
	if mode == "contract":
		_start_contract()
		return
	if mode == "last_run":
		_start_last_run()
		return
	started = true
	# Partners from the same find_match (same duo key, T-38) take seats 2k and 2k+1 — the same team.
	var keys := _lobby.map(func(p: int) -> String: return str(NetService.peer_hello.get(p, {}).get("duo", "")))
	var before := _lobby.duplicate()
	_lobby.assign(seat_order(keys).map(func(i: int) -> int: return before[i]))
	var humans := {}
	for i in mini(_lobby.size(), LastCallConfig.TEAMS * LastCallConfig.TEAM_SIZE):
		var player_name := str(NetService.peer_hello.get(_lobby[i], {}).get("name", "Player %d" % (i + 1)))
		humans[i] = player_name
		_names[i] = player_name
	var tuning_errors := LastCallTuning.load_file(tuning_path)
	if not tuning_errors.is_empty():
		print("SERVER tuning file ignored, using built-in values: %s" % "; ".join(tuning_errors))
	game = LastCallMatch.new()
	game.keep_tuning = true
	game.with_environment = false
	game.human_seats = humans
	game.fill_bots = fill_bots
	game.mode = mode
	game.clue_drops = clue_drops
	game.bot_difficulty_min = clampf(bot_skill - BOT_SPREAD, 0.1, 0.8)
	game.bot_difficulty_max = clampf(bot_skill + BOT_SPREAD, 0.1, 0.8)
	add_child(game)
	game.setup(match_seed)
	_rewind_bullets()
	if drive_test and game.map and game.map.vehicles.size() > 2 and not game.bodies.is_empty():
		var car: Vehicle = game.map.vehicles[2]
		var at: Vector3 = (game.bodies[0] as PlayerBody).global_position
		car.global_position = Vector3(at.x + 3.5, 0.05, at.z - 1.0)
		car.rotation.y = 0.0
	if drive_boat and game.map:
		for v: Vehicle in game.map.vehicles:
			if v.data.id == "bijli":
				v.global_position = Vector3(224.2, Waves.SEA_Y - v.data.draft, 293.0)
				v.rotation.y = PI
		for i in mini(2, game.bodies.size()):
			(game.bodies[i] as PlayerBody).global_position = Vector3(226.6, 0.05, 292.0 + i * 2.5)
	for i in humans:
		_attach(_lobby[i], i)
		var look := str(NetService.peer_hello.get(_lobby[i], {}).get("avatar", ""))
		game.bodies[i].avatar_code = AvatarRecipe.from_code(look).to_code() if look != "" else ""   # cleaned
	for seat in game.bodies.size():
		var b: PlayerBody = game.bodies[seat]
		b.shot_fired.connect(func(r: Dictionary) -> void:
			_shots.append({"seat": seat, "pos": r.position, "zone": r.zone, "damage": r.damage, "killed": r.killed}))
	for l in get_tree().get_nodes_in_group("loot"):
		_track_loot(l)
	get_tree().node_added.connect(func(n: Node) -> void:
		if n is LootItem and started:
			_track_loot.call_deferred(n)
			_broadcast_loot_spawn.call_deferred(n))
	game.rules.announced.connect(func(text: String, kind: String) -> void:
		NetService.send_event(0, {"type": "announce", "text": text, "kind": kind}))
	# Grenades (CBT-009): the server simulates them for real; clients replay the same arc from this event.
	for b in game.bodies:
		b.threw.connect(func(kind: String, pos: Vector3, vel: Vector3) -> void:
			NetService.send_event(0, {"type": "throw", "kind": kind, "pos": pos, "vel": vel}))
	game.rules.rescued.connect(func(who: PlayerBody, _by: PlayerBody) -> void:
		NetService.send_event(0, {"type": "rescued", "seat": game.bodies.find(who)}))
	game.rules.match_ended.connect(_on_match_ended)
	if mode == "night_shift":   # FUT-001: a 4-minute round at the end of the night
		game.rules.skip_to(LastCallConfig.NIGHT_SHIFT_START)
		game.rules.duration = LastCallConfig.NIGHT_SHIFT_END
	if match_seconds > 0.0:
		game.rules.duration = match_seconds + (game.rules.time if mode == "night_shift" else 0.0)
	_setup_report(humans)
	for i in humans:
		_send_join(_lobby[i])
	_lobby.clear()
	print("SERVER match %d started (%s): %d humans, %d bots, tuning %s" % [match_seed, mode, humans.size(),
		game.bodies.size() - humans.size(), LastCallTuning.tuning_id()])


## CBT-007 AC4: each tick of a bullet's flight is checked against the world as its shooter saw it.
func _rewind_bullets() -> void:
	var sim: BulletSim = game.bullets
	sim.rewind = func(lag: int, action: Callable) -> void:
		_lagcomp.with_rewind(tick, tick - lag, game.bodies, null, action)


func _attach(peer: int, seat: int) -> void:
	_heard.erase(seat)
	_late.erase(seat)
	_seat_of[peer] = seat
	_peer_of[seat] = peer
	_queues[seat] = []
	_acks[seat] = 0
	_last[seat] = InputCommand.new()


func _send_join(peer: int) -> void:
	if mode == "police":
		_send_police_join(peer)
		return
	if mode == "territory":
		_send_territory_join(peer)
		return
	if mode == "last_train":
		_send_last_train_join(peer)
		return
	if mode == "heist":
		_send_heist_join(peer)
		return
	if mode == "siege":
		_send_siege_join(peer)
		return
	if mode == "fight_club":
		_send_fight_join(peer)
		return
	if mode == "job":
		_send_job_join(peer)
		return
	if mode == "last_run":
		_send_last_run_join(peer)
		return
	if mode == "contract":
		_send_contract_join(peer)
		return
	var names := []
	var avatars := []
	for b in game.bodies:
		names.append(b.display_name)
		avatars.append((b as PlayerBody).avatar_code)
	var loot := []
	for id in _loot_by_id:
		var l: LootItem = _loot_by_id[id]
		if is_instance_valid(l) and l.is_in_group("loot"):
			loot.append([id, l.item_id, l.global_position, l.count()] + _clue_info(l))
	var ev := {"type": "join", "seed": match_seed, "seat": _seat_of[peer], "names": names, "avatars": avatars,
		"cut_order": game.rules.cut_order, "loot": loot, "tick": tick, "time": game.rules.time,
		"vaults_open": game.rules.vault_open.keys(), "mode": mode, "tuning": LastCallTuning.current, "team_chat": team_chat,
		"weather": WeatherRules.current, "squad_voice": squad_voice}
	if game.rules is ClueHuntRules:
		# Phones get the rough circles only, never the exact spots (SYS-M4 step 2). Clue items themselves are
		# synced as loot (they have to be seen to be picked up), with their kind for the label.
		ev["search_areas"] = (game.rules as ClueHuntRules).search_areas.map(func(a: Dictionary) -> Array:
			return [str(a.clue_id), a.pos, float(a.radius)])
	NetService.send_event(peer, ev)


## Clue Hunt: tells a duo (only them) how many clues each of them carries, for the HUD. Rivals learn about
## holders only through the map reveal (SYS-M4 Hold).
func _send_team_clues(team: int) -> void:
	var counts := {}
	for seat in game.bodies.size():
		if game.bodies[seat].team == team:
			counts[seat] = (game.bodies[seat] as PlayerBody).carried_clues.size()
	for seat in counts:
		if _peer_of.has(seat):
			NetService.send_event(_peer_of[seat], {"type": "clues", "counts": counts})


## Extra loot fields for clue items: [kind, dropped_by_team]. Never the clue's text (SYS-M3: that stays on Nakama).
func _clue_info(l: LootItem) -> Array:
	return [l.clue_kind, int(l.get_meta("dropped_by_team", -1))] if l.item_id == "clue" else []


# ---------------------------------------------------------------- loot sync

func _track_loot(l: LootItem) -> void:
	if not is_instance_valid(l) or l.net_id != 0:
		return
	l.net_id = _next_loot_id
	_next_loot_id += 1
	_loot_by_id[l.net_id] = l
	l.taken_away.connect(func() -> void: NetService.send_event(0, {"type": "loot_gone", "id": l.net_id}))
	l.came_back.connect(func() -> void: _broadcast_loot_spawn(l))


func _broadcast_loot_spawn(l: LootItem) -> void:
	if is_instance_valid(l) and l.net_id != 0:
		var ev := {"type": "loot", "id": l.net_id, "item": l.item_id, "pos": l.global_position, "amount": l.count()}
		if l.item_id == "clue":
			ev["clue"] = _clue_info(l)
		NetService.send_event(0, ev)


# ---------------------------------------------------------------- the tick

func _physics_process(dt: float) -> void:
	if mode == "hub":
		return   # the HubServer node runs its own loop
	if not started:
		if _lobby_timer >= 0.0 and not _lobby.is_empty():
			_lobby_timer -= dt
			if _lobby_timer <= 0.0:
				_start()
		return
	if _ended:
		return
	tick += 1
	report.tick(dt)
	_lagcomp.record(tick, game.bodies)
	for seat in _peer_of.keys() + _orphaned.keys():
		_apply_next(seat, dt)
	for seat in _orphaned.keys():
		_orphaned[seat] += dt
		if _orphaned[seat] > RECONNECT_WINDOW:
			_orphaned.erase(seat)
			_hand_to_bot(seat)
	if drive_test:                           # tests only: this one checks driving, so bots can't knock the drivers out (D-1619)
		for seat: int in _peer_of:
			(game.bodies[seat] as PlayerBody).vitals.health = Vitals.MAX_HEALTH
	var pre := NetProtocol.body_bytes(game.bodies) if not _seat_of.is_empty() else []
	for peer in _seat_of:
		var seat: int = _seat_of[peer]
		var relevant := SiegeMatch.relevance(game.bodies, seat, tick) if mode == "siege" else PackedByteArray()
		NetService.send_packet(peer, NetProtocol.encode_snapshot(tick, _acks[seat], game.bodies, seat, _shots,
			game.rules if game.rules is LastCallRules else null, relevant, pre, _vehicles()))
	_shots.clear()
	_state_timer -= dt
	if mode == "siege":
		if _state_timer <= 0.0:
			_state_timer = JOB_STATE_EVERY
			NetService.send_event(0, SiegeMatch.state_event(game.rules))
			for peer in _seat_of:
				NetService.send_event(peer, SiegeMatch.me_event(game.rules, game.bodies[_seat_of[peer]]))
		_siege_cp_timer -= dt
		if _siege_cp_timer <= 0.0 and game.rules.running:
			_siege_cp_timer = SIEGE_CHECKPOINT_EVERY
			_siege_checkpoint()
		return
	if mode == "fight_club":
		if _state_timer <= 0.0:
			_state_timer = JOB_STATE_EVERY
			NetService.send_event(0, {"type": "fight", "view": game.view()})
		return
	if mode == "police":
		if _state_timer <= 0.0:
			_state_timer = JOB_STATE_EVERY
			NetService.send_event(0, police_state(game))
		return
	if mode == "territory":
		if _state_timer <= 0.0:
			_state_timer = JOB_STATE_EVERY
			NetService.send_event(0, TerritoryMatch.state_event(game.rules))
		return
	if mode == "last_train":
		if _state_timer <= 0.0:
			_state_timer = JOB_STATE_EVERY
			NetService.send_event(0, LastTrainMatch.state_event(game.rules))
		return
	if mode == "heist":
		if _state_timer <= 0.0:
			_state_timer = JOB_STATE_EVERY
			NetService.send_event(0, heist_state(game))
			_send_hack_views()
		return
	if mode == "job":
		if _state_timer <= 0.0:
			_state_timer = JOB_STATE_EVERY
			NetService.send_event(0, job_state(game))
		return
	if mode == "contract":
		if _state_timer <= 0.0:
			_state_timer = JOB_STATE_EVERY
			NetService.send_event(0, contract_state(game))
		return
	if mode == "last_run":
		if _state_timer <= 0.0:
			_state_timer = LASTRUN_STATE_EVERY   # the van moves fast: 10 a second, the phone smooths between
			NetService.send_event(0, last_run_state(game))
		return
	if _state_timer <= 0.0:
		_state_timer = 1.0
		NetService.send_event(0, {"type": "state", "alerts": game.rules.alerts, "vaults_open": game.rules.vault_open.keys(),
			"payphone_used": game.rules.payphone_used.keys()})


## Did the player do anything this tick: move, turn, look, or press a button? (AFK check, B-18)
static func is_active(cmd: InputCommand, prev: InputCommand) -> bool:
	if cmd.move != Vector2.ZERO or cmd.buttons != 0 or cmd.action != 0:
		return true
	return prev != null and (absf(cmd.yaw - prev.yaw) > 0.001 or absf(cmd.pitch - prev.pitch) > 0.001)


func _apply_next(seat: int, dt: float) -> void:
	var body: PlayerBody = game.bodies[seat]
	var queue: Array = _queues.get(seat, [])
	var cmd: InputCommand
	if queue.is_empty() and not _heard.has(seat):
		# Still loading the world: stand still, and don't count ticks yet — otherwise the stand-ins run ahead of the
		# phone's own tick numbers and every real command would arrive looking old and be dropped.
		cmd = InputCommand.new()
		cmd.yaw = body.rotation.y
		body.apply_command(cmd, dt)
		return
	if queue.is_empty():
		# Late packet: keep doing the same thing, and count it as that tick's command — when the real one
		# arrives it is dropped, so the server never applies more commands than the phone did.
		cmd = (_last[seat] as InputCommand).duplicate_command()
		cmd.action = 0
		cmd.tick += 1
		_acks[seat] = cmd.tick
	else:
		cmd = queue.pop_front()
		_acks[seat] = cmd.tick
	var prev: InputCommand = _last.get(seat)
	_last[seat] = cmd
	if not _orphaned.has(seat):
		report.on_command(body, is_active(cmd, prev), dt)
	if _orphaned.has(seat):
		cmd = InputCommand.new()   # disconnected: stand still
		cmd.yaw = body.rotation.y
	if cmd.is_held(InputCommand.Flag.FIRE):
		body.view_lag_ticks = clampi(tick - cmd.view_tick, 0, LagCompensation.MAX_TICKS)   # bullets in flight (CBT-007)
		_lagcomp.with_rewind(tick, cmd.view_tick, game.bodies, body, func() -> void: body.apply_command(cmd, dt))
	else:
		body.apply_command(cmd, dt)
	if not _orphaned.has(seat):
		cheats.note_view(body, tick, cmd.view_tick)
		cheats.on_tick(body, cmd, tick, match_time(), dt)


## Seconds since the match started (for cheat flags' "when").
func match_time() -> float:
	return tick / maxf(1.0, cheats.tick_rate)


func _on_packet(peer: int, data: PackedByteArray) -> void:
	if mode == "hub":
		if hub:
			hub.on_packet(peer, data)
		return
	if started and _seat_of.has(peer) and not data.is_empty() and data[0] == NetProtocol.VOICE:
		relay_voice(_seat_of[peer], data, Time.get_ticks_msec())
		return
	if not started or not _seat_of.has(peer) or data.is_empty() or data[0] != NetProtocol.CMDS:
		return
	var seat: int = _seat_of[peer]
	var queue: Array = _queues[seat]
	var newest: int = _acks[seat]   # anything at or below this was applied (or stood in for)
	if not queue.is_empty():
		newest = (queue.back() as InputCommand).tick
	_heard[seat] = true
	var cmds := NetProtocol.decode_commands(data)
	if queue.is_empty():
		if not _late.has(seat):
			_late[seat] = LatePhone.new()
		newest = (_late[seat] as LatePhone).after(cmds, newest)
	for cmd in cmds:
		if cmd.tick > newest:
			queue.append(cmd)
			newest = cmd.tick
			cheats.on_command_received(game.bodies[seat], cmd, match_time())
	while queue.size() > MAX_QUEUE:
		queue.pop_front()


# ---------------------------------------------------------------- team messages (LC-013)

func _on_event(peer: int, raw: Dictionary) -> void:
	if mode == "hub":
		if hub:
			hub.on_event(peer, raw)
		return
	if not started or not _seat_of.has(peer):
		return
	var seat: int = _seat_of[peer]
	if mode == "heist" and str(raw.get("type", "")) == "hack":
		_heist_hack(peer, seat, raw, Time.get_ticks_msec())
		return
	if str(raw.get("type", "")) == "voice_prefs":   # FUT-009: my voice on/off and strangers on/off
		if allow_event(seat, Time.get_ticks_msec()):
			_voice_prefs[seat] = {"on": raw.get("on") == true, "strangers": raw.get("strangers") == true}
		return
	if str(raw.get("type", "")) == "report_chat":   # D-111: report my partner's chat, with what they sent me
		_report_chat(peer, seat, str(raw.get("category", "")))
		return
	if str(raw.get("type", "")) == "say":   # PHN-003: free team chat, checked by Nakama first
		var said := clean_say(raw, team_chat)
		if not said.is_empty() and allow_event(seat, Time.get_ticks_msec()):
			_team_say(peer, seat, said.text)
		return
	var ev := clean_team_event(raw)
	if ev.is_empty() or not allow_event(seat, Time.get_ticks_msec()):
		return
	if mode == "job" or mode == "heist":
		_job_team_event(seat, ev)
		return
	if mode == "siege" or mode == "territory" or mode == "last_train":
		var me: PlayerBody = game.bodies[seat]
		if ev.type == "ping":
			report.on_ping(me, ev.pos)
		for p in _peer_of:   # your own side only: crews, and the defenders with their allies
			if p != seat and (game.bodies[p] as PlayerBody).team == me.team:
				var fwd := ev.duplicate()
				fwd["from"] = me.display_name
				NetService.send_event(_peer_of[p], fwd)
		return
	if mode == "contract" or mode == "last_run" or mode == "police":
		return   # solo, or a partner on the radio: nobody to ping
	var mate_seat := seat ^ 1
	var me: PlayerBody = game.bodies[seat]
	var mate: PlayerBody = game.bodies[mate_seat]
	var kind: String = ev.type
	if kind == "ping":
		report.on_ping(me, ev.pos)
	if _peer_of.has(mate_seat):
		var fwd := ev.duplicate()
		fwd["from"] = me.display_name
		NetService.send_event(_peer_of[mate_seat], fwd)
	elif game.brain_of.has(mate) and not mate.is_out():
		var brain: BotBrain = game.brain_of[mate]
		var reply := "Copy."
		if kind == "ping" and not ev.enemy:
			brain.order_move(ev.pos)
			reply = "On it!"
		elif kind == "chat" and str(ev.get("text", "")) == "Go extract!":
			var target: Dictionary = game.bot_objective(mate)
			if not target.is_empty():
				brain.order_move(target.pos, 90.0)
				reply = "Heading to extraction!"
		NetService.send_event(peer, {"type": "chat", "from": mate.display_name, "text": reply})


## Only what the real app can send, rebuilt field by field: a preset phrase, or a ping at a spot on the map.
## Anything else (free text, odd types, extra fields, positions off the map) → {} and it is dropped.
static func clean_team_event(ev: Dictionary) -> Dictionary:
	match str(ev.get("type", "")):
		"chat":
			var text: Variant = ev.get("text")
			if typeof(text) == TYPE_STRING and LastCallConfig.QUICK_CHAT.has(text):
				return {"type": "chat", "text": text}
		"ping":
			var pos: Variant = ev.get("pos")
			if typeof(pos) == TYPE_VECTOR3 and (pos as Vector3).is_finite() and absf(pos.x) <= HarbourMap.HALF + 20.0 \
					and absf(pos.z) <= HarbourMap.HALF + 20.0 and pos.y > -10.0 and pos.y < 80.0:
				return {"type": "ping", "pos": pos, "enemy": ev.get("enemy") == true}
	return {}


## PHN-003: a free text message from the app, or {} (team chat off, not text, empty or over 120 characters).
static func clean_say(ev: Dictionary, enabled: bool) -> Dictionary:
	var text: Variant = ev.get("text")
	if not enabled or typeof(text) != TYPE_STRING:
		return {}
	var t := (text as String).strip_edges()
	if t == "" or t.length() > TEAM_TEXT_MAX:
		return {}
	return {"type": "say", "text": t}


## Sends checked free text to my human partner only (duo modes). Refused → only the sender hears it wasn't sent.
func _team_say(peer: int, seat: int, text: String) -> void:
	if not team_text_check.is_valid() or not mode in ["last_call", "clue_hunt", "case_file", "ranked"]:
		NetService.send_event(peer, {"type": "chat_refused"})
		return
	var r: Dictionary = await team_text_check.call(text)
	var mate_seat := seat ^ 1
	if r.get("allowed") != true:
		NetService.send_event(peer, {"type": "chat_refused"})
		return
	if _peer_of.has(mate_seat):
		var heard: Array = _chat_heard.get(mate_seat, [])
		heard.append(str(r.text))
		_chat_heard[mate_seat] = heard.slice(-REPORT_KEEP)
		NetService.send_event(_peer_of[mate_seat], {"type": "chat", "from": (game.bodies[seat] as PlayerBody).display_name,
			"text": str(r.text), "free": true})


## D-111: a player reports their partner from the match. The game server vouches for who both are (their signed
## tickets) and for the free text the partner sent (the last REPORT_KEEP lines), so the phone never needs anyone's
## account id and can't invent evidence. Once per player per match; the reporter is told it was received.
func _report_chat(peer: int, seat: int, category: String) -> void:
	var mate_seat := seat ^ 1
	if _reported.has(seat) or not category in REPORT_CATEGORIES or mate_seat >= game.bodies.size():
		return
	var me_ticket := str(report.tickets.get(game.bodies[seat], "")) if report else ""
	var mate_ticket := str(report.tickets.get(game.bodies[mate_seat], "")) if report else ""
	if me_ticket == "" or mate_ticket == "":
		return   # a bot partner, or no tickets (offline tests): nobody to report
	_reported[seat] = true
	if team_chat_report.is_valid():
		var payload := report_chat_payload(NetService.match_token(), me_ticket, mate_ticket, category, _chat_heard.get(seat, []))
		if (_voice_heard.get(seat, {}) as Dictionary).has(mate_seat):
			payload["voice"] = true   # FUT-009 AC4: they spoke to me by voice this match (nothing recorded)
		team_chat_report.call(payload)
	NetService.send_event(peer, {"type": "chat_reported"})


static func report_chat_payload(token: String, reporter: String, target: String, category: String, heard: Array) -> Dictionary:
	return {"token": token, "reporter": reporter, "target": target, "category": category,
		"texts": heard.slice(-REPORT_KEEP).map(func(t) -> String: return str(t).left(TEAM_TEXT_MAX))}


## FUT-009: may voice go from seat a to seat b? Same team, both have voice on, and either the same party (duo key)
## or both chose to talk with strangers. A block between them is handled by the phones' mute lists (SAF-002).
func voice_allowed(a: int, b: int) -> bool:
	if a == b or a >= game.bodies.size() or b >= game.bodies.size():
		return false
	if (game.bodies[a] as PlayerBody).team != (game.bodies[b] as PlayerBody).team:
		return false
	var pa: Dictionary = _voice_prefs.get(a, {})
	var pb: Dictionary = _voice_prefs.get(b, {})
	if pa.get("on") != true or pb.get("on") != true:
		return false
	var ka := str(NetService.peer_hello.get(_peer_of.get(a, -1), {}).get("duo", ""))
	var kb := str(NetService.peer_hello.get(_peer_of.get(b, -1), {}).get("duo", ""))
	if ka != "" and ka == kb:
		return true
	return pa.get("strangers") == true and pb.get("strangers") == true


## FUT-009: passes one voice packet to the speaker's teammates who may hear it. Too big or too many → dropped.
## Returns how many phones it went to.
func relay_voice(seat: int, data: PackedByteArray, now_ms: int) -> int:
	if not squad_voice or data.size() < 2 or data.size() > NetProtocol.VOICE_MAX + 1:
		return 0
	var c: Array = _voice_count.get(seat, [now_ms, 0])
	if now_ms - int(c[0]) >= 1000:
		c = [now_ms, 0]
	c[1] = int(c[1]) + 1
	_voice_count[seat] = c
	if int(c[1]) > VOICE_PER_SECOND:
		return 0
	var out := NetProtocol.voice_from(seat, data)
	var sent := 0
	for other in _peer_of:
		if voice_allowed(seat, other):
			if voice_out.is_valid():
				voice_out.call(_peer_of[other], out)
			else:
				NetService.send_packet(_peer_of[other], out)
			var heard: Dictionary = _voice_heard.get(other, {})
			heard[seat] = true
			_voice_heard[other] = heard
			sent += 1
	return sent


## Spam limit: at most EVENT_BURST team events per EVENT_WINDOW_MS for each player.
func allow_event(seat: int, now_ms: int) -> bool:
	var times: Array = _event_times.get(seat, [])
	while not times.is_empty() and now_ms - int(times[0]) >= EVENT_WINDOW_MS:
		times.pop_front()
	if times.size() >= EVENT_BURST:
		return false
	times.append(now_ms)
	_event_times[seat] = times
	return true


# ---------------------------------------------------------------- disconnects & end

func _on_peer_left(peer: int) -> void:
	if mode == "hub":
		if hub:
			hub.leave(peer)
		return
	_siege_uid.erase(peer)
	if not _seat_of.has(peer):
		_lobby.erase(peer)
		return
	var seat: int = _seat_of[peer]
	_seat_of.erase(peer)
	_peer_of.erase(seat)
	_orphaned[seat] = 0.0
	if seat < game.bodies.size() and (game.bodies[seat] as PlayerBody).vehicle:
		(game.bodies[seat] as PlayerBody).leave_vehicle(true)   # SYS-W12: a dropped driver's vehicle brakes to a stop
	var body: PlayerBody = game.bodies[seat]
	if body.is_alive() and body.stance == PlayerBody.Stance.STAND:
		body._toggle_crouch()   # stay in the world, crouched, while the player reconnects
	print("SERVER %s dropped; seat %d held for %d s" % [_names.get(seat, "?"), seat, RECONNECT_WINDOW])


func _hand_to_bot(seat: int) -> void:
	var body: PlayerBody = game.bodies[seat]
	if mode == "siege":
		report.on_left(body)
		_siege_seat_empty(seat)
		return
	if body.is_out():
		return
	if mode == "fight_club":
		report.on_left(body)
		(game as FightClubMatch).drop(body)   # AC9: forfeits the bout; what was earned stays
		print("SERVER fight club seat %d left the venue" % seat)
		return
	if mode == "contract":
		(game.rules as ContractRules).abandon()   # a bot never finishes (and gets paid for) your contract
		return
	if mode == "last_train":
		report.on_left(body)
		(game as LastTrainMatch).add_brain(body)   # a bot carries on in the seat
		print("SERVER last_train seat %d handed to a bot" % seat)
		return
	if mode == "territory":
		report.on_left(body)
		(game as TerritoryMatch).add_brain(body)   # a bot carries on in the seat
		print("SERVER territory seat %d handed to a bot" % seat)
		return
	if mode == "police":
		(game as PoliceCallMatch).hand_to_bot(body)
		print("SERVER police seat %d handed to a bot partner" % seat)
		return
	if mode == "last_run":
		(game.rules as LastRunRules).abandon()
		return
	report.on_left(body)   # B-18: quit in play, not back within the reconnect window
	if mode == "heist":
		game._add_brain(body, 0.6)   # a crew bot carries on with the plan
		print("SERVER heist seat %d handed to a bot" % seat)
		return
	var brain: BotBrain = game._add_brain(body, bot_skill)
	brain.leader = game.bodies[seat ^ 1]
	print("SERVER seat %d handed to a bot" % seat)


## Tickets come from each human's hello (find_match gave them one); the report only covers ticket holders.
func _setup_report(humans: Dictionary) -> void:
	var ticket_of := {}
	var group_of := {}
	for seat in humans:
		var peer: int = _peer_of.get(seat, -1)
		ticket_of[game.bodies[seat]] = str(NetService.peer_hello.get(peer, {}).get("ticket", ""))
		group_of[game.bodies[seat]] = str(NetService.peer_hello.get(peer, {}).get("group", ""))
	report.mode = mode
	if mode == "contract" or mode == "last_run" or mode == "police" or mode == "fight_club":
		report.setup(game.bodies, ticket_of)
		return
	if mode == "siege" or mode == "territory" or mode == "last_train":
		report.setup(game.bodies, ticket_of)
		for seat in humans:
			var body: PlayerBody = game.bodies[seat]
			body.revived.connect(func(by: PlayerBody) -> void: report.on_revived(body, by))
			body.died.connect(func(by: Node) -> void: report.on_died(body, by))
		return
	if mode == "job" or mode == "heist":
		report.setup(game.bodies, ticket_of)
		for b in game.crew:
			var body: PlayerBody = b
			body.revived.connect(func(by: PlayerBody) -> void: report.on_revived(body, by))
			body.died.connect(func(by: Node) -> void: report.on_died(body, by))
		return
	report.case_id = case_id if mode == "clue_hunt" else ""
	report.setup(game.bodies, ticket_of, group_of if mode == "clue_hunt" else {})
	if game.rules is ClueHuntRules:
		var ch: ClueHuntRules = game.rules
		ch.clue_secured.connect(func(b: PlayerBody, c: Dictionary) -> void:
			report.on_clue_secured(b, str(c.id))
			_send_team_clues.call_deferred(b.team))   # deferred: the carrier's list is cleared after the signal
		ch.clue_picked.connect(func(b: PlayerBody, _c: Dictionary, _stolen: bool) -> void: _send_team_clues(b.team))
		ch.clues_dropped.connect(func(b: PlayerBody) -> void: _send_team_clues(b.team))
	for seat in humans:
		var shooter: PlayerBody = game.bodies[seat]
		shooter.shot_fired.connect(func(r: Dictionary) -> void:
			if hits_enemy(shooter, r):
				cheats.on_hit_player(shooter, tick, match_time()))
	for b in game.bodies:
		var body: PlayerBody = b
		body.revived.connect(func(by: PlayerBody) -> void: report.on_revived(body, by))
		body.died.connect(func(by: Node) -> void:
			report.on_died(body, by)
			_send_recap(body, by))
	game.rules.rescued.connect(report.on_rescued)
	game.rules.vault_opened.connect(func(_v: Dictionary, team: int) -> void: report.on_vault_opened(team))


## CBT-015: the death recap goes only to the player who went out (a bot has no phone).
func _send_recap(victim: PlayerBody, by: Node) -> void:
	var seat: int = game.bodies.find(victim)
	if _peer_of.has(seat):
		NetService.send_event(_peer_of[seat], {"type": "recap", "recap": DeathRecap.of(victim, by)})
## Did this shot land on a player of another team? (aim-snap check)
static func hits_enemy(shooter: PlayerBody, r: Dictionary) -> bool:
	if not r.get("hit", false) or not (r.get("collider") is Hitbox):
		return false
	var target: Node = (r.collider as Hitbox).target
	return target is PlayerBody and (target as PlayerBody).team != shooter.team


func _on_match_ended(results: Dictionary) -> void:
	_ended = true
	NetService.send_event(0, {"type": "results", "results": results})
	var token := NetService.match_token()
	if mode == "police":
		# Patrol XP and violations come only from here (D-1099): the city settles the call from this signed report.
		var pc_payload := report.build({}, "pc-%d-%s" % [match_seed, token.substr(0, 8)], token, {}, {})
		if not pc_payload.is_empty():
			pc_payload["police"] = {"booked": str(results.get("reason", "")) == "booked", "seconds": int(results.get("seconds", 0))}
			for v in (game as PoliceCallMatch).rules.violations:
				if report.tickets.has(v.officer):
					(pc_payload["events"] as Array).append({"type": "police_violation", "by": report.tickets[v.officer]})
			if report_sink.is_valid():
				report_sink.call(pc_payload)
		print("SERVER police call ended (%s, violations %d)" % [results.get("reason", ""), int(results.get("violations", 0))])
		get_tree().create_timer(END_LINGER).timeout.connect(func() -> void: get_tree().quit(0))
		return
	if mode == "contract":
		# Pay comes only from here (AC4): Nakama settles the contract run from this signed report.
		var ct_payload := report.build({}, "ct-%d-%s" % [match_seed, token.substr(0, 8)], token, {}, {})
		if not ct_payload.is_empty():
			ct_payload["contract"] = {"kind": game.kind, "ok": results.get("ok", false) == true,
				"seconds": int(results.get("seconds", 0))}
			if report_sink.is_valid():
				report_sink.call(ct_payload)
		print("SERVER contract %s ended (ok=%s, %s)" % [game.kind, results.get("ok", false), results.get("reason", "")])
		get_tree().create_timer(END_LINGER).timeout.connect(func() -> void: get_tree().quit(0))
		return
	if mode == "last_run":
		# The courier's pay comes only from here (AC7); caches were paid as they opened (night_cache_claim).
		var lr_payload := report.build({}, "lr-%d-%s" % [match_seed, token.substr(0, 8)], token, {}, {})
		if not lr_payload.is_empty():
			lr_payload["last_run"] = {"courier_stopped": results.get("courier_stopped", false) == true,
				"caches": int(results.get("caches", 0)), "seconds": int(results.get("seconds", 0))}
			if report_sink.is_valid():
				report_sink.call(lr_payload)
		print("SERVER last_run ended (%s, caches %d, courier %s)" % [results.get("reason", ""), int(results.get("caches", 0)),
			results.get("courier_stopped", false)])
		get_tree().create_timer(END_LINGER).timeout.connect(func() -> void: get_tree().quit(0))
		return
	if mode == "last_train":
		# Room XP only, like TERRITORY ZERO (B-54): the city reads this signed report.
		var lt_payload := report.build({}, "lt-%d-%s" % [match_seed, token.substr(0, 8)], token, {}, {})
		if not lt_payload.is_empty():
			lt_payload["last_train"] = {"winner_team": int(results.get("winner_team", -1)), "reason": str(results.get("reason", "")),
				"falls": int(results.get("falls", 0)), "seconds": int(results.get("time", 0))}
			if report_sink.is_valid():
				report_sink.call(lt_payload)
		print("SERVER last_train %d ended (%s, winner %d, falls %d)" % [match_seed, results.get("reason", ""),
			int(results.get("winner_team", -1)), int(results.get("falls", 0))])
		get_tree().create_timer(END_LINGER).timeout.connect(func() -> void: get_tree().quit(0))
		return
	if mode == "territory":
		# Room XP only (rooms never change rank, D-1068): the city reads this signed report like a job's.
		var tz_payload := report.build({}, "tz-%d-%s" % [match_seed, token.substr(0, 8)], token, {}, {})
		if not tz_payload.is_empty():
			tz_payload["territory"] = {"winner_team": int(results.get("winner_team", -1)), "score": results.get("score", [0, 0]),
				"captures": results.get("captures", [0, 0]), "seconds": int(results.get("time", 0))}
			if report_sink.is_valid():
				report_sink.call(tz_payload)
		print("SERVER territory %d ended (%s, %s)" % [match_seed, results.get("reason", ""), results.get("score", [])])
		get_tree().create_timer(END_LINGER).timeout.connect(func() -> void: get_tree().quit(0))
		return
	if mode == "siege":
		_siege_ended(results)
		get_tree().create_timer(END_LINGER).timeout.connect(func() -> void: get_tree().quit(0))
		return
	if mode == "fight_club":
		var fc_payload := fight_report(report, results, game.bodies, "fc-%d-%s" % [match_seed, token.substr(0, 8)], token)
		if not fc_payload.is_empty() and report_sink.is_valid():
			report_sink.call(fc_payload)
		print("SERVER fight night %d ended: %s won the bracket of %d (%d bouts, %d knockouts)" % [match_seed, results.get("champion", ""),
			int(results.get("size", 0)), int(results.get("bouts", 0)), int(results.get("kos", 0))])
		get_tree().create_timer(END_LINGER).timeout.connect(func() -> void: get_tree().quit(0))
		return
	if mode == "heist":
		# The take is paid only from here (AC9): the city settles the heist from this signed report.
		var hs_payload := report.build({}, "hs-%d-%s" % [match_seed, token.substr(0, 8)], token, {}, {})
		if not hs_payload.is_empty():
			hs_payload["heist"] = {"success": results.get("ok", false) == true, "path": str(results.get("path", "loud")),
				"bags": int(results.get("bags", 0)), "seconds": int(results.get("seconds", 0))}
			# AC8 (D-1093): what the crew left behind, by ticket (the city resolves it; bots leave nothing it keeps).
			# DR-057 (D-1102): each panel hacked earns its hacker the hacker life's "hack" XP from the city.
			for hk in (game.rules as HeistRules).hacks_done.slice(0, 4):
				if report.tickets.has(hk.by):
					(hs_payload["events"] as Array).append({"type": "heist_hack", "by": report.tickets[hk.by],
						"panel": str(hk.panel), "security": int(hk.security), "seconds": int(hk.seconds)})
			for e in (game.rules as HeistRules).evidence:
				if report.tickets.has(e.by):
					(hs_payload["events"] as Array).append({"type": "heist_evidence", "by": report.tickets[e.by], "kind": e.type,
						"at": int(e.at), "room": int(e.room)})
			if report_sink.is_valid():
				report_sink.call(hs_payload)
		print("SERVER heist %s ended (ok=%s, %s, path %s)" % [game.layout.template, results.get("ok", false),
			results.get("reason", ""), results.get("path", "")])
		get_tree().create_timer(END_LINGER).timeout.connect(func() -> void: get_tree().quit(0))
		return
	if mode == "job":
		# A crew against the city: no placements, so no MMR. Recently played and chemistry still count (B-3).
		var job_payload := report.build({}, "job-%d-%s" % [match_seed, token.substr(0, 8)], token, {}, {})
		if not job_payload.is_empty() and report_sink.is_valid():
			report_sink.call(job_payload)
		print("SERVER job %d ended (success=%s)" % [match_seed, results.get("success", false)])
		get_tree().create_timer(END_LINGER).timeout.connect(func() -> void: get_tree().quit(0))
		return
	var cash_out := {}
	for b in game.bodies:
		cash_out[b] = (b as PlayerBody).inventory.cash if game.rules.extraction_of.has(b) else 0
	var match_id := "lc-%d-%s" % [match_seed, token.substr(0, 8)]
	var payload := report.build(results, match_id, token, game.rules.stats, cash_out)
	if not payload.is_empty() and report_sink.is_valid():
		report_sink.call(payload)
	var flagged := cheats.payloads(match_id, token, report.tickets)
	print("SERVER cheat flags: %d (%d requests)" % [cheats.count(), flagged.size()])   # telemetry, no ids
	if cheat_sink.is_valid():
		for f in flagged:
			cheat_sink.call(f)
	print("SERVER match %d ended" % match_seed)
	get_tree().create_timer(END_LINGER).timeout.connect(func() -> void: get_tree().quit(0))


# ---------------------------------------------------------------- the Glass Towers job online (DR-016, D-1052)

## The party is the crew: humans take crew seats 0..3 in join order, crew bots fill the rest (AC11). Guards,
## police and rivals are pooled bodies after the crew, so every phone's body list stays the same all match.
func _start_job() -> void:
	started = true
	var humans := {}
	for i in mini(_lobby.size(), JobConfig.CREW_SIZE):
		var player_name := str(NetService.peer_hello.get(_lobby[i], {}).get("name", "Player %d" % (i + 1)))
		humans[i] = player_name
		_names[i] = player_name
	if approach == "":
		approach = str(NetService.peer_hello.get(_lobby[0], {}).get("approach", "quiet")) if not _lobby.is_empty() else "quiet"
	game = JobMatch.new()
	game.with_environment = false
	game.pooled = true
	game.approach = approach if JobConfig.APPROACHES.has(approach) else "quiet"
	game.human_seats = humans
	add_child(game)
	game.setup(match_seed)
	_rewind_bullets()
	for i in humans:
		_attach(_lobby[i], i)
		var look := str(NetService.peer_hello.get(_lobby[i], {}).get("avatar", ""))
		game.bodies[i].avatar_code = AvatarRecipe.from_code(look).to_code() if look != "" else ""
	for seat in game.bodies.size():
		var b: PlayerBody = game.bodies[seat]
		b.shot_fired.connect(func(r: Dictionary) -> void:
			_shots.append({"seat": seat, "pos": r.position, "zone": r.zone, "damage": r.damage, "killed": r.killed}))
		b.threw.connect(func(kind: String, pos: Vector3, vel: Vector3) -> void:
			NetService.send_event(0, {"type": "throw", "kind": kind, "pos": pos, "vel": vel}))
	var rules: JobRules = game.rules
	rules.announced.connect(func(text: String, kind: String) -> void:
		NetService.send_event(0, {"type": "announce", "text": text, "kind": kind}))
	rules.match_ended.connect(_on_match_ended)
	_setup_report(humans)
	for i in humans:
		_send_join(_lobby[i])
	_lobby.clear()
	print("SERVER job %d started (%s): %d humans, %d bodies" % [match_seed, game.approach, humans.size(), game.bodies.size()])


func _send_job_join(peer: int) -> void:
	var names := []
	var avatars := []
	for b in game.bodies:
		names.append(b.display_name)
		avatars.append((b as PlayerBody).avatar_code)
	var ev := job_state(game)
	ev.merge({"type": "join", "seed": match_seed, "seat": _seat_of[peer], "names": names, "avatars": avatars,
		"teams": game.teams(), "kinds": game.bodies.map(func(b: PlayerBody) -> String: return str(b.get_meta("job_kind", "crew"))),
		"tick": tick, "mode": "job", "approach": game.approach, "squad_voice": squad_voice}, true)
	NetService.send_event(peer, ev)


## Everything the crew's HUD needs about the job, by seat (never node references). Sent 4×/s and in the join.
static func job_state(g: JobMatch) -> Dictionary:
	var r: JobRules = g.rules
	var carried := {}
	for b in r.carried:
		if int(r.carried[b]) > 0:
			carried[g.bodies.find(b)] = int(r.carried[b])
	var open := []
	for id in g.map.doors:
		if g.map.is_open(id):
			open.append(id)
	return {"type": "job", "stage": r.stage_index, "time": r.time, "hack": r.hack.progress, "paused": r.hack.paused,
		"fuse": r.charge.fuse, "plant": r.charge.plant, "drill": r.drill.progress, "drilling": r.drill.running,
		"jams": r.drill.jams, "alarm": r.alarm, "police_due": r.police_due, "vault": r.bags_in_vault, "carried": carried,
		"dropped": r.dropped.map(func(d: Dictionary) -> Array: return [d.pos, int(d.count)]), "secured": r.secured,
		"hijacked": r.hijacked, "doors": open}


## Crew chat and pings go to the other human crew members; crew bots answer and go where they're pinged.
func _job_team_event(seat: int, ev: Dictionary) -> void:
	var me: PlayerBody = game.bodies[seat]
	if ev.type == "ping":
		report.on_ping(me, ev.pos)
	for i in game.crew.size():
		var mate: PlayerBody = game.crew[i]
		if mate == me:
			continue
		if _peer_of.has(i):
			var fwd := ev.duplicate()
			fwd["from"] = me.display_name
			NetService.send_event(_peer_of[i], fwd)
		elif game.brain_of.has(mate) and mate.is_alive() and ev.type == "ping" and not ev.enemy and _peer_of.has(seat):
			(game.brain_of[mate] as BotBrain).order_move(ev.pos)
			NetService.send_event(_peer_of[seat], {"type": "chat", "from": mate.display_name, "text": "On it!"})


# ---------------------------------------------------------------- night contracts (DR-051, D-1085)

func _start_contract() -> void:
	started = true
	var humans := {}
	if not _lobby.is_empty():
		var player_name := str(NetService.peer_hello.get(_lobby[0], {}).get("name", "Player 1"))
		humans[0] = player_name
		_names[0] = player_name
	game = ContractMatch.new()
	game.with_environment = false
	game.pooled = true
	add_child(game)
	game.setup(case_id if ContractConfig.KINDS.has(case_id) else "delivery", match_seed)
	game.player.display_name = str(humans.get(0, "Player 1"))
	_rewind_bullets()
	if not _lobby.is_empty():
		_attach(_lobby[0], 0)
		var look := str(NetService.peer_hello.get(_lobby[0], {}).get("avatar", ""))
		game.player.avatar_code = AvatarRecipe.from_code(look).to_code() if look != "" else ""
	for seat in game.bodies.size():
		var b: PlayerBody = game.bodies[seat]
		b.shot_fired.connect(func(r: Dictionary) -> void:
			_shots.append({"seat": seat, "pos": r.position, "zone": r.zone, "damage": r.damage, "killed": r.killed}))
	var rules: ContractRules = game.rules
	rules.announced.connect(func(text: String, kind: String) -> void:
		NetService.send_event(0, {"type": "announce", "text": text, "kind": kind}))
	rules.match_ended.connect(_on_match_ended)
	_setup_report(humans)
	for i in humans:
		_send_join(_lobby[i])
	for extra in _lobby.slice(1):
		NetService.send_event(extra, {"type": "full", "text": "This contract is someone else's."})
	_lobby.clear()
	print("SERVER contract %s %d started: %d bodies" % [game.kind, match_seed, game.bodies.size()])


func _send_contract_join(peer: int) -> void:
	var names := []
	var avatars := []
	for b in game.bodies:
		names.append(b.display_name)
		avatars.append((b as PlayerBody).avatar_code)
	var ev := contract_state(game)
	ev.merge({"type": "join", "seed": match_seed, "seat": _seat_of[peer], "names": names, "avatars": avatars,
		"teams": game.teams(), "kinds": game.kinds(), "tick": tick, "mode": "contract", "kind": game.kind}, true)
	NetService.send_event(peer, ev)


## The contract's HUD state (never node references), 4 times a second and in the join.
static func contract_state(g: ContractMatch) -> Dictionary:
	var r: ContractRules = g.rules
	return {"type": "contract", "stage": r.stage_index, "time": r.time, "progress": r.progress,
		"carrying": g.bodies.find(r.carrying) if r.carrying else -1, "dropped": r.dropped_at if r.dropped_at != Vector3.INF else null,
		"spotted": r.spotted, "running": r.running}


# ---------------------------------------------------------------- the Last Run (DR-051, D-1086)

const LASTRUN_STATE_EVERY := 0.1

## One player, the night's caches from the city (or practice ones), the courier van, police and parked escorts.
func _start_last_run() -> void:
	started = true
	var humans := {}
	if not _lobby.is_empty():
		var player_name := str(NetService.peer_hello.get(_lobby[0], {}).get("name", "Player 1"))
		humans[0] = player_name
		_names[0] = player_name
	var practice := lastrun_info.is_empty()
	var caches: Array = LastRunConfig.practice_caches(match_seed) if practice else lastrun_info.get("caches", [])
	var seconds := LastRunConfig.RUN_S
	if not practice:
		seconds = clampf(float(lastrun_info.get("siren_in_ms", 0)) / 1000.0, 10.0, LastRunConfig.RUN_S)
	if match_seconds > 0.0:
		seconds = match_seconds   # CI only
	game = LastRunMatch.new()
	game.with_environment = false
	add_child(game)
	game.setup(caches, practice or lastrun_info.get("key", false) == true, seconds, match_seed)
	game.player.display_name = str(humans.get(0, "Player 1"))
	_rewind_bullets()
	if not _lobby.is_empty():
		_attach(_lobby[0], 0)
		var look := str(NetService.peer_hello.get(_lobby[0], {}).get("avatar", ""))
		game.player.avatar_code = AvatarRecipe.from_code(look).to_code() if look != "" else ""
	for seat in game.bodies.size():
		var b: PlayerBody = game.bodies[seat]
		b.shot_fired.connect(func(r: Dictionary) -> void:
			_shots.append({"seat": seat, "pos": r.position, "zone": r.zone, "damage": r.damage, "killed": r.killed}))
	var rules: LastRunRules = game.rules
	if not practice and lastrun_claim.is_valid():
		rules.claim = func(id: String) -> void:
			var reply: Dictionary = await lastrun_claim.call(id)
			if rules.running:
				rules.claim_result(id, reply.get("ok", false) == true, int(reply.get("paid", 0)), str(reply.get("text", "")))
	rules.announced.connect(func(text: String, kind: String) -> void:
		NetService.send_event(0, {"type": "announce", "text": text, "kind": kind}))
	rules.match_ended.connect(_on_match_ended)
	_setup_report(humans)
	for i in humans:
		_send_join(_lobby[i])
	for extra in _lobby.slice(1):
		NetService.send_event(extra, {"type": "full", "text": "This Last Run is someone else's."})
	_lobby.clear()
	print("SERVER last_run %d started: %d bodies, %d caches, %s" % [match_seed, game.bodies.size(), rules.caches.size(),
		"practice" if practice else "city"])


func _send_last_run_join(peer: int) -> void:
	var names := []
	var avatars := []
	for b in game.bodies:
		names.append(b.display_name)
		avatars.append((b as PlayerBody).avatar_code)
	var r: LastRunRules = game.rules
	var ev := last_run_state(game)
	ev.merge({"type": "join", "seed": match_seed, "seat": _seat_of[peer], "names": names, "avatars": avatars,
		"teams": game.teams(), "kinds": game.kinds(), "tick": tick, "mode": "last_run", "run_s": r.run_s,
		"caches_all": r.caches.map(func(c: Dictionary) -> Dictionary: return {"id": c.id, "pos": c.pos})}, true)
	NetService.send_event(peer, ev)


## The Last Run's state for the phone (never node references): the van, caches, key, hold, time.
static func last_run_state(g: LastRunMatch) -> Dictionary:
	var r: LastRunRules = g.rules
	var states := {}
	for c in r.caches:
		states[c.id] = c.state
	return {"type": "last_run", "time": r.time, "hold": r.hold, "key": r.have_key, "caches": states, "running": r.running,
		"van": {"pos": g.van.global_position, "yaw": g.van.rotation.y, "state": g.van.state, "speed": g.van.speed},
		"courier_stopped": r.courier_stopped, "paid": r.paid}



# ---------------------------------------------------------------- the Siege of the Fort (DR-021, D-1110)

const SIEGE_CHECKPOINT_EVERY := 30.0


## Who plays where in the siege (D-1110). Every member of this week's line-up gets a seat, whether they are here yet
## or not (a latecomer takes theirs when they arrive; at most 60, AC2). users = each lobby peer's user id.
## Returns {defend: [key], crews: [[key]], crew_ids, crew_names, crew_bots: [n], guards: n, bots_ok, refused: [lobby i],
## items}; a key is a user id, or "#i" for lobby peer i in practice. Practice (no line-up): everyone here in one
## attacking crew with 2 bot mates, a bot crew of 4 and 8 bot defenders.
static func siege_seats(users: Array, info: Dictionary) -> Dictionary:
	if info.is_empty() or not info.get("attack") is Array:
		var here := []
		for i in mini(users.size(), SiegeConfig.MAX_PLAYERS - 14):
			here.append("#%d" % i)
		return {"defend": [], "crews": [here, []], "crew_ids": ["", ""], "crew_names": ["Your crew", ""], "crew_bots": [2, 4],
			"guards": 8, "bots_ok": true, "refused": range(here.size(), users.size()), "items": {}}
	var defend: Array = info.get("defend", []) if info.get("defend") is Array else []
	var attack: Array = info.attack
	var out := {"defend": [], "crews": [], "crew_ids": [], "crew_names": [], "crew_bots": [], "refused": [], "items": {},
		"guards": 0, "bots_ok": defend.is_empty() or info.get("bots", false) == true}
	var taken := {}
	var room := SiegeConfig.MAX_PLAYERS
	var def_order := {}
	for d in defend:
		if not d is Dictionary:
			continue
		for m in d.get("members", []):
			if room > 0 and not taken.has(str(m)):
				taken[str(m)] = true
				out.defend.append(str(m))
				room -= 1
		var o: Dictionary = d.get("order", {}) if d.get("order") is Dictionary else {}
		for k in o:
			if SiegeConfig.ITEMS.has(k):
				def_order[k] = mini(int(def_order.get(k, 0)) + int(o[k]), int(SiegeConfig.ITEMS[k].cap))
	var orders := []
	for c in mini(attack.size(), SiegeConfig.MAX_ATTACK_CREWS):
		var a = attack[c]
		if not a is Dictionary:
			continue
		var crew := []
		for m in a.get("members", []):
			if room > 0 and not taken.has(str(m)):
				taken[str(m)] = true
				crew.append(str(m))
				room -= 1
		if crew.is_empty():
			continue
		out.crews.append(crew)
		out.crew_ids.append(str(a.get("crew", "")))
		out.crew_names.append(str(a.get("name", "")).left(32))
		out.crew_bots.append(0)   # attacking crews never get bots (AC8)
		orders.append(a.get("order", {}) if a.get("order") is Dictionary else {})
	out.items = {"defend": def_order, "attack": orders}
	if defend.is_empty():
		var n := 0
		for c in out.crews:
			n += (c as Array).size()
		out.guards = mini(clampi(n / 2, 4, 20), room)   # nobody holds the Fort yet: the Fort's own guards
	for i in users.size():
		if not taken.has(str(users[i])) or str(users[i]) == "":
			out.refused.append(i)   # not in this week's line-up
	return out


## A body that nobody plays right now: a bot when it is a defender's seat and bots are allowed (AC8), else it is
## taken out of play until its player comes (or comes back).
func _siege_seat_empty(seat: int) -> void:
	var body: PlayerBody = game.bodies[seat]
	var r: SiegeRules = game.rules
	if r.is_defender(body) and _siege_bots_ok:
		game.add_brain(body)
		print("SERVER siege seat %d played by a defender bot" % seat)
	else:
		r.park(body)


## Who this peer really is, from the city (a ticket names its user and is signed for this siege's token).
func _siege_check(peer: int) -> void:
	_siege_uid[peer] = ""
	var users: Array = await siege_who.call([str(NetService.peer_hello.get(peer, {}).get("ticket", ""))])
	if not NetService.peer_hello.has(peer):
		_siege_uid.erase(peer)
		return   # gone meanwhile
	_siege_uid[peer] = str(users[0]) if users.size() == 1 else ""
	_on_peer_joined(peer)


func _siege_key(peer: int) -> String:
	if siege_who.is_valid():
		return str(_siege_uid.get(peer, ""))
	return str(NetService.peer_hello.get(peer, {}).get("ticket", "")).get_slice(".", 0)


## A line-up member arriving after the start (or back after the reconnect window) takes their own seat.
func _siege_late(peer: int) -> bool:
	var key := _siege_key(peer)
	if key == "" or not _siege_seat_of_key.has(key):
		return false
	var seat: int = _siege_seat_of_key[key]
	if _peer_of.has(seat):
		return false   # already played from another phone
	_orphaned.erase(seat)
	var body: PlayerBody = game.bodies[seat]
	game.remove_brain(body)
	var player_name := str(NetService.peer_hello.get(peer, {}).get("name", "Player %d" % (seat + 1)))
	body.display_name = player_name
	_names[seat] = player_name
	_attach(peer, seat)
	(game.rules as SiegeRules).arrive(body)
	report.add_late(body, str(NetService.peer_hello.get(peer, {}).get("ticket", "")))
	_send_join(peer)
	print("SERVER siege: %s took seat %d" % [player_name, seat])
	return true


func _start_siege() -> void:
	started = true
	var users := _lobby.map(func(p: int) -> String: return _siege_key(p))
	var plan := siege_seats(users, siege_info)
	_siege_bots_ok = plan.bots_ok == true
	var practice := siege_info.is_empty()
	var key_of := {}   # lobby i → key
	for i in _lobby.size():
		key_of[i] = "#%d" % i if practice else str(users[i])
	var n_def: int = (plan.defend as Array).size() + int(plan.guards)
	_siege_seat_of_key = {}
	var people: Array[int] = []
	for k in (plan.defend as Array).size():
		_siege_seat_of_key[plan.defend[k]] = k
		people.append(k)
	var off := n_def
	var names: Array[String] = []
	var sizes := []
	_siege_crew_ids = []
	for c in (plan.crews as Array).size():
		var size := (plan.crews[c] as Array).size() + int(plan.crew_bots[c])
		if size == 0:
			continue
		for k in (plan.crews[c] as Array).size():
			_siege_seat_of_key[plan.crews[c][k]] = off + k
			people.append(off + k)
		off += size
		sizes.append(size)
		names.append(str(plan.crew_names[c]) if str(plan.crew_names[c]) != "" else SiegeMatch.CREW_NAMES[sizes.size() - 1])
		_siege_crew_ids.append(plan.crew_ids[c])
	game = SiegeMatch.new()
	game.with_environment = false
	game.people = people
	add_child(game)
	var items: Dictionary = plan.items
	if practice:
		items = {"defend": SiegePlanningScreen.BOT_DEFEND, "attack": [SiegePlanningScreen.BOT_ATTACK, SiegePlanningScreen.BOT_ATTACK]}
	game.setup(match_seed, n_def, sizes, items, names)
	var rules: SiegeRules = game.rules
	if match_seconds > 0.0:   # CI: short phases
		var st := []
		for sdef in rules.stages:
			var d: Dictionary = sdef.duplicate()
			d.max_s = match_seconds / 3.0
			st.append(d)
		rules.stages = st
	if siege_info.get("resume") is Dictionary:
		rules.restore(siege_info.resume)   # the server went down last week: carry on from the saved phase
	_rewind_bullets()
	var humans := {}
	for i in _lobby.size():
		if not _siege_seat_of_key.has(key_of[i]):
			continue
		var seat: int = _siege_seat_of_key[key_of[i]]
		var player_name := str(NetService.peer_hello.get(_lobby[i], {}).get("name", "Player %d" % (seat + 1)))
		humans[seat] = player_name
		_names[seat] = player_name
		var b: PlayerBody = game.bodies[seat]
		b.display_name = player_name
		_attach(_lobby[i], seat)
		var look := str(NetService.peer_hello.get(_lobby[i], {}).get("avatar", ""))
		b.avatar_code = AvatarRecipe.from_code(look).to_code() if look != "" else ""
	for seat in people:
		if not humans.has(seat):
			_siege_seat_empty(seat)   # not here yet
	for seat in game.bodies.size():
		var b: PlayerBody = game.bodies[seat]
		b.shot_fired.connect(func(r: Dictionary) -> void:
			_shots.append({"seat": seat, "pos": r.position, "zone": r.zone, "damage": r.damage, "killed": r.killed}))
		b.threw.connect(func(kind: String, pos: Vector3, vel: Vector3) -> void:
			NetService.send_event(0, {"type": "throw", "kind": kind, "pos": pos, "vel": vel}))
	rules.announced.connect(func(text: String, kind: String) -> void:
		NetService.send_event(0, {"type": "announce", "text": text, "kind": kind}))
	rules.exploded.connect(func(at: Vector3) -> void: NetService.send_event(0, {"type": "siege_boom", "pos": at}))
	rules.match_ended.connect(_on_match_ended)
	_setup_report(humans)
	for seat in humans:
		_send_join(_peer_of[seat])
	for i in plan.refused:
		NetService.send_event(_lobby[i], {"type": "full", "text": "You're not in this week's siege line-up."})
	_lobby.clear()
	print("SERVER siege %d started: %d bodies, %d people here, %d seats kept, %d defenders, crews %s, %s" % [match_seed,
		game.bodies.size(), humans.size(), people.size() - humans.size(), n_def, sizes, "practice" if practice else "city"])


func _send_siege_join(peer: int) -> void:
	var names := []
	var avatars := []
	for b in game.bodies:
		names.append(b.display_name)
		avatars.append((b as PlayerBody).avatar_code)
	var r: SiegeRules = game.rules
	var props := {}
	for id in r.props:
		var p: Dictionary = r.props[id]
		props[id] = {"kind": str(p.kind), "side": str(p.side), "team": int(p.team), "pos": p.pos, "hp": float(p.hp),
			"max_hp": float(p.max_hp), "plated": p.get("plated", false) == true}
	var ev := SiegeMatch.state_event(r)
	ev.merge({"type": "join", "mode": "siege", "seed": match_seed, "seat": _seat_of[peer], "names": names, "avatars": avatars,
		"teams": game.teams(), "crew_names": r.crew_names.duplicate(), "props": props, "tick": tick,
		"stages": r.stages.map(func(st: Dictionary) -> Array: return [str(st.id), float(st.max_s)]), "squad_voice": squad_voice}, true)
	NetService.send_event(peer, ev)


func _siege_checkpoint() -> void:
	if siege_info.is_empty() or not siege_checkpoint_sink.is_valid():
		return
	var r: SiegeRules = game.rules
	var hp := {}
	for id in r.props:
		hp[id] = roundf(float(r.props[id].hp))
	siege_checkpoint_sink.call({"world_id": str(siege_info.get("world_id", "")), "week": siege_info.get("week", 0), "token": NetService.match_token(),
		"state": {"phase": r.stage_id(), "stage_time": snappedf(r.stage_time, 0.1), "props": hp, "tower_hold": r.tower_hold.duplicate()}})


## The city learns who holds the Fort only from here: the winning crew's id (the defenders' = the holder's, ""),
## the phase it ended in and every person who played (by ticket), for their badges.
func _siege_ended(results: Dictionary) -> void:
	var winner := int(results.get("winner_team", SiegeConfig.DEFENDER_TEAM))
	var i := winner - SiegeConfig.ATTACKER_TEAM_BASE
	var crew := str(_siege_crew_ids[i]) if i >= 0 and i < _siege_crew_ids.size() else ""
	print("SERVER siege %d ended: %s won in the %s after %d s" % [match_seed, results.get("winner", ""), results.get("phase", ""),
		int(results.get("seconds", 0))])
	if siege_info.is_empty() or not siege_result_sink.is_valid():
		return
	var players := []
	for b in report.tickets:
		players.append({"user_id": str(report.tickets[b]).get_slice(".", 0)})
	siege_result_sink.call({"world_id": str(siege_info.get("world_id", "")), "week": siege_info.get("week", 0), "token": NetService.match_token(), "winner_crew": crew,
		"phase": str(results.get("phase", "walls")), "players": players})


# ---------------------------------------------------------------- fight nights (DR-019 part 3, D-1116)

## Everyone in the lobby whose ticket the city recognises gets a place (at most 16); the bracket is 8, or 16 when more
## than 8 came, and bots fill the rest. Seeding uses each fighter's city rating (FightBracket).
func _start_fight() -> void:
	_fight_starting = true
	var peers := _lobby.duplicate()
	var who := []
	if fight_who.is_valid():
		who = await fight_who.call(peers.map(func(p: int) -> String: return str(NetService.peer_hello.get(p, {}).get("ticket", ""))))
	var names := []
	var ratings := []
	var seated := []
	for i in peers.size():
		var w: Dictionary = who[i] if i < who.size() and who[i] is Dictionary else {}
		if fight_who.is_valid() and str(w.get("user", "")) == "":
			NetService.send_event(peers[i], {"type": "full", "text": "This ticket isn't for tonight's fight night."})
			continue
		if seated.size() >= 16:
			NetService.send_event(peers[i], {"type": "full", "text": "Tonight's bracket is full."})
			continue
		seated.append(peers[i])
		names.append(str(NetService.peer_hello.get(peers[i], {}).get("name", "Fighter %d" % (seated.size()))).left(32))
		ratings.append(clampf(float(w.get("rating", 1000.0)), 100.0, 4000.0))
	for p in _lobby:
		if not p in peers:
			NetService.send_event(p, {"type": "full", "text": "The bracket was already drawn."})
	_lobby.clear()
	if seated.is_empty():
		_fight_starting = false
		return
	var size := 8 if seated.size() <= 8 else 16
	var m := FightClubMatch.new()
	m.with_environment = false
	add_child(m)
	if match_seconds > 0.0:   # CI: short bouts so a whole bracket fits the smoke test
		m.round_s = 6.0
		m.bout_rounds = 1
		m.walkout_s = 1.0
		m.result_s = 1.0
	m.setup(match_seed, size, size, names, ratings)
	game = m
	started = true
	var humans := {}
	for i in seated.size():
		humans[i] = names[i]
		_names[i] = names[i]
		_attach(seated[i], i)
		var look := str(NetService.peer_hello.get(seated[i], {}).get("avatar", ""))
		m.bodies[i].avatar_code = AvatarRecipe.from_code(look).to_code() if look != "" else ""
	m.announced.connect(func(text: String, kind: String) -> void:
		NetService.send_event(0, {"type": "announce", "text": text, "kind": kind}))
	m.bout_started.connect(func(a: PlayerBody, b: PlayerBody) -> void:
		NetService.send_event(0, {"type": "fight_bout", "a": m.bodies.find(a), "b": m.bodies.find(b)}))
	m.ended.connect(_on_match_ended)
	_setup_report(humans)
	for seat in humans:
		_send_join(_peer_of[seat])
	print("SERVER fight night %d started: bracket of %d, %d people, %d bots" % [match_seed, size, seated.size(), size - seated.size()])


func _send_fight_join(peer: int) -> void:
	var m: FightClubMatch = game
	NetService.send_event(peer, {"type": "join", "mode": "fight_club", "seed": match_seed, "seat": _seat_of[peer],
		"size": m.bracket.size, "names": m.bodies.map(func(b: PlayerBody) -> String: return b.display_name),
		"avatars": m.bodies.map(func(b: PlayerBody) -> String: return b.avatar_code), "view": m.view(), "tick": tick})


## The signed report for the city (D-1116): each person's line in the bracket rides on their own player entry, so the
## city pays only what it can check against tonight's booking. The purse itself is worked out by the city.
static func fight_report(r: MatchReport, results: Dictionary, bodies: Array, match_id: String, token: String) -> Dictionary:
	var payload := r.build({}, match_id, token, {}, {})
	if payload.is_empty():
		return payload
	var row_of := {}
	for row in results.get("fighters", []):
		row_of[int(row.get("seat", -1))] = row
	var humans := 0
	for b in r.tickets:
		var row: Dictionary = row_of.get(bodies.find(b), {})
		if row.is_empty():
			continue
		humans += 1
		for p in payload.players:
			if p.ticket == r.tickets[b]:
				p["fight"] = {"placing": int(row.placing), "fought": int(row.fought), "won": int(row.won), "kos": int(row.kos),
					"fouls": int(row.get("fouls", 0)), "left": str(row.get("removed", "")) == "left", "won_h": int(row.get("won_h", 0)),
					"lost_h": int(row.get("lost_h", 0)), "titles": (row.get("titles", []) as Array).duplicate()}
	payload["fight_club"] = {"size": int(results.get("size", 8)), "humans": humans, "bouts": int(results.get("bouts", 0))}
	return payload


# ---------------------------------------------------------------- heists (DR-055, D-1091)

## The crew that joined takes crew seats in join order; bots fill the rest. The layout is the city's (heist_server)
## or, without one, a practice layout of the asked target. Police are pooled bodies after the guards.
func _start_heist() -> void:
	started = true
	var h: HeistLayout = null
	if heist_info.get("layout") is Dictionary:
		h = HeistLayout.from_dict(heist_info.layout)
	var practice := h == null
	if practice:
		h = HeistLayout.practice_for(case_id, match_seed)
	var seats := 2 if h.mode == "duo" else HeistConfig.CREW_SIZE
	var humans := {}
	for i in mini(_lobby.size(), seats):
		var player_name := str(NetService.peer_hello.get(_lobby[i], {}).get("name", "Player %d" % (i + 1)))
		humans[i] = player_name
		_names[i] = player_name
	if approach == "":
		approach = str(heist_info.get("plan", "loud")) if not practice else "quiet"   # D-1092: the crew's plan board
	var alert := clampi(int(heist_info.get("alert", 0)), 0, 2)
	game = HeistMatch.new()
	game.with_environment = false
	game.pooled = true
	game.humans = humans.size()
	game.plan = approach if approach in ["quiet", "smart", "loud"] else "quiet"
	game.police_after = HeistConfig.POLICE_PEAK_S - 30.0 * alert   # scouts got caught or tested the alarm
	if match_seconds > 0.0:
		game.police_after = minf(game.police_after, match_seconds)   # CI only
	add_child(game)
	if not game.setup(h, match_seed):
		push_error("SERVER heist: the layout doesn't fit")
		get_tree().quit(1)
		return
	var intel: Dictionary = heist_info.get("intel", {}) if heist_info.get("intel") is Dictionary else {}
	game.rules.smart_ok = practice or intel.get("smart", false) == true
	_heist_intel = heist_intel(h, intel)
	_rewind_bullets()
	for i in humans:
		var b: PlayerBody = game.crew[i]
		b.display_name = str(humans[i])
		_attach(_lobby[i], i)
		var look := str(NetService.peer_hello.get(_lobby[i], {}).get("avatar", ""))
		b.avatar_code = AvatarRecipe.from_code(look).to_code() if look != "" else ""
	for seat in game.bodies.size():
		var b: PlayerBody = game.bodies[seat]
		b.shot_fired.connect(func(r: Dictionary) -> void:
			_shots.append({"seat": seat, "pos": r.position, "zone": r.zone, "damage": r.damage, "killed": r.killed}))
	var rules: HeistRules = game.rules
	rules.announced.connect(func(text: String, kind: String) -> void:
		NetService.send_event(0, {"type": "announce", "text": text, "kind": kind}))
	rules.match_ended.connect(_on_match_ended)
	_setup_report(humans)
	if not practice:
		apply_hacker_ranks(rules, report.tickets, heist_info.get("hackers", {}))
	for i in humans:
		_send_join(_lobby[i])
	for extra in _lobby.slice(humans.size()):
		NetService.send_event(extra, {"type": "full", "text": "This crew is full."})
	_lobby.clear()
	print("SERVER heist %s %d started: %d bodies, %d people, plan %s, %s" % [h.template, match_seed, game.bodies.size(),
		humans.size(), game.plan, "practice" if practice else "city"])


func _send_heist_join(peer: int) -> void:
	var names := []
	var avatars := []
	for b in game.bodies:
		names.append(b.display_name)
		avatars.append((b as PlayerBody).avatar_code)
	var ev := heist_state(game)
	ev.merge({"type": "join", "seed": match_seed, "seat": _seat_of[peer], "names": names, "avatars": avatars,
		"teams": game.teams(), "kinds": game.kinds(), "tick": tick, "mode": "heist", "layout": game.layout.public_dict(),
		"entry": game.building.getaway_entry, "police_after": game.rules.police_after, "intel": _heist_intel,
		"smart_ok": game.rules.smart_ok, "squad_voice": squad_voice}, true)
	NetService.send_event(peer, ev)


## DR-057 AC6 (D-1103): the city's hacker ranks ({user id: rank}) onto the crew's bodies by their match tickets
## (a ticket starts with its user id). Turns the rank gate on; anyone missing counts as rank 1.
static func apply_hacker_ranks(r: HeistRules, tickets: Dictionary, ranks) -> void:
	r.hack_gate = true
	var by_user: Dictionary = ranks if ranks is Dictionary else {}
	for b in tickets:
		var user := str(tickets[b]).get_slice(".", 0)
		r.hack_rank[b] = clampi(int(by_user.get(user, 1)), 1, 5)


## A hacker's deck talking to the panel (DR-057, D-1102): start / move / hint / stop. Up to HACK_BURST a second per
## seat (puzzle taps are quick, so not the chat limit); the rules decide whether a move is legal. The hacker gets the
## panel's public view straight back; never the code, the frequency or the solution.
const HACK_BURST := 20
var _hack_times := {}


func _heist_hack(peer: int, seat: int, raw: Dictionary, now_ms: int) -> void:
	var times: Array = _hack_times.get(seat, [])
	while not times.is_empty() and now_ms - int(times[0]) >= 1000:
		times.pop_front()
	if times.size() >= HACK_BURST:
		return
	times.append(now_ms)
	_hack_times[seat] = times
	var r: HeistRules = game.rules
	var me: PlayerBody = game.bodies[seat]
	match str(raw.get("op", "")):
		"start":
			r.start_hack(me)
		"move":
			r.hack_move(me, clean_hack_move(raw.get("m")))
		"hint":
			NetService.send_event(peer, {"type": "hack_hint", "hint": r.hack_hint(me)})
		"stop":
			r.stop_hack(me)
		_:
			return
	NetService.send_event(peer, {"type": "hack_view", "view": r.hack_view(me)})


## Only the fields a puzzle move can have, with their types; anything else is dropped.
static func clean_hack_move(m) -> Dictionary:
	if not m is Dictionary:
		return {}
	var out := {}
	for k in ["dial", "dir", "cell"]:
		if (m.get(k) is int or m.get(k) is float) and absf(float(m[k])) < 1000.0:
			out[k] = int(m[k])
	if (m.get("pos") is int or m.get("pos") is float) and not is_nan(float(m.pos)):
		out["pos"] = clampf(float(m.pos), 0.0, 1.0)
	if m.get("guess") is String and (m.guess as String).length() <= 6:
		out["guess"] = m.guess
	return out


## Every hacker's clock and pause 4 times a second; one empty view to a seat whose hack just ended (the deck closes).
var _hack_seats := {}


func _send_hack_views() -> void:
	var r: HeistRules = game.rules
	var now := {}
	for id in r.hacker_at:
		now[game.bodies.find(r.hacker_at[id])] = r.hacker_at[id]
	var seats := _hack_seats.duplicate()
	seats.merge(now)
	for seat in seats:
		if _peer_of.has(seat):
			NetService.send_event(_peer_of[seat], {"type": "hack_view", "view": r.hack_view(now[seat]) if now.has(seat) else {}})
	_hack_seats = now


## The heist's state for the phones (never node references or the guards' rounds), 4 times a second and in the join.
static func heist_state(g: HeistMatch) -> Dictionary:
	var r: HeistRules = g.rules
	var seats := func(d: Dictionary) -> Array: return d.keys().map(func(b) -> int: return g.bodies.find(b))
	var prog := {}
	for b in r.progress:
		var p: Dictionary = r.progress[b]
		prog[g.bodies.find(b)] = [str(p.id), float(p.s), float(p.need)]
	var open := []
	for id in g.building.doors:
		if g.building.is_open(id):
			open.append(id)
	return {"type": "heist", "time": r.time, "running": r.running, "alarm": r.alarm, "why": r.alarm_why,
		"police_in": r.police_left() if r.alarm and not r.police_came else -1.0, "police_came": r.police_came,
		"keys": r.keys.duplicate(), "cams_off": r.cams_off, "cams": g.cams_lit(), "disguised": seats.call(r.disguised),
		"carrying": seats.call(r.carrying), "progress": prog, "bags_left": r.bags_left, "secured": r.secured,
		"open": open, "spotted": r.spotted, "twists": r.twists_seen.duplicate()}


## What the crew's scouting gives every phone in the job (D-1092): the rounds of the guards they logged, the keycards
## they photographed and whether they stole the blueprints. Never the extra guard or anything else a twist changes.
static func heist_intel(h: HeistLayout, intel: Dictionary) -> Dictionary:
	var real := h.guards.size() - (1 if h.twists.has("extra_patrol") else 0)
	var rounds := {}
	for g in (intel.get("guards", []) if intel.get("guards") is Array else []):
		var i := int(g)
		if (g is int or g is float) and i >= 0 and i < real:
			rounds[i] = (h.guards[i].steps as Array).duplicate()
	var cards := []
	for k in (intel.get("keycards", []) if intel.get("keycards") is Array else []):
		if str(k) in ["vault", "staff"] and not cards.has(str(k)):
			cards.append(str(k))
	return {"guards": rounds, "keycards": cards, "blueprints": intel.get("blueprints", false) == true}


# ---------------------------------------------------------------- a police call (DR-058, D-1099)

## Up to 2 officers answer a radio call: a robbery on the Glass Towers streets; an empty seat gets a bot partner.
func _start_police() -> void:
	started = true
	var humans := {}
	for i in mini(_lobby.size(), 2):
		var player_name := str(NetService.peer_hello.get(_lobby[i], {}).get("name", "Officer %d" % (i + 1)))
		humans[i] = player_name
		_names[i] = player_name
	game = PoliceCallMatch.new()
	game.with_environment = false
	game.human_seats = humans.size()
	add_child(game)
	game.setup(match_seed)
	_rewind_bullets()
	for i in humans:
		var b: PlayerBody = game.officers[i]
		b.display_name = str(humans[i])
		_attach(_lobby[i], i)
		var look := str(NetService.peer_hello.get(_lobby[i], {}).get("avatar", ""))
		b.avatar_code = AvatarRecipe.from_code(look).to_code() if look != "" else ""
	for seat in game.bodies.size():
		var b: PlayerBody = game.bodies[seat]
		b.shot_fired.connect(func(r: Dictionary) -> void:
			_shots.append({"seat": seat, "pos": r.position, "zone": r.zone, "damage": r.damage, "killed": r.killed}))
	var g: PoliceCallMatch = game
	g.call_out.connect(func(_p: Vector3, text: String) -> void:
		NetService.send_event(0, {"type": "announce", "text": text, "kind": "dispatch"}))
	g.rules.arrested.connect(func(o: PlayerBody, _s: PlayerBody) -> void:
		NetService.send_event(0, {"type": "announce", "text": "%s cuffed the suspect." % o.display_name, "kind": "good"}))
	g.rules.violation.connect(func(o: PlayerBody, _s: PlayerBody, _k: String) -> void:
		NetService.send_event(0, {"type": "announce", "text": "VIOLATION · %s fired at a surrender" % o.display_name, "kind": "fail"}))
	g.ended.connect(_on_match_ended)
	_setup_report(humans)
	for i in humans:
		_send_join(_lobby[i])
	for extra in _lobby.slice(humans.size()):
		NetService.send_event(extra, {"type": "full", "text": "This call already has two officers."})
	_lobby.clear()
	print("SERVER police call %s %d started: %d bodies, %d officers" % [case_id, match_seed, game.bodies.size(), humans.size()])


func _send_police_join(peer: int) -> void:
	var names := []
	var avatars := []
	for b in game.bodies:
		names.append(b.display_name)
		avatars.append((b as PlayerBody).avatar_code)
	var g: PoliceCallMatch = game
	var ev := police_state(g)
	ev.merge({"type": "join", "seed": match_seed, "seat": _seat_of[peer], "names": names, "avatars": avatars,
		"teams": g.teams(), "kinds": g.kinds(), "tick": tick, "mode": "police", "squad_voice": squad_voice}, true)
	NetService.send_event(peer, ev)


## The call's state for the phones (never node references), 4 times a second and in the join.
static func police_state(g: PoliceCallMatch) -> Dictionary:
	var prog := {}
	for o in g.rules.progress:
		prog[g.bodies.find(o)] = float(g.rules.progress[o].s)
	return {"type": "police", "time": g.time, "stage": g.stage, "call": str(g.call.get("text", "")),
		"call_at": float(g.call.get("at", -1.0)), "progress": prog, "violations": g.rules.violations.size()}


## The map's vehicles (SYS-W12 part 2): only the Harbour has them so far.
func _vehicles() -> Array:
	var m = game.get("map") if game else null
	return (m as HarbourMap).vehicles if m is HarbourMap else []


# ---------------------------------------------------------------- TERRITORY ZERO (FUT-007 part 2, D-1206)

## Which seat each lobby player takes (−1 = no room). Players with the same key (a private room's team) sit on the
## same team; everyone else goes to the team with fewer people. Team 0 is seats 0–5, team 1 seats 6–11.
static func territory_seats(keys: Array) -> Array:
	var size := TerritoryConfig.TEAM_SIZE
	var used := [0, 0]
	var team_of_key := {}
	var out := []
	for k in keys:
		var key := str(k)
		var team := -1
		if key != "" and team_of_key.has(key):
			team = team_of_key[key]
		else:
			team = 0 if used[0] <= used[1] else 1
			if key != "":
				team_of_key[key] = team
		if used[team] >= size:
			team = 1 - team
		if used[team] >= size:
			out.append(-1)
			continue
		out.append(team * size + used[team])
		used[team] += 1
	return out


## A room's players in their teams; bots fill every other seat (FUT-007: uneven teams are filled with bots).
func _start_territory() -> void:
	started = true
	var keys := _lobby.map(func(p: int) -> String: return str(NetService.peer_hello.get(p, {}).get("duo", "")))
	var seats := territory_seats(keys)
	var humans := {}
	for i in _lobby.size():
		if int(seats[i]) < 0:
			NetService.send_event(_lobby[i], {"type": "full", "text": "Both teams are full."})
			continue
		var player_name := str(NetService.peer_hello.get(_lobby[i], {}).get("name", "Player %d" % (i + 1)))
		humans[int(seats[i])] = player_name
		_names[int(seats[i])] = player_name
	game = TerritoryMatch.new()
	game.with_environment = false
	game.people.assign(humans.keys())
	game.names = humans
	add_child(game)
	game.setup(match_seed)
	_rewind_bullets()
	if match_seconds > 0.0:
		(game.rules as TerritoryRules).duration = match_seconds
	for i in _lobby.size():
		if int(seats[i]) < 0:
			continue
		_attach(_lobby[i], int(seats[i]))
		var look := str(NetService.peer_hello.get(_lobby[i], {}).get("avatar", ""))
		game.bodies[int(seats[i])].avatar_code = AvatarRecipe.from_code(look).to_code() if look != "" else ""
	for seat in game.bodies.size():
		var b: PlayerBody = game.bodies[seat]
		b.shot_fired.connect(func(r: Dictionary) -> void:
			_shots.append({"seat": seat, "pos": r.position, "zone": r.zone, "damage": r.damage, "killed": r.killed}))
		b.threw.connect(func(kind: String, pos: Vector3, vel: Vector3) -> void:
			NetService.send_event(0, {"type": "throw", "kind": kind, "pos": pos, "vel": vel}))
	game.rules.announced.connect(func(text: String, kind: String) -> void:
		NetService.send_event(0, {"type": "announce", "text": text, "kind": kind}))
	game.rules.match_ended.connect(_on_match_ended)
	_setup_report(humans)
	for peer in _seat_of:
		_send_join(peer)
	_lobby.clear()
	print("SERVER territory %d started: %d people, %d bots" % [match_seed, humans.size(), game.bodies.size() - humans.size()])


func _send_territory_join(peer: int) -> void:
	var names := []
	var avatars := []
	for b in game.bodies:
		names.append(b.display_name)
		avatars.append((b as PlayerBody).avatar_code)
	var ev := TerritoryMatch.state_event(game.rules)
	ev.merge({"type": "join", "seed": match_seed, "seat": _seat_of[peer], "names": names, "avatars": avatars,
		"teams": game.teams(), "tick": tick, "mode": "territory", "squad_voice": squad_voice}, true)
	NetService.send_event(peer, ev)


# ---------------------------------------------------------------- LAST TRAIN (FUT-006 part 2, D-1207)

## Which seat each lobby player takes (−1 = no room): a key (a room's duo) gets its own duo; players without a key
## fill the free seats, first beside nobody else's key. Duo t is seats 2t and 2t+1.
static func train_seats(keys: Array) -> Array:
	var teams := LastTrainConfig.TEAMS
	var used := []
	var keyed := []
	for t in teams:
		used.append(0)
		keyed.append(false)
	var team_of_key := {}
	var out := []
	for k in keys:
		var key := str(k)
		var team := -1
		if key != "" and team_of_key.has(key) and used[team_of_key[key]] < 2:
			team = team_of_key[key]
		elif key != "" and not team_of_key.has(key):
			for t in teams:
				if used[t] == 0 and not keyed[t]:
					team = t
					break
			if team >= 0:
				team_of_key[key] = team
				keyed[team] = true
		if team < 0:
			for t in teams:   # no key, or its duo is full: an unkeyed duo first, then any free seat
				if used[t] < 2 and not keyed[t]:
					team = t
					break
		if team < 0:
			for t in teams:
				if used[t] < 2:
					team = t
					break
		if team < 0:
			out.append(-1)
			continue
		out.append(team * 2 + used[team])
		used[team] += 1
	return out


func _start_last_train() -> void:
	started = true
	var keys := _lobby.map(func(p: int) -> String: return str(NetService.peer_hello.get(p, {}).get("duo", "")))
	var seats := train_seats(keys)
	var humans := {}
	for i in _lobby.size():
		if int(seats[i]) < 0:
			NetService.send_event(_lobby[i], {"type": "full", "text": "The train is full."})
			continue
		var player_name := str(NetService.peer_hello.get(_lobby[i], {}).get("name", "Player %d" % (i + 1)))
		humans[int(seats[i])] = player_name
		_names[int(seats[i])] = player_name
	game = LastTrainMatch.new()
	game.with_environment = false
	game.people.assign(humans.keys())
	game.names = humans
	add_child(game)
	game.setup(match_seed)
	_rewind_bullets()
	if match_seconds > 0.0:
		(game.rules as LastTrainRules).duration = match_seconds
	for i in _lobby.size():
		if int(seats[i]) < 0:
			continue
		_attach(_lobby[i], int(seats[i]))
		var look := str(NetService.peer_hello.get(_lobby[i], {}).get("avatar", ""))
		game.bodies[int(seats[i])].avatar_code = AvatarRecipe.from_code(look).to_code() if look != "" else ""
	for seat in game.bodies.size():
		var b: PlayerBody = game.bodies[seat]
		b.shot_fired.connect(func(r: Dictionary) -> void:
			_shots.append({"seat": seat, "pos": r.position, "zone": r.zone, "damage": r.damage, "killed": r.killed}))
	game.rules.announced.connect(func(text: String, kind: String) -> void:
		NetService.send_event(0, {"type": "announce", "text": text, "kind": kind}))
	game.rules.match_ended.connect(_on_match_ended)
	_setup_report(humans)
	for peer in _seat_of:
		_send_join(peer)
	_lobby.clear()
	print("SERVER last_train %d started: %d people, %d bots" % [match_seed, humans.size(), game.bodies.size() - humans.size()])


func _send_last_train_join(peer: int) -> void:
	var names := []
	var avatars := []
	for b in game.bodies:
		names.append(b.display_name)
		avatars.append((b as PlayerBody).avatar_code)
	var ev := LastTrainMatch.state_event(game.rules)
	ev.merge({"type": "join", "seed": match_seed, "seat": _seat_of[peer], "names": names, "avatars": avatars,
		"teams": game.teams(), "tick": tick, "mode": "last_train", "squad_voice": squad_voice}, true)
	NetService.send_event(peer, ev)
