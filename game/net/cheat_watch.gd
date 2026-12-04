class_name CheatWatch
extends RefCounted
## Cheat flags on the game server (SAF-016 AC2, L-8). The server already decides movement and hits (T-26), so a
## flag means something impossible came out of the simulation or the phone sent impossible input:
##   • movement  — the body moved faster than any legal move (sprint, slide, falls), or the phone sent commands
##                 faster than the tick rate (a "speed hack"), or a stick push longer than any real control gives (√2).
##   • fire_rate — more shots in one second than the weapon's rpm allows.
##   • aim_snap  — the view jumped more than SNAP_DEG in one tick and hit a player right after; flagged from the
##                 SNAP_REPEAT-th time in a match, since one fast flick can be human.
## Thresholds are generous and allow for ping (edge case "lag looks like cheating"): command bursts after a lag
## spike are averaged over a window plus the player's ping. Flags only go to moderators with the match data
## (D-167); nothing is ever banned automatically. Values are numbers only: no names, ids or positions.

const Tuning := preload("res://game/sim/movement_tuning.gd")
const WINDOW_S := 1.0                ## movement and fire-rate windows
const CMD_WINDOW_S := 3.0            ## command-rate window (bursts after lag average out)
const MAX_SPEED: float = Tuning.SLIDE_SPEED * 1.25   ## m/s over a whole second (slide + air momentum)
const CMD_RATE_X := 1.5              ## × tick rate
const MOVE_LIMIT := 1.42             ## stick length: a raw diagonal is √2; the body caps speed at 1 anyway
const FIRE_RATE_X := 1.25            ## × rpm / 60, plus one carried-over shot
const SNAP_DEG := 100.0              ## view change in ONE tick
const SNAP_HIT_TICKS := 3            ## a hit on a player within this many ticks after the snap
const SNAP_REPEAT := 3
const MAX_FLAGS_PER_KIND := 10       ## per player per match (the server keeps at most 50 in all)

var tick_rate := 30.0
var flags := {}                      ## body → [{kind, value, limit, ping_ms, at_s}]
var _s := {}                         ## body → watch state


func _state(b: Object) -> Dictionary:
	if not _s.has(b):
		_s[b] = {"pos": Vector3.INF, "win_t": 0.0, "dist": 0.0, "cmd_t": 0.0, "cmds": 0, "shots": {}, "fire_t": 0.0,
			"snap_tick": -100, "snaps": 0, "ping": 0.0, "yaw": INF, "pitch": 0.0, "bad_move": false}
	return _s[b]


## Ping estimate from how old the snapshot the phone was looking at is (round trip, ms).
func note_view(b: Object, server_tick: int, view_tick: int) -> void:
	if view_tick <= 0:
		return
	var st := _state(b)
	var ms := clampf((server_tick - view_tick) * 1000.0 / tick_rate, 0.0, 2000.0)
	st.ping = ms if st.ping == 0.0 else lerpf(st.ping, ms, 0.1)


## A new command arrived from the phone (only commands that are new, not repeats).
func on_command_received(b: Object, cmd: InputCommand, at_s: float) -> void:
	var st := _state(b)
	st.cmds += 1
	if cmd.move.length() > MOVE_LIMIT and not st.bad_move:
		st.bad_move = true                       # once per match is enough to show tampering
		_flag(b, "movement", cmd.move.length(), MOVE_LIMIT, at_s)


## After the server applied this tick's command to the body.
func on_tick(b: PlayerBody, cmd: InputCommand, tick: int, at_s: float, dt: float) -> void:
	var st := _state(b)
	# movement: horizontal distance per second (not while out or climbing)
	var p := b.global_position
	if st.pos != Vector3.INF and not b.is_out():
		st.dist += Vector2(p.x - st.pos.x, p.z - st.pos.z).length()
	st.pos = p
	st.win_t += dt
	if st.win_t >= WINDOW_S:
		var speed: float = st.dist / st.win_t
		if speed > MAX_SPEED:
			_flag(b, "movement", speed, MAX_SPEED, at_s)
		st.win_t = 0.0
		st.dist = 0.0
	# command rate, ping-aware
	st.cmd_t += dt
	if st.cmd_t >= CMD_WINDOW_S:
		var rate: float = st.cmds / st.cmd_t
		var limit: float = tick_rate * CMD_RATE_X + tick_rate * (st.ping / 1000.0) / CMD_WINDOW_S
		if rate > limit:
			_flag(b, "movement", rate, limit, at_s)
		st.cmd_t = 0.0
		st.cmds = 0
	# fire rate per weapon
	st.fire_t += dt
	for w in b.weapons:
		var ws := w as WeaponState
		var seen: Array = st.shots.get(ws, [ws.shots_fired, ws.shots_fired])   # [at window start, now]
		seen[1] = ws.shots_fired
		st.shots[ws] = seen
	if st.fire_t >= WINDOW_S:
		for ws in st.shots:
			var s: Array = st.shots[ws]
			var shots: int = s[1] - s[0]
			var limit: float = (ws as WeaponState).data.rpm / 60.0 * FIRE_RATE_X * st.fire_t + 1.0
			if shots > limit:
				_flag(b, "fire_rate", shots / st.fire_t, limit / st.fire_t, at_s)
			s[0] = s[1]
		st.fire_t = 0.0
	# aim snap: one-tick view jump
	if st.yaw != INF:
		var turn: float = rad_to_deg(Vector2(angle_difference(st.yaw, cmd.yaw), cmd.pitch - st.pitch).length())
		if turn > SNAP_DEG:
			st.snap_tick = tick
	st.yaw = cmd.yaw
	st.pitch = cmd.pitch


## The body's shot hit another player (connect to shot_fired).
func on_hit_player(b: Object, tick: int, at_s: float) -> void:
	var st := _state(b)
	if tick - int(st.snap_tick) <= SNAP_HIT_TICKS:
		st.snap_tick = -100
		st.snaps += 1
		if st.snaps >= SNAP_REPEAT:
			_flag(b, "aim_snap", st.snaps, SNAP_REPEAT - 1, at_s)


func _flag(b: Object, kind: String, value: float, limit: float, at_s: float) -> void:
## Cheat flags on the game server (SAF-016 AC2, D-1053). The server already decides movement and hits (T-26), so a
## hacked phone can't teleport or out-shoot its gun; what it CAN do is send commands faster than real time (speed
## hack), or turn instantly onto a target and hit (aim snap). These are only flags for a moderator to judge with the
## match data (value, limit, the player's ping, when). Never an automatic ban (edge case "lag looks like cheating").
##   movement  — commands arrive faster than real time over a 10 s window (limit grows with ping: bursts after lag)
##   fire_rate — more bullets in one second than the weapon allows (a safety net: the weapon already enforces it)
##   aim_snap  — 3+ times in 20 s, the view turned ≥ 120° in one tick and hit someone within 2 ticks

const TICK_RATE := 30.0
const RATE_WINDOW_S := 10.0
const RATE_LIMIT := 1.25                 ## commands per server tick, before the ping allowance
const SNAP_DEG := 120.0                  ## one tick (33 ms) = 3,600 °/s: beyond a thumb or gyro flick
const SNAP_HIT_S := 2.0 / 30.0
const SNAPS_TO_FLAG := 3
const SNAP_WINDOW_S := 20.0
const FIRE_SLACK := 1.25
const MAX_FLAGS_PER_KIND := 5            ## per player per match; Nakama keeps at most 50 per report anyway

var time := 0.0
var flags := {}                          ## PlayerBody → Array[{kind, value, limit, ping_ms, at_s}]
var _st := {}                            ## PlayerBody → watch state


func tick(dt: float) -> void:
	time += dt


func _state(b: PlayerBody) -> Dictionary:
	if not _st.has(b):
		_st[b] = {"ping_ms": 0.0, "rate_t0": -1.0, "rate_tick0": 0, "snap_at": -99.0, "snaps": [], "bullets": []}
	return _st[b]


## A real command from the phone, as applied (not a stand-in for a late one). `server_tick` = the server's tick now.
## Ping estimate: the phone shows the world INTERP_TICKS behind its newest snapshot, so the gap between now and the
## tick it was looking at is one round trip plus the interpolation delay.
func on_command(b: PlayerBody, cmd: InputCommand, prev: InputCommand, server_tick: int) -> void:
	var s := _state(b)
	var rtt_ms := maxf(float(server_tick - cmd.view_tick) - ClientMatch.INTERP_TICKS, 0.0) * 1000.0 / TICK_RATE
	s.ping_ms = lerpf(s.ping_ms, rtt_ms, 0.1) if s.ping_ms > 0.0 else rtt_ms
	if prev != null and b.is_alive():
		var turn := rad_to_deg(Vector2(angle_difference(prev.yaw, cmd.yaw), cmd.pitch - prev.pitch).length())
		if turn >= SNAP_DEG:
			s.snap_at = time


## The newest command tick that arrived from this phone (before the queue trims it).
func on_received(b: PlayerBody, newest_tick: int) -> void:
	var s := _state(b)
	if s.rate_t0 < 0.0:
		s.rate_t0 = time
		s.rate_tick0 = newest_tick
		return
	var span: float = time - s.rate_t0
	if span < RATE_WINDOW_S:
		return
	var rate: float = float(newest_tick - s.rate_tick0) / (span * TICK_RATE)
	var limit: float = RATE_LIMIT + s.ping_ms / 1000.0
	if rate > limit:
		_flag(b, "movement", rate, limit)
	s.rate_t0 = time
	s.rate_tick0 = newest_tick


## Every bullet (shotguns: every pellet). `hit` = it damaged someone.
func on_bullet(b: PlayerBody, hit: bool) -> void:
	var s := _state(b)
	var w := b.current_weapon()
	if w:
		var bullets: Array = s.bullets
		bullets.append(time)
		while not bullets.is_empty() and time - float(bullets[0]) > 1.0:
			bullets.pop_front()
		var limit := w.data.rpm / 60.0 * w.data.pellets * FIRE_SLACK + w.data.pellets
		if bullets.size() > limit:
			_flag(b, "fire_rate", bullets.size(), limit)
			bullets.clear()
	if hit and time - float(s.snap_at) <= SNAP_HIT_S:
		s.snap_at = -99.0
		var snaps: Array = s.snaps
		snaps.append(time)
		while not snaps.is_empty() and time - float(snaps[0]) > SNAP_WINDOW_S:
			snaps.pop_front()
		if snaps.size() >= SNAPS_TO_FLAG:
			_flag(b, "aim_snap", snaps.size(), SNAPS_TO_FLAG - 1)
			snaps.clear()


func _flag(b: PlayerBody, kind: String, value: float, limit: float) -> void:
	var list: Array = flags.get(b, [])
	if list.filter(func(f: Dictionary) -> bool: return f.kind == kind).size() >= MAX_FLAGS_PER_KIND:
		return
	list.append({"kind": kind, "value": snappedf(value, 0.01), "limit": snappedf(limit, 0.01),
		"ping_ms": int(_state(b).ping), "at_s": int(at_s)})
	flags[b] = list


func count() -> int:
	var n := 0
	for b in flags:
		n += (flags[b] as Array).size()
	return n


## cheat_flag requests (D-167): per ticket holder, at most 20 flags each (the RPC's limit). Bodies without a
## ticket (bots, tests) are skipped.
func payloads(match_id: String, token: String, tickets: Dictionary) -> Array:
	var out: Array = []
	for b in flags:
		var t := str(tickets.get(b, ""))
		var list: Array = flags[b]
		if t == "":
			continue
		for i in range(0, list.size(), 20):
			out.append({"match_id": match_id, "token": token, "ticket": t, "flags": list.slice(i, i + 20)})
		"ping_ms": roundi(float(_state(b).ping_ms)), "at_s": roundi(time)})
	flags[b] = list
	print("SERVER cheat flag: %s %s %.2f > %.2f (ping %d ms)" % [b.display_name, kind, value, limit, roundi(float(_state(b).ping_ms))])


## One payload per flagged player with a match ticket (cheat_flag RPC, Agent B's D-167). Bots and players without a
## ticket (dev servers) are never reported.
func payloads(match_id: String, token: String, tickets: Dictionary) -> Array:
	var out := []
	for b in flags:
		var t := str(tickets.get(b, ""))
		if t != "":
			out.append({"match_id": match_id, "token": token, "ticket": t, "flags": (flags[b] as Array).slice(0, 20)})
	return out
