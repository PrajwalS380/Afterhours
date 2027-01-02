extends Node
## Connection between the game client and the authoritative game server (autoload "NetService").
## The server decides hits, damage, loot and extraction; the client only predicts and displays.
##
## Transport: Godot ENet (UDP) through SceneMultiplayer.
## Security in Stage 0 (OPS-004):
##   - Peers must authenticate with the match token within AUTH_TIMEOUT_S or they are dropped.
##   - Protocol version must match, so old APKs get a clear "update" message instead of weird bugs.
##   - server_relay is off: clients can never message each other directly.
## In Stage 1 the match allocator (OPS-008) hands out a fresh token per match via Nakama.

enum Status { NOT_CONFIGURED, CONNECTING, CONNECTED, FAILED }

const PROTOCOL_VERSION := 4   ## 4: weapon attachments; 3: flashbangs; 2: grenades
const DEFAULT_PORT := 7777
const MAX_CLIENTS := 36          # 12 players + spare slots for reconnects; the hub takes 30 (HUB-003)
const AUTH_TIMEOUT_S := 5.0
const CONNECT_TIMEOUT_S := 8.0
const AGAIN_S := [2.5, 4.0]          ## after a lost line: one lost packet of the handshake must not cost 8 s; then with patience
## Game traffic is encrypted with DTLS (T-32). Each server process makes its own certificate; phones get it
## from find_match over HTTPS and accept only that exact one, so nobody can read or fake the traffic.
const CERT_NAME := "afterhours-gs"
const PING_INTERVAL_S := 1.0

const BuildInfo := preload("res://game/core/build_info.gd")

var server_cert_pem := ""            ## server: this process's DTLS certificate (public; sent to the allocator)
var encrypted := false               ## client: this connection uses DTLS
var status: Status = Status.NOT_CONFIGURED
var status_message := "Not connected."
var is_server := false
var match_id := ""
var latency_ms := -1             # last measured round trip, -1 = unknown

var _token := ""
var match_ticket := ""            ## from find_match (T-35): proves to Nakama who we are in the match report
var match_duo := ""               ## from find_match (T-38): partners share it, so the server seats them as teammates
var match_approach := "quiet"       ## job (DR-016): how the party leader's crew goes in; sent in the hello
var match_mode := "last_call"     ## from find_match (L-2): "last_call" or "clue_hunt"
var match_case_id := ""           ## Clue Hunt: the case of this match (no answer, SYS-M6)
var match_group_id := ""          ## Clue Hunt: this duo's group for the evidence board (SYS-M6)
var player_name := "Player"       ## sent in the hello; the server uses it to give a reconnecting player their seat back
var peer_hello := {}              ## server: peer id → hello dictionary (name, version)

## Test-only network simulator (CBT-002 checks): delays and drops OUTGOING game packets on purpose.
## Set with --net-latency <ms one-way> --net-jitter <ms> --net-loss <0..1>. Off (0) in real play.
var sim_latency_ms := 0.0
var sim_jitter_ms := 0.0
var sim_loss := 0.0
var _sim_queue: Array = []        ## [send_at_msec, peer, data]
var _sim_rng := RandomNumberGenerator.new()

## Game packets (commands / snapshots) and reliable events (Step 1.7).
signal packet_received(peer_id: int, data: PackedByteArray)
signal event_received(peer_id: int, event: Dictionary)
signal peer_joined(peer_id: int)
signal peer_left(peer_id: int)
var _ping_timer: Timer
var _ping_in := 0.0
var _pings := 0
var _holds := {}                 ## peer → LineHold
var _last_ms := 0                ## the picture before
var _again := 0                  ## so many tries since the line was lost
var _last_server: Array = []
var _connect_timer: Timer


func _ready() -> void:
	var args := preload("res://game/core/cmdline.gd").current()
	sim_latency_ms = float(args.get("net-latency", 0))
	sim_jitter_ms = float(args.get("net-jitter", 0))
	sim_loss = float(args.get("net-loss", 0))
	_sim_rng.seed = 12345
	_ping_timer = Timer.new()
	_ping_timer.wait_time = PING_INTERVAL_S
	_ping_timer.timeout.connect(_send_ping)
	add_child(_ping_timer)
	_connect_timer = Timer.new()
	_connect_timer.one_shot = true
	_connect_timer.timeout.connect(_on_connect_timeout)
	add_child(_connect_timer)


func status_name() -> String:
	return Status.keys()[status]


## True when this process should run as a dedicated server (exported server build, or "-- --server").
static func is_server_mode() -> bool:
	return OS.has_feature("dedicated_server") or OS.get_cmdline_user_args().has("--server")


# ---------------------------------------------------------------- server side

func start_server(port: int, new_match_id: String, token: String, dtls := true, most := MAX_CLIENTS) -> Error:
	is_server = true
	match_id = new_match_id
	_token = token
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_server(port, most)
	if err != OK:
		_set_status(Status.FAILED, "Could not open UDP port %d (error %d)." % [port, err])
		return err
	server_cert_pem = ""
	if dtls:
		var crypto := Crypto.new()
		var key := crypto.generate_rsa(2048)
		var cert := crypto.generate_self_signed_certificate(key, "CN=%s,O=AFTERHOURS,C=IN" % CERT_NAME,
			"20260101000000", "20360101000000")
		err = peer.host.dtls_server_setup(TLSOptions.server(key, cert))
		if err != OK:
			_set_status(Status.FAILED, "Could not start encryption (error %d)." % err)
			return err
		server_cert_pem = cert.save_to_string()
	var scene_mp := _scene_multiplayer()
	scene_mp.server_relay = false
	scene_mp.auth_timeout = AUTH_TIMEOUT_S
	scene_mp.auth_callback = _server_auth
	scene_mp.peer_authenticating.connect(_on_peer_authenticating)
	scene_mp.peer_connected.connect(_on_server_peer_connected)
	scene_mp.peer_disconnected.connect(_on_server_peer_disconnected)
	if not scene_mp.peer_packet.is_connected(_on_peer_packet):
		scene_mp.peer_packet.connect(_on_peer_packet)
	multiplayer.multiplayer_peer = peer
	_set_status(Status.CONNECTED, "Serving match %s on UDP %d." % [match_id, port])
	return OK


func _server_auth(peer_id: int, data: PackedByteArray) -> void:
	var hello: Variant = JSON.parse_string(data.get_string_from_utf8())
	if typeof(hello) != TYPE_DICTIONARY:
		print("NET reject peer=%d reason=bad_hello" % peer_id)
		_scene_multiplayer().disconnect_peer(peer_id)
		return
	if int(hello.get("proto", -1)) != PROTOCOL_VERSION:
		print("NET reject peer=%d reason=protocol" % peer_id)
		_scene_multiplayer().disconnect_peer(peer_id)
		return
	if str(hello.get("token", "")) != _token or _token.is_empty():
		print("NET reject peer=%d reason=token" % peer_id)
		_scene_multiplayer().disconnect_peer(peer_id)
		return
	hello["name"] = clean_name(hello.get("name"))
	var ticket: Variant = hello.get("ticket", "")   # opaque; only Nakama can check it (T-35)
	hello["ticket"] = ticket if typeof(ticket) == TYPE_STRING and (ticket as String).length() <= 200 else ""
	var duo: Variant = hello.get("duo", "")   # a seating hint only: a wrong key just makes you a solo
	hello["duo"] = duo if typeof(duo) == TYPE_STRING and (duo as String).length() <= 16 and (duo as String).is_valid_hex_number() else ""
	# Clue Hunt evidence group (SYS-M6). Only a label here: Nakama checks it against the players' tickets.
	var group: Variant = hello.get("group", "")
	hello["group"] = group if typeof(group) == TYPE_STRING and RegEx.create_from_string("^[A-Za-z0-9_-]{1,64}$").search(group) else ""
	hello["approach"] = "loud" if hello.get("approach") == "loud" else "quiet"   # the job's plan (DR-016); only two values
	var look: Variant = hello.get("avatar", "")
	hello["avatar"] = look if typeof(look) == TYPE_STRING and (look as String).length() <= 32 else ""   # other players see it: keep it short and plain
	peer_hello[peer_id] = hello
	_scene_multiplayer().complete_auth(peer_id)


## Player names shown to strangers: letters, digits, space, _ - . only; at most 16 characters.
## (Word filtering comes with accounts and moderation in Stage 2.)
static func clean_name(raw: Variant) -> String:
	var out := ""
	for ch in str(raw if raw != null else "").strip_edges():
		var ok := (ch >= "a" and ch <= "z") or (ch >= "A" and ch <= "Z") or (ch >= "0" and ch <= "9") or " _-.".contains(ch)
		if ok and not (ch == " " and out.ends_with(" ")):
			out += ch
		if out.length() >= 16:
			break
	out = out.strip_edges()
	return out if out != "" else "Player"


## ENet has a brake: when answers take longer than the luckiest one of the last second, it throws a peer's unreliable
## packets (our snapshots and inputs) away, down to 1 in 32. Full recovery with the next good answer (L-243) wasn't enough:
## one lucky round trip of 2 ms made every normal one of 20 ms "late", and a phone on a good line saw nothing for 1.5 s
## (measured with 50 phones, LB-4). We send a few kB a second and cope with lost packets ourselves: no brake.
const THROTTLE_INTERVAL_MS := 1000
const THROTTLE_DECELERATION := 0
const PINGS_S := 0.1                    ## s between two pings while ENet guesses wrong; otherwise one in CALM
const CALM := 5
const ENET_PINGS_MS := 500              ## ENet's own, to who is silent
const STOOD_MS := 1000                  ## a phone that stood still so long has answered late
const AGAIN_MS := 600.0                 ## a lost sure message should be sent again sooner than this
const PEER_TIMEOUT_LIMIT := 32          ## ENet's default retry limit
const PEER_TIMEOUT_MIN_MS := 15000      ## D-1460: survive a long freeze while a map builds (ENet default 5000)
const PEER_TIMEOUT_MAX_MS := 40000      ## (ENet default 30000)


const BUILDING_MS := 60000              ## D-1939: a phone that just joined builds the whole night and answers nothing meanwhile
var _building := {}                     ## server: peer id → true until its first game packet


## Server: this phone builds its world now. Sure messages to it wait until it has made its first step.
func hold_back(peer_id: int) -> void:
	if not _holds.has(peer_id) and multiplayer.multiplayer_peer is ENetMultiplayerPeer:
		_holds[peer_id] = LineHold.new(Time.get_ticks_msec())
		_building[peer_id] = true
		_own_pings(peer_id, BUILDING_MS)


## Server: does this phone still get nothing?
func holds_back(peer_id: int) -> bool:
	return _holds.has(peer_id)


## Phone: it will stand still in a moment. Nothing sure goes out before, so no answer comes seconds late.
func stands_soon() -> void:
	if not _holds.has(1):
		_holds[1] = LineHold.new()
	_holds[1].stands(Time.get_ticks_msec())
	_own_pings(1, BUILDING_MS)               # the server says nothing before the first step, so ENet would ping just now


## Phone: it is built.
func moves_again() -> void:
	if _holds.has(1):
		_holds[1].moves(Time.get_ticks_msec())


## ENet pings by itself whoever is silent. To one that builds that would be a sure message as well.
func _own_pings(peer_id: int, every_ms: int) -> void:
	var line := (multiplayer.multiplayer_peer as ENetMultiplayerPeer).get_peer(peer_id) if multiplayer.get_peers().has(peer_id) else null
	if line:
		line.ping_interval(every_ms)


## Patient with who has just joined, as strict as always once they play.
func _wait_for(peer_id: int, builds: bool) -> void:
	if builds:
		_building[peer_id] = true
	else:
		_building.erase(peer_id)
	if multiplayer.multiplayer_peer is ENetMultiplayerPeer:
		var line := (multiplayer.multiplayer_peer as ENetMultiplayerPeer).get_peer(peer_id)
		if line and builds:
			line.set_timeout(PEER_TIMEOUT_LIMIT, BUILDING_MS, BUILDING_MS)
		elif line:
			line.set_timeout(PEER_TIMEOUT_LIMIT, PEER_TIMEOUT_MIN_MS, PEER_TIMEOUT_MAX_MS)


static func steady_throttle(packet_peer: ENetPacketPeer) -> void:
	if packet_peer:
		packet_peer.throttle_configure(THROTTLE_INTERVAL_MS, ENetPacketPeer.PACKET_THROTTLE_SCALE, THROTTLE_DECELERATION)
		# D-1460: a phone building the map on join (or the server setting up a match) can freeze for several
		# seconds; ENet's default 5 s minimum then drops a link that is fine. Seats are held for 90 s anyway.
		packet_peer.set_timeout(PEER_TIMEOUT_LIMIT, PEER_TIMEOUT_MIN_MS, PEER_TIMEOUT_MAX_MS)


func _on_server_peer_connected(peer_id: int) -> void:
	print("NET peer joined id=%d" % peer_id)
	if multiplayer.multiplayer_peer is ENetMultiplayerPeer:
		steady_throttle((multiplayer.multiplayer_peer as ENetMultiplayerPeer).get_peer(peer_id))
	_wait_for(peer_id, true)
	_s_welcome.rpc_id(peer_id, match_id, BuildInfo.VERSION)
	peer_joined.emit(peer_id)


func _on_server_peer_disconnected(peer_id: int) -> void:
	print("NET peer left id=%d" % peer_id)
	peer_hello.erase(peer_id)
	_building.erase(peer_id)
	_holds.erase(peer_id)
	peer_left.emit(peer_id)


## Server: the current match token (also signs the players' tickets, T-35).
func match_token() -> String:
	return _token


## Server: the allocator hands each match a fresh token (OPS-008); new players must present it.
func set_match_token(new_token: String) -> void:
	_token = new_token


# ---------------------------------------------------------------- client side

## Test tools: the server certificate from `--cert-b64` (as printed by the server), or a freshly made
## unrelated one with `--wrong-cert` (must be refused).
static func cert_from_args(args: Dictionary) -> String:
	if args.has("wrong-cert"):
		var crypto := Crypto.new()
		var key := crypto.generate_rsa(2048)
		return crypto.generate_self_signed_certificate(key, "CN=%s,O=AFTERHOURS,C=IN" % CERT_NAME).save_to_string()
	var b64 := str(args.get("cert-b64", ""))
	return Marshalls.base64_to_utf8(b64) if b64 != "" and b64 != "true" else ""


## `cert_pem`: the server's certificate from find_match. Empty = unencrypted (old servers, local tests only).
func connect_to_server(host: String, port: int, token: String, cert_pem := "") -> Error:
	disconnect_from_server()
	_last_server = [host, port, token, cert_pem]
	is_server = false
	_token = token
	DataMeter.begin_match()
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_client(host, port)
	if err != OK:
		_set_status(Status.FAILED, "Could not start connection (error %d)." % err)
		return err
	encrypted = cert_pem != ""
	if encrypted:
		var cert := X509Certificate.new()
		err = cert.load_from_string(cert_pem)
		if err == OK:
			err = peer.host.dtls_client_setup(CERT_NAME, TLSOptions.client(cert, CERT_NAME))
		if err != OK:
			peer.close()
			_set_status(Status.FAILED, "The game server's certificate is not valid (error %d)." % err)
			return err
	var scene_mp := _scene_multiplayer()
	scene_mp.auth_timeout = AUTH_TIMEOUT_S
	scene_mp.auth_callback = _client_auth
	if not scene_mp.peer_authenticating.is_connected(_on_peer_authenticating):
		scene_mp.peer_authenticating.connect(_on_peer_authenticating)
	if not scene_mp.server_disconnected.is_connected(_on_server_disconnected):
		scene_mp.server_disconnected.connect(_on_server_disconnected)
	if not scene_mp.connection_failed.is_connected(_on_connection_failed):
		scene_mp.connection_failed.connect(_on_connection_failed)
	if not scene_mp.peer_packet.is_connected(_on_peer_packet):
		scene_mp.peer_packet.connect(_on_peer_packet)
	multiplayer.multiplayer_peer = peer
	_connect_timer.start(CONNECT_TIMEOUT_S)
	_set_status(Status.CONNECTING, "Connecting to %s:%d…" % [host, port])
	return OK


## The same server once more, after the line was lost.
func connect_again() -> Error:
	if _last_server.is_empty():
		return ERR_UNCONFIGURED
	var err: Error = callv("connect_to_server", _last_server)
	if err == OK and _again < AGAIN_S.size():
		_connect_timer.start(AGAIN_S[_again])
	_again += 1
	return err


## s to wait after a try that failed: the first ones follow at once.
func again_in(usual: float) -> float:
	return 0.3 if _again <= AGAIN_S.size() else usual


## Nothing comes any more though the line says it's open: the other end gave it up and its goodbye was lost. Given up here too,
## so whoever plays can connect again instead of standing in a silent world.
func went_silent() -> void:
	disconnect_from_server()
	_set_status(Status.FAILED, "Nothing heard from the server")


func disconnect_from_server() -> void:
	_ping_timer.stop()
	_connect_timer.stop()
	latency_ms = -1
	if multiplayer.multiplayer_peer != null and not (multiplayer.multiplayer_peer is OfflineMultiplayerPeer):
		# Only an open connection has a host; asking a closed one prints an engine error (UX-008 data meter).
		if not is_server and multiplayer.multiplayer_peer is ENetMultiplayerPeer \
				and multiplayer.multiplayer_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED \
				and (multiplayer.multiplayer_peer as ENetMultiplayerPeer).host != null:
			DataMeter.poll((multiplayer.multiplayer_peer as ENetMultiplayerPeer).host)   # count the last bytes
		multiplayer.multiplayer_peer.close()
		multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()


func _client_auth(_peer_id: int, _data: PackedByteArray) -> void:
	pass  # The server sends no auth data; we only send ours.


func _on_peer_authenticating(peer_id: int) -> void:
	if is_server:
		return  # Server waits for the client's hello in _server_auth.
	if multiplayer.multiplayer_peer is ENetMultiplayerPeer:   # our inputs to the server: same as its snapshots (L-243)
		var line := (multiplayer.multiplayer_peer as ENetMultiplayerPeer).get_peer(peer_id)
		steady_throttle(line)
		if line:                             # as patient as the server: a phone that built for 40 s ended its own good line
			line.set_timeout(PEER_TIMEOUT_LIMIT, PEER_TIMEOUT_MIN_MS, BUILDING_MS)
	var hello := {"proto": PROTOCOL_VERSION, "token": _token, "version": BuildInfo.VERSION, "name": player_name,
		"ticket": match_ticket, "duo": match_duo, "group": match_group_id, "approach": match_approach, "avatar": str(Settings.get_value("profile", "avatar"))}
	_scene_multiplayer().send_auth(peer_id, JSON.stringify(hello).to_utf8_buffer())
	_scene_multiplayer().complete_auth(peer_id)


func _on_connection_failed() -> void:
	_connect_timer.stop()
	_set_status(Status.FAILED, "Could not reach the game server.")


func _on_server_disconnected() -> void:
	_ping_timer.stop()
	_connect_timer.stop()
	_set_status(Status.FAILED, "Disconnected by the game server.")


func _on_connect_timeout() -> void:
	if status == Status.CONNECTING:
		disconnect_from_server()
		_set_status(Status.FAILED, "Game server did not answer")


@rpc("authority", "call_remote", "reliable")
func _s_welcome(server_match_id: String, server_version: String) -> void:
	_connect_timer.stop()
	_again = 0
	match_id = server_match_id
	_set_status(Status.CONNECTED, "Match %s · server %s" % [match_id, server_version])
	_ping_timer.start()
	_send_ping()


func _send_ping() -> void:
	if not is_server and multiplayer.has_multiplayer_peer():
		_c_ping.rpc_id(1, Time.get_ticks_msec())


@rpc("any_peer", "call_remote", "unreliable")
func _c_ping(sent_ms: int) -> void:
	if is_server:
		_s_pong.rpc_id(multiplayer.get_remote_sender_id(), sent_ms)


@rpc("authority", "call_remote", "unreliable")
func _s_pong(sent_ms: int) -> void:
	latency_ms = Time.get_ticks_msec() - sent_ms
	EventBus.net_latency_changed.emit(latency_ms)


# ---------------------------------------------------------------- game traffic (Step 1.7)

## Fast, unreliable, ordered: commands and snapshots (late packets are useless, so never resend them).
func send_packet(peer_id: int, data: PackedByteArray) -> void:
	_send_fast(peer_id, data, MultiplayerPeer.TRANSFER_MODE_UNRELIABLE_ORDERED, 1)


## A piece of a voice: on a way of its own and in any order. Among the ordered ones, a piece that was overtaken is thrown
## away, and on a line that wavers that were 40 of 100 (LB-6). Whoever listens puts them in order (KvVoice.Mouth).
func send_voice(peer_id: int, data: PackedByteArray) -> void:
	_send_fast(peer_id, data, MultiplayerPeer.TRANSFER_MODE_UNRELIABLE, 2)


func _send_fast(peer_id: int, data: PackedByteArray, mode: MultiplayerPeer.TransferMode, channel: int) -> void:
	if peer_id == 0:                       # to the engine 0 is "to everybody": here it is somebody whose line has just fallen
		return
	if not multiplayer.has_multiplayer_peer() or multiplayer.multiplayer_peer.get_connection_status() != MultiplayerPeer.CONNECTION_CONNECTED:
		return                             # the line is gone: whoever plays hears of it from the lost connection, not from here
	if is_server and _holds.has(peer_id):  # the words first: a picture of where you stand now, before "you stand there", pulled somebody by 47 m
		return
	if sim_latency_ms > 0.0 or sim_loss > 0.0:
		if _sim_rng.randf() < sim_loss:
			return   # dropped on purpose
		var delay := sim_latency_ms + _sim_rng.randf_range(-sim_jitter_ms, sim_jitter_ms)
		_sim_queue.append([Time.get_ticks_msec() + maxf(delay, 0.0), peer_id, data])
		return
	_scene_multiplayer().send_bytes(data, peer_id, mode, channel)


## How long an answer takes, ENet learns only from its own sure messages, and it sends its own pings only to who is silent. A
## phone that built the night for 4 s answered late, and from then on the server took a line of 0.17 s for one of 0.7 ± 0.9:
## a sure message that was lost went out again after 4 s, one that was lost twice ended the line (D-5035).
func _measure_lines(dt: float) -> void:
	_ping_in -= dt
	if _ping_in > 0.0 or not multiplayer.multiplayer_peer is ENetMultiplayerPeer:
		return
	_ping_in = PINGS_S
	_pings += 1
	var mp := multiplayer.multiplayer_peer as ENetMultiplayerPeer
	if mp.get_connection_status() != MultiplayerPeer.CONNECTION_CONNECTED:
		return
	for p: int in multiplayer.get_peers():
		var line := mp.get_peer(p) if is_server or p == 1 else null
		if line == null or _building.has(p) or _holds.has(p) or line.get_state() != ENetPacketPeer.STATE_CONNECTED:
			continue
		if _pings % CALM == 0 or wrong_guess(line.get_statistic(ENetPacketPeer.PEER_ROUND_TRIP_TIME), line.get_statistic(ENetPacketPeer.PEER_ROUND_TRIP_TIME_VARIANCE)):
			line.ping()


## Would a lost message wait this long before it is sent again?
static func wrong_guess(mean_ms: float, sway_ms: float) -> bool:
	return mean_ms + 4.0 * sway_ms > AGAIN_MS


## Whoever moves again is measured with every picture, and as soon as the guess is right gets what waited.
func _let_go() -> void:
	var ms := Time.get_ticks_msec()
	var open := multiplayer.multiplayer_peer is ENetMultiplayerPeer and multiplayer.multiplayer_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED
	if not is_server:
		if _last_ms > 0 and ms - _last_ms > STOOD_MS and open and not _holds.has(1):
			_holds[1] = LineHold.new(_last_ms)
			_holds[1].moves(ms)
		_last_ms = ms
	if _holds.is_empty():
		return
	if not open:
		_holds.clear()
		return
	var there := multiplayer.get_peers()
	for p: int in _holds.keys():
		var h: LineHold = _holds[p]
		if not h.moving():
			continue
		var line := (multiplayer.multiplayer_peer as ENetMultiplayerPeer).get_peer(p) if there.has(p) else null
		if line == null:
			_holds.erase(p)
			continue
		var wrong := wrong_guess(line.get_statistic(ENetPacketPeer.PEER_ROUND_TRIP_TIME), line.get_statistic(ENetPacketPeer.PEER_ROUND_TRIP_TIME_VARIANCE))
		if h.holds(ms, wrong):
			if wrong:                            # shouldn't happen any more. A ping that is lost now holds up every later one: ENet looks only when the oldest has waited long enough
				line.ping()
			continue
		_holds.erase(p)
		_own_pings(p, ENET_PINGS_MS)
		if is_server:
			_wait_for(p, false)
		for data in h.take():
			if is_server:
				_s_event.rpc_id(p, data)
			else:
				_c_event.rpc_id(1, data)


func _process(delta: float) -> void:
	_measure_lines(delta)
	_let_go()
	if not is_server and multiplayer.multiplayer_peer is ENetMultiplayerPeer:   # UX-008: data used this match
		var mp := multiplayer.multiplayer_peer as ENetMultiplayerPeer
		if mp.get_connection_status() != MultiplayerPeer.CONNECTION_DISCONNECTED and mp.host != null:
			DataMeter.poll(mp.host)
	if _sim_queue.is_empty():
		return
	var now := Time.get_ticks_msec()
	var keep: Array = []
	var peers := multiplayer.get_peers() if multiplayer.has_multiplayer_peer() else PackedInt32Array()
	for p in _sim_queue:
		if p[0] > now:
			keep.append(p)
		elif peers.has(p[1]):   # skip players who left while the packet was "in flight"
			_scene_multiplayer().send_bytes(p[2], p[1], MultiplayerPeer.TRANSFER_MODE_UNRELIABLE, 1)
	_sim_queue = keep


## Reliable one-off event from the server to one player (0 = everyone).
func send_event(peer_id: int, event: Dictionary) -> void:
	var data := var_to_bytes(event)
	if peer_id == 0:
		_s_event.rpc(data)
	elif _holds.has(peer_id):
		_holds[peer_id].wait(data)
	else:
		_s_event.rpc_id(peer_id, data)


## Reliable event from this player to the server (pings, quick chat).
func send_event_to_server(event: Dictionary) -> void:
	if _holds.has(1):
		_holds[1].wait(var_to_bytes(event))
	else:
		_c_event.rpc_id(1, var_to_bytes(event))


@rpc("authority", "call_remote", "reliable")
func _s_event(data: PackedByteArray) -> void:
	var event: Variant = bytes_to_var(data)   # plain data only; objects are never decoded
	if typeof(event) == TYPE_DICTIONARY:
		event_received.emit(1, event)


@rpc("any_peer", "call_remote", "reliable")
func _c_event(data: PackedByteArray) -> void:
	if not is_server:
		return
	var event: Variant = bytes_to_var(data)
	if typeof(event) == TYPE_DICTIONARY and data.size() < 4096:
		event_received.emit(multiplayer.get_remote_sender_id(), event)


func _on_peer_packet(peer_id: int, data: PackedByteArray) -> void:
	if is_server and _holds.has(peer_id):    # its first step. What a phone hears says nothing about the phone
		_holds[peer_id].moves(Time.get_ticks_msec())
		_building.erase(peer_id)               # measured from now on; strict only when it is let go
		_let_go()                              # before the next picture goes out
	elif _building.has(peer_id):
		_wait_for(peer_id, false)
	packet_received.emit(peer_id, data)


# ---------------------------------------------------------------- helpers

func _scene_multiplayer() -> SceneMultiplayer:
	return multiplayer as SceneMultiplayer


func _set_status(new_status: Status, message: String) -> void:
	status = new_status
	status_message = message
	EventBus.net_status_changed.emit(status, status_message)
