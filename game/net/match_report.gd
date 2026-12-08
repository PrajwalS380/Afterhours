class_name MatchReport
extends RefCounted
## End-of-match report a game server sends to Nakama (`match_roster` / `match_result`), the format Agent B
## defined (docs/team/status-agent-b.md, B-3) with players identified by **match tickets** (T-35), never by
## a user id the game server made up. It feeds Recently played, Chemistry and (later) XP and match history.
## Only humans with a ticket are reported; bots and events involving bots are left out.

const NEAR_PARTNER_M := 15.0
const TRADE_WINDOW_S := 8.0          ## avenging your partner counts within this many seconds
const PING_FOLLOW_M := 10.0          ## reaching a teammate's ping within …
const PING_FOLLOW_S := 30.0          ## … this many seconds

var tickets := {}                    ## PlayerBody → ticket (humans only)
var groups := {}                     ## PlayerBody → Clue Hunt evidence group (from the hello; Nakama re-checks it)
var mode := "last_call"
var case_id := ""                    ## Clue Hunt: the case this match played (top-level in the report)
var alive_s := {}                    ## PlayerBody → seconds alive in the match
var near_partner_s := {}             ## PlayerBody → seconds within NEAR_PARTNER_M of the partner, both up
var afk_s := {}                      ## PlayerBody → seconds alive and connected but sending no input (B-18)
var left := {}                       ## PlayerBody → true: quit in play and missed the reconnect window (B-18)
var events: Array = []               ## [{type, by, for}] with tickets
var _bodies: Array = []
var _time := 0.0
var _last_death := {}                ## killer PlayerBody → [{victim, at}]
var _pings: Array = []               ## [{from, pos, until}]


func setup(bodies: Array, ticket_of: Dictionary, group_of: Dictionary = {}) -> void:
	_bodies = bodies
	for b in bodies:
		var t := str(ticket_of.get(b, ""))
		if t != "":
			tickets[b] = t
			if str(group_of.get(b, "")) != "":
				groups[b] = str(group_of[b])
			alive_s[b] = 0.0
			near_partner_s[b] = 0.0
			afk_s[b] = 0.0


## A player who arrives after the start (the siege's latecomers, D-1110): reported from now on.
func add_late(b: PlayerBody, ticket: String) -> void:
	if ticket == "" or tickets.has(b):
		return
	tickets[b] = ticket
	alive_s[b] = 0.0
	near_partner_s[b] = 0.0
	afk_s[b] = 0.0
	left.erase(b)


## Call every server tick.
func tick(dt: float) -> void:
	_time += dt
	for b in tickets:
		var p: PlayerBody = b
		if not p.is_alive():
			continue
		alive_s[p] += dt
		var mate := partner_of(p)
		if mate and mate.is_alive() and mate.global_position.distance_to(p.global_position) <= NEAR_PARTNER_M:
			near_partner_s[p] += dt
	for i in range(_pings.size() - 1, -1, -1):
		var ping: Dictionary = _pings[i]
		var mate := partner_of(ping.from)
		if _time > ping.until or mate == null:
			_pings.remove_at(i)
		elif mate.is_alive() and mate.global_position.distance_to(ping.pos) <= PING_FOLLOW_M:
			_event("ping_followed", mate, ping.from)
			_pings.remove_at(i)


## Server: one connected player's command this tick. `active` = they moved, looked around or pressed something.
## Time while disconnected is never counted (a drop that comes back in time is never punished, D-40).
func on_command(b: PlayerBody, active: bool, dt: float) -> void:
	if tickets.has(b) and b.is_alive() and not active:
		afk_s[b] += dt


## Server: a player quit while still in play and didn't come back within the reconnect window.
func on_left(b: PlayerBody) -> void:
	if tickets.has(b) and not b.is_out():
		left[b] = true


func partner_of(b: PlayerBody) -> PlayerBody:
	for o in _bodies:
		if o != b and (o as PlayerBody).team == b.team:
			return o
	return null


# ---------------------------------------------------------------- moments (connected to game signals)

func on_revived(who: PlayerBody, by: PlayerBody) -> void:
	_event("revive", by, who)


func on_rescued(who: PlayerBody, by: PlayerBody) -> void:
	_event("rescue", by, who)


## A vault opened by a team: one event between the two partners.
func on_vault_opened(team: int) -> void:
	var members := _bodies.filter(func(b: PlayerBody) -> bool: return b.team == team)
	if members.size() == 2:
		_event("vault", members[0], members[1])


## `victim` went down for good / was eliminated by `killer`. If the killer was taking out someone whose
## partner had just been killed by this victim, that's avenging the partner ("trade").
func on_died(victim: PlayerBody, killer: Node) -> void:
	for entry in _last_death.get(victim, []):
		var avenged: PlayerBody = entry.victim
		if killer is PlayerBody and _time - float(entry.at) <= TRADE_WINDOW_S and avenged.team == (killer as PlayerBody).team \
				and killer != avenged:
			_event("trade_kill", killer, avenged)
	if killer is PlayerBody:
		var list: Array = _last_death.get(killer, [])
		list.append({"victim": victim, "at": _time})
		_last_death[killer] = list


## A team ping from `from` at `pos` (server already checked it is a real map position).
func on_ping(from: PlayerBody, pos: Vector3) -> void:
	_pings.append({"from": from, "pos": pos, "until": _time + PING_FOLLOW_S})


## Clue Hunt: `b` got out with `clue_id` (SYS-M4). Goes on b's group board; bots and players without a ticket or a
## group never secure clues for anyone (SYS-M4 edge case).
func on_clue_secured(b: PlayerBody, clue_id: String) -> void:
	if tickets.has(b) and groups.has(b):
		events.append({"type": "clue_secured", "clue_id": clue_id, "group_id": groups[b], "by": tickets[b]})


func _event(kind: String, by: Node, for_body: Node) -> void:
	if tickets.has(by) and tickets.has(for_body) and by != for_body:
		events.append({"type": kind, "by": tickets[by], "for": tickets[for_body]})


# ---------------------------------------------------------------- the report

## Builds the payload from the rules' results. Empty if no human had a ticket (dev/test servers).
## `stats_of`: PlayerBody → {kills, downs, revives}; `cash_out`: PlayerBody → Cash carried out (0 if not extracted).
func build(results: Dictionary, match_id: String, match_token: String, stats_of: Dictionary, cash_out: Dictionary) -> Dictionary:
	if tickets.is_empty():
		return {}
	var place_of_team := {}
	for row in results.get("teams", []):
		place_of_team[int(row.team)] = int(row.place)
	var players := []
	for b in tickets:
		var p: PlayerBody = b
		var st: Dictionary = stats_of.get(p, {})
		players.append({"ticket": tickets[p], "team": p.team, "extracted": p.extracted, "eliminations": int(st.get("kills", 0)), "downs": int(st.get("downs", 0)),
			"revives": int(st.get("revives", 0)), "cash": int(cash_out.get(p, 0)),
			"alive_s": roundi(alive_s[p]), "near_partner_s": roundi(near_partner_s[p]),
			"afk_s": mini(roundi(afk_s[p]), roundi(alive_s[p])), "left": left.has(p) and not p.extracted})
		if mode != "job":   # the job is the crew against the city: no placements, so no MMR (D-1052)
			players[-1]["placement"] = int(place_of_team.get(p.team, 0))
		if groups.has(p):
			players[-1]["group_id"] = groups[p]
	var rows: Array = results.get("teams", [])
	var team_count := rows.size() if not rows.is_empty() else LastCallConfig.TEAMS   # fewer in a room without bots (MM-007)
	var out := {"match_id": match_id, "token": match_token, "mode": mode, "teams": team_count,
		"duration_s": roundi(float(results.get("time", _time))), "players": players, "events": events}
	if case_id != "":
		out["case_id"] = case_id
	return out
