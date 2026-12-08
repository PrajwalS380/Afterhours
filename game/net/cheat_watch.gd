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
	return out
