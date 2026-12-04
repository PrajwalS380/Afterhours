class_name CheatWatch
extends RefCounted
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
